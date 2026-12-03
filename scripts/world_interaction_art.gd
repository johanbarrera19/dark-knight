extends RefCounted

const TEXTURE := preload("res://Assets/world/interactions/worn_interactions.png")
const DEEP_TEXTURE := preload("res://Assets/world/interactions/deep_interactions.png")

const FINAL_TEXTURE := preload("res://Assets/world/interactions/final_interactions.png")

enum Part { WALL, TABLET, GATE, WINCH, HANDLE, DEBRIS }
const SIZES: Array[Vector2] = [
	Vector2(48, 96), Vector2(44, 60), Vector2(48, 102), Vector2(60, 32), Vector2(12, 44), Vector2(60, 16),
]


static func region(part: Part, circle: int) -> Rect2:
	var row := circle - 7 if circle >= 7 else (circle - 4 if circle >= 4 else clampi(circle, 0, 3))
	return Rect2(Vector2(part * 64, row * 104), SIZES[part])


static func atlas(circle: int) -> Texture2D:
	if circle >= 7:
		return FINAL_TEXTURE
	return DEEP_TEXTURE if circle >= 4 else TEXTURE


static func sprite_texture(part: Part, circle: int) -> AtlasTexture:
	var sprite := AtlasTexture.new()
	sprite.atlas = atlas(circle)
	sprite.region = region(part, circle)
	sprite.filter_clip = true
	return sprite
