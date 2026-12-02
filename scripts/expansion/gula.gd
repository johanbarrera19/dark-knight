extends RefCounted
## Gula. Rocky shelves lead through the basins and into the bone galleries.

const ZONES := [
  {
    "id": "corrupcion", "name": "Entrada de la corrupción", "mood": "cavern",
    "floor": [[9,15],[16,16],[24,17],[33,18],[39,19],[48,18],[53,17],[59,16],[66,15],[74,14],[83,15],[92,15]],
    "shelves": [[11,6,13],[19,6,14],[27,5,15],[35,6,16],[43,6,16],[49,5,15],[56,6,14],[63,5,13],[70,6,12],[80,5,13]],
    "foes": [[9,"z"],[14,"w"],[21,"z"],[28,"d"],[31,"z"],[37,"w"],[43,"z"],[48,"d"],[57,"w"],[65,"z"],[73,"d"],[84,"w"]],
    "traps": [["poison",33,13],["saw",36.2,12,"rail_v"],["flame",39.7,14],["poison",9,12],["block",28,12],["flame",54,12],["blood",20,14],["hands",33,12],["poison",40.2,16],["blood",51,15],["rune",78,15]],
    "props": [["vista_a",4,318,-11],["skulls",12,49,-4],["pillar",17.5,210,-7],["vista_b",25,294,-10],["roots",34,57,-5],["fallen_guard",40,26,-1],["arch",52.5,194,-6],["inferno_bowl",57.5,57,-3],["vista_b",67,296,-10],["demon",76,167,-4],["arch",86,156,-6]],
    "lamps": [3,15,27,38,49,61,75,88],
    "secrets": [[73.9,12,71.2,"rare","Una mano huesuda todavía sujetaba la bolsa del barquero.",67]],
    "sign": "Las orillas altas evitan la mayor parte de la corrupción."
  },
  {
    "id": "pantanos", "name": "Pantanos de sangre", "mood": "marsh",
    "floor": [[11,15],[17,16],[24,17],[30,18],[34,0],[39,18],[43,17],[49,16],[55,17],[61,18],[64,0],[71,18],[77,17],[84,16],[94,15]],
    "shelves": [[12,6,13],[20,6,15],[28,8,16],[36,6,16],[44,6,14],[52,5,14],[59,8,16],[68,6,16],[75,6,15],[82,7,13]],
    "foes": [[8,"z"],[15,"w"],[20.5,"z"],[29,"d"],[35,"w",16],[40,"z"],[47,"d"],[52,"w"],[58,"z"],[65,"z",16],[72,"w"],[79,"d"],[86,"z"]],
    "traps": [["block",58.4,14],["hands",62,11],["flame",65.5,14],["poison",9,12],["block",28,12],["flame",54,12],["blood",18,15],["collapse",31,0,"bridge",16],["poison",41,16],["hands",51.7,13],["blood",58.3,15],["blood",68.9,15],["block",80,16]],
    "event": [56,[["blood",60,14],["poison",65,16,"",16],["blood",70.4,16],["block",76,17]]],
    "props": [["vista_a",7,287,-10],["skulls",15,46,-3],["inferno_bowl",20,63,-5],["pillar",27,169,-6],["vista_b",37.7,307,-10],["fallen_guard",48,26,-2],["vista_a",54,277,-9],["skulls",58,50,-4],["demon",69,151,-7],["roots",79.7,76,-4],["arch",88,203,-6]],
    "lamps": [3,16,25,40,48,57,72,83,91],
    "altar": 47.8,
    "task": ["switches",86,[[45,14],[76.5,15]],"Las dos válvulas de hueso levantan la esclusa."],
    "pocket_column": 84.55,
    "secrets": [[85.7,13,83.5,"rare","En los juncos hallaron el último pago del guardián.",98,"ember"]],
    "sign": "Los vados se anuncian con burbujas. Usa las plataformas de piedra."
  },
  {
    "id": "devoradores", "name": "Cavernas de los devoradores", "mood": "cavern",
    "floor": [[10,15],[17,16],[24,17],[31,18],[39,19],[47,19],[55,18],[61,17],[68,16],[74,15],[81,14],[88,15],[96,15]],
    "shelves": [[11,5,13],[18,6,14],[25,6,15],[31,6,14],[37,6,12],[44,5,13],[50,6,15],[57,6,15],[64,7,14],[72,7,12],[82,7,12],[90,4,13]],
    "foes": [[9,"w"],[17,"z"],[23,"z"],[30,"d"],[35,"w"],[40,"w"],[46,"z"],[54,"d"],[61,"w"],[68,"z"],[75,"w"],[83,"d"],[90,"z"]],
    "traps": [["block",19.5,16],["hands",34,14],["poison",43.6,16],["axe",58,17],["rune",79,15]],
    "lift": [51,18,-4.2],
    "props": [["vista_b",4.5,312,-11],["arch",12,204,-7],["roots",19,72,-4],["skulls",25,67,-4],["pillar",29.5,199,-6],["vista_b",36,348,-10],["demon",42.5,173,-5],["scattered_bones",48,28,3],["vista_a",57,297,-10],["arch",68,217,-7],["pillar",79,199,-6],["inferno_bowl",89,64,-5]],
    "lamps": [3,14,24,33,43,55,68,81,93],
    "task": ["wardens",68,[4,5,6,7],"La jauría y su curandero custodian la única salida baja."],
    "secrets": [[40.5,12,38.3,"legendary","La criatura guardaba dientes bajo la entrada de su guarida.",148,"Colmillo de basalto"],[75.2,12,72.7,"common","El alijo perteneció a quien mantuvo encendido el farol.",41]],
    "sign": "La cornisa es segura. Los devoradores se agrupan en el fondo de la cueva."
  },
  {
    "id": "fosas", "name": "Fosas de los condenados", "mood": "crypt",
    "floor": [[10,15],[16,16],[22,17],[30,18],[37,19],[44,19],[47,0],[55,19],[62,18],[68,17],[76,16],[84,15],[94,15]],
    "shelves": [[12,5,13],[18,6,14],[25,6,15],[32,5,16],[38,6,17],[44,6,17],[51,5,17],[57,6,15],[64,7,14],[73,5,13],[81,5,12],[87,4,13]],
    "foes": [[9,"z"],[15,"w"],[21,"d"],[28,"z"],[32,"w"],[41,"z"],[46,"w",17],[52,"d"],[57,"z"],[64,"w"],[70,"z"],[77,"d"],[86,"w"]],
    "traps": [["block",21,15],["poison",29.6,15],["collapse",43,0,"bridge",17],["hands",51,14],["flame",73.5,15],["block",87.5,19]],
    "lift": [40,19,-3.9],
    "props": [["arch",5,237,-8],["vista_b",13,281,-10],["gibbet",20,127,-4],["pillar",28.5,217,-7],["skulls",34,45,-4],["vista_a",42,326,-10],["scattered_bones",52,29,-2],["arch",61,235,-7],["demon",69,174,-5],["vista_b",78,302,-10],["pillar",87,161,-5]],
    "lamps": [3,14,25,36,42,59,69,82,91],
    "altar": 39,
    "task": ["switches",85,[[34.5,16],[68.5,14]],"Las palancas de las cadenas abren la reja de sentencias."],
    "secrets": [[83.8,12,81.7,"rare","Una cuerda intacta señalaba la salida de un condenado.",102]],
    "sign": "Baja con cuidado. El ascensor de cadena acorta la subida desde la fosa."
  },
  {
    "id": "voracidad", "name": "Templo de la voracidad", "mood": "hall",
    "floor": [[12,15],[19,14],[25,13],[34,14],[42,15],[50,16],[56,17],[64,17],[70,16],[79,15],[85,14],[92,15],[102,15]],
    "shelves": [[14,5,12],[21,6,11],[29,6,11],[37,6,13],[45,5,14],[53,6,15],[60,5,14],[66,5,13],[74,6,13],[82,6,12],[91,6,13]],
    "foes": [[9,"w"],[15,"z"],[21,"d"],[31.5,"z",11],[39,"w"],[45,"d"],[47,"z"],[55,"w"],[62,"z"],[71,"w"],[79,"d"],[86,"w"],[96,"z"]],
    "traps": [["blood",18,16],["rune",37.3,16],["poison",50,17],["flame",61,17],["rune",72,16],["axe",88,18]],
    "event": [44,[["hands",49,13],["flame",54,16],["blood",60,17],["poison",64,16]]],
    "props": [["arch",6,250,-7],["window",14,239,-8],["inferno_bowl",20,85,-5],["demon",29,204,-6],["pillar",38,233,-7],["vista_b",46,344,-10],["altar",56,101,-5],["scattered_bones",61,35,3],["arch",71,261,-8],["demon",83,219,-6],["window",93,269,-9]],
    "lamps": [3,13,24,37,53,61,75,86,97],
    "task": ["wardens",74,[4,5,6,7,8],"El coro de la fosa y los curanderos custodian el altar."],
    "secrets": [[84.9,12,82.9,"legendary","En las ofrendas yace el sello del que nunca quedó saciado.",152,"Sello de voracidad"]],
    "sign": "El altar del templo libera un soplo tóxico. Mira las llamas al cruzar."
  },
  {
    "id": "puertas_cerbero", "name": "Puertas de Cerbero", "mood": "hall",
    "floor": [[11,15],[18,14],[23,13],[29,14],[35,15],[41,16],[46,17],[49,0],[56,17],[63,16],[72,15],[79,14],[86,15],[96,15]],
    "shelves": [[13,5,12],[19,6,11],[26,6,11],[34,6,13],[43,8,15],[52,6,14],[60,6,14],[68,6,13],[75,6,12],[84,6,12]],
    "foes": [[9,"z"],[15,"d"],[21,"w"],[28.5,"z",11],[34,"d"],[40,"z"],[45,"w"],[53,"w"],[59,"z"],[65,"d"],[70,"w"],[76,"z"]],
    "traps": [["flame",26.9,15],["block",39,18],["blood",51.4,17],["poison",63.4,16],["hands",72,10]],
    "props": [["vista_b",5,288,-10],["arch",13,242,-7],["skulls",22.5,64,-5],["pillar",31.5,202,-6],["demon",40,181,-4],["fallen_guard",55,31,-2],["vista_a",63,320,-10],["pillar",73,210,-5],["arch",83,276,-8],["inferno_bowl",90,69,-4]],
    "lamps": [3,15,27,36,56,67,78,88,94],
    "altar": 89,
    "shortcut": 85,
    "task": ["wardens",82,[6,7,9,10],"Los últimos vigilantes cierran el acceso al foso de las tres gargantas."],
    "secrets": [[87.3,12,85.2,"rare","Un cráneo roto guardaba una ascua que aún palpitaba.",110,"ember"]],
    "sign": "Las cadenas del foso tiemblan. Hay un altar detrás de la última reja."
  }
]
