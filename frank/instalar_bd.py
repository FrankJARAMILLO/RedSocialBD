"""Crea la base de datos red_social en MySQL ejecutando los scripts SQL en orden.

Uso:  python instalar_bd.py
La conexión se toma del archivo .env (MYSQL_HOST, MYSQL_PORT, MYSQL_USER, MYSQL_PASSWORD).
Si no hay contraseña configurada, se pide por teclado.
ATENCIÓN: borra y vuelve a crear la base de datos red_social (se pierden los datos).
"""
import getpass
import os
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent
sys.path.insert(0, str(RAIZ / "app"))

import pymysql  # noqa: E402

from db import parametros_conexion  # noqa: E402  (también carga el .env)

SCRIPTS = ["01_esquema.sql", "02_vistas.sql", "03_procedimientos.sql", "04_registros.sql"]


def sentencias(texto):
    """Divide un script en sentencias respetando DELIMITER (como el cliente mysql)."""
    delimitador, actual = ";", []
    for linea in texto.splitlines():
        limpia = linea.strip()
        if limpia.upper().startswith("DELIMITER "):
            delimitador = limpia.split()[1]
            continue
        if not actual and (not limpia or limpia.startswith("--")):
            continue
        sin_comentario = re.sub(r"\s--\s.*$", "", limpia).rstrip()   # quita "-- comentario" final
        actual.append(sin_comentario if sin_comentario.endswith(delimitador) else linea)
        if sin_comentario.endswith(delimitador):
            sentencia = "\n".join(actual).rstrip()[: -len(delimitador)].strip()
            if sentencia:
                yield sentencia
            actual = []
    resto = "\n".join(actual).strip()
    if resto:
        yield resto


def main():
    if "MYSQL_PASSWORD" not in os.environ:
        os.environ["MYSQL_PASSWORD"] = getpass.getpass("Contraseña del usuario de MySQL (root): ")

    conn = pymysql.connect(**parametros_conexion(database=""), autocommit=True)
    try:
        with conn.cursor() as cur:
            for nombre in SCRIPTS:
                print(f"Ejecutando sql/{nombre} ...")
                for sentencia in sentencias((RAIZ / "sql" / nombre).read_text(encoding="utf-8")):
                    cur.execute(sentencia)
                    while cur.nextset():
                        pass
            cur.execute("""
                SELECT (SELECT COUNT(*) FROM red_social.usuarios),
                       (SELECT COUNT(*) FROM red_social.publicaciones),
                       (SELECT COUNT(*) FROM red_social.comentarios),
                       (SELECT COUNT(*) FROM red_social.me_gusta)""")
            resumen = cur.fetchone()
    finally:
        conn.close()
    print("Listo. Usuarios: %s, publicaciones: %s, comentarios: %s, me gusta: %s" % resumen)
    print("Inicia la aplicación con:  python app/app.py")


if __name__ == "__main__":
    main()
