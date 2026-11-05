-- =====================================================================
--  Archivo 04: Procedimientos almacenados
--    1. sp_insertar_usuario      -> registra un usuario con la clave cifrada
--    2. sp_eliminar_publicacion  -> elimina una publicación (y en cascada sus
--                                   comentarios y "me gusta")
--    3. sp_notificar_amigos      -> crea una notificación para cada amigo y la
--                                   deja en la cola de correo
-- =====================================================================
SET search_path TO red_social, public;

-- ---------------------------------------------------------------------
-- 1. Insertar un nuevo usuario
--    CALL sp_insertar_usuario('Ana', 'Ruiz', 'ana.ruiz@correo.com', 'Clave123*',
--                             '2002-04-10', 'F', 1, 'Hola!', NULL);
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_insertar_usuario(
    p_nombre            TEXT,
    p_apellido          TEXT,
    p_correo            TEXT,
    p_contrasena        TEXT,
    p_fecha_nacimiento  DATE,
    p_genero            TEXT    DEFAULT NULL,
    p_ciudad_id         INTEGER DEFAULT NULL,
    p_biografia         TEXT    DEFAULT NULL,
    INOUT p_usuario_id  BIGINT  DEFAULT NULL
)
LANGUAGE plpgsql AS $$
BEGIN
    IF coalesce(btrim(p_nombre), '') = '' OR coalesce(btrim(p_apellido), '') = '' THEN
        RAISE EXCEPTION 'El nombre y el apellido son obligatorios';
    END IF;

    IF p_contrasena IS NULL OR length(p_contrasena) < 8
       OR p_contrasena !~ '[0-9]' OR p_contrasena !~ '[[:alpha:]]' THEN
        RAISE EXCEPTION 'La contraseña debe tener mínimo 8 caracteres e incluir letras y números';
    END IF;

    IF p_fecha_nacimiento IS NULL OR p_fecha_nacimiento > current_date - INTERVAL '13 years' THEN
        RAISE EXCEPTION 'El usuario debe tener al menos 13 años';
    END IF;

    IF EXISTS (SELECT 1 FROM usuarios WHERE lower(correo) = lower(btrim(p_correo))) THEN
        RAISE EXCEPTION 'Ya existe un usuario registrado con el correo %', p_correo
              USING ERRCODE = 'unique_violation';
    END IF;

    INSERT INTO usuarios (nombre, apellido, correo, contrasena_hash, fecha_nacimiento,
                          genero, ciudad_id, biografia)
    VALUES (btrim(p_nombre), btrim(p_apellido), lower(btrim(p_correo)),
            crypt(p_contrasena, gen_salt('bf', 10)),           -- bcrypt con costo 10
            p_fecha_nacimiento, NULLIF(upper(btrim(p_genero)), ''), p_ciudad_id,
            NULLIF(btrim(p_biografia), ''))
    RETURNING id INTO p_usuario_id;

    RAISE NOTICE 'Usuario % creado con id %', p_correo, p_usuario_id;
END;
$$;

-- ---------------------------------------------------------------------
-- 2. Eliminar una publicación
--    p_usuario_id = quien solicita el borrado; solo el autor puede borrarla.
--    Si se envía NULL se omite la validación (uso administrativo).
--    CALL sp_eliminar_publicacion(5, 5, NULL);
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_eliminar_publicacion(
    p_publicacion_id   BIGINT,
    p_usuario_id       BIGINT,
    INOUT p_resultado  TEXT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_autor        BIGINT;
    v_comentarios  INTEGER;
    v_me_gusta     INTEGER;
BEGIN
    SELECT usuario_id INTO v_autor
      FROM publicaciones
     WHERE id = p_publicacion_id
       FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La publicación % no existe', p_publicacion_id;
    END IF;

    IF p_usuario_id IS NOT NULL AND v_autor <> p_usuario_id THEN
        RAISE EXCEPTION 'Solo el autor puede eliminar la publicación %', p_publicacion_id
              USING ERRCODE = 'insufficient_privilege';
    END IF;

    SELECT count(*) INTO v_comentarios FROM comentarios WHERE publicacion_id = p_publicacion_id;
    SELECT count(*) INTO v_me_gusta    FROM me_gusta    WHERE publicacion_id = p_publicacion_id;

    -- ON DELETE CASCADE borra los comentarios y "me gusta" asociados
    DELETE FROM publicaciones WHERE id = p_publicacion_id;

    p_resultado := format('Publicación %s eliminada junto con %s comentario(s) y %s "me gusta"',
                          p_publicacion_id, v_comentarios, v_me_gusta);
    RAISE NOTICE '%', p_resultado;
END;
$$;

-- ---------------------------------------------------------------------
-- 3. Enviar una notificación a los amigos de un usuario (correo)
--    Inserta una notificación por amigo con estado_correo = 'pendiente'
--    (cola de correo) y emite pg_notify('cola_correos') para que la
--    aplicación envíe los correos.
--    CALL sp_notificar_amigos(1, 'Mañana hay grupo de estudio', NULL);
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_notificar_amigos(
    p_usuario_id   BIGINT,
    p_mensaje      TEXT,
    INOUT p_total  INTEGER DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_nombre TEXT;
BEGIN
    SELECT nombre || ' ' || apellido INTO v_nombre
      FROM usuarios
     WHERE id = p_usuario_id AND activo;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El usuario % no existe o está inactivo', p_usuario_id;
    END IF;

    IF coalesce(btrim(p_mensaje), '') = '' THEN
        RAISE EXCEPTION 'El mensaje de la notificación no puede estar vacío';
    END IF;

    INSERT INTO notificaciones (usuario_id, origen_usuario_id, tipo, contenido, estado_correo)
    SELECT a.amigo_id, p_usuario_id, 'aviso',
           left(v_nombre || ': ' || btrim(p_mensaje), 500), 'pendiente'
      FROM vw_amigos a
      JOIN usuarios u ON u.id = a.amigo_id AND u.activo
     WHERE a.usuario_id = p_usuario_id;

    GET DIAGNOSTICS p_total = ROW_COUNT;

    PERFORM pg_notify('cola_correos',
                      json_build_object('origen', p_usuario_id, 'total', p_total)::text);

    RAISE NOTICE '% notificación(es) en cola de correo', p_total;
END;
$$;
