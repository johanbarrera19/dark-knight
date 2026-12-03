extends AnimatableBody2D

signal broken

const INTERACTION_ART := preload("res://scripts/sanctuary_art.gd")
const WORN := preload("res://scripts/world_interaction_art.gd")
const CHEST_ART := preload("res://Assets/world/props/treasure_chests.png")
const DEEP_CHEST := preload("res://Assets/world/props/dis_reliquary.png")
const CHEST_TIERS := ["common", "rare", "legendary"]
const TONES := {
	"common": Color("#a88860"), "rare": Color("#84b5ad"), "legendary": Color("#efb963"),
	"barrel": Color("#93704e"), "crate": Color("#827159"), "urn": Color("#9a817a"),
	"wall": Color("#88817e"), "chain": Color("#a78e77"), "lever": Color("#bb965c"),
	"hatch": Color("#b49a73"), "altar": Color("#d0a872"), "inscription": Color("#ab9989"),
}

var kind := ""
var openness := 0.0:
	set(value):
		openness = value
		queue_redraw()
		if visual:
			visual.openness = value
			visual.queue_redraw()
var hit_points := 0.0
var id := ""
var reward := 0
var dimensions := Vector2(34, 40)
var _spent := false
var visual: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind in ["altar", "hatch", "lever"]:
		visual = INTERACTION_ART.new()
		visual.kind = kind
		visual.circle = GameState.level_index
		visual.openness = openness
		add_child(visual)
	sync_to_physics = false
	collision_layer = 0
	collision_mask = 0
	if hit_points > 0.0:
		add_to_group("breakable scenery")
		collision_layer = 5 if kind == "wall" else 4
		var collider := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = dimensions
		collider.shape = box
		collider.position.y = -dimensions.y * 0.5
		add_child(collider)
		if GameState.exploration_flags.has(id):
			collision_layer = 0
			hide()
			_spent = true


func take_damage(amount: float, _origin: Vector2, _force := 0.0) -> void:
	if _spent or hit_points <= 0.0 or amount <= 0.0:
		return
	hit_points = maxf(0.0, hit_points - amount)
	var impact := global_position - Vector2(0, dimensions.y * 0.5)
	if hit_points > 0.0:
		FX.spark(get_parent(), impact, TONES[kind], 5)
		if kind == "wall":
			_stone_fragments(_origin, 3)
		Sfx.play_at("interactions/break", impact, 1, -5.0)
		return
	if not GameState.claim_discovery(id, reward):
		hit_points = 1.0
		return
	_spent = true
	set_deferred("collision_layer", 0)
	FX.spark(get_parent(), impact, TONES[kind], 20)
	FX.dust(get_parent(), global_position, 16)
	Sfx.play_at("interactions/lever" if kind == "chain" else "interactions/break", impact, 2)
	if kind == "wall":
		_stone_fragments(_origin, 9)
		FX.dust(get_parent(), impact, 14)
		hide()
	else:
		var debris := create_tween().set_parallel()
		debris.tween_property(self, "modulate:a", 0.0, 0.24)
		debris.tween_property(self, "scale:y", 0.1, 0.28)
		debris.chain().tween_callback(hide)
	broken.emit()


func _stone_fragments(origin: Vector2, count: int) -> void:
	var atlas := WORN.region(WORN.Part.DEBRIS, GameState.level_index)
	var side := signf(global_position.x - origin.x)
	for index in range(count):
		var fragment := Sprite2D.new()
		fragment.texture = WORN.atlas(GameState.level_index)
		fragment.region_enabled = true
		fragment.region_filter_clip_enabled = true
		fragment.region_rect = Rect2(atlas.position + Vector2((index % 6) * 10, 0), Vector2(10, 16))
		fragment.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fragment.z_index = 3
		fragment.scale = Vector2.ONE * randf_range(0.55, 0.90)
		get_parent().add_child(fragment)
		fragment.global_position = global_position + Vector2(randf_range(-15, 15), randf_range(-dimensions.y + 8, -8))
		var start := fragment.position
		var motion := Vector2(randf_range(-44, 44) + side * 15, randf_range(12, 36))
		var spin := randf_range(-3.0, 3.0)
		var drop := fragment.create_tween()
		drop.tween_method(func(t: float) -> void:
			fragment.position = start + Vector2(motion.x * t, motion.y * t * t - 90.0 * t * (1.0 - t))
			fragment.rotation = spin * t
			fragment.modulate.a = 1.0 - smoothstep(0.55, 1.0, t)
		, 0.0, 1.0, randf_range(0.32, 0.52))
		drop.tween_callback(fragment.queue_free)


func animate_open() -> void:
	if kind == "lever":
		visual.pulse()
		Sfx.play_at("interactions/lever", global_position, 2)
		FX.spark(get_parent(), position - Vector2(0, 14), visual._tint, 7)
	var motion := create_tween()
	motion.tween_property(self, "openness", 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var tint: Color = TONES.get(kind, Color("#978477"))
	match kind:
		"common", "rare", "legendary":
			_draw_chest()
		"barrel", "crate", "urn":
			_draw_container(tint)
		"wall":
			draw_texture_rect_region(WORN.atlas(GameState.level_index), Rect2(-dimensions.x * 0.5, -dimensions.y, dimensions.x, dimensions.y),
				WORN.region(WORN.Part.WALL, GameState.level_index))
		"chain":
			for n in 7:
				var y := -72.0 + n * 10
				draw_rect(Rect2(-5 + n % 2 * 3, y, 9 - n % 2 * 3, 13), tint.darkened(0.44), false, 2)
				draw_line(Vector2(-3, y + 2), Vector2(-3, y + 8), tint, 1)
		"inscription":
			draw_texture_rect_region(WORN.atlas(GameState.level_index), Rect2(-19, -49, 38, 49), WORN.region(WORN.Part.TABLET, GameState.level_index))


func _draw_chest() -> void:
	var tier := CHEST_TIERS.find(kind)
	var frame := mini(2, int(openness * 3.0))
	var area := Rect2(-32, -70, 64, 72)
	if GameState.level_index >= 4:
		var tint: Color = [Color("#bed8bc"), Color.WHITE, Color("#efb8b1"), Color("#bbb5dc"), Color("#b4d6f0")][GameState.level_index - 4]
		var sheet := DEEP_CHEST.get_size()
		var seam := sheet.y * .49
		var footprint := Vector2(56, 56 * sheet.y / sheet.x)
		var split := footprint.y * .49
		var base := Rect2(-28, -(footprint.y - split), 56, footprint.y - split)
		draw_texture_rect_region(DEEP_CHEST, base, Rect2(0, seam, sheet.x, sheet.y - seam), tint)
		var rise := smoothstep(0.0, 1.0, openness)
		if rise > 0.0:
			draw_set_transform(Vector2(0, base.position.y - rise * 7.0))
			draw_circle(Vector2.ZERO, 13.0 * rise, Color("#ffd78579"))
		else:
			draw_set_transform(Vector2(0, base.position.y))
		draw_texture_rect_region(DEEP_CHEST, Rect2(-28, -split, 56, split), Rect2(0, 0, sheet.x, seam), tint)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(CHEST_ART, area, Rect2(tier * 64, frame * 72, 64, 72))
	if openness > 0.04 and openness < 0.98:
		draw_texture_rect_region(FX.SOUL_ART,Rect2(-14,-35-openness*24,28,28),Rect2(mini(7,int(openness*8))*48,0,48,48),Color(1,1,1,1-openness*0.5))


func _draw_container(tint: Color) -> void:
	var dark := tint.darkened(0.68)
	var middle := tint.darkened(0.44)
	if kind == "urn":
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -39), Vector2(8, -39), Vector2(6, -34),
			Vector2(14, -26), Vector2(14, -14), Vector2(8, -2), Vector2(-8, -2), Vector2(-14, -14),
			Vector2(-14, -26), Vector2(-6, -34)]), middle)
		draw_rect(Rect2(-9, -40, 18, 4), tint)
		for y in [-27, -19]:
			draw_line(Vector2(-12, y), Vector2(12, y), tint.darkened(0.21), 2)
		draw_line(Vector2(-9, -25), Vector2(-7, -11), tint, 2)
		return
	draw_rect(Rect2(-16, -37, 32, 36), middle)
	draw_rect(Rect2(-16, -37, 32, 36), tint, false, 2)
	for i in range(-12, 15, 6):
		draw_line(Vector2(i, -34), Vector2(i, -3), dark, 1)
	if kind == "barrel":
		for y in [-32, -12]:
			draw_rect(Rect2(-17, y, 34, 5), dark)
			draw_line(Vector2(-16, y), Vector2(16, y), tint, 1)
	else:
		draw_line(Vector2(-14, -4), Vector2(14, -33), tint, 5)
		draw_line(Vector2(-13, -6), Vector2(13, -32), dark, 1)
