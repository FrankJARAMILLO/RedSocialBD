-- =====================================================================
--  PROYECTO: BASE DE DATOS PARA UNA RED SOCIAL
--  Archivo 01: Esquema (tablas, restricciones e índices)
--  Motor: PostgreSQL 14+ (probado en PostgreSQL 17)
--  Ejecutar conectado a la base de datos "red_social".
--  El script es re-ejecutable: borra y vuelve a crear el esquema.
-- =====================================================================

-- Extensiones
--   pgcrypto : cifrado de contraseñas con bcrypt (crypt + gen_salt)
--   pg_trgm  : índices por trigramas para búsquedas por nombre (LIKE '%texto%')
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;
CREATE EXTENSION IF NOT EXISTS pg_trgm  WITH SCHEMA public;

DROP SCHEMA IF EXISTS red_social CASCADE;
CREATE SCHEMA red_social;
SET search_path TO red_social, public;

-- ---------------------------------------------------------------------
-- UBICACIÓN (normalizada: país -> ciudad -> usuario)
-- ---------------------------------------------------------------------
CREATE TABLE paises (
    id      SMALLINT    GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre  VARCHAR(80) NOT NULL UNIQUE
);

CREATE TABLE ciudades (
    id       INTEGER      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pais_id  SMALLINT     NOT NULL REFERENCES paises(id) ON DELETE RESTRICT,
    nombre   VARCHAR(100) NOT NULL,
    CONSTRAINT uq_ciudad_pais UNIQUE (pais_id, nombre)
);

-- ---------------------------------------------------------------------
-- USUARIOS
-- ---------------------------------------------------------------------
CREATE TABLE usuarios (
    id                BIGINT       GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre            VARCHAR(60)  NOT NULL,
    apellido          VARCHAR(60)  NOT NULL,
    correo            VARCHAR(150) NOT NULL,
    contrasena_hash   TEXT         NOT NULL,              -- bcrypt, nunca texto plano
    fecha_nacimiento  DATE         NOT NULL,
    genero            CHAR(1),
    biografia         VARCHAR(300),
    ciudad_id         INTEGER      REFERENCES ciudades(id) ON DELETE SET NULL,
    fecha_registro    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    ultimo_acceso     TIMESTAMPTZ,
    activo            BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT ck_usuario_correo   CHECK (correo ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
    CONSTRAINT ck_usuario_genero   CHECK (genero IN ('F', 'M', 'O')),
    CONSTRAINT ck_usuario_nacim    CHECK (fecha_nacimiento > DATE '1900-01-01'),
    CONSTRAINT ck_usuario_hash     CHECK (contrasena_hash LIKE '$2%')   -- obliga a guardar un hash bcrypt
);

-- ---------------------------------------------------------------------
-- PUBLICACIONES, COMENTARIOS Y "ME GUSTA"
-- ---------------------------------------------------------------------
CREATE TABLE publicaciones (
    id                 BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id         BIGINT      NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    contenido          TEXT        NOT NULL,
    privacidad         VARCHAR(10) NOT NULL DEFAULT 'publica',
    fecha_publicacion  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT ck_pub_contenido  CHECK (length(btrim(contenido)) BETWEEN 1 AND 5000),
    CONSTRAINT ck_pub_privacidad CHECK (privacidad IN ('publica', 'amigos'))
);

CREATE TABLE comentarios (
    id                 BIGINT        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    publicacion_id     BIGINT        NOT NULL REFERENCES publicaciones(id) ON DELETE CASCADE,
    usuario_id         BIGINT        NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    contenido          VARCHAR(1000) NOT NULL,
    fecha_publicacion  TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT ck_com_contenido CHECK (length(btrim(contenido)) > 0)
);

CREATE TABLE me_gusta (
    id              BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id      BIGINT      NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    publicacion_id  BIGINT      NOT NULL REFERENCES publicaciones(id) ON DELETE CASCADE,
    fecha           TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_me_gusta UNIQUE (publicacion_id, usuario_id)   -- un usuario da 1 "me gusta" por publicación
);

-- ---------------------------------------------------------------------
-- AMISTADES (relación N:M de usuarios consigo mismos)
--   usuario1_id = quien envía la solicitud, usuario2_id = quien la recibe
-- ---------------------------------------------------------------------
CREATE TABLE amistades (
    id               BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario1_id      BIGINT      NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    usuario2_id      BIGINT      NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    estado           VARCHAR(10) NOT NULL DEFAULT 'pendiente',
    fecha_solicitud  TIMESTAMPTZ NOT NULL DEFAULT now(),
    fecha_respuesta  TIMESTAMPTZ,
    CONSTRAINT ck_amistad_distintos CHECK (usuario1_id <> usuario2_id),
    CONSTRAINT ck_amistad_estado    CHECK (estado IN ('pendiente', 'aceptada', 'rechazada'))
);
-- Impide duplicados en ambos sentidos: (1,2) y (2,1) son la misma amistad
CREATE UNIQUE INDEX ux_amistades_par
    ON amistades (LEAST(usuario1_id, usuario2_id), GREATEST(usuario1_id, usuario2_id));

-- ---------------------------------------------------------------------
-- MENSAJES PRIVADOS
-- ---------------------------------------------------------------------
CREATE TABLE mensajes (
    id           BIGINT        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    emisor_id    BIGINT        NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    receptor_id  BIGINT        NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    contenido    VARCHAR(2000) NOT NULL,
    fecha_envio  TIMESTAMPTZ   NOT NULL DEFAULT now(),
    leido        BOOLEAN       NOT NULL DEFAULT FALSE,
    CONSTRAINT ck_mensaje_distintos CHECK (emisor_id <> receptor_id),
    CONSTRAINT ck_mensaje_contenido CHECK (length(btrim(contenido)) > 0)
);

-- ---------------------------------------------------------------------
-- NOTIFICACIONES (incluye la cola de envío por correo)
-- ---------------------------------------------------------------------
CREATE TABLE notificaciones (
    id                  BIGINT       GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id          BIGINT       NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,  -- destinatario
    origen_usuario_id   BIGINT       REFERENCES usuarios(id) ON DELETE SET NULL,          -- quien la genera
    tipo                VARCHAR(20)  NOT NULL,
    contenido           VARCHAR(500) NOT NULL,
    fecha_creacion      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    leida               BOOLEAN      NOT NULL DEFAULT FALSE,
    estado_correo       VARCHAR(10)  NOT NULL DEFAULT 'no_aplica',
    fecha_envio_correo  TIMESTAMPTZ,
    CONSTRAINT ck_notif_tipo   CHECK (tipo IN ('amistad', 'comentario', 'me_gusta', 'mensaje', 'aviso')),
    CONSTRAINT ck_notif_correo CHECK (estado_correo IN ('no_aplica', 'pendiente', 'enviado', 'fallido'))
);

-- ---------------------------------------------------------------------
-- SESIONES (historial de ingresos: base para "usuarios activos")
-- ---------------------------------------------------------------------
CREATE TABLE sesiones (
    id            BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id    BIGINT      NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    fecha_inicio  TIMESTAMPTZ NOT NULL DEFAULT now(),
    ip            INET
);

-- =====================================================================
--  ÍNDICES (optimización)
--  PostgreSQL crea índices automáticamente para PRIMARY KEY y UNIQUE;
--  aquí se agregan los de claves foráneas y los de las consultas frecuentes.
-- =====================================================================
-- Correo único sin importar mayúsculas/minúsculas (login)
CREATE UNIQUE INDEX ux_usuarios_correo     ON usuarios (lower(correo));
-- Búsqueda por nombre o apellido con LIKE '%texto%'
CREATE INDEX ix_usuarios_nombre_trgm       ON usuarios USING gin (lower(nombre || ' ' || apellido) gin_trgm_ops);
CREATE INDEX ix_usuarios_ciudad            ON usuarios (ciudad_id);
CREATE INDEX ix_usuarios_fecha_nac         ON usuarios (fecha_nacimiento);
CREATE INDEX ix_ciudades_pais              ON ciudades (pais_id);

-- Muro / publicaciones recientes
CREATE INDEX ix_publicaciones_usuario_fecha ON publicaciones (usuario_id, fecha_publicacion DESC);
CREATE INDEX ix_publicaciones_fecha         ON publicaciones (fecha_publicacion DESC);

CREATE INDEX ix_comentarios_pub_fecha      ON comentarios (publicacion_id, fecha_publicacion);
CREATE INDEX ix_comentarios_usuario        ON comentarios (usuario_id);
CREATE INDEX ix_me_gusta_usuario           ON me_gusta (usuario_id);

CREATE INDEX ix_amistades_usuario1         ON amistades (usuario1_id) WHERE estado = 'aceptada';
CREATE INDEX ix_amistades_usuario2         ON amistades (usuario2_id) WHERE estado = 'aceptada';
CREATE INDEX ix_amistades_pendientes       ON amistades (usuario2_id) WHERE estado = 'pendiente';

CREATE INDEX ix_mensajes_receptor_fecha    ON mensajes (receptor_id, fecha_envio DESC);
CREATE INDEX ix_mensajes_emisor_fecha      ON mensajes (emisor_id, fecha_envio DESC);

CREATE INDEX ix_notificaciones_usuario     ON notificaciones (usuario_id, fecha_creacion DESC);
-- Índice parcial: solo las notificaciones que esperan ser enviadas por correo
CREATE INDEX ix_notificaciones_cola_correo ON notificaciones (fecha_creacion) WHERE estado_correo = 'pendiente';

CREATE INDEX ix_sesiones_usuario_fecha     ON sesiones (usuario_id, fecha_inicio DESC);
CREATE INDEX ix_sesiones_fecha             ON sesiones (fecha_inicio);

-- =====================================================================
--  TRIGGER: al registrar una sesión se actualiza usuarios.ultimo_acceso
-- =====================================================================
CREATE FUNCTION fn_tg_actualizar_ultimo_acceso() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE usuarios
       SET ultimo_acceso = GREATEST(COALESCE(ultimo_acceso, NEW.fecha_inicio), NEW.fecha_inicio)
     WHERE id = NEW.usuario_id;
    RETURN NEW;
END;
$$;

CREATE TRIGGER tg_sesiones_ultimo_acceso
    AFTER INSERT ON sesiones
    FOR EACH ROW EXECUTE FUNCTION fn_tg_actualizar_ultimo_acceso();

-- =====================================================================
--  FUNCIÓN DE AUTENTICACIÓN (compara la clave con el hash bcrypt)
--  Devuelve el id del usuario o NULL si las credenciales no son válidas.
-- =====================================================================
CREATE FUNCTION fn_autenticar(p_correo TEXT, p_contrasena TEXT) RETURNS BIGINT
LANGUAGE sql STABLE AS $$
    SELECT id
      FROM red_social.usuarios
     WHERE lower(correo) = lower(btrim(p_correo))
       AND activo
       AND contrasena_hash = public.crypt(p_contrasena, contrasena_hash);
$$;
