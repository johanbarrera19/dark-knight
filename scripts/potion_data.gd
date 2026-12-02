extends RefCounted

const ITEMS := [
	{"name":"Poción de vida", "effect":"Recupera el 35 % de la vida máxima.", "price":100, "tint":Color("#ed4969")},
	{"name":"Poción de energía", "effect":"Recupera el 50 % de la energía máxima.", "price":80, "tint":Color("#51baff")},
	{"name":"Poción de resistencia", "effect":"Reduce el daño recibido un 25 % durante 15 s.", "price":150, "tint":Color("#f5bf5e")},
]
const CONTROL_GUIDE := "Pociones  ·  U / Atrás: elegir   ·   I / RT: usar   ·   H: vida\nTáctil  ·  Pulsa el frasco para usarlo y mantenlo pulsado para elegir."
const MOBILE_CONTROL_GUIDE := "Elige un frasco en el HUD y toca el botón de poción para beber.\nTambién puedes mantener pulsado el botón para elegir."
const COOLDOWN := 3.0
const DRINK_TIME := 0.78
const WARD_TIME := 15.0
const ICONS := [preload("res://Assets/world/interactions/potion-0.png"),
	preload("res://Assets/world/interactions/potion-1.png"), preload("res://Assets/world/interactions/potion-2.png")]


static func icon(id: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = ICONS[id]
	atlas.region = Rect2(Vector2.ZERO, ICONS[id].get_size())
	atlas.margin = Rect2(10, 0, 20, 0)
	atlas.filter_clip = true
	return atlas
