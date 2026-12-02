extends RefCounted
## Lujuria. Roof paths cross the streets and open onto the interior balconies.

const ZONES := [
  {
    "id": "entrada_aldea", "name": "Entrada de la aldea", "mood": "street",
    "floor": [[9,15],[17,14],[25,15],[28,16],[31,0],[40,16],[47,15],[53,14],[61,15],[69,16],[76,15]],
    "shelves": [[8,5,13],[14,5,12],[21,6,13],[27,7,14],[38,5,14],[47,5,13],[54,6,12],[61,5,13],[68,4,14]],
    "foes": [[9,"z"],[15,"v"],[22,"z"],[33,"z"],[42,"v"],[49,"z"],[55.5,"v",12],[64,"z"],[70,"v"]],
    "traps": [["guillotine",33.3,12],["saw",36.5,11,"rail_h"],["rune",40.2,12],["blade",9,10],["rune",28,10],["blood",54,10],["pressure",20.6,12],["arrow",40.2,12],["blade",62.5,13]],
    "props": [["vista_a",5,301,-10],["house",12.6,188,-6],["gibbet",17,102,-4],["vista_b",23,288,-11],["fallen_guard",35,21,-2],["house",43.2,176,-7],["window",51,167,-6],["vista_a",57.6,322,-10],["arch",69,148,-5]],
    "lamps": [3,13,25,36,50,65,73],
    "secrets": [[57,12,55,"common","Un farol pequeño quedó encendido detrás del postigo.",32]],
    "sign": "Los faroles marcan la calle. Los postigos rotos llevan a los balcones."
  },
  {
    "id": "susurros", "name": "Callejón de los susurros", "mood": "street",
    "floor": [[8,15],[14,16],[23,16],[30,15],[35,14],[39,0],[46,15],[52,16],[60,16],[66,15],[77,15]],
    "shelves": [[10,5,14],[17,5,13],[24,6,12],[31,6,12],[36,6,13],[43,6,13],[49,5,14],[56,5,14],[65,5,12],[71,3,13]],
    "portal_column": 75.2,
    "foes": [[7,"z"],[13,"v"],[20,"z"],[27,"z"],[32.5,"v",12],[45,"v"],[48,"z"],[56,"v"],[60,"z"],[68,"z"],[73,"v"]],
    "traps": [["blood",28,12],["arrow",31.7,11],["guillotine",35.5,13],["blade",9,10],["rune",28,10],["blood",54,10],["blade",10,13],["arrow",27,12],["pressure",47,12],["rune",64,14]],
    "event": [41, [["arrow",47,12],["blade",53.5,14],["pressure",59.5,12]]],
    "props": [["house",5,225,-6],["vista_a",10.5,284,-10],["window",19,149,-5],["house",26,242,-8],["gibbet",44,110,-4],["vista_b",48.8,332,-10],["banner",52.5,95,-5],["house",58.5,219,-7],["arch",67.7,163,-6],["vista_a",73,285,-10]],
    "lamps": [3,13,23,45,52,63,74],
    "altar": 22.5,
    "task": ["wardens",64,[5,6,7],"La guardia del callejón custodia el rastrillo."],
    "secrets": [[68.4,12,66.0,"rare","El último vecino guardó las llaves bajo un retrato de la Condesa.",56,"ember"]],
    "sign": "La guardia aguarda pasada la grieta. Cruza por los balcones."
  },
  {
    "id": "barrio", "name": "Barrio de los condenados", "mood": "roofs",
    "floor": [[12,15],[18,14],[24,13],[30,14],[37,14],[42,15],[46,16],[53,16],[60,15],[67,14],[72,15],[82,15]],
    "shelves": [[12,5,12],[18,7,11],[27,5,11],[33,5,12],[40,5,13],[46,7,14],[54,5,12],[60,6,11],[68,5,12],[75,5,13]],
    "foes": [[9,"z"],[16,"v"],[22.5,"v",11],[28.3,"z"],[35,"v"],[45,"z"],[50,"z"],[57.5,"v",12],[63,"z"],[71,"v"],[76,"z"]],
    "traps": [["collapse",35,0,"bridge",12],["blade",42,13],["rune",58,14],["arrow",72,14]],
    "props": [["house",5.5,202,-6],["vista_a",13.5,314,-10],["window",21,157,-6],["house",28.6,187,-7],["banner",34.5,83,-4],["vista_b",42,306,-11],["house",50,221,-7],["window",55,168,-5],["house",65,253,-8],["arch",74,171,-6],["vista_a",78,284,-10]],
    "lamps": [3,15,25,44,51,64,77],
    "task": ["switches",69,[[20.5,11],[55.5,12]],"Dos viviendas tenían acceso al portón. Quedan sus manivelas."],
    "secrets": [[63,11,61.4,"rare","El balcón conservó una ofrenda nupcial junto a la ventana iluminada.",75],[29.4,11,27.7,"common","Las cenizas de la última cena cubrían la bolsa.",28]],
    "sign": "Las manivelas están en la primera casa y en el tejado junto a la escalera."
  },
  {
    "id": "profanada", "name": "Catedral profanada", "mood": "hall",
    "floor": [[11,15],[16,14],[23,13],[29,14],[35,15],[42,16],[51,17],[58,16],[64,15],[70,14],[79,15]],
    "shelves": [[12,5,12],[18,5,11],[24,7,11],[34,5,12],[39,5,14],[46,6,14],[52,5,12],[58,6,11],[65,6,11],[73,4,13]],
    "foes": [[8,"v"],[15,"z"],[22,"v"],[27.4,"v",11],[33,"z"],[42,"z"],[48,"v"],[54,"z"],[62.5,"v",11],[71,"z"]],
    "traps": [["rune",19,14],["axe",34,14],["pressure",44.4,13],["arrow",67,15]],
    "lift": [52,16,-4.1],
    "props": [["arch",4.2,249,-7],["window",13.1,275,-8],["pillar",22.5,206,-5],["vista_b",30,327,-11],["gibbet",36,127,-4],["window",44.6,254,-8],["pillar",50,228,-6],["banner",58,119,-6],["arch",63,231,-7],["altar",72,73,-3]],
    "lamps": [3,14,25,42,48,61,75],
    "altar": 37.2,
    "task": ["switches",69,[[21.5,11],[55.5,12],[66.5,11]],"Los tres contrapesos del coro abren las puertas del altar."],
    "secrets": [[61.7,11,59.8,"legendary","El vidrio roto conservaba el voto que la nobleza juró borrar.",134,"Voto carmesí"]],
    "sign": "Sube al coro. Tres cadenas sobreviven entre los vitrales."
  },
  {
    "id": "jardines", "name": "Jardines de sangre", "mood": "garden",
    "floor": [[10,15],[16,14],[25,15],[32,16],[34,0],[41,16],[48,17],[53,16],[60,15],[65,14],[73,15],[83,15]],
    "shelves": [[12,5,12],[21,6,13],[28,7,14],[36,6,13],[45,5,15],[52,6,13],[60,5,12],[66,6,12],[73,5,13]],
    "foes": [[9,"v"],[15,"z"],[20,"z"],[26,"v"],[36,"z"],[41,"v"],[52,"z"],[60,"v"],[69,"z"],[78,"v"]],
    "traps": [["blood",24,13],["collapse",30.4,0,"bridge",14],["rune",43,15],["blood",55,14],["blade",74,14]],
    "props": [["arch",4,185,-7],["tree",13.3,205,-8],["inferno_bowl",21,60,-3],["demon",27,151,-5],["roots",38,55,-3],["vista_b",43,272,-9],["tree",49.2,228,-7],["inferno_bowl",55,77,-4],["pillar",64.5,157,-5],["arch",76,191,-6]],
    "lamps": [3,14,25,40,58,68,80],
    "secrets": [[68.8,12,67,"rare","En la fuente encontraron monedas con los rostros raspados.",82]],
    "sign": "Las fuentes se agitan antes de brotar. Desde los muros se ve el palacio."
  },
  {
    "id": "palacio", "name": "Palacio del juez", "mood": "hall",
    "floor": [[10,15],[16,14],[23,13],[29,14],[35,15],[41,16],[48,16],[51,0],[58,16],[64,15],[71,14],[78,15],[86,15]],
    "shelves": [[10,5,12],[18,5,11],[25,5,11],[31,5,13],[39,6,14],[46,7,14],[56,5,13],[63,6,12],[71,5,12],[79,3,13]],
    "foes": [[9,"z"],[15,"v"],[23,"z"],[30,"v"],[38,"z"],[44,"v"],[54,"v"],[60,"z"],[65,"v"],[69,"z"],[78,"v"]],
    "traps": [["blade",21.5,14],["rune",33,15],["arrow",43.3,14],["axe",60,15]],
    "props": [["arch",5,218,-6],["pillar",13.2,210,-5],["window",20,252,-8],["banner",28,111,-6],["vista_b",37,316,-10],["fallen_guard",43,23,-1],["pillar",56,189,-5],["window",67,261,-8],["arch",74,242,-7],["altar",82,78,-4]],
    "lamps": [3,15,24,42,54,66,80,83],
    "altar": 82,
    "task": ["wardens",77,[5,6,8,9],"Los centinelas de la galería cierran el acceso al salón."],
    "secrets": [[73.7,12,71.8,"rare","La dueña arrancó su nombre del broche, pero dejó visible el escudo.",91,"ember"]],
    "sign": "Tras la galería hay un altar. Prepara el equipo antes de abrir la última puerta."
  }
]
