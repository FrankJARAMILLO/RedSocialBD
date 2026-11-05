"""Consultas del proyecto que se muestran y ejecutan en la página /consultas.

Cada consulta usa una vista vc_* o vw_* creada en sql/02_vistas.sql.
Los parámetros se escriben como %(nombre)s y se envían por separado
(consultas parametrizadas: evitan la inyección SQL).
"""

CONSULTAS = [
    {
        "id": 1,
        "titulo": "Información de un usuario específico",
        "vista": "vc_01_info_usuario",
        "sql": "SELECT * FROM vc_01_info_usuario WHERE usuario_id = %(usuario_id)s",
        "params": {"usuario_id": ("Id de usuario", 1)},
    },
    {
        "id": 2,
        "titulo": "Amigos de un usuario",
        "vista": "vc_02_amigos_usuario",
        "sql": "SELECT amigo_id, amigo, correo, ciudad, amigos_desde\n"
               "  FROM vc_02_amigos_usuario\n WHERE usuario_id = %(usuario_id)s\n ORDER BY amigo",
        "params": {"usuario_id": ("Id de usuario", 1)},
    },
    {
        "id": 3,
        "titulo": "Buscar usuarios por nombre o apellido",
        "vista": "vc_03_buscar_usuarios",
        "sql": "SELECT usuario_id, nombre_completo, ciudad, pais\n"
               "  FROM vc_03_buscar_usuarios\n"
               " WHERE nombre LIKE CONCAT(%(texto)s, '%%') OR apellido LIKE CONCAT(%(texto)s, '%%')",
        "params": {"texto": ("Texto", "mar")},
    },
    {
        "id": 4,
        "titulo": "Publicaciones más recientes",
        "vista": "vc_04_publicaciones_recientes",
        "sql": "SELECT * FROM vc_04_publicaciones_recientes LIMIT %(cantidad)s",
        "params": {"cantidad": ("Cantidad", 10)},
    },
    {
        "id": 5,
        "titulo": "Número de \"me gusta\" de una publicación",
        "vista": "vc_05_me_gusta_por_publicacion",
        "sql": "SELECT * FROM vc_05_me_gusta_por_publicacion WHERE publicacion_id = %(publicacion_id)s",
        "params": {"publicacion_id": ("Id de publicación", 1)},
    },
    {
        "id": 6,
        "titulo": "Comentarios de una publicación",
        "vista": "vc_06_comentarios_publicacion",
        "sql": "SELECT autor, contenido, fecha_publicacion\n"
               "  FROM vc_06_comentarios_publicacion\n WHERE publicacion_id = %(publicacion_id)s",
        "params": {"publicacion_id": ("Id de publicación", 11)},
    },
    {
        "id": 7,
        "titulo": "Usuarios que cumplen ciertos criterios (edad y ubicación)",
        "vista": "vc_07_usuarios_criterios",
        "sql": "SELECT * FROM vc_07_usuarios_criterios\n"
               " WHERE edad BETWEEN %(edad_min)s AND %(edad_max)s AND pais = %(pais)s\n ORDER BY edad",
        "params": {"edad_min": ("Edad mínima", 20), "edad_max": ("Edad máxima", 30),
                   "pais": ("País", "Colombia")},
    },
    {
        "id": 8,
        "titulo": "Estadísticas de uso por día (publicaciones diarias y usuarios activos)",
        "vista": "vc_08_estadisticas_diarias",
        "sql": "SELECT * FROM vc_08_estadisticas_diarias\n ORDER BY fecha DESC LIMIT %(dias)s",
        "params": {"dias": ("Días", 10)},
    },
    {
        "id": 9,
        "titulo": "Usuarios activos (últimos 30 días)",
        "vista": "vc_09_usuarios_activos",
        "sql": "SELECT * FROM vc_09_usuarios_activos",
        "params": {},
    },
    {
        "id": 10,
        "titulo": "Publicaciones más populares",
        "vista": "vc_10_publicaciones_populares",
        "sql": "SELECT * FROM vc_10_publicaciones_populares LIMIT %(cantidad)s",
        "params": {"cantidad": ("Cantidad", 5)},
    },
    {
        "id": 11,
        "titulo": "Sugerencias de amistad (amigos de mis amigos)",
        "vista": "vc_11_sugerencias_amistad",
        "sql": "SELECT sugerido_id, sugerido, amigos_en_comun\n"
               "  FROM vc_11_sugerencias_amistad\n WHERE usuario_id = %(usuario_id)s",
        "params": {"usuario_id": ("Id de usuario", 1)},
    },
    {
        "id": 12,
        "titulo": "Conversación entre dos usuarios",
        "vista": "vc_12_mensajes",
        "sql": "SELECT emisor, receptor, contenido, fecha_envio\n  FROM vc_12_mensajes\n"
               " WHERE (emisor_id = %(usuario_a)s AND receptor_id = %(usuario_b)s)\n"
               "    OR (emisor_id = %(usuario_b)s AND receptor_id = %(usuario_a)s)\n ORDER BY fecha_envio",
        "params": {"usuario_a": ("Usuario A", 1), "usuario_b": ("Usuario B", 2)},
    },
    {
        "id": 13,
        "titulo": "Vista: perfil de usuario resumido",
        "vista": "vw_perfil_usuario",
        "sql": "SELECT * FROM vw_perfil_usuario WHERE usuario_id = %(usuario_id)s",
        "params": {"usuario_id": ("Id de usuario", 1)},
    },
    {
        "id": 14,
        "titulo": "Vista: muro de noticias de un usuario",
        "vista": "vw_muro_noticias",
        "sql": "SELECT autor, contenido, total_me_gusta, total_comentarios, fecha_publicacion\n"
               "  FROM vw_muro_noticias\n WHERE lector_id = %(usuario_id)s\n"
               " ORDER BY fecha_publicacion DESC LIMIT 10",
        "params": {"usuario_id": ("Id de usuario", 1)},
    },
    {
        "id": 15,
        "titulo": "Vista: estadísticas de la red social",
        "vista": "vw_estadisticas_red",
        "sql": "SELECT * FROM vw_estadisticas_red",
        "params": {},
    },
]
