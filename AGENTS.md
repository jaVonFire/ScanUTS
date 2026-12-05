# ScanUTS: reglas para agentes

## Proyecto y tecnología

- ScanUTS es una aplicación Flutter/Dart con arquitectura MVC. Conserva la separación entre models, controllers, services, repositories, views y widgets.
- Las dependencias de la app deben ser paquetes Flutter/Dart publicados en pub.dev. Los ejemplos de las skills en CSS, SwiftUI, React Native o Jetpack Compose se traducen a Flutter; no cambian la tecnología del proyecto ni autorizan instalar sus herramientas.
- Antes de cambiar una pantalla, revisa su implementación y los requisitos del proyecto. Esta instalación de skills no autoriza rediseñar la app por sí sola.

## Selección obligatoria de plataforma visual

Para solicitudes de diseño, componentes o rediseño:

| Solicitud del usuario | Skills que se deben leer y seguir |
| --- | --- |
| iOS, Apple o Cupertino | `.agents/skills/apple-design/SKILL.md` + `.agents/skills/mobile-app-design/SKILL.md` |
| Android, Material o Material Design 3 | `.agents/skills/mobile-android-design/SKILL.md` + `.agents/skills/mobile-app-design/SKILL.md` |
| Sistema de marca propio | `.agents/skills/ui-ux-pro-max/SKILL.md` + `.agents/skills/mobile-app-design/SKILL.md` |
| Iteración visual, comparación de propuestas o pulido mediante capturas | Añadir `.agents/skills/oil-ui/SKILL.md` al conjunto de la plataforma elegida |

Si el proyecto es multiplataforma y el usuario no ha elegido plataforma o sistema visual para la tarea actual, preguntar antes de diseñar: **¿Quieres estética iOS/Cupertino, Android/Material 3 o un sistema de marca propio?** Esperar la respuesta antes de implementar decisiones visuales dependientes de esa elección. Una elección explícita vigente en la conversación no requiere repetir la pregunta. No inferirla del dispositivo conectado ni del tema Material existente.

## Separación de reglas iOS y Android

- No cargar ni combinar `apple-design` y `mobile-android-design` para una misma variante visual. Si se solicitan ambas plataformas, trabajar variantes separadas y mantener explícito a cuál pertenece cada componente.
- `mobile-app-design` contiene pautas de ambas plataformas: usar su ergonomía y accesibilidad comunes y leer solo la referencia de la plataforma elegida (`references/ios-guidelines.md` o `references/android-guidelines.md`). Consultar `references/platform-differences.md` únicamente para comparar o implementar variantes.
- Para iOS, aplicar Human Interface Guidelines y componentes Cupertino, navegación, gestos, tipografía y áreas seguras correspondientes. `apple-design` aporta principios de movimiento Apple adaptados originalmente a la web; contrastar decisiones nativas con https://developer.apple.com/design/human-interface-guidelines/.
- Para Android, aplicar Material Design 3 con los componentes Material de Flutter, objetivos táctiles de al menos 48 dp y patrones Android. Referencias oficiales: https://m3.material.io/ y https://developer.android.com/design/ui/mobile/guides.
- Para marca propia, usar `ui-ux-pro-max` para colores, tipografía, jerarquía y tokens, consultando su stack Flutter. Conservar accesibilidad y comportamiento del sistema operativo. No introducir componentes iOS o Android solo por una recomendación de paleta.
- Las recomendaciones de `ui-ux-pro-max` y `oil-ui` complementan el sistema elegido; no sustituyen las reglas de plataforma. Los requisitos explícitos de ScanUTS, como las dos filas con desplazamiento horizontal del mapa, prevalecen sobre recomendaciones genéricas de composición.
- Mantener adaptación a pantallas pequeñas, texto ampliado, teclado, modo claro/oscuro, lectores de pantalla y movimiento reducido. Evitar alturas rígidas que corten contenido y botones sin etiquetas accesibles.

## Skills instaladas y procedencia

- `apple-design`: emilkowalski/skills, `skills/apple-design`.
- `mobile-android-design`: wshobson/agents, `plugins/ui-design/skills/mobile-android-design`.
- `ui-ux-pro-max`: nextlevelbuilder/ui-ux-pro-max-skill, `.claude/skills/ui-ux-pro-max`. Este es el nombre de invocación; `ui-ux-pro-max-skill` es el nombre del repositorio.
- `mobile-app-design`: versión completa de awesome-skills/mobile-app-design, referenciada por el catálogo podo/design-agent-skills. Se normalizó su nombre y metadatos para Codex; conserva referencias, ejemplos y scripts del origen.
- `oil-ui`: oil-oil/oil-ui, raíz del repositorio.

Leer las skills solo cuando correspondan a la tarea. Instalar o revisar estos archivos no equivale a invocar su flujo de diseño. Ejecutar scripts auxiliares solo cuando sean pertinentes y después de revisar qué hacen; no instalar herramientas ni ejecutar comprobaciones remotas o promociones por el mero hecho de abrir una skill.
