-- =====================================================================
--  Archivo 02: Registros de ejemplo
--  Las fechas son relativas a now() para que las estadísticas
--  (usuarios activos, publicaciones diarias) siempre muestren datos.
--  Contraseña de todos los usuarios de ejemplo: Clave123*
-- =====================================================================
SET search_path TO red_social, public;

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
-- Usuarios (la contraseña se guarda cifrada con bcrypt)
-- ---------------------------------------------------------------------
INSERT INTO usuarios (nombre, apellido, correo, contrasena_hash, fecha_nacimiento,
                      genero, biografia, ciudad_id, fecha_registro, activo)
SELECT v.nombre, v.apellido, v.correo, crypt(v.clave, gen_salt('bf', 8)), v.nacimiento::date,
       v.genero, v.bio, v.ciudad, now() - v.antiguedad::interval, v.activo
FROM (VALUES
    ('Laura',      'Gómez',     'laura.gomez@correo.com',      'Clave123*', '2001-03-14', 'F', 'Estudiante de Ingeniería de Sistemas.',      1, '200 days', TRUE),   -- 1
    ('Andrés',     'Martínez',  'andres.martinez@correo.com',  'Clave123*', '1998-07-22', 'M', 'Desarrollador backend y amante del café.',   2, '190 days', TRUE),   -- 2
    ('Valentina',  'Rodríguez', 'valentina.rodriguez@correo.com','Clave123*','2003-11-05', 'F', 'Series, música y bases de datos.',          1, '180 days', TRUE),   -- 3
    ('Santiago',   'López',     'santiago.lopez@correo.com',   'Clave123*', '1995-01-30', 'M', 'Fútbol los sábados.',                       3, '170 days', TRUE),   -- 4
    ('Camila',     'Hernández', 'camila.hernandez@correo.com', 'Clave123*', '2000-09-18', 'F', 'Monitora de SQL en la universidad.',        2, '160 days', TRUE),   -- 5
    ('Mateo',      'García',    'mateo.garcia@correo.com',     'Clave123*', '1999-12-02', 'M', NULL,                                        4, '150 days', TRUE),   -- 6
    ('Isabella',   'Torres',    'isabella.torres@correo.com',  'Clave123*', '2002-05-27', 'F', 'Practicante de análisis de datos.',         5, '140 days', TRUE),   -- 7
    ('Sebastián',  'Ramírez',   'sebastian.ramirez@correo.com','Clave123*', '1993-08-11', 'M', 'Líder técnico. Seguridad ante todo.',       1, '130 days', TRUE),   -- 8
    ('Mariana',    'Castro',    'mariana.castro@correo.com',   'Clave123*', '1997-02-09', 'F', 'Cocina mexicana y viajes.',                 6, '120 days', TRUE),   -- 9
    ('Daniel',     'Morales',   'daniel.morales@correo.com',   'Clave123*', '2004-04-21', 'M', 'Lima, Perú.',                               8, '110 days', TRUE),   -- 10
    ('Sofía',      'Vargas',    'sofia.vargas@correo.com',     'Clave123*', '1996-06-15', 'F', 'Fotógrafa aficionada.',                     9, '100 days', TRUE),   -- 11
    ('Juan Pablo', 'Rojas',     'juanpablo.rojas@correo.com',  'Clave123*', '2001-10-03', 'M', 'Normalizando todo lo que veo.',              2,  '90 days', TRUE),   -- 12
    ('Gabriela',   'Ortiz',     'gabriela.ortiz@correo.com',   'Clave123*', '1990-03-25', 'F', 'Colombiana viviendo en Madrid.',            10, '80 days', TRUE),   -- 13
    ('Nicolás',    'Jiménez',   'nicolas.jimenez@correo.com',  'Clave123*', '2005-01-12', 'M', 'Baloncesto y videojuegos.',                 3,  '70 days', TRUE),   -- 14
    ('Paula',      'Moreno',    'paula.moreno@correo.com',     'Clave123*', '1999-07-07', 'F', 'Cuenta desactivada.',                       7,  '60 days', FALSE)   -- 15
) AS v(nombre, apellido, correo, clave, nacimiento, genero, bio, ciudad, antiguedad, activo);

-- ---------------------------------------------------------------------
-- Amistades (usuario1 envía la solicitud a usuario2)
-- ---------------------------------------------------------------------
INSERT INTO amistades (usuario1_id, usuario2_id, estado, fecha_solicitud, fecha_respuesta)
SELECT v.u1, v.u2, v.estado, now() - v.hace::interval,
       CASE WHEN v.estado <> 'pendiente' THEN now() - v.hace::interval + INTERVAL '6 hours' END
FROM (VALUES
    (1, 2, 'aceptada', '150 days'), (1, 3, 'aceptada', '140 days'), (1, 5, 'aceptada', '120 days'),
    (1, 8, 'aceptada', '110 days'), (2, 4, 'aceptada', '100 days'), (2, 5, 'aceptada',  '95 days'),
    (2, 12,'aceptada', '85 days'),  (3, 7, 'aceptada',  '80 days'), (3, 8, 'aceptada',  '75 days'),
    (4, 6, 'aceptada', '70 days'),  (4, 14,'aceptada',  '60 days'), (5, 12,'aceptada',  '55 days'),
    (6, 7, 'aceptada', '50 days'),  (8, 13,'aceptada',  '45 days'), (9, 11,'aceptada',  '40 days'),
    (9, 13,'aceptada', '35 days'),  (10,11,'aceptada',  '30 days'), (1, 12,'aceptada',  '25 days'),
    (6, 1, 'pendiente', '3 days'),  (10, 1,'pendiente', '1 day'),   (14, 2,'pendiente', '2 days'),
    (11, 3,'rechazada','20 days')
) AS v(u1, u2, estado, hace);

-- ---------------------------------------------------------------------
-- Publicaciones
-- ---------------------------------------------------------------------
INSERT INTO publicaciones (usuario_id, contenido, privacidad, fecha_publicacion)
SELECT v.usuario, v.contenido, v.privacidad, now() - v.hace::interval
FROM (VALUES
    (1,  '¡Hola a todos! Estrenando perfil en la red social del curso de Bases de Datos.', 'publica', '29 days 4 hours'),  -- 1
    (2,  '¿Alguien sabe de un buen curso de PostgreSQL?',                                   'publica', '27 days 2 hours'),  -- 2
    (3,  'Terminé el parcial de cálculo. ¡Por fin una semana de descanso!',                  'publica', '25 days 6 hours'),  -- 3
    (4,  'Partido de fútbol el sábado en el parque, ¿quién se apunta?',                     'publica', '24 days'),          -- 4
    (5,  'Recomiendo leer "Cien años de soledad" al menos una vez en la vida.',             'publica', '22 days 3 hours'),  -- 5
    (8,  'Hay una oferta de desarrollador junior en mi empresa, escríbanme.',               'publica', '20 days 5 hours'),  -- 6
    (6,  'Atardecer increíble hoy en Barranquilla.',                                        'publica', '19 days'),          -- 7
    (7,  'Primer día de prácticas, nerviosa pero feliz.',                                   'publica', '18 days 8 hours'),  -- 8
    (9,  'Tacos al pastor: el mejor invento de la humanidad.',                              'publica', '16 days 2 hours'),  -- 9
    (1,  'Gracias a todos por las felicitaciones de cumpleaños.',                           'amigos',  '15 days 1 hour'),   -- 10
    (12, '¿Qué opinan de normalizar hasta 3FN? ¿Vale la pena llegar a FNBC?',               'publica', '14 days'),          -- 11
    (11, 'Buenos Aires está hermosa en primavera.',                                         'publica', '13 days 4 hours'),  -- 12
    (2,  'Ya tengo listo el diagrama entidad-relación del proyecto.',                       'publica', '12 days 7 hours'),  -- 13
    (13, 'Madrid - Bogotá: ¡vuelvo a casa en diciembre!',                                   'amigos',  '11 days'),          -- 14
    (3,  'Maratón de series este fin de semana. ¿Recomendaciones?',                         'publica', '10 days 2 hours'),  -- 15
    (10, 'Lima tiene la mejor comida del continente, no acepto discusión.',                 'publica', '9 days 5 hours'),   -- 16
    (5,  'Hoy aprendí a crear índices en PostgreSQL y las consultas vuelan.',               'publica', '8 days'),           -- 17
    (14, '¡Ganamos el torneo interclases de baloncesto!',                                   'publica', '7 days 3 hours'),   -- 18
    (8,  'Consejo: nunca guarden contraseñas en texto plano. Usen bcrypt.',                 'publica', '6 days 1 hour'),    -- 19
    (4,  '¿Alguien tiene apuntes de estructuras de datos?',                                 'publica', '5 days 6 hours'),   -- 20
    (1,  'Café y código, el combo perfecto para un lunes.',                                 'publica', '4 days 2 hours'),   -- 21
    (6,  'Concierto el viernes en el estadio, ¡ya tengo boletas!',                          'publica', '3 days 8 hours'),   -- 22
    (7,  'Mi gato aprendió a abrir la puerta. Necesito ayuda.',                             'publica', '3 days 1 hour'),    -- 23
    (12, 'Procedimientos almacenados: ¿amor u odio?',                                       'publica', '2 days 5 hours'),   -- 24
    (9,  'Nueva receta de mole, quedó espectacular.',                                       'publica', '2 days'),           -- 25
    (2,  'Mañana es la entrega del proyecto final. Modo café activado.',                    'publica', '1 day 3 hours'),    -- 26
    (3,  'Ya casi termina el semestre.',                                                    'amigos',  '20 hours'),         -- 27
    (5,  'Tutoría de SQL gratis el jueves en la biblioteca. Están invitados.',              'publica', '10 hours'),         -- 28
    (1,  '¿Quién más está estudiando para el parcial de bases de datos?',                   'publica', '5 hours'),          -- 29
    (11, 'Probando la nueva función de mensajes, ¡funciona perfecto!',                      'publica', '2 hours')           -- 30
) AS v(usuario, contenido, privacidad, hace);

-- ---------------------------------------------------------------------
-- Comentarios (la fecha se calcula a partir de la fecha de la publicación)
-- ---------------------------------------------------------------------
INSERT INTO comentarios (publicacion_id, usuario_id, contenido, fecha_publicacion)
SELECT v.pub, v.usuario, v.contenido, p.fecha_publicacion + v.despues::interval
FROM (VALUES
    (1,  2,  '¡Bienvenida, Laura!',                            '2 hours'),
    (1,  3,  'Por fin te uniste.',                             '3 hours'),
    (1,  5,  'Bienvenida :)',                                  '5 hours'),
    (2,  5,  'Te recomiendo la documentación oficial.',        '1 hour'),
    (2,  12, 'En YouTube hay cursos muy completos.',           '4 hours'),
    (3,  7,  '¡Felicidades! Disfruta.',                        '2 hours'),
    (3,  8,  '¿Cómo te fue?',                                  '6 hours'),
    (4,  6,  'Yo voy, llevo el balón.',                        '1 hour'),
    (4,  14, 'Cuenten conmigo.',                               '3 hours'),
    (4,  2,  'Si no llueve, voy.',                             '5 hours'),
    (5,  1,  'Uno de mis favoritos.',                          '2 hours'),
    (5,  12, 'Lo tengo pendiente.',                            '1 day'),
    (6,  13, 'Te envío mi hoja de vida.',                      '3 hours'),
    (6,  3,  '¿Es remoto?',                                    '4 hours'),
    (6,  1,  'Compartido.',                                    '6 hours'),
    (7,  4,  '¡Qué foto tan bonita!',                          '2 hours'),
    (8,  3,  '¡Éxitos, Isa!',                                  '1 hour'),
    (8,  6,  'Te va a ir muy bien.',                           '2 hours'),
    (9,  11, 'Totalmente de acuerdo.',                         '3 hours'),
    (9,  13, 'Me dio hambre.',                                 '5 hours'),
    (10, 2,  '¡Feliz cumpleaños de nuevo!',                    '1 hour'),
    (10, 8,  'Un abrazo grande.',                              '2 hours'),
    (11, 5,  '3FN es suficiente en la mayoría de los casos.',  '2 hours'),
    (11, 2,  'Depende del problema.',                          '3 hours'),
    (11, 8,  'FNBC cuando hay varias claves candidatas.',      '6 hours'),
    (13, 1,  '¿Me lo compartes para comparar?',                '1 hour'),
    (13, 5,  'Yo voy por la mitad.',                           '4 hours'),
    (14, 8,  '¡Te esperamos!',                                 '2 hours'),
    (14, 9,  'Buen viaje.',                                    '5 hours'),
    (15, 7,  'Dark, sin dudarlo.',                             '1 hour'),
    (15, 1,  'The Office para reír.',                          '2 hours'),
    (17, 1,  '¡Excelente! Explícamelo en la tutoría.',         '1 hour'),
    (17, 12, 'Usa EXPLAIN ANALYZE para comprobarlo.',          '3 hours'),
    (18, 4,  '¡Campeones!',                                    '1 hour'),
    (19, 1,  'Muy buen consejo.',                              '2 hours'),
    (19, 13, 'Y siempre con sal aleatoria.',                   '4 hours'),
    (20, 6,  'Yo te los presto.',                              '2 hours'),
    (21, 2,  'El mejor combo.',                                '1 hour'),
    (21, 3,  'Me identifico.',                                 '3 hours'),
    (23, 3,  'Jajaja, necesitas una cerradura.',               '1 hour'),
    (24, 5,  'Amor, ahorran mucho trabajo.',                   '2 hours'),
    (24, 2,  'Depende de quién los mantenga.',                 '3 hours'),
    (26, 1,  '¡Ánimo, tú puedes!',                             '1 hour'),
    (26, 5,  'Ya casi.',                                       '2 hours'),
    (28, 1,  'Ahí estaré.',                                    '1 hour'),
    (28, 2,  '¿A qué hora?',                                   '2 hours'),
    (29, 3,  '¡Yo! Hagamos grupo de estudio.',                 '1 hour'),
    (29, 2,  'Presente.',                                      '2 hours'),
    (30, 10, 'Me llegó tu mensaje.',                           '30 minutes')
) AS v(pub, usuario, contenido, despues)
JOIN publicaciones p ON p.id = v.pub;

-- ---------------------------------------------------------------------
-- "Me gusta": cada publicación con la lista de usuarios que la marcaron.
-- Cada "me gusta" ocurre 20 minutos después del anterior.
-- ---------------------------------------------------------------------
INSERT INTO me_gusta (publicacion_id, usuario_id, fecha)
SELECT v.pub, u.usuario, p.fecha_publicacion + u.orden * INTERVAL '20 minutes'
FROM (VALUES
    (1,  ARRAY[2,3,5,8,12]), (2,  ARRAY[1,5]),        (3,  ARRAY[1,7,8]),
    (4,  ARRAY[2,6,14]),     (5,  ARRAY[1,2,12]),     (6,  ARRAY[1,3,13]),
    (7,  ARRAY[4,7]),        (8,  ARRAY[3,6,1]),      (9,  ARRAY[11,13]),
    (10, ARRAY[2,3,5,8,12]), (11, ARRAY[2,5,8,1]),    (12, ARRAY[9,10]),
    (13, ARRAY[1,4,5,12]),   (14, ARRAY[8,9,11]),     (15, ARRAY[1,7,8]),
    (16, ARRAY[11]),         (17, ARRAY[1,2,12,8]),   (18, ARRAY[4]),
    (19, ARRAY[1,3,13,2,5]), (20, ARRAY[6,2]),        (21, ARRAY[2,3,5,8,12]),
    (22, ARRAY[4,7]),        (23, ARRAY[3,6]),        (24, ARRAY[2,5]),
    (25, ARRAY[11,13]),      (26, ARRAY[1,4,5,12]),   (27, ARRAY[7,8,1]),
    (28, ARRAY[1,2,12]),     (29, ARRAY[2,3,5,8,12]), (30, ARRAY[9,10])
) AS v(pub, usuarios)
CROSS JOIN LATERAL unnest(v.usuarios) WITH ORDINALITY AS u(usuario, orden)
JOIN publicaciones p ON p.id = v.pub;

-- ---------------------------------------------------------------------
-- Mensajes privados
-- ---------------------------------------------------------------------
INSERT INTO mensajes (emisor_id, receptor_id, contenido, fecha_envio, leido)
SELECT v.emisor, v.receptor, v.contenido, now() - v.hace::interval,
       now() - v.hace::interval < now() - INTERVAL '1 day'
FROM (VALUES
    (1,  2,  'Hola Andrés, ¿ya terminaste el DER?',          '3 days'),
    (2,  1,  'Sí, ya casi. ¿Lo revisamos mañana?',           '2 days 23 hours'),
    (1,  2,  'Perfecto, a las 10 en la biblioteca.',         '2 days 22 hours'),
    (3,  7,  '¿Vamos al cine el sábado?',                    '5 days'),
    (7,  3,  '¡Claro! ¿Qué película?',                       '4 days 20 hours'),
    (8,  13, '¿Cuándo llegas a Bogotá?',                     '6 days'),
    (13, 8,  'El 15 de diciembre.',                          '5 days 22 hours'),
    (5,  12, '¿Me pasas el enlace de la tutoría?',           '1 day 2 hours'),
    (12, 5,  'Te lo envío ahora.',                           '23 hours'),
    (9,  11, '¡Qué lindas fotos de Buenos Aires!',           '8 days'),
    (11, 10, 'Hola Daniel, prueba de mensajes.',             '2 hours'),
    (10, 11, 'Recibido, ¡funciona!',                         '1 hour'),
    (4,  6,  'El partido es a las 3 p. m.',                  '4 days'),
    (6,  4,  'Listo, allá nos vemos.',                       '3 days 23 hours'),
    (2,  4,  '¿Tienes los apuntes de estructuras?',          '5 days 4 hours')
) AS v(emisor, receptor, contenido, hace);

-- ---------------------------------------------------------------------
-- Sesiones (el trigger actualiza usuarios.ultimo_acceso)
-- ---------------------------------------------------------------------
INSERT INTO sesiones (usuario_id, fecha_inicio, ip)
SELECT v.usuario, now() - v.hace::interval, v.ip::inet
FROM (VALUES
    (1, '40 days', '192.168.1.10'), (1, '10 days', '192.168.1.10'), (1, '6 hours', '192.168.1.10'),
    (2, '30 days', '192.168.1.11'), (2, '2 days',  '192.168.1.11'), (2, '3 hours', '10.0.0.21'),
    (3, '12 days', '192.168.1.12'), (3, '1 day',   '192.168.1.12'),
    (4, '20 days', '192.168.1.13'), (4, '6 days',  '192.168.1.13'),
    (5, '9 days',  '192.168.1.14'), (5, '11 hours','192.168.1.14'),
    (6, '4 days',  '192.168.1.15'),
    (7, '3 days',  '192.168.1.16'),
    (8, '7 days',  '192.168.1.17'), (8, '2 days',  '192.168.1.17'),
    (9, '2 days',  '192.168.1.18'),
    (10,'2 hours', '192.168.1.19'),
    (11,'3 hours', '192.168.1.20'),
    (12,'3 days',  '192.168.1.21'),
    (13,'12 days', '81.45.10.4'),
    (14,'8 days',  '192.168.1.23'),
    (15,'58 days', '192.168.1.24')
) AS v(usuario, hace, ip);

-- ---------------------------------------------------------------------
-- Notificaciones
-- ---------------------------------------------------------------------
INSERT INTO notificaciones (usuario_id, origen_usuario_id, tipo, contenido, fecha_creacion, leida)
SELECT v.destino, v.origen, v.tipo, v.contenido, now() - v.hace::interval, v.leida
FROM (VALUES
    (1,  6,  'amistad',    'Mateo García te envió una solicitud de amistad.',   '3 days',   FALSE),
    (1,  10, 'amistad',    'Daniel Morales te envió una solicitud de amistad.', '1 day',    FALSE),
    (2,  14, 'amistad',    'Nicolás Jiménez te envió una solicitud de amistad.','2 days',   TRUE),
    (1,  3,  'comentario', 'Valentina Rodríguez comentó tu publicación.',       '4 hours',  FALSE),
    (11, 10, 'mensaje',    'Daniel Morales te envió un mensaje.',               '1 hour',   FALSE),
    (5,  1,  'me_gusta',   'A Laura Gómez le gusta tu publicación.',            '9 hours',  TRUE)
) AS v(destino, origen, tipo, contenido, hace, leida);
