extends RefCounted

const ITEMS := [
	{"name":"Poción de vida", "effect":"Recupera el 35 % de la vida máxima.", "price":100, "tint":Color("#ed4969")},
	{"name":"Poción de energía", "effect":"Recupera el 50 % de la energía máxima.", "price":80, "tint":Color("#51baff")},
	{"name":"Poción de resistencia", "effect":"Reduce el daño recibido un 25 % durante 15 s.", "price":150, "tint":Color("#f5bf5e")},
]
const CONTROL_GUIDE := "Pociones  ·  U / Atrás: elegir   ·   I / RT: usar   ·   H: vida\nTáctil  ·  Pulsa el frasco para usarlo y mantenlo pulsado para elegir."
const COOLDOWN := 3.0
const DRINK_TIME := 0.78
const WARD_TIME := 15.0
const ICONS := preload("res://Assets/fx/potions.png")


static func icon(id: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = ICONS
	atlas.region = Rect2(id * 64, 0, 64, 64)
	atlas.filter_clip = true
	return atlas
