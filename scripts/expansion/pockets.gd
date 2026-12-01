extends RefCounted
## Rooms off the principal route. The fractured entrance stays unlocked
## once its parent niche is discovered.

const ZONES := [
  {
    "id":"campanero", "name":"Cripta del campanero", "owner":2, "niche":0, "entrance":[36.55,15],
    "mood":"crypt", "floor":[[9,15],[15,16],[21,17],[28,18],[34,17],[40,16],[47,15]],
    "shelves":[[11,6,14],[19,6,15],[26,5,15],[32,5,15],[39,5,14]],
    "foes":[[11,"s"],[17,"z"],[24,"s"],[29,"z"],[38,"s"],[44,"s"]],
    "traps":[["axe",16,11],["block",28.5,12],["blade",36,10]],
    "props":[["arch",5,210,-7],["pillar",12,158,-6],["graves",20,62,-4],["vista_b",27,262,-10],["fallen_guard",33,25,-2],["altar",43,64,-4]],
    "lamps":[3,14,25,34,44], "task":["wardens",40,[2,3,4],"Los enterradores todavía rodean el altar."],
    "secrets":[], "prize":[43.5,"rare",90,"ember"],
    "sign":"Las campanas anunciaban entierros. Aquí abajo el tañido se volvió una sentencia."
  },
  {
    "id":"sacristia", "name":"Sacristía de los votos", "owner":3, "niche":0, "entrance":[63.7,11],
    "mood":"hall", "floor":[[10,15],[16,14],[22,13],[29,14],[35,15],[42,16],[49,15]],
    "shelves":[[11,5,12],[18,5,11],[24,5,11],[32,5,13],[39,5,13]],
    "foes":[[9,"v"],[15,"z"],[20,"v"],[27,"z"],[32,"v"],[41,"v"]],
    "traps":[["arrow",17,13],["rune",28,15],["blood",38.5,13]],
    "props":[["arch",5,240,-7],["window",12,215,-8],["pillar",19,184,-5],["banner",26,111,-6],["vista_b",34,272,-10],["altar",44,76,-4]],
    "lamps":[3,14,26,36,46], "task":["switches",43,[[18.5,11],[32.5,13]],"Las dos cadenas sostenían un relicario público."],
    "secrets":[], "prize":[46,"legendary",123,"Sello de la sacristía"],
    "sign":"Dos cadenas conservan los restos del relicario. Busca una a cada altura."
  },
  {
    "id":"cisterna", "name":"Cisterna de huesos", "owner":3, "niche":0, "entrance":[85.7,12],
    "mood":"marsh", "floor":[[10,15],[17,16],[24,17],[30,18],[33,0],[39,18],[45,17],[50,16],[56,15]],
    "shelves":[[11,6,13],[19,6,14],[26,11,16],[36,5,15],[43,5,14],[50,4,13]],
    "foes":[[10,"d"],[16,"z"],[22,"w"],[28,"z"],[34,"w",16],[41,"d"],[48,"w"]],
    "traps":[["blood",18.5,15],["poison",27,16],["hands",33.5,12,"",16],["blood",44,16]],
    "event":[24,[["blood",29,16],["block",36,19],["poison",43,17]]],
    "props":[["vista_a",5,282,-10],["skulls",14,57,-4],["inferno_bowl",21,63,-5],["roots",27,71,-4],["vista_b",36,308,-10],["demon",46,163,-5],["pillar",50,150,-6]],
    "lamps":[3,13,24.5,39,51], "task":["wardens",51,[2,4,5,6],"Los devoradores guardan la compuerta de la cisterna."],
    "secrets":[], "prize":[53.6,"legendary",138,"Sello de la cisterna"],
    "sign":"La pasarela cruza el río de sangre. Los géiseres anuncian dónde cederá el terreno."
  },
  {
    "id":"contrapeso", "name":"Cámara del contrapeso", "owner":2, "niche":0, "entrance":[24.3,11],
    "mood":"mine", "floor":[[9,15],[16,16],[22,17],[31,18],[39,18],[46,17],[54,16],[62,15]],
    "shelves":[[11,6,14],[18,5,14],[25,6,15],[34,6,15],[42,6,14],[50,6,13],[56,4,13]],
    "foes":[[9,"s"],[16,"v"],[23,"d"],[28,"w"],[34,"s"],[40,"v"],[48,"s"],[56,"w"]],
    "traps":[["crusher",16,20],["saw",26,21],["rune",37,19],["axe",47,21],["pressure",54,18]],
    "lift":[42,17,-3.0],
    "props":[["arch",5,235,-7],["pillar",12,207,-6],["vista_b",19,301,-10],["gibbet",29,129,-5],["inferno_coins",37,26,3],["throne",45,193,-5],["vista_a",54,307,-10]],
    "lamps":[3,13,23,32,44,57], "task":["ordered",55,[[13.5,14],[29.5,15],[52.5,13]],"La balanza se arma del primer cable al más alto."],
    "secrets":[], "prize":[59,"legendary",156,"Sello de la balanza"],
    "sign":"Sigue las marcas de la balanza. El ascensor devuelve a la altura de la tercera cadena."
  }
]
