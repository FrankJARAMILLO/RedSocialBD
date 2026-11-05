-- =====================================================================
--  Archivo 03: Procedimientos almacenados  (MySQL 8)
--    1. sp_insertar_usuario      -> registra un usuario con la clave cifrada
--    2. sp_eliminar_publicacion  -> elimina una publicación (y en cascada sus
--                                   comentarios y "me gusta")
--    3. sp_notificar_amigos      -> crea una notificación para cada amigo y la
--                                   deja en la cola de correo
--  El último parámetro (OUT) devuelve el resultado:
--    CALL sp_insertar_usuario(..., @id);  SELECT @id;
-- =====================================================================
USE red_social;

DROP PROCEDURE IF EXISTS sp_insertar_usuario;
DROP PROCEDURE IF EXISTS sp_eliminar_publicacion;
DROP PROCEDURE IF EXISTS sp_notificar_amigos;

DELIMITER $$

-- ---------------------------------------------------------------------
-- 1. Insertar un nuevo usuario
--    CALL sp_insertar_usuario('Ana', 'Ruiz', 'ana.ruiz@correo.com', 'Clave123*',
--                             '2002-04-10', 'F', 1, 'Hola!', @id);
--    SELECT @id;
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_insertar_usuario(
    IN  p_nombre            VARCHAR(60),
    IN  p_apellido          VARCHAR(60),
    IN  p_correo            VARCHAR(150),
    IN  p_contrasena        VARCHAR(255),
    IN  p_fecha_nacimiento  DATE,
    IN  p_genero            CHAR(1),
    IN  p_ciudad_id         INT,
    IN  p_biografia         VARCHAR(300),
    OUT p_usuario_id        BIGINT
)
BEGIN
    DECLARE v_sal CHAR(32);

    IF COALESCE(TRIM(p_nombre), '') = '' OR COALESCE(TRIM(p_apellido), '') = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre y el apellido son obligatorios';
    END IF;

    IF p_contrasena IS NULL OR CHAR_LENGTH(p_contrasena) < 8
       OR p_contrasena NOT REGEXP '[0-9]' OR p_contrasena NOT REGEXP '[[:alpha:]]' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La contraseña debe tener mínimo 8 caracteres e incluir letras y números';
    END IF;

    IF p_fecha_nacimiento IS NULL OR p_fecha_nacimiento > CURDATE() - INTERVAL 13 YEAR THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario debe tener al menos 13 años';
    END IF;

    IF EXISTS (SELECT 1 FROM usuarios WHERE correo = TRIM(p_correo)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe un usuario registrado con ese correo';
    END IF;

    SET v_sal = HEX(RANDOM_BYTES(16));        -- sal aleatoria de 32 caracteres

    INSERT INTO usuarios (nombre, apellido, correo, contrasena_hash, contrasena_sal,
                          fecha_nacimiento, genero, ciudad_id, biografia)
    VALUES (TRIM(p_nombre), TRIM(p_apellido), LOWER(TRIM(p_correo)),
            fn_hash_contrasena(p_contrasena, v_sal), v_sal,
            p_fecha_nacimiento, NULLIF(UPPER(TRIM(p_genero)), ''), p_ciudad_id,
            NULLIF(TRIM(p_biografia), ''));

    SET p_usuario_id = LAST_INSERT_ID();
END$$

-- ---------------------------------------------------------------------
-- 2. Eliminar una publicación
--    p_usuario_id = quien solicita el borrado; solo el autor puede borrarla.
--    Si se envía NULL se omite la validación (uso administrativo).
--    CALL sp_eliminar_publicacion(17, 5, @r);  SELECT @r;
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_eliminar_publicacion(
    IN  p_publicacion_id  BIGINT,
    IN  p_usuario_id      BIGINT,
    OUT p_resultado       VARCHAR(200)
)
BEGIN
    DECLARE v_autor        BIGINT DEFAULT NULL;
    DECLARE v_comentarios  INT;
    DECLARE v_me_gusta     INT;

    SELECT usuario_id INTO v_autor
      FROM publicaciones
     WHERE id = p_publicacion_id
       FOR UPDATE;

    IF v_autor IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La publicación no existe';
    END IF;

    IF p_usuario_id IS NOT NULL AND v_autor <> p_usuario_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo el autor puede eliminar la publicación';
    END IF;

    SELECT COUNT(*) INTO v_comentarios FROM comentarios WHERE publicacion_id = p_publicacion_id;
    SELECT COUNT(*) INTO v_me_gusta    FROM me_gusta    WHERE publicacion_id = p_publicacion_id;

    -- ON DELETE CASCADE borra los comentarios y "me gusta" asociados
    DELETE FROM publicaciones WHERE id = p_publicacion_id;

    SET p_resultado = CONCAT('Publicación ', p_publicacion_id, ' eliminada junto con ',
                             v_comentarios, ' comentario(s) y ', v_me_gusta, ' "me gusta"');
END$$

-- ---------------------------------------------------------------------
-- 3. Enviar una notificación a los amigos de un usuario (correo)
--    Inserta una notificación por amigo con estado_correo = 'pendiente'
--    (cola de correo). La aplicación lee la vista vw_cola_correos y envía
--    los correos.
--    CALL sp_notificar_amigos(1, 'Mañana hay grupo de estudio', @total);  SELECT @total;
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_notificar_amigos(
    IN  p_usuario_id  BIGINT,
    IN  p_mensaje     VARCHAR(400),
    OUT p_total       INT
)
BEGIN
    DECLARE v_nombre VARCHAR(130) DEFAULT NULL;

    SELECT CONCAT(nombre, ' ', apellido) INTO v_nombre
      FROM usuarios
     WHERE id = p_usuario_id AND activo;

    IF v_nombre IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario no existe o está inactivo';
    END IF;

    IF COALESCE(TRIM(p_mensaje), '') = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El mensaje de la notificación no puede estar vacío';
    END IF;

    INSERT INTO notificaciones (usuario_id, origen_usuario_id, tipo, contenido, estado_correo)
    SELECT a.amigo_id, p_usuario_id, 'aviso',
           LEFT(CONCAT(v_nombre, ': ', TRIM(p_mensaje)), 500), 'pendiente'
      FROM vw_amigos a
      JOIN usuarios u ON u.id = a.amigo_id AND u.activo
     WHERE a.usuario_id = p_usuario_id;

    SET p_total = ROW_COUNT();
END$$

DELIMITER ;
