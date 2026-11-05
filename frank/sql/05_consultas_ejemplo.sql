-- =====================================================================
--  Archivo 05: Ejemplos de uso de las consultas, vistas y procedimientos
--  (MySQL 8 — se puede ejecutar por partes en MySQL Workbench)
-- =====================================================================
USE red_social;

-- ---------------------------------------------------------------------
-- CONSULTAS (vistas vc_*)
-- ---------------------------------------------------------------------
-- 1. Información de un usuario específico
SELECT * FROM vc_01_info_usuario WHERE usuario_id = 1;

-- 2. Amigos de un usuario
SELECT amigo_id, amigo, correo, ciudad, amigos_desde
  FROM vc_02_amigos_usuario WHERE usuario_id = 1 ORDER BY amigo;

-- 3. Buscar usuarios por nombre o apellido (prefijo; usa los índices de nombre y apellido)
SELECT usuario_id, nombre_completo, ciudad, pais
  FROM vc_03_buscar_usuarios WHERE nombre LIKE 'mar%' OR apellido LIKE 'mar%';

-- 4. Publicaciones más recientes
SELECT * FROM vc_04_publicaciones_recientes LIMIT 10;

-- 5. Número de "me gusta" de una publicación
SELECT * FROM vc_05_me_gusta_por_publicacion WHERE publicacion_id = 1;

-- 6. Comentarios de una publicación
SELECT autor, contenido, fecha_publicacion
  FROM vc_06_comentarios_publicacion WHERE publicacion_id = 11;

-- 7. Usuarios que cumplen criterios: entre 20 y 30 años que viven en Colombia
SELECT * FROM vc_07_usuarios_criterios
 WHERE edad BETWEEN 20 AND 30 AND pais = 'Colombia' ORDER BY edad;
--    otro criterio: mujeres de Medellín
SELECT * FROM vc_07_usuarios_criterios WHERE genero = 'F' AND ciudad = 'Medellín';

-- 8. Estadísticas de uso diarias (publicaciones diarias, usuarios activos por día)
SELECT * FROM vc_08_estadisticas_diarias ORDER BY fecha DESC;

-- 9. Usuarios activos en los últimos 30 días
SELECT * FROM vc_09_usuarios_activos;

-- 10. Publicaciones más populares
SELECT * FROM vc_10_publicaciones_populares LIMIT 5;

-- 11. Sugerencias de amistad para un usuario
SELECT sugerido_id, sugerido, amigos_en_comun FROM vc_11_sugerencias_amistad WHERE usuario_id = 1;

-- 12. Conversación entre dos usuarios
SELECT emisor, receptor, contenido, fecha_envio
  FROM vc_12_mensajes
 WHERE (emisor_id = 1 AND receptor_id = 2) OR (emisor_id = 2 AND receptor_id = 1)
 ORDER BY fecha_envio;

-- ---------------------------------------------------------------------
-- VISTAS SOLICITADAS
-- ---------------------------------------------------------------------
SELECT * FROM vw_perfil_usuario WHERE usuario_id = 1;

SELECT autor, contenido, total_me_gusta, total_comentarios, fecha_publicacion
  FROM vw_muro_noticias WHERE lector_id = 1
 ORDER BY fecha_publicacion DESC LIMIT 20;

SELECT * FROM vw_estadisticas_red;

-- ---------------------------------------------------------------------
-- PROCEDIMIENTOS ALMACENADOS
-- ---------------------------------------------------------------------
-- 1. Insertar un usuario (devuelve el id generado)
CALL sp_insertar_usuario('Ana', 'Ruiz', 'ana.ruiz@correo.com', 'Clave123*',
                         '2002-04-10', 'F', 1, 'Nueva en la red.', @nuevo_id);
SELECT @nuevo_id AS usuario_creado;

-- 2. Eliminar una publicación (usuario 5 elimina su publicación 17)
CALL sp_eliminar_publicacion(17, 5, @resultado);
SELECT @resultado AS resultado;

-- 3. Notificar a los amigos del usuario 1 (quedan en la cola de correo)
CALL sp_notificar_amigos(1, 'Mañana hay grupo de estudio a las 10 a. m.', @total);
SELECT @total AS notificaciones_creadas;
SELECT * FROM vw_cola_correos;

-- ---------------------------------------------------------------------
-- SEGURIDAD: la contraseña se guarda como hash + sal, nunca en texto plano
-- ---------------------------------------------------------------------
SELECT id, correo, LEFT(contrasena_hash, 20) AS inicio_hash, contrasena_sal FROM usuarios LIMIT 3;

SELECT fn_autenticar('laura.gomez@correo.com', 'Clave123*')  AS id_correcto,     -- 1
       fn_autenticar('laura.gomez@correo.com', 'otra-clave') AS id_incorrecto;   -- NULL

-- ---------------------------------------------------------------------
-- OPTIMIZACIÓN: ver el plan de ejecución de una consulta
-- ---------------------------------------------------------------------
EXPLAIN ANALYZE
SELECT * FROM publicaciones WHERE usuario_id = 1 ORDER BY fecha_publicacion DESC LIMIT 10;
