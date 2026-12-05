# ScanUTS

Aplicación Flutter para reportar y gestionar fallas de hardware en salas de cómputo, con Supabase Auth, PostgreSQL y Realtime.

## Ejecutar

Requiere Flutter 3.44 o superior y Dart 3.13.5 o superior.

```sh
flutter pub get
flutter run
```

La URL y clave pública del proyecto están en `lib/core/config/supabase_config.dart`. Se pueden reemplazar mediante `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` con `--dart-define`. No son contraseñas de usuarios ni conceden permisos administrativos: la autorización depende de Auth y RLS. No incorporar claves secretas de Supabase al cliente.

## Configuración del servidor

El ajuste SQL y el callback móvil fueron confirmados por el usuario. Las comprobaciones públicas reales del SDK pasaron sin crear datos. Queda validar desde un dispositivo el ingreso de las cuentas, el guardado de mapas y el envío de invitaciones por correo.


El esquema inicial ya preparado está en `supabase/scanuts_schema.sql`. Si el proyecto ya lo tiene aplicado, **no volver a ejecutar ese esquema inicial**. Ejecutar el ajuste `supabase/scanuts_connection_update.sql` para habilitar el contrato remoto actual. Los pasos de despliegue y autenticación móvil están en `supabase/CONNECT.md`.

El ajuste mantiene perfiles y datos. Añade guardado transaccional del mapa, confirmación pública de reportes, archivado de puestos con historial y control de revisión para evitar sobrescribir mapas modificados desde otro dispositivo.

## Flujo y permisos

- Invitado: escanea un QR y reporta fallas de Monitor, Teclado o Mouse sin cuenta. Recibe solo el mapa autorizado y una referencia de su reporte.
- Técnico: revisa mapas, se asigna reportes y gestiona estados, escalamiento y cuarentena por componente.
- Administrador: además edita salas y puestos, rota QR, ve el resumen de recursos y puede invitar usuarios mediante la Edge Function configurada (`swift-processor` en este proyecto).

Las cuentas se validan contra Supabase Auth y sus permisos se leen desde `profiles`. No existen credenciales de demostración en el flujo principal. Los datos de prueba están exclusivamente en `test/support/`.

## Arquitectura y sincronización

Se mantiene MVC: `models`, `controllers`, `repositories`, `services`, `views` y `widgets`. `SupabaseScanUtsRepository` transforma datos remotos sin enviar fechas o identidades de auditoría del cliente como autoridad. Las RPC guardan incidencia, historial y componente en una transacción.

`SupabaseSyncService` escucha cambios de PostgreSQL para soporte, refresca la información al volver a la app y realiza una consulta de respaldo cada 15 segundos. El invitado refresca únicamente su mapa mediante el token del QR, sin suscripciones a datos internos. Los perfiles se revalidan periódicamente; las políticas RLS siguen siendo la autoridad del servidor.

Las fechas se guardan en UTC y se muestran como fecha y HH:mm de Bogotá. La app necesita conexión para leer y escribir; no simula guardados sin red ni agrega datos ficticios si el servidor falla.

## Verificación

```sh
flutter analyze
flutter test
```

Las pruebas cubren tamaños de pantalla, roles, cuarentena, fechas de Bogotá y el contrato HTTP del repositorio. Las pruebas de contrato usan respuestas controladas en `test/`; no crean datos ni usuarios en el proyecto remoto. La verificación de acceso real con contraseña se realiza desde la app, sin compartir contraseñas en el chat.

Las dependencias de la aplicación se obtienen de pub.dev: `supabase_flutter`, `mobile_scanner`, `qr_flutter`, `shared_preferences` y `share_plus`.
