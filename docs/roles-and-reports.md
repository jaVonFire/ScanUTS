# Roles y reportes de hardware

## Permisos

- Invitado: acceso sin sesión desde QR, mapa con códigos y estados, reporte de Monitor, Teclado o Mouse. No accede a diagnósticos, responsables ni historial de soporte.
- Técnico: consulta mapas y reportes, toma incidencias con su identidad de sesión, revisa hardware, escala al administrador y puede poner componentes en cuarentena con confirmación y motivo obligatorio.
- Administrador: además administra salas, puestos y QR; tiene acceso a la preparación de invitaciones de usuarios y al resumen de recursos.

Las mutaciones de salas y reportes validan el rol en los controladores, además de las restricciones de las vistas. Estos controles de Flutter deben complementarse con autorización del servidor y políticas RLS cuando exista Supabase.

## Conteo y cuarentena

Un recurso del resumen es un computador/puesto, no cada periférico. «Recursos activos: X» cuenta los computadores no puestos en cuarentena, incluidos los que tienen una falla pendiente. Un computador con cualquier componente en cuarentena se excluye del total activo y del listado de fallas activas. Las fallas se listan una vez por computador, con sala y código de cuatro dígitos. Los reportes e historiales de cuarentena se conservan en la bandeja.

La cuarentena sigue siendo por componente: no cambia los estados de los demás periféricos ni impide reportarlos. El componente en cuarentena no admite reportes nuevos. Reactivar requiere motivo y vuelve a incluir el computador si no tiene otros componentes en cuarentena. Escalar crea una solicitud visible para el administrador; no aplica cuarentena automáticamente.

Cada cambio de mantenimiento registra actor, identificador, rol, motivo y fecha UTC. Todas las fechas mostradas usan Bogotá, UTC−05:00, con fecha y HH:mm sin segundos, aunque el teléfono use otra zona horaria.

## Catálogo y formulario

El invitado elige primero Monitor, Teclado o Mouse, luego una categoría de falla y una descripción opcional de hasta 500 caracteres. «Otra falla de hardware» exige descripción. Cambiar de componente reinicia la categoría. El catálogo también contiene las fallas de CPU/torre, reservadas al soporte autenticado.

## Conexión con Supabase

El cliente usa Supabase Auth y el repositorio remoto. Los datos de demostración quedaron exclusivamente en `test/support/`. Los permisos se verifican en controladores/vistas y en el servidor con RLS y funciones SQL. El ajuste `supabase/scanuts_connection_update.sql` habilita guardado transaccional, archivado y revisiones del mapa. Consultar `supabase/CONNECT.md` para el estado de las funciones de invitación y los enlaces móviles de Auth.

No se crean cuentas automáticamente al arrancar ni se fijan contraseñas en Flutter. Las invitaciones usan una Edge Function que valida el JWT y el rol de administrador antes de operar con credenciales de servidor. Las fechas e identidades de auditoría persistidas las decide PostgreSQL, no los valores enviados por el cliente.
