extends RefCounted
## Limbo. The optional ridge crosses the same route above the crossings.

const ZONES := [
  {
    "id": "olvidados", "name": "Sendero de los olvidados", "mood": "grove",
    "floor": [[8,15],[14,14],[21,15],[25,16],[34,16],[36,0],[42,16],[48,15],[54,14],[63,15],[70,15]],
    "shelves": [[12,4,12],[18,5,13],[26,5,14],[32,6,14],[40,4,13],[49,5,12],[55,4,10],[61,5,12]],
    "foes": [[8.8,"z"],[15.5,"s"],[24,"z"],[33,"s"],[41,"z"],[51,"s"],[57,"z"],[65,"s"]],
    "traps": [["saw",11.8,9,"rail_v"],["arrow",14.4,8],["hands",9,8],["arrow",28,8],["spikes",54,8],["spikes",18,9],["blade",46,10],["spikes",62,9]],
    "props": [["tree",4,226,-7],["vista_a",10.6,290,-10],["fallen_guard",15.7,21,-1],["roots",24,49,-3],["vista_b",28,286,-9],["tree",40,187,-7],["graves",44.5,48,-3],["vista_a",51.5,302,-10],["arch",65,147,-5]],
    "lamps": [2.2,22.3,43,67],
    "secrets": [[56.7,10,55.6,"common","El peregrino dejó la última luz por encima del sendero.",22]],
    "sign": "Sigue las brasas. El sendero alto pasa sobre las raíces."
  },
  {
    "id": "raices", "name": "Bosque de las raíces malditas", "mood": "grove",
    "floor": [[9,15],[15,16],[22,17],[31,17],[37,16],[43,15],[48,14],[54,15],[56,0],[63,15],[70,16],[77,15]],
    "shelves": [[9,4,13],[14,5,12],[20,5,11],[25,4,9],[30,4,10],[34,6,12],[40,5,13],[50,5,12],[57,5,13]],
    "foes": [[8,"z"],[17,"s"],[25,"z"],[29,"z"],[36,"s"],[47,"s"],[51.1,"s",12],[61,"z"],[70,"s"]],
    "traps": [["collapse",30,0,"bridge",15],["spikes",34,9],["axe",37.8,10],["hands",9,8],["arrow",28,8],["spikes",54,8],["collapse",11,0,"",13],["spikes",24,9],["blade",44,10],["spikes",66,10]],
    "props": [["vista_b",4.5,312,-10],["tree",13.5,258,-8],["roots",22.5,79,-4],["vista_a",26.6,365,-10],["skulls",31.7,24,3],["tree",40,177,-7],["roots",45.6,51,-3],["vista_b",62,320,-10],["pillar",71,124,-6]],
    "lamps": [3,20,36,61,74],
    "altar": 39,
    "task": ["switches",64,[[40.5,13],[51.5,12]],"Los dos contrapesos sostienen la reja de las raíces."],
    "secrets": [[27.5,9,25.8,"rare","Las ramas cubrían un cordón atado al guardamonte.",45]],
    "sign": "Dos contrapesos levantan la reja. Busca las llamas en la altura."
  },
  {
    "id": "cementerio", "name": "Cementerio abandonado", "mood": "crypt",
    "floor": [[9,15],[16,16],[20,17],[26,18],[37,18],[43,17],[49,16],[56,15],[63,14],[69,15],[75,15]],
    "shelves": [[11,4,13],[17,5,14],[23,6,13],[31,6,15],[39,5,14],[44,5,13],[50,5,12],[56,4,12],[60,5,11],[67,5,12]],
    "foes": [[7,"s"],[14,"s"],[22,"z"],[29,"s"],[34,"z"],[40,"s"],[48,"s"],[55,"z"],[63,"s",11],[69,"s"]],
    "traps": [["spikes",14.8,9],["collapse",28,0,"",13],["blade",44.6,11],["block",66,12]],
    "props": [["arch",4.4,199,-7],["graves",8,68,-4],["vista_b",13.7,231,-9],["pillar",22,131,-5],["fallen_guard",27,25,-1],["graves",31.5,59,-4],["arch",41,178,-7],["vista_a",51.3,275,-10],["graves",59,71,-3],["altar",70,72,-4]],
    "lamps": [3,18,38,62,72],
    "task": ["wardens",72,[3,4,5],"Los custodios del osario guardan la salida."],
    "secrets": [[34.7,15,32.3,"rare","La cripta sepultó a los cuidadores con sus llaves.",72],[62.5,11,60.9,"common","Una lápida apuntaba a la cornisa iluminada.",22]],
    "sign": "El osario se abre al vencer a los tres custodios del foso."
  },
  {
    "id": "santuario", "name": "Ruinas del santuario", "mood": "ruin",
    "floor": [[11,15],[17,14],[23,13],[29,14],[31,0],[37,14],[43,15],[49,16],[57,16],[65,15],[73,15]],
    "shelves": [[13,4,12],[19,6,11],[25,6,11],[32,6,12],[38,4,12],[45,5,13],[52,6,14],[59,5,12],[66,4,13]],
    "foes": [[8,"s"],[17,"z"],[22.5,"s",11],[26,"s"],[35.5,"z",12],[41,"s"],[52,"z"],[60,"s"],[67,"z"]],
    "traps": [["blade",26.4,10],["spikes",41.6,10],["rune",51.5,11]],
    "lift": [55.5,16,-4.2],
    "props": [["pillar",6,155,-5],["arch",14.2,212,-7],["vista_b",22,276,-9],["pillar",24,139,-4],["fallen_guard",33.5,18,-1],["window",42,208,-8],["pillar",46.3,169,-5],["vista_b",53,274,-8],["arch",63,185,-7],["graves",70,39,-3]],
    "lamps": [3,16,39,59,69],
    "altar": 34.5,
    "altar_row": 14,
    "task": ["switches",69,[[20.6,11],[60.5,12]],"Eleva los dos contrapesos del santuario."],
    "secrets": [[27.2,11,25.7,"rare","La campana rota escondía una ofrenda todavía tibia.",62]],
    "sign": "Observa las cadenas. Las palancas quedan sobre el sendero."
  },
  {
    "id": "almas", "name": "Camino de las almas", "mood": "haunted",
    "floor": [[9,15],[17,14],[21,15],[24,0],[33,15],[39,16],[46,17],[54,16],[59,15],[63,14],[72,15],[81,15]],
    "shelves": [[13,5,12],[19,6,13],[27,4,12],[36,5,14],[42,5,14],[48,4,13],[56,6,12],[64,6,12],[72,5,13]],
    "foes": [[7.4,"z"],[15,"s"],[27.5,"z"],[33.5,"s"],[43,"z"],[49,"s"],[56,"z"],[60,"s"],[73,"s"],[77,"z"]],
    "traps": [["block",36.6,11,"branch"],["collapse",44,0,"bridge",14],["spikes",52,10],["blade",64.8,12],["rune",76,11]],
    "event": [37, [["block",41,12,"branch"],["block",46.7,11,"branch"],["block",52,12,"branch"]]],
    "props": [["tree",6,256,-7],["vista_a",14,343,-10],["graves",27.7,48,-4],["tree",32.1,202,-7],["vista_b",43,291,-10],["fallen_guard",49,19,-1],["arch",56.3,191,-6],["roots",62.4,72,-4],["tree",69,189,-7],["vista_b",77,323,-10]],
    "lamps": [2,12,29,47,66,78],
    "secrets": [[58,12,56.7,"legendary","La última ánima velaba la insignia perdida.",110,"Sello del bosque"]],
    "sign": "Las ramas ceden al paso. Escucha antes de cruzar."
  },
  {
    "id": "fortaleza", "name": "Fortaleza del guardián", "mood": "ruin",
    "floor": [[10,15],[15,14],[21,13],[28,14],[32,15],[39,16],[47,15],[50,0],[58,15],[66,14],[75,15]],
    "shelves": [[10,4,12],[16,5,11],[23,6,11],[30,4,12],[39,4,13],[46,7,13],[56,5,12],[64,5,11]],
    "foes": [[9,"s"],[16,"z"],[25,"s"],[29,"z"],[37,"s"],[42,"z"],[54,"s"],[60,"s"],[64,"z"]],
    "traps": [["blade",22.5,11],["spikes",34,10],["axe",44.5,12]],
    "props": [["arch",5,209,-6],["pillar",12.5,130,-4],["vista_b",19,300,-9],["abandoned_blade",24.6,26,-1],["window",35.5,219,-8],["altar",43,60,-4],["pillar",55,181,-5],["arch",62,216,-7],["vista_b",69,278,-9],["fallen_guard",65.3,23,-2],["scattered_bones",66.0,15,-2],["graves",72,28,-4]],
    "lamps": [3,16,33,57,70],
    "altar": 69,
    "task": ["wardens",67,[4,5,6,7],"La orden sepultada vigila el último portal."],
    "secrets": [[66.2,11,64.8,"rare","El guardián dejó aquí la primera espada que rompió.",58,"ember"]],
    "sign": "La última puerta conduce al atrio del Guardián."
  }
]
