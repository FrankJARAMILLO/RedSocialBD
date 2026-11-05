"""Crea la base de datos red_social y ejecuta los scripts SQL en orden.

Uso:  python instalar_bd.py
La conexión se toma del archivo .env (PGHOST, PGPORT, PGUSER, PGPASSWORD).
Si no hay contraseña configurada, se pide por teclado.
ATENCIÓN: vuelve a crear el esquema red_social (borra los datos anteriores).
"""
import getpass
import os
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent
sys.path.insert(0, str(RAIZ / "app"))

import psycopg  # noqa: E402
from psycopg import sql  # noqa: E402

from db import parametros_conexion  # noqa: E402  (también carga el .env)

SCRIPTS = ["01_esquema.sql", "02_registros.sql", "03_vistas.sql", "04_procedimientos.sql"]


def main():
    if not os.getenv("PGPASSWORD"):
        os.environ["PGPASSWORD"] = getpass.getpass("Contraseña del usuario postgres: ")

    nombre_bd = parametros_conexion()["dbname"]

    with psycopg.connect(**parametros_conexion("postgres"), autocommit=True) as conn:
        existe = conn.execute("SELECT 1 FROM pg_database WHERE datname = %s", (nombre_bd,)).fetchone()
        if not existe:
            conn.execute(sql.SQL("CREATE DATABASE {} ENCODING 'UTF8' TEMPLATE template0")
                         .format(sql.Identifier(nombre_bd)))
            print(f"Base de datos '{nombre_bd}' creada.")
        else:
            print(f"La base de datos '{nombre_bd}' ya existía; se recrea el esquema red_social.")

    with psycopg.connect(**parametros_conexion()) as conn:
        for nombre in SCRIPTS:
            print(f"Ejecutando sql/{nombre} ...")
            conn.execute((RAIZ / "sql" / nombre).read_text(encoding="utf-8"))
        conn.execute(sql.SQL("ALTER DATABASE {} SET search_path TO red_social, public")
                     .format(sql.Identifier(nombre_bd)))
        resumen = conn.execute("""
            SELECT (SELECT count(*) FROM red_social.usuarios)      AS usuarios,
                   (SELECT count(*) FROM red_social.publicaciones) AS publicaciones,
                   (SELECT count(*) FROM red_social.comentarios)   AS comentarios,
                   (SELECT count(*) FROM red_social.me_gusta)      AS me_gusta""").fetchone()
    print("Listo. Usuarios: %s, publicaciones: %s, comentarios: %s, me gusta: %s" % resumen)
    print("Inicia la aplicación con:  python app/app.py")


if __name__ == "__main__":
    main()
