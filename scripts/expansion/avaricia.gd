extends RefCounted
## Avaricia. Machinery and once-sealed passageways link the walls, mine and court.

const ZONES := [
  {
    "id": "murallas", "name": "Murallas de los condenados", "mood": "hall",
    "floor": [[10,15],[17,14],[24,13],[29,14],[37,15],[43,16],[46,0],[54,16],[60,15],[68,14],[74,15],[83,16],[92,15]],
    "shelves": [[11,5,13],[18,7,11],[26,6,11],[33,5,13],[40,8,14],[50,6,14],[59,6,13],[66,7,12],[75,5,13],[85,4,13]],
    "foes": [[9,"s"],[15,"v"],[21,"s"],[27,"z"],[31.5,"v",11],[38,"w"],[42,"s"],[51,"s"],[56,"d"],[63,"v"],[72,"s"],[78,"w"],[86,"s"]],
    "traps": [["pressure",34,13],["saw",37.6,14,"rail_h"],["guillotine",41.4,15],["axe",45.3,14],["crusher",9,14],["pressure",28,14],["saw",54,14],["axe",18,17],["crusher",28.5,18],["saw",40,17],["rune",57.5,16],["pressure",76,17]],
    "props": [["vista_a",6,318,-11],["pillar",13,202,-5],["window",22,224,-8],["arch",29,265,-7],["gibbet",37,128,-5],["vista_b",51,354,-10],["banner",59,151,-6],["pillar",65,230,-5],["demon",75,167,-6],["arch",87,207,-8]],
    "lamps": [3,13,24,35,53,64,76,89],
    "secrets": [[69.8,12,67.7,"rare","La guardia ocultó el precio de las llaves en lo alto de la muralla.",89]],
    "sign": "La maquinaria arrastra las cuchillas antes de cada barrido. Las almenas señalizan una ruta alta."
  },
  {
    "id": "minas", "name": "Minas de las almas", "mood": "mine",
    "floor": [[9,15],[15,16],[23,17],[30,18],[36,19],[42,19],[45,0],[54,19],[63,18],[70,17],[78,16],[84,15],[93,14],[101,15]],
    "shelves": [[11,6,13],[19,7,15],[27,6,16],[35,6,17],[41,7,17],[50,7,16],[58,6,16],[64,7,15],[73,6,14],[80,6,13],[89,7,12]],
    "foes": [[8,"s"],[16,"z"],[20,"w"],[30.5,"s",16],[33,"d"],[40,"s"],[44,"z",17],[52,"v"],[58,"w"],[62,"d"],[69,"s"],[76,"v"],[83,"s"],[90,"w"],[96,"s"]],
    "traps": [["saw",59.5,13,"rail_v"],["crusher",62.5,15],["rune",66,13],["arrow",70,13],["crusher",9,14],["pressure",28,14],["saw",54,14],["block",17.4,18],["crusher",28,20],["collapse",43,0,"bridge",17],["pressure",53.5,18],["saw",65,19],["axe",82.5,19],["rune",93,16]],
    "lift": [38.5,19,-4.3],
    "props": [["arch",5,222,-7],["pillar",13,189,-6],["skulls",20,51,-3],["vista_b",25,317,-11],["gibbet",35.5,131,-5],["vista_a",51,350,-10],["skulls",59,62,-3],["arch",68,256,-7],["fallen_guard",73.5,28,-1],["pillar",82,212,-6],["vista_b",94,303,-10]],
    "lamps": [3,13,24,36,51,60,71,85,97],
    "altar": 37.5,
    "task": ["switches",91,[[29.5,16],[75.5,14]],"Acciona las manivelas de los dos tornos de extracción."],
    "secrets": [[92.8,12,90.9,"rare","La mina acuñaba medallas con los nombres de quienes nunca volvieron.",111,"ember"]],
    "sign": "Los tornos de extracción están en las repisas. El ascensor permite volver a la baranda."
  },
  {
    "id": "tesoro", "name": "Cámaras del tesoro", "mood": "crypt",
    "floor": [[10,15],[18,14],[25,13],[33,14],[43,15],[51,16],[57,17],[62,17],[65,0],[73,17],[82,16],[90,15],[96,14],[104,15]],
    "shelves": [[12,5,12],[19,6,11],[26,6,11],[35,5,12],[43,6,13],[50,6,14],[57,13,15],[70,6,14],[77,6,14],[85,6,13],[93,5,12]],
    "foes": [[9,"v"],[15,"s"],[24,"s"],[28.7,"v",11],[36,"d"],[42,"s"],[46,"v"],[54,"z"],[60,"s"],[67,"w",15],[74,"v"],[81,"d"],[90,"s"],[98,"v"]],
    "traps": [["rune",16,17],["blade",27,19],["pressure",40,17],["saw",51.5,20],["crusher",74,21],["arrow",92,18]],
    "props": [["vista_b",6,322,-10],["inferno_chest",14,49,-4],["pillar",22,190,-5],["inferno_coins",31,22,3],["arch",41,230,-7],["inferno_bowl",49,83,-5],["vista_a",58,361,-10],["skulls",70,45,-4],["inferno_chest",78,52,-5],["window",85,241,-8],["throne",99,166,-5]],
    "lamps": [3,13,25,37,47,59,72,84,94,101],
    "task": ["wardens",92,[5,6,8,9,10],"La tesorería está sellada por la guardia y la bestia de la galería."],
    "secrets": [[22.4,11,20.2,"legendary","Su peso no estaba en las reliquias, sino en las deudas grabadas en ellas.",167,"Balanza muda"],[88.7,13,86.4,"rare","Una urna quebrada descubrió la ofrenda de los mineros.",114]],
    "sign": "La guardia custodia las cámaras inferiores. Fíjate en las paredes detrás de las arcas."
  },
  {
    "id": "prision", "name": "Prisión de los avaros", "mood": "crypt",
    "floor": [[11,15],[16,16],[23,17],[32,18],[40,19],[48,19],[54,18],[60,17],[66,16],[71,15],[77,16],[82,0],[89,16],[96,15],[106,15]],
    "shelves": [[13,5,13],[19,6,14],[26,6,15],[33,5,16],[40,7,16],[49,6,15],[56,6,14],[64,5,13],[70,6,13],[76,8,14],[84,6,14],[92,7,12]],
    "foes": [[8,"s"],[15,"z"],[22,"v"],[29,"d"],[36,"w"],[43,"s"],[52,"v"],[58,"s"],[65,"z"],[69,"v"],[75,"d"],[79,"w",14],[87,"w"],[94,"v"],[101,"s"]],
    "traps": [["crusher",20,19],["block",31,18],["pressure",45,17],["saw",57,19],["axe",67,20],["collapse",79,0,"bridge",14],["rune",94,19]],
    "event": [48,[["crusher",53,20],["arrow",57,18],["pressure",61,16],["axe",65,20]]],
    "lift": [43.5,19,-4.1],
    "props": [["arch",5,253,-8],["gibbet",13,131,-5],["vista_a",24,320,-10],["pillar",34,223,-6],["fallen_guard",39,27,-1],["gibbet",49,112,-5],["vista_b",55,341,-11],["arch",67,238,-7],["skulls",76,62,-4],["banner",89,149,-5],["pillar",97,206,-6]],
    "lamps": [3,12,24,36,46,54,67,75,87,101],
    "altar": 47,
    "task": ["switches",99,[[43.5,16],[73.5,13]],"Los contrapesos de dos celdas liberan el corredor."],
    "secrets": [[96.3,12,93.2,"rare","Los presos escondían el pan donde el carcelero no veía el techo.",110,"ember"]],
    "sign": "Las celdas se comunican por la pasarela superior. Atiende al primer golpe de la maquinaria."
  },
  {
    "id": "salon", "name": "Gran salón de la codicia", "mood": "hall",
    "floor": [[11,15],[17,14],[24,13],[30,14],[40,15],[46,16],[52,17],[61,17],[67,16],[75,15],[83,14],[90,13],[97,14],[106,15],[114,15]],
    "shelves": [[12,5,12],[19,6,11],[27,6,11],[35,6,13],[44,5,14],[51,6,14],[59,6,14],[67,6,13],[75,6,12],[85,6,11],[94,6,12],[103,6,13]],
    "foes": [[9,"s"],[15,"v"],[22,"d"],[29,"s"],[35,"w"],[42,"v"],[48,"z"],[55,"s"],[62,"d"],[69,"w"],[75,"v"],[81,"s"],[90,"v"],[96,"s"],[108,"w"]],
    "traps": [["saw",15.5,19],["rune",26,19],["crusher",41.2,22],["axe",56,20],["pressure",68,18],["rune",80,20],["blade",95,21]],
    "props": [["arch",6,285,-7],["pillar",15,258,-6],["window",22,279,-8],["banner",31,143,-6],["vista_b",40,347,-10],["demon",47,215,-6],["throne",56,193,-5],["pillar",64,259,-7],["window",74,275,-8],["vista_a",87,398,-10],["inferno_coins",98,25,3],["arch",106,287,-8]],
    "lamps": [3,14,25,38,51,63,76,87,96,110],
    "task": ["ordered",108,[[21.5,11],[60.5,14],[86.5,11]],"Primero la cadena de la galería occidental. Después la del foso. Por último la del vitral alto."],
    "secrets": [[97.7,12,95.1,"legendary","El último acreedor clavó su sello en la junta del muro.",179,"Sello del acreedor"]],
    "sign": "El orden de la reja es galería, foso y vitral alto. Las tres palancas llevan una marca."
  },
  {
    "id": "trono", "name": "Trono de Plutón", "mood": "hall",
    "floor": [[10,15],[16,14],[23,13],[29,14],[35,15],[41,16],[47,17],[51,0],[58,17],[66,16],[73,15],[81,14],[86,13],[93,14],[100,15],[109,15]],
    "shelves": [[12,5,12],[19,5,11],[27,6,11],[36,5,13],[43,5,15],[48,7,15],[56,6,14],[64,6,13],[72,7,12],[80,5,11],[85,4,12],[89,6,11],[96,6,12]],
    "foes": [[9,"s"],[16,"v"],[22,"w"],[28,"d"],[34,"s"],[42,"v"],[48.5,"w",15],[55,"s"],[61,"d"],[66,"w"],[72,"s"],[78,"v"],[85,"s"],[91,"w"]],
    "traps": [["crusher",22,23],["axe",33,20],["saw",43,22],["rune",56,20],["pressure",68,19],["blade",75,19]],
    "props": [["arch",5,292,-7],["pillar",14.4,243,-6],["window",21.5,295,-9],["banner",30,161,-5],["throne",40,202,-6],["vista_b",54,358,-10],["demon",61,237,-5],["pillar",71,250,-6],["window",80,284,-8],["fallen_guard",87,29,-1],["arch",96,296,-7],["throne",104,213,-6]],
    "lamps": [3,13,24,36,58,69,82,93,103,106],
    "altar": 103,
    "shortcut": 99.8,
    "task": ["wardens",97,[5,6,8,9,11,13],"Los herederos de la Corona cierran el último acceso al trono."],
    "secrets": [[92.4,11,90.3,"rare","El trono todavía conservaba un ascua bajo su primer escalón.",120,"ember"]],
    "sign": "Los guardias custodian las gradas. El último altar queda antes del recinto real."
  }
]
