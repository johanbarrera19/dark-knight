extends Resource
## Valores de combate y progresión de las técnicas de ambos personajes.

const ACTIONS := ["skill_one", "skill_two", "skill_three"]
const KEY_HINTS := ["Z", "B", "N"]
const PAD_HINTS := ["↑", "→", "←"]

@export var max_energy := 100.0
@export var catalog: Dictionary = {
	"knight": {
		"soul_cut": {
			"name": "Corte espectral", "short": "Corte", "hint": "Un corte de espada libera una onda oscura hacia delante.",
			"costs": [100, 210, 360, 550, 785, 1080, 1450], "energy": 23, "cooldown": 1.9,
			"growth": {"damage": 0.055, "range": 0.025, "energy": 0.50},
			"poses": ["spectral_windup", "spectral_strike", "spectral_recovery"],
			"windup": 0.18, "interval": 0.13, "recovery": 0.23, "hits": 1,
			"damage": 1.18, "size": Vector2(22, 57), "vfx": 0, "range": 295.0,
			"y": -56.0, "blade_contact": Vector2(34, 0), "color": Color("#ab7cee"),
		},
		"reaper_storm": {
			"name": "Estallido abismal", "short": "Estallido", "hint": "Clava la espada en el suelo y desata una explosión a su alrededor.",
			"costs": [135, 260, 425, 635, 900, 1220, 1630], "energy": 39, "cooldown": 4.1,
			"growth": {"damage": 0.060, "area": 0.022, "cooldown": 0.025},
			"poses": ["abyss_windup", "abyss_strike", "abyss_recovery"],
			"windup": 0.54, "interval": 0.24, "recovery": 0.36, "hits": 1,
			"damage": 1.80, "size": Vector2(228, 100), "vfx": 2, "sound": "judgement",
			"y": -33.0, "floor": true, "centered": true,
			"blade_contact": Vector2(23, 28), "color": Color("#9261d4"),
		},
		"judgement": {
			"name": "Tormenta de sombras", "short": "Tormenta", "hint": "Encadena tres cortes veloces y remata con un tajo devastador.",
			"costs": [165, 315, 485, 705, 990, 1330, 1770], "energy": 58, "cooldown": 6.3,
			"growth": {"damage": 0.055, "area": 0.019, "energy": 0.70},
			"poses": ["storm_windup", "storm_strike_1", "storm_strike_2", "storm_strike_3", "storm_finisher", "storm_recovery"],
			"windup": 0.21, "interval": 0.18, "finisher_interval": 0.25, "recovery": 0.38, "hits": 4,
			"damage": 0.52, "finisher": 2.9, "size": Vector2(103, 77), "advance": 68.0,
			"y": -45.0, "vfx": 3, "sound": "reaper_storm", "color": Color("#bb8aff"),
		},
	},
	"kael": {
		"shadow_cut": {
			"name": "Corte del abismo", "short": "Sombra", "hint": "Dispara un corte veloz con la katana.",
			"costs": [100, 210, 360, 550, 785, 1080, 1450], "energy": 20, "cooldown": 1.65,
			"growth": {"damage": 0.053, "range": 0.020, "energy": 0.42},
			"poses": ["attack_windup", "attack_strike", "attack_recovery"],
			"windup": 0.10, "interval": 0.10, "recovery": 0.17, "hits": 1,
			"damage": 1.07, "size": Vector2(19, 48), "vfx": 3, "range": 410.0, "color": Color("#828de4"),
		},
		"steel_dance": {
			"name": "Ráfaga infernal", "short": "Danza", "hint": "Tres cortes consecutivos con un avance corto.",
			"costs": [135, 260, 425, 635, 900, 1220, 1630], "energy": 36, "cooldown": 3.75,
			"growth": {"damage": 0.047, "range": 0.016, "area": 0.012, "cooldown": 0.026},
			"poses": ["combo2_windup", "combo2_strike", "combo3_strike", "attack_strike", "combo3_recovery"],
			"windup": 0.14, "interval": 0.145, "recovery": 0.25, "hits": 3,
			"damage": 0.51, "range": 235.0, "vfx": 4, "size": Vector2(20, 48), "advance": 76.0, "color": Color("#99afed"),
		},
		"blood_moon": {
			"name": "Furia carmesí", "short": "Luna", "hint": "Concentra energía para trazar un corte carmesí.",
			"costs": [165, 315, 485, 705, 990, 1330, 1770], "energy": 54, "cooldown": 5.8,
			"growth": {"damage": 0.056, "area": 0.019, "range": 0.015, "energy": 0.63},
			"poses": ["blood_moon_windup", "blood_moon_strike_0", "blood_moon_recovery"],
			"windup": 0.41, "interval": 0.16, "recovery": 0.44, "hits": 1,
			"damage": 1.86, "range": 355.0, "vfx": 5, "size": Vector2(38, 72), "color": Color("#e24c73"),
		},
	},
}


func for_hero(hero: String) -> Dictionary:
	return catalog.get(hero, {})


func at_rank(skill: Dictionary, rank: int) -> Dictionary:
	if rank <= 0:
		return skill
	var tuned := skill.duplicate()
	var growth: Dictionary = skill.growth
	tuned.damage = float(skill.damage) * (1.0 + growth.damage * rank)
	tuned.energy = float(skill.energy) - float(growth.get("energy", 0.0)) * rank
	tuned.cooldown = float(skill.cooldown) * (1.0 - float(growth.get("cooldown", 0.0)) * rank)
	tuned.size = Vector2(skill.size) * (1.0 + float(growth.get("area", 0.0)) * rank)
	if skill.has("range"):
		tuned.range = float(skill.range) * (1.0 + float(growth.get("range", 0.0)) * rank)
	return tuned
