extends Node

const SCREEN := preload("res://scripts/screen_layout.gd")
const PORTAL_ART := preload("res://scripts/sanctuary_art.gd")
const ROUTE := preload("res://scripts/expansion/expansion_data.gd")
const BOSSES := preload("res://scripts/circle_boss_data.gd")
var _level: Node2D
var _failures := 0
var _boss_width := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	GameState.handheld = SCREEN.mobile_hud()
	_legacy_save()
	_spawn(3)
	await _walk_out(4)
	_check(GameState.upgrade_rank() == 6 and GameState.armor_rank == 7, "Ira hereda el equipo de Avaricia")
	await _release()
	_check_rank_limits()
	var first_circle := 7 if "--only-final" in OS.get_cmdline_user_args() else 4
	for hero in [GameState.KAEL, GameState.KNIGHT]:
		_boss_width = 0.0
		for circle in range(first_circle, 9):
			await _clear_circle(hero, circle)
	Sfx.stop_music()
	for kind in ["AudioStreamPlayer", "AudioStreamPlayer2D"]:
		for channel in Sfx.find_children("*", kind, true, false):
			channel.stop()
			channel.stream = null
	# The headless fixed-FPS runner advances simulation time faster than the audio thread.
	var drain_until := Time.get_ticks_msec() + 750
	while Time.get_ticks_msec() < drain_until:
		OS.delay_msec(16)
		await get_tree().process_frame
	print("Círculos %d–9: %d fallos (%s)" % [first_circle + 1, _failures, "táctil simulado" if SCREEN.mobile_hud() else "PC"])
	get_tree().quit(int(_failures > 0))


func _legacy_save() -> void:
	var legacy := ConfigFile.new()
	legacy.set_value("training", "version", 2)
	legacy.set_value("progress", "has_save", true)
	legacy.set_value("progress", "character", GameState.KNIGHT)
	legacy.set_value("progress", "level", 3)
	legacy.set_value("progress", "completed_circles", 15)
	legacy.set_value("progress", "encounter", GameState.Encounter.DEFEATED)
	legacy.set_value("exploration", "upgrades", {GameState.SWORD_ID: 6})
	legacy.set_value("exploration", "armor_rank", 7)
	legacy.set_value("exploration", "health_upgrades", {GameState.KNIGHT: 7})
	_check(legacy.save(GameState.SAVE_PATH) == OK, "guardar fixture anterior")
	GameState.load_all()
	_check(GameState.max_level_reached == 4 and GameState.level_index == 3, "Avaricia guardada habilita Ira")
	_check(GameState.upgrade_rank() == 6 and GameState.armor_rank == 7 and GameState.max_health() == 275, "rangos anteriores conservados")
	_check(GameState.guard_rank == 0 and GameState.circle_status(7) == "Bloqueado", "migración de guardia y bloqueo por progreso")


func _check_rank_limits() -> void:
	for circle in range(9):
		GameState.level_index = circle
		var max_rank: int = GameState.ECONOMY.equipment_limit(circle)
		GameState.weapon_upgrades[GameState.SWORD_ID] = max_rank
		GameState.guard_rank = max_rank
		GameState.armor_rank = max_rank
		_check(GameState.weapon_quote().cost == 0 and GameState.guard_quote().cost == 0 and GameState.armor_quote().cost == 0, "límites por círculo")
		if circle == 8:
			_check(max_rank == 20 and GameState.armor_reduction() <= .51, "armadura con límite al rango XX")
			GameState.health_upgrades[GameState.KNIGHT] = 20
			_check(GameState.max_health() == 600.0 and GameState.health_quote().cost == 0, "salud en rango XX")
			var previous_cost := 0
			for price in GameState.ECONOMY.weapon_costs:
				_check(price > previous_cost, "precio de armas ascendente")
				previous_cost = price


func _clear_circle(hero: String, circle: int) -> void:
	GameState.selected_character = hero
	GameState.level_index = circle
	GameState.zone_id = ""
	GameState.encounter = GameState.Encounter.TRAIL
	GameState.checkpoint_section = -1
	GameState.exploration_flags.clear()
	GameState.checkpoint_flags.clear()
	GameState.sanctuary = ""
	GameState.health_upgrades.clear()
	GameState.health = GameState.max_health()
	GameState.hero_energy = GameState.SKILLS.max_energy
	GameState.souls = 0
	GameState._apply_progress({})
	GameState._rest_progress.clear()
	_spawn(circle)
	if not _check(_level.expansion != null and _level.expansion.zones.size() == 3, "instanciar tres fases"):
		await _release()
		return
	var actor: CharacterBody2D = _level.player
	var route: Node2D = _level.expansion
	_check(route.current == 0 and GameState.checkpoint_section == 0, "inicio en fase 1 con checkpoint")
	_check((_level.get_node("GameUI").get_node_or_null("TouchLayer") != null) == SCREEN.mobile_hud(), "controles en plataforma correspondiente")
	for phase in 3:
		var zone: Node2D = route.zones[phase]
		var portal: Dictionary = route.main_portals[phase]
		var feet: Vector2 = portal.marker.global_position
		actor.invuln = 120.0
		actor.position = feet - Vector2(0, 2)
		actor.velocity = Vector2.ZERO
		await _frames(5)
		_check(route.current == phase and not portal.available.call() and not GameState.transitioning, "portal bloqueado con enemigos")
		_check(portal.marker.z_index < actor.z_index and actor.is_on_floor(), "portal detrás del héroe y sobre suelo")
		var band := ROUTE.ground(zone.spec, floori((feet.x - zone.left) / ROUTE.TILE))
		_check(is_equal_approx(feet.y, band * float(ROUTE.TILE)), "portal alineado con suelo")
		if "--capture-deep" in OS.get_cmdline_user_args() and hero == GameState.KAEL:
			var entry: Array = zone.spec.foes[0]
			actor.position = zone.foot(float(entry[0]) - 2.0) - Vector2(0, 3)
			actor.camera.reset_smoothing()
			actor.camera.force_update_scroll()
			await _frames(12)
			await _capture("phase-%d-%d" % [circle + 1, phase + 1])
		await _defeat_roster(zone, actor)
		_check(int(_level.remaining[phase]) == int(zone.spec.has("champion")), "registro de todas las bajas del recorrido")
		if zone.spec.has("task") and zone.spec.task[0] in ["switches", "ordered"]:
			_check(not portal.available.call(), "reja bloquea el avance aunque despeje la fase")
			var switches: Array[Node2D] = []
			for at: Array in zone.spec.task[2]:
				var found: Node2D
				for entry: Dictionary in _level.exploration._targets:
					if entry.node.kind == "lever" and entry.node.global_position.is_equal_approx(zone.foot(at[0],at[1])):
						found = entry.node
						break
				_check(is_instance_valid(found), "palanca accesible de la fase")
				if is_instance_valid(found):
					switches.append(found)
			if zone.spec.task[0] == "ordered" and switches.size() >= 2:
				var key: String = zone.flag("switch_1")
				zone._pull(switches[1], key, 1)
				_check(not GameState.exploration_flags.has(key), "orden de contrapesos de Malebolge")
			for index in switches.size():
				zone._pull(switches[index], zone.flag("switch_%d" % index), index)
		zone._refresh_gate()
		if zone.spec.has("champion"):
			_check(not portal.available.call(), "el miniboss mantiene sellado el portal")
			await _defeat_champion(zone, actor)
		if not _check(portal.available.call(), "portal desbloqueado por sus condiciones"):
			await _release()
			return
		actor.position = feet - Vector2(72, 2)
		actor.velocity = Vector2.ZERO
		Input.action_press("move_right")
		var arrive := await _until(func(): return (route.current == phase + 1 if phase < 2 else _level._arena_started))
		Input.action_release("move_right")
		await _until(func(): return not GameState.transitioning)
		if not _check(arrive, "transición física por el portal %d, actor %s, portal %s, estado %s" % [phase + 1, actor.position, feet, actor.state]):
			await _release()
			return
		if phase < 2:
			_check(GameState.checkpoint_section == phase + 1 and GameState.zone_id == route.zones[phase + 1].spec.id, "checkpoint automático y fase persistida")
		if phase == 0:
			await _shop_and_retry(circle, phase + 1)
			actor = _level.player
			route = _level.expansion
	await _boss_retry(circle)
	if circle < 8:
		await _walk_out(circle + 1)
	await _release()
	print("Verificado círculo %d con %s" % [circle + 1, "Cael" if hero == GameState.KAEL else "Rael"])


func _defeat_roster(zone: Node2D, actor: CharacterBody2D) -> void:
	for index in zone.spec.foes.size():
		if zone._foe_finished(index):
			continue
		var entry: Array = zone.spec.foes[index]
		var at: Vector2 = zone.foot(entry[0], entry[2] if entry.size() > 2 else -1)
		actor.position = at - Vector2(0, 3)
		actor.velocity = Vector2.ZERO
		zone.tick(actor, 0.1)
		var foe: CharacterBody2D = zone._foes.get(index)
		if not _check(is_instance_valid(foe), "enemigo presente y alcanzable"):
			continue
		_check(foe.sprite.sprite_frames.has_animation("attack"), "animación del enemigo")
		foe.take_damage(10000.0, actor.position)
		await _frames(19)
	_check(GameState.souls > 0, "enemigos entregan almas")


func _defeat_champion(zone: Node2D, actor: CharacterBody2D) -> void:
	var boss: CharacterBody2D = zone._route_boss
	actor.position = boss.position - Vector2(152, 0)
	actor.velocity = Vector2.ZERO
	zone.tick(actor, .1)
	_check(await _until(func(): return boss.active and boss.state != boss.State.INTRO), "miniboss activado en su recinto")
	_check(GameState.checkpoint_position.is_equal_approx(zone.foot(float(zone.spec.champion[1]) + 0.7)), "checkpoint de la arena del miniboss")
	var amount := GameState.souls
	boss.take_damage(10000.0, actor.position)
	_check(await _until(func(): return _level.remaining[zone.route_section] == 0), "derrota del miniboss registrada")
	_check(GameState.souls > amount, "recompensa del miniboss")


func _shop_and_retry(circle: int, checkpoint: int) -> void:
	var actor: CharacterBody2D = _level.player
	var zone: Node2D = _level.expansion.zones[checkpoint]
	var altar: Node2D
	for candidate in _level.exploration._altars:
		if candidate.id.ends_with(zone.altar_tag()):
			altar = candidate
			break
	if not _check(is_instance_valid(altar), "nexo de fase"):
		return
	actor.position = altar.position - Vector2(22, 2)
	_level.exploration._at_altar(altar)
	var nexus: CanvasLayer = _level.exploration.get_child(-1)
	GameState.souls += 25000
	nexus.find_child("UpgradeGuard", true, false).pressed.emit()
	var guard := GameState.guard_quote()
	_check(guard.next > guard.current and guard.next_energy < guard.energy and guard.max_rank == 20, "estadísticas de guardia")
	nexus._purchase()
	_check(GameState.guard_rank == 1, "compra desde el nexo")
	await _frames(4)
	var outer: Control = nexus._root.get_child(0)
	_check(outer.get_global_rect().encloses(nexus._forge.get_global_rect()), "tienda dentro de la interfaz")
	if "--capture-deep" in OS.get_cmdline_user_args() and circle == 6:
		await _frames(18)
		await _capture("gear-" + GameState.selected_character)
	var armor := GameState.armor_quote()
	var health := GameState.health_quote()
	var weapon := GameState.weapon_quote()
	_check(GameState.upgrade_armor(altar.id, armor.rank, armor.cost), "armadura")
	_check(GameState.upgrade_health(altar.id, health.rank, health.cost), "salud")
	_check(GameState.upgrade_weapon(altar.id, -1, weapon.rank, weapon.cost), "arma")
	var skill_id: String = GameState.skill_slots()[2]
	var technique := GameState.skill_quote(skill_id)
	_check(GameState.upgrade_skill(altar.id, skill_id, technique.rank, technique.cost), "habilidad")
	_check(GameState.purchase_potion(0), "poción acumulable")
	nexus._close()
	await _frames(4)
	actor.position.y = 1400.0
	await _until(func(): return actor.dead)
	_check(actor.dead, "caída al vacío activa muerte")
	GameState._prepare_retry(false)
	get_tree().paused = false
	await _release()
	GameState.load_all()
	_spawn(circle)
	_check(_level.expansion.current == checkpoint and GameState.attempt_kills == 0, "reanuda fase y reinicia bajas")
	_check(GameState.upgrade_rank() == 1 and GameState.guard_rank == 1 and GameState.armor_rank == 1 and GameState.health_rank() == 1 and GameState.skill_rank(skill_id) == 1, "compras sobreviven caída y recarga")
	_check(is_equal_approx(GameState.armor_reduction(), 0.05), "armadura sin acumulación duplicada")
	actor = _level.player
	actor.invuln = 0.0
	actor.state = "block"
	var before := GameState.health
	var energy := GameState.hero_energy
	actor.take_damage(30.0, actor.position + Vector2(actor.facing * 60, 0))
	_check(GameState.health < before and GameState.health > before - 6 and GameState.hero_energy < energy,
		"guardia frontal con daño residual y consumo de energía")


func _boss_retry(circle: int) -> void:
	var actor: CharacterBody2D = _level.player
	var boss: CharacterBody2D = _level.boss
	var hud: Control = _level.get_node("GameUI")._shared_hud
	_check(boss.active and hud.boss_portrait.texture != null, "arena y retrato")
	var frames: SpriteFrames = boss._base_frames
	_check(frames.resource_path.ends_with("motion.tres") and frames.get_frame_count("walk") >= 6
		and frames.get_frame_count("jump") >= 4 and frames.get_frame_count("heavy") >= 6
		and frames.get_frame_count("death") >= 6, "hoja PNG y secuencias independientes")
	var width: float = hud._boss_health_width(640.0)
	_check(width > _boss_width and 640 - hud.BOSS_FRAME_INSET - width >= hud.HERO_METER_EDGE + hud.METER_GAP, "barra del jefe proporcionada")
	_boss_width = width
	await _until(func(): return boss.state != boss.State.INTRO)
	actor.invuln = 0
	actor.take_damage(20000.0, boss.global_position)
	_check(actor.dead and GameState.encounter == GameState.Encounter.CHECKPOINT, "derrota en arena")
	GameState._prepare_retry(true)
	get_tree().paused = false
	await _release()
	GameState.load_all()
	_spawn(circle)
	boss = _level.boss
	actor = _level.player
	if not _check(_level._arena_started and boss.active and boss.hp == boss.max_hp and GameState.attempt_kills == 0, "reintento directo del jefe"):
		return
	actor.invuln = 120
	await _until(func(): return boss.state != boss.State.INTRO)
	if GameState.selected_character == GameState.KAEL:
		await _boss_patterns(boss, actor)
	for index in boss.profile.thresholds.size():
		var threshold: float = boss.profile.thresholds[index]
		boss.hp = (threshold - 0.03) * boss.max_hp
		GameState.update_boss(boss.hp, boss.max_hp)
		var shifted := await _until(func(): return boss.phase == index + 1, 430)
		_check(shifted, "fase de jefe %d" % (index + 2))
		if circle == 8 and shifted:
			_check(boss.sprite.animation == (&"phase" if index == 0 else &"fury"), "transformaciones diferenciadas de Lucifer")
	if "--capture-deep" in OS.get_cmdline_user_args():
		await _frames(18)
		await _capture("boss-%d-%s" % [circle + 1, GameState.selected_character])
	boss.take_damage(100000.0, actor.global_position)
	_check(GameState.encounter == GameState.Encounter.DEFEATED and GameState.max_level_reached >= mini(circle + 1, 8), "victoria desbloquea el siguiente círculo")
	_check(await _until(func(): return not _level._boss_ready), "se completa la animación de derrota")
	if circle == 8:
		_check(GameState.is_descent_complete(), "los nueve círculos culminan con Lucifer")
		_check(await _until(func(): return _level.get_node("GameUI").victory_panel.visible, 1800), "epílogo de Judeca")


func _walk_out(next: int) -> void:
	var old_id := _level.get_instance_id()
	GameState._seen_circles |= 1 << next
	Input.action_press("move_right")
	var arrived := await _until(func(): return (is_instance_valid(get_tree().current_scene)
		and get_tree().current_scene.get_instance_id() != old_id and not GameState.transitioning), 420)
	Input.action_release("move_right")
	if arrived:
		_level = get_tree().current_scene
	_check(arrived and GameState.level_index == next and _level.expansion.current == 0, "portal final conduce al siguiente círculo")


func _boss_patterns(boss: CharacterBody2D, actor: CharacterBody2D) -> void:
	var original_phase: int = boss.phase
	var test_patterns: Array = [
		["styx_links","styx_flood","drowned"], ["dis_step","dis_cinder","dis_pillars"],
		["bull_leap","bull_rocks","bull_fury","bull_combo"], ["gerion_fakes","gerion_venom","gerion_dive"],
		["frozen_crown","black_frost","last_blizzard","judeca_air"],
	][GameState.level_index - 4]
	for key: String in test_patterns:
		actor.position.x = boss.position.x + 146.0
		boss._face_player()
		boss._attack = BOSSES.ATTACKS[key]
		boss._attack_type = boss._attack[2]
		boss._cast_key = key
		boss._enter(boss.State.WINDUP, boss._attack[5], "windup")
		_check(await _until(func(): return boss.state == boss.State.ACTIVE), "preparación y activación de " + key)
		var total_hits: int = boss._scheduled_hits.size()
		var expected: Array = boss.MOTION_CONTACTS.get(String(boss.sprite.animation), [])
		if not expected.is_empty() and total_hits > 0:
			await _until(func(): return boss._scheduled_hits.size() < total_hits)
			_check(boss.sprite.frame == int(expected[0]), "fotograma de contacto sincronizado en " + key)
			if "--capture-deep" in OS.get_cmdline_user_args():
				await _frames(6)
				await _capture("impact-" + key)
		_check(await _until(func(): return boss.state == boss.State.RECOVER), "impacto y recuperación de " + key)
	boss.phase = original_phase


func _capture(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://builds/deep-" + file + ".png")


func _spawn(circle: int) -> void:
	_level = (load(GameState.LEVEL_SCENES[circle]) as PackedScene).instantiate()
	_level.process_mode = Node.PROCESS_MODE_PAUSABLE
	get_tree().root.add_child(_level)
	get_tree().current_scene = _level


func _release() -> void:
	get_tree().paused = false
	get_tree().current_scene = self
	if is_instance_valid(_level):
		_level.queue_free()
	await get_tree().process_frame


func _frames(amount: int) -> void:
	for frame in amount:
		await get_tree().physics_frame


func _until(condition: Callable, limit := 240) -> bool:
	for index in limit:
		if condition.call():
			return true
		await get_tree().physics_frame
	return false


func _check(condition: bool, label: String) -> bool:
	if not condition:
		_failures += 1
		push_error("%s · círculo %d · %s" % [label, GameState.level_index + 1, GameState.selected_character])
	return condition
