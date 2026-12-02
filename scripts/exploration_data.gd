extends RefCounted

# Coordinates refer to the current map's surfaces. The sealed chambers sit below
# the existing camera bounds and have independent entrances and exits.
const CIRCLES := [
	{
		"altar": Vector2(12.5, 15), "entrance": Vector2(36.45, 10.2), "exit": Vector2(48.5, 13),
		"access": "wall", "height": 260.0, "chamber": "Osario de los nombres",
		"secret": "Éramos tantos que el barquero dejó de preguntar nombres. Al último lo reconoció por el sonido de las campanas.",
		"cache": "common", "item": "",
		"pit": Vector3(-72, 108, 76),
		"props": [["barrel", 13.7, 15], ["urn", 40.3, 15], ["crate", 72.2, 15]],
		"ledges": [Vector3(33, 12.7, 1.5), Vector3(35.35, 10.2, 2.2)],
		"arena": Vector2(74, 86), "arena_name": "Atrio de las ánimas", "color": Color("#657d77"),
	},
	{
		"altar": Vector2(22.5, 14), "entrance": Vector2(40.5, 12), "exit": Vector2(52.3, 13),
		"access": "lever", "switch": Vector2(34.1, 9.1), "height": 285.0, "chamber": "Cripta de los amantes",
		"secret": "Mandó encerrar su retrato para que el viento lo olvidara. Desde entonces, cada ventana de la aldea da a la misma habitación.",
		"cache": "rare", "item": "ember",
		"pit": Vector3(-98, 66, 62),
		"props": [["crate", 13.5, 15], ["barrel", 38.4, 13], ["urn", 79.4, 14]],
		"ledges": [Vector3(31.2, 10.2, 1.9), Vector3(33.2, 9.1, 2.2), Vector3(36.3, 10, 2.1)],
		"arena": Vector2(84, 94), "arena_name": "Patio del cadalso", "color": Color("#927461"),
	},
	{
		"altar": Vector2(39.4, 13), "entrance": Vector2(54.2, 12), "exit": Vector2(65.8, 12),
		"access": "chain", "switch": Vector2(58.1, 10.2), "height": 315.0, "chamber": "Relicario del ayuno",
		"secret": "El guardián tiene tres bocas. Su cadena se forjó con las cucharas de quienes confundieron el hambre con el derecho a devorar.",
		"cache": "legendary", "item": "Mandíbula votiva",
		"pit": Vector3(-107, 130, 118),
		"props": [["urn", 12.2, 15], ["crate", 41.8, 15], ["barrel", 80.9, 14]],
		"ledges": [Vector3(55.6, 10.2, 3.3), Vector3(59.3, 8.65, 1.9)],
		"arena": Vector2(89, 104), "arena_name": "Foso de las tres gargantas", "color": Color("#aa4c4d"),
	},
	{
		"altar": Vector2(85.8, 14), "entrance": Vector2(81.2, 12), "exit": Vector2(90.2, 11),
		"access": "veiled", "height": 305.0, "chamber": "Tesoro de las manos vacías",
		"secret": "La Corona hizo pesar el alma de cada deudor. Cuando llegó su turno, nadie encontró moneda capaz de inclinar la balanza.",
		"cache": "legendary", "item": "Óbolo del Rey Caído",
		"pit": Vector3(-64, 146, 94),
		"props": [["urn", 13.1, 14], ["crate", 39.3, 14], ["barrel", 70.7, 12]],
		"ledges": [Vector3(77.2, 11.2, 2.4), Vector3(82.6, 10.05, 2.1)],
		"arena": Vector2(94.75, 113), "arena_name": "Presbiterio del Rey Caído", "color": Color("#97677c"),
	},
]
