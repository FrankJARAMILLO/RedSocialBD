"""Red social universitaria - aplicación web que usa la base de datos red_social.

Ejecutar:  python app/app.py   y abrir http://127.0.0.1:5000
"""
import os
import secrets
import smtplib
from email.message import EmailMessage
from functools import wraps

import psycopg
from flask import (Flask, abort, flash, g, redirect, render_template, request,
                   session, url_for)

from consultas import CONSULTAS
from db import RAIZ, cerrar_conexion, consulta, ejecutar, mensaje_error, uno

app = Flask(__name__)
app.secret_key = os.getenv("SECRET_KEY") or secrets.token_hex(16)
app.teardown_appcontext(cerrar_conexion)

CARPETA_CORREOS = RAIZ / "correos_salida"


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------
def login_requerido(vista):
    @wraps(vista)
    def envoltura(*args, **kwargs):
        if "usuario_id" not in session:
            return redirect(url_for("login"))
        return vista(*args, **kwargs)
    return envoltura


def yo():
    return session["usuario_id"]


def son_amigos(a, b):
    return uno("SELECT 1 FROM vw_amigos WHERE usuario_id = %s AND amigo_id = %s", (a, b)) is not None


def notificar(destino, tipo, contenido):
    """Crea una notificación interna (no se notifica uno a sí mismo)."""
    if destino != yo():
        ejecutar("INSERT INTO notificaciones (usuario_id, origen_usuario_id, tipo, contenido) "
                 "VALUES (%s, %s, %s, %s)", (destino, yo(), tipo, contenido))


@app.context_processor
def datos_globales():
    datos = {"sql_log": g.get("sql_log", [])}
    if "usuario_id" in session:
        try:
            fila = uno("SELECT count(*) AS n FROM notificaciones WHERE usuario_id = %s AND NOT leida",
                       (session["usuario_id"],))
            datos["notificaciones_sin_leer"] = fila["n"]
        except psycopg.Error:
            datos["notificaciones_sin_leer"] = 0
        datos["sql_log"] = g.get("sql_log", [])
    return datos


@app.template_filter("fecha")
def formato_fecha(valor):
    if valor is None:
        return "-"
    if hasattr(valor, "hour"):
        return valor.astimezone().strftime("%d/%m/%Y %H:%M")
    return valor.strftime("%d/%m/%Y")


@app.errorhandler(psycopg.OperationalError)
def error_conexion(error):
    return render_template("error_conexion.html", detalle=str(error)), 500


# ---------------------------------------------------------------------------
# Autenticación
# ---------------------------------------------------------------------------
@app.route("/")
def inicio():
    return redirect(url_for("muro" if "usuario_id" in session else "login"))


@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        fila = uno("SELECT fn_autenticar(%s, %s) AS id",
                   (request.form["correo"], request.form["contrasena"]))
        if fila and fila["id"]:
            usuario = uno("SELECT nombre, apellido FROM usuarios WHERE id = %s", (fila["id"],))
            ejecutar("INSERT INTO sesiones (usuario_id, ip) VALUES (%s, %s)",
                     (fila["id"], request.remote_addr))
            session["usuario_id"] = fila["id"]
            session["nombre"] = f'{usuario["nombre"]} {usuario["apellido"]}'
            return redirect(url_for("muro"))
        flash("Correo o contraseña incorrectos.", "error")
    return render_template("login.html")


@app.route("/registro", methods=["GET", "POST"])
def registro():
    ciudades = consulta("SELECT c.id, c.nombre || ', ' || p.nombre AS nombre "
                        "FROM ciudades c JOIN paises p ON p.id = c.pais_id ORDER BY p.nombre, c.nombre")
    if request.method == "POST":
        f = request.form
        try:
            fila = ejecutar(
                "CALL sp_insertar_usuario(%s, %s, %s, %s, %s, %s, %s, %s, NULL)",
                (f["nombre"], f["apellido"], f["correo"], f["contrasena"], f["fecha_nacimiento"] or None,
                 f.get("genero") or None, f.get("ciudad_id") or None, f.get("biografia")),
            )
            flash(f"Cuenta creada (id {fila['p_usuario_id']}). Ya puedes iniciar sesión.", "ok")
            return redirect(url_for("login"))
        except psycopg.Error as e:
            flash(mensaje_error(e), "error")
    return render_template("registro.html", ciudades=ciudades)


@app.route("/salir")
def salir():
    session.clear()
    return redirect(url_for("login"))


# ---------------------------------------------------------------------------
# Muro y publicaciones
# ---------------------------------------------------------------------------
@app.route("/muro")
@login_requerido
def muro():
    publicaciones = consulta(
        "SELECT * FROM vw_muro_noticias WHERE lector_id = %s ORDER BY fecha_publicacion DESC LIMIT 50",
        (yo(),))
    return render_template("muro.html", publicaciones=publicaciones)


@app.route("/publicar", methods=["POST"])
@login_requerido
def publicar():
    try:
        ejecutar("INSERT INTO publicaciones (usuario_id, contenido, privacidad) VALUES (%s, %s, %s)",
                 (yo(), request.form["contenido"], request.form.get("privacidad", "publica")))
        flash("Publicación creada.", "ok")
    except psycopg.Error as e:
        flash(mensaje_error(e), "error")
    return redirect(url_for("muro"))


def publicacion_visible(pub_id):
    pub = uno("""
        SELECT p.id AS publicacion_id, p.usuario_id AS autor_id, u.nombre || ' ' || u.apellido AS autor,
               p.contenido, p.privacidad, p.fecha_publicacion,
               (SELECT count(*) FROM me_gusta m WHERE m.publicacion_id = p.id) AS total_me_gusta,
               (SELECT count(*) FROM comentarios c WHERE c.publicacion_id = p.id) AS total_comentarios,
               EXISTS (SELECT 1 FROM me_gusta m WHERE m.publicacion_id = p.id AND m.usuario_id = %s)
                   AS lector_dio_me_gusta
          FROM publicaciones p JOIN usuarios u ON u.id = p.usuario_id
         WHERE p.id = %s""", (yo(), pub_id))
    if pub is None:
        abort(404)
    if pub["privacidad"] == "amigos" and pub["autor_id"] != yo() and not son_amigos(yo(), pub["autor_id"]):
        abort(403)
    return pub


@app.route("/publicacion/<int:pub_id>")
@login_requerido
def ver_publicacion(pub_id):
    pub = publicacion_visible(pub_id)
    comentarios = consulta("SELECT * FROM vc_06_comentarios_publicacion WHERE publicacion_id = %s", (pub_id,))
    likes = consulta("SELECT u.id, u.nombre || ' ' || u.apellido AS nombre FROM me_gusta m "
                     "JOIN usuarios u ON u.id = m.usuario_id WHERE m.publicacion_id = %s ORDER BY m.fecha",
                     (pub_id,))
    return render_template("publicacion.html", p=pub, comentarios=comentarios, likes=likes)


@app.route("/publicacion/<int:pub_id>/me-gusta", methods=["POST"])
@login_requerido
def me_gusta(pub_id):
    pub = publicacion_visible(pub_id)
    if pub["lector_dio_me_gusta"]:
        ejecutar("DELETE FROM me_gusta WHERE publicacion_id = %s AND usuario_id = %s", (pub_id, yo()))
    else:
        ejecutar("INSERT INTO me_gusta (publicacion_id, usuario_id) VALUES (%s, %s) ON CONFLICT DO NOTHING",
                 (pub_id, yo()))
        notificar(pub["autor_id"], "me_gusta", f"A {session['nombre']} le gusta tu publicación.")
    return redirect(request.referrer or url_for("muro"))


@app.route("/publicacion/<int:pub_id>/comentar", methods=["POST"])
@login_requerido
def comentar(pub_id):
    pub = publicacion_visible(pub_id)
    try:
        ejecutar("INSERT INTO comentarios (publicacion_id, usuario_id, contenido) VALUES (%s, %s, %s)",
                 (pub_id, yo(), request.form["contenido"]))
        notificar(pub["autor_id"], "comentario", f"{session['nombre']} comentó tu publicación.")
    except psycopg.Error as e:
        flash(mensaje_error(e), "error")
    return redirect(url_for("ver_publicacion", pub_id=pub_id))


@app.route("/publicacion/<int:pub_id>/eliminar", methods=["POST"])
@login_requerido
def eliminar_publicacion(pub_id):
    try:
        fila = ejecutar("CALL sp_eliminar_publicacion(%s, %s, NULL)", (pub_id, yo()))
        flash(fila["p_resultado"], "ok")
    except psycopg.Error as e:
        flash(mensaje_error(e), "error")
    return redirect(url_for("muro"))


# ---------------------------------------------------------------------------
# Perfiles y amistades
# ---------------------------------------------------------------------------
@app.route("/perfil/<int:usuario_id>")
@login_requerido
def perfil(usuario_id):
    perfil = uno("SELECT * FROM vw_perfil_usuario WHERE usuario_id = %s", (usuario_id,))
    if perfil is None:
        abort(404)
    relacion = uno("""
        SELECT estado, usuario1_id = %(yo)s AS la_envie
          FROM amistades
         WHERE LEAST(usuario1_id, usuario2_id) = LEAST(%(yo)s::bigint, %(otro)s::bigint)
           AND GREATEST(usuario1_id, usuario2_id) = GREATEST(%(yo)s::bigint, %(otro)s::bigint)""",
                   {"yo": yo(), "otro": usuario_id})
    puede_ver_todo = usuario_id == yo() or (relacion and relacion["estado"] == "aceptada")
    publicaciones = consulta("""
        SELECT p.id AS publicacion_id, p.usuario_id AS autor_id, u.nombre || ' ' || u.apellido AS autor,
               p.contenido, p.privacidad, p.fecha_publicacion,
               (SELECT count(*) FROM me_gusta m WHERE m.publicacion_id = p.id) AS total_me_gusta,
               (SELECT count(*) FROM comentarios c WHERE c.publicacion_id = p.id) AS total_comentarios,
               EXISTS (SELECT 1 FROM me_gusta m WHERE m.publicacion_id = p.id AND m.usuario_id = %s)
                   AS lector_dio_me_gusta
          FROM publicaciones p JOIN usuarios u ON u.id = p.usuario_id
         WHERE p.usuario_id = %s AND (p.privacidad = 'publica' OR %s)
         ORDER BY p.fecha_publicacion DESC""", (yo(), usuario_id, bool(puede_ver_todo)))
    amigos = consulta("SELECT * FROM vc_02_amigos_usuario WHERE usuario_id = %s ORDER BY amigo", (usuario_id,))
    return render_template("perfil.html", perfil=perfil, relacion=relacion,
                           publicaciones=publicaciones, amigos=amigos)


@app.route("/amigos")
@login_requerido
def amigos():
    lista = consulta("SELECT * FROM vc_02_amigos_usuario WHERE usuario_id = %s ORDER BY amigo", (yo(),))
    recibidas = consulta("""
        SELECT a.usuario1_id AS id, u.nombre || ' ' || u.apellido AS nombre, a.fecha_solicitud
          FROM amistades a JOIN usuarios u ON u.id = a.usuario1_id
         WHERE a.usuario2_id = %s AND a.estado = 'pendiente' ORDER BY a.fecha_solicitud DESC""", (yo(),))
    enviadas = consulta("""
        SELECT a.usuario2_id AS id, u.nombre || ' ' || u.apellido AS nombre, a.fecha_solicitud
          FROM amistades a JOIN usuarios u ON u.id = a.usuario2_id
         WHERE a.usuario1_id = %s AND a.estado = 'pendiente' ORDER BY a.fecha_solicitud DESC""", (yo(),))
    sugerencias = consulta("SELECT * FROM vc_11_sugerencias_amistad WHERE usuario_id = %s LIMIT 10", (yo(),))
    return render_template("amigos.html", amigos=lista, recibidas=recibidas,
                           enviadas=enviadas, sugerencias=sugerencias)


@app.route("/amistad/<int:otro>/<accion>", methods=["POST"])
@login_requerido
def amistad(otro, accion):
    try:
        if accion == "solicitar":
            ejecutar("INSERT INTO amistades (usuario1_id, usuario2_id) VALUES (%s, %s) ON CONFLICT DO NOTHING",
                     (yo(), otro))
            notificar(otro, "amistad", f"{session['nombre']} te envió una solicitud de amistad.")
            flash("Solicitud enviada.", "ok")
        elif accion in ("aceptar", "rechazar"):
            estado = "aceptada" if accion == "aceptar" else "rechazada"
            ejecutar("UPDATE amistades SET estado = %s, fecha_respuesta = now() "
                     "WHERE usuario1_id = %s AND usuario2_id = %s AND estado = 'pendiente'",
                     (estado, otro, yo()))
            if estado == "aceptada":
                notificar(otro, "amistad", f"{session['nombre']} aceptó tu solicitud de amistad.")
            flash(f"Solicitud {estado}.", "ok")
        elif accion == "eliminar":
            ejecutar("DELETE FROM amistades WHERE LEAST(usuario1_id, usuario2_id) = LEAST(%s::bigint, %s::bigint) "
                     "AND GREATEST(usuario1_id, usuario2_id) = GREATEST(%s::bigint, %s::bigint)",
                     (yo(), otro, yo(), otro))
            flash("Amistad eliminada.", "ok")
        else:
            abort(404)
    except psycopg.Error as e:
        flash(mensaje_error(e), "error")
    return redirect(request.referrer or url_for("amigos"))


# ---------------------------------------------------------------------------
# Búsqueda
# ---------------------------------------------------------------------------
@app.route("/buscar")
@login_requerido
def buscar():
    a = request.args
    resultados = None
    if a.get("texto"):
        resultados = consulta("SELECT * FROM vc_03_buscar_usuarios "
                              "WHERE texto_busqueda LIKE '%%' || lower(%s) || '%%' ORDER BY nombre_completo",
                              (a["texto"].strip(),))
    elif any(a.get(k) for k in ("edad_min", "edad_max", "genero", "pais", "ciudad")):
        condiciones, params = [], []
        if a.get("edad_min"):
            condiciones.append("edad >= %s"); params.append(int(a["edad_min"]))
        if a.get("edad_max"):
            condiciones.append("edad <= %s"); params.append(int(a["edad_max"]))
        for campo in ("genero", "pais", "ciudad"):
            if a.get(campo):
                condiciones.append(f"{campo} = %s"); params.append(a[campo])
        resultados = consulta("SELECT * FROM vc_07_usuarios_criterios WHERE " + " AND ".join(condiciones)
                              + " ORDER BY edad", params)
    paises = consulta("SELECT nombre FROM paises ORDER BY nombre")
    ciudades = consulta("SELECT nombre FROM ciudades ORDER BY nombre")
    return render_template("buscar.html", resultados=resultados, paises=paises, ciudades=ciudades)


# ---------------------------------------------------------------------------
# Mensajes
# ---------------------------------------------------------------------------
@app.route("/mensajes")
@app.route("/mensajes/<int:otro>", methods=["GET", "POST"])
@login_requerido
def mensajes(otro=None):
    if otro is not None and request.method == "POST":
        try:
            ejecutar("INSERT INTO mensajes (emisor_id, receptor_id, contenido) VALUES (%s, %s, %s)",
                     (yo(), otro, request.form["contenido"]))
            notificar(otro, "mensaje", f"{session['nombre']} te envió un mensaje.")
        except psycopg.Error as e:
            flash(mensaje_error(e), "error")
        return redirect(url_for("mensajes", otro=otro))

    conversaciones = consulta("""
        SELECT * FROM (
            SELECT DISTINCT ON (otro_id)
                   CASE WHEN emisor_id = %(yo)s THEN receptor_id ELSE emisor_id END AS otro_id,
                   CASE WHEN emisor_id = %(yo)s THEN receptor    ELSE emisor    END AS otro,
                   contenido, fecha_envio,
                   (receptor_id = %(yo)s AND NOT leido) AS sin_leer
              FROM vc_12_mensajes
             WHERE emisor_id = %(yo)s OR receptor_id = %(yo)s
             ORDER BY otro_id, fecha_envio DESC) c
         ORDER BY fecha_envio DESC""", {"yo": yo()})
    contactos = consulta("SELECT amigo_id, amigo FROM vc_02_amigos_usuario WHERE usuario_id = %s ORDER BY amigo",
                         (yo(),))
    chat, otro_nombre = [], None
    if otro is not None:
        fila = uno("SELECT nombre || ' ' || apellido AS nombre FROM usuarios WHERE id = %s", (otro,))
        if fila is None:
            abort(404)
        otro_nombre = fila["nombre"]
        ejecutar("UPDATE mensajes SET leido = TRUE WHERE emisor_id = %s AND receptor_id = %s AND NOT leido",
                 (otro, yo()))
        chat = consulta("""SELECT * FROM vc_12_mensajes
                            WHERE (emisor_id = %(yo)s AND receptor_id = %(otro)s)
                               OR (emisor_id = %(otro)s AND receptor_id = %(yo)s)
                            ORDER BY fecha_envio""", {"yo": yo(), "otro": otro})
    return render_template("mensajes.html", conversaciones=conversaciones, contactos=contactos,
                           chat=chat, otro=otro, otro_nombre=otro_nombre)


# ---------------------------------------------------------------------------
# Notificaciones y envío de correos
# ---------------------------------------------------------------------------
@app.route("/notificaciones")
@login_requerido
def notificaciones():
    lista = consulta("""
        SELECT n.*, o.nombre || ' ' || o.apellido AS origen
          FROM notificaciones n LEFT JOIN usuarios o ON o.id = n.origen_usuario_id
         WHERE n.usuario_id = %s ORDER BY n.fecha_creacion DESC LIMIT 50""", (yo(),))
    ejecutar("UPDATE notificaciones SET leida = TRUE WHERE usuario_id = %s AND NOT leida", (yo(),))
    cola = consulta("SELECT * FROM vw_cola_correos ORDER BY fecha_creacion")
    return render_template("notificaciones.html", notificaciones=lista, cola=cola,
                           smtp=bool(os.getenv("SMTP_HOST")))


@app.route("/notificaciones/amigos", methods=["POST"])
@login_requerido
def notificar_amigos():
    try:
        fila = ejecutar("CALL sp_notificar_amigos(%s, %s, NULL)", (yo(), request.form["mensaje"]))
        flash(f"Se encolaron {fila['p_total']} notificación(es) para tus amigos.", "ok")
    except psycopg.Error as e:
        flash(mensaje_error(e), "error")
    return redirect(url_for("notificaciones"))


@app.route("/notificaciones/procesar-correos", methods=["POST"])
@login_requerido
def procesar_correos():
    """Envía los correos de la cola (vw_cola_correos).

    Si hay un servidor SMTP configurado en .env se envían de verdad; si no,
    cada correo se guarda como archivo .eml en la carpeta correos_salida/.
    """
    pendientes = consulta("SELECT * FROM vw_cola_correos ORDER BY fecha_creacion")
    enviados = fallidos = 0
    for n in pendientes:
        correo = EmailMessage()
        correo["From"] = os.getenv("SMTP_REMITENTE", "notificaciones@redsocial.local")
        correo["To"] = n["correo"]
        correo["Subject"] = f"Nueva notificación de {n['remitente'] or 'la red social'}"
        correo.set_content(f"Hola {n['destinatario']},\n\n{n['contenido']}\n\n— Red Social Universitaria")
        try:
            if os.getenv("SMTP_HOST"):
                with smtplib.SMTP(os.getenv("SMTP_HOST"), int(os.getenv("SMTP_PORT", "587"))) as smtp:
                    smtp.starttls()
                    if os.getenv("SMTP_USUARIO"):
                        smtp.login(os.getenv("SMTP_USUARIO"), os.getenv("SMTP_CLAVE", ""))
                    smtp.send_message(correo)
            else:
                CARPETA_CORREOS.mkdir(exist_ok=True)
                (CARPETA_CORREOS / f"notificacion_{n['notificacion_id']}.eml").write_bytes(bytes(correo))
            estado = "enviado"
            enviados += 1
        except (OSError, smtplib.SMTPException):
            estado = "fallido"
            fallidos += 1
        ejecutar("UPDATE notificaciones SET estado_correo = %s, fecha_envio_correo = now() WHERE id = %s",
                 (estado, n["notificacion_id"]))
    destino = "por SMTP" if os.getenv("SMTP_HOST") else f"a la carpeta {CARPETA_CORREOS.name}/"
    flash(f"Correos enviados {destino}: {enviados}. Fallidos: {fallidos}.", "ok" if not fallidos else "error")
    return redirect(url_for("notificaciones"))


# ---------------------------------------------------------------------------
# Estadísticas, consultas y modelo
# ---------------------------------------------------------------------------
@app.route("/estadisticas")
@login_requerido
def estadisticas():
    resumen = uno("SELECT * FROM vw_estadisticas_red")
    diarias = consulta("SELECT * FROM vc_08_estadisticas_diarias ORDER BY fecha DESC")
    activos = consulta("SELECT * FROM vc_09_usuarios_activos")
    populares = consulta("SELECT * FROM vc_10_publicaciones_populares LIMIT 5")
    maximo = max([d["publicaciones"] for d in diarias] + [1])
    return render_template("estadisticas.html", r=resumen, diarias=diarias, activos=activos,
                           populares=populares, maximo=maximo)


@app.route("/consultas")
@login_requerido
def consultas():
    resultados = []
    for c in CONSULTAS:
        params = {}
        for nombre, (_, defecto) in c["params"].items():
            valor = request.args.get(f"c{c['id']}_{nombre}", defecto)
            params[nombre] = int(valor) if isinstance(defecto, int) and str(valor).lstrip("-").isdigit() else valor
        try:
            filas, error = consulta(c["sql"], params), None
        except psycopg.Error as e:
            if g.get("db") is not None:
                g.db.rollback()
            filas, error = [], mensaje_error(e)
        resultados.append({**c, "valores": params, "filas": filas, "error": error})
    return render_template("consultas.html", consultas=resultados)


@app.route("/modelo")
@login_requerido
def modelo():
    der = (RAIZ / "docs" / "DER.mmd").read_text(encoding="utf-8")
    tablas = consulta("""
        SELECT c.table_name AS tabla, c.column_name AS columna, c.data_type AS tipo,
               c.character_maximum_length AS longitud, c.is_nullable = 'YES' AS nulo
          FROM information_schema.columns c
          JOIN information_schema.tables t
            ON t.table_schema = c.table_schema AND t.table_name = c.table_name AND t.table_type = 'BASE TABLE'
         WHERE c.table_schema = 'red_social'
         ORDER BY c.table_name, c.ordinal_position""")
    indices = consulta("SELECT tablename AS tabla, indexname AS indice, indexdef AS definicion "
                       "FROM pg_indexes WHERE schemaname = 'red_social' ORDER BY tablename, indexname")
    vistas = consulta("SELECT table_name AS vista FROM information_schema.views "
                      "WHERE table_schema = 'red_social' ORDER BY table_name")
    rutinas = consulta("SELECT routine_name AS nombre, routine_type AS tipo FROM information_schema.routines "
                       "WHERE routine_schema = 'red_social' ORDER BY routine_type DESC, routine_name")
    agrupadas = {}
    for col in tablas:
        agrupadas.setdefault(col["tabla"], []).append(col)
    return render_template("modelo.html", der=der, tablas=agrupadas, indices=indices,
                           vistas=vistas, rutinas=rutinas)


if __name__ == "__main__":
    app.run(debug=os.getenv("FLASK_DEBUG") == "1", port=int(os.getenv("PUERTO", "5000")))
