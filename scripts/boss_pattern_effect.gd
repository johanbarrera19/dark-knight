extends Node2D

var mode := "mark"
var sigil_row := 0
var enemy: Node2D
var player: CharacterBody2D
var tint := Color("#e35762")
var speed := Vector2.ZERO
var arena := Vector2.ZERO
var damage := 16.0
var radius := 32.0
var warning := 0.55
var lifetime := 1.6
var age := 0.0
var hit := false
var ignited := false
var art_offset := Vector2.ZERO


func _ready() -> void:
	z_index = 5


func _physics_process(delta: float) -> void:
	if not is_instance_valid(enemy) or not enemy.active or not is_instance_valid(player) or player.dead:
		queue_free()
		return
	age += delta
	if mode in ["mark", "portals", "storm", "vault", "goldfall", "spires"]:
		if age >= warning and not ignited:
			ignited = true
			FX.spark(get_parent(), global_position - Vector2(0, 12), tint, 13)
			Sfx.play_at("cast", global_position, 2, -4.0)
		if ignited and not hit and age < warning + 0.18:
			var offset := player.global_position - global_position
			if absf(offset.x) < radius and offset.y <= 8 and offset.y > (-115.0 if mode in ["portals", "storm", "goldfall", "spires"] else -39.0):
				hit = true
				player.take_damage(damage, global_position, 0, false)
	else:
		if mode == "spirits" and age < 0.8:
			speed = speed.lerp(global_position.direction_to(player.global_position - Vector2(0, 32)) * 205, delta * 1.4)
		if mode == "venom":
			speed.y += delta * 70
		var next := global_position + speed * delta
		if mode == "wave":
			var feet := _surface_at(next + Vector2(0, 18))
			if feet == Vector2.INF:
				queue_free()
				return
			next.y = feet.y - 18
		var barrier := PhysicsRayQueryParameters2D.create(global_position, next, 1)
		var contact := get_world_2d().direct_space_state.intersect_ray(barrier)
		if not contact.is_empty():
			if mode == "venom" and contact.normal.y < -0.5:
				global_position = contact.position
				mode = "mark"
				art_offset = Vector2.ZERO
				radius = 21
				warning = 0.45
				age = 0
				return
			_burst(contact.position)
			queue_free()
			return
		var torso := player.global_position - Vector2(0, 35)
		var point := Geometry2D.get_closest_point_to_segment(torso, global_position, next)
		var offset := (torso - point).abs()
		if offset.x < radius + 13.0 and offset.y < radius + 22.0:
			player.take_damage(damage, global_position, 0, mode != "bolt")
			_burst(point)
			queue_free()
			return
		global_position = next
	if age >= lifetime or global_position.x < arena.x - 8 or global_position.x > arena.y + 8:
		queue_free()
	queue_redraw()


func _surface_at(feet: Vector2) -> Vector2:
	var ray := PhysicsRayQueryParameters2D.create(feet - Vector2(0, 31), feet + Vector2(0, 38), 1)
	var ground := get_world_2d().direct_space_state.intersect_ray(ray)
	return ground.get("position", Vector2.INF)


const SIGILS := preload("res://Assets/fx/infernal_invocations.png")
const FLIGHT := [
	preload("res://Assets/boses/acheron/projectile.png"),
	preload("res://Assets/boses/minos/projectile.png"),
	preload("res://Assets/boses/cerbero/projectile.png"),
	preload("res://Assets/boses/pluton/projectile.png")
]
const CONTACT := [
	preload("res://Assets/boses/acheron/impact.png"),
	preload("res://Assets/boses/minos/impact.png"),
	preload("res://Assets/boses/cerbero/impact.png"),
	preload("res://Assets/boses/pluton/impact.png")
]
const WISP := preload("res://Assets/fx/wisp_ribbon.png")
const EMBER := preload("res://Assets/fx/ember_ribbon.png")
const BOLT := preload("res://Assets/fx/bolt_ribbon.png")
const RELEASE := preload("res://Assets/boses/cast_releases.png")


func _release_row() -> int:
	if sigil_row == 2:
		return 3 if mode == "venom" else (4 if mode == "night" else 2)
	return 5 if sigil_row == 3 else sigil_row

func _burst(at: Vector2) -> void:
	var flash := Sprite2D.new()
	flash.texture = CONTACT[sigil_row]
	flash.hframes = 12
	flash.z_index = 6
	flash.scale = Vector2.ONE * 0.28
	get_parent().add_child(flash)
	flash.global_position = at
	var burst := flash.create_tween().set_parallel()
	burst.tween_property(flash,"frame",11,0.25)
	burst.tween_property(flash,"scale",Vector2.ONE*0.58,0.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	burst.tween_property(flash,"modulate:a",0.0,0.15).set_delay(0.12)
	burst.chain().tween_callback(flash.queue_free)
	FX.spark(get_parent(),at,tint,7)


func _draw() -> void:
	match mode:
		"mark", "portals", "storm", "vault", "goldfall", "spires":
			var frame := Rect2(int(age*26)%8*128,0,128,96)
			var appear := smoothstep(0, 0.10, age) * (1.0 - smoothstep(warning+0.21, lifetime, age))
			var pulse := (0.70 + 0.25 * sin(age * 13.0)) * appear
			var rune := Rect2(int(age*13)%4*128,sigil_row*128,128,128)
			draw_texture_rect_region(SIGILS,Rect2(-radius,-9,radius*2,16),rune,Color(1,1,1,pulse))
			if mode == "portals":
				draw_texture_rect_region(WISP,Rect2(-radius,-110,radius*2,110),frame,Color(tint,0.7*appear))
			if mode == "goldfall":
				var beat := clampf((age-warning+0.36)/0.36,0,1)
				for i in 4:
					var fall := clampf(beat-float(i)*0.085,0,1)
					draw_texture_rect_region(BOLT,Rect2(-19+i*10,-170+fall*148,14,32),frame,Color(tint,0.72*appear))
			if ignited and mode == "spires":
				var lift := smoothstep(0.0, 0.14, age-warning)
				var fade := 1.0-smoothstep(0.16, 0.45, age-warning)
				draw_texture_rect_region(EMBER,Rect2(-radius*1.25,-105*lift,radius*2.5,105*lift),frame,Color(tint,fade))
			elif ignited:
				var fade := clampf(1.0-(age-warning)*2.5,0,1)
				var height := 122.0 if mode in ["storm","portals"] else 58.0
				var row := 3 if mode in ["vault","goldfall"] else (0 if mode=="portals" else 1)
				var frame_index := clampi(int((age-warning)*13),0,3)
				draw_texture_rect_region(SIGILS,Rect2(-radius*1.4,-height,radius*2.8,height),Rect2(frame_index*128,row*128,128,128),Color(1,1,1,fade))
			if ignited:
				var surge := clampf((age-warning)/0.32,0,1)
				var extent := radius*(1.30+surge*0.50)
				draw_texture_rect_region(RELEASE,Rect2(-extent,-extent*1.1,extent*2,extent*1.5),
					Rect2(mini(15,int(surge*16))*128,_release_row()*96,128,96))
		"wave":
			var from_weapon := art_offset * (1.0-smoothstep(0.0,0.12,age))
			draw_set_transform(from_weapon,0,Vector2(signf(speed.x),1))
			var sheet_frame := int(age*24)%8*128
			var opacity := 1.0 - smoothstep(lifetime-0.2,lifetime,age)
			draw_texture_rect_region(RELEASE,Rect2(-45,-27,72,50),
				Rect2((int(age*34)%10+2)*128,_release_row()*96,128,96),Color(1,1,1,0.68*opacity))
			draw_texture_rect_region(EMBER,Rect2(-35,-21,60,35),Rect2(sheet_frame,0,128,96),Color(tint,opacity))
		_:
			var row := 0
			if sigil_row == 2:
				if mode == "venom":
					row = 1
				elif mode == "night":
					row = 2
			var from_weapon := art_offset * (1.0-smoothstep(0.0,0.12,age))
			draw_set_transform(from_weapon,speed.angle())
			var travel := int(age*27)%12
			var opacity := 1.0 - smoothstep(lifetime-0.2,lifetime,age)
			draw_texture_rect_region(FLIGHT[sigil_row],Rect2(-53,-18,64,36),
				Rect2(posmod(travel-3,12)*128,row*128,128,128),Color(1,1,1,0.38*opacity))
			draw_texture_rect_region(FLIGHT[sigil_row],Rect2(-33,-24,66,48),Rect2(travel*128,row*128,128,128),Color(1,1,1,opacity))
