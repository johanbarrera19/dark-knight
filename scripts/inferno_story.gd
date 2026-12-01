class_name InfernoStory
extends RefCounted
## Historia y cartografía. Solo GameState registra escenas jugables.

const CIRCLES := [
	{"roman": "I", "name": "Limbo", "line": "«Aquí nadie recuerda quién debía venir a buscarlo»."},
	{"roman": "II", "name": "Lujuria", "line": "«El viento repite lo que cada alma se niega a dejar ir»."},
	{"roman": "III", "name": "Gula", "line": "«A los que devoraron cuanto amaban les quedó el hambre»."},
	{"roman": "IV", "name": "Avaricia", "line": "«Ni al morir pudieron abrir la mano»."},
	{"roman": "V", "name": "Ira"},
	{"roman": "VI", "name": "Herejía"},
	{"roman": "VII", "name": "Violencia"},
	{"roman": "VIII", "name": "Fraude"},
	{"roman": "IX", "name": "Traición"},
]

const OPENING := {
	"knight": [
		{"heading": "La última campana", "text": "Rael segó las almas de una ciudad sitiada. Quien le dio la orden juró que así salvaría a los vivos."},
		{"heading": "La deuda", "text": "Al amanecer, las campanas doblaban por él. Lucifer había reclamado su alma. En el acta constaba una firma que Rael conocía demasiado bien."},
		{"heading": "El descenso", "text": "Su alma estaba sellada al fondo de nueve círculos. Para recuperarla y salir del Infierno debía bajar, aunque el juramento lo siguiera."},
	],
	"kael": [
		{"heading": "La puerta sellada", "text": "Cael recordaba el peso de la katana al cerrar la puerta. Del otro lado, alguien seguía contando los pasos de los que huían."},
		{"heading": "La deuda", "text": "Lucifer había reclamado su alma. La escritura decía que Cael la entregó aquella noche, pero faltaba el nombre de quien recibió el precio."},
		{"heading": "El descenso", "text": "El filo aún guardaba un eco de aquella voz. Cael debía cruzar los nueve círculos, recuperar su alma y averiguar a quién había dejado atrás."},
	],
}

const TRACES := {
	"knight": [
		"En una lápida, Rael reconoce el sello de la ciudad sitiada.",
		"Entre los gritos del viento, alguien repite las palabras de su juramento.",
		"Un registro enumera a los salvados. Ningún nombre está completo.",
		"El tesoro cubre una segunda acta de deuda, fechada antes del asedio.",
	],
	"kael": [
		"Un espectro cuenta pasos. Se detiene en el número que Cael recuerda.",
		"El viento trae una voz conocida. Esta vez pronuncia otro nombre.",
		"Entre las costillas hay una llave con la marca de la puerta sellada.",
		"Al tocar la segunda acta, la katana devuelve un eco que no le pertenece.",
	],
}


static func entry(index: int) -> Dictionary:
	var circle: Dictionary = CIRCLES[index]
	return {
		"eyebrow": "CÍRCULO " + circle.roman,
		"heading": String(circle.name),
		"subheading": String(LevelData.get_level(index).name),
		"text": String(circle.line),
	}


static func ending(character: String) -> Array:
	var revelation := "Rael encuentra una segunda acta. Lleva su sello y una fecha anterior al asedio."
	if character == "kael":
		revelation = "Una segunda acta cae de la armadura. Al tocarla, la katana susurra un nombre que Cael nunca le oyó al escribano."
	return [
		{"eyebrow": "CÍRCULO IV SUPERADO", "heading": "La segunda acta", "text": revelation},
		{"eyebrow": "UMBRAL DE LA IRA", "heading": "El descenso continuará",
			"text": "Quedan cinco círculos. Más allá del hierro, alguien golpea la puerta desde el lado de los condenados."},
	]
