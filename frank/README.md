# Red Social Universitaria — Proyecto de Bases de Datos

Base de datos relacional en **MySQL 8** para una red social, con un programa web en **Python
(Flask)** que la utiliza: registro e inicio de sesión, muro, publicaciones, comentarios, "me gusta",
amigos, búsqueda, mensajes, notificaciones por correo, estadísticas y una página que ejecuta todas
las consultas SQL del proyecto. Al pie de cada página se muestra el SQL que se ejecutó.

- Documentación (universo del discurso, normalización, seguridad, escalabilidad, optimización y
  dónde está cada entregable): [`docs/documentacion.md`](docs/documentacion.md)
- Guía para que una IA ayude a personalizar el proyecto: [`GUIA_PARA_IA.md`](GUIA_PARA_IA.md)
- Versión equivalente en PostgreSQL: [`version_postgresql/`](version_postgresql/)

## Estructura

```
sql/01_esquema.sql           base de datos, tablas, restricciones, índices, triggers y funciones
sql/02_vistas.sql            3 vistas solicitadas + 12 consultas creadas como vistas + rol de solo lectura
sql/03_procedimientos.sql    3 procedimientos almacenados
sql/04_registros.sql         registros de ejemplo
sql/05_consultas_ejemplo.sql ejemplos de uso de todo lo anterior
docs/                        DER (png, html, mermaid) y documentación
app/                         programa (Flask)
instalar_bd.py               crea la BD ejecutando los scripts 01-04
```

## Requisitos

- MySQL 8.0.19 o superior (probado con MySQL 8.0.40)
- Python 3.10 o superior

## Instalación

```bash
pip install -r requirements.txt
copy .env.ejemplo .env        # y escribir la contraseña de root de MySQL en MYSQL_PASSWORD
python instalar_bd.py         # crea la BD red_social con datos de ejemplo
python app/app.py             # abre http://127.0.0.1:5000
```

Usuario de prueba: `laura.gomez@correo.com` / `Clave123*` (todos los usuarios de ejemplo usan
la misma clave).

**Sin Python:** en MySQL Workbench abre y ejecuta (rayo) `01` → `02` → `03` → `04` en ese orden;
luego `05` para ver los ejemplos.

## Correos

El procedimiento `sp_notificar_amigos` deja las notificaciones en una cola (`vw_cola_correos`).
En la página **Notificaciones** el botón *Procesar cola de correos* las envía:

- si en `.env` hay un servidor SMTP (`SMTP_HOST`, `SMTP_PORT`, `SMTP_USUARIO`, `SMTP_CLAVE`), se envían
  de verdad (por ejemplo con Gmail y una contraseña de aplicación);
- si no, cada correo se guarda como archivo `.eml` en `correos_salida/` (se abre con Outlook o
  cualquier cliente de correo).
