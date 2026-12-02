extends RefCounted

const TEXTURE := preload("res://Assets/world/interactions/worn_interactions.png")
enum Part { WALL, TABLET, GATE, WINCH, HANDLE, DEBRIS }
const SIZES: Array[Vector2] = [
	Vector2(48, 96), Vector2(44, 60), Vector2(48, 102), Vector2(60, 32), Vector2(12, 44), Vector2(60, 16),
]


static func region(part: Part, circle: int) -> Rect2:
	return Rect2(Vector2(part * 64, clampi(circle, 0, 3) * 104), SIZES[part])


static func sprite_texture(part: Part, circle: int) -> AtlasTexture:
	var sprite := AtlasTexture.new()
	sprite.atlas = TEXTURE
	sprite.region = region(part, circle)
	sprite.filter_clip = true
	return sprite
