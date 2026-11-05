# Guía para la IA que ayudará a personalizar este proyecto

> **Para el dueño del proyecto:** entrega este archivo (o la carpeta completa) a tu asistente de IA
> (Claude, ChatGPT, Copilot, Cursor…) y dile, por ejemplo: *"Lee GUIA_PARA_IA.md y ayúdame a
> personalizar mi proyecto"*. La IA te hará primero algunas preguntas.

---

## 0. Tu papel (instrucciones para la IA)

Vas a ayudar a un **estudiante universitario**, dueño de este proyecto, a **personalizarlo** para que
refleje sus propias ideas antes de entregarlo. El proyecto ya funciona y cumple todos los requisitos
del profesor. Tu trabajo es:

1. **Cambiar lo que él pida sin romper ningún requisito** (sección 2). Si un cambio quitaría un
   requisito, avísale y propón una alternativa.
2. **Explicar en español sencillo** qué cambiaste y por qué, para que él pueda defenderlo ante el
   profesor. Es un proyecto académico: él debe entender cada parte, no solo recibirla.
3. **Mantener todo coherente**: cuando cambies la base de datos, actualiza también el programa
   (`app/`), los ejemplos (`sql/05_consultas_ejemplo.sql`), el DER (`docs/DER.mmd`) y la documentación
   (`docs/documentacion.md`). La sección 6 tiene la lista de archivos que toca cada tipo de cambio.
4. **Probar** después de cada cambio (sección 7).
5. Hacer cambios **pequeños y de uno en uno**, y verificar antes de pasar al siguiente.

### Antes de empezar, pregúntale al dueño

- ¿Cómo quiere que se llame su red social? ¿Tiene una temática? (ej.: red para deportistas, para
  gamers, para estudiantes de su universidad, para mascotas, para música…)
- ¿Sus datos para la portada o documentación? (nombre, materia, profesor, universidad, fecha).
- ¿Quiere cambiar los datos de ejemplo (nombres, ciudades, publicaciones) por otros propios?
- ¿Quiere agregar alguna tabla o funcionalidad propia? (ver ideas en la sección 8).
- ¿El profesor exige el DER hecho en el programa **Dia**? (hoy está en Mermaid/PNG; ver sección 9).
- ¿Va a usar MySQL (versión principal) o PostgreSQL (`version_postgresql/`)?
- ¿Qué sistema operativo usa y si ya tiene instalados MySQL y Python?

---

## 1. Qué es el proyecto

Base de datos relacional de una **red social** en **MySQL 8**, más un **programa web en Python
(Flask)** que la usa. Al pie de cada página del programa se muestra el SQL que se ejecutó, para
*evidenciar* el uso de la base de datos (lo exige el profesor).

Funcionalidades del programa: registro e inicio de sesión, muro de noticias, publicar (pública o
solo amigos), comentar, "me gusta", perfil, amigos (solicitudes, aceptar, rechazar, sugerencias),
búsqueda por nombre y por criterios (edad, género, país, ciudad), mensajes privados, notificaciones,
notificación por correo a todos los amigos, estadísticas, página que ejecuta las consultas SQL y
página del modelo de datos (DER + tablas, índices, vistas, procedimientos y triggers leídos del
catálogo de MySQL).

Existe una copia equivalente completa en **PostgreSQL** en `version_postgresql/` (independiente; si
el dueño elige esa versión, aplica los cambios allí y ten en cuenta que la sintaxis cambia:
`||` en vez de `CONCAT`, `RAISE EXCEPTION` en vez de `SIGNAL`, bcrypt con `pgcrypto`, etc.).

---

## 2. Requisitos del profesor (NO romper)

Transcripción del enunciado:

**Alcance**
- **Modelo relacional:** diagrama entidad-relación (DER) detallado con las entidades y relaciones
  clave de la red social (sugieren el programa Dia).
- **Tablas:** en una base de datos relacional (MySQL o PostgreSQL), con campos y tipos adecuados.
- **Registros:** ejemplos de registros para cada tabla.
- **Consultas SQL:** al menos 10, que permitan: obtener información de un usuario específico; listar
  los amigos de un usuario; buscar usuarios por nombre o apellido; obtener las publicaciones más
  recientes; contar los "me gusta" de una publicación; listar los comentarios de una publicación;
  obtener usuarios que cumplen ciertos criterios (edad, ubicación); calcular estadísticas de uso
  (usuarios activos, publicaciones diarias).
- **Vistas:** 3 vistas: perfil de usuario resumido, muro de noticias de un usuario, estadísticas de
  la red social.
- **Procedimientos almacenados:** 3: insertar un nuevo usuario, eliminar una publicación, enviar una
  notificación a los amigos de un usuario (correo).

**Consideraciones:** seguridad (cifrado de contraseñas), escalabilidad, normalización, optimización
(índices).

**Entregables:** DER (universo del discurso), script SQL de tablas, índices y vistas, ejemplos de
registros, consultas SQL **creadas como vistas**, procedimientos almacenados y vistas.

**Evaluación:** corrección del modelo relacional y estructura de tablas; eficiencia y claridad de las
consultas; funcionalidad de las vistas y procedimientos.

**Sugerencia de tablas:** Usuarios (id, nombre, apellido, correo, contraseña, fecha de nacimiento,
ubicación), Publicaciones, Comentarios, Me gusta, Amistades, Mensajes. Se pueden agregar más.

**Obligatorio:** *"Realizar un programa (en cualquier plataforma) donde se evidencie la base de datos
de las redes sociales."*

### Dónde se cumple cada requisito hoy

| Requisito | Dónde |
|---|---|
| DER + universo del discurso | `docs/DER.png`, `docs/DER.mmd`, `docs/documentacion.md` §1-2 |
| Tablas + índices | `sql/01_esquema.sql` |
| Vistas (3) | `sql/02_vistas.sql`: `vw_perfil_usuario`, `vw_muro_noticias`, `vw_estadisticas_red` |
| Consultas como vistas (12) | `sql/02_vistas.sql`: `vc_01_…` a `vc_12_…` |
| Procedimientos (3) | `sql/03_procedimientos.sql`: `sp_insertar_usuario`, `sp_eliminar_publicacion`, `sp_notificar_amigos` |
| Registros | `sql/04_registros.sql` |
| Seguridad | hash SHA-512 + sal + 1000 iteraciones (`fn_hash_contrasena`), `fn_autenticar`, rol de solo lectura, CHECK, triggers |
| Programa | `app/` |

---

## 3. Estructura de archivos

```
.env.ejemplo                 plantilla de configuración (copiar a .env y poner la clave de MySQL)
instalar_bd.py               ejecuta sql/01..04 en orden (entiende DELIMITER); BORRA y recrea la BD
requirements.txt             flask, pymysql
sql/
  01_esquema.sql             DROP/CREATE DATABASE red_social, 10 tablas, índices, triggers, funciones
  02_vistas.sql              vistas auxiliares, 3 vistas pedidas, 12 consultas vc_*, rol de solo lectura
  03_procedimientos.sql      3 procedimientos (parámetro OUT al final)
  04_registros.sql           datos de ejemplo (usuarios creados con CALL sp_insertar_usuario)
  05_consultas_ejemplo.sql   ejemplos de uso de todo (NO lo ejecuta el instalador)
app/
  app.py                     rutas Flask (todas las páginas)
  db.py                      conexión PyMySQL y ayudantes: consulta(), uno(), ejecutar(), llamar()
  consultas.py               lista de consultas que muestra la página /consultas
  templates/*.html           plantillas Jinja2 (base.html = menú + pie con el SQL ejecutado)
  static/estilos.css         estilos (colores en variables CSS al inicio)
docs/
  DER.mmd                    DER en Mermaid (fuente única; la página /modelo lo lee de aquí)
  DER.html / DER.png         DER para ver en el navegador / pegar en el informe
  documentacion.md           universo del discurso, normalización, seguridad, escalabilidad, optimización
version_postgresql/          misma solución completa en PostgreSQL
```

### Tablas

`paises` → `ciudades` → `usuarios`; `publicaciones`, `comentarios`, `me_gusta`, `amistades`,
`mensajes`, `notificaciones`, `sesiones`. Todas con `id BIGINT AUTO_INCREMENT` (salvo países y
ciudades) y claves foráneas `ON DELETE CASCADE` (o `SET NULL` donde corresponde).

Detalles importantes:
- `usuarios.contrasena_hash` (CHAR 128) + `contrasena_sal` (CHAR 32). Nunca guardar claves en claro.
- `amistades`: `usuario1_id` envía, `usuario2_id` recibe; `estado` ∈ pendiente/aceptada/rechazada;
  `par_menor`/`par_mayor` son columnas generadas `VIRTUAL` con `UNIQUE` para impedir duplicados en
  ambos sentidos.
- `notificaciones.estado_correo` ∈ no_aplica/pendiente/enviado/fallido: es la cola de correo.
- `sesiones` alimenta `usuarios.ultimo_acceso` mediante el trigger `tg_sesiones_ultimo_acceso`.
- `vw_amigos` (vista auxiliar) devuelve cada amistad aceptada en ambos sentidos; úsala siempre que
  necesites "los amigos de X".

---

## 4. Convenciones (respétalas)

- **Todo en español** y `snake_case`: tablas en plural (`publicaciones`), columnas descriptivas.
- **Prefijos**: `vw_` vista, `vc_NN_` consulta del proyecto creada como vista, `sp_` procedimiento,
  `fn_` función, `tg_` trigger, `ix_` índice, `uq_` único, `pk_` clave primaria, `fk_` foránea, `ck_` check.
- Palabras clave SQL en MAYÚSCULAS y comentarios `--` explicando cada bloque (es material de estudio).
- Los scripts deben seguir siendo **re-ejecutables** (01 hace `DROP DATABASE IF EXISTS`; las vistas
  usan `CREATE OR REPLACE`; los procedimientos `DROP PROCEDURE IF EXISTS`).
- En Python: **siempre consultas parametrizadas** (`%s` o `%(nombre)s`), nunca f-strings con datos
  del usuario. Usa los ayudantes de `db.py`:
  - `consulta(sql, params)` → lista de dicts; `uno(sql, params)` → un dict o `None`
  - `ejecutar(sql, params)` → INSERT/UPDATE/DELETE con commit
  - `llamar("sp_nombre", (param1, ...))` → hace `CALL sp_nombre(..., @salida)` y devuelve el OUT
  - Captura errores con `except ErrorBD as e: flash(mensaje_error(e), "error")`
- La página debe leer datos **de las vistas** cuando exista una; así se evidencian.
- Estilo de código: igual al existente (comentarios cortos, sin dependencias nuevas salvo necesidad).

---

## 5. Particularidades de MySQL que debes conocer

- Bloques `BEGIN…END` (procedimientos, funciones, triggers) requieren `DELIMITER $$ … DELIMITER ;`.
  El instalador y Workbench lo entienden.
- MySQL **no permite `CHECK`** sobre columnas que tienen FK con `ON DELETE CASCADE` → usar un
  **trigger** `BEFORE INSERT/UPDATE` con `SIGNAL`.
- MySQL no permite FK con `CASCADE` sobre columnas base de una columna generada **`STORED`** → por eso
  `par_menor/par_mayor` son `VIRTUAL`.
- Errores de negocio: `SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '...'` (máximo 128 caracteres). El
  programa muestra ese texto al usuario.
- Los procedimientos devuelven su resultado en el **último parámetro `OUT`**.
- Concatenar con `CONCAT()`; **`||` es OR** en MySQL.
- Los booleanos llegan a Python como 0/1.
- En PyMySQL, un `%` literal dentro de un SQL con parámetros se escribe `%%`.
- `04_registros.sql` usa `SET SQL_SAFE_UPDATES = 0` porque Workbench bloquea UPDATE sin clave.
- Requiere MySQL **8.0.19+** (usa `VALUES ROW(...)`, `JSON_TABLE`, CTE recursivo y funciones de ventana).
- Formato de intervalos en los datos de ejemplo: `NOW() - INTERVAL '3 08:00' DAY_MINUTE` = hace
  3 días y 8 horas.

---

## 6. Recetas de personalización (qué archivos tocar)

### a) Cambiar nombre, temática y aspecto
- Nombre visible: `app/templates/base.html` (marca del menú y `<title>`), `login.html`, `README.md`,
  `docs/documentacion.md` (título y universo del discurso), pie del correo en `app.py`
  (`procesar_correos`).
- Colores: variables `--primario`, `--fondo`, etc. al inicio de `app/static/estilos.css`.
- Si la temática cambia (p. ej. red para deportistas), **reescribe el universo del discurso** en
  `docs/documentacion.md` §1 y adapta los datos de ejemplo.

### b) Cambiar los datos de ejemplo
- Archivo: `sql/04_registros.sql`. Los ids se asignan en orden de inserción (los comentarios `-- 1`,
  `-- 2` indican el id); si cambias el número de usuarios o publicaciones, revisa todas las
  referencias por id (amistades, comentarios, me gusta, mensajes, sesiones, notificaciones).
- El usuario de prueba de la pantalla de login está en `app/templates/login.html`.
- Si cambias los ids usados como ejemplo, actualiza los valores por defecto en `app/consultas.py` y
  los ejemplos de `sql/05_consultas_ejemplo.sql`.
- Mantén fechas relativas a `NOW()` para que las estadísticas siempre muestren actividad reciente.

### c) Agregar una columna (ej.: `usuarios.telefono`)
1. `sql/01_esquema.sql`: la columna (+ `CHECK`/índice si aplica).
2. `sql/03_procedimientos.sql`: si se captura al registrarse, nuevo parámetro en `sp_insertar_usuario`
   (y actualizar **todas** las llamadas `CALL` en `04_registros.sql` y `05_consultas_ejemplo.sql`).
3. `sql/02_vistas.sql`: exponerla en las vistas que correspondan (nunca exponer datos sensibles).
4. `app/app.py` (ruta `registro`, el orden de parámetros de `llamar`) y la plantilla
   (`registro.html`, `perfil.html`…).
5. `docs/DER.mmd` y regenerar `DER.png` (sección 9); `docs/documentacion.md` si cambia la normalización.

### d) Agregar una tabla nueva (ej.: `grupos` + `miembros_grupo`, `etiquetas`, `historias`)
1. `01_esquema.sql`: tabla con `pk_`, `fk_` (decidir `CASCADE`/`SET NULL`), `ck_` e índices para las
   consultas que se harán. Verifica que siga en **3FN**.
2. `04_registros.sql`: registros de ejemplo (el profesor pide ejemplos **para cada tabla**).
3. Vista(s) en `02_vistas.sql` si se va a consultar.
4. Si el programa la usa: ruta en `app.py`, plantilla en `templates/`, enlace en el menú de `base.html`.
5. DER (`docs/DER.mmd` + PNG), tabla de relaciones y universo del discurso en `docs/documentacion.md`.

### e) Agregar una consulta nueva
1. `CREATE OR REPLACE VIEW vc_13_<nombre> AS ...` en `02_vistas.sql` (+ `GRANT SELECT` al rol al final).
2. Ejemplo de uso en `05_consultas_ejemplo.sql`.
3. Entrada en `app/consultas.py` (`id`, `titulo`, `vista`, `sql` con `%(param)s`, `params` con
   etiqueta y valor por defecto); aparece sola en la página **Consultas SQL**.
4. Fila en la tabla "Las consultas" de `docs/documentacion.md`.

### f) Agregar un procedimiento
- En `03_procedimientos.sql`, con `DROP PROCEDURE IF EXISTS` antes, validaciones con `SIGNAL`, y el
  resultado en un parámetro `OUT` al final. Desde Python: `llamar("sp_x", (a, b))`.

### g) Agregar una página al programa
- Ruta en `app.py` con `@login_requerido`, plantilla que haga `{% extends "base.html" %}`, enlace en
  el `<nav>` de `base.html`. Lee de vistas cuando sea posible.

---

## 7. Cómo instalar y probar

```bash
pip install -r requirements.txt
copy .env.ejemplo .env            # (Linux/Mac: cp) y poner MYSQL_PASSWORD
python instalar_bd.py             # borra y recrea la BD con los datos de ejemplo
python app/app.py                 # http://127.0.0.1:5000  — laura.gomez@correo.com / Clave123*
```

Después de cada cambio:
1. `python instalar_bd.py` debe terminar con "Listo." sin errores.
2. Ejecutar `sql/05_consultas_ejemplo.sql` en Workbench (o
   `mysql -u root -p --default-character-set=utf8mb4 < sql/05_consultas_ejemplo.sql`): ninguna
   sentencia debe fallar.
3. En el programa revisar: login, muro, publicar, comentar, me gusta, eliminar publicación,
   registro de usuario nuevo, amigos, buscar, mensajes, notificar amigos + procesar cola de correos,
   estadísticas, **Consultas SQL** (ninguna en rojo) y **Modelo BD**.
4. Ojo: `instalar_bd.py` **borra** la base; los datos creados desde el programa se pierden.

Errores frecuentes:
- `Access denied for user 'root'` → contraseña incorrecta en `.env`.
- `Can't connect to MySQL server` → el servicio MySQL (`MySQL80`) está detenido.
- `Unknown database 'red_social'` → falta ejecutar `instalar_bd.py`.
- Error 1175 en Workbench → `SET SQL_SAFE_UPDATES = 0;`.
- La página Modelo BD no dibuja el diagrama → necesita internet (carga Mermaid desde un CDN).

---

## 8. Ideas de personalización (sugiérelas si el dueño no sabe qué hacer)

Fáciles:
- Nombre, logo (texto), colores y temática de la red; datos de ejemplo de su ciudad/universidad.
- Campo `foto_perfil_url` en usuarios o `imagen_url` en publicaciones (y mostrarlas).
- Contar visitas a un perfil; "editar perfil" (UPDATE de biografía/ciudad).

Medias:
- **Grupos** (`grupos`, `miembros_grupo`) con publicaciones de grupo.
- **Etiquetas/hashtags** (`etiquetas`, `publicacion_etiqueta` N:M) + consulta "tendencias".
- **Reacciones** con tipo (me gusta, me encanta, me divierte) en lugar de solo "me gusta"
  (columna `tipo` en `me_gusta` con `CHECK`).
- **Bloquear usuarios** (`bloqueos`) y excluirlos del muro y la búsqueda.
- Procedimiento extra: `sp_aceptar_amistad` o `sp_cambiar_contrasena`.

Avanzadas:
- Tabla de **auditoría** llenada por triggers (quién borró qué y cuándo).
- **Evento programado** de MySQL (`CREATE EVENT`) que limpie notificaciones viejas.
- Particionar `publicaciones` por año (para hablar de escalabilidad).

Cada idea debe ir acompañada de: script SQL, datos de ejemplo, vista/consulta si aplica, cambio en el
programa, DER y documentación.

---

## 9. Regenerar el DER

- Fuente: `docs/DER.mmd` (sintaxis Mermaid `erDiagram`). Copia su contenido dentro de `docs/DER.html`
  (entre `<pre class="mermaid">` y `</pre>`), ábrelo en el navegador y haz captura, o pégalo en
  <https://mermaid.live> y exporta PNG/SVG.
- Alternativa desde MySQL Workbench: *Database → Reverse Engineer* sobre `red_social` genera el
  diagrama automáticamente a partir de las tablas.
- Si el profesor exige **Dia**: dibujar en Dia con la hoja *Base de datos* (objetos *Tabla*) las mismas
  10 tablas y relaciones del DER (Dia no importa Mermaid; es manual).

---

## 10. Lista de verificación antes de entregar

- [ ] `instalar_bd.py` y `05_consultas_ejemplo.sql` corren sin errores.
- [ ] Siguen existiendo ≥ 10 consultas `vc_*`, las 3 vistas `vw_*` pedidas y los 3 procedimientos.
- [ ] Cada tabla tiene registros de ejemplo.
- [ ] Las contraseñas siguen guardándose como hash con sal.
- [ ] El DER (`DER.mmd`/`DER.png`) coincide con las tablas reales.
- [ ] `docs/documentacion.md` describe la temática y las tablas actuales (universo del discurso).
- [ ] El programa funciona en todas sus páginas y muestra el SQL ejecutado.
- [ ] Datos del autor (nombre, materia, profesor) donde el dueño los quiera.
- [ ] El dueño entiende y puede explicar cada parte (pregúntale si quiere un repaso).
