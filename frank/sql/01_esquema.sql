-- =====================================================================
--  PROYECTO: BASE DE DATOS PARA UNA RED SOCIAL
--  Archivo 01: Esquema (base de datos, tablas, restricciones, índices,
--              triggers y funciones de seguridad)
--  Motor: MySQL 8.0.19 o superior (probado en MySQL 8.0.40)
--  Orden de ejecución: 01 -> 02 -> 03 -> 04
--  El script es re-ejecutable: borra y vuelve a crear la base de datos.
--  En MySQL Workbench: abrir el archivo y ejecutar todo (rayo).
-- =====================================================================

DROP DATABASE IF EXISTS red_social;
CREATE DATABASE red_social CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE red_social;

-- ---------------------------------------------------------------------
-- UBICACIÓN (normalizada: país -> ciudad -> usuario)
-- ---------------------------------------------------------------------
CREATE TABLE paises (
    id      SMALLINT    NOT NULL AUTO_INCREMENT,
    nombre  VARCHAR(80) NOT NULL,
    CONSTRAINT pk_paises PRIMARY KEY (id),
    CONSTRAINT uq_paises_nombre UNIQUE (nombre)
) ENGINE = InnoDB;

CREATE TABLE ciudades (
    id       INT          NOT NULL AUTO_INCREMENT,
    pais_id  SMALLINT     NOT NULL,
    nombre   VARCHAR(100) NOT NULL,
    CONSTRAINT pk_ciudades PRIMARY KEY (id),
    CONSTRAINT uq_ciudad_pais UNIQUE (pais_id, nombre),
    CONSTRAINT fk_ciudades_pais FOREIGN KEY (pais_id) REFERENCES paises (id) ON DELETE RESTRICT
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- USUARIOS
--   La contraseña NUNCA se guarda en texto plano: se guarda un hash
--   SHA-512 con sal aleatoria por usuario y 1000 iteraciones
--   (ver fn_hash_contrasena al final de este archivo).
-- ---------------------------------------------------------------------
CREATE TABLE usuarios (
    id                BIGINT       NOT NULL AUTO_INCREMENT,
    nombre            VARCHAR(60)  NOT NULL,
    apellido          VARCHAR(60)  NOT NULL,
    correo            VARCHAR(150) NOT NULL,     -- la intercalación _ci hace el UNIQUE insensible a mayúsculas
    contrasena_hash   CHAR(128)    NOT NULL,
    contrasena_sal    CHAR(32)     NOT NULL,
    fecha_nacimiento  DATE         NOT NULL,
    genero            CHAR(1)      NULL,
    biografia         VARCHAR(300) NULL,
    ciudad_id         INT          NULL,
    fecha_registro    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ultimo_acceso     DATETIME     NULL,
    activo            BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_usuarios PRIMARY KEY (id),
    CONSTRAINT uq_usuarios_correo UNIQUE (correo),
    CONSTRAINT fk_usuarios_ciudad FOREIGN KEY (ciudad_id) REFERENCES ciudades (id) ON DELETE SET NULL,
    CONSTRAINT ck_usuario_correo  CHECK (correo LIKE '%_@_%._%'),
    CONSTRAINT ck_usuario_genero  CHECK (genero IN ('F', 'M', 'O')),
    CONSTRAINT ck_usuario_nacim   CHECK (fecha_nacimiento > '1900-01-01'),
    CONSTRAINT ck_usuario_hash    CHECK (CHAR_LENGTH(contrasena_hash) = 128 AND CHAR_LENGTH(contrasena_sal) = 32)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- PUBLICACIONES, COMENTARIOS Y "ME GUSTA"
-- ---------------------------------------------------------------------
CREATE TABLE publicaciones (
    id                 BIGINT      NOT NULL AUTO_INCREMENT,
    usuario_id         BIGINT      NOT NULL,
    contenido          TEXT        NOT NULL,
    privacidad         VARCHAR(10) NOT NULL DEFAULT 'publica',
    fecha_publicacion  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_publicaciones PRIMARY KEY (id),
    CONSTRAINT fk_publicaciones_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT ck_pub_contenido  CHECK (CHAR_LENGTH(TRIM(contenido)) BETWEEN 1 AND 5000),
    CONSTRAINT ck_pub_privacidad CHECK (privacidad IN ('publica', 'amigos'))
) ENGINE = InnoDB;

CREATE TABLE comentarios (
    id                 BIGINT        NOT NULL AUTO_INCREMENT,
    publicacion_id     BIGINT        NOT NULL,
    usuario_id         BIGINT        NOT NULL,
    contenido          VARCHAR(1000) NOT NULL,
    fecha_publicacion  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_comentarios PRIMARY KEY (id),
    CONSTRAINT fk_comentarios_publicacion FOREIGN KEY (publicacion_id) REFERENCES publicaciones (id) ON DELETE CASCADE,
    CONSTRAINT fk_comentarios_usuario     FOREIGN KEY (usuario_id)     REFERENCES usuarios (id)      ON DELETE CASCADE,
    CONSTRAINT ck_com_contenido CHECK (CHAR_LENGTH(TRIM(contenido)) > 0)
) ENGINE = InnoDB;

CREATE TABLE me_gusta (
    id              BIGINT   NOT NULL AUTO_INCREMENT,
    usuario_id      BIGINT   NOT NULL,
    publicacion_id  BIGINT   NOT NULL,
    fecha           DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_me_gusta PRIMARY KEY (id),
    CONSTRAINT uq_me_gusta UNIQUE (publicacion_id, usuario_id),   -- un usuario da 1 "me gusta" por publicación
    CONSTRAINT fk_me_gusta_usuario     FOREIGN KEY (usuario_id)     REFERENCES usuarios (id)      ON DELETE CASCADE,
    CONSTRAINT fk_me_gusta_publicacion FOREIGN KEY (publicacion_id) REFERENCES publicaciones (id) ON DELETE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- AMISTADES (relación N:M de usuarios consigo mismos)
--   usuario1_id = quien envía la solicitud, usuario2_id = quien la recibe
--   par_menor / par_mayor son columnas generadas que permiten un UNIQUE
--   que impide duplicados en ambos sentidos: (1,2) y (2,1) son la misma.
--   (MySQL no permite CHECK sobre columnas con ON DELETE CASCADE, por eso
--    "no ser amigo de uno mismo" se valida con un trigger.)
-- ---------------------------------------------------------------------
CREATE TABLE amistades (
    id               BIGINT      NOT NULL AUTO_INCREMENT,
    usuario1_id      BIGINT      NOT NULL,
    usuario2_id      BIGINT      NOT NULL,
    estado           VARCHAR(10) NOT NULL DEFAULT 'pendiente',
    fecha_solicitud  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_respuesta  DATETIME    NULL,
    par_menor        BIGINT      AS (LEAST(usuario1_id, usuario2_id)) VIRTUAL,
    par_mayor        BIGINT      AS (GREATEST(usuario1_id, usuario2_id)) VIRTUAL,
    CONSTRAINT pk_amistades PRIMARY KEY (id),
    CONSTRAINT uq_amistades_par UNIQUE (par_menor, par_mayor),
    CONSTRAINT fk_amistades_usuario1 FOREIGN KEY (usuario1_id) REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT fk_amistades_usuario2 FOREIGN KEY (usuario2_id) REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT ck_amistad_estado CHECK (estado IN ('pendiente', 'aceptada', 'rechazada'))
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- MENSAJES PRIVADOS
-- ---------------------------------------------------------------------
CREATE TABLE mensajes (
    id           BIGINT        NOT NULL AUTO_INCREMENT,
    emisor_id    BIGINT        NOT NULL,
    receptor_id  BIGINT        NOT NULL,
    contenido    VARCHAR(2000) NOT NULL,
    fecha_envio  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    leido        BOOLEAN       NOT NULL DEFAULT FALSE,
    CONSTRAINT pk_mensajes PRIMARY KEY (id),
    CONSTRAINT fk_mensajes_emisor   FOREIGN KEY (emisor_id)   REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT fk_mensajes_receptor FOREIGN KEY (receptor_id) REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT ck_mensaje_contenido CHECK (CHAR_LENGTH(TRIM(contenido)) > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- NOTIFICACIONES (incluye la cola de envío por correo)
-- ---------------------------------------------------------------------
CREATE TABLE notificaciones (
    id                  BIGINT       NOT NULL AUTO_INCREMENT,
    usuario_id          BIGINT       NOT NULL,    -- destinatario
    origen_usuario_id   BIGINT       NULL,        -- quien la genera
    tipo                VARCHAR(20)  NOT NULL,
    contenido           VARCHAR(500) NOT NULL,
    fecha_creacion      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    leida               BOOLEAN      NOT NULL DEFAULT FALSE,
    estado_correo       VARCHAR(10)  NOT NULL DEFAULT 'no_aplica',
    fecha_envio_correo  DATETIME     NULL,
    CONSTRAINT pk_notificaciones PRIMARY KEY (id),
    CONSTRAINT fk_notif_usuario FOREIGN KEY (usuario_id)        REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT fk_notif_origen  FOREIGN KEY (origen_usuario_id) REFERENCES usuarios (id) ON DELETE SET NULL,
    CONSTRAINT ck_notif_tipo   CHECK (tipo IN ('amistad', 'comentario', 'me_gusta', 'mensaje', 'aviso')),
    CONSTRAINT ck_notif_correo CHECK (estado_correo IN ('no_aplica', 'pendiente', 'enviado', 'fallido'))
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- SESIONES (historial de ingresos: base para "usuarios activos")
-- ---------------------------------------------------------------------
CREATE TABLE sesiones (
    id            BIGINT      NOT NULL AUTO_INCREMENT,
    usuario_id    BIGINT      NOT NULL,
    fecha_inicio  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ip            VARCHAR(45) NULL,       -- admite IPv4 e IPv6
    CONSTRAINT pk_sesiones PRIMARY KEY (id),
    CONSTRAINT fk_sesiones_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE
) ENGINE = InnoDB;

-- =====================================================================
--  ÍNDICES (optimización)
--  MySQL crea índices automáticamente para PRIMARY KEY, UNIQUE y para
--  las claves foráneas que no tengan uno; aquí se agregan los índices
--  compuestos de las consultas frecuentes.
-- =====================================================================
-- Búsqueda de usuarios por nombre o apellido (LIKE 'texto%')
CREATE INDEX ix_usuarios_nombre    ON usuarios (nombre);
CREATE INDEX ix_usuarios_apellido  ON usuarios (apellido);
CREATE INDEX ix_usuarios_fecha_nac ON usuarios (fecha_nacimiento);

-- Muro / perfil / publicaciones recientes
CREATE INDEX ix_publicaciones_usuario_fecha ON publicaciones (usuario_id, fecha_publicacion DESC);
CREATE INDEX ix_publicaciones_fecha         ON publicaciones (fecha_publicacion DESC);

CREATE INDEX ix_comentarios_pub_fecha  ON comentarios (publicacion_id, fecha_publicacion);
CREATE INDEX ix_comentarios_fecha      ON comentarios (fecha_publicacion);
CREATE INDEX ix_me_gusta_fecha         ON me_gusta (fecha);

-- Listar amigos (por estado) y solicitudes pendientes
CREATE INDEX ix_amistades_usuario1_estado ON amistades (usuario1_id, estado);
CREATE INDEX ix_amistades_usuario2_estado ON amistades (usuario2_id, estado);

-- Bandeja de entrada y conversaciones
CREATE INDEX ix_mensajes_receptor_fecha ON mensajes (receptor_id, fecha_envio DESC);
CREATE INDEX ix_mensajes_emisor_fecha   ON mensajes (emisor_id, fecha_envio DESC);

CREATE INDEX ix_notificaciones_usuario  ON notificaciones (usuario_id, fecha_creacion DESC);
-- Cola de correo: encontrar rápido las notificaciones pendientes de envío
CREATE INDEX ix_notificaciones_cola     ON notificaciones (estado_correo, fecha_creacion);

CREATE INDEX ix_sesiones_usuario_fecha  ON sesiones (usuario_id, fecha_inicio DESC);
CREATE INDEX ix_sesiones_fecha          ON sesiones (fecha_inicio);

-- =====================================================================
--  TRIGGERS Y FUNCIONES
--  (DELIMITER es necesario en MySQL Workbench / cliente mysql para
--   definir bloques BEGIN ... END)
-- =====================================================================
DELIMITER $$

-- Nadie puede ser amigo de sí mismo
CREATE TRIGGER tg_amistades_validar_ins BEFORE INSERT ON amistades
FOR EACH ROW
BEGIN
    IF NEW.usuario1_id = NEW.usuario2_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un usuario no puede ser amigo de sí mismo';
    END IF;
END$$

CREATE TRIGGER tg_amistades_validar_upd BEFORE UPDATE ON amistades
FOR EACH ROW
BEGIN
    IF NEW.usuario1_id = NEW.usuario2_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un usuario no puede ser amigo de sí mismo';
    END IF;
END$$

-- Nadie puede enviarse un mensaje a sí mismo
CREATE TRIGGER tg_mensajes_validar BEFORE INSERT ON mensajes
FOR EACH ROW
BEGIN
    IF NEW.emisor_id = NEW.receptor_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No puedes enviarte un mensaje a ti mismo';
    END IF;
END$$

-- Al registrar una sesión se actualiza usuarios.ultimo_acceso
CREATE TRIGGER tg_sesiones_ultimo_acceso AFTER INSERT ON sesiones
FOR EACH ROW
BEGIN
    UPDATE usuarios
       SET ultimo_acceso = GREATEST(COALESCE(ultimo_acceso, NEW.fecha_inicio), NEW.fecha_inicio)
     WHERE id = NEW.usuario_id;
END$$

-- Hash de contraseña: SHA-512 con sal y 1000 iteraciones (estiramiento de clave)
CREATE FUNCTION fn_hash_contrasena(p_clave VARCHAR(255), p_sal CHAR(32))
RETURNS CHAR(128)
DETERMINISTIC NO SQL
BEGIN
    DECLARE v_hash CHAR(128);
    DECLARE i INT DEFAULT 1;
    SET v_hash = SHA2(CONCAT(p_sal, p_clave), 512);
    WHILE i < 1000 DO
        SET v_hash = SHA2(CONCAT(v_hash, p_sal, p_clave), 512);
        SET i = i + 1;
    END WHILE;
    RETURN v_hash;
END$$

-- Autenticación: devuelve el id del usuario o NULL si la clave no coincide
CREATE FUNCTION fn_autenticar(p_correo VARCHAR(150), p_clave VARCHAR(255))
RETURNS BIGINT
READS SQL DATA
BEGIN
    DECLARE v_id BIGINT DEFAULT NULL;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_id = NULL;
    SELECT id INTO v_id
      FROM usuarios
     WHERE correo = TRIM(p_correo)
       AND activo
       AND contrasena_hash = fn_hash_contrasena(p_clave, contrasena_sal);
    RETURN v_id;
END$$

DELIMITER ;
