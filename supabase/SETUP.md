# Crear la base de datos de ScanUTS

1. Crea un proyecto Supabase con el plan Free.
2. En el proyecto nuevo, abre **SQL Editor > New query**.
3. Copia el contenido completo de `scanuts_schema.sql` y pulsa **Run**.
4. Comprueba que aparecen nueve tablas en **Table Editor**: profiles, rooms, room_qr_tokens, room_tables, workstations, workstation_components, failure_categories, incidents e incident_history.

El script se ejecuta una sola vez en un proyecto nuevo. No borra tablas ni intenta adaptar tablas existentes. `BEGIN`/`COMMIT` agrupan los cambios: si falla, revisa el error antes de repetirlo; si el editor indica que la transacción está abortada, ejecuta `ROLLBACK;` antes de volver a intentarlo. Al ejecutarse correctamente, las salas, puestos y reportes quedan vacíos; solo se carga el catálogo real de 38 categorías de hardware.

## Usuarios

Este SQL no crea las dos cuentas ni decide sus correos. Al confirmarlos, invita las cuentas desde **Authentication > Users** y asigna cada rol al UUID de Auth desde SQL Editor siguiendo los comentarios finales del script. El primer administrador se habilita desde SQL Editor; luego el servidor de invitaciones debe comprobar que quien invita es administrador. No se guardan contraseñas en `profiles`.

Los perfiles creados por Auth reciben `guest` por defecto, aunque alguien envíe un supuesto rol en sus metadatos. El invitado de QR no necesita crear una cuenta ni activar Anonymous Sign-ins. Para acceso solo por invitación, desactiva el registro público de usuarios en la configuración de Auth.

## Reglas de datos

- Cada sala nueva genera un token de 256 bits y una mesa inicial en cada una de sus dos filas. Las demás mesas se crean posteriormente. Para agregar puestos usa un `seat_number` libre entre 1 y 5: la restricción de unicidad limita a cinco puestos por mesa. Se permite que una mesa tenga cero puestos.
- Los identificadores son UUID generados por PostgreSQL, y los códigos de computador son texto de cuatro dígitos, conservando ceros iniciales. El repositorio remoto usa estos UUID; los identificadores de prueba solo existen en las pruebas.
- `workstation_components` se inicializa con los cuatro componentes al insertar un puesto. Los invitados reportan solo Monitor, Teclado y Mouse; CPU requiere soporte autenticado.
- El historial y las incidencias no admiten escritura directa desde Flutter. Las RPC guardan reporte, estado e historial en una transacción; toman la fecha del servidor y el actor de la sesión.
- Las políticas RLS permiten a técnicos/administradores leer los datos de soporte y al administrador editar la distribución. El invitado solo recibe los datos mínimos del mapa por token y el catálogo de fallas; no puede leer reportes, perfiles, tokens de otras salas ni el historial.
- La cuarentena se aplica a un componente. El resumen del administrador excluye todo computador con algún componente en cuarentena. El resto de sus componentes conserva su estado y puede seguir recibiendo reportes.

## Funciones disponibles para conectar Flutter después

| RPC | Uso |
| --- | --- |
| `scanuts_room_map(p_token)` | Mapa público por token QR, sin información interna. |
| `scanuts_submit_report(p_token, p_computer_code, p_category_code, p_description)` | Crear reporte; devuelve el UUID de referencia. |
| `scanuts_maintain_incident(p_incident_id, p_action, p_value, p_reason)` | Soporte: `assign`, `status`, `escalate`, `component`. |
| `scanuts_rotate_qr(p_room_id)` | Administrador: rotar token e invalidar el anterior. |
| `scanuts_resource_summary()` | Administrador: total activo y lista de equipos con falla. |

Ejemplos de valores: `p_action = 'status'` con `p_value = 'underReview'`; `p_action = 'component'` con `p_value = 'quarantined'` y motivo obligatorio; `p_action = 'escalate'` con motivo obligatorio. Los nombres de roles, componentes y estados coinciden con los enums de Dart.

Realtime publica cambios de salas, mesas, puestos, componentes, reportes e historial para soporte sujeto a RLS. No se publica la tabla de tokens QR. El mapa del invitado debe actualizarse volviendo a consultar su RPC; no recibe eventos privados de reportes.

Mantén `scanuts_private` fuera de los esquemas expuestos de la API. Las funciones de ese esquema validan el rol o el token antes de operar y fijan `search_path`; las RPC públicas solo actúan como wrappers con los permisos del llamador.

Las fechas son `timestamptz`, no texto ni horas locales. La app las muestra en Bogotá. Para consultar desde SQL:

```sql
select id,
       to_char(created_at at time zone 'America/Bogota', 'DD/MM/YYYY HH24:MI') as fecha_bogota
from public.incidents
order by created_at desc;
```

Crear las tablas no conecta automáticamente la app. El cliente remoto ya está implementado y configurado; consulta CONNECT.md para aplicar también el ajuste SQL de conexión, desplegar la función de invitaciones y configurar el callback móvil. Las claves secretas de administración permanecen en el servidor. El envío por invitación requiere configurar las URLs de retorno y el correo de Auth.

El usuario confirmó la aplicación del esquema y del ajuste de conexión en Supabase. Se hicieron comprobaciones públicas reales sin crear datos; la sesión autenticada y las escrituras deben validarse desde la app. Antes de datos reales, probar como invitado, técnico y administrador, especialmente creación de reportes, rotación QR, exclusión por cuarentena y denegación de accesos ajenos al rol.
