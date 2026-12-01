extends RefCounted
## Soportes visuales derivados de la misma cuadrícula que las colisiones.

const TILE := LevelData.TILE
const LEDGE_DEPTH := 12.0

var _columns: Array[Array] = []


func _init(rows: Array) -> void:
	var width := String(rows[0]).length()
	for x in width:
		_columns.append([])
	for y in rows.size():
		var row := String(rows[y])
		var above := String(rows[y - 1]) if y > 0 else ""
		var x := 0
		while x < width:
			var cell := row[x]
			if cell not in ["#", "="] or (y > 0 and above[x] == "#"):
				x += 1
				continue
			var left := x
			while x < width and row[x] == cell and (y == 0 or above[x] != "#"):
				x += 1
			var band := Rect2(left * TILE, y * TILE, (x - left) * TILE, TILE if cell == "#" else LEDGE_DEPTH)
			for column in range(left, x):
				_columns[column].append(band)


func floor_near(feet: Vector2, up: float, down: float) -> Rect2:
	var x := floori(feet.x / TILE)
	if x < 0 or x >= _columns.size():
		return Rect2()
	var found := Rect2()
	var distance := INF
	for band: Rect2 in _columns[x]:
		var offset := band.position.y - feet.y
		if offset >= -up and offset <= down and absf(offset) < distance:
			found = band
			distance = absf(offset)
	return found


func terrain_at(column: int) -> Rect2:
	for distance in _columns.size():
		for x in [column - distance, column + distance]:
			if x < 0 or x >= _columns.size():
				continue
			for band: Rect2 in _columns[x]:
				if band.size.y == TILE:
					return band
	return Rect2()


func ceiling_below_area(center: float, half_width: float, floor_y: float, reach: float) -> Rect2:
	var left := clampi(floori((center - half_width) / TILE), 0, _columns.size() - 1)
	var right := clampi(floori((center + half_width) / TILE), 0, _columns.size() - 1)
	var closest := Rect2()
	var clearance := reach
	for x in range(left, right + 1):
		for band: Rect2 in _columns[x]:
			var distance := floor_y - band.end.y
			if distance >= 2.0 and distance < clearance:
				clearance = distance
				closest = band
	return closest
