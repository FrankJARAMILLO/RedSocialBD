-- =====================================================================
--  Archivo 03: Vistas
--    A) Vistas auxiliares
--    B) Las 3 vistas solicitadas (perfil, muro, estadísticas)
--    C) Las consultas SQL del proyecto creadas como vistas (vc_01 ... vc_12)
--  Ninguna vista expone la columna contrasena_hash.
-- =====================================================================
SET search_path TO red_social, public;

-- =====================================================================
-- A) VISTAS AUXILIARES
-- =====================================================================

-- Amistades aceptadas en ambos sentidos: (usuario, amigo)
CREATE VIEW vw_amigos AS
SELECT usuario1_id AS usuario_id, usuario2_id AS amigo_id, fecha_respuesta AS amigos_desde
  FROM amistades WHERE estado = 'aceptada'
UNION ALL
SELECT usuario2_id, usuario1_id, fecha_respuesta
  FROM amistades WHERE estado = 'aceptada';

-- Toda acción de un usuario con su fecha (base de "usuarios activos")
CREATE VIEW vw_actividad_usuarios AS
SELECT usuario_id, fecha_publicacion AS fecha, 'publicacion' AS tipo FROM publicaciones
UNION ALL
SELECT usuario_id, fecha_publicacion, 'comentario' FROM comentarios
UNION ALL
SELECT usuario_id, fecha, 'me_gusta' FROM me_gusta
UNION ALL
SELECT emisor_id, fecha_envio, 'mensaje' FROM mensajes
UNION ALL
SELECT usuario_id, fecha_inicio, 'sesion' FROM sesiones;

-- Notificaciones que esperan ser enviadas por correo
CREATE VIEW vw_cola_correos AS
SELECT n.id AS notificacion_id,
       n.usuario_id,
       u.nombre || ' ' || u.apellido AS destinatario,
       u.correo,
       o.nombre || ' ' || o.apellido AS remitente,
       n.contenido,
       n.fecha_creacion
  FROM notificaciones n
  JOIN usuarios u      ON u.id = n.usuario_id
  LEFT JOIN usuarios o ON o.id = n.origen_usuario_id
 WHERE n.estado_correo = 'pendiente';

-- =====================================================================
-- B) VISTAS SOLICITADAS
-- =====================================================================

-- B1. Perfil de usuario resumido
CREATE VIEW vw_perfil_usuario AS
SELECT u.id                                   AS usuario_id,
       u.nombre || ' ' || u.apellido          AS nombre_completo,
       u.correo,
       date_part('year', age(u.fecha_nacimiento))::int AS edad,
       u.genero,
       u.biografia,
       c.nombre                               AS ciudad,
       p.nombre                               AS pais,
       u.fecha_registro,
       u.ultimo_acceso,
       u.activo,
       (SELECT count(*) FROM publicaciones x WHERE x.usuario_id = u.id)        AS total_publicaciones,
       (SELECT count(*) FROM vw_amigos a     WHERE a.usuario_id = u.id)        AS total_amigos,
       (SELECT count(*) FROM me_gusta mg
          JOIN publicaciones x ON x.id = mg.publicacion_id
         WHERE x.usuario_id = u.id)                                            AS me_gusta_recibidos,
       (SELECT count(*) FROM comentarios co  WHERE co.usuario_id = u.id)       AS comentarios_realizados,
       (SELECT max(x.fecha_publicacion) FROM publicaciones x WHERE x.usuario_id = u.id) AS ultima_publicacion
  FROM usuarios u
  LEFT JOIN ciudades c ON c.id = u.ciudad_id
  LEFT JOIN paises   p ON p.id = c.pais_id;

-- B2. Muro de noticias: publicaciones propias y de los amigos de cada lector
--     Uso: SELECT * FROM vw_muro_noticias WHERE lector_id = 1 ORDER BY fecha_publicacion DESC;
CREATE VIEW vw_muro_noticias AS
SELECT r.lector_id,
       pub.id                                 AS publicacion_id,
       pub.usuario_id                         AS autor_id,
       au.nombre || ' ' || au.apellido        AS autor,
       pub.contenido,
       pub.privacidad,
       pub.fecha_publicacion,
       (SELECT count(*) FROM me_gusta m    WHERE m.publicacion_id = pub.id) AS total_me_gusta,
       (SELECT count(*) FROM comentarios c WHERE c.publicacion_id = pub.id) AS total_comentarios,
       EXISTS (SELECT 1 FROM me_gusta m
                WHERE m.publicacion_id = pub.id AND m.usuario_id = r.lector_id) AS lector_dio_me_gusta
  FROM (SELECT id AS lector_id, id AS autor_id FROM usuarios      -- lo propio
        UNION ALL
        SELECT usuario_id, amigo_id FROM vw_amigos) r              -- lo de los amigos
  JOIN publicaciones pub ON pub.usuario_id = r.autor_id
  JOIN usuarios au       ON au.id = pub.usuario_id
 WHERE au.activo;

-- B3. Estadísticas generales de la red social (una sola fila)
CREATE VIEW vw_estadisticas_red AS
SELECT (SELECT count(*) FROM usuarios)                                         AS total_usuarios,
       (SELECT count(*) FROM usuarios WHERE activo)                            AS usuarios_habilitados,
       (SELECT count(DISTINCT usuario_id) FROM vw_actividad_usuarios
         WHERE fecha >= current_date)                                          AS usuarios_activos_hoy,
       (SELECT count(DISTINCT usuario_id) FROM vw_actividad_usuarios
         WHERE fecha >= now() - INTERVAL '7 days')                             AS usuarios_activos_7_dias,
       (SELECT count(DISTINCT usuario_id) FROM vw_actividad_usuarios
         WHERE fecha >= now() - INTERVAL '30 days')                            AS usuarios_activos_30_dias,
       (SELECT count(*) FROM publicaciones)                                    AS total_publicaciones,
       (SELECT count(*) FROM publicaciones WHERE fecha_publicacion >= current_date) AS publicaciones_hoy,
       (SELECT round(count(*) / 30.0, 2) FROM publicaciones
         WHERE fecha_publicacion >= now() - INTERVAL '30 days')                AS promedio_publicaciones_diarias,
       (SELECT count(*) FROM comentarios)                                      AS total_comentarios,
       (SELECT count(*) FROM me_gusta)                                         AS total_me_gusta,
       (SELECT count(*) FROM amistades WHERE estado = 'aceptada')              AS total_amistades,
       (SELECT round(2.0 * count(*) / NULLIF((SELECT count(*) FROM usuarios), 0), 2)
          FROM amistades WHERE estado = 'aceptada')                            AS promedio_amigos_por_usuario,
       (SELECT count(*) FROM mensajes)                                         AS total_mensajes,
       (SELECT p.id FROM publicaciones p
         ORDER BY (SELECT count(*) FROM me_gusta m WHERE m.publicacion_id = p.id)
                + (SELECT count(*) FROM comentarios c WHERE c.publicacion_id = p.id) DESC, p.id
         LIMIT 1)                                                              AS publicacion_mas_popular_id;

-- =====================================================================
-- C) CONSULTAS DEL PROYECTO (creadas como vistas)
--    El parámetro de cada consulta se aplica con WHERE al usar la vista;
--    ver ejemplos en 05_consultas_ejemplo.sql
-- =====================================================================

-- C1. Información de un usuario específico
CREATE VIEW vc_01_info_usuario AS
SELECT u.id AS usuario_id, u.nombre, u.apellido, u.correo, u.fecha_nacimiento,
       date_part('year', age(u.fecha_nacimiento))::int AS edad,
       u.genero, u.biografia, c.nombre AS ciudad, p.nombre AS pais,
       u.fecha_registro, u.ultimo_acceso, u.activo
  FROM usuarios u
  LEFT JOIN ciudades c ON c.id = u.ciudad_id
  LEFT JOIN paises   p ON p.id = c.pais_id;

-- C2. Amigos de un usuario
CREATE VIEW vc_02_amigos_usuario AS
SELECT a.usuario_id,
       a.amigo_id,
       u.nombre || ' ' || u.apellido AS amigo,
       u.correo,
       c.nombre AS ciudad,
       a.amigos_desde
  FROM vw_amigos a
  JOIN usuarios u      ON u.id = a.amigo_id
  LEFT JOIN ciudades c ON c.id = u.ciudad_id;

-- C3. Búsqueda de usuarios por nombre o apellido
--     texto_busqueda usa la misma expresión que el índice ix_usuarios_nombre_trgm
CREATE VIEW vc_03_buscar_usuarios AS
SELECT u.id AS usuario_id, u.nombre, u.apellido,
       u.nombre || ' ' || u.apellido      AS nombre_completo,
       c.nombre AS ciudad, p.nombre AS pais,
       lower(u.nombre || ' ' || u.apellido) AS texto_busqueda
  FROM usuarios u
  LEFT JOIN ciudades c ON c.id = u.ciudad_id
  LEFT JOIN paises   p ON p.id = c.pais_id
 WHERE u.activo;

-- C4. Publicaciones públicas más recientes
CREATE VIEW vc_04_publicaciones_recientes AS
SELECT pub.id AS publicacion_id, pub.usuario_id AS autor_id,
       u.nombre || ' ' || u.apellido AS autor,
       pub.contenido, pub.fecha_publicacion
  FROM publicaciones pub
  JOIN usuarios u ON u.id = pub.usuario_id
 WHERE pub.privacidad = 'publica' AND u.activo
 ORDER BY pub.fecha_publicacion DESC;

-- C5. Número de "me gusta" de cada publicación
CREATE VIEW vc_05_me_gusta_por_publicacion AS
SELECT pub.id AS publicacion_id,
       u.nombre || ' ' || u.apellido AS autor,
       left(pub.contenido, 60) AS resumen,
       count(mg.id) AS total_me_gusta
  FROM publicaciones pub
  JOIN usuarios u      ON u.id = pub.usuario_id
  LEFT JOIN me_gusta mg ON mg.publicacion_id = pub.id
 GROUP BY pub.id, u.nombre, u.apellido;

-- C6. Comentarios de una publicación
CREATE VIEW vc_06_comentarios_publicacion AS
SELECT c.publicacion_id, c.id AS comentario_id, c.usuario_id,
       u.nombre || ' ' || u.apellido AS autor,
       c.contenido, c.fecha_publicacion
  FROM comentarios c
  JOIN usuarios u ON u.id = c.usuario_id
 ORDER BY c.publicacion_id, c.fecha_publicacion;

-- C7. Usuarios que cumplen ciertos criterios (edad, género, ubicación)
CREATE VIEW vc_07_usuarios_criterios AS
SELECT u.id AS usuario_id,
       u.nombre || ' ' || u.apellido AS nombre_completo,
       u.genero, u.fecha_nacimiento,
       date_part('year', age(u.fecha_nacimiento))::int AS edad,
       c.nombre AS ciudad, p.nombre AS pais, u.fecha_registro
  FROM usuarios u
  LEFT JOIN ciudades c ON c.id = u.ciudad_id
  LEFT JOIN paises   p ON p.id = c.pais_id
 WHERE u.activo;

-- C8. Estadísticas de uso por día (últimos 30 días)
CREATE VIEW vc_08_estadisticas_diarias AS
SELECT d::date AS fecha,
       (SELECT count(*) FROM publicaciones WHERE fecha_publicacion >= d AND fecha_publicacion < d + INTERVAL '1 day') AS publicaciones,
       (SELECT count(*) FROM comentarios   WHERE fecha_publicacion >= d AND fecha_publicacion < d + INTERVAL '1 day') AS comentarios,
       (SELECT count(*) FROM me_gusta      WHERE fecha >= d AND fecha < d + INTERVAL '1 day')                         AS me_gusta,
       (SELECT count(DISTINCT usuario_id) FROM vw_actividad_usuarios
         WHERE fecha >= d AND fecha < d + INTERVAL '1 day')                                                         AS usuarios_activos
  FROM generate_series(current_date - 29, current_date, INTERVAL '1 day') AS d;

-- C9. Usuarios activos en los últimos 30 días y su nivel de actividad
CREATE VIEW vc_09_usuarios_activos AS
SELECT a.usuario_id,
       u.nombre || ' ' || u.apellido AS nombre_completo,
       max(a.fecha)                                   AS ultima_actividad,
       count(*)                                       AS acciones,
       count(*) FILTER (WHERE a.tipo = 'publicacion') AS publicaciones,
       count(*) FILTER (WHERE a.tipo = 'comentario')  AS comentarios,
       count(*) FILTER (WHERE a.tipo = 'me_gusta')    AS me_gusta,
       count(*) FILTER (WHERE a.tipo = 'mensaje')     AS mensajes,
       count(*) FILTER (WHERE a.tipo = 'sesion')      AS sesiones
  FROM vw_actividad_usuarios a
  JOIN usuarios u ON u.id = a.usuario_id
 WHERE a.fecha >= now() - INTERVAL '30 days'
 GROUP BY a.usuario_id, u.nombre, u.apellido
 ORDER BY acciones DESC;

-- C10. Publicaciones más populares (me gusta + 2 x comentarios)
CREATE VIEW vc_10_publicaciones_populares AS
SELECT pub.id AS publicacion_id,
       u.nombre || ' ' || u.apellido AS autor,
       left(pub.contenido, 60)       AS resumen,
       coalesce(mg.total, 0)         AS me_gusta,
       coalesce(co.total, 0)         AS comentarios,
       coalesce(mg.total, 0) + 2 * coalesce(co.total, 0) AS puntaje
  FROM publicaciones pub
  JOIN usuarios u ON u.id = pub.usuario_id
  LEFT JOIN (SELECT publicacion_id, count(*) AS total FROM me_gusta    GROUP BY publicacion_id) mg ON mg.publicacion_id = pub.id
  LEFT JOIN (SELECT publicacion_id, count(*) AS total FROM comentarios GROUP BY publicacion_id) co ON co.publicacion_id = pub.id
 ORDER BY puntaje DESC, pub.fecha_publicacion DESC;

-- C11. Sugerencias de amistad (amigos de mis amigos que aún no son mis amigos)
CREATE VIEW vc_11_sugerencias_amistad AS
SELECT s.usuario_id, s.sugerido_id,
       u.nombre || ' ' || u.apellido AS sugerido,
       s.amigos_en_comun
  FROM (SELECT a1.usuario_id, a2.amigo_id AS sugerido_id, count(*) AS amigos_en_comun
          FROM vw_amigos a1
          JOIN vw_amigos a2 ON a2.usuario_id = a1.amigo_id
         WHERE a2.amigo_id <> a1.usuario_id
           AND NOT EXISTS (SELECT 1 FROM amistades x
                            WHERE LEAST(x.usuario1_id, x.usuario2_id)    = LEAST(a1.usuario_id, a2.amigo_id)
                              AND GREATEST(x.usuario1_id, x.usuario2_id) = GREATEST(a1.usuario_id, a2.amigo_id))
         GROUP BY a1.usuario_id, a2.amigo_id) s
  JOIN usuarios u ON u.id = s.sugerido_id
 WHERE u.activo
 ORDER BY s.usuario_id, s.amigos_en_comun DESC;

-- C12. Mensajes con nombre de emisor y receptor (bandeja / conversación)
CREATE VIEW vc_12_mensajes AS
SELECT m.id AS mensaje_id,
       m.emisor_id,   e.nombre || ' ' || e.apellido AS emisor,
       m.receptor_id, r.nombre || ' ' || r.apellido AS receptor,
       m.contenido, m.fecha_envio, m.leido
  FROM mensajes m
  JOIN usuarios e ON e.id = m.emisor_id
  JOIN usuarios r ON r.id = m.receptor_id;

-- =====================================================================
--  SEGURIDAD: rol de solo lectura que puede consultar las vistas
--  pero NO las tablas (por lo tanto nunca ve los hashes de contraseña).
-- =====================================================================
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_consulta_red_social') THEN
        CREATE ROLE rol_consulta_red_social NOLOGIN;
    END IF;
END;
$$;

GRANT USAGE ON SCHEMA red_social TO rol_consulta_red_social;
GRANT SELECT ON
    vw_perfil_usuario, vw_muro_noticias, vw_estadisticas_red,
    vc_01_info_usuario, vc_02_amigos_usuario, vc_03_buscar_usuarios, vc_04_publicaciones_recientes,
    vc_05_me_gusta_por_publicacion, vc_06_comentarios_publicacion, vc_07_usuarios_criterios,
    vc_08_estadisticas_diarias, vc_09_usuarios_activos, vc_10_publicaciones_populares,
    vc_11_sugerencias_amistad, vc_12_mensajes
TO rol_consulta_red_social;
