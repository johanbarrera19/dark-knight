extends Resource
## Costos por salto de rango. La longitud de cada lista fija el nivel máximo.

const CIRCLE_RANKS := [1, 2, 3, 4, 5, 6, 7, 7, 7]
const EQUIPMENT_RANKS := [2, 4, 6, 7, 7, 7, 7, 7, 7]
const HEALTH_RANKS := [1, 3, 5, 7, 7, 7, 7, 7, 7]
const MAX_RANK := 7
const ENEMY_HEALTH := [1.0, 1.33, 1.70, 2.12, 2.30, 2.49, 2.70, 2.92, 3.16]
const ENEMY_DAMAGE := [1.0, 1.23, 1.49, 1.78, 1.87, 1.96, 2.06, 2.16, 2.27]
const ENEMY_REWARD := [1.0, 2.10, 3.40, 5.10, 5.60, 6.15, 6.75, 7.40, 8.10]

@export var weapon_costs := PackedInt32Array([75, 165, 305, 485, 735, 1050, 1490])
@export var armor_costs := PackedInt32Array([75, 150, 255, 400, 600, 890, 1280])
@export var health_costs := PackedInt32Array([115, 235, 395, 580, 815, 1110, 1480])
@export var health_per_rank := 25.0
@export_range(0.0, 1.0, 0.01) var damage_per_rank := 0.11
@export_range(0.0, 1.0, 0.01) var defense_per_rank := 0.05
@export_range(0.0, 0.95, 0.01) var defense_limit := 0.35

# Orden de Enemy.Type: esqueleto, vampiro, zombi, hombre lobo, curandero.
@export var enemy_souls := PackedInt32Array([13, 27, 10, 37, 23])
@export var veteran_souls := PackedInt32Array([26, 32, 22, 42, 35])
@export var boss_souls := PackedInt32Array([120, 150, 195, 245])
@export var miniboss_souls := PackedInt32Array([65, 70, 75, 80])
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
	return minf(defense_limit, clampi(rank, 0, armor_costs.size()) * defense_per_rank)


func enemy_reward(species: int, veteran: bool, circle := 0) -> int:
	var table := veteran_souls if veteran else enemy_souls
	return roundi(at(table, species) * ENEMY_REWARD[clampi(circle, 0, ENEMY_REWARD.size() - 1)])


func at(table: PackedInt32Array, index: int) -> int:
	return maxi(0, table[clampi(index, 0, table.size() - 1)]) if not table.is_empty() else 0
