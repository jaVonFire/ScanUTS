# Diseño de ScanUTS

Material 3 compartido en Android e iOS, con acento azul petróleo derivado del tema existente. Superficies tonales sin bordes repetidos, tipografía con jerarquía y controles de al menos 48 píxeles lógicos. La plataforma conserva sus transiciones de navegación predeterminadas de Flutter.

El inicio conserva el escáner como acción principal y añade una instrucción breve y acceso visible a soporte. El error de cámara ocupa su propio espacio desplazable; no queda detrás del marco de lectura. El acceso a soporte tiene encabezado, formulario y acción principal diferenciados. Las tarjetas de componentes usan icono tonal, nombre, descripción y estado; las métricas de soporte se compactan para acercar los reportes al primer vistazo.

El tema compartido alcanza también salas, mapa, editor, reportes, detalles, QR y ajustes. Se reserva margen inferior en salas para el botón flotante. SafeArea protege los laterales y el indicador inferior, incluido iOS, y el acceso permite cerrar el teclado al desplazar el formulario. No se reemplazan los estilos Material por Cupertino.

Las capturas de esta carpeta proceden de Flutter widget tests a 390 × 844 con texto al 150 %. Para hacerlas legibles se cargó temporalmente Segoe UI del sistema y Material Icons. Son evidencia de composición, no una reproducción tipográfica exacta de Android/iOS. El área negra del escáner corresponde a una cámara sin hardware en el entorno de pruebas; no prueba la lectura de QR ni los permisos reales.

No se añadieron dependencias ni animaciones decorativas. Se conservan las respuestas de pulsación, foco y transiciones de los controles Material y la navegación de Flutter.

Una revisión visual independiente recomendó compactar los contadores y las tarjetas de componentes, subir el formulario de acceso y abreviar la búsqueda. Se aplicaron estos ajustes y se regeneraron las capturas. El análisis estático y las tres pruebas existentes pasaron; la prueba adaptable recorre 15 vistas en siete tamaños con texto al 150 %. No se validaron en hardware iOS la cámara, el teclado ni los gestos.
