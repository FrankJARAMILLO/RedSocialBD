-- =====================================================================
--  Archivo 04: Registros de ejemplo  (MySQL 8)
--  Las fechas son relativas a NOW() para que las estadísticas
--  (usuarios activos, publicaciones diarias) siempre muestren datos.
--  Formato de los intervalos: 'días HH:MM'  (INTERVAL ... DAY_MINUTE)
--  Contraseña de todos los usuarios de ejemplo: Clave123*
-- =====================================================================
USE red_social;
SET SQL_SAFE_UPDATES = 0;   -- MySQL Workbench bloquea UPDATE sin clave en el WHERE

-- ---------------------------------------------------------------------
-- Países y ciudades
-- ---------------------------------------------------------------------
INSERT INTO paises (nombre) VALUES
    ('Colombia'),      -- 1
    ('México'),        -- 2
    ('Perú'),          -- 3
    ('Argentina'),     -- 4
    ('España');        -- 5

INSERT INTO ciudades (pais_id, nombre) VALUES
    (1, 'Bogotá'),            -- 1
    (1, 'Medellín'),          -- 2
    (1, 'Cali'),              -- 3
    (1, 'Barranquilla'),      -- 4
    (1, 'Bucaramanga'),       -- 5
    (2, 'Ciudad de México'),  -- 6
    (2, 'Guadalajara'),       -- 7
    (3, 'Lima'),              -- 8
    (4, 'Buenos Aires'),      -- 9
    (5, 'Madrid');            -- 10

-- ---------------------------------------------------------------------
-- Usuarios: se registran con el procedimiento almacenado, que valida los
-- datos y guarda la contraseña cifrada (hash + sal).
-- ---------------------------------------------------------------------
CALL sp_insertar_usuario('Laura',      'Gómez',     'laura.gomez@correo.com',         'Clave123*', '2001-03-14', 'F', 1,  'Estudiante de Ingeniería de Sistemas.',    @id);  -- 1
CALL sp_insertar_usuario('Andrés',     'Martínez',  'andres.martinez@correo.com',     'Clave123*', '1998-07-22', 'M', 2,  'Desarrollador backend y amante del café.', @id);  -- 2
CALL sp_insertar_usuario('Valentina',  'Rodríguez', 'valentina.rodriguez@correo.com', 'Clave123*', '2003-11-05', 'F', 1,  'Series, música y bases de datos.',         @id);  -- 3
CALL sp_insertar_usuario('Santiago',   'López',     'santiago.lopez@correo.com',      'Clave123*', '1995-01-30', 'M', 3,  'Fútbol los sábados.',                      @id);  -- 4
CALL sp_insertar_usuario('Camila',     'Hernández', 'camila.hernandez@correo.com',    'Clave123*', '2000-09-18', 'F', 2,  'Monitora de SQL en la universidad.',       @id);  -- 5
CALL sp_insertar_usuario('Mateo',      'García',    'mateo.garcia@correo.com',        'Clave123*', '1999-12-02', 'M', 4,  NULL,                                       @id);  -- 6
CALL sp_insertar_usuario('Isabella',   'Torres',    'isabella.torres@correo.com',     'Clave123*', '2002-05-27', 'F', 5,  'Practicante de análisis de datos.',        @id);  -- 7
CALL sp_insertar_usuario('Sebastián',  'Ramírez',   'sebastian.ramirez@correo.com',   'Clave123*', '1993-08-11', 'M', 1,  'Líder técnico. Seguridad ante todo.',      @id);  -- 8
CALL sp_insertar_usuario('Mariana',    'Castro',    'mariana.castro@correo.com',      'Clave123*', '1997-02-09', 'F', 6,  'Cocina mexicana y viajes.',                @id);  -- 9
CALL sp_insertar_usuario('Daniel',     'Morales',   'daniel.morales@correo.com',      'Clave123*', '2004-04-21', 'M', 8,  'Lima, Perú.',                              @id);  -- 10
CALL sp_insertar_usuario('Sofía',      'Vargas',    'sofia.vargas@correo.com',        'Clave123*', '1996-06-15', 'F', 9,  'Fotógrafa aficionada.',                    @id);  -- 11
CALL sp_insertar_usuario('Juan Pablo', 'Rojas',     'juanpablo.rojas@correo.com',     'Clave123*', '2001-10-03', 'M', 2,  'Normalizando todo lo que veo.',            @id);  -- 12
CALL sp_insertar_usuario('Gabriela',   'Ortiz',     'gabriela.ortiz@correo.com',      'Clave123*', '1990-03-25', 'F', 10, 'Colombiana viviendo en Madrid.',           @id);  -- 13
CALL sp_insertar_usuario('Nicolás',    'Jiménez',   'nicolas.jimenez@correo.com',     'Clave123*', '2005-01-12', 'M', 3,  'Baloncesto y videojuegos.',                @id);  -- 14
CALL sp_insertar_usuario('Paula',      'Moreno',    'paula.moreno@correo.com',        'Clave123*', '1999-07-07', 'F', 7,  'Cuenta desactivada.',                      @id);  -- 15

-- Antigüedad de cada cuenta y una cuenta desactivada
UPDATE usuarios u
  JOIN (VALUES ROW(1, 200), ROW(2, 190), ROW(3, 180), ROW(4, 170), ROW(5, 160),
               ROW(6, 150), ROW(7, 140), ROW(8, 130), ROW(9, 120), ROW(10, 110),
               ROW(11, 100), ROW(12, 90), ROW(13, 80), ROW(14, 70), ROW(15, 60)) AS v(id, dias)
    ON v.id = u.id
   SET u.fecha_registro = NOW() - INTERVAL v.dias DAY;

UPDATE usuarios SET activo = FALSE WHERE id = 15;

-- ---------------------------------------------------------------------
-- Amistades (usuario1 envía la solicitud a usuario2)
-- ---------------------------------------------------------------------
INSERT INTO amistades (usuario1_id, usuario2_id, estado, fecha_solicitud) VALUES
    (1, 2,  'aceptada',  NOW() - INTERVAL 150 DAY),
    (1, 3,  'aceptada',  NOW() - INTERVAL 140 DAY),
    (1, 5,  'aceptada',  NOW() - INTERVAL 120 DAY),
    (1, 8,  'aceptada',  NOW() - INTERVAL 110 DAY),
    (2, 4,  'aceptada',  NOW() - INTERVAL 100 DAY),
    (2, 5,  'aceptada',  NOW() - INTERVAL 95 DAY),
    (2, 12, 'aceptada',  NOW() - INTERVAL 85 DAY),
    (3, 7,  'aceptada',  NOW() - INTERVAL 80 DAY),
    (3, 8,  'aceptada',  NOW() - INTERVAL 75 DAY),
    (4, 6,  'aceptada',  NOW() - INTERVAL 70 DAY),
    (4, 14, 'aceptada',  NOW() - INTERVAL 60 DAY),
    (5, 12, 'aceptada',  NOW() - INTERVAL 55 DAY),
    (6, 7,  'aceptada',  NOW() - INTERVAL 50 DAY),
    (8, 13, 'aceptada',  NOW() - INTERVAL 45 DAY),
    (9, 11, 'aceptada',  NOW() - INTERVAL 40 DAY),
    (9, 13, 'aceptada',  NOW() - INTERVAL 35 DAY),
    (10, 11,'aceptada',  NOW() - INTERVAL 30 DAY),
    (1, 12, 'aceptada',  NOW() - INTERVAL 25 DAY),
    (6, 1,  'pendiente', NOW() - INTERVAL 3 DAY),
    (10, 1, 'pendiente', NOW() - INTERVAL 1 DAY),
    (14, 2, 'pendiente', NOW() - INTERVAL 2 DAY),
    (11, 3, 'rechazada', NOW() - INTERVAL 20 DAY);

UPDATE amistades SET fecha_respuesta = fecha_solicitud + INTERVAL 6 HOUR WHERE estado <> 'pendiente';

-- ---------------------------------------------------------------------
-- Publicaciones
-- ---------------------------------------------------------------------
INSERT INTO publicaciones (usuario_id, contenido, privacidad, fecha_publicacion) VALUES
    (1,  '¡Hola a todos! Estrenando perfil en la red social del curso de Bases de Datos.', 'publica', NOW() - INTERVAL '29 04:00' DAY_MINUTE),  -- 1
    (2,  '¿Alguien sabe de un buen curso de MySQL?',                                        'publica', NOW() - INTERVAL '27 02:00' DAY_MINUTE),  -- 2
    (3,  'Terminé el parcial de cálculo. ¡Por fin una semana de descanso!',                  'publica', NOW() - INTERVAL '25 06:00' DAY_MINUTE),  -- 3
    (4,  'Partido de fútbol el sábado en el parque, ¿quién se apunta?',                     'publica', NOW() - INTERVAL '24 00:00' DAY_MINUTE),  -- 4
    (5,  'Recomiendo leer "Cien años de soledad" al menos una vez en la vida.',             'publica', NOW() - INTERVAL '22 03:00' DAY_MINUTE),  -- 5
    (8,  'Hay una oferta de desarrollador junior en mi empresa, escríbanme.',               'publica', NOW() - INTERVAL '20 05:00' DAY_MINUTE),  -- 6
    (6,  'Atardecer increíble hoy en Barranquilla.',                                        'publica', NOW() - INTERVAL '19 00:00' DAY_MINUTE),  -- 7
    (7,  'Primer día de prácticas, nerviosa pero feliz.',                                   'publica', NOW() - INTERVAL '18 08:00' DAY_MINUTE),  -- 8
    (9,  'Tacos al pastor: el mejor invento de la humanidad.',                              'publica', NOW() - INTERVAL '16 02:00' DAY_MINUTE),  -- 9
    (1,  'Gracias a todos por las felicitaciones de cumpleaños.',                           'amigos',  NOW() - INTERVAL '15 01:00' DAY_MINUTE),  -- 10
    (12, '¿Qué opinan de normalizar hasta 3FN? ¿Vale la pena llegar a FNBC?',               'publica', NOW() - INTERVAL '14 00:00' DAY_MINUTE),  -- 11
    (11, 'Buenos Aires está hermosa en primavera.',                                         'publica', NOW() - INTERVAL '13 04:00' DAY_MINUTE),  -- 12
    (2,  'Ya tengo listo el diagrama entidad-relación del proyecto.',                       'publica', NOW() - INTERVAL '12 07:00' DAY_MINUTE),  -- 13
    (13, 'Madrid - Bogotá: ¡vuelvo a casa en diciembre!',                                   'amigos',  NOW() - INTERVAL '11 00:00' DAY_MINUTE),  -- 14
    (3,  'Maratón de series este fin de semana. ¿Recomendaciones?',                         'publica', NOW() - INTERVAL '10 02:00' DAY_MINUTE),  -- 15
    (10, 'Lima tiene la mejor comida del continente, no acepto discusión.',                 'publica', NOW() - INTERVAL '9 05:00' DAY_MINUTE),   -- 16
    (5,  'Hoy aprendí a crear índices en MySQL y las consultas vuelan.',                    'publica', NOW() - INTERVAL '8 00:00' DAY_MINUTE),   -- 17
    (14, '¡Ganamos el torneo interclases de baloncesto!',                                   'publica', NOW() - INTERVAL '7 03:00' DAY_MINUTE),   -- 18
    (8,  'Consejo: nunca guarden contraseñas en texto plano. Usen hash con sal.',           'publica', NOW() - INTERVAL '6 01:00' DAY_MINUTE),   -- 19
    (4,  '¿Alguien tiene apuntes de estructuras de datos?',                                 'publica', NOW() - INTERVAL '5 06:00' DAY_MINUTE),   -- 20
    (1,  'Café y código, el combo perfecto para un lunes.',                                 'publica', NOW() - INTERVAL '4 02:00' DAY_MINUTE),   -- 21
    (6,  'Concierto el viernes en el estadio, ¡ya tengo boletas!',                          'publica', NOW() - INTERVAL '3 08:00' DAY_MINUTE),   -- 22
    (7,  'Mi gato aprendió a abrir la puerta. Necesito ayuda.',                             'publica', NOW() - INTERVAL '3 01:00' DAY_MINUTE),   -- 23
    (12, 'Procedimientos almacenados: ¿amor u odio?',                                       'publica', NOW() - INTERVAL '2 05:00' DAY_MINUTE),   -- 24
    (9,  'Nueva receta de mole, quedó espectacular.',                                       'publica', NOW() - INTERVAL '2 00:00' DAY_MINUTE),   -- 25
    (2,  'Mañana es la entrega del proyecto final. Modo café activado.',                    'publica', NOW() - INTERVAL '1 03:00' DAY_MINUTE),   -- 26
    (3,  'Ya casi termina el semestre.',                                                    'amigos',  NOW() - INTERVAL '0 20:00' DAY_MINUTE),   -- 27
    (5,  'Tutoría de SQL gratis el jueves en la biblioteca. Están invitados.',              'publica', NOW() - INTERVAL '0 10:00' DAY_MINUTE),   -- 28
    (1,  '¿Quién más está estudiando para el parcial de bases de datos?',                   'publica', NOW() - INTERVAL '0 05:00' DAY_MINUTE),   -- 29
    (11, 'Probando la nueva función de mensajes, ¡funciona perfecto!',                      'publica', NOW() - INTERVAL '0 02:00' DAY_MINUTE);   -- 30

-- ---------------------------------------------------------------------
-- Comentarios (la fecha = fecha de la publicación + N minutos)
-- ---------------------------------------------------------------------
INSERT INTO comentarios (publicacion_id, usuario_id, contenido, fecha_publicacion)
SELECT v.pub, v.usuario, v.contenido, p.fecha_publicacion + INTERVAL v.minutos MINUTE
FROM (VALUES
    ROW(1,  2,  '¡Bienvenida, Laura!',                            120),
    ROW(1,  3,  'Por fin te uniste.',                             180),
    ROW(1,  5,  'Bienvenida :)',                                  300),
    ROW(2,  5,  'Te recomiendo la documentación oficial.',        60),
    ROW(2,  12, 'En YouTube hay cursos muy completos.',           240),
    ROW(3,  7,  '¡Felicidades! Disfruta.',                        120),
    ROW(3,  8,  '¿Cómo te fue?',                                  360),
    ROW(4,  6,  'Yo voy, llevo el balón.',                        60),
    ROW(4,  14, 'Cuenten conmigo.',                               180),
    ROW(4,  2,  'Si no llueve, voy.',                             300),
    ROW(5,  1,  'Uno de mis favoritos.',                          120),
    ROW(5,  12, 'Lo tengo pendiente.',                            1440),
    ROW(6,  13, 'Te envío mi hoja de vida.',                      180),
    ROW(6,  3,  '¿Es remoto?',                                    240),
    ROW(6,  1,  'Compartido.',                                    360),
    ROW(7,  4,  '¡Qué foto tan bonita!',                          120),
    ROW(8,  3,  '¡Éxitos, Isa!',                                  60),
    ROW(8,  6,  'Te va a ir muy bien.',                           120),
    ROW(9,  11, 'Totalmente de acuerdo.',                         180),
    ROW(9,  13, 'Me dio hambre.',                                 300),
    ROW(10, 2,  '¡Feliz cumpleaños de nuevo!',                    60),
    ROW(10, 8,  'Un abrazo grande.',                              120),
    ROW(11, 5,  '3FN es suficiente en la mayoría de los casos.',  120),
    ROW(11, 2,  'Depende del problema.',                          180),
    ROW(11, 8,  'FNBC cuando hay varias claves candidatas.',      360),
    ROW(13, 1,  '¿Me lo compartes para comparar?',                60),
    ROW(13, 5,  'Yo voy por la mitad.',                           240),
    ROW(14, 8,  '¡Te esperamos!',                                 120),
    ROW(14, 9,  'Buen viaje.',                                    300),
    ROW(15, 7,  'Dark, sin dudarlo.',                             60),
    ROW(15, 1,  'The Office para reír.',                          120),
    ROW(17, 1,  '¡Excelente! Explícamelo en la tutoría.',         60),
    ROW(17, 12, 'Usa EXPLAIN ANALYZE para comprobarlo.',          180),
    ROW(18, 4,  '¡Campeones!',                                    60),
    ROW(19, 1,  'Muy buen consejo.',                              120),
    ROW(19, 13, 'Y siempre con sal aleatoria.',                   240),
    ROW(20, 6,  'Yo te los presto.',                              120),
    ROW(21, 2,  'El mejor combo.',                                60),
    ROW(21, 3,  'Me identifico.',                                 180),
    ROW(23, 3,  'Jajaja, necesitas una cerradura.',               60),
    ROW(24, 5,  'Amor, ahorran mucho trabajo.',                   120),
    ROW(24, 2,  'Depende de quién los mantenga.',                 180),
    ROW(26, 1,  '¡Ánimo, tú puedes!',                             60),
    ROW(26, 5,  'Ya casi.',                                       120),
    ROW(28, 1,  'Ahí estaré.',                                    60),
    ROW(28, 2,  '¿A qué hora?',                                   120),
    ROW(29, 3,  '¡Yo! Hagamos grupo de estudio.',                 60),
    ROW(29, 2,  'Presente.',                                      120),
    ROW(30, 10, 'Me llegó tu mensaje.',                           30)
) AS v(pub, usuario, contenido, minutos)
JOIN publicaciones p ON p.id = v.pub;

-- ---------------------------------------------------------------------
-- "Me gusta": cada publicación con la lista (JSON) de usuarios que la
-- marcaron. Cada "me gusta" ocurre 20 minutos después del anterior.
-- ---------------------------------------------------------------------
INSERT INTO me_gusta (publicacion_id, usuario_id, fecha)
SELECT v.pub, j.usuario, p.fecha_publicacion + INTERVAL (20 * j.orden) MINUTE
FROM (VALUES
    ROW(1,  '[2,3,5,8,12]'), ROW(2,  '[1,5]'),       ROW(3,  '[1,7,8]'),
    ROW(4,  '[2,6,14]'),     ROW(5,  '[1,2,12]'),    ROW(6,  '[1,3,13]'),
    ROW(7,  '[4,7]'),        ROW(8,  '[3,6,1]'),     ROW(9,  '[11,13]'),
    ROW(10, '[2,3,5,8,12]'), ROW(11, '[2,5,8,1]'),   ROW(12, '[9,10]'),
    ROW(13, '[1,4,5,12]'),   ROW(14, '[8,9,11]'),    ROW(15, '[1,7,8]'),
    ROW(16, '[11]'),         ROW(17, '[1,2,12,8]'),  ROW(18, '[4]'),
    ROW(19, '[1,3,13,2,5]'), ROW(20, '[6,2]'),       ROW(21, '[2,3,5,8,12]'),
    ROW(22, '[4,7]'),        ROW(23, '[3,6]'),       ROW(24, '[2,5]'),
    ROW(25, '[11,13]'),      ROW(26, '[1,4,5,12]'),  ROW(27, '[7,8,1]'),
    ROW(28, '[1,2,12]'),     ROW(29, '[2,3,5,8,12]'),ROW(30, '[9,10]')
) AS v(pub, usuarios)
CROSS JOIN JSON_TABLE(v.usuarios, '$[*]' COLUMNS (orden FOR ORDINALITY, usuario BIGINT PATH '$')) AS j
JOIN publicaciones p ON p.id = v.pub;

-- ---------------------------------------------------------------------
-- Mensajes privados
-- ---------------------------------------------------------------------
INSERT INTO mensajes (emisor_id, receptor_id, contenido, fecha_envio) VALUES
    (1,  2,  'Hola Andrés, ¿ya terminaste el DER?',  NOW() - INTERVAL '3 00:00' DAY_MINUTE),
    (2,  1,  'Sí, ya casi. ¿Lo revisamos mañana?',   NOW() - INTERVAL '2 23:00' DAY_MINUTE),
    (1,  2,  'Perfecto, a las 10 en la biblioteca.', NOW() - INTERVAL '2 22:00' DAY_MINUTE),
    (3,  7,  '¿Vamos al cine el sábado?',            NOW() - INTERVAL '5 00:00' DAY_MINUTE),
    (7,  3,  '¡Claro! ¿Qué película?',               NOW() - INTERVAL '4 20:00' DAY_MINUTE),
    (8,  13, '¿Cuándo llegas a Bogotá?',             NOW() - INTERVAL '6 00:00' DAY_MINUTE),
    (13, 8,  'El 15 de diciembre.',                  NOW() - INTERVAL '5 22:00' DAY_MINUTE),
    (5,  12, '¿Me pasas el enlace de la tutoría?',   NOW() - INTERVAL '1 02:00' DAY_MINUTE),
    (12, 5,  'Te lo envío ahora.',                   NOW() - INTERVAL '0 23:00' DAY_MINUTE),
    (9,  11, '¡Qué lindas fotos de Buenos Aires!',   NOW() - INTERVAL '8 00:00' DAY_MINUTE),
    (11, 10, 'Hola Daniel, prueba de mensajes.',     NOW() - INTERVAL '0 02:00' DAY_MINUTE),
    (10, 11, 'Recibido, ¡funciona!',                 NOW() - INTERVAL '0 01:00' DAY_MINUTE),
    (4,  6,  'El partido es a las 3 p. m.',          NOW() - INTERVAL '4 00:00' DAY_MINUTE),
    (6,  4,  'Listo, allá nos vemos.',               NOW() - INTERVAL '3 23:00' DAY_MINUTE),
    (2,  4,  '¿Tienes los apuntes de estructuras?',  NOW() - INTERVAL '5 04:00' DAY_MINUTE);

-- Los mensajes de hace más de un día ya fueron leídos
UPDATE mensajes SET leido = (fecha_envio < NOW() - INTERVAL 1 DAY);

-- ---------------------------------------------------------------------
-- Sesiones (el trigger tg_sesiones_ultimo_acceso actualiza usuarios.ultimo_acceso)
-- ---------------------------------------------------------------------
INSERT INTO sesiones (usuario_id, fecha_inicio, ip) VALUES
    (1,  NOW() - INTERVAL '40 00:00' DAY_MINUTE, '192.168.1.10'),
    (1,  NOW() - INTERVAL '10 00:00' DAY_MINUTE, '192.168.1.10'),
    (1,  NOW() - INTERVAL '0 06:00' DAY_MINUTE,  '192.168.1.10'),
    (2,  NOW() - INTERVAL '30 00:00' DAY_MINUTE, '192.168.1.11'),
    (2,  NOW() - INTERVAL '2 00:00' DAY_MINUTE,  '192.168.1.11'),
    (2,  NOW() - INTERVAL '0 03:00' DAY_MINUTE,  '10.0.0.21'),
    (3,  NOW() - INTERVAL '12 00:00' DAY_MINUTE, '192.168.1.12'),
    (3,  NOW() - INTERVAL '1 00:00' DAY_MINUTE,  '192.168.1.12'),
    (4,  NOW() - INTERVAL '20 00:00' DAY_MINUTE, '192.168.1.13'),
    (4,  NOW() - INTERVAL '6 00:00' DAY_MINUTE,  '192.168.1.13'),
    (5,  NOW() - INTERVAL '9 00:00' DAY_MINUTE,  '192.168.1.14'),
    (5,  NOW() - INTERVAL '0 11:00' DAY_MINUTE,  '192.168.1.14'),
    (6,  NOW() - INTERVAL '4 00:00' DAY_MINUTE,  '192.168.1.15'),
    (7,  NOW() - INTERVAL '3 00:00' DAY_MINUTE,  '192.168.1.16'),
    (8,  NOW() - INTERVAL '7 00:00' DAY_MINUTE,  '192.168.1.17'),
    (8,  NOW() - INTERVAL '2 00:00' DAY_MINUTE,  '192.168.1.17'),
    (9,  NOW() - INTERVAL '2 00:00' DAY_MINUTE,  '192.168.1.18'),
    (10, NOW() - INTERVAL '0 02:00' DAY_MINUTE,  '192.168.1.19'),
    (11, NOW() - INTERVAL '0 03:00' DAY_MINUTE,  '192.168.1.20'),
    (12, NOW() - INTERVAL '3 00:00' DAY_MINUTE,  '192.168.1.21'),
    (13, NOW() - INTERVAL '12 00:00' DAY_MINUTE, '81.45.10.4'),
    (14, NOW() - INTERVAL '8 00:00' DAY_MINUTE,  '192.168.1.23'),
    (15, NOW() - INTERVAL '58 00:00' DAY_MINUTE, '192.168.1.24');

-- ---------------------------------------------------------------------
-- Notificaciones
-- ---------------------------------------------------------------------
INSERT INTO notificaciones (usuario_id, origen_usuario_id, tipo, contenido, fecha_creacion, leida) VALUES
    (1,  6,  'amistad',    'Mateo García te envió una solicitud de amistad.',    NOW() - INTERVAL '3 00:00' DAY_MINUTE, FALSE),
    (1,  10, 'amistad',    'Daniel Morales te envió una solicitud de amistad.',  NOW() - INTERVAL '1 00:00' DAY_MINUTE, FALSE),
    (2,  14, 'amistad',    'Nicolás Jiménez te envió una solicitud de amistad.', NOW() - INTERVAL '2 00:00' DAY_MINUTE, TRUE),
    (1,  3,  'comentario', 'Valentina Rodríguez comentó tu publicación.',        NOW() - INTERVAL '0 04:00' DAY_MINUTE, FALSE),
    (11, 10, 'mensaje',    'Daniel Morales te envió un mensaje.',                NOW() - INTERVAL '0 01:00' DAY_MINUTE, FALSE),
    (5,  1,  'me_gusta',   'A Laura Gómez le gusta tu publicación.',             NOW() - INTERVAL '0 09:00' DAY_MINUTE, TRUE);
