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
	else:
		var visual := Sprite2D.new()
		visual.texture = _spike
		visual.centered = false
		visual.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		visual.region_enabled = true
		visual.region_rect = Rect2(Vector2.ZERO, Vector2(_span, _spike.get_height()))
		visual.scale.y = SPIKE_HEIGHT / _spike.get_height()
		visual.position.y = -SPIKE_HEIGHT
		add_child(visual)
	_active = true

func _hit(body: Node2D) -> void:
	if not _active or not body.is_in_group("player") or body.dead or body.invuln > 0.0:
		return
	Sfx.play_at("traps/blood/active" if _kind == "~" else "traps/impact", body.global_position, 2, -5.0)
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
