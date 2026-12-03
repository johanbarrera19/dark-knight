extends RefCounted
## Declarative sections. Floor entries give the exclusive right edge and tile
## row; row zero denotes a ravine. Shelves use start, length and height.

const DEEP := preload("res://scripts/expansion/deep_circles.gd")
const LIMBO := preload("res://scripts/expansion/limbo.gd")
const LUJURIA := preload("res://scripts/expansion/lujuria.gd")
const GULA := preload("res://scripts/expansion/gula.gd")
const AVARICIA := preload("res://scripts/expansion/avaricia.gd")
const POCKETS := preload("res://scripts/expansion/pockets.gd")
const ROWS := 22
const DRAW_FROM := 6
const ORIGIN_X := 7008.0
const TILE := LevelData.TILE
const ENEMIES := {"s": 0, "v": 1, "z": 2, "w": 3, "d": 4}
# The exterior is phase one. The two chosen districts form phases two and three.
# Keep the last authored district as the approach to each circle's guardian.
const MAIN_ROUTE := [[1, 5], [1, 5], [1, 5], [1, 5]]

static func for_circle(index: int) -> Array:
	if index >= MAIN_ROUTE.size():
		return DEEP.route(index - MAIN_ROUTE.size())
	var authored: Array = [LIMBO.ZONES, LUJURIA.ZONES, GULA.ZONES, AVARICIA.ZONES][index]
	return [authored[MAIN_ROUTE[index][0]], authored[MAIN_ROUTE[index][1]]]


static func pocket(index: int) -> Dictionary:
	var side_room: Dictionary = DEEP.pocket(index - MAIN_ROUTE.size()) if index >= MAIN_ROUTE.size() else POCKETS.ZONES[index].duplicate(true)
	var first: Dictionary = for_circle(index)[0]
	# Optional rooms remain attached to the first main district's secret wall.
	side_room.owner = 0
	if not first.secrets.is_empty():
		var niche: Array = first.secrets[0]
		side_room.entrance = [float(first.get("pocket_column", float(niche[2]) + 1.5)), int(niche[1])]
	return side_room


static func width(spec: Dictionary) -> int:
	return int(spec.floor.back()[0])


static func foot(spec: Dictionary, x: float, preferred := -1) -> Vector2:
	return Vector2(x * TILE, float(preferred if preferred >= 0 else ground(spec, floori(x))) * TILE)


static func ground(spec: Dictionary, column: int) -> int:
	for span in spec.floor:
		if column < int(span[0]):
			return int(span[1])
	return 0


static func grid(spec: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var left := 0
	for row in ROWS:
		var cells := ""
		left = 0
		for span in spec.floor:
			var foot_row := int(span[1])
			var count := int(span[0]) - left
			cells += ("#" if foot_row > 0 and row >= foot_row else ".").repeat(count)
			left += count
		for shelf in spec.get("shelves", []):
			if row == int(shelf[2]):
				var x := int(shelf[0])
				var count := int(shelf[1])
				cells = cells.substr(0, x) + "=".repeat(count) + cells.substr(x + count)
		result.append(cells)
	return result
