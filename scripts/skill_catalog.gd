extends Resource
## Valores de combate y progresión de las técnicas de ambos personajes.

const ACTIONS := ["skill_one", "skill_two", "skill_three"]
const KEY_HINTS := ["Z", "B", "N"]
const CHARGED_COST := 6.0
const CHARGED_MULTIPLIER := 1.6

@export var max_energy := 100.0
@export var catalog: Dictionary = {
	"knight": {
		"soul_cut": {
			"name": "Corte espectral", "short": "Corte", "hint": "Un corte de espada libera una onda oscura hacia delante.",
			"costs": [100, 210, 360, 550, 785, 1080, 1450, 1590, 1750, 1925, 2115, 2325, 2560, 2820, 3110, 3440, 3795, 4175, 4580, 5010], "energy": 15, "cooldown": 1.9,
			"growth": {"damage": 0.070, "range": 0.025, "energy": 0.50},
			"poses": ["spectral_windup", "spectral_strike", "spectral_recovery"],
			"windup": 0.18, "interval": 0.13, "recovery": 0.23, "hits": 1,
			"damage": 1.8, "stop_on_hit": true, "size": Vector2(22, 57), "vfx": 0, "range": 295.0,
			"y": -46.0, "blade_contact": Vector2(40, 8), "color": Color("#cf4a57"),
		},
		"reaper_storm": {
			"name": "Estallido abismal", "short": "Estallido", "hint": "Golpea el suelo con la espada y desata una explosión a su alrededor.",
			"costs": [135, 260, 425, 635, 900, 1220, 1630, 1770, 1930, 2105, 2295, 2505, 2740, 3000, 3290, 3620, 3975, 4355, 4760, 5190], "energy": 25, "cooldown": 4.1,
			"growth": {"damage": 0.077, "area": 0.022, "cooldown": 0.025},
			"poses": ["abyss_windup", "abyss_strike", "abyss_recovery"],
			"windup": 0.54, "interval": 0.24, "recovery": 0.36, "hits": 1,
			"damage": 2.95, "size": Vector2(228, 100), "vfx": 2, "sound": "judgement",
			"y": -33.0, "floor": true, "centered": true,
			"blade_contact": Vector2(41, 30), "color": Color("#ad3441"),
		},
		"judgement": {
			"name": "Tormenta de sombras", "short": "Tormenta", "hint": "Encadena tres cortes veloces y remata con un tajo devastador.",
			"costs": [165, 315, 485, 705, 990, 1330, 1770, 1910, 2070, 2245, 2435, 2645, 2880, 3140, 3430, 3760, 4115, 4495, 4900, 5330], "energy": 40, "cooldown": 6.3,
			"growth": {"damage": 0.082, "area": 0.019, "energy": 0.70},
			"poses": ["storm_windup", "storm_strike_1", "storm_strike_2", "storm_strike_3", "storm_finisher", "storm_recovery"],
			"windup": 0.21, "interval": 0.18, "finisher_interval": 0.25, "recovery": 0.38, "hits": 4,
			"damage": 0.80, "finisher": 3.0, "size": Vector2(103, 77), "advance": 68.0,
			"y": -45.0, "vfx": 3, "sound": "reaper_storm", "color": Color("#f47468"),
		},
	},
	"kael": {
		"shadow_cut": {
			"name": "Corte del abismo", "short": "Sombra", "hint": "Dispara un corte veloz con la katana.",
			"costs": [100, 210, 360, 550, 785, 1080, 1450, 1590, 1750, 1925, 2115, 2325, 2560, 2820, 3110, 3440, 3795, 4175, 4580, 5010], "energy": 15, "cooldown": 1.65,
			"growth": {"damage": 0.067, "range": 0.020, "energy": 0.42},
			"poses": ["attack_windup", "attack_strike", "attack_recovery"],
			"windup": 0.10, "interval": 0.10, "recovery": 0.17, "hits": 1,
			"damage": 1.8, "stop_on_hit": true, "size": Vector2(19, 48), "vfx": 3, "range": 410.0, "color": Color("#a079f2"),
		},
		"steel_dance": {
			"name": "Ráfaga infernal", "short": "Danza", "hint": "Tres cortes consecutivos con un avance corto.",
			"costs": [135, 260, 425, 635, 900, 1220, 1630, 1770, 1930, 2105, 2295, 2505, 2740, 3000, 3290, 3620, 3975, 4355, 4760, 5190], "energy": 25, "cooldown": 3.75,
			"growth": {"damage": 0.073, "range": 0.016, "area": 0.012, "cooldown": 0.026},
			"poses": ["combo2_windup", "combo2_strike", "combo3_strike", "attack_strike", "combo3_recovery"],
			"windup": 0.14, "interval": 0.145, "recovery": 0.25, "hits": 3,
			"damage": 0.98, "range": 235.0, "vfx": 4, "size": Vector2(20, 48), "advance": 76.0, "color": Color("#a796ee"),
		},
		"blood_moon": {
			"name": "Furia carmesí", "short": "Luna", "hint": "Concentra energía para trazar un corte carmesí.",
			"costs": [165, 315, 485, 705, 990, 1330, 1770, 1910, 2070, 2245, 2435, 2645, 2880, 3140, 3430, 3760, 4115, 4495, 4900, 5330], "energy": 40, "cooldown": 5.8,
			"growth": {"damage": 0.086, "area": 0.019, "range": 0.015, "energy": 0.63},
			"poses": ["blood_moon_windup", "blood_moon_strike_0", "blood_moon_recovery"],
			"windup": 0.41, "interval": 0.16, "recovery": 0.44, "hits": 1,
			"damage": 4.65, "range": 355.0, "vfx": 5, "size": Vector2(38, 72), "color": Color("#9c5fef"),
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


func total_multiplier(skill: Dictionary) -> float:
	var hits := int(skill.hits)
	return float(skill.damage) * (hits - 1 + float(skill.get("finisher", 1.0)))
