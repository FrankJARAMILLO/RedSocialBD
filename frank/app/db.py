"""Conexión a MySQL y funciones de ayuda para ejecutar SQL.

Cada sentencia ejecutada durante una petición se guarda en g.sql_log para
mostrarla en la parte inferior de cada página (evidencia de la base de datos).
"""
import os
from pathlib import Path

import pymysql
from flask import g
from pymysql.cursors import DictCursor

RAIZ = Path(__file__).resolve().parent.parent

# Error de MySQL que se muestra al usuario (SIGNAL de los procedimientos, CHECK, etc.)
ErrorBD = pymysql.MySQLError


def cargar_env():
    """Lee el archivo .env de la raíz del proyecto (si existe)."""
    archivo = RAIZ / ".env"
    if archivo.exists():
        for linea in archivo.read_text(encoding="utf-8").splitlines():
            linea = linea.strip()
            if linea and not linea.startswith("#") and "=" in linea:
                clave, valor = linea.split("=", 1)
                os.environ.setdefault(clave.strip(), valor.strip())


cargar_env()


def parametros_conexion(database=None):
    return {
        "host": os.getenv("MYSQL_HOST", "localhost"),
        "port": int(os.getenv("MYSQL_PORT", "3306")),
        "user": os.getenv("MYSQL_USER", "root"),
        "password": os.getenv("MYSQL_PASSWORD", ""),
        "database": database if database is not None else os.getenv("MYSQL_DATABASE", "red_social"),
        "charset": "utf8mb4",
    }


def obtener_conexion():
    if "db" not in g:
        g.db = pymysql.connect(**parametros_conexion(), cursorclass=DictCursor, autocommit=False)
    return g.db


def cerrar_conexion(error=None):
    conn = g.pop("db", None)
    if conn is not None:
        if error is None:
            conn.commit()
        else:
            conn.rollback()
        conn.close()


def _registrar(sql, params):
    g.setdefault("sql_log", []).append((" ".join(sql.split()), params))


def consulta(sql, params=None):
    """Ejecuta un SELECT y devuelve una lista de diccionarios."""
    _registrar(sql, params)
    with obtener_conexion().cursor() as cur:
        cur.execute(sql, params)
        return list(cur.fetchall())


def uno(sql, params=None):
    """Ejecuta un SELECT y devuelve la primera fila (o None)."""
    filas = consulta(sql, params)
    return filas[0] if filas else None


def ejecutar(sql, params=None):
    """Ejecuta INSERT/UPDATE/DELETE y confirma la transacción.

    Si la sentencia falla, deshace los cambios y relanza el error para que
    la vista lo muestre al usuario.
    """
    _registrar(sql, params)
    conn = obtener_conexion()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            while cur.nextset():      # descarta resultados extra (p. ej. de un CALL)
                pass
        conn.commit()
    except pymysql.MySQLError:
        conn.rollback()
        raise


def llamar(procedimiento, params):
    """Ejecuta CALL procedimiento(params..., @salida) y devuelve el valor OUT.

    Los procedimientos de este proyecto devuelven su resultado en el último
    parámetro (OUT), que se lee con una variable de sesión de MySQL.
    """
    marcadores = ", ".join(["%s"] * len(params))
    ejecutar(f"CALL {procedimiento}({marcadores}, @salida)", params)
    return uno("SELECT @salida AS salida")["salida"]


def mensaje_error(error):
    """Mensaje legible de un error de MySQL (p. ej. el texto de un SIGNAL)."""
    if isinstance(error, pymysql.MySQLError) and len(error.args) >= 2:
        return error.args[1]
    return str(error)


def es_error_conexion(error):
    """True si el error es de conexión/credenciales y no de datos."""
    codigo = error.args[0] if error.args else None
    return codigo in (1045, 1049, 2003, 2005, 2006, 2013)
