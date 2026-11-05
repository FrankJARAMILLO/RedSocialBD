> **Versión PostgreSQL (alternativa).** La versión principal del proyecto es la de MySQL, en la carpeta superior. Esta carpeta es independiente: ejecuta los comandos de abajo desde `version_postgresql/`. La documentación completa está en `../docs/documentacion.md` (escrita para MySQL; aquí las contraseñas usan bcrypt con `pgcrypto` y la búsqueda usa índices `pg_trgm`).

# Red Social Universitaria — Proyecto de Bases de Datos

Base de datos relacional en **PostgreSQL** para una red social, con un programa web en **Python
(Flask)** que la utiliza: registro e inicio de sesión, muro, publicaciones, comentarios, "me gusta",
amigos, búsqueda, mensajes, notificaciones por correo, estadísticas y una página que ejecuta todas
las consultas SQL del proyecto. Al pie de cada página se muestra el SQL que se ejecutó.

La documentación (universo del discurso, normalización, seguridad, escalabilidad, optimización y
dónde está cada entregable) está en [`docs/documentacion.md`](docs/documentacion.md).

## Estructura

```
sql/01_esquema.sql           tablas, restricciones, índices, trigger y función de login
sql/02_registros.sql         registros de ejemplo
sql/03_vistas.sql            3 vistas solicitadas + 12 consultas creadas como vistas + rol de solo lectura
sql/04_procedimientos.sql    3 procedimientos almacenados
sql/05_consultas_ejemplo.sql ejemplos de uso de todo lo anterior
docs/DER.mmd                 diagrama entidad-relación (Mermaid)
docs/documentacion.md        documentación del proyecto
app/                         programa (Flask)
instalar_bd.py               crea la base de datos y ejecuta los scripts 01-04
```

## Requisitos

- PostgreSQL 14 o superior (probado con PostgreSQL 17)
- Python 3.10 o superior

## Instalación

```bash
pip install -r requirements.txt
copy .env.ejemplo .env        # y escribir la contraseña de postgres en PGPASSWORD
python instalar_bd.py         # crea la BD red_social con datos de ejemplo
python app/app.py             # abre http://127.0.0.1:5000
```

Usuario de prueba: `laura.gomez@correo.com` / `Clave123*` (todos los usuarios de ejemplo usan
la misma clave).

También se pueden ejecutar los scripts a mano en pgAdmin o psql: crear la base `red_social`,
conectarse a ella y ejecutar `01` → `02` → `03` → `04` en ese orden.

## Correos

El procedimiento `sp_notificar_amigos` deja las notificaciones en una cola (`vw_cola_correos`).
En la página **Notificaciones** el botón *Procesar cola de correos* las envía:

- si en `.env` hay un servidor SMTP (`SMTP_HOST`, `SMTP_PORT`, `SMTP_USUARIO`, `SMTP_CLAVE`), se envían
  de verdad (por ejemplo con Gmail y una contraseña de aplicación);
- si no, cada correo se guarda como archivo `.eml` en `correos_salida/` (se abre con Outlook o
  cualquier cliente de correo).
