class_name InfernoStory
extends RefCounted

const CIRCLES := [
	{"roman":"I", "name":"Limbo", "line":"«Aquí nadie recuerda quién debía venir a buscarlo»."},
	{"roman":"II", "name":"Lujuria", "line":"«El viento repite lo que cada alma se niega a dejar ir»."},
	{"roman":"III", "name":"Gula", "line":"«A los que devoraron cuanto amaban les quedó el hambre»."},
	{"roman":"IV", "name":"Avaricia", "line":"«Ni al morir pudieron abrir la mano»."},
	{"roman":"V", "name":"Ira", "line":"«En la Estigia hasta el silencio busca pelea»."},
	{"roman":"VI", "name":"Herejía", "line":"«Cada sepulcro guarda viva su última llama»."},
	{"roman":"VII", "name":"Violencia", "line":"«El río, el bosque y la arena recuerdan cada golpe»."},
	{"roman":"VIII", "name":"Fraude", "line":"«El rostro del testigo también podía comprarse»."},
	{"roman":"IX", "name":"Traición", "line":"«El libro solo admite el nombre de quien se atreve a decirlo»."},
]

const OPENING := {
	"knight": [
		{"heading":"La última campana", "text":"Rael juró defender la plaza de su ciudad. Cuando empezó el asedio, el escribano del consejo le ordenó atacar al oír el cerrojo de la puerta del este."},
		{"heading":"La deuda", "text":"Rael obedeció. Al amanecer encontró entre los ausentes a quienes le habían pedido refugio. El escribano le mostró un acta con su sello y le dijo que, en pago, Lucifer se quedaba con su alma."},
		{"heading":"El descenso", "text":"Rael conoce el peso de su orden. Desciende para averiguar quién dio el aviso y recuperar los nombres de quienes nunca volvieron a la plaza."},
	],
	"kael": [
		{"heading":"La puerta sellada", "text":"Cael conocía los atajos bajo la muralla. Durante el asedio guio a las familias hacia la puerta del este. El escribano le ordenó atrancarla mientras los últimos seguían cruzando."},
		{"heading":"La deuda", "text":"Del otro lado, alguien seguía contando pasos. Cael empujó el cerrojo. Al amanecer, la katana devolvió el eco de aquella voz. Lucifer había reclamado su alma por un pacto que llevaba su firma."},
		{"heading":"El descenso", "text":"Cael baja al Infierno con la llave de la puerta. Quiere saber quién se quedó al otro lado y por qué el acta lo llamaba testigo."},
	],
}

const TRACES := {
	"knight": [
		"En la lápida que vigila Aqueronte, Rael reconoce la marca civil. Debajo figura su orden, copiada con las palabras que usaba antes de aprender a firmar.",
		"Minos conserva el deseo de Rael de ser recordado como el defensor de la plaza. En el eco de su juramento, cada vecino pronuncia un nombre distinto.",
		"El plato de Cerbero tiene raciones inscritas. Rael repartió la última al escribano. El resto se cargó a una cuenta abierta cuarenta días antes del asedio.",
		"Plutón guardaba dos actas. La que lleva el sello de Rael se fechó antes del ataque. La otra permite que un testigo anule un nombre si reconoce en voz alta su responsabilidad.",
		"Flegias remó bajo la plaza la noche del asedio. Entre los gritos, Rael reconoce su propia voz dando la orden de ataque mientras aún sonaba el cerrojo.",
		"En Dis quemaron las copias con los nombres completos. Un sepulcro conserva el nombre del escribano, borrado de su expediente de soldado.",
		"El Minotauro recibió la señal de la puerta por ambos bandos. Rael descubre que quienes esperaban refugio quedaron colocados sobre la misma línea de ataque.",
		"Gerión prestó un rostro al escribano. Rael distingue sus órdenes superpuestas a las de Cael: el cerrojo iba a ser la señal y el pacto anticipaba quién cargaría con ella.",
		"La escarcha deja al descubierto el registro original. Rael puede firmar por sí mismo y abrir la cuenta sin volver a poner un nombre ajeno debajo del suyo.",
	],
	"kael": [
		"Un espectro cuenta pasos a orillas del Aqueronte. Cuando termina, dice que alguien decidió registrar a los vecinos por números y reservar los nombres para la deuda.",
		"Minos repite la promesa que Cael le hizo a su hermana antes de cerrar la puerta: volver con una llave, aunque el consejo le quitara el camino.",
		"El banquete de Cerbero se pagó con el grano administrado por el escribano. La llave que Cael encuentra entre las copas abre la capilla donde se redactaban las órdenes.",
		"Una segunda acta cae del tesoro de Plutón. La katana devuelve el nombre de la hermana de Cael, anotado en la casilla reservada a quien entregaba el alma.",
		"Flegias vio a la hermana de Cael sacar a un niño por la esclusa. El libro apuntó a ambos como entregados antes de que la barca tocara tierra.",
		"El Inquisidor hizo arder los nombres del registro. Un margen quedó intacto. Cualquier testigo con su nombre entero podía disputar la deuda ante quien la escribió.",
		"El Minotauro guardaba las dos órdenes del asedio. Cael reconoce en una la voz del escribano que le pidió cerrar y, en la otra, el aviso que hizo avanzar a Rael.",
		"Gerión prestó su rostro al escribano. La misma mano que señaló la puerta firmó por quienes esperaban al otro lado. La llave de Cael encaja en el cierre del registro.",
		"En Judeca, su hermana sigue contando pasos. Cael puede devolverle su nombre si reconoce la mano que empujó el cerrojo y abre personalmente el registro.",
	],
}

const SEALS := ["El paso", "El deseo", "La ración", "El precio", "El rencor", "El credo", "La orden", "La firma", "El testigo"]


static func entry(index: int) -> Dictionary:
	var circle: Dictionary = CIRCLES[index]
	return {"eyebrow":"CÍRCULO " + circle.roman, "heading":circle.name,
		"subheading":LevelData.get_level(index).name, "text":circle.line}


static func memory(character: String, index: int) -> String:
	var traces: Array = TRACES.get(character, TRACES.kael)
	return traces[index]


static func ending(character: String) -> Array:
	var pages := [
		{"eyebrow":"JUDECA", "heading":"La primera firma",
			"text":"Al caer Lucifer, el registro se abre por la fecha del asedio. El escribano era su emisario. Fabricó las dos órdenes y usó los sellos de los guardianes para convertir la obediencia en deuda."},
	]
	if character == "kael":
		pages.append({"eyebrow":"CAEL", "heading":"La llave al otro lado",
			"text":"Cael escribe su nombre junto a la orden que cumplió. Los nombres de quienes esperaban recuperan su lugar. Su hermana recoge la llave y, al cruzar el umbral, deja de contar pasos."})
		pages.append({"eyebrow":"LA SUPERFICIE", "heading":"La puerta del este",
			"text":"Al volver, Cael deja el cerrojo abierto. Se queda para recibir a los que llegan y para decir los nombres de quienes ya no pueden regresar."})
	else:
		pages.append({"eyebrow":"RAEL", "heading":"El testimonio",
			"text":"Rael lee la orden falsa en voz alta y firma únicamente por el ataque que él dirigió. Las almas de la plaza recuperan sus nombres. Su escudo cae sobre el sello del consejo y parte la cera."})
		pages.append({"eyebrow":"LA SUPERFICIE", "heading":"La primera campana",
			"text":"Rael vuelve a la plaza y toca la campana para reunir a los vecinos. Deja las dos órdenes al pie de la torre. Cuando empiezan las preguntas, se queda a responderlas."})
	for index in range(1, pages.size()):
		pages[index]["art"] = "res://Assets/world/cocytus/ending_%s_%d.png" % [character, index-1]
	return pages
