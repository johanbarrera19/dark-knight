extends RefCounted

const END := preload("res://scripts/expansion/final_circles.gd")

const TITLES := ["La ciénaga de los condenados", "La necrópolis ardiente", "El reino de la sangre eterna"]
const THEMES := ["styx", "dis", "violence"]
const TINTS := [Color("#bacbc2"), Color("#cfb4a8"), Color("#c2acbd")]
# Floor bands give their right edge and row. Zero leaves a true ravine.
# Trap rows can override the floor to place a hazard on an upper route.
const ROUTES := [
	[
		["styx_marsh", "Pantano de las almas furiosas",
			[[11,15],[21,16],[25,0],[37,16],[47,15],[57,16],[62,0],[73,16],[85,15]],
			[[13,6,14],[20,8,14],[31,5,14],[43,6,13],[54,5,14],[59,3,14],[63,7,14],[77,5,13]],
			[[8,0],[15,1],[19,3],[28,2],[32,4,14],[37,5],[44,1],[49,0],[54,3],[65,4,14],[68,6],[74,2],[80,5]],
			[["hands",13,24],["collapse",22,0,"bridge",14],["poison",29,30],["blade",39,29,"rail_h"],["hands",52,27],["collapse",59.5,0,"bridge",14],["saw",72,31],["arrow",78,26]],
			[["skiff",10,64,-4],["dead_cypress",17,176,-7],["skiff",33,70,-3],["dead_cypress",46,192,-7],["dead_cypress",68,178,-6],["styx_ruin",77,204,-8]],
			["switches",72,[[46.5,15],[66.5,14]],"Abre las compuertas del embarcadero con sus dos tornos."],
			[33,14,30.5,"rare","Un barquero escondió aquí la última moneda que aceptó de los vivos.",420,"ember"], 41.0,
			"Las repisas sobre la Estigia permiten cruzar fuera del alcance de las manos."],
		["styx_ruins", "Ruinas de los condenados",
			[[10,15],[19,14],[27,15],[36,16],[41,0],[51,17],[60,16],[69,15],[77,14],[91,15]],
			[[12,6,12],[23,6,13],[34,10,14],[46,7,15],[57,6,14],[67,6,13],[77,6,12],[85,4,13]],
			[[8,4],[15,0],[21,1],[26,2,13],[31,3],[35,5],[43,6,14],[47,0],[54,1],[60,5],[65,4],[72,2],[79,3],[85,5]],
			[["arrow",16,28],["hands",30,27],["poison",35,31],["collapse",38,0,"bridge",14],["blade",48,35,"rail_v"],["rune",57,32],["saw",68,35,"rail_h"],["spikes",81,30]],
			[["styx_ruin",9,210,-7],["skiff",25,69,-4],["styx_ruin",49,225,-7],["dead_cypress",58,187,-6],["skiff",75,53,-3],["styx_ruin",87,178,-6]],
			[], [80,12,77.2,"rare","Las inscripciones recuerdan una ciudad que ya estaba hundida antes de Dis.",515,"ember"], 52.3,
			"Los restos de la calzada se hunden más allá de la primera torre."],
		["styx_gate", "Las puertas de la ciudad de Dis",
			[[12,16],[22,15],[34,14],[46,15],[57,16],[65,15],[73,14],[88,15]],
			[[12,7,13],[22,7,12],[33,6,12],[43,7,13],[54,7,14],[64,6,13],[75,7,12]],
			[[7,2],[12,5],[17,6],[24,4,12],[30,0],[35,1],[41,5],[47,3],[54,4],[58,6],[63,0],[70,2],[76,5,12],[79,0],[80.5,5]],
			[["guillotine",15,35],["hands",26,32],["blade",36,36,"rail_h"],["poison",43,37],["crusher",52,38],["pressure",64,33],["saw",73,38],["rune",79,36]],
			[["dis_door",10,243,-7],["styx_ruin",28,180,-7],["dis_door",43,225,-7],["chain_reliquary",57,145,-5],["dis_door",82,249,-7]],
			["wardens",82,[10,11,12,13],"La guardia de Dis mantiene sellado el paso."], [], 48.4,
			"Los eslabones tensos anticipan los barridos de la guardia."],
	],
	[
		["dis_graves", "Cementerio de las tumbas ardientes",
			[[13,15],[24,16],[34,17],[42,16],[49,0],[57,16],[70,15],[83,14],[96,15]],
			[[11,7,13],[22,6,14],[33,6,14],[42,11,14],[54,6,13],[65,6,13],[79,6,12],[89,5,13]],
			[[8,3],[13,0],[18,4],[24,1],[27.5,2,14],[32,3],[38,5],[45,4,14],[52,6],[56,1],[62,0],[68,3],[74,5],[81,2],[88,6],[92,5]],
			[["flame",16,38],["rune",25,40],["flame",36,41],["collapse",43,0,"bridge",14],["blood",55,42],["guillotine",65,43],["arrow",77,37],["flame",87,44]],
			[["sarcophagus",10,87,-4],["tomb_statue",19,187,-7],["sarcophagus",36,82,-3],["tomb_statue",56,166,-6],["sarcophagus",73,86,-3],["tomb_statue",88,201,-7]],
			[], [25.5,14,23.5,"rare","El nombre de cada condenado sigue visible en el bronce.",630,"ember"], 58.5,
			"Las tumbas respiran antes de expulsar el fuego. Cruza cuando se apaguen."],
		["dis_cathedral", "Catedrales profanadas",
			[[11,15],[20,14],[28,13],[37,14],[48,15],[58,16],[68,15],[79,14],[90,15],[100,16]],
			[[10,6,13],[19,6,11],[28,5,11],[35,7,12],[45,8,13],[56,6,14],[64,7,13],[74,8,12],[87,6,13]],
			[[8,1],[14,0],[19,4],[24,2,11],[29,3],[33,5],[39,2],[44,1],[50,3],[55,0],[61,4],[66,6],[72,1],[78,5],[84,2],[91,6],[96,5]],
			[["guillotine",15,44],["rune",25,44],["arrow",35,40],["flame",43,45],["rune",57,47],["collapse",60,0,"bridge",14],["guillotine",72,46],["rune",86,46],["flame",93,46]],
			[["dis_glass",10,234,-7],["tomb_statue",31,152,-6],["dis_glass",42,226,-7],["chain_reliquary",58,114,-5],["dis_glass",70,221,-7],["sarcophagus",88,77,-4]],
			["switches",93,[[37.5,12],[78.5,12]],"Los dos altares laterales gobiernan la reja de la nave."],
			[68.5,13,66,"legendary","La luz del vitral conserva la memoria de los votos.",850,"Anillo de la nave"], 51.2,
			"Las guillotinas protegen la nave baja. Los dos altares se alcanzan por el coro."],
		["dis_sanctuary", "Santuario de la condenación eterna",
			[[12,15],[21,16],[30,17],[39,18],[46,18],[52,0],[61,18],[72,17],[82,16],[93,15],[102,15]],
			[[14,7,14],[25,7,15],[34,8,16],[43,5,16],[49,7,16],[57,7,16],[67,7,15],[78,7,14],[89,6,13]],
			[[8,2],[13,4],[19,1],[25,3],[30,6],[36,0,16],[42,5],[47,2,16],[54,1,16],[58,6],[63,2],[70,5],[76,0],[83,3],[90,1],[94,6],[98,5]],
			[["rune",15,43],["flame",23,44],["guillotine",33,47],["rune",44,49],["collapse",50,0,"bridge",16],["flame",56,50],["crusher",68,51],["rune",77,49],["flame",87,51],["arrow",94,43]],
			[["tomb_statue",10,183,-7],["dis_glass",30,203,-7],["sarcophagus",44,83,-4],["sarcophagus",60,91,-3],["tomb_statue",72,190,-7],["dis_glass",85,236,-7],["tomb_statue",98,172,-6]],
			[], [], 62.2, "El incienso marca el santuario. Las llamas bajo él siguen una cadencia."],
	],
	[
		["violence_river", "El río de sangre",
			[[11,15],[21,16],[27,0],[39,17],[49,16],[56,0],[67,17],[78,16],[89,15],[107,15]],
			[[13,6,14],[20,5,14],[26,6,14],[35,6,15],[47,5,14],[53,5,14],[59,7,15],[72,7,14],[84,8,13],[96,6,13]],
			[[8,0],[13,1],[19,6],[23,0,14],[30,2],[35,1],[39,5],[44,0],[48,2],[56,3,14],[60,1],[67,0],[73,6],[78,1],[82,2],[89,5],[96,0],[102,6]],
			[["blood",12,49],["collapse",22,0,"bridge",14],["blood",29,52],["axe",37,54],["arrow",46,47],["collapse",54,0,"bridge",14],["blood",62,55],["saw",75,55],["spikes",87,51],["blood",98,55]],
			[["river_bastion",10,214,-7],["fallen_guard",33,43,-3],["river_bastion",43,235,-7],["river_bastion",63,224,-7],["abandoned_blade",75,30,-2],["river_bastion",93,242,-7]],
			[], [88,13,85.5,"legendary","La flecha borró el rostro del último guardia del puente.",980,"Fíbula del Flegetonte"], 69.3,
			"Los centauros cubren los puentes. Usa las repisas para cambiar de altura."],
		["violence_forest", "El bosque de las almas atormentadas",
			[[10,15],[19,14],[28,15],[39,16],[49,17],[55,0],[63,17],[72,16],[82,15],[94,16],[110,15]],
			[[10,6,13],[20,6,12],[30,7,13],[40,7,14],[48,10,15],[61,6,14],[70,8,13],[79,8,12],[91,6,13],[101,6,13]],
			[[8,3],[13,4],[18,2],[24,3,12],[30,1],[35,4],[40,2],[46,5],[51,3,15],[57,4,15],[62,3],[67,2],[72,4],[77,6],[82,1],[88,3],[96,4],[101,5],[106,6]],
			[["roots",14,50],["axe",24,52],["roots",34,54],["hands",42,49],["roots",50,55],["collapse",54,0,"bridge",15],["roots",64,57],["axe",74,56],["roots",86,59],["arrow",98,51]],
			[["soul_tree",9,221,-7],["gnarled_roots",26,72,-4],["soul_tree",39,237,-7],["soul_tree",63,217,-7],["gnarled_roots",77,65,-4],["soul_tree",90,235,-7],["soul_tree",104,195,-7]],
			["switches",102,[[31.5,13],[82.5,12]],"Corta las dos ligaduras que sujetan la reja al árbol."],
			[73,13,70.5,"rare","Las raíces rodean una campana que todavía puede oírse.",1030,"ember"], 65.5,
			"Las raíces se agitan antes de atravesar el suelo. Las ramas ofrecen un paso alto."],
		["violence_desert", "El desierto de fuego",
			[[13,15],[26,16],[36,17],[42,0],[54,17],[65,16],[77,15],[88,16],[98,17],[113,15]],
			[[12,7,13],[22,7,14],[33,6,15],[40,7,15],[49,8,14],[61,8,13],[74,7,13],[85,8,14],[94,7,14],[103,6,13]],
			[[8,5],[14,7],[20,6],[25,0],[31,5],[37.5,6,15],[45,7,15],[50,2],[56,3],[61,5],[66,6],[71,1],[77,7],[82,0],[88,5],[93,6],[98,7],[105,6],[109,7]],
			[["cinder",13,57],["flame",22,58],["cinder",30,60],["collapse",39,0,"bridge",15],["axe",49,61],["cinder",60,63],["flame",67,62],["spikes",76,56],["flame",94,65],["crusher",104,65]],
			[["basalt_ruin",10,164,-7],["basalt_ruin",32,176,-7],["fallen_guard",48,44,-3],["basalt_ruin",59,189,-7],["basalt_ruin",83,177,-7],["basalt_ruin",104,212,-7]],
			[], [], 54.8, "Las cenizas se encienden antes de que caiga el fuego. Mira el suelo al correr."],
	],
]

const POCKETS := [
	["styx_ferry", "Bodega de la última barca", "styx_ruins", [1,3,5], "Remo del barquero", 720],
	["dis_ossuary", "Osario de las luminarias", "dis_sanctuary", [3,2,5], "Luminaria del osario", 960],
	["violence_vault", "Bastión de los arqueros caídos", "violence_river", [0,5,6], "Hebilla del bastión", 1250],
]


static func route(circle: int) -> Array:
	var result := []
	var phases: Array = ROUTES[circle] if circle < ROUTES.size() else END.ROUTES[circle - ROUTES.size()]
	for phase in phases:
		var plan := {"id": phase[0], "name": phase[1], "mood": phase[0], "floor": phase[2],
			"shelves": _broken_shelves(phase[3], phase[5]), "foes": phase[4], "traps": phase[5], "props": phase[6],
			"secrets": [phase[8]] if not phase[8].is_empty() else [], "altar": phase[9], "sign": phase[10],
			"lamps": [3.5, phase[9] - 2.5, float(phase[2].back()[0]) - 5.5]}
		if not phase[7].is_empty():
			plan.task = phase[7]
		if phase[0] == "violence_desert":
			plan.event = [69, [["cinder",71,60],["flame",74,57],["cinder",78,63],["cinder",83,65]],
				"La lluvia de fuego alcanza la planicie en oleadas."]
		if END.INSCRIPTIONS.has(plan.id):
			plan.inscriptions = END.INSCRIPTIONS[plan.id]
		match plan.id:
			"fraud_prophets":
				plan.champion = [98.0, 89.0, 106.4]
			"ice_caves":
				plan.champion = [101.5, 91.5, 109.8]
				plan.lift = [44.6, 18, -2.5]
			"ice_judeca":
				plan.event = [62, [["icicle",65,78],["frost",67,81],["ice_spikes",77,84],["icicle",81,86]],
					"El hielo se abre en cadena."]
			"fraud_abyss":
				plan.event = [51, [["blade",54,68],["blade",58,71],["rune",68,70]],
					"El mecanismo de las cuchillas se pone en marcha."]
		result.append(plan)
	return result


static func _broken_shelves(shelves: Array, traps: Array) -> Array:
	var result := shelves.duplicate(true)
	for trap in traps:
		if trap[0] != "collapse":
			continue
		var edge := floori(float(trap[1]) - 1.0)
		for i in range(result.size() - 1, -1, -1):
			var shelf: Array = result[i]
			var end := int(shelf[0] + shelf[1])
			if shelf[2] != trap[4] or shelf[0] >= edge + 2 or end <= edge:
				continue
			result.remove_at(i)
			if shelf[0] < edge:
				result.append([shelf[0], edge - shelf[0], shelf[2]])
			if end > edge + 2:
				result.append([edge + 2, end - edge - 2, shelf[2]])
	return result


static func pocket(circle: int) -> Dictionary:
	var room: Array = POCKETS[circle] if circle < POCKETS.size() else END.POCKETS[circle - POCKETS.size()]
	return {"id": room[0], "name": room[1], "mood": room[2], "owner": 0, "niche": 0,
		"floor": [[10,15],[18,16],[25,15],[32,15]], "shelves": [[10,6,14],[19,6,13]],
		"foes": [[9,room[3][0]],[15,room[3][1]],[23,room[3][2]]], "traps": [],
		"props": [[route(circle)[0].props[0][0],18,140,-7]], "lamps": [3,12,26], "secrets": [],
		"task": ["wardens",26,[0,1,2],"Los guardianes custodian el relicario."],
		"prize": [29,"legendary",room[5],room[4]], "sign": "El sello responde a los pasos de sus guardianes."}


static func exterior(circle: int) -> Dictionary:
	var width := 32
	var rows: Array[String] = []
	for row in 15:
		rows.append(".".repeat(width) if row != 14 else "...P.......................E....")
	for row in 4:
		rows.append("#".repeat(width))
	var titles := TITLES + END.TITLES
	var themes := THEMES + END.THEMES
	var tints := TINTS + END.TINTS
	return {"name": titles[circle], "theme": themes[circle], "tint": tints[circle],
		"audio_theme": ["wrath", "heresy", "catacombs", "wrath", "heresy"][circle],
		"next": circle + 5 if circle + 1 < titles.size() else -1, "map": rows,
		"trap_damage": 28.0 + circle * 7.0}
