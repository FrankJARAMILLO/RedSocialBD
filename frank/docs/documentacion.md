# Base de datos para una red social — Documentación

Motor: **MySQL 8** (la versión equivalente en PostgreSQL está en `version_postgresql/`).

## 1. Universo del discurso

Se desea construir la base de datos de una **red social universitaria** en la que las personas se
registran, publican contenido, interactúan con las publicaciones de otros y se comunican en privado.

- Una **persona usuaria** se registra con nombre, apellido, correo electrónico (único), contraseña,
  fecha de nacimiento y, de forma opcional, género, biografía y ciudad de residencia. La contraseña
  **nunca** se almacena en texto plano: se guarda un hash con sal. Para registrarse se exige una edad
  mínima de 13 años. Una cuenta puede desactivarse sin borrar su historial.
- Cada **ciudad** pertenece a un único **país**; un país tiene muchas ciudades y en una ciudad viven
  muchos usuarios.
- Un usuario puede crear muchas **publicaciones**. Cada publicación tiene un único autor, un contenido,
  una fecha y una privacidad: *pública* (la ve cualquiera) o *solo amigos*.
- Un usuario puede **comentar** muchas publicaciones y una publicación puede tener muchos comentarios.
  Cada comentario pertenece a un único usuario y a una única publicación.
- Un usuario puede dar **"me gusta"** a muchas publicaciones y una publicación puede recibir muchos
  "me gusta", pero **un usuario solo puede dar un "me gusta" a la misma publicación**.
- Dos usuarios pueden ser **amigos**. La amistad comienza con una **solicitud** que un usuario envía a
  otro y que queda *pendiente* hasta que es *aceptada* o *rechazada*. Entre dos personas solo puede
  existir una relación de amistad (sin importar quién la envió) y nadie puede ser amigo de sí mismo.
- Un usuario puede enviar **mensajes privados** a otro usuario; cada mensaje tiene un emisor, un
  receptor, un contenido, una fecha y un indicador de leído.
- El sistema genera **notificaciones** para un usuario destinatario (solicitudes de amistad,
  comentarios, "me gusta", mensajes y avisos). Un usuario puede enviar un **aviso a todos sus amigos**;
  esos avisos quedan en una **cola de correo** para ser enviados por correo electrónico.
- Cada vez que un usuario inicia sesión se registra la **sesión** (fecha e IP). Con las sesiones y las
  acciones (publicar, comentar, dar "me gusta", enviar mensajes) se calculan los **usuarios activos**.
- Cuando se elimina una publicación se eliminan también sus comentarios y "me gusta". Cuando se
  elimina un usuario se elimina todo su contenido.

## 2. Entidades y relaciones

| Relación | Cardinalidad | Implementación |
|---|---|---|
| País — Ciudad | 1 : N | `ciudades.pais_id` |
| Ciudad — Usuario | 1 : N (opcional) | `usuarios.ciudad_id` |
| Usuario — Publicación | 1 : N | `publicaciones.usuario_id` |
| Usuario — Comentario — Publicación | N : M con atributos | tabla `comentarios` |
| Usuario — Me gusta — Publicación | N : M | tabla `me_gusta`, `UNIQUE (publicacion_id, usuario_id)` |
| Usuario — Amistad — Usuario | N : M recursiva | tabla `amistades` + `UNIQUE (par_menor, par_mayor)` |
| Usuario — Mensaje — Usuario | N : M recursiva | tabla `mensajes` (`emisor_id`, `receptor_id`) |
| Usuario — Notificación | 1 : N | `notificaciones.usuario_id` (destino) y `origen_usuario_id` |
| Usuario — Sesión | 1 : N | `sesiones.usuario_id` |

El diagrama está como imagen en [`DER.png`](DER.png) y como código en [`DER.mmd`](DER.mmd) (se
visualiza en la página **Modelo BD** del programa, en `DER.html` o en <https://mermaid.live>). También
se puede redibujar en el programa **Dia** (hoja de figuras *Base de datos*) o generarlo en MySQL
Workbench con *Database → Reverse Engineer*.

## 3. Normalización

- **1FN**: todos los atributos son atómicos. La ubicación no se guarda como un texto libre
  ("Bogotá, Colombia") sino como una referencia a `ciudades`; los "me gusta" y amigos no se guardan
  como listas dentro del usuario sino en tablas propias.
- **2FN**: todas las tablas usan una clave primaria simple (`id`), por lo que no hay dependencias
  parciales. En las tablas de relación (`me_gusta`, `amistades`) la clave natural compuesta se protege
  con restricciones `UNIQUE`.
- **3FN**: no hay dependencias transitivas. El país depende de la ciudad, por eso el usuario solo
  guarda `ciudad_id` y el país se obtiene con un `JOIN`. Los conteos (número de "me gusta", de amigos,
  de comentarios) **no se almacenan**: se calculan en las vistas, así nunca quedan desactualizados.
  El correo del destinatario de una notificación tampoco se repite: la vista `vw_cola_correos` lo
  obtiene de `usuarios`. Las columnas `par_menor`/`par_mayor` de `amistades` son **generadas**
  (calculadas por MySQL, no se escriben), así que no introducen redundancia.

## 4. Seguridad

- Contraseñas cifradas **dentro de la base de datos**: `fn_hash_contrasena` aplica SHA-512 con una
  **sal aleatoria por usuario** (`RANDOM_BYTES`) y **1000 iteraciones** (estiramiento de clave). Se
  guardan `contrasena_hash` y `contrasena_sal`; nunca la clave.
- La autenticación se hace en MySQL con `fn_autenticar(correo, clave)`.
- Ninguna vista expone el hash ni la sal. El rol `rol_consulta_red_social` solo puede leer las
  **vistas**, no las tablas.
- Restricciones de integridad: claves foráneas, `CHECK` (formato de correo, género, privacidad,
  estados, contenido no vacío) y **triggers** que impiden ser amigo de uno mismo o enviarse mensajes a
  uno mismo (MySQL no permite `CHECK` sobre columnas con `ON DELETE CASCADE`).
- Validaciones de negocio en los procedimientos con `SIGNAL` (edad mínima, contraseña mínima, correo
  duplicado, solo el autor elimina su publicación).
- El programa usa **consultas parametrizadas** (nunca concatena datos del usuario en el SQL), lo que
  evita la inyección SQL.

## 5. Escalabilidad

- Motor **InnoDB** (transacciones, bloqueo por fila, claves foráneas) y `utf8mb4` (todos los idiomas y
  emojis).
- Claves `BIGINT AUTO_INCREMENT` en las tablas que más crecen.
- Las tablas de mayor volumen (`publicaciones`, `me_gusta`, `sesiones`, `notificaciones`) pueden
  particionarse por fecha (`PARTITION BY RANGE`) sin cambiar las vistas ni el programa.
- La cola de correo (`estado_correo = 'pendiente'`) desacopla el envío de correos de la base de datos:
  un proceso externo puede enviarlos sin bloquear a los usuarios.

## 6. Optimización

| Índice | Para qué sirve |
|---|---|
| `uq_usuarios_correo` (único) | Inicio de sesión; la intercalación `_ci` lo hace insensible a mayúsculas |
| `ix_usuarios_nombre`, `ix_usuarios_apellido` | Búsqueda por nombre/apellido con `LIKE 'texto%'` |
| `ix_publicaciones_usuario_fecha` | Muro y perfil: publicaciones de un usuario ordenadas por fecha |
| `ix_publicaciones_fecha` | Publicaciones más recientes y estadísticas diarias |
| `ix_comentarios_pub_fecha` | Comentarios de una publicación en orden |
| `uq_me_gusta` (único) | Conteo de "me gusta" por publicación y evitar duplicados |
| `ix_amistades_usuario1_estado` / `usuario2_estado` | Listar amigos y solicitudes pendientes |
| `uq_amistades_par` (único sobre columnas generadas) | Evitar amistades duplicadas en ambos sentidos |
| `ix_mensajes_*_fecha` | Bandeja de entrada y conversaciones |
| `ix_notificaciones_cola` | Encontrar rápido los correos pendientes |
| `ix_sesiones_*` | Usuarios activos |

`EXPLAIN ANALYZE` (ver `sql/05_consultas_ejemplo.sql`) muestra que las consultas usan los índices.

## 7. Correspondencia con lo solicitado

| Requisito | Dónde está |
|---|---|
| Modelo relacional (DER) | `docs/DER.png`, `docs/DER.mmd`, página **Modelo BD** |
| Tablas | `sql/01_esquema.sql` (10 tablas) |
| Índices | `sql/01_esquema.sql` (sección ÍNDICES) |
| Registros de ejemplo | `sql/04_registros.sql` |
| ≥ 10 consultas (creadas como vistas) | `sql/02_vistas.sql`, vistas `vc_01` … `vc_12`; ejemplos en `sql/05_consultas_ejemplo.sql`; página **Consultas SQL** |
| Vista de perfil resumido | `vw_perfil_usuario` |
| Vista de muro de noticias | `vw_muro_noticias` |
| Vista de estadísticas | `vw_estadisticas_red` |
| Procedimiento: insertar usuario | `sp_insertar_usuario` (`sql/03_procedimientos.sql`, página de registro) |
| Procedimiento: eliminar publicación | `sp_eliminar_publicacion` (botón *Eliminar*) |
| Procedimiento: notificar a los amigos (correo) | `sp_notificar_amigos` + cola de correo (página **Notificaciones**) |
| Programa que evidencie la base de datos | carpeta `app/` (aplicación web Flask) |

### Las consultas

| # | Consulta solicitada | Vista |
|---|---|---|
| 1 | Información de un usuario específico | `vc_01_info_usuario` |
| 2 | Amigos de un usuario | `vc_02_amigos_usuario` |
| 3 | Buscar usuarios por nombre o apellido | `vc_03_buscar_usuarios` |
| 4 | Publicaciones más recientes | `vc_04_publicaciones_recientes` |
| 5 | Número de "me gusta" de una publicación | `vc_05_me_gusta_por_publicacion` |
| 6 | Comentarios de una publicación | `vc_06_comentarios_publicacion` |
| 7 | Usuarios que cumplen criterios (edad, ubicación) | `vc_07_usuarios_criterios` |
| 8 | Estadísticas de uso: publicaciones diarias | `vc_08_estadisticas_diarias` |
| 9 | Estadísticas de uso: usuarios activos | `vc_09_usuarios_activos` |
| 10 | Publicaciones más populares | `vc_10_publicaciones_populares` |
| 11 | Sugerencias de amistad | `vc_11_sugerencias_amistad` |
| 12 | Conversación entre dos usuarios | `vc_12_mensajes` |
