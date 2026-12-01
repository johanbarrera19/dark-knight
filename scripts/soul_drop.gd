extends Node2D

const ENERGY_ART := preload("res://Assets/fx/hero_invocations.png")

var source := ""
var value := 0
var age := 0.0
var origin: Vector2
var _hero: Node2D

func _ready() -> void:
	z_index = 5
	origin = position
	_hero = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if GameState.exploration_flags.has(source):
		queue_free()
		return
	age += delta
	var drift := Vector2(sin(age*3)*5,-sin(minf(1,age*4)*PI*0.5)*17)
	position = origin + drift
	if is_instance_valid(_hero) and not _hero.dead and age > 0.25:
		var target := _hero.global_position - Vector2(0,38)
		if global_position.distance_to(target) < 85 and GameState.claim_discovery(source,value):
			_hero.skill_energy.restore(13)
			FX.soul_trail(get_parent(),global_position,target,Color.WHITE)
			Sfx.play_at("ui/souls",target,3)
			queue_free()
			return
	queue_redraw()

func _draw() -> void:
	var frame := int(age*13)%8
	draw_texture_rect_region(FX.SOUL_ART,Rect2(-18,-22,36,36),Rect2(frame*48,0,48,48))
	var echo := Vector2(13+sin(age*4)*4,-15+cos(age*4)*6)
	draw_texture_rect_region(ENERGY_ART,Rect2(echo,Vector2(20,17)),Rect2(frame*96,2*80,96,80))
