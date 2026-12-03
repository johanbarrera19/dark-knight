extends Resource
## Costos por salto de rango. La longitud de cada lista fija el nivel máximo.

const CIRCLE_RANKS := [1, 2, 3, 4, 9, 12, 15, 18, 20]
const EQUIPMENT_RANKS := [2, 4, 6, 8, 10, 12, 15, 18, 20]
const HEALTH_RANKS := [1, 3, 5, 8, 10, 12, 15, 18, 20]
const MAX_RANK := 20
const ENEMY_HEALTH := [1.0, 1.33, 1.70, 2.12, 2.72, 3.35, 4.02, 4.59, 5.25]
const ENEMY_DAMAGE := [1.0, 1.23, 1.49, 1.78, 2.06, 2.36, 2.68, 2.99, 3.33]
const ENEMY_REWARD := [1.0, 2.10, 3.40, 5.10, 11.0, 15.5, 21.0, 27.0, 34.0]

@export var weapon_costs := PackedInt32Array([75, 165, 305, 485, 735, 1050, 1490, 1650, 1820, 2010, 2210, 2430, 2670, 2930, 3220, 3540, 3890, 4270, 4680, 5120])
@export var armor_costs := PackedInt32Array([75, 150, 255, 400, 600, 890, 1280, 1420, 1550, 1690, 1840, 2000, 2170, 2360, 2560, 2790, 3040, 3310, 3600, 3910])
@export var health_costs := PackedInt32Array([115, 235, 395, 580, 815, 1110, 1480, 1610, 1750, 1900, 2060, 2230, 2410, 2600, 2800, 3020, 3260, 3520, 3800, 4100])
@export var health_per_rank := 25.0
@export_range(0.0, 1.0, 0.01) var damage_per_rank := 0.11
@export_range(0.0, 1.0, 0.01) var defense_per_rank := 0.05
@export_range(0.0, 0.95, 0.01) var defense_limit := 0.51

# Orden de Enemy.Type: esqueleto, vampiro, zombi, hombre lobo, curandero.
@export var enemy_souls := PackedInt32Array([13, 27, 10, 37, 23])
@export var veteran_souls := PackedInt32Array([26, 32, 22, 42, 35])
@export var boss_souls := PackedInt32Array([120, 150, 195, 245, 1800, 2600, 3600, 5300, 7200])
@export var miniboss_souls := PackedInt32Array([65, 70, 75, 80, 80, 80, 80, 2350, 3300])
@export var chamber_souls := PackedInt32Array([24, 36, 48, 60])
@export var reliquary_souls := PackedInt32Array([26, 36, 48, 60])
@export var challenge_souls := PackedInt32Array([0, 35, 0, 70])
@export var supply_souls := 15
@export var heal_souls := 12
@export var vault_souls := 60
@export var ember_discount := 20
@export var seal_discount := 12


func damage_multiplier(rank: int) -> float:
	var level := clampi(rank, 0, weapon_costs.size())
	return 1.0 + level * damage_per_rank + maxi(0, level - 2) * 0.02


func health_limit(circle: int) -> int:
	return HEALTH_RANKS[clampi(circle, 0, HEALTH_RANKS.size() - 1)]


func health_required_circle(rank: int) -> int:
	for circle in HEALTH_RANKS.size():
		if HEALTH_RANKS[circle] > rank:
			return circle
	return -1


func rank_limit(circle: int) -> int:
	return CIRCLE_RANKS[clampi(circle, 0, CIRCLE_RANKS.size() - 1)]


func equipment_limit(circle: int) -> int:
	return EQUIPMENT_RANKS[clampi(circle, 0, EQUIPMENT_RANKS.size() - 1)]


func equipment_required_circle(rank: int) -> int:
	for circle in EQUIPMENT_RANKS.size():
		if EQUIPMENT_RANKS[circle] > rank:
			return circle
	return -1


func reduction(rank: int) -> float:
	var level := clampi(rank, 0, armor_costs.size())
	return minf(defense_limit, mini(level, 7) * defense_per_rank + clampi(level - 7, 0, 8) * 0.015 + maxi(level - 15, 0) * 0.008)


func enemy_reward(species: int, veteran: bool, circle := 0) -> int:
	var table := veteran_souls if veteran else enemy_souls
	return roundi(at(table, species) * ENEMY_REWARD[clampi(circle, 0, ENEMY_REWARD.size() - 1)])


func at(table: PackedInt32Array, index: int) -> int:
	return maxi(0, table[clampi(index, 0, table.size() - 1)]) if not table.is_empty() else 0

var guard_costs := PackedInt32Array([100, 185, 300, 430, 580, 760, 970, 1140, 1320, 1510, 1710, 1930, 2170, 2430, 2710, 3010, 3330, 3670, 4030, 4410])


func guard_chip(rank: int) -> float:
	return lerpf(0.15, 0.075, _guard_progress(rank))


func guard_energy(rank: int, impact: float) -> float:
	return clampf(impact * 0.19, 2.0, 16.0) * lerpf(1.0, 0.46, _guard_progress(rank))


func _guard_progress(rank: int) -> float:
	# The first fifteen ranks retain the previous protection and stamina curve.
	var level := clampi(rank, 0, guard_costs.size())
	return mini(15, level) / 15.0 + maxi(0, level - 15) * 0.024
