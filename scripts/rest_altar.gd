extends CanvasLayer

var _weapons: OptionButton
var _status: Label
var _balance: Label
var _life: Label
var _caption: Label
var _current_weapon: Label
var _current_armor: Label
var _benefit: Label
var _details: Label
var _icon: TextureRect
var _confirm: Button
var _cancel: Button
var _target := ""
var _mode := ""
var _quote: Dictionary
var _previous_pause := false
var _root: ColorRect
var _forge: PanelContainer
var _weapon_action: Button
var _armor_action: Button
var _skill_action: Button
var _equipment: HBoxContainer
var _techniques: OptionButton
var _slot_options: OptionButton
var _equip_row: HBoxContainer
var _equip: Button
var _skill_ids: Array
var _potion_panel: PanelContainer
var _potion_balance: Label
var _potion_header: Label
var _potion_actions: Array[Button] = []
var _potion_counts: Array[Label] = []
var _potion_prices: Array[Label] = []
var _potion_shop_button: Button
var _potion_inventory_button: Button


func open_sanctuary(id: String) -> void:
	_target = id
	var stack := _panel(Vector2(558, 342), "Altar de descanso", "◆   SANTUARIO INFERNAL   ◆")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size.y = 219
	stack.add_child(row)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size.x = 140
	menu.add_theme_constant_override("separation", 3)
	row.add_child(menu)
	var restore := _button(menu, "Descansar", "RestoreSanctuary")
	restore.tooltip_text = "Restaura toda la vida gratis y guarda la partida."
	restore.pressed.connect(_rest)
	_weapon_action = _button(menu, "Mejorar armas", "UpgradeSanctuary")
	_weapon_action.pressed.connect(_select.bind("weapon"))
	_armor_action = _button(menu, "Mejorar armadura", "UpgradeArmor")
	_armor_action.pressed.connect(_select.bind("armor"))
	_skill_action = _button(menu, "Mejorar habilidades", "UpgradeSkills")
	_skill_action.pressed.connect(_select.bind("skill"))
	_button(menu, "Guardar progreso", "SaveSanctuary").pressed.connect(func():
		var saved := GameState.save_game()
		_update("Progreso guardado. Descansa para actualizar el punto de retorno." if saved else "No se pudo guardar la partida.")
		Sfx.play("ui/save" if saved else "ui/error")
	)
	_potion_shop_button = _button(menu, "Comprar pociones", "PotionShop")
	_potion_shop_button.pressed.connect(_select.bind("potion_shop"))
	_potion_inventory_button = _button(menu, "Consultar inventario", "PotionInventory")
	_potion_inventory_button.pressed.connect(_select.bind("potion_inventory"))
	_button(menu, "Salir", "CloseSanctuary").pressed.connect(_close)
	for control: Button in menu.get_children():
		control.custom_minimum_size.y = 24
		control.add_theme_font_size_override("font_size", 11)
	_build_forge(row)
	_build_potions(row)
	_status = _label("", 11, UIStyle.GOLD)
	stack.add_child(_status)
	_update("Descansar restaura la vida y guarda el progreso.")
	restore.grab_focus()
	Sfx.set_resting(self, true)
	Sfx.play("relic_altar")


func _build_forge(row: HBoxContainer) -> void:
	_forge = PanelContainer.new()
	_forge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stone := UIStyle.box(Color("#211219"), Color("#70543b"), 1, 2)
	stone.set_content_margin_all(9)
	_forge.add_theme_stylebox_override("panel", stone)
	row.add_child(_forge)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 4)
	_forge.add_child(details)
	var resources := HBoxContainer.new()
	details.add_child(resources)
	_balance = _label("", 12, UIStyle.GOLD)
	_balance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_life = _label("", 11, UIStyle.BONE)
	_life.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var soul := TextureRect.new()
	soul.texture = FX.soul_icon()
	soul.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	soul.custom_minimum_size = Vector2(18,18)
	resources.add_child(soul)
	resources.add_child(_balance)
	resources.add_child(_life)
	details.add_child(HSeparator.new())
	_equipment = HBoxContainer.new()
	_equipment.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_child(_equipment)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(28, 28)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_equipment.add_child(_icon)
	var summary := VBoxContainer.new()
	_equipment.add_child(summary)
	_current_weapon = _label("", 12, Color("#e7d6b6"))
	_current_armor = _label("", 11, UIStyle.BONE)
	summary.add_child(_current_weapon)
	summary.add_child(_current_armor)
	_caption = _label("", 10, UIStyle.GOLD)
	details.add_child(_caption)
	_weapons = OptionButton.new()
	_weapons.name = "SanctuaryWeapons"
	_weapons.custom_minimum_size.y = 22
	var total := 1
	for index in total:
		_weapons.add_item(String(GameState.get_weapon(index).name).capitalize(), index)
	_weapons.select(GameState.weapon_index)
	_weapons.item_selected.connect(func(_index: int) -> void: _update(""))
	details.add_child(_weapons)
	_techniques = OptionButton.new()
	_techniques.name = "SanctuaryTechniques"
	_techniques.custom_minimum_size.y = 22
	var catalog := GameState.SKILLS.for_hero(GameState.selected_character)
	_skill_ids = catalog.keys()
	for id in _skill_ids:
		_techniques.add_item(catalog[id].name)
	_techniques.select(0)
	_techniques.item_selected.connect(func(_index: int) -> void: _update(""))
	details.add_child(_techniques)
	_benefit = _label("", 12, UIStyle.BONE)
	details.add_child(_benefit)
	_details = _label("", 9, UIStyle.DIM)
	details.add_child(_details)
	_equip_row = HBoxContainer.new()
	details.add_child(_equip_row)
	_slot_options = OptionButton.new()
	_slot_options.name = "SkillSlot"
	_slot_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for slot in GameState.SKILLS.ACTIONS.size():
		_slot_options.add_item("Espacio %d · %s / %s" % [slot + 1, GameState.SKILLS.KEY_HINTS[slot], GameState.SKILLS.PAD_HINTS[slot]])
	_slot_options.item_selected.connect(func(_index: int) -> void: _update(""))
	_equip_row.add_child(_slot_options)
	_equip = UIStyle.button("Equipar", 86, 23)
	_equip.name = "EquipSkill"
	_equip.pressed.connect(_change_skill_slot)
	_equip_row.add_child(_equip)
	var actions := HBoxContainer.new()
	details.add_child(actions)
	_cancel = UIStyle.button("Cancelar", 88, 25)
	_cancel.pressed.connect(_back)
	actions.add_child(_cancel)
	_confirm = UIStyle.button("Confirmar compra", 136, 25)
	_confirm.name = "ConfirmUpgrade"
	_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm.pressed.connect(_purchase)
	actions.add_child(_confirm)


func _build_potions(row: HBoxContainer) -> void:
	_potion_panel = PanelContainer.new()
	_potion_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border := UIStyle.box(Color("#211219"), Color("#70543b"), 1, 2)
	border.set_content_margin_all(8)
	_potion_panel.add_theme_stylebox_override("panel", border)
	row.add_child(_potion_panel)
	var stack := VBoxContainer.new()
	_potion_panel.add_child(stack)
	var header := HBoxContainer.new()
	stack.add_child(header)
	_potion_header = _label("", 12, UIStyle.BONE)
	_potion_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_potion_header)
	var soul := TextureRect.new()
	soul.texture = FX.soul_icon()
	soul.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	soul.custom_minimum_size = Vector2(18,18)
	header.add_child(soul)
	_potion_balance = _label("", 11, UIStyle.GOLD)
	header.add_child(_potion_balance)
	for id in GameState.POTIONS.ITEMS.size():
		var item: Dictionary = GameState.POTIONS.ITEMS[id]
		stack.add_child(HSeparator.new())
		var entry := HBoxContainer.new()
		stack.add_child(entry)
		var icon := TextureRect.new()
		icon.texture = GameState.POTIONS.icon(id)
		icon.custom_minimum_size = Vector2(44,44)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		entry.add_child(icon)
		var count := UIStyle.label("", 10, UIStyle.BONE, HORIZONTAL_ALIGNMENT_RIGHT)
		count.position = Vector2(0, 29)
		count.size = Vector2(44, 15)
		count.add_theme_constant_override("outline_size", 4)
		icon.add_child(count)
		_potion_counts.append(count)
		var detail := VBoxContainer.new()
		detail.add_theme_constant_override("separation", 1)
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.add_child(detail)
		var title := _label(item.name, 11, item.tint)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		detail.add_child(title)
		var description := _label(item.effect, 9, UIStyle.BONE)
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(description)
		var price := _label("%d almas" % item.price, 9, UIStyle.GOLD)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		detail.add_child(price)
		_potion_prices.append(price)
		var action := UIStyle.button("", 83, 25)
		action.name = "PotionAction%d" % id
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		entry.add_child(action)
		action.pressed.connect(_potion_action.bind(id))
		_potion_actions.append(action)
	_button(stack, "Volver", "ClosePotions").pressed.connect(_back)


func _potion_action(id: int) -> void:
	if _mode == "potion_inventory":
		GameState.select_potion(id)
		_update("Poción equipada.")
		Sfx.play("ui/confirm")
		return
	if not GameState.purchase_potion(id):
		_update("Compra no disponible.")
		Sfx.play("ui/error")
		return
	_update("Poción guardada en el inventario.")
	Sfx.play("ui/confirm")


func _update_potions() -> void:
	var shopping := _mode == "potion_shop"
	_potion_header.text = "BOTICARIO" if shopping else "INVENTARIO"
	_potion_balance.text = "Almas %d" % GameState.souls
	for id in _potion_actions.size():
		var item: Dictionary = GameState.POTIONS.ITEMS[id]
		var stock: int = GameState.potions[id]
		_potion_counts[id].text = "×%d" % stock
		_potion_counts[id].get_parent().modulate.a = 1.0 if stock > 0 else 0.55
		_potion_prices[id].visible = shopping
		var selected := GameState.selected_potion == id
		_potion_actions[id].text = "Comprar" if shopping else ("Equipada" if selected else "Equipar")
		_potion_actions[id].disabled = GameState.souls < item.price if shopping else selected


func _select(mode: String) -> void:
	_mode = mode
	_update("")
	Sfx.play("click")
	if _potion_panel.visible:
		var action := _potion_actions[GameState.selected_potion]
		if not action.disabled:
			action.grab_focus()
		else:
			_potion_panel.find_child("ClosePotions", true, false).grab_focus()
	elif _weapons.visible:
		_weapons.grab_focus()
	elif _techniques.visible:
		_techniques.grab_focus()
	else:
		_cancel.grab_focus()


func _back() -> void:
	Sfx.play("ui/cancel")
	var button := _skill_action if _mode == "skill" else (_armor_action if _mode == "armor" else _weapon_action)
	if _mode == "potion_shop":
		button = _potion_shop_button
	elif _mode == "potion_inventory":
		button = _potion_inventory_button
	_mode = ""
	_update("")
	button.grab_focus()


func _purchase() -> void:
	if _mode.is_empty() or _confirm.disabled or _quote.is_empty():
		return
	if _mode == "skill":
		var success := GameState.upgrade_skill(_target, _skill_ids[_techniques.selected], _quote.rank, _quote.cost)
		if success:
			_mode = ""
			Sfx.play("ui/technique")
			var frame := _forge.get_global_rect()
			FX.spark(_root, frame.end - Vector2(17, 12), Color("#b89be3"), 9)
		_update("Técnica guardada." if success else "La compra no se realizó. Revisa la ofrenda.")
		if success:
			_skill_action.grab_focus()
		else:
			Sfx.play("ui/error")
		return
	var weapon_purchase := _mode == "weapon"
	var quote := _quote
	_mode = ""
	_quote = {}
	_confirm.disabled = true
	var success := GameState.upgrade_weapon(_target, _weapons.selected, quote.rank, quote.cost) if weapon_purchase else GameState.upgrade_armor(_target, quote.rank, quote.cost)
	if success:
		Sfx.play("ui/weapon" if weapon_purchase else "ui/armor")
		FX.spark(_root, _forge.get_global_rect().get_center(), Color("#f0bd78"), 13)
	else:
		Sfx.play("ui/error")
	_update("Mejora guardada." if success else "La compra no se realizó. Vuelve a consultar la mejora.")
	var action := _weapon_action if weapon_purchase else _armor_action
	action.grab_focus()


func _change_skill_slot() -> void:
	var slot := _slot_options.selected
	var id: String = _skill_ids[_techniques.selected]
	var remove: bool = GameState.skill_slots()[slot] == id
	var saved := GameState.equip_skill(_target, "" if remove else id, slot)
	Sfx.play("ui/confirm" if saved else "ui/error")
	_update("Configuración guardada." if saved else "No se pudo guardar la configuración.")


func _rest() -> void:
	if not GameState.restore_at_sanctuary(_target):
		_update("No se pudo guardar la partida.")
		Sfx.play("ui/error")
		return
	_update("Vida completa · Progreso guardado")
	Sfx.play("ui/rest")
	_play_rest_effect()


func _play_rest_effect() -> void:
	await get_tree().process_frame
	if is_queued_for_deletion():
		return
	FX.spark(_root, _forge.get_global_rect().get_center(), Color("#c6d497"), 9)
	var flash := ColorRect.new()
	flash.color = Color("#d9eda0")
	flash.modulate.a = 0.0
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(flash)
	var bounds := _forge.get_global_rect()
	flash.position = bounds.position
	flash.size = bounds.size
	var glow := flash.create_tween()
	glow.tween_property(flash, "modulate:a", 0.11, 0.10)
	glow.tween_property(flash, "modulate:a", 0.0, 0.48)
	glow.tween_callback(flash.queue_free)


func read(title: String, inscription: String) -> void:
	var stack := _panel(Vector2(386, 196), title, "INSCRIPCIÓN")
	var body := _label(inscription, 17, UIStyle.BONE)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.y = 75
	stack.add_child(body)
	var done := _button(stack, "Cerrar", "CloseInscription")
	done.pressed.connect(_close)
	done.grab_focus()
	Sfx.play("relic_altar")


func _panel(dimensions: Vector2, title: String, subtitle: String) -> VBoxContainer:
	layer = 109
	process_mode = Node.PROCESS_MODE_ALWAYS
	_previous_pause = get_tree().paused
	get_tree().paused = true
	_root = ColorRect.new()
	_root.color = Color(0.028, 0.016, 0.025, 0.83)
	_root.theme = UIStyle.make_theme()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := Panel.new()
	var border := UIStyle.box(Color("#141015"), Color("#917451"), 2, 4)
	panel.add_theme_stylebox_override("panel", border)
	panel.custom_minimum_size = dimensions
	_root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position -= dimensions * 0.5
	panel.size = dimensions
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	panel.add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 22
	stack.offset_right = -22
	stack.offset_top = 8
	stack.offset_bottom = -8
	stack.add_child(_label(subtitle, 10, UIStyle.GOLD))
	var heading := InfernoStyle.lettering(title, 31, Color("#e9dbc5"), true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)
	var line := HSeparator.new()
	stack.add_child(line)
	_root.modulate.a = 0.0
	create_tween().set_ignore_time_scale().tween_property(_root, "modulate:a", 1.0, 0.20)
	return stack


func _label(content: String, size: int, tint: Color) -> Label:
	var label := InfernoStyle.lettering(content, size, tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.y = size + 4
	return label


func _button(stack: VBoxContainer, text: String, id: String) -> Button:
	var button := UIStyle.button(text, 0, 28)
	button.name = id
	stack.add_child(button)
	return button


func _update(message: String) -> void:
	_status.text = message
	_potion_panel.visible = _mode in ["potion_shop", "potion_inventory"]
	_forge.visible = not _potion_panel.visible
	if _potion_panel.visible:
		_update_potions()
		return
	var index := _weapons.selected
	var weapon := GameState.get_weapon(index)
	var weapon_offer := GameState.weapon_quote(index)
	var armor_offer := GameState.armor_quote()
	_balance.text = "Almas  %d" % GameState.souls
	_life.text = "VIDA  %d / %d" % [roundi(GameState.health), GameState.MAX_HEALTH]
	_icon.texture = load(weapon.icon)
	_current_weapon.text = "%s +%d · %.1f de daño" % [String(weapon.name).capitalize(), weapon_offer.rank, weapon_offer.current]
	_current_armor.text = "Armadura +%d · %d %% de protección" % [armor_offer.rank, roundi(armor_offer.current * 100)]
	_weapons.visible = _mode == "weapon" and GameState.selected_character == GameState.KAEL
	_techniques.visible = _mode == "skill"
	_equip_row.visible = _techniques.visible and GameState.selected_character == GameState.KAEL
	_equipment.visible = not _techniques.visible
	_cancel.visible = not _mode.is_empty()
	_confirm.visible = _cancel.visible
	_status.text = message
	if _mode == "skill":
		_update_skills()
		return
	_caption.text = "FORJA DE ARMAS" if _mode == "weapon" else ("REFUERZO DE ARMADURA" if _mode == "armor" else "OFRENDAS DE FORJA")
	_quote = weapon_offer if _mode == "weapon" else armor_offer
	_confirm.disabled = _quote.cost <= 0 or GameState.souls < _quote.cost
	_confirm.text = _offer_label()
	_details.text = ""
	if _mode.is_empty():
		_quote = {}
		var seal_count := GameState.relics.size()
		_benefit.text = "%d %s · %d %s" % [
			GameState.embers, "ascua" if GameState.embers == 1 else "ascuas",
			seal_count, "sello" if seal_count == 1 else "sellos"]
	elif _quote.cost == 0:
		_benefit.text = "Rango %d / %d" % [_quote.rank, _quote.max_rank]
		if _quote.rank < _quote.max_rank:
			_details.text = "Rango %d disponible en %s." % [_quote.rank + 1, InfernoStory.CIRCLES[_quote.required_circle].name]
	elif _mode == "weapon":
		_benefit.text = "Rango %d → %d  ·  %.1f → %.1f de daño" % [_quote.rank, _quote.rank + 1, _quote.current, _quote.next]
		_details.text = "Daño base %.1f · +%d %% por rango" % [_quote.base, roundi(GameState.ECONOMY.damage_per_rank * 100)]
	else:
		_benefit.text = "Rango %d → %d  ·  %d %% → %d %% de protección" % [_quote.rank, _quote.rank + 1, roundi(_quote.current * 100), roundi(_quote.next * 100)]
		if GameState.embers > 0:
			_details.text = "Se aplicará un ascua de forja para reducir el coste."
	_confirm.tooltip_text = "Almas insuficientes." if _confirm.visible and _quote.cost > GameState.souls else ""


func _update_skills() -> void:
	var id: String = _skill_ids[_techniques.selected]
	var catalog := GameState.SKILLS.for_hero(GameState.selected_character)
	var skill: Dictionary = catalog[id]
	var slots := GameState.skill_slots()
	for item in _skill_ids.size():
		var item_id: String = _skill_ids[item]
		var name: String = catalog[item_id].name
		var rank := GameState.skill_rank(item_id)
		_techniques.set_item_text(item, "%s · Rango %d" % [name, rank])
	_quote = GameState.skill_quote(id)
	var mounted := slots.find(id)
	_caption.text = "TÉCNICAS" if mounted < 0 else "TÉCNICAS  ·  EQUIPADA EN ESPACIO %d" % (mounted + 1)
	_benefit.text = "Rango %d / %d · %.1f de daño por golpe" % [_quote.rank, _quote.max_rank, _quote.current]
	if _quote.cost > 0:
		_benefit.text = "Rango %d → %d · %.1f → %.1f de daño" % [_quote.rank, _quote.rank + 1, _quote.current, _quote.next]
	_details.text = "%s\n%.1f de energía · %.2f s de reutilización" % [skill.hint, _quote.energy, _quote.cooldown]
	_confirm.text = _offer_label()
	_confirm.disabled = _quote.cost <= 0 or GameState.souls < _quote.cost
	_confirm.tooltip_text = "Almas insuficientes." if _quote.cost > GameState.souls else ""
	_equip.disabled = false
	_equip.text = "Quitar" if mounted == _slot_options.selected else "Equipar"


func _offer_label() -> String:
	if _quote.cost > 0:
		return "Confirmar · %d almas" % _quote.cost
	if _quote.rank >= _quote.max_rank:
		return "Nivel máximo"
	return "Desde " + String(InfernoStory.CIRCLES[_quote.required_circle].name)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _confirm != null and _confirm.visible and _confirm.disabled and _quote.get("cost", 0) > GameState.souls:
			if _confirm.get_global_rect().has_point(event.position):
				Sfx.play("ui/error")
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("dash"):
			Input.action_release("dash")
		if _mode.is_empty():
			_close()
		else:
			_back()


func _close() -> void:
	if is_queued_for_deletion():
		return
	Sfx.set_resting(self, false)
	Sfx.play("ui/cancel")
	_root.hide()
	get_tree().paused = _previous_pause
	queue_free()
