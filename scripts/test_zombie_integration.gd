extends Node

func _ready() -> void:
	print("==================================================")
	print("   TESTING ZOMBIE INTEGRATION & ANIMATIONS")
	print("==================================================")
	
	var levels := GameState.LEVEL_SCENES
	
	var total_enemies_tested := 0
	var required_anims := ["idle", "walk", "run", "jump", "attack", "hurt", "death", "defend"]
	
	for lvl_path in levels:
		var scene: PackedScene = load(lvl_path)
		assert(scene != null, "Failed to load " + lvl_path)
		var lvl: Node = scene.instantiate()
		add_child(lvl)
		
		var entities: Node = lvl.get_node_or_null("Entities")
		assert(entities != null, "Entities not found in " + lvl_path)
		
		print("\n--- Inspecting ", lvl_path.get_file(), " ---")
		for child in entities.get_children():
			if not child.is_in_group("enemies"):
				continue
				
			total_enemies_tested += 1
			var is_boss: bool = child.is_in_group("boss")
			var sprite: Node = child.get_node_or_null("Sprite")
			assert(sprite != null, child.name + " missing Sprite node")
			assert(sprite is AnimatedSprite2D, child.name + " Sprite is not AnimatedSprite2D! Got: " + sprite.get_class())
			
			var asp := sprite as AnimatedSprite2D
			assert(asp.sprite_frames != null, child.name + " AnimatedSprite2D has null sprite_frames")
			
			var anim_names := asp.sprite_frames.get_animation_names()
			var expected := ["idle", "intro", "hurt", "death"] if is_boss else required_anims
			for req in expected:
				assert(asp.sprite_frames.has_animation(req), child.name + " missing required animation: " + req)
				assert(asp.sprite_frames.get_frame_count(req) > 0, child.name + " anim " + req + " has 0 frames")
				
			var body: CollisionShape2D = child.get("_body") if is_boss else child.get_node_or_null("Body")
			assert(body != null, child.name + " missing CollisionShape2D Body")
			assert(body.shape != null, child.name + " Body has null shape")
			
			var tongue: AnimatedSprite2D = child.get_node_or_null("Tongue")
			var enemy_type: int = int(child.get("enemy_type")) if not is_boss else -1
			
			if not is_boss:
				var data: Dictionary = child.get("data")
				var has_tongue: bool = bool(data.get("has_tongue", false))
				if has_tongue:
					assert(tongue != null, child.name + " is Experimental Zombie but missing Tongue node")
					assert(tongue.visible, child.name + " Tongue node should be visible")
					assert(tongue.sprite_frames != null, child.name + " Tongue has null sprite_frames")
					assert(tongue.sprite_frames.has_animation("idle"), child.name + " Tongue missing idle anim")
					assert(tongue.sprite_frames.has_animation("attack"), child.name + " Tongue missing attack anim")
				print("  ✓ %s [%s] Type=%d HP=%.0f AnimatedSprite2D OK (%d anims)%s" % [
					child.name, data.get("name", "Unknown"), enemy_type, child.hp,
					anim_names.size(), " (Tongue active)" if has_tongue else ""
				])
			else:
				print("  ✓ %s [%s] Boss AnimatedSprite2D OK (%d anims)" % [
					child.name, child.profile.name, anim_names.size()
				])
		
		lvl.queue_free()
	
	print("\n--- Testing Enemy State Transitions & Animation Changes ---")
	var enemy_scene: PackedScene = load("res://Scenes/Enemies/Enemy.tscn")
	assert(enemy_scene != null, "Failed to load Enemy.tscn")
	
	for etype in 5:
		var enemy: CharacterBody2D = enemy_scene.instantiate()
		enemy.set("enemy_type", etype)
		add_child(enemy)
		
		var asp := enemy.get_node("Sprite") as AnimatedSprite2D
		var tongue: AnimatedSprite2D = enemy.get_node_or_null("Tongue")
		
		# Test patrol -> walk
		enemy.set("state", "patrol")
		enemy.call("_animate")
		assert(asp.animation == "walk", "Enemy type %d patrol should play walk, got %s" % [etype, asp.animation])
		
		# Test chase -> run
		enemy.set("state", "chase")
		enemy.velocity.x = 100.0
		enemy.call("_animate")
		assert(asp.animation == "run", "Enemy type %d chase should play run, got %s" % [etype, asp.animation])
		
		# Test jump (in air)
		enemy.set("state", "patrol")
		enemy.velocity.y = -200.0
		enemy.call("_animate")
		assert(asp.animation == "jump", "Enemy type %d airborne should play jump, got %s" % [etype, asp.animation])
		
		# Test guard -> defend
		enemy.set("state", "guard")
		enemy.call("_animate")
		assert(asp.animation == "defend", "Enemy type %d guard should play defend, got %s" % [etype, asp.animation])
		
		# Test attack -> attack
		enemy.set("state", "attack")
		enemy.call("_animate")
		assert(asp.animation == "attack", "Enemy type %d attack should play attack, got %s" % [etype, asp.animation])
		if etype == 2 and tongue != null:
			assert(tongue.animation == "attack", "Experimental Zombie tongue should play attack during attack, got %s" % tongue.animation)
		
		# Test hurt
		enemy.set("state", "patrol")
		enemy.set("hurt_timer", 0.2)
		enemy.call("_animate")
		assert(asp.animation == "hurt", "Enemy type %d hurt should play hurt, got %s" % [etype, asp.animation])
		
		# Test death
		enemy.set("dead", true)
		enemy.call("_animate")
		assert(asp.animation == "death", "Enemy type %d dead should play death, got %s" % [etype, asp.animation])
		
		var type_name: String = enemy.data.get("name", "Unknown")
		print("  ✓ Variant %d (%s): walk, run, jump, defend, attack, hurt, death all verified!" % [etype, type_name])
		enemy.queue_free()

	print("\n--- Testing Boss State Transitions & Animation Changes ---")
	var boss_scene: PackedScene = load("res://Scenes/Boss/Boss.tscn")
	var boss: CharacterBody2D = boss_scene.instantiate()
	add_child(boss)
	var boss_asp := boss.get_node("Sprite") as AnimatedSprite2D
	
	boss.state = "idle"
	boss._update_anim()
	assert(boss_asp.animation == "idle", "Boss idle should play idle, got " + boss_asp.animation)
	for action in ["attack_windup", "attack_active", "fireball_windup", "fireball_cast"]:
		boss.state = action
		boss._update_anim()
		var clip: String = "attack_slash" if action == "attack_active" else action
		assert(boss_asp.animation == clip, "Unexpected Caballero animation " + boss_asp.animation)

	print("  ✓ Caballero Carmesí: idle, sword and fireball animations verified")
	boss.queue_free()

	print("\n==================================================")
	print(" ALL %d ENEMIES & ANIMATIONS VERIFIED SUCCESSFULLY!" % total_enemies_tested)
	print("==================================================")
	get_tree().quit(0)
