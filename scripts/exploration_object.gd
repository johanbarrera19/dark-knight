extends AnimatableBody2D

signal broken

const CHEST_ART := preload("res://Assets/world/props/treasure_chests.png")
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
var hit_points := 0.0
var id := ""
var reward := 0
var dimensions := Vector2(34, 40)
var _spent := false


func _ready() -> void:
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
	var debris := create_tween().set_parallel()
	debris.tween_property(self, "modulate:a", 0.0, 0.24)
	debris.tween_property(self, "scale:y", 0.1, 0.28)
	debris.chain().tween_callback(hide)
	broken.emit()


func animate_open() -> void:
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
			_draw_wall(tint)
		"chain":
			for n in 7:
				var y := -72.0 + n * 10
				draw_rect(Rect2(-5 + n % 2 * 3, y, 9 - n % 2 * 3, 13), tint.darkened(0.44), false, 2)
				draw_line(Vector2(-3, y + 2), Vector2(-3, y + 8), tint, 1)
		"lever":
			draw_rect(Rect2(-14, -12, 28, 12), tint.darkened(0.64))
			var end := Vector2(lerpf(-12, 12, openness), -35)
			draw_line(Vector2(0, -9), end, tint.darkened(0.24), 5)
			draw_circle(end, 4, tint)
			draw_line(Vector2(-12, -10), Vector2(12, -10), tint, 2)
		"hatch", "inscription", "altar":
			_draw_shrine(tint)


func _draw_chest() -> void:
	var tier := CHEST_TIERS.find(kind)
	var frame := mini(2, int(openness * 3.0))
	var area := Rect2(-32, -70, 64, 72)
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


func _draw_wall(tint: Color) -> void:
	var face := Rect2(-dimensions.x * 0.5, -dimensions.y, dimensions.x, dimensions.y)
	draw_rect(face, tint.darkened(0.6))
	for y in range(int(face.position.y) + 3, -1, 13):
		draw_rect(Rect2(face.position.x + 2, y, face.size.x - 4, 10), tint.darkened(0.44 + (absi(y) % 3) * 0.08))
		draw_line(Vector2(face.position.x + 3, y), Vector2(face.end.x - 3, y), tint.darkened(0.3), 1)
	var split := PackedVector2Array([Vector2(-3, face.position.y), Vector2(6, -dimensions.y * 0.71), Vector2(-4, -dimensions.y * 0.48),
		Vector2(4, -dimensions.y * 0.29), Vector2(1, -2)])
	draw_polyline(split, tint.darkened(0.86), 2)
	draw_line(Vector2(-4, -dimensions.y * 0.48), Vector2(-13, -dimensions.y * 0.31), tint.darkened(0.78), 1)


func _draw_shrine(tint: Color) -> void:
	var dark := tint.darkened(0.76)
	var edge := tint.darkened(0.43)
	var tall := 48.0 if kind == "hatch" else 34.0
	var half := 19.0 if kind == "hatch" else 15.0
	var outline := PackedVector2Array([Vector2(-half, -2), Vector2(-half, -tall + 14), Vector2(0, -tall),
		Vector2(half, -tall + 14), Vector2(half, -2)])
	draw_colored_polygon(outline, dark)
	outline.append(outline[0])
	draw_polyline(outline, edge, 3)
	draw_line(Vector2(-half - 4, -2), Vector2(half + 4, -2), tint, 2)
	if kind == "inscription":
		for y in [-20, -15, -10]:
			draw_line(Vector2(-8, y), Vector2(8 - absi(y) % 5, y), tint, 1)
	elif kind == "altar":
		draw_arc(Vector2(0, -20), 7, PI, TAU, 14, tint, 2, true)
		draw_line(Vector2(0, -25), Vector2(0, -10), tint, 2)
	elif openness > 0.5:
		draw_line(Vector2(-6, -10), Vector2(6, -10), tint, 1)
		draw_line(Vector2(0, -17), Vector2(0, -5), tint, 2)
