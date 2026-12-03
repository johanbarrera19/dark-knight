extends RefCounted

const THEMES := ["malebolge", "cocytus"]
const TITLES := ["Las profundidades del engaño", "El abismo del hielo eterno"]
const TINTS := [Color("#bfbdce"), Color("#b4bed4")]
# Id, phase name, floor bands, shelves, foe stations, hazards, scenery, gate,
# secret, altar, inscription. A floor band ending in row 0 is a true abyss.
const ROUTES := [
	[
		["fraud_ditches","Las fosas del engaño",
			[[12,15],[20,16],[26,0],[38,17],[47,16],[55,0],[67,17],[79,16],[91,15],[104,15]],
			[[10,7,14],[18,12,14],[30,8,15],[43,6,14],[49,9,14],[59,7,15],[72,6,14],[84,8,13],[96,5,13]],
			[[7,1],[12,0],[17,6],[21,2,14],[28,5,14],[33,1],[39,3],[45,7],[48,4],[57,6,14],[62,2],[67,0],[72,5],[79,3],[84,6],[89,4],[94,2],[99,5]],
			[["blade",16,63,"rail_h"],["collapse",23,0,"bridge",14],["rune",34,62],["spikes",40,55],["arrow",46,61],["collapse",52,0,"bridge",14],["poison",63,65],["blade",73,66],["guillotine",89,67],["rune",97,68]],
			[["fraud_arch",9,198,-7],["fraud_mask",33,135,-5],["fraud_cage",43,153,-5],["fraud_arch",62,231,-7],["fraud_statue",79,190,-6],["fraud_mask",98,143,-4]],
			[],[87,13,85.2,"legendary","En la cera se distinguen tres firmas. Solo una dejó marca en el papel.",1400,"Molde del sello"],69.2,
			"Cuatro fosas, un mismo puente. Busca las juntas abiertas del piso y espera a que ceda el mecanismo."],
		["fraud_prophets","El santuario de los falsos profetas",
			[[11,15],[22,14],[33,15],[43,16],[50,0],[61,16],[73,15],[89,15],[109,15]],
			[[10,7,13],[21,7,12],[32,6,13],[40,13,14],[55,6,14],[65,7,13]],
			[[7,0],[13,4],[19,2],[25,3,12],[29,3],[36,7],[41,6],[46,5,14],[53,0],[57,4],[63,7],[68,1],[72,5],[76,2],[81,3]],
			[["arrow",11,59],["rune",25,62],["saw",32,65,"rail_v"],["collapse",48,0,"bridge",14],["rune",55,67],["blade",66,68,"rail_h"],["poison",74,65]],
			[["fraud_statue",11,197,-6],["fraud_mask",29,143,-5],["fraud_cage",39,152,-5],["fraud_arch",55,227,-7],["fraud_statue",74,196,-6],["fraud_arch",86,251,-7],["fraud_cage",102,145,-5]],
			["ordered",78,[[24.5,12],[67.5,13]],"Primero el contrapeso de la brea. Después el del santuario."],[],84.5,
			"Las condenas de las tres fosas centrales se leen en sentido inverso. Más allá custodia Malacoda."],
		["fraud_abyss","El abismo de los traidores de la verdad",
			[[13,16],[23,17],[30,0],[42,17],[53,16],[62,15],[69,16],[76,0],[88,17],[99,16],[110,15]],
			[[12,7,14],[20,13,15],[37,7,15],[47,7,14],[57,6,13],[66,13,14],[84,8,15],[96,7,14]],
			[[8,7],[14,6],[20,5],[24,4,15],[31,2,15],[35,0],[40,1],[45,5],[51,3],[56,4],[63,7],[68,1],[72,6,14],[78,4,14],[83,5],[90,2],[95,1],[100,0],[105,5]],
			[["spikes",15,62],["collapse",27,0,"bridge",15],["arrow",35,63],["poison",42,66],["rune",52,67],["blade",62,69],["collapse",74,0,"bridge",14],["rune",86,70],["saw",93,71,"rail_h"],["poison",104,72]],
			[["fraud_cage",12,135,-5],["fraud_arch",34,203,-7],["fraud_mask",51,158,-5],["fraud_statue",65,168,-6],["fraud_arch",89,215,-7],["fraud_cage",105,152,-5]],
			[],[],57.2,"Las últimas tres fosas guardan los testimonios adulterados. El rostro de Gerión aparece en todos."],
	],
	[
		["ice_city","Caína y Antenora",
			[[12,15],[24,16],[31,0],[44,17],[56,16],[67,15],[74,0],[88,16],[101,15],[112,15]],
			[[10,8,13],[22,12,14],[38,7,15],[50,8,14],[63,6,13],[71,8,14],[83,8,14],[96,7,13]],
			[[8,0],[13,1],[19,7],[25,2,14],[32,3,14],[39,6],[44,4],[50,0],[55,2],[60,5],[65,7],[71,3,14],[75,1,14],[81,4],[88,6],[92,7],[99,0],[106,5]],
			[["icicle",12,69],["frost",20,71],["collapse",28,0,"bridge",14],["ice_spikes",37,73],["arrow",46,71],["blade",55,75,"rail_v"],["frost",64,74],["icicle",78,77],["ice_spikes",91,77],["rune",104,78]],
			[["ice_arch",9,211,-7],["frozen_soul",19,141,-5],["ice_chain",41,191,-6],["ice_arch",55,213,-7],["frozen_soul",83,163,-5],["ice_chain",104,214,-6]],
			["switches",96,[[54.5,14],[85.5,14]],"Los contrapesos separan Caína de Antenora."],
			[98,13,96.2,"legendary","La escarcha no borró los nombres que alguien grabó por dentro del hielo.",1850,"Insignia de Antenora"],59.5,
			"Caína conserva las voces de la familia. Antenora, las de la ciudad que se entregó al enemigo."],
		["ice_caves","Ptolomea",
			[[13,16],[23,17],[33,18],[41,0],[54,18],[65,17],[78,16],[91,16],[112,16]],
			[[12,7,14],[21,7,15],[31,13,16],[48,7,16],[59,7,15],[72,6,14]],
			[[8,1],[13,6],[19,2],[26,3,15],[29,4],[35,0],[39,6,16],[45,5],[51,7],[57,1],[62,2],[67,3],[74,4],[79,0],[84,5]],
			[["icicle",14,74],["frost",22,74],["ice_spikes",32,76],["collapse",37,0,"bridge",16],["icicle",48,79],["blade",61,78,"rail_h"],["frost",67,80],["icicle",76,82]],
			[["frozen_soul",11,147,-6],["ice_icicle",22,172,-7],["ice_arch",50,199,-6],["ice_chain",72,164,-5],["ice_arch",89,246,-7],["ice_icicle",108,133,-6]],
			[],[],88.5,"En Ptolomea los huéspedes llegan antes que sus cuerpos. Anteo vigila la cornisa de Judeca."],
		["ice_judeca","Judeca",
			[[12,16],[22,17],[30,0],[43,18],[56,17],[64,16],[74,0],[87,17],[98,16],[115,15]],
			[[12,7,14],[20,13,15],[36,8,16],[50,7,15],[60,7,14],[70,9,14],[83,8,15],[95,6,14],[105,6,13]],
			[[8,7],[14,4],[19,5],[23,3,15],[31,0,15],[36,6],[42,2],[47,7],[52,1],[57,5],[63,4],[70,2,14],[75,3,14],[80,7],[85,6],[91,0],[95,4],[101,5],[108,7]],
			[["icicle",13,83],["frost",20,85],["collapse",26,0,"bridge",15],["ice_spikes",39,84],["rune",46,87],["blade",56,84],["collapse",73,0,"bridge",14],["icicle",86,89],["ice_spikes",94,87],["frost",102,89],["rune",110,91]],
			[["ice_chain",12,207,-7],["frozen_soul",37,176,-5],["ice_arch",49,215,-7],["ice_chain",63,189,-6],["ice_icicle",86,147,-5],["ice_arch",103,247,-7]],
			[],[],58.6,"Las cadenas de Judeca convergen en el mismo libro. El nombre de quien lo guarda sigue sin tachar."],
	],
]
const POCKETS := [
	["fraud_archive","Archivo de los sellos rotos","fraud_abyss",[0,4,5],"Sello sin fecha",1800],
	["ice_vault","Relicario bajo el Cocito","ice_caves",[2,4,6],"Llave del primer huésped",2400],
]
const INSCRIPTIONS := {
	"fraud_ditches": [
		[8.5,"I · Rufianes y seductores","Decían conducirnos a casa. Cada puente llevaba su marca."],
		[37.5,"II · Aduladores","Pronunciaban el nombre del salvador con la boca llena de barro."],
		[63.5,"III · Simoníacos","Se pesaban las absoluciones con la misma balanza que el pan."],
		[92.5,"IV · Adivinos","El futuro del asedio ya constaba en el acta. La fecha seguía siendo mañana."],
	],
	"fraud_prophets": [
		[12.7,"V · Barateros","El guardia vendía una salida de la brea. Ningún pasaje llevaba fuera."],
		[36.5,"VI · Hipócritas","El plomo bajo el oro pesaba igual para el testigo y para el juez."],
		[69.5,"VII · Ladrones","Cuando robaban tu llave, el libro cambiaba el nombre de la casa."],
	],
	"fraud_abyss": [
		[11.5,"VIII · Consejeros fraudulentos","El escribano prometió salvar la ciudad si alguien aceptaba firmar por todos."],
		[53.5,"IX · Sembradores de discordia","Un bando recibió la orden de sellar. El otro, la de atacar al oír el cerrojo."],
		[92.5,"X · Falsificadores","Gerión prestó el rostro. La primera firma ya estaba bajo su máscara."],
	],
	"ice_city": [[36.5,"Caína · Los ausentes","Bajo la escarcha se ven manos sujetando el mismo lado de una puerta."],[90.4,"Antenora · La plaza","De las dos órdenes conservadas, solo una lleva la firma de alguien que estuvo en la ciudad."]],
	"ice_caves": [[51.4,"Ptolomea · El huésped","Le ofrecimos sitio y nos pidió los nombres. Al caer la noche, nuestras sombras ya estaban aquí."]],
	"ice_judeca": [[47.5,"Judeca · El libro","Los guardianes sostenían el pacto con sus sellos. Sin esos sellos, al soberano solo le queda el nombre del testigo."]],
}

