-- ScanUTS: ejecutar una sola vez en SQL Editor de un proyecto Supabase NUEVO.
-- No crea cuentas ni contraseñas. No ejecutar sobre tablas existentes.
-- Las funciones públicas son wrappers SECURITY INVOKER; las funciones con
-- privilegios se guardan en scanuts_private (no añadir a Exposed schemas).
begin;

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;
create schema scanuts_private;
revoke all on schema scanuts_private from public;
grant usage on schema scanuts_private to anon, authenticated;

create type public.scanuts_role as enum ('guest', 'technician', 'administrator');
create type public.hardware_component as enum ('monitor', 'keyboard', 'mouse', 'computer');
create type public.component_state as enum ('operational', 'issueReported', 'underReview', 'quarantined');
create type public.incident_state as enum ('reported', 'underReview', 'assigned', 'resolved', 'closed');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '' check (length(display_name) <= 120),
  role public.scanuts_role not null default 'guest',
  enabled boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.rooms (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[A-Z0-9]{1,30}$'),
  name text not null check (length(btrim(name)) between 1 and 120),
  enabled boolean not null default true,
  created_at timestamptz not null default now()
);

-- Los técnicos pueden consultar mapas, pero solo el administrador ve/rota tokens.
create table public.room_qr_tokens (
  room_id uuid primary key references public.rooms(id) on delete cascade,
  token text not null unique default encode(extensions.gen_random_bytes(32), 'hex')
    check (token ~ '^[0-9a-f]{64}$'),
  rotated_at timestamptz not null default now()
);

create table public.room_tables (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms(id) on delete restrict,
  row_number smallint not null check (row_number in (1, 2)),
  table_number integer not null check (table_number > 0),
  unique (room_id, row_number, table_number)
);

create table public.workstations (
  id uuid primary key default gen_random_uuid(),
  table_id uuid not null references public.room_tables(id) on delete restrict,
  computer_code text not null unique check (computer_code ~ '^[0-9]{4}$'),
  seat_number smallint not null check (seat_number between 1 and 5),
  unique (table_id, seat_number)
);

create table public.workstation_components (
  workstation_id uuid not null references public.workstations(id) on delete cascade,
  component public.hardware_component not null,
  status public.component_state not null default 'operational',
  updated_at timestamptz not null default now(),
  primary key (workstation_id, component)
);

create table public.failure_categories (
  code text primary key,
  component public.hardware_component not null,
  label text not null,
  requires_description boolean not null default false,
  unique (code, component)
);

create table public.incidents (
  id uuid primary key default gen_random_uuid(),
  workstation_id uuid not null references public.workstations(id) on delete restrict,
  component public.hardware_component not null,
  category_code text not null,
  description text not null default '' check (length(description) <= 500),
  status public.incident_state not null default 'reported',
  assigned_technician_id uuid references public.profiles(id) on delete set null,
  escalated_to_administrator boolean not null default false,
  -- Snapshot histórico de ubicación: no se cambia si se edita la sala.
  room_code text not null,
  room_name text not null,
  row_number smallint not null check (row_number in (1, 2)),
  table_number integer not null,
  computer_code text not null check (computer_code ~ '^[0-9]{4}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (category_code, component) references public.failure_categories(code, component),
  foreign key (workstation_id, component) references public.workstation_components(workstation_id, component)
);

create table public.incident_history (
  id bigint generated always as identity primary key,
  incident_id uuid not null references public.incidents(id) on delete restrict,
  action text not null,
  reason text check (length(reason) <= 500),
  actor_id uuid references auth.users(id) on delete set null,
  actor_name text,
  actor_role public.scanuts_role not null default 'guest',
  created_at timestamptz not null default now()
);

create index room_tables_room_idx on public.room_tables(room_id);
create index workstations_table_idx on public.workstations(table_id);
create index incidents_workstation_idx on public.incidents(workstation_id, component);
create index incidents_queue_idx on public.incidents(status, created_at desc);
create index incidents_assignee_idx on public.incidents(assigned_technician_id);
create index incident_history_incident_idx on public.incident_history(incident_id, created_at);

create function scanuts_private.actor_role()
returns public.scanuts_role language sql stable security definer set search_path = '' as $$
  select coalesce((select p.role from public.profiles p
    where p.id = auth.uid() and p.enabled), 'guest'::public.scanuts_role);
$$;

-- No confiar en raw_user_meta_data para asignar permisos.
create function scanuts_private.on_auth_user_created()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id, display_name)
  values (new.id, left(coalesce(new.raw_user_meta_data ->> 'display_name', ''), 120));
  return new;
end;
$$;
create trigger scanuts_auth_user_created after insert on auth.users
for each row execute function scanuts_private.on_auth_user_created();
insert into public.profiles(id) select id from auth.users;

create function scanuts_private.initialize_room()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.room_qr_tokens(room_id) values (new.id);
  insert into public.room_tables(room_id, row_number, table_number)
  values (new.id, 1, 1), (new.id, 2, 1);
  return new;
end;
$$;
create trigger scanuts_initialize_room after insert on public.rooms
for each row execute function scanuts_private.initialize_room();

create function scanuts_private.initialize_components()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.workstation_components(workstation_id, component)
  select new.id, unnest(enum_range(null::public.hardware_component));
  return new;
end;
$$;
create trigger scanuts_initialize_components after insert on public.workstations
for each row execute function scanuts_private.initialize_components();

-- Cada fila siempre conserva una mesa; no mover mesas entre salas o filas.
create function scanuts_private.protect_room_rows()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if new.room_id <> old.room_id or new.row_number <> old.row_number then
      raise exception 'Crea una mesa nueva en la fila destino.';
    end if;
    return new;
  end if;
  perform 1 from public.rooms where id = old.room_id for update;
  if (select count(*) from public.room_tables
      where room_id = old.room_id and row_number = old.row_number) <= 1 then
    raise exception 'Cada fila debe conservar al menos una mesa.';
  end if;
  return old;
end;
$$;
create trigger scanuts_protect_room_rows before update or delete on public.room_tables
for each row execute function scanuts_private.protect_room_rows();

-- Conservar la identidad/ubicación de puestos mientras tengan reportes pendientes.
create function scanuts_private.protect_pending_workstation()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if new.table_id = old.table_id and new.computer_code = old.computer_code then
      return new;
    end if;
  end if;
  if exists(select 1 from public.incidents
      where workstation_id = old.id and status not in ('resolved', 'closed')) then
    raise exception 'El puesto tiene reportes pendientes: atiéndelos antes de editarlo o quitarlo.';
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;
create trigger scanuts_protect_pending_workstation before update or delete on public.workstations
for each row execute function scanuts_private.protect_pending_workstation();

-- Catálogo funcional, no son salas ni reportes de prueba.
insert into public.failure_categories(code, component, label, requires_description) values
  ('monitorDoesNotTurnOn', 'monitor', 'No enciende / sin energía', false),
  ('monitorNoSignal', 'monitor', 'Sin señal de video / pantalla negra', false),
  ('monitorFlickering', 'monitor', 'Imagen parpadeante o intermitente', false),
  ('monitorLines', 'monitor', 'Líneas horizontales o verticales en pantalla', false),
  ('monitorDeadPixels', 'monitor', 'Píxeles muertos o manchas de color / quemado de pantalla', false),
  ('monitorBacklight', 'monitor', 'Brillo muy bajo o retroiluminación dañada', false),
  ('monitorColors', 'monitor', 'Colores distorsionados o descalibrados', false),
  ('monitorPortsOrCable', 'monitor', 'Fallo en puertos de video (HDMI, DisplayPort, VGA) o cable de video/energía dañado', false),
  ('monitorButtons', 'monitor', 'Botones físicos del monitor dañados o bloqueados', false),
  ('monitorPhysicalDamage', 'monitor', 'Daño físico en carcasa, base/soporte o pantalla rota/fisurada', false),
  ('monitorOtherHardware', 'monitor', 'Otra falla de hardware', true),
  ('keyboardDoesNotWork', 'keyboard', 'No responde / no escribe ninguna tecla', false),
  ('keyboardSomeKeysFail', 'keyboard', 'Una o varias teclas no funcionan o están pegadas', false),
  ('keyboardRepeatingKeys', 'keyboard', 'Teclas repetitivas (rebote / escribe doble)', false),
  ('keyboardLayout', 'keyboard', 'Distribución o caracteres incorrectos / fallo de configuración o controlador de hardware', false),
  ('keyboardConnection', 'keyboard', 'Cable USB dañado o conector flojo / fallo de receptor inalámbrico', false),
  ('keyboardMissing', 'keyboard', 'Faltan teclas (keycaps ausentes o rotas)', false),
  ('keyboardLiquidOrDirt', 'keyboard', 'Líquido derramado o suciedad/obstrucción interna', false),
  ('keyboardPhysicalDamage', 'keyboard', 'Daño físico en carcasa o patas de inclinación rotas', false),
  ('keyboardOtherHardware', 'keyboard', 'Otra falla de hardware', true),
  ('mouseDoesNotWork', 'mouse', 'No responde / cursor no se mueve', false),
  ('mouseSensor', 'mouse', 'Sensor óptico/láser no lee o salta/tiembla el cursor', false),
  ('mouseLeftClick', 'mouse', 'Clic izquierdo no funciona o hace doble clic involuntario', false),
  ('mouseRightClick', 'mouse', 'Clic derecho no funciona', false),
  ('mouseWheel', 'mouse', 'Rueda de scroll no gira, salta o no hace clic al presionar', false),
  ('mouseConnection', 'mouse', 'Cable USB dañado, falso contacto o fallo de conexión inalámbrica', false),
  ('mouseSkates', 'mouse', 'Deslizadores (skates) desgastados o ausentes', false),
  ('mousePhysicalDamage', 'mouse', 'Daño físico en carcasa o botones rotos', false),
  ('mouseOtherHardware', 'mouse', 'Otra falla de hardware', true),
  ('computerDoesNotTurnOn', 'computer', 'No enciende / no da señales de energía', false),
  ('computerBoot', 'computer', 'Enciende pero no da video / no arranca el sistema', false),
  ('computerRestarts', 'computer', 'Se apaga o reinicia solo inesperadamente', false),
  ('computerOverheating', 'computer', 'Sobrecalentamiento / ventiladores muy ruidosos o bloqueados', false),
  ('computerNoise', 'computer', 'Ruidos anormales internos (clics o zumbidos en disco/ventiladores)', false),
  ('computerPorts', 'computer', 'Fallo en puertos USB, audio o red (RJ45)', false),
  ('computerSlowHardware', 'computer', 'Lentitud extrema por fallo o degradación de almacenamiento/RAM', false),
  ('computerPhysicalDamage', 'computer', 'Daño físico en gabinete, botones de encendido/reset o puertos dañados', false),
  ('computerOtherHardware', 'computer', 'Otra falla de hardware', true);

-- Tablas privadas por defecto. Las escrituras de mantenimiento pasan por RPC.
alter table public.profiles enable row level security;
alter table public.rooms enable row level security;
alter table public.room_qr_tokens enable row level security;
alter table public.room_tables enable row level security;
alter table public.workstations enable row level security;
alter table public.workstation_components enable row level security;
alter table public.failure_categories enable row level security;
alter table public.incidents enable row level security;
alter table public.incident_history enable row level security;

revoke all on public.profiles, public.rooms, public.room_qr_tokens,
  public.room_tables, public.workstations, public.workstation_components,
  public.failure_categories, public.incidents, public.incident_history from public, anon, authenticated;
grant select on public.profiles, public.rooms, public.room_tables,
  public.workstations, public.workstation_components, public.failure_categories,
  public.incidents, public.incident_history, public.room_qr_tokens to authenticated;
grant select on public.failure_categories to anon;
grant insert, update on public.rooms to authenticated;
grant insert, update, delete on public.room_tables, public.workstations to authenticated;
grant update (display_name, role, enabled) on public.profiles to authenticated;

create policy profiles_read on public.profiles for select to authenticated
using (id = (select auth.uid()) or (select scanuts_private.actor_role()) in ('technician', 'administrator'));
create policy profiles_admin_update on public.profiles for update to authenticated
using ((select scanuts_private.actor_role()) = 'administrator')
with check ((select scanuts_private.actor_role()) = 'administrator');

create policy rooms_read on public.rooms for select to authenticated
using ((select scanuts_private.actor_role()) in ('technician', 'administrator'));
create policy rooms_insert on public.rooms for insert to authenticated
with check ((select scanuts_private.actor_role()) = 'administrator');
create policy rooms_update on public.rooms for update to authenticated
using ((select scanuts_private.actor_role()) = 'administrator')
with check ((select scanuts_private.actor_role()) = 'administrator');

create policy qr_admin_read on public.room_qr_tokens for select to authenticated
using ((select scanuts_private.actor_role()) = 'administrator');
create policy tables_read on public.room_tables for select to authenticated
using ((select scanuts_private.actor_role()) in ('technician', 'administrator'));
create policy tables_admin_write on public.room_tables for all to authenticated
using ((select scanuts_private.actor_role()) = 'administrator')
with check ((select scanuts_private.actor_role()) = 'administrator');
create policy workstations_read on public.workstations for select to authenticated
using ((select scanuts_private.actor_role()) in ('technician', 'administrator'));
create policy workstations_admin_write on public.workstations for all to authenticated
using ((select scanuts_private.actor_role()) = 'administrator')
with check ((select scanuts_private.actor_role()) = 'administrator');
create policy components_read on public.workstation_components for select to authenticated
using ((select scanuts_private.actor_role()) in ('technician', 'administrator'));
create policy catalog_read on public.failure_categories for select to anon, authenticated using (true);
create policy incidents_read on public.incidents for select to authenticated
using ((select scanuts_private.actor_role()) in ('technician', 'administrator'));
create policy history_read on public.incident_history for select to authenticated
using ((select scanuts_private.actor_role()) in ('technician', 'administrator'));

-- Resolver solo datos públicos del mapa, nunca diagnósticos o responsables.
create function scanuts_private.room_map(p_token text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_room public.rooms; v_result jsonb;
begin
  select r.* into v_room from public.rooms r
  join public.room_qr_tokens q on q.room_id = r.id
  where q.token = p_token and r.enabled;
  if not found then raise exception 'QR no válido o sala no disponible.'; end if;
  select jsonb_build_object('id', v_room.id, 'code', v_room.code, 'name', v_room.name,
    'tables', coalesce(jsonb_agg(jsonb_build_object(
      'id', t.id, 'row_number', t.row_number, 'table_number', t.table_number,
      'workstations', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', w.id, 'computer_code', w.computer_code, 'seat_number', w.seat_number,
        'component_statuses', (select jsonb_object_agg(c.component::text, c.status::text)
          from public.workstation_components c where c.workstation_id = w.id)
      ) order by w.seat_number), '[]'::jsonb) from public.workstations w where w.table_id = t.id)
    ) order by t.row_number, t.table_number), '[]'::jsonb)) into v_result
  from public.room_tables t where t.room_id = v_room.id;
  return v_result;
end;
$$;
create function public.scanuts_room_map(p_token text)
returns jsonb language sql security invoker set search_path = '' as $$
  select scanuts_private.room_map(p_token);
$$;

-- Incidencia + historial + estado de componente se guardan en una transacción.
create function scanuts_private.submit_report(
  p_token text, p_computer_code text, p_category_code text, p_description text default '')
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_room public.rooms; v_table public.room_tables; v_pc public.workstations;
  v_category public.failure_categories; v_state public.component_state; v_id uuid;
  v_role public.scanuts_role := scanuts_private.actor_role();
begin
  select r.* into v_room from public.rooms r join public.room_qr_tokens q on q.room_id = r.id
    where q.token = p_token and r.enabled for share of q;
  if not found then raise exception 'QR no válido o sala no disponible.'; end if;
  select * into v_category from public.failure_categories where code = p_category_code;
  if not found then raise exception 'Categoría no válida.'; end if;
  if v_category.component = 'computer' and v_role = 'guest' then
    raise exception 'El invitado solo reporta Monitor, Teclado o Mouse.';
  end if;
  if p_description is null or length(p_description) > 500 or
      (v_category.requires_description and length(btrim(p_description)) = 0) then
    raise exception 'Descripción no válida: máximo 500 caracteres.';
  end if;
  select w.* into v_pc from public.workstations w join public.room_tables t on t.id = w.table_id
    where t.room_id = v_room.id and w.computer_code = p_computer_code for update of w;
  if not found then raise exception 'Computador no disponible en esta sala.'; end if;
  select * into v_table from public.room_tables where id = v_pc.table_id;
  select status into v_state from public.workstation_components
    where workstation_id = v_pc.id and component = v_category.component for update;
  if v_state = 'quarantined' then raise exception 'El componente está en cuarentena.'; end if;
  insert into public.incidents(workstation_id, component, category_code, description,
    room_code, room_name, row_number, table_number, computer_code)
  values(v_pc.id, v_category.component, v_category.code, btrim(p_description),
    v_room.code, v_room.name, v_table.row_number, v_table.table_number, v_pc.computer_code)
  returning id into v_id;
  update public.workstation_components set status = 'issueReported', updated_at = now()
    where workstation_id = v_pc.id and component = v_category.component;
  insert into public.incident_history(incident_id, action, actor_id, actor_name, actor_role)
  values(v_id, 'Reporte creado', auth.uid(),
    (select display_name from public.profiles where id = auth.uid()), v_role);
  return v_id;
end;
$$;
create function public.scanuts_submit_report(
  p_token text, p_computer_code text, p_category_code text, p_description text default '')
returns uuid language sql security invoker set search_path = '' as $$
  select scanuts_private.submit_report(p_token, p_computer_code, p_category_code, p_description);
$$;

-- Operaciones permitidas: assign, status, escalate, component.
-- p_value: estado del reporte/componente. p_reason obligatorio en escalate/component.
create function scanuts_private.maintain_incident(
  p_incident_id uuid, p_action text, p_value text default null, p_reason text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_role public.scanuts_role := scanuts_private.actor_role();
  v_incident public.incidents; v_action text; v_status public.incident_state;
  v_component_status public.component_state;
begin
  if v_role not in ('technician', 'administrator') then raise exception 'Acceso de soporte requerido.'; end if;
  -- Orden de bloqueo: puesto antes que incidencia, igual que submit_report.
  perform 1 from public.workstations where id =
    (select workstation_id from public.incidents where id = p_incident_id) for update;
  select * into v_incident from public.incidents where id = p_incident_id for update;
  if not found then raise exception 'Incidencia no encontrada.'; end if;
  if p_action in ('component', 'escalate') and
      (p_reason is null or length(btrim(p_reason)) not between 1 and 500) then
    raise exception 'Escribe un motivo de entre 1 y 500 caracteres.';
  end if;
  case p_action
    when 'assign' then
      if v_incident.status in ('resolved', 'closed') then raise exception 'El reporte ya finalizó.'; end if;
      update public.incidents set assigned_technician_id = auth.uid(), status = 'assigned' where id = p_incident_id;
      v_action := 'Incidencia asignada al usuario de la sesión';
    when 'status' then
      if p_value is null then raise exception 'Indica el estado.'; end if;
      v_status := p_value::public.incident_state;
      if v_incident.status = 'closed' and v_status <> 'closed' then raise exception 'No se puede reabrir una incidencia cerrada.'; end if;
      if v_incident.status = v_status then return; end if;
      update public.incidents set status = v_status where id = p_incident_id;
      v_action := 'Estado del reporte: ' || p_value;
    when 'escalate' then
      if v_incident.status in ('resolved', 'closed') then raise exception 'Solo se escalan reportes pendientes.'; end if;
      if v_incident.escalated_to_administrator then return; end if;
      update public.incidents set escalated_to_administrator = true where id = p_incident_id;
      v_action := 'Escalada al administrador';
    when 'component' then
      if p_value is null then raise exception 'Indica el estado del componente.'; end if;
      v_component_status := p_value::public.component_state;
      update public.workstation_components set status = v_component_status, updated_at = now()
        where workstation_id = v_incident.workstation_id and component = v_incident.component;
      if v_component_status = 'quarantined' then
        update public.incidents set escalated_to_administrator = false
          where id = p_incident_id;
      end if;
      v_action := 'Estado del componente: ' || p_value;
    else raise exception 'Acción no permitida.';
  end case;
  update public.incidents set updated_at = now() where id = p_incident_id;
  insert into public.incident_history(incident_id, action, reason, actor_id, actor_name, actor_role)
    values(p_incident_id, v_action, btrim(p_reason), auth.uid(),
      (select display_name from public.profiles where id = auth.uid()), v_role);
end;
$$;
create function public.scanuts_maintain_incident(
  p_incident_id uuid, p_action text, p_value text default null, p_reason text default null)
returns void language sql security invoker set search_path = '' as $$
  select scanuts_private.maintain_incident(p_incident_id, p_action, p_value, p_reason);
$$;

create function scanuts_private.rotate_qr(p_room_id uuid)
returns text language plpgsql security definer set search_path = '' as $$
declare v_token text;
begin
  if scanuts_private.actor_role() <> 'administrator' then raise exception 'Acceso de administrador requerido.'; end if;
  update public.room_qr_tokens set token = encode(extensions.gen_random_bytes(32), 'hex'), rotated_at = now()
    where room_id = p_room_id returning token into v_token;
  if not found then raise exception 'Sala no encontrada.'; end if;
  return v_token;
end;
$$;
create function public.scanuts_rotate_qr(p_room_id uuid)
returns text language sql security invoker set search_path = '' as $$
  select scanuts_private.rotate_qr(p_room_id);
$$;

-- Resumen: cuenta puestos; excluye todo puesto con algún componente en cuarentena.
create function scanuts_private.resource_summary()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_result jsonb;
begin
  if scanuts_private.actor_role() <> 'administrator' then raise exception 'Acceso de administrador requerido.'; end if;
  with active as (
    select w.id, w.computer_code, r.name as room_name
    from public.workstations w join public.room_tables t on t.id = w.table_id
    join public.rooms r on r.id = t.room_id where r.enabled
      and not exists (select 1 from public.workstation_components c
        where c.workstation_id = w.id and c.status = 'quarantined')
  ) select jsonb_build_object('active_count', (select count(*) from active),
    'failures', (select coalesce(jsonb_agg(jsonb_build_object('room_name', a.room_name,
      'computer_code', a.computer_code) order by a.room_name, a.computer_code), '[]'::jsonb)
      from active a where exists(select 1 from public.workstation_components c
        where c.workstation_id = a.id and c.status in ('issueReported', 'underReview')))) into v_result;
  return v_result;
end;
$$;
create function public.scanuts_resource_summary()
returns jsonb language sql security invoker set search_path = '' as $$
  select scanuts_private.resource_summary();
$$;

-- Nadie recibe permiso EXECUTE implícito en las funciones de este script.
revoke all on all functions in schema scanuts_private from public, anon, authenticated;
grant execute on function scanuts_private.actor_role() to authenticated;
grant execute on function scanuts_private.room_map(text),
  scanuts_private.submit_report(text, text, text, text) to anon, authenticated;
grant execute on function scanuts_private.maintain_incident(uuid, text, text, text),
  scanuts_private.rotate_qr(uuid), scanuts_private.resource_summary() to authenticated;
revoke all on function public.scanuts_room_map(text),
  public.scanuts_submit_report(text, text, text, text),
  public.scanuts_maintain_incident(uuid, text, text, text),
  public.scanuts_rotate_qr(uuid), public.scanuts_resource_summary() from public, anon, authenticated;
grant execute on function public.scanuts_room_map(text),
  public.scanuts_submit_report(text, text, text, text) to anon, authenticated;
grant execute on function public.scanuts_maintain_incident(uuid, text, text, text),
  public.scanuts_rotate_qr(uuid), public.scanuts_resource_summary() to authenticated;

-- El catálogo es público; los eventos de datos internos solo llegan a soporte
-- autenticado que pase RLS. El invitado vuelve a consultar scanuts_room_map.
do $$
declare v_table text;
begin
  if not exists(select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
  foreach v_table in array array['rooms', 'room_tables', 'workstations', 'workstation_components', 'incidents', 'incident_history'] loop
    if not exists(select 1 from pg_publication_tables where pubname = 'supabase_realtime'
        and schemaname = 'public' and tablename = v_table) then
      execute format('alter publication supabase_realtime add table public.%I', v_table);
    end if;
  end loop;
end;
$$;

-- Guardar instantes como timestamptz (UTC). Presentar en Bogotá sin segundos:
-- select to_char(created_at at time zone 'America/Bogota', 'DD/MM/YYYY HH24:MI') from public.incidents;
commit;

-- ALTA DE USUARIOS (después, con tus dos correos y roles confirmados):
-- 1) Invitar/crear desde Authentication > Users o Admin API en un servidor.
-- 2) El trigger crea un perfil guest, nunca un administrador por metadatos.
-- 3) Desde SQL Editor, asignar el rol al UUID real de la cuenta:
-- update public.profiles set role = 'administrator', display_name = 'Nombre'
-- where id = 'UUID_REAL_DE_AUTH_USERS';
-- No insertar contraseñas en estas tablas ni usar service_role en Flutter.
