# Completar la conexión de ScanUTS

## 1. Actualizar las funciones del proyecto existente

Estado confirmado: el usuario aplicó el ajuste SQL y registró el callback móvil. Las consultas públicas reales con el SDK validaron el catálogo de 38 categorías, el rechazo de QR inválidos y la denegación de acceso a perfiles/reportes/historial. El endpoint de invitaciones rechazó correctamente una petición sin sesión. No se probaron contraseñas de usuarios ni se enviaron invitaciones desde esta sesión.


En Supabase → SQL Editor ejecuta **scanuts_connection_update.sql** completo. No repitas el esquema inicial. El ajuste conserva los perfiles y roles ya asignados. Solo después de aplicar ese ajuste estarán disponibles el guardado de mapas y las confirmaciones de reportes de esta versión.

Los puestos eliminados del mapa se archivan para conservar el historial. Sus códigos siguen reservados. No se puede cambiar o quitar un puesto con reportes pendientes. Se crean los cuatro componentes automáticamente al añadir un puesto.

## 2. Comprobar cuentas

Las dos cuentas confirmadas por el usuario deben existir en Authentication → Users y tener role `administrator` y enabled `true` en `profiles`. Sus contraseñas se establecen desde Auth; la app ya no admite el acceso local del antiguo README. No crear filas manuales en `auth.users` ni guardar contraseñas en `profiles`.

## 3. Enlaces de invitación y recuperación

En Authentication → URL Configuration → Redirect URLs agrega exactamente:

```text
co.scanuts.app://auth-callback
```

Android e iOS ya tienen registrado ese esquema. La app incluye una pantalla para establecer contraseña al aceptar una invitación o abrir un enlace de recuperación. El flujo por correo debe comprobarse en un dispositivo con la app instalada. Para web se debe configurar posteriormente una URL HTTPS del sitio desplegado; este callback está preparado para la app móvil.

## 4. Invitaciones desde la app

El endpoint confirmado de este proyecto es `https://plmtdnixcxnbnpwnuopa.supabase.co/functions/v1/swift-processor`. El nombre real de despliegue es `swift-processor`; el directorio local `functions/invite-user/` contiene su código. La app lo lee desde `SupabaseConfig.inviteFunction` y permite sustituirlo con `SUPABASE_INVITE_FUNCTION` si cambia en otro entorno.


En Edge Functions crea/despliega una función llamada **swift-processor** desde el editor de Supabase, pegando `functions/invite-user/index.ts`. La función no usa dependencias npm. Mantén la verificación JWT activada (`verify_jwt = true`); el código también valida la sesión contra Auth y comprueba en `profiles` que el solicitante sea un administrador habilitado.

Supabase proporciona las credenciales de servidor a la función mediante sus variables de entorno. No copies claves secretas al proyecto Flutter ni al chat. La función usa el secreto solo en el servidor para invitar y asignar el rol; si la asignación falla, informa que el perfil necesita revisión en el panel.

Configura el correo SMTP de Supabase para enviar invitaciones a destinatarios externos. El servicio de correo de prueba de Supabase tiene restricciones y no garantiza ese envío. La app mostrará el error si la función no está desplegada o no puede enviar la invitación; no simula el alta.

## 5. Ejecutar y validar

1. Ejecuta `flutter pub get` y `flutter run`.
2. Inicia sesión con una cuenta real y revisa que el panel corresponda a su rol.
3. Crea una sala con puestos de cuatro dígitos y comprueba desde otro dispositivo que persiste al cerrar/reabrir la app.
4. Escanea el QR como invitado y envía un reporte. Debe llegar a la bandeja de soporte con hora de Bogotá y referencia de servidor.
5. Asigna, escala, cambia estados y aplica cuarentena. Comprueba el historial y la exclusión del computador en el resumen activo. La cuarentena no cambia los otros componentes.
6. Rota el QR y comprueba que el token anterior deja de resolver el mapa.
7. Cierra sesión y verifica que las vistas protegidas dejan de mostrar datos internos. Un invitado no puede consultar tablas privadas directamente.

Si Flutter en Windows indica que necesita soporte de enlaces simbólicos, activa el modo de desarrollador de Windows y vuelve a ejecutar `flutter pub get`. No es una instalación adicional de paquetes del proyecto.

La URL y clave pública se comprobaron por HTTP: el catálogo respondió y la tabla de perfiles rechazó la consulta sin sesión. Eso no comprueba las contraseñas de las cuentas ni el envío de correo. La app requiere el ajuste SQL y el despliegue de la función para completar todas las operaciones; la clave pública no permite aplicarlos desde la API de datos.
