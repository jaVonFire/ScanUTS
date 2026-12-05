-- ScanUTS: ejecutar DESPUÉS de scanuts_schema.sql, en SQL Editor.
-- Conserva perfiles, roles y reportes existentes. No crea cuentas de prueba.
begin;

alter table public.rooms add column if not exists revision bigint not null default 0;
alter table public.room_tables add column if not exists active boolean not null default true;
alter table public.workstations add column if not exists active boolean not null default true;
alter table public.incidents add column if not exists room_id uuid references public.rooms(id);
update public.incidents i set room_id = t.room_id from public.workstations w
  join public.room_tables t on t.id = w.table_id where i.workstation_id = w.id and i.room_id is null;
alter table public.incidents alter column room_id set not null;

-- Los puestos y mesas con historial se archivan, no se borran físicamente.
alter table public.room_tables drop constraint if exists room_tables_room_id_row_number_table_number_key;
create unique index if not exists scanuts_active_table_position
  on public.room_tables(room_id, row_number, table_number) where active;
alter table public.workstations drop constraint if exists workstations_table_id_seat_number_key;
create unique index if not exists scanuts_active_seat
  on public.workstations(table_id, seat_number) where active;
alter table public.workstations drop constraint if exists workstations_computer_code_key;
alter table public.workstations add constraint workstations_computer_code_key unique(computer_code) deferrable initially immediate;

create or replace function scanuts_private.incident_location()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  select t.room_id into new.room_id from public.workstations w
    join public.room_tables t on t.id = w.table_id where w.id = new.workstation_id;
  return new;
end;
$$;
drop trigger if exists scanuts_incident_location on public.incidents;
create trigger scanuts_incident_location before insert on public.incidents
for each row execute function scanuts_private.incident_location();

create or replace function scanuts_private.protect_room_rows()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if new.room_id <> old.room_id or new.row_number <> old.row_number then
      raise exception 'Crea una mesa nueva en la fila destino.';
    end if;
    if new.active or not old.active then return new; end if;
  end if;
  if old.active then
    perform 1 from public.rooms where id = old.room_id for update;
    if (select count(*) from public.room_tables
        where room_id = old.room_id and row_number = old.row_number and active) <= 1 then
      raise exception 'Cada fila debe conservar al menos una mesa activa.';
    end if;
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

create or replace function scanuts_private.protect_pending_workstation()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if new.table_id = old.table_id and new.computer_code = old.computer_code and new.active = old.active then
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

-- Nadie edita una distribución parcialmente a través de varias peticiones HTTP.
revoke insert, update, delete on public.rooms, public.room_tables, public.workstations from authenticated;
drop policy if exists tables_read on public.room_tables;
drop policy if exists tables_admin_write on public.room_tables;
create policy tables_read on public.room_tables for select to authenticated
using (active and (select scanuts_private.actor_role()) in ('technician', 'administrator'));
drop policy if exists workstations_read on public.workstations;
drop policy if exists workstations_admin_write on public.workstations;
create policy workstations_read on public.workstations for select to authenticated
using (active and (select scanuts_private.actor_role()) in ('technician', 'administrator'));

create or replace function scanuts_private.save_room(p_room_id uuid, p_definition jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_room public.rooms; v_table jsonb; v_pc jsonb;
  v_table_id uuid; v_pc_id uuid; v_requested_id uuid;
  v_tables uuid[] := '{}'; v_pcs uuid[] := '{}'; v_existing_pcs uuid[];
  v_code text := upper(btrim(p_definition ->> 'code'));
  v_name text := btrim(p_definition ->> 'name');
begin
  if scanuts_private.actor_role() <> 'administrator' then raise exception 'Acceso de administrador requerido.'; end if;
  if v_code is null or v_code !~ '^[A-Z0-9]{1,30}$' or v_name is null or length(v_name) not between 1 and 120 then
    raise exception 'Código o nombre de sala no válido.';
  end if;
  if jsonb_typeof(p_definition -> 'tables') is distinct from 'array' then raise exception 'Distribución no válida.'; end if;
  if not exists(select 1 from jsonb_array_elements(p_definition -> 'tables') t where (t ->> 'row_number')::int = 1)
     or not exists(select 1 from jsonb_array_elements(p_definition -> 'tables') t where (t ->> 'row_number')::int = 2) then
    raise exception 'Debes configurar las dos filas.';
  end if;
  -- Serializar cambios de inventario y diferir unicidad para intercambios de códigos.
  perform pg_advisory_xact_lock(834471930);
  set constraints public.workstations_computer_code_key deferred;
  if p_room_id is null then
    insert into public.rooms(code, name) values(v_code, v_name) returning * into v_room;
  else
    select * into v_room from public.rooms where id = p_room_id for update;
    if not found then raise exception 'Sala no encontrada.'; end if;
    if (p_definition ->> 'revision')::bigint is distinct from v_room.revision then
      raise exception 'El mapa cambió en otro dispositivo. Vuelve a abrirlo antes de guardar.';
    end if;
  end if;
  select coalesce(array_agg((p ->> 'id')::uuid) filter(where p ->> 'id' is not null), '{}'::uuid[])
    into v_existing_pcs from jsonb_array_elements(p_definition -> 'tables') t
    cross join lateral jsonb_array_elements(t -> 'workstations') p;
  update public.workstations w set active = false
    where w.active and not(w.id = any(v_existing_pcs)) and w.table_id in
      (select id from public.room_tables where room_id = v_room.id);

  for v_table in select value from jsonb_array_elements(p_definition -> 'tables') loop
    if (v_table ->> 'row_number')::int not in (1,2) or (v_table ->> 'table_number')::int < 1
        or jsonb_typeof(v_table -> 'workstations') is distinct from 'array'
        or jsonb_array_length(v_table -> 'workstations') > 5 then
      raise exception 'Mesa no válida: dos filas y máximo cinco puestos por mesa.';
    end if;
    v_requested_id := (v_table ->> 'id')::uuid;
    v_table_id := null;
    if v_requested_id is not null then
      select id into v_table_id from public.room_tables where id = v_requested_id
        and room_id = v_room.id and active and row_number = (v_table ->> 'row_number')::int;
      if not found then raise exception 'La mesa no pertenece a esta sala/fila.'; end if;
    else
      select id into v_table_id from public.room_tables where room_id = v_room.id and active
        and row_number = (v_table ->> 'row_number')::int and table_number = (v_table ->> 'table_number')::int;
    end if;
    if v_table_id is null then
      insert into public.room_tables(room_id, row_number, table_number)
        values(v_room.id, (v_table ->> 'row_number')::int, (v_table ->> 'table_number')::int) returning id into v_table_id;
    else
      update public.room_tables set table_number = (v_table ->> 'table_number')::int where id = v_table_id;
    end if;
    if v_table_id = any(v_tables) then raise exception 'No repitas una mesa.'; end if;
    v_tables := array_append(v_tables, v_table_id);
    for v_pc in select value from jsonb_array_elements(v_table -> 'workstations') order by (value ->> 'seat_number')::int loop
      v_pc_id := (v_pc ->> 'id')::uuid;
      if v_pc_id is null then
        insert into public.workstations(table_id, computer_code, seat_number)
          values(v_table_id, v_pc ->> 'computer_code', (v_pc ->> 'seat_number')::int) returning id into v_pc_id;
      else
        if not exists(select 1 from public.workstations w join public.room_tables t on t.id = w.table_id
            where w.id = v_pc_id and t.room_id = v_room.id and w.active) then
          raise exception 'El puesto no pertenece al mapa activo de esta sala.';
        end if;
        update public.workstations set table_id = v_table_id, computer_code = v_pc ->> 'computer_code',
          seat_number = (v_pc ->> 'seat_number')::int where id = v_pc_id;
      end if;
      if v_pc_id = any(v_pcs) then raise exception 'No repitas un puesto.'; end if;
      v_pcs := array_append(v_pcs, v_pc_id);
    end loop;
  end loop;
  update public.room_tables set active = false where room_id = v_room.id and active and not(id = any(v_tables));
  update public.rooms set code = v_code, name = v_name, revision = revision + 1 where id = v_room.id;
  set constraints public.workstations_computer_code_key immediate;
  return v_room.id;
end;
$$;
create or replace function public.scanuts_save_room(p_room_id uuid, p_definition jsonb)
returns uuid language sql security invoker set search_path = '' as $$
  select scanuts_private.save_room(p_room_id, p_definition);
$$;

-- La confirmación pública incluye solo referencia y fecha del servidor.
create or replace function scanuts_private.submit_report_v2(
  p_room_id uuid, p_token text, p_computer_code text, p_category_code text, p_description text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_token text := p_token; v_id uuid; v_result jsonb;
begin
  if scanuts_private.actor_role() in ('technician', 'administrator') and p_room_id is not null then
    select token into v_token from public.room_qr_tokens where room_id = p_room_id;
  end if;
  v_id := scanuts_private.submit_report(v_token, p_computer_code, p_category_code, p_description);
  select jsonb_build_object('id', id, 'created_at', created_at) into v_result from public.incidents where id = v_id;
  return v_result;
end;
$$;
create or replace function public.scanuts_submit_report_v2(
  p_room_id uuid, p_token text, p_computer_code text, p_category_code text, p_description text)
returns jsonb language sql security invoker set search_path = '' as $$
  select scanuts_private.submit_report_v2(p_room_id, p_token, p_computer_code, p_category_code, p_description);
$$;

create or replace function scanuts_private.room_map(p_token text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_room public.rooms; v_result jsonb;
begin
  select r.* into v_room from public.rooms r
  join public.room_qr_tokens q on q.room_id = r.id
  where q.token = p_token and r.enabled;
  if not found then raise exception 'QR no válido o sala no disponible.'; end if;
  select jsonb_build_object('id', v_room.id, 'code', v_room.code, 'name', v_room.name, 'revision', v_room.revision,
    'tables', coalesce(jsonb_agg(jsonb_build_object(
      'id', t.id, 'row_number', t.row_number, 'table_number', t.table_number,
      'workstations', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', w.id, 'computer_code', w.computer_code, 'seat_number', w.seat_number,
        'component_statuses', (select jsonb_object_agg(c.component::text, c.status::text)
          from public.workstation_components c where c.workstation_id = w.id)
      ) order by w.seat_number), '[]'::jsonb) from public.workstations w where w.table_id = t.id and w.active)
    ) order by t.row_number, t.table_number), '[]'::jsonb)) into v_result
  from public.room_tables t where t.room_id = v_room.id and t.active;
  return v_result;
end;
$$;

create or replace function scanuts_private.submit_report(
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
    where t.room_id = v_room.id and t.active and w.active and w.computer_code = p_computer_code for update of w;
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

create or replace function scanuts_private.resource_summary()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_result jsonb;
begin
  if scanuts_private.actor_role() <> 'administrator' then raise exception 'Acceso de administrador requerido.'; end if;
  with active as (
    select w.id, w.computer_code, r.name as room_name
    from public.workstations w join public.room_tables t on t.id = w.table_id
    join public.rooms r on r.id = t.room_id where r.enabled and t.active and w.active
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

revoke all on function scanuts_private.save_room(uuid, jsonb),
  scanuts_private.submit_report_v2(uuid, text, text, text, text),
  scanuts_private.incident_location() from public, anon, authenticated;
grant execute on function scanuts_private.save_room(uuid, jsonb) to authenticated;
grant execute on function scanuts_private.submit_report_v2(uuid, text, text, text, text) to anon, authenticated;
revoke all on function public.scanuts_save_room(uuid, jsonb),
  public.scanuts_submit_report_v2(uuid, text, text, text, text) from public, anon, authenticated;
grant execute on function public.scanuts_save_room(uuid, jsonb) to authenticated;
grant execute on function public.scanuts_submit_report_v2(uuid, text, text, text, text) to anon, authenticated;

-- Profiles se publica para revocaciones/cambios de rol; RLS sigue aplicando.
do $$ begin
  if not exists(select 1 from pg_publication_tables where pubname = 'supabase_realtime'
      and schemaname = 'public' and tablename = 'profiles') then
    alter publication supabase_realtime add table public.profiles;
  end if;
end; $$;

commit;
