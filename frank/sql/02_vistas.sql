-- =====================================================================
--  Archivo 02: Vistas  (MySQL 8)
--    A) Vistas auxiliares
--    B) Las 3 vistas solicitadas (perfil, muro, estadísticas)
--    C) Las consultas SQL del proyecto creadas como vistas (vc_01 ... vc_12)
--  Ninguna vista expone contrasena_hash ni contrasena_sal.
-- =====================================================================
USE red_social;

-- =====================================================================
-- A) VISTAS AUXILIARES
-- =====================================================================

-- Amistades aceptadas en ambos sentidos: (usuario, amigo)
CREATE OR REPLACE VIEW vw_amigos AS
SELECT usuario1_id AS usuario_id, usuario2_id AS amigo_id, fecha_respuesta AS amigos_desde
  FROM amistades WHERE estado = 'aceptada'
UNION ALL
SELECT usuario2_id, usuario1_id, fecha_respuesta
  FROM amistades WHERE estado = 'aceptada';

-- Toda acción de un usuario con su fecha (base de "usuarios activos")
CREATE OR REPLACE VIEW vw_actividad_usuarios AS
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
CREATE OR REPLACE VIEW vw_cola_correos AS
SELECT n.id AS notificacion_id,
       n.usuario_id,
       CONCAT(u.nombre, ' ', u.apellido) AS destinatario,
       u.correo,
       CONCAT(o.nombre, ' ', o.apellido) AS remitente,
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
CREATE OR REPLACE VIEW vw_perfil_usuario AS
SELECT u.id                                           AS usuario_id,
       CONCAT(u.nombre, ' ', u.apellido)              AS nombre_completo,
       u.correo,
       TIMESTAMPDIFF(YEAR, u.fecha_nacimiento, CURDATE()) AS edad,
       u.genero,
       u.biografia,
       c.nombre                                       AS ciudad,
       p.nombre                                       AS pais,
       u.fecha_registro,
       u.ultimo_acceso,
       u.activo,
       (SELECT COUNT(*) FROM publicaciones x WHERE x.usuario_id = u.id)        AS total_publicaciones,
       (SELECT COUNT(*) FROM vw_amigos a     WHERE a.usuario_id = u.id)        AS total_amigos,
       (SELECT COUNT(*) FROM me_gusta mg
          JOIN publicaciones x ON x.id = mg.publicacion_id
         WHERE x.usuario_id = u.id)                                            AS me_gusta_recibidos,
       (SELECT COUNT(*) FROM comentarios co  WHERE co.usuario_id = u.id)       AS comentarios_realizados,
       (SELECT MAX(x.fecha_publicacion) FROM publicaciones x WHERE x.usuario_id = u.id) AS ultima_publicacion
  FROM usuarios u
  LEFT JOIN ciudades c ON c.id = u.ciudad_id
  LEFT JOIN paises   p ON p.id = c.pais_id;

-- B2. Muro de noticias: publicaciones propias y de los amigos de cada lector
--     Uso: SELECT * FROM vw_muro_noticias WHERE lector_id = 1 ORDER BY fecha_publicacion DESC;
CREATE OR REPLACE VIEW vw_muro_noticias AS
SELECT r.lector_id,
       pub.id                                 AS publicacion_id,
       pub.usuario_id                         AS autor_id,
       CONCAT(au.nombre, ' ', au.apellido)    AS autor,
       pub.contenido,
       pub.privacidad,
       pub.fecha_publicacion,
       (SELECT COUNT(*) FROM me_gusta m    WHERE m.publicacion_id = pub.id) AS total_me_gusta,
       (SELECT COUNT(*) FROM comentarios c WHERE c.publicacion_id = pub.id) AS total_comentarios,
       EXISTS (SELECT 1 FROM me_gusta m
                WHERE m.publicacion_id = pub.id AND m.usuario_id = r.lector_id) AS lector_dio_me_gusta
  FROM (SELECT id AS lector_id, id AS autor_id FROM usuarios      -- lo propio
        UNION ALL
        SELECT usuario_id, amigo_id FROM vw_amigos) r              -- lo de los amigos
  JOIN publicaciones pub ON pub.usuario_id = r.autor_id
  JOIN usuarios au       ON au.id = pub.usuario_id
 WHERE au.activo;

-- B3. Estadísticas generales de la red social (una sola fila)
CREATE OR REPLACE VIEW vw_estadisticas_red AS
SELECT (SELECT COUNT(*) FROM usuarios)                                         AS total_usuarios,
       (SELECT COUNT(*) FROM usuarios WHERE activo)                            AS usuarios_habilitados,
       (SELECT COUNT(DISTINCT usuario_id) FROM vw_actividad_usuarios
         WHERE fecha >= CURDATE())                                             AS usuarios_activos_hoy,
       (SELECT COUNT(DISTINCT usuario_id) FROM vw_actividad_usuarios
         WHERE fecha >= NOW() - INTERVAL 7 DAY)                                AS usuarios_activos_7_dias,
       (SELECT COUNT(DISTINCT usuario_id) FROM vw_actividad_usuarios
         WHERE fecha >= NOW() - INTERVAL 30 DAY)                               AS usuarios_activos_30_dias,
       (SELECT COUNT(*) FROM publicaciones)                                    AS total_publicaciones,
       (SELECT COUNT(*) FROM publicaciones WHERE fecha_publicacion >= CURDATE()) AS publicaciones_hoy,
       (SELECT ROUND(COUNT(*) / 30, 2) FROM publicaciones
         WHERE fecha_publicacion >= NOW() - INTERVAL 30 DAY)                   AS promedio_publicaciones_diarias,
       (SELECT COUNT(*) FROM comentarios)                                      AS total_comentarios,
       (SELECT COUNT(*) FROM me_gusta)                                         AS total_me_gusta,
       (SELECT COUNT(*) FROM amistades WHERE estado = 'aceptada')              AS total_amistades,
       (SELECT ROUND(2 * COUNT(*) / NULLIF((SELECT COUNT(*) FROM usuarios), 0), 2)
          FROM amistades WHERE estado = 'aceptada')                            AS promedio_amigos_por_usuario,
       (SELECT COUNT(*) FROM mensajes)                                         AS total_mensajes,
       (SELECT p.id FROM publicaciones p
         ORDER BY (SELECT COUNT(*) FROM me_gusta m WHERE m.publicacion_id = p.id)
                + (SELECT COUNT(*) FROM comentarios c WHERE c.publicacion_id = p.id) DESC, p.id
         LIMIT 1)                                                              AS publicacion_mas_popular_id;

-- =====================================================================
-- C) CONSULTAS DEL PROYECTO (creadas como vistas)
--    El parámetro de cada consulta se aplica con WHERE al usar la vista;
--    ver ejemplos en 05_consultas_ejemplo.sql
-- =====================================================================

-- C1. Información de un usuario específico
CREATE OR REPLACE VIEW vc_01_info_usuario AS
SELECT u.id AS usuario_id, u.nombre, u.apellido, u.correo, u.fecha_nacimiento,
       TIMESTAMPDIFF(YEAR, u.fecha_nacimiento, CURDATE()) AS edad,
       u.genero, u.biografia, c.nombre AS ciudad, p.nombre AS pais,
       u.fecha_registro, u.ultimo_acceso, u.activo
  FROM usuarios u
  LEFT JOIN ciudades c ON c.id = u.ciudad_id
  LEFT JOIN paises   p ON p.id = c.pais_id;

-- C2. Amigos de un usuario
CREATE OR REPLACE VIEW vc_02_amigos_usuario AS
SELECT a.usuario_id,
       a.amigo_id,
       CONCAT(u.nombre, ' ', u.apellido) AS amigo,
       u.correo,
       c.nombre AS ciudad,
       a.amigos_desde
  FROM vw_amigos a
  JOIN usuarios u      ON u.id = a.amigo_id
  LEFT JOIN ciudades c ON c.id = u.ciudad_id;

-- C3. Búsqueda de usuarios por nombre o apellido
--     Uso: WHERE nombre LIKE 'mar%' OR apellido LIKE 'mar%'
--     (búsqueda por prefijo: usa los índices ix_usuarios_nombre / ix_usuarios_apellido;
--      la intercalación utf8mb4_0900_ai_ci ignora mayúsculas y tildes)
CREATE OR REPLACE VIEW vc_03_buscar_usuarios AS
SELECT u.id AS usuario_id, u.nombre, u.apellido,
       CONCAT(u.nombre, ' ', u.apellido) AS nombre_completo,
       c.nombre AS ciudad, p.nombre AS pais
  FROM usuarios u
  LEFT JOIN ciudades c ON c.id = u.ciudad_id
  LEFT JOIN paises   p ON p.id = c.pais_id
 WHERE u.activo;

-- C4. Publicaciones públicas más recientes
CREATE OR REPLACE VIEW vc_04_publicaciones_recientes AS
SELECT pub.id AS publicacion_id, pub.usuario_id AS autor_id,
       CONCAT(u.nombre, ' ', u.apellido) AS autor,
       pub.contenido, pub.fecha_publicacion
  FROM publicaciones pub
  JOIN usuarios u ON u.id = pub.usuario_id
 WHERE pub.privacidad = 'publica' AND u.activo
 ORDER BY pub.fecha_publicacion DESC;

-- C5. Número de "me gusta" de cada publicación
CREATE OR REPLACE VIEW vc_05_me_gusta_por_publicacion AS
SELECT pub.id AS publicacion_id,
       CONCAT(u.nombre, ' ', u.apellido) AS autor,
       LEFT(pub.contenido, 60) AS resumen,
       COUNT(mg.id) AS total_me_gusta
  FROM publicaciones pub
  JOIN usuarios u       ON u.id = pub.usuario_id
  LEFT JOIN me_gusta mg ON mg.publicacion_id = pub.id
 GROUP BY pub.id, u.nombre, u.apellido, pub.contenido;

-- C6. Comentarios de una publicación
CREATE OR REPLACE VIEW vc_06_comentarios_publicacion AS
SELECT c.publicacion_id, c.id AS comentario_id, c.usuario_id,
       CONCAT(u.nombre, ' ', u.apellido) AS autor,
       c.contenido, c.fecha_publicacion
  FROM comentarios c
  JOIN usuarios u ON u.id = c.usuario_id
 ORDER BY c.publicacion_id, c.fecha_publicacion;

-- C7. Usuarios que cumplen ciertos criterios (edad, género, ubicación)
CREATE OR REPLACE VIEW vc_07_usuarios_criterios AS
SELECT u.id AS usuario_id,
       CONCAT(u.nombre, ' ', u.apellido) AS nombre_completo,
       u.genero, u.fecha_nacimiento,
       TIMESTAMPDIFF(YEAR, u.fecha_nacimiento, CURDATE()) AS edad,
       c.nombre AS ciudad, p.nombre AS pais, u.fecha_registro
  FROM usuarios u
  LEFT JOIN ciudades c ON c.id = u.ciudad_id
  LEFT JOIN paises   p ON p.id = c.pais_id
 WHERE u.activo;

-- C8. Estadísticas de uso por día (últimos 30 días)
--     Los 30 días se generan con un CTE recursivo.
CREATE OR REPLACE VIEW vc_08_estadisticas_diarias AS
WITH RECURSIVE dias (d) AS (
    SELECT CURDATE() - INTERVAL 29 DAY
    UNION ALL
    SELECT d + INTERVAL 1 DAY FROM dias WHERE d < CURDATE()
)
SELECT d AS fecha,
       (SELECT COUNT(*) FROM publicaciones WHERE fecha_publicacion >= d AND fecha_publicacion < d + INTERVAL 1 DAY) AS publicaciones,
       (SELECT COUNT(*) FROM comentarios   WHERE fecha_publicacion >= d AND fecha_publicacion < d + INTERVAL 1 DAY) AS comentarios,
       (SELECT COUNT(*) FROM me_gusta      WHERE fecha >= d AND fecha < d + INTERVAL 1 DAY)                         AS me_gusta,
       (SELECT COUNT(DISTINCT usuario_id) FROM vw_actividad_usuarios
         WHERE fecha >= d AND fecha < d + INTERVAL 1 DAY)                                                         AS usuarios_activos
  FROM dias;

-- C9. Usuarios activos en los últimos 30 días y su nivel de actividad
CREATE OR REPLACE VIEW vc_09_usuarios_activos AS
SELECT a.usuario_id,
       CONCAT(u.nombre, ' ', u.apellido) AS nombre_completo,
       MAX(a.fecha)                      AS ultima_actividad,
       COUNT(*)                          AS acciones,
       SUM(a.tipo = 'publicacion')       AS publicaciones,
       SUM(a.tipo = 'comentario')        AS comentarios,
       SUM(a.tipo = 'me_gusta')          AS me_gusta,
       SUM(a.tipo = 'mensaje')           AS mensajes,
       SUM(a.tipo = 'sesion')            AS sesiones
  FROM vw_actividad_usuarios a
  JOIN usuarios u ON u.id = a.usuario_id
 WHERE a.fecha >= NOW() - INTERVAL 30 DAY
 GROUP BY a.usuario_id, u.nombre, u.apellido
 ORDER BY acciones DESC;

-- C10. Publicaciones más populares (me gusta + 2 x comentarios)
CREATE OR REPLACE VIEW vc_10_publicaciones_populares AS
SELECT pub.id AS publicacion_id,
       CONCAT(u.nombre, ' ', u.apellido) AS autor,
       LEFT(pub.contenido, 60)           AS resumen,
       COALESCE(mg.total, 0)             AS me_gusta,
       COALESCE(co.total, 0)             AS comentarios,
       COALESCE(mg.total, 0) + 2 * COALESCE(co.total, 0) AS puntaje
  FROM publicaciones pub
  JOIN usuarios u ON u.id = pub.usuario_id
  LEFT JOIN (SELECT publicacion_id, COUNT(*) AS total FROM me_gusta    GROUP BY publicacion_id) mg ON mg.publicacion_id = pub.id
  LEFT JOIN (SELECT publicacion_id, COUNT(*) AS total FROM comentarios GROUP BY publicacion_id) co ON co.publicacion_id = pub.id
 ORDER BY puntaje DESC, pub.fecha_publicacion DESC;

-- C11. Sugerencias de amistad (amigos de mis amigos que aún no son mis amigos)
CREATE OR REPLACE VIEW vc_11_sugerencias_amistad AS
SELECT s.usuario_id, s.sugerido_id,
       CONCAT(u.nombre, ' ', u.apellido) AS sugerido,
       s.amigos_en_comun
  FROM (SELECT a1.usuario_id, a2.amigo_id AS sugerido_id, COUNT(*) AS amigos_en_comun
          FROM vw_amigos a1
          JOIN vw_amigos a2 ON a2.usuario_id = a1.amigo_id
         WHERE a2.amigo_id <> a1.usuario_id
           AND NOT EXISTS (SELECT 1 FROM amistades x
                            WHERE x.par_menor = LEAST(a1.usuario_id, a2.amigo_id)
                              AND x.par_mayor = GREATEST(a1.usuario_id, a2.amigo_id))
         GROUP BY a1.usuario_id, a2.amigo_id) s
  JOIN usuarios u ON u.id = s.sugerido_id
 WHERE u.activo
 ORDER BY s.usuario_id, s.amigos_en_comun DESC;

-- C12. Mensajes con nombre de emisor y receptor (bandeja / conversación)
CREATE OR REPLACE VIEW vc_12_mensajes AS
SELECT m.id AS mensaje_id,
       m.emisor_id,   CONCAT(e.nombre, ' ', e.apellido) AS emisor,
       m.receptor_id, CONCAT(r.nombre, ' ', r.apellido) AS receptor,
       m.contenido, m.fecha_envio, m.leido
  FROM mensajes m
  JOIN usuarios e ON e.id = m.emisor_id
  JOIN usuarios r ON r.id = m.receptor_id;

-- =====================================================================
--  SEGURIDAD: rol de solo lectura que puede consultar las vistas
--  pero NO las tablas (por lo tanto nunca ve los hashes de contraseña).
--  Para usarlo: CREATE USER 'consulta'@'localhost' IDENTIFIED BY '...';
--               GRANT rol_consulta_red_social TO 'consulta'@'localhost';
--               SET DEFAULT ROLE rol_consulta_red_social TO 'consulta'@'localhost';
-- =====================================================================
CREATE ROLE IF NOT EXISTS rol_consulta_red_social;
GRANT SELECT ON red_social.vw_perfil_usuario             TO rol_consulta_red_social;
GRANT SELECT ON red_social.vw_muro_noticias              TO rol_consulta_red_social;
GRANT SELECT ON red_social.vw_estadisticas_red           TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_01_info_usuario            TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_02_amigos_usuario          TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_03_buscar_usuarios         TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_04_publicaciones_recientes TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_05_me_gusta_por_publicacion TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_06_comentarios_publicacion TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_07_usuarios_criterios      TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_08_estadisticas_diarias    TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_09_usuarios_activos        TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_10_publicaciones_populares TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_11_sugerencias_amistad     TO rol_consulta_red_social;
GRANT SELECT ON red_social.vc_12_mensajes                TO rol_consulta_red_social;
