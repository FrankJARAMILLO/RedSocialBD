"""Conexión a PostgreSQL y funciones de ayuda para ejecutar SQL.

Cada sentencia ejecutada durante una petición se guarda en g.sql_log para
mostrarla en la parte inferior de cada página (evidencia de la base de datos).
"""
import os
from pathlib import Path

import psycopg
from flask import g
from psycopg.rows import dict_row

RAIZ = Path(__file__).resolve().parent.parent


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


def parametros_conexion(dbname=None):
    return {
        "host": os.getenv("PGHOST", "localhost"),
        "port": os.getenv("PGPORT", "5432"),
        "user": os.getenv("PGUSER", "postgres"),
        "password": os.getenv("PGPASSWORD", ""),
        "dbname": dbname or os.getenv("PGDATABASE", "red_social"),
    }


def obtener_conexion():
    if "db" not in g:
        g.db = psycopg.connect(
            **parametros_conexion(),
            row_factory=dict_row,
            options="-c search_path=red_social,public",
        )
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
        return cur.fetchall()


def uno(sql, params=None):
    """Ejecuta un SELECT y devuelve la primera fila (o None)."""
    filas = consulta(sql, params)
    return filas[0] if filas else None


def ejecutar(sql, params=None):
    """Ejecuta INSERT/UPDATE/DELETE/CALL. Devuelve la fila resultante si la hay.

    Si la sentencia falla, deshace los cambios de la petición y relanza el
    error para que la vista lo muestre al usuario.
    """
    _registrar(sql, params)
    conn = obtener_conexion()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            fila = cur.fetchone() if cur.description else None
        conn.commit()
        return fila
    except psycopg.Error:
        conn.rollback()
        raise


def mensaje_error(error):
    """Mensaje legible de un error de PostgreSQL (p. ej. el de RAISE EXCEPTION)."""
    diag = getattr(error, "diag", None)
    if diag is not None and diag.message_primary:
        return diag.message_primary
    return str(error)
