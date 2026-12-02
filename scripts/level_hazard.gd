extends Area2D

const LIQUID := preload("res://Assets/world/props/channel.gdshader")

var _spike: Texture2D
var _kind := ""
var _span := 0.0
var _damage := 0.0
const SPIKE_HEIGHT := 46.0
var _active := false


func configure(kind: String, span: float, damage: float, spike: Texture2D) -> void:
	_kind = kind
	_spike = spike
	_span = span
	_damage = damage


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(_span - 8.0, SPIKE_HEIGHT if _kind == "^" else 25.0)
	shape.shape = box
	shape.position = Vector2(_span * 0.5, -SPIKE_HEIGHT * 0.5 if _kind == "^" else -10.0)
	add_child(shape)
	body_entered.connect(_hit)
	if _kind == "~":
		_build_pool()
		var water := Node2D.new()
		water.position.x = _span * .5
		Sfx.tag_emitter(water, "water")
		add_child(water)
	else:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_active = true


func _draw() -> void:
	if _kind != "^" or _spike == null:
		return
	var count := maxi(1, ceili((_span - 8.0) / 32.0))
	var width := (_span - 8.0) / count
	for i in range(count):
		draw_texture_rect_region(_spike, Rect2(4.0 + i * width, -SPIKE_HEIGHT, width, SPIKE_HEIGHT),
			Rect2(128, 64, 32, 58))

func _hit(body: Node2D) -> void:
	if not _active or not body.is_in_group("player") or body.dead or body.invuln > 0.0:
		return
	if _kind == "~":
		Sfx.hero("steps/water/run", body.global_position, 2, -2.0)
	else:
		Sfx.play_at("traps/spikes/impact", body.global_position, 2, -5.0)
	body.take_damage(_damage, global_position + Vector2(_span * 0.5, 18.0), 0.0, _kind != "~")
	if not body.dead:
		body.velocity.y = -360.0 if _kind != "~" else -290.0


func _build_pool() -> void:
	var liquid := ColorRect.new()
	liquid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	liquid.position.y = -23.0
	liquid.size = Vector2(_span, 50)
	var material := ShaderMaterial.new()
	material.shader = LIQUID
	material.set_shader_parameter("span", _span)
	liquid.material = material
	add_child(liquid)

func suspend_for_boss(suspended: bool) -> void:
	set_deferred("monitoring", not suspended)
	visible = not suspended
	_active = not suspended
