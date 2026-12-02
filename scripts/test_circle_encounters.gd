extends Node

func _interact(exploration: Node2D) -> void:
	var event := InputEventAction.new()
	event.action = "explore_interact"
	event.pressed = true
	exploration._unhandled_input(event)

func _ready() -> void:
	if GameState.has_save:
		push_error("Esta prueba necesita un directorio de datos vacío.")
		get_tree().quit(1)
		return
	var flags := OS.get_cmdline_user_args()
	if "--simulate-handheld" in flags:
		GameState.handheld = true
	if "--verify-casts-and-stacks" in flags:
		call_deferred("_verify_casts_and_stacks")
	elif "--verify-training" in flags:
		call_deferred("_verify_training")
	elif "--sample-boss-art" in flags:
		call_deferred("_sample_boss_art")
	else:
		call_deferred("_scan_districts" if "--scan-districts" in flags else "_run")


func _verify_training() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	var rules := GameState.ECONOMY
	assert(rules.weapon_costs.size() == 7 and rules.armor_costs.size() == 7)
	var previous_health := 0.0
	var guardians := preload("res://scripts/circle_boss_data.gd").CIRCLES
	for circle in rules.CIRCLE_RANKS.size():
		assert(rules.rank_limit(circle) == mini(circle + 1, 7))
		assert(rules.equipment_limit(circle) == mini((circle + 1) * 2, 7))
		if circle < guardians.size():
			var boss: Dictionary = guardians[circle]
			assert(boss.health > previous_health)
			assert(30.0 * 1.33 * rules.damage_multiplier(rules.equipment_limit(circle)) / boss.health < 0.07)
			assert(30.0 * 1.86 * 1.22 * rules.damage_multiplier(rules.equipment_limit(circle)) / boss.health < 0.12)
			previous_health = boss.health
	for rank in range(1, 7):
		assert(rules.weapon_costs[rank] > rules.weapon_costs[rank - 1])
		assert(rules.damage_multiplier(rank) > rules.damage_multiplier(rank - 1))
		assert(rules.armor_costs[rank] > rules.armor_costs[rank - 1])
		assert(rules.reduction(rank + 1) > rules.reduction(rank))
	for hero in [GameState.KNIGHT, GameState.KAEL]:
		for skill: Dictionary in GameState.SKILLS.for_hero(hero).values():
			assert(skill.costs.size() == 7)
			for rank in range(1, 8):
				assert(GameState.SKILLS.at_rank(skill, rank).damage > GameState.SKILLS.at_rank(skill, rank - 1).damage)
				assert(GameState.SKILLS.at_rank(skill, rank).poses == skill.poses)

	var stock := PackedInt64Array([0, 0, 0])
	for hero in [GameState.KAEL, GameState.KNIGHT]:
		GameState.selected_character = hero
		var training_skill := "shadow_cut" if hero == GameState.KAEL else "soul_cut"
		GameState._starting_visit = true
		GameState.begin_level(0)
		if hero == GameState.KAEL:
			assert(GameState.skill_slots().has(training_skill))
		for circle in 4:
			if circle > 0:
				GameState.begin_level(circle)
			var entry_weapon := circle * 2
			var entry_armor := mini(entry_weapon, 5)
			assert(GameState.upgrade_rank() == entry_weapon and GameState.armor_rank == entry_armor)
			assert(GameState.skill_rank(training_skill) == circle and GameState.potions == stock)
			assert(GameState.claim_discovery("%d:training_test" % circle, 16000))
			var altar := "%d:test:altar" % circle
			assert(GameState.activate_checkpoint(altar, 0, Vector2.ZERO))
			if hero == GameState.KAEL and circle == 3:
				for id in 3:
					for count in 5 - id:
						assert(GameState.purchase_potion(id))
				GameState.select_potion(2)
				stock = PackedInt64Array([5, 4, 3])
				assert(GameState.potions == stock)
			var cap := rules.equipment_limit(circle)
			var armor_target := 5 if circle == 2 else cap
			while GameState.upgrade_rank() < cap:
				var weapon := GameState.weapon_quote()
				assert(GameState.upgrade_weapon(altar, -1, weapon.rank, weapon.cost))
			while GameState.armor_rank < armor_target:
				var armor := GameState.armor_quote()
				assert(GameState.upgrade_armor(altar, armor.rank, armor.cost))
			var skill := GameState.skill_quote(training_skill)
			assert(GameState.upgrade_skill(altar, training_skill, skill.rank, skill.cost))
			assert(GameState.upgrade_cost() == 0 and not GameState.upgrade_weapon(altar))
			assert(GameState.skill_quote(training_skill).cost == 0)
			if armor_target == cap:
				assert(GameState.armor_cost() == 0 and not GameState.upgrade_armor(altar))
			GameState.apply_damage(1000)
			GameState.weapon_upgrades.clear()
			GameState.armor_rank = 0
			GameState.skill_upgrades.clear()
			GameState.potions.fill(0)
			GameState.load_all()
			assert(GameState.upgrade_rank() == cap and GameState.armor_rank == armor_target)
			assert(GameState.skill_rank(training_skill) == circle + 1 and GameState.potions == stock)
			GameState._prepare_retry()
			assert(GameState.upgrade_rank() == cap and GameState.armor_rank == armor_target)
			assert(GameState.potions == stock)
			GameState.encounter = GameState.Encounter.CHECKPOINT
			GameState.exploration_flags["%d:route:arena_access" % circle] = true
			assert(GameState.defeat_guardian("%d:boss:circle" % circle, 50))
			assert(not GameState.defeat_guardian("%d:boss:circle" % circle, 50))

		var later_entries := GameState._circle_entries.duplicate(true)
		GameState._starting_visit = true
		GameState.begin_level(0)
		assert(GameState.upgrade_rank() == 0 and GameState.armor_rank == 0)
		assert(GameState.skill_rank(training_skill) == 0 and GameState.potions == stock)
		if hero == GameState.KAEL:
			assert(GameState.selected_potion == 2)
			GameState.health = 20
			assert(GameState.drink_potion(0))
			stock = PackedInt64Array([4, 4, 3])
			assert(GameState.activate_checkpoint("0:test:potion", 0, Vector2.ZERO))
			GameState._prepare_retry()
			GameState.load_all()
			assert(GameState.potions == stock)
		GameState.encounter = GameState.Encounter.CHECKPOINT
		GameState.exploration_flags["0:route:arena_access"] = true
		assert(GameState.defeat_guardian("0:boss:circle", 50))
		assert(GameState._circle_entries == later_entries)
		GameState._starting_visit = true
		GameState.begin_level(3)
		assert(GameState.upgrade_rank() == 6 and GameState.armor_rank == 5)
		assert(GameState.skill_rank(training_skill) == 3 and GameState.potions == stock)
		GameState.load_all()
		assert(GameState.upgrade_rank() == 6 and GameState.armor_rank == 5 and GameState.potions == stock)
	# Version 1 stored only the active rank, without per-circle armor history.
	var legacy := ConfigFile.new()
	assert(legacy.load(GameState.SAVE_PATH) == OK)
	legacy.set_value("training", "version", 1)
	for key in ["entries", "clears"]:
		var snapshots: Dictionary = legacy.get_value("training", key)
		for entry in snapshots.values():
			entry.erase("armor")
		legacy.set_value("training", key, snapshots)
	var rest: Dictionary = legacy.get_value("training", "rest")
	rest.erase("armor")
	legacy.set_value("training", "rest", rest)
	assert(legacy.save(GameState.SAVE_PATH) == OK)
	GameState.load_all()
	assert(GameState.armor_rank == 5 and GameState.potions == stock)
	GameState._prepare_retry()
	assert(GameState.armor_rank == 5 and GameState.potions == stock)
	GameState._starting_visit = true
	GameState.begin_level(0)
	assert(GameState.armor_rank == 0 and GameState.upgrade_rank() == 0 and GameState.potions == stock)
	print("PASS seven ranks, nine circle gates, armor and weapon snapshots, both heroes and global potion stock")
	await _shutdown()


func _verify_casts_and_stacks() -> void:
	var tree := get_tree()
	process_mode = Node.PROCESS_MODE_ALWAYS
	tree.current_scene = null
	var data := preload("res://scripts/circle_boss_data.gd")
	var guardian := preload("res://scripts/circle_boss.gd")
	var actor := preload("res://Scenes/Player/Kael.tscn").instantiate() as CharacterBody2D
	add_child(actor)
	actor.set_physics_process(false)
	actor.position = Vector2(-550, 0)
	var world := Node2D.new()
	add_child(world)
	var floor_body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var ground := RectangleShape2D.new()
	ground.size = Vector2(1600, 80)
	collision.shape = ground
	floor_body.position.y = 40
	floor_body.add_child(collision)
	add_child(floor_body)
	var attacks := 0
	await tree.physics_frame
	for profile: Dictionary in data.CIRCLES:
		var boss := guardian.new()
		boss.profile = profile
		boss.arena = Vector2(-600, 600)
		world.add_child(boss)
		boss.set_physics_process(false)
		boss.player = actor
		boss.active = true
		var contacts: Dictionary = boss._cast_frames.get_meta("contact")
		for key: String in contacts:
			var attack: Array = data.ATTACKS.get(key, ["Test", "invocation", "summon", 0, 420, 0.92, 0.52, 0.88, 0, 0])
			var count := 0
			for part in ["windup", "active", "recover"]:
				var clip := StringName(key + "_" + part)
				var frames := boss._cast_frames.get_frame_count(clip)
				for i in frames:
					var texture := boss._cast_frames.get_frame_texture(clip, i)
					assert(texture.get_size() == Vector2(320, 182))
					var emitters: PackedVector2Array = texture.get_meta("emission")
					assert(emitters.size() == (3 if profile.audio == "cerberus" else 1))
				count += frames
			assert(count >= 16 and count <= 32)
			boss._attack = attack
			boss._attack_type = attack[2]
			boss._cast_key = key
			boss.facing = 1
			boss.sprite.flip_h = false
			boss._enter(boss.State.WINDUP, attack[5], "charge")
			boss._clock = float(attack[5])*0.77
			boss._update_cast_pose()
			assert(boss.sprite.animation == StringName(key+"_windup") and boss.sprite.frame > 0)
			assert(not boss._cast_started and world.get_child_count() == 1)
			boss._start_attack()
			assert(is_equal_approx(boss._duration, attack[6]))
			assert(boss.sprite.animation == StringName(key+"_active") and not boss._cast_started)
			var times := boss._scheduled_hits.duplicate()
			if times.is_empty():
				assert(key == "pack")
				boss._impact()
			else:
				for index in times.size():
					await tree.physics_frame
					boss._clock = times[index]
					boss._update_attack(0.0)
					assert(boss._cast_started and boss._cast_contact_index == index + 1)
					assert(boss.sprite.frame == boss._cast_contacts[index])
					assert(boss._emitter_world().is_finite())
			for child in world.get_children():
				if child != boss:
					child.free()
			boss._enter(boss.State.RECOVER, attack[7], "recover")
			assert(boss.sprite.animation == StringName(key+"_recover"))
			boss._enter(boss.State.IDLE, 0.12, "idle")
			assert(boss.sprite.sprite_frames == boss._base_frames)
			attacks += 1
		boss.free()
	actor.free()
	world.free()
	floor_body.free()
	print("PASS %d guardian casting sequences and scheduled contacts" % attacks)

	GameState.souls = 4000
	GameState.activate_checkpoint("0:test:altar", 0, Vector2.ZERO)
	for id in GameState.POTIONS.ITEMS.size():
		for i in [7, 6, 5][id]:
			assert(GameState.purchase_potion(id))
	assert(GameState.potions == PackedInt64Array([7, 6, 5]))
	GameState.health = 35.0
	assert(GameState.drink_potion(0))
	assert(not GameState.drink_potion(0))
	var remaining := PackedInt64Array([6, 6, 5])
	assert(GameState.potions == remaining)
	GameState.apply_damage(1000)
	GameState.potions.fill(0)
	GameState.load_all()
	assert(GameState.health <= 0 and GameState.potions == remaining)
	await GameState.continue_game()
	assert(GameState.health == GameState.MAX_HEALTH and GameState.potions == remaining)
	var hud: CanvasLayer = tree.current_scene.get_node("GameUI")
	for id in remaining.size():
		assert(hud._shared_hud._potion_count(id) == str(remaining[id]))
		assert(hud._shared_hud._potions[id] != null)
	# Legacy saves use PackedInt32Array. New stacks retain values above the old limits.
	var legacy := ConfigFile.new()
	assert(legacy.load(GameState.SAVE_PATH) == OK)
	legacy.set_value("consumables", "stock", PackedInt32Array([0, 8, 4]))
	assert(legacy.save(GameState.SAVE_PATH) == OK)
	GameState.load_all()
	assert(GameState.potions == PackedInt64Array([0, 8, 4]) and not GameState.can_drink(0))
	assert(hud._shared_hud._potion_count(0) == "0" and hud._shared_hud._potion_tint(0).a < 1.0)
	print("PASS repeat purchases, one-unit consumption, cooldown, death, Continue, legacy stock and HUD")
	await _shutdown()

# Keep this driver alive while the game changes scenes through its normal UI.
func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var flags := OS.get_cmdline_user_args()
	var tree := get_tree()
	tree.current_scene = null
	var previous_settings := ConfigFile.new()
	previous_settings.set_value("settings","touch_mode",2)
	previous_settings.set_value("settings","touch_controls",false)
	assert(previous_settings.save(GameState.SAVE_PATH) == OK)
	GameState.load_all()
	assert(GameState.selected_character == GameState.KAEL)
	await GameState.go_to_menu()
	if "--capture-encounters" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://main_menu.png")
	var capture_enabled := "--capture-encounters" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	for visit in range(4 if "--smoke-fast" in flags else 8):
		var idx := visit % 4
		var repeat_visit := visit >= 4
		var menu := tree.current_scene
		menu.find_child("PlayButton",true,false).pressed.emit()
		await _until(func(): return is_instance_valid(GameState._map), "open circle map")
		var atlas = GameState._map
		var prior_stock := GameState.potions.duplicate()
		assert(atlas.selectable)
		atlas.find_child("Circle%d" % (idx + 1), true, false).pressed.emit()
		atlas.find_child("EnterSelectedCircle", true, false).pressed.emit()
		await _until(func(): return is_instance_valid(menu._character_select), "character menu")
		var cael_button := menu._character_select.find_child("SelectKael",true,false) as Button
		var rael_button := menu._character_select.find_child("SelectKnight",true,false) as Button
		assert(cael_button.has_focus() and cael_button.get_parent().get_index() < rael_button.get_parent().get_index())
		if visit == 0 and capture_enabled:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://character_order.png")
		var fighter := rael_button if (idx + (1 if "--alternate-hero" in flags else 0)) % 2 == 0 else cael_button
		fighter.pressed.emit()
		await _until(func(): return not GameState.transitioning and tree.current_scene.scene_file_path == GameState.LEVEL_SCENES[idx], "enter level", 42.0)
		var level = tree.current_scene
		var actor = level.player
		actor.invuln = 90.0
		var route = level.expansion
		assert(route.zones.size() == 2, "The exterior and two districts must be the three route phases")
		assert(level.boss != null and not level.boss.active)
		assert(not level.boss.is_physics_processing())
		if GameState.handheld:
			assert(level.boss.sprite.sprite_frames == null)
		for altar_marker in level.exploration._altars:
			assert(altar_marker.z_index < actor.z_index)
		var hud = level.get_node("GameUI")
		var pad = _touch_pad(hud)
		await _until(func(): return pad.is_visible_in_tree(), "touch pad appears after transition")
		assert(GameState.souls == 0 and GameState.potions == prior_stock)
		if repeat_visit and idx == 0:
			assert(GameState.upgrade_rank(2) == 0)
			assert(GameState.claim_discovery("0:replay_probe",40))
			assert(GameState.souls == 40 and not GameState.claim_discovery("0:replay_probe",40))
			assert(GameState.save_at_sanctuary("0:explore:altar") and GameState.souls == 40)
			assert(GameState.rest_souls == 40)
			assert(not route.zones[1]._gate.opened)
		elif not repeat_visit and idx == 0:
			assert(GameState.claim_discovery("0:replay_probe",40))
			assert(GameState.save_at_sanctuary("0:explore:altar") and GameState.souls == 40)
			assert(GameState.rest_souls == 40)
			assert(GameState.claim_discovery("0:forge_probe",35))
			assert(GameState.rest_souls == 40 and GameState.souls == 75)
			assert(GameState.upgrade_weapon("0:explore:altar",2,0,75))
			assert(GameState.souls == 0 and GameState.rest_souls == 0 and GameState.upgrade_rank() == 1 and GameState.weapon_index == 0)
		for target in level.exploration._targets:
			if target.node.get("kind") == "hatch":
				assert(target.node.z_index == level.exploration.PORTAL_Z and not target.node.z_as_relative)
		assert(not level.exit_area.position.is_equal_approx(level.exploration._midpoint_altar))
		if idx == 0 and not repeat_visit and "--smoke-fast" not in OS.get_cmdline_user_args():
			if "--capture-encounters" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://controls_on_start.png")
			await _check_touch(level)
			_check_mechanisms(level)
		if idx < 2 and not repeat_visit and "--smoke-fast" not in OS.get_cmdline_user_args():
			await _check_hero_controls(actor,pad)
		assert(not level.boss.active and GameState.encounter == GameState.Encounter.TRAIL)
		GameState.advance_level(idx + 1)
		assert(not GameState.transitioning)
		# Place the actor just upstream of each crossing. Physics and player input
		# must operate both portals and start the encounter, including on a replay.
		if not repeat_visit and capture_enabled:
			for sample in range(5):
				actor.position = route._base_foot(lerpf(110.0, route.entry.x - 200.0, sample / 4.0)) - Vector2(0, 3)
				await _capture_view(actor, "exterior_%d_%d" % [idx,sample])
		if repeat_visit and idx == 2:
			var before: int = level.remaining[-1]
			for foe in level.entities.get_children():
				if foe.has_signal("died") and not foe.is_in_group("boss") and not foe.dead:
					foe.take_damage(100000, foe.position)
					break
			assert(level.remaining[-1] == before - 1)
			actor.invuln = 0.0
			var previous: int = level.get_instance_id()
			actor.take_damage(5000, actor.position + Vector2.RIGHT)
			await _until(func(): return hud.gameover_panel.visible, "defeat before retrying unfinished section")
			hud.retry_button.pressed.emit()
			await _until(func(): return not GameState.transitioning and tree.current_scene.get_instance_id() != previous, "reload of unfinished section", 18.0)
			level = tree.current_scene
			actor = level.player
			actor.invuln = 90.0
			route = level.expansion
			hud = level.get_node("GameUI")
			pad = _touch_pad(hud)
			assert(level.remaining[-1] == before and not route.inside)
			print("PASS unfinished section restored after death")
		assert(not GameState.defeat_guardian("%d:boss:circle" % idx, 1))
		route._enter(0, route.zones[0].start)
		level._begin_arena()
		assert(not route.inside and not level.boss.active and not GameState.transitioning)
		await _clear_exterior(level)
		actor.position = route.entry - Vector2(58,3)
		route.tick(0.016)
		assert(not GameState.transitioning)
		Input.action_press("move_right")
		await _until(func(): return route.inside and not GameState.transitioning, "first district")
		Input.action_release("move_right")
		assert(GameState.checkpoint_section == 0)
		if idx == 0 and GameState.selected_character == GameState.KAEL:
			Input.action_press("block")
			await _until(func(): return actor.sprite.animation == &"guard_hold", "Cael holds the raised blade")
			actor.invuln = 0
			var health_before_guard: float = GameState.health
			actor.take_damage(20, actor.global_position + Vector2(actor.facing * 20, 0))
			assert(actor.sprite.animation == &"guard_impact")
			assert(is_equal_approx(health_before_guard - GameState.health, 3.0))
			await _until(func(): return actor.sprite.animation == &"guard_hold", "Cael returns to guard after impact")
			Input.action_release("block")
			await _until(func(): return actor.sprite.animation == &"guard_recovery", "Cael lowers the blade")
			await _until(func(): return actor.state == "normal", "Cael finishes guard recovery")
			print("PASS Cael guard entry, hold, impact, recovery")
		if not repeat_visit:
			var banked := GameState.rest_souls
			var remaining_at_entry: int = level.remaining[0]
			var first_spawn: Array = route.zones[0].spec.foes[0]
			actor.position = route.zones[0].foot(first_spawn[0], first_spawn[2] if first_spawn.size() > 2 else -1) - Vector2(0,2)
			route.zones[0].tick(actor, 0.1)
			var first_enemy = route.zones[0]._foes[0]
			var source := str(first_enemy.get_meta("soul_source"))
			first_enemy.take_damage(100000, actor.position)
			assert(GameState.claim_discovery(source, 17))
			actor.invuln = 0.0
			var old_scene := level.get_instance_id()
			actor.take_damage(5000, actor.position + Vector2.RIGHT)
			await _until(func(): return hud.gameover_panel.visible, "defeat at second-phase checkpoint")
			hud.retry_button.pressed.emit()
			await _until(func(): return not GameState.transitioning and tree.current_scene.get_instance_id() != old_scene, "second-phase checkpoint reload", 18.0)
			level = tree.current_scene
			actor = level.player
			actor.invuln = 90.0
			route = level.expansion
			assert(route.inside and route.current == 0 and GameState.souls == banked)
			assert(level.remaining[-1] == 0 and level.remaining[0] == remaining_at_entry)
			assert(not GameState.exploration_flags.has(source))
			hud = level.get_node("GameUI")
			pad = _touch_pad(hud)
			await _until(func(): return pad.is_visible_in_tree(), "touch pad returns after checkpoint")
			assert(route.current == 0)
		if not repeat_visit and "--capture-encounters" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
			await _capture_joins(route, actor, idx)
		for section in route.zones.size():
			var district: Node2D = route.zones[section]
			assert(route.current == section and level.remaining[section] > 0)
			route._finish()
			assert(not level._arena_access and not GameState.transitioning)
			if section + 1 < route.zones.size():
				actor.position = route.main_portals[section].marker.position - Vector2(0, 3)
				await tree.physics_frame
				await tree.physics_frame
				assert(route.current == section and not GameState.transitioning)
			for slot in district.spec.foes.size():
				if district._foe_finished(slot):
					continue
				var spawn: Array = district.spec.foes[slot]
				actor.position = district.foot(spawn[0], spawn[2] if spawn.size() > 2 else -1) - Vector2(0,2)
				district.tick(actor, 0.1)
				var foe = district._foes[slot]
				foe.take_damage(100000, actor.position)
				assert(district._foe_finished(slot))
			assert(level.remaining[section] == 0)
			if district.spec.has("task"):
				await _open_passage(district, actor, level.exploration)
			if section + 1 < route.zones.size():
				var phase_start_ms := Time.get_ticks_msec()
				actor.position = route.main_portals[section].marker.position - Vector2(70, 3)
				route.tick(0.016)
				assert(not GameState.transitioning)
				Input.action_press("move_right")
				await _until(func(): return route.current == section+1 and not GameState.transitioning, "next district")
				Input.action_release("move_right")
				print("PASS phase transition %d ms circle %d hero %s" % [Time.get_ticks_msec()-phase_start_ms, idx+1, GameState.selected_character])
				assert(GameState.checkpoint_section == section+1)
				route.tick(0.1)
		actor.position = route.zones.back().foot(float(route.zones.back().spec.floor.back()[0])-2.1) - Vector2(0,3)
		await _until(func(): return level.boss.active and not route.inside and not GameState.transitioning, "automatic boss portal")
		if repeat_visit and idx == 0:
			assert(GameState.claim_discovery("0:unsecured_test",120))
			assert(GameState.purchase_potion(0))
			var purchased_stock := GameState.potions.duplicate()
			assert(purchased_stock[0] == prior_stock[0] + 1)
			var saved_wallet := GameState.souls
			# Resume a saved arena, then die and use the real retry button.
			# Both returns must place the actor within walking distance of the boss.
			for retry in [false, true]:
				var previous_id: int = level.get_instance_id()
				if retry:
					actor.invuln = 0.0
					actor.take_damage(5000, actor.position + Vector2.RIGHT)
					await _until(func(): return hud.gameover_panel.visible, "death screen")
					assert(not pad._can_interact())
					assert(not GameState.claim_discovery("0:late_reward_probe", 5) and GameState.souls == 0)
					assert(GameState.potions == purchased_stock)
					var snapshot := ConfigFile.new()
					assert(snapshot.load(GameState.SAVE_PATH) == OK)
					assert(snapshot.get_value("consumables","stock") == purchased_stock)
					hud.retry_button.pressed.emit()
				else:
					await GameState.go_to_menu()
					GameState.load_all()
					tree.current_scene.find_child("ContinueButton", true, false).pressed.emit()
				await _until(func(): return not GameState.transitioning and tree.current_scene.scene_file_path == GameState.LEVEL_SCENES[idx] and tree.current_scene.get_instance_id() != previous_id, "checkpoint reload", 18.0)
				level = tree.current_scene
				actor = level.player
				hud = level.get_node("GameUI")
				pad = _touch_pad(hud)
				await _until(func(): return pad.is_visible_in_tree(), "touch pad returns after Continue")
				assert(GameState.encounter == GameState.Encounter.CHECKPOINT)
				assert(GameState.souls == (0 if retry else saved_wallet))
				assert(GameState.potions == purchased_stock)
				assert(GameState.upgrade_rank(2) == 0)
				actor.invuln = 90.0
				Input.action_press("move_right")
				await _until(func(): return level.boss.active, "enter the boss portal after checkpoint reload")
				Input.action_release("move_right")
			print("PASS Continue, death and touch controls on retry")
		var boss = level.boss
		assert(boss.is_visible_in_tree() and hud.boss_panel.visible)
		assert(boss.collision_layer != 0 and boss.sprite.sprite_frames.get_frame_count("idle") >= 2)
		assert(GameState.encounter == GameState.Encounter.CHECKPOINT)
		var room: Node2D = level.guardian_arena
		assert(room.span.size.x >= get_viewport().get_visible_rect().size.x*2.35)
		var start_x: float = boss.position.x
		actor.position.x = start_x+620
		await _until(func(): return boss.position.x > start_x+145,"guardian pursues across the arena",9)
		actor.position.x = boss.position.x+145
		actor.velocity = Vector2.ZERO
		await _until(func(): return boss.state == boss.State.ACTIVE, "first AI attack")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			assert(boss.get_viewport_rect().has_point(boss.get_global_transform_with_canvas().origin-Vector2(0,35)))
			if "--capture-encounters" in OS.get_cmdline_user_args():
				var capture := get_viewport().get_texture().get_image()
				capture.save_png("user://encounter_%d.png" % idx)
			print("FPS ", boss.profile.name, " ", Engine.get_frames_per_second())
		await _until(func(): return boss.state == boss.State.RECOVER, "attack recovery")
		if not repeat_visit:
			await _check_new_pattern(boss, actor, idx)
		if idx < 2 and not repeat_visit:
			await _check_spell_damage(level,actor,pad,boss)
		var souls := GameState.souls
		GameState.apply_damage(8.0)
		var hp := GameState.health
		var ultimate: String = ["portals", "storm", "trinity", "vault"][idx]
		var manifestations := {}
		var observe := func(item: Node):
			if item.get_script() == preload("res://scripts/boss_pattern_effect.gd") and item.enemy == boss and boss._attack_type == ultimate:
				manifestations[item.mode] = true
		tree.node_added.connect(observe)
		# Use the selected hero's actual weapon, hitbox and attack input. Move
		# the test actor into range between swings to isolate combat from navigation.
		var attempts := 0
		var gained_from_basic := false
		var inspected_reinforcements := false
		while not boss.dead and attempts < 125 + 25 * idx:
			var direction: int = 1 if boss.position.x - level._boss_bounds.x > 65 else -1
			actor.position = boss.position - Vector2(direction * 34, 1)
			actor.facing = direction
			actor.velocity = Vector2.ZERO
			actor.invuln = 90.0
			var energy_before: float = actor.skill_energy.energy
			var hp_before: float = boss.hp
			var action := "attack"
			if idx >= 2 and attempts >= 8 and attempts % 3 == 0 and actor.state == "normal":
				var slots := GameState.skill_slots()
				for slot in range(slots.size() - 1, -1, -1):
					var id: String = slots[slot]
					var technique := GameState.skill_quote(id)
					if not technique.is_empty() and energy_before >= technique.energy and not actor.skill_energy.cooldowns.has(id):
						action = GameState.SKILLS.ACTIONS[slot]
						break
			Input.action_press(action)
			await tree.physics_frame
			Input.action_release(action)
			# The final guardian can open the epilogue while this swing is settling.
			await tree.create_timer(0.48 if action == "attack" else 1.08, true, true).timeout
			if action == "attack" and boss.hp < hp_before and energy_before < 100 and actor.skill_energy.energy > energy_before:
				gained_from_basic = true
			if boss.hp > 0 and boss.hp <= boss.max_hp * float(boss.profile.thresholds.back()) and manifestations.is_empty():
				await _until(func(): return not manifestations.is_empty(), "ultimate under AI control", 22.0)
			if not inspected_reinforcements and not repeat_visit and boss.phase == boss.profile.thresholds.size() and not manifestations.is_empty():
				var trap: Node2D = room._traps[1]
				actor.position.x = trap.global_position.x
				await _until(func(): return not room._minions.is_empty(),"summoned enemy materializes",19)
				assert(room._minions.size() <= 2)
				await _until(func(): return trap.phase > 0,"phase trap starts",13)
				inspected_reinforcements = true
				print("PASS guardian pursuit, summon and phase trap ",boss.profile.name)
			attempts += 1
		tree.node_added.disconnect(observe)
		if ultimate == "trinity":
			assert(manifestations.has("fire") and manifestations.has("venom") and manifestations.has("night"))
		else:
			assert(manifestations.has(ultimate))
		print("PASS ultimate ", ultimate, " ", manifestations.keys())
		assert(boss.phase > 0 and boss.dead, "guardian survived the weapon and technique test with %.1f HP" % boss.hp)
		if idx < 2 and not repeat_visit:
			assert(gained_from_basic, "basic weapon damage restores energy")
		assert(boss.dead and GameState.health == hp)
		assert(GameState.circle_status(idx) == "Completado")
		assert(GameState.souls == souls + int(boss.profile.reward))
		await _until(func(): return not level._boss_ready, "death animation")
		assert(GameState.encounter == GameState.Encounter.DEFEATED)
		print("PASS route + encounter ",boss.profile.name," replay=",repeat_visit)
		if not repeat_visit and idx in [0,3]:
			if idx == 3:
				await _until(func(): return hud.victory_panel.visible and not GameState.modal_active(), "ending before returning to menu", 20.0)
			var balance := GameState.souls
			await GameState.go_to_menu()
			tree.current_scene.find_child("ContinueButton", true, false).pressed.emit()
			await _until(func(): return not GameState.transitioning and tree.current_scene.scene_file_path == GameState.LEVEL_SCENES[idx], "Continue after defeating a boss")
			level = tree.current_scene
			actor = level.player
			hud = level.get_node("GameUI")
			assert(not level._boss_ready and not level.expansion.inside and not level.exit_locked)
			assert(GameState.souls == balance and absf(actor.position.x-level.exit_area.position.x) < 150.0)
			print("PASS Continue after defeating circle ",idx+1)
		if idx < 3 and not repeat_visit:
			var carried := GameState.souls
			var stock := GameState.potions.duplicate()
			var ranks := GameState._capture_progress()
			actor.position = level.exit_area.position - Vector2(48, 4)
			Input.action_press("move_right")
			await _until(func(): return not GameState.transitioning and GameState.level_index == idx + 1,"walk through unlocked exit",18.0)
			Input.action_release("move_right")
			assert(GameState.souls == carried and carried > 0 and GameState.potions == stock)
			assert(GameState._capture_progress() == ranks)
			print("PASS carries souls directly into circle ",idx+2)
		elif idx == 3:
			await _until(func(): return hud.victory_panel.visible,"ending",20.0)
		await GameState.go_to_menu()
	# Simulate an older save that paid Acheron's reward before unlocking Lust.
	var legacy := ConfigFile.new()
	assert(legacy.load(GameState.SAVE_PATH) == OK)
	legacy.set_value("exploration", "flags", {"0:boss:circle":true})
	legacy.set_value("progress","completed_circles",0)
	legacy.set_value("progress","level",0)
	legacy.set_value("progress","current_level",0)
	legacy.erase_section_key("progress","encounter")
	legacy.erase_section_key("exploration","run_wallet")
	legacy.set_value("progress","character",GameState.KNIGHT)
	legacy.set_value("progress","weapon",2)
	legacy.set_value("exploration","souls",15000)
	legacy.set_value("exploration","temporary_souls",23)
	legacy.set_value("exploration","upgrades", {"knight:0": 1, "knight:2": 3})
	legacy.set_value("exploration","skills", {"knight:soul_cut": 2})
	legacy.erase_section("training")
	assert(legacy.save(GameState.SAVE_PATH) == OK)
	GameState.load_all()
	assert(GameState.max_level_reached == 1 and GameState.encounter == GameState.Encounter.DEFEATED)
	assert(GameState.souls == 23 and GameState.upgrade_rank() == 1 and GameState.weapon_index == 0 and GameState.skill_rank("soul_cut") == 1)
	print("PASS legacy wallet, upgrade and reward migration")
	print("PASS all four campaign encounters and replay")
	await _shutdown()


func _shutdown() -> void:
	var tree := get_tree()
	Sfx.stop_music()
	await _until(func(): return Sfx.score.players.all(func(channel): return not channel.playing), "music fade")
	# The audio mixer releases its playback objects in wall time, even with --fixed-fps.
	var drain_until := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < drain_until:
		await tree.process_frame
	tree.quit()


func _clear_exterior(level: Node2D) -> void:
	for foe in level.entities.get_children():
		if foe.has_signal("died") and not foe.is_in_group("boss") and not foe.dead:
			foe.take_damage(100000, foe.position)
	var events = level.dynamic_events
	if events.wave_limit > 0:
		assert(level.remaining[-1] > 0)
		events._begin()
		while not events.resolved:
			events._pattern_clock = 4.0
			events._run_waves()
			for foe in events.spawned:
				if is_instance_valid(foe) and not foe.dead:
					foe.take_damage(100000, foe.position)
	assert(level.can_enter_section(0))


func _open_passage(district: Node2D, actor: CharacterBody2D, exploration: Node2D) -> void:
	if district._gate.opened:
		return
	var task: Array = district.spec.task
	for target in task[2]:
		if task[0] == "wardens":
			var spawn: Array = district.spec.foes[target]
			actor.position = district.foot(spawn[0]) - Vector2(0,2)
			await _until(func(): return district._foes.has(target) or district._foe_finished(target), "warden encounter")
			if district._foes.has(target):
				var foe: CharacterBody2D = district._foes[target]
				foe.take_damage(5000, actor.position)
		else:
			actor.position = district.foot(target[0], target[1]) - Vector2(0,2)
			actor.velocity = Vector2.ZERO
			var lever_pos: Vector2 = district.foot(target[0], target[1])
			await _until(func(): return not exploration._target.is_empty() and exploration._target.node.global_position.distance_to(lever_pos) < 3.0, "reachable counterweight")
			var pad := _touch_pad(get_tree().current_scene.get_node("GameUI"))
			_touch(pad, "explore_interact", true)
			_touch(pad, "explore_interact", false)
	await _until(func(): return district._gate.opened, "district gate opens")
	print("PASS passage ", district.spec.name)


func _sample_boss_art() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	tree.current_scene = null
	await GameState.go_to_menu()
	var menu := tree.current_scene
	menu.find_child("PlayButton", true, false).pressed.emit()
	await _until(func(): return is_instance_valid(GameState._map), "open circle map")
	GameState._map.find_child("Circle1", true, false).pressed.emit()
	GameState._map.find_child("EnterSelectedCircle", true, false).pressed.emit()
	await _until(func(): return is_instance_valid(menu._character_select), "character menu")
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://cael_selection.png")
	menu._character_select.find_child("BackButton", true, false).pressed.emit()
	GameState.max_level_reached = 3
	for circle in range(4):
		GameState.selected_character = GameState.KAEL if circle % 2 == 0 else GameState.KNIGHT
		await GameState.play_circle(circle)
		var level := tree.current_scene
		var actor: CharacterBody2D = level.player
		actor.invuln = 20
		await _clear_exterior(level)
		for district in level.expansion.zones:
			for slot in district.spec.foes.size():
				level.record_foe(district.route_section, str(slot))
		level._arena_access = true
		level._begin_arena()
		var boss: CharacterBody2D = level.boss
		boss.set_physics_process(false)
		boss.position.y = level.guardian_arena.GROUND
		for item in [["idle",0],["slash",0],["jump",2],["phase",0],["death",3]]:
			boss.state = boss.State.IDLE
			if item[0] == "phase":
				boss._next_phase()
				boss._clock = 0.36
			boss.queue_redraw()
			boss.sprite.play(item[0])
			boss.sprite.pause()
			boss.sprite.set_frame_and_progress(mini(item[1],boss.sprite.sprite_frames.get_frame_count(item[0])-1),0.0)
			await _capture_view(actor, "boss_%d_%s" % [circle,item[0]])
	await GameState.go_to_menu()
	await _shutdown()


func _scan_districts() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	tree.current_scene = null
	GameState.max_level_reached = 3
	for circle in range(4):
		await GameState.play_circle(circle)
		var level := tree.current_scene
		var actor: Node2D = level.player
		await _capture_joins(level.expansion, actor, circle)
		print("PASS captured each district and side room ", circle + 1)
	await GameState.go_to_menu()
	await _shutdown()


func _capture_joins(route: Node2D, actor: Node2D, circle: int) -> void:
	var origin := actor.position
	for section in range(route.zones.size() + 1):
		var district: Node2D = route.side_room if section == route.zones.size() else route.zones[section]
		for mark in [0.17, 0.52, 0.84]:
			route._spawn_at(section, district.foot(district.DATA.width(district.spec) * mark))
			await _capture_view(actor, "district_%d_%d_%d" % [circle,section,roundi(mark*100)])
	route._spawn_at(0, origin + Vector2(0,3))


func _capture_view(actor: Node2D, label: String) -> void:
	actor.camera.reset_smoothing()
	actor.camera.force_update_scroll()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	assert(get_viewport().get_texture().get_image().save_png("user://%s.png" % label) == OK)


func _until(condition: Callable, description: String, seconds := 10.0) -> void:
	var remaining := seconds
	while not condition.call() and remaining > 0:
		await get_tree().physics_frame
		remaining -= 1.0 / Engine.physics_ticks_per_second
	if not condition.call():
		push_error("Timed out: " + description)
		get_tree().quit(1)
		assert(false,description)


func _touch_pad(hud: CanvasLayer) -> Control:
	var native_pad := hud.get_node_or_null("TouchLayer/TouchControls") as Control
	if preload("res://scripts/screen_layout.gd").mobile_hud():
		assert(native_pad != null, "Android should automatically install the controls")
		return native_pad
	assert(native_pad == null, "Desktop should have no mobile input layer")
	var pad := hud.get_node_or_null("SyntheticTouchControls") as Control
	if pad == null:
		pad = preload("res://scripts/mobile_controls.gd").new()
		pad.name = "SyntheticTouchControls"
		pad.hud = hud
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(pad)
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return pad


func _touch(pad: Control, action: String, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.pressed = pressed
	event.position = pad.get_global_transform_with_canvas() * pad.button_pos(pad.KEYS.find(action))
	get_viewport().push_input(event, true)
	Input.flush_buffered_events()


func _check_new_pattern(boss: CharacterBody2D, actor: CharacterBody2D, circle: int) -> void:
	var key: String = ["requiem", "bloody_rain", "pack", "judgement"][circle]
	var original_phase: int = boss.phase
	var target_phase: int = boss.profile.thresholds.size()
	if circle in [2,3]:
		target_phase = 1
	var position_before := actor.position
	var side := -1 if boss.position.x > (boss.arena.x + boss.arena.y)*0.5 else 1
	actor.position = boss.position + Vector2(side * (119 if circle == 3 else 196), 0)
	actor.velocity = Vector2.ZERO
	boss.phase = target_phase
	boss._pattern = boss.profile.phases[target_phase].find(key)
	assert(boss._pattern >= 0)
	boss._phase_opening = true
	boss._choose_attack()
	assert(boss._last_attack_key == key and boss.state == boss.State.WINDUP)
	var prepared: StringName = boss.sprite.animation
	await _until(func(): return boss.state == boss.State.ACTIVE, "new attack executes")
	assert(boss.sprite.animation != prepared)
	await _until(func(): return boss.state == boss.State.RECOVER, "new attack recovers")
	if circle == 2:
		assert(boss._landed)
	elif circle == 3:
		assert(boss.facing == -side)
	else:
		var modes := boss.get_parent().get_children().filter(func(child): return child.get_script() == preload("res://scripts/boss_pattern_effect.gd"))
		assert(modes.any(func(child): return child.mode == ("spires" if circle == 0 else "goldfall")))
	boss.phase = original_phase
	boss._pattern = 0
	actor.position = position_before
	print("PASS new boss pattern, three stages and hit ", key)


func _check_spell_damage(level: Node2D, actor: CharacterBody2D, pad: Control, guardian: CharacterBody2D) -> void:
	guardian.set_physics_process(false)
	var foe: CharacterBody2D = level.ENEMY_SCENE.instantiate()
	level.entities.add_child(foe)
	foe.set_physics_process(false)
	foe.hp = 9999
	foe.max_hp = 9999
	var side := -1 if guardian.position.x - level._boss_bounds.x > 100 else 1
	for slot in 3:
		var spot: Vector2 = level.expansion._base_foot(guardian.position.x + side * (88 if slot == 0 else 48))
		actor.position = spot - Vector2(0, 2)
		actor.velocity = Vector2.ZERO
		actor.facing = -side
		foe.position = guardian.position + Vector2(side * (66 if slot == 0 else 12), 0)
		var id: String = GameState.skill_slots()[slot]
		var skill: Dictionary = GameState.SKILLS.for_hero(GameState.selected_character)[id]
		await _recharge_for_test(actor,pad,float(skill.energy))
		await _until(func(): return actor.is_on_floor() and actor.state == "normal" and actor.attack_cooldown <= 0 and not actor.skill_energy.cooldowns.has(id), "spell ready")
		var enemy_hp: float = foe.hp
		var boss_hp: float = guardian.hp
		var action: String = GameState.SKILLS.ACTIONS[slot]
		_touch(pad, action, true)
		await get_tree().physics_frame
		_touch(pad, action, false)
		if slot == 0:
			await _until(func(): return foe.hp < enemy_hp, id + " hits the first enemy")
		else:
			await _until(func(): return foe.hp < enemy_hp and guardian.hp < boss_hp, id + " hits enemy and boss")
		await _until(func(): return actor.state == "normal", "spell recovery")
		if slot == 0:
			assert(is_equal_approx(guardian.hp, boss_hp), "the wave stops before the boss")
		print("PASS spell damage ",id)
	foe.queue_free()
	guardian.hp = guardian.max_hp
	guardian.set_physics_process(true)


func _check_hero_controls(actor: CharacterBody2D, pad: Control) -> void:
	await get_tree().create_timer(1.3).timeout
	var origins := actor.position
	var catalog := GameState.SKILLS.for_hero(GameState.selected_character)
	for id in catalog:
		if GameState.skill_rank(id) == 0:
			var quote := GameState.skill_quote(id)
			GameState.claim_discovery("test:skill:"+id, quote.cost)
			assert(GameState.upgrade_skill("test:altar", id, 0, quote.cost))
	for action in ["jump","block","crouch","dash","charge_attack","attack","skill_one","skill_two","skill_three"]:
		await _until(func(): return actor.state == "normal" and actor.is_on_floor() and actor.attack_cooldown <= 0.0,"hero ready")
		if action in GameState.SKILLS.ACTIONS:
			var slot := GameState.SKILLS.ACTIONS.find(action)
			var id: String = GameState.skill_slots()[slot]
			await _recharge_for_test(actor,pad,float(catalog[id].energy))
		_touch(pad,action,true)
		match action:
			"jump": await _until(func(): return actor.velocity.y < -90,"touch jump")
			"crouch": await _until(func(): return actor.crouching and actor.body.shape.size.y == 44.0,"touch crouch")
			"charge_attack": await _until(func(): return actor.state == "charge","touch heavy attack")
			"skill_one","skill_two","skill_three": await _until(func(): return actor.state == "special" and actor.skill_energy.energy < GameState.SKILLS.max_energy,"touch spell")
			_: await _until(func(): return actor.state == action,"touch "+action)
		if action == "block":
			assert(actor.sprite.animation == "weapon_guard")
			actor.invuln = 0
			var before_guard := GameState.health
			actor.take_damage(12,actor.position+Vector2(actor.facing*45,0),0.0,false)
			assert(actor.sprite.animation == "guard_impact" and is_equal_approx(before_guard-GameState.health,1.8))
			actor.invuln = 90
		_touch(pad,action,false)
		if action == "charge_attack":
			await _until(func(): return actor.attack_kind == "charged" and actor.state == "attack","release heavy attack")
		if action == "dash":
			await _until(func(): return actor.state == "normal","end dodge")
	actor.position = origins
	await _check_potions(actor, pad)
	await _until(func(): return actor.state == "normal" and actor.is_on_floor(),"ready for recharge interruption")
	actor.skill_energy.energy = 0.0
	var recharge_key := InputEventKey.new()
	recharge_key.physical_keycode = KEY_G
	recharge_key.pressed = true
	Input.parse_input_event(recharge_key)
	Input.flush_buffered_events()
	await _until(func(): return actor.state == "recharge","interruptible recharge")
	var release_key := InputEventKey.new()
	release_key.physical_keycode = KEY_G
	Input.parse_input_event(release_key)
	Input.flush_buffered_events()
	actor.invuln = 0.0
	actor.take_damage(1,actor.position+Vector2.RIGHT)
	assert(actor.state == "hurt" and actor.skill_energy.energy == 0.0)
	await _until(func(): return actor.state == "normal","recover from interruption")
	actor.invuln = 90.0
	var spirit := preload("res://scripts/soul_drop.gd").new()
	spirit.source = "test:soul:"+GameState.selected_character
	spirit.value = 7
	spirit.position = actor.position-Vector2(0,25)
	var previous_souls := GameState.souls
	actor.get_parent().add_child(spirit)
	await _until(func(): return GameState.souls == previous_souls+7,"collect physical currency")
	assert(actor.skill_energy.energy == 13.0 and not GameState.claim_discovery("test:soul:"+GameState.selected_character,7))
	print("PASS soul pickup, duplicate prevention and damage interrupt")
	print("PASS touch gameplay ", GameState.selected_character)


func _check_potions(actor: CharacterBody2D, pad: Control) -> void:
	var actor_name := GameState.selected_character
	var altar := preload("res://scripts/rest_altar.gd").new()
	assert(GameState.claim_discovery("test:potions:" + actor_name, 480))
	var before := GameState.souls
	var previous_stock := GameState.potions.duplicate()
	actor.get_parent().get_parent().add_child(altar)
	altar.open_sanctuary("test:altar:potion")
	altar.find_child("PotionShop",true,false).pressed.emit()
	for id in GameState.POTIONS.ITEMS.size():
		var buy := altar.find_child("PotionAction%d" % id,true,false) as Button
		assert(not buy.disabled)
		buy.pressed.emit()
		assert(GameState.potions[id] == previous_stock[id] + 1)
		before -= GameState.POTIONS.ITEMS[id].price
		assert(GameState.souls == before)
	altar.find_child("PotionAction2",true,false).pressed.emit()
	await _potion_capture("shop_" + actor_name)
	assert(GameState.potions[2] == previous_stock[2] + 2 and GameState.souls == before - 150)
	assert(not GameState.purchase_potion(2))
	assert(GameState.claim_discovery("test:potion_refill:" + actor_name, 300))
	altar.find_child("PotionAction2",true,false).pressed.emit()
	assert(GameState.potions[2] == previous_stock[2] + 3)
	altar.find_child("PotionAction2",true,false).pressed.emit()
	assert(GameState.potions[2] == previous_stock[2] + 4 and not GameState.purchase_potion(2))
	altar.find_child("PotionInventory",true,false).pressed.emit()
	altar.find_child("PotionAction1",true,false).pressed.emit()
	assert(GameState.selected_potion == 1)
	altar.find_child("PotionAction0",true,false).pressed.emit()
	assert(GameState.selected_potion == 0)
	altar.find_child("RestoreSanctuary",true,false).pressed.emit()
	altar.find_child("CloseSanctuary",true,false).pressed.emit()
	assert(not GameState.can_drink(0))
	await _until(func(): return actor.state == "normal" and actor.is_on_floor(), "flask ready")
	GameState.apply_damage(50.0)
	_touch(pad,"potion_use",true)
	_touch(pad,"potion_use",false)
	await _until(func(): return actor.state == "drink", "short tap raises potion")
	assert(actor.sprite.animation == "drink_potion" and GameState.potions[0] == previous_stock[0] + 1)
	actor.invuln = 0.0
	actor.take_damage(2,actor.position+Vector2.RIGHT,0,false)
	assert(actor.state == "hurt" and GameState.potions[0] == previous_stock[0] + 1)
	await _until(func(): return actor.state == "normal" and actor.is_on_floor(), "recover after interrupted potion")
	actor.invuln = 90
	var health := GameState.health
	_touch(pad,"potion_use",true)
	_touch(pad,"potion_use",false)
	await _until(func(): return actor.state == "drink", "mouse starts red potion")
	await _potion_capture("drink_" + actor_name)
	await _until(func(): return actor.state == "normal" and GameState.potions[0] == previous_stock[0], "drink red potion")
	assert(is_equal_approx(GameState.health,health+35.0) and GameState.potion_cooldown > 0)
	assert(not GameState.can_drink(2))
	var movement := InputEventScreenTouch.new()
	movement.index = 6
	movement.pressed = true
	movement.position = pad.get_global_transform_with_canvas() * (pad.center() + Vector2(20, 0))
	get_viewport().push_input(movement,true)
	_touch(pad,"potion_use",true)
	await _until(func(): return pad._potion_picker, "long press opens quick selector")
	await _potion_capture("selector_" + actor_name)
	assert(Input.is_action_pressed("move_right"))
	movement.pressed = false
	get_viewport().push_input(movement,true)
	_touch(pad,"potion_use",false)
	var pick := InputEventScreenTouch.new()
	pick.index = 4
	pick.pressed = true
	pick.position = pad.get_global_transform_with_canvas() * pad._potion_option(1)
	get_viewport().push_input(pick,true)
	assert(GameState.selected_potion == 1 and not pad._potion_picker)
	actor.skill_energy.energy = 0
	await _until(func(): return GameState.can_drink(1) and actor.is_on_floor(), "shared cooldown")
	actor.skill_energy.energy = 0
	_key_tap(KEY_I)
	await _until(func(): return GameState.potions[1] == previous_stock[1], "keyboard uses selected blue potion")
	assert(is_equal_approx(actor.skill_energy.energy, 50.0), "Blue potion yielded %.2f energy" % actor.skill_energy.energy)
	_key_tap(KEY_U)
	assert(GameState.selected_potion == 2)
	await _until(func(): return GameState.can_drink(2) and actor.is_on_floor(), "ward ready")
	_key_tap(KEY_I)
	await _until(func(): return GameState.potion_ward > 0, "drink golden potion")
	assert(GameState.potions[2] == previous_stock[2] + 3 and not GameState.can_drink(2))
	health = GameState.health
	GameState.apply_damage(20)
	assert(is_equal_approx(GameState.health,health - 15.0))
	await _until(func(): return GameState.potion_ward <= 0, "ward expires", 17.0)
	print("PASS altar shop, hold selector, interruption, three potions and cooldown ",actor_name)


func _potion_capture(label: String) -> void:
	if "--capture-potions" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		if label.begins_with("shop"):
			await get_tree().create_timer(0.26).timeout
		elif label.begins_with("drink"):
			await get_tree().create_timer(0.33).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://%s.png" % label)


func _key_tap(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _recharge_for_test(actor: CharacterBody2D, pad: Control, cost: float) -> void:
	while actor.skill_energy.energy < cost:
		await _until(func(): return actor.is_on_floor() and actor.state == "normal","ready to recharge")
		var previous: float = actor.skill_energy.energy
		_touch(pad,"recharge_energy",true)
		await _until(func(): return actor.state == "recharge","recharge starts")
		_touch(pad,"recharge_energy",false)
		await _until(func(): return actor.state == "normal" and actor.skill_energy.energy > previous,"recharge completes")
		assert(is_equal_approx(actor.skill_energy.energy,minf(100,previous+34)))
		await _until(func(): return actor.attack_cooldown <= 0,"recharge recovery")
		print("PASS recharge ", GameState.selected_character)


func _check_touch(level: Node) -> void:
	var hud = level.find_children("*", "CanvasLayer", true, false).filter(func(node): return node.get_script() == preload("res://scripts/game_ui.gd"))[0]
	var pad: Control = _touch_pad(hud)
	assert(pad.is_visible_in_tree())
	for index in pad.KEYS.size():
		assert(InputMap.has_action(pad.KEYS[index]))
		var hit_radius: float = pad.button_radius(index)
		assert(Rect2(Vector2.ZERO,pad.size).grow(-hit_radius).has_point(pad.button_pos(index)))
		for previous in index:
			assert(pad.button_pos(index).distance_to(pad.button_pos(previous)) >= hit_radius + pad.button_radius(previous))
		for pressed in [true,false]:
			var touch := InputEventScreenTouch.new()
			touch.index = 5
			touch.pressed = pressed
			touch.position = pad.get_global_transform_with_canvas() * pad.button_pos(index)
			get_viewport().push_input(touch, true)
			Input.flush_buffered_events()
			if pad.KEYS[index] == "pause" and get_tree().paused:
				hud._resume()
			assert(Input.is_action_pressed(pad.KEYS[index]) == pressed or pad.KEYS[index] == "potion_use")
	for pressed in [true,false]:
		var actions := ["move_right", "jump", "attack", "block", "skill_one"]
		for index in actions.size():
			var event := InputEventScreenTouch.new()
			event.index = index
			event.pressed = pressed
			var point: Vector2 = pad.center() + Vector2(36,0) if index == 0 else pad.button_pos(pad.KEYS.find(actions[index]))
			event.position = pad.get_global_transform_with_canvas() * point
			get_viewport().push_input(event, true)
		Input.flush_buffered_events()
		for action in actions:
			assert(Input.is_action_pressed(action) == pressed)
		assert(Input.is_action_pressed("run") == pressed)
	print("PASS multitouch")
	var canceled := InputEventScreenTouch.new()
	canceled.index = 4
	canceled.canceled = true
	canceled.position = pad.get_global_transform_with_canvas() * pad.button_pos(pad.KEYS.find("block"))
	_touch(pad, "block", true)
	assert(Input.is_action_pressed("block"))
	get_viewport().push_input(canceled, true)
	Input.flush_buffered_events()
	assert(not Input.is_action_pressed("block"))
	if not OS.has_feature("android"):
		for pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			Input.parse_input_event(click)
			Input.flush_buffered_events()
			assert(Input.is_action_pressed("attack") == pressed)
			assert(not Input.is_action_pressed("block"))
	print("PASS canceled touch and desktop mouse attack")
	await get_tree().process_frame


func _check_mechanisms(level: Node) -> void:
	for kind in ["blade","axe","saw","guillotine","block","crusher","spikes","hands","collapse"]:
		var trap = level.place_trap(kind,Vector2.ZERO,10)
		trap.set_physics_process(false)
		trap.phase = 2
		trap.elapsed = float(trap._settings[1])
		assert(is_equal_approx(trap._stroke(),1.0))
		trap.phase = 3
		trap.elapsed = 0
		assert(is_equal_approx(trap._stroke(),1.0))
		var retract: float = trap.FLOOR_RETRACT if trap._springs_from_floor() else trap.REST
		trap.elapsed = retract * 0.5
		assert(is_equal_approx(trap._stroke(),0.5))
		trap.elapsed = retract
		assert(is_zero_approx(trap._stroke()))
		trap.queue_free()
	print("PASS mechanical returns")
