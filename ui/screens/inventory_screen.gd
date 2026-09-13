class_name InventoryScreen
extends VBoxContainer

const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")

var app: Control
var active_category := "all"
var roulette_inventory: Dictionary = {}

func build(owner_app: Control, back_action: Callable, category: String = "all") -> void:
	app = owner_app
	active_category = category
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	_load_reward_sources()
	_build_fixed_header(back_action)
	_build_scrolling_collection()

func _load_reward_sources() -> void:
	var roulette_save := SaveDataService.new()
	roulette_save.load_state()
	roulette_inventory = Dictionary(roulette_save.state.get("inventory", {})).duplicate(true)

func _build_fixed_header(back_action: Callable) -> void:
	var top := HBoxContainer.new()
	top.name = "InventoryFixedHeader"
	top.custom_minimum_size.y = 58
	top.add_theme_constant_override("separation", 10)
	add_child(top)
	var back_button: Button = app._button("‹  VOLTAR", back_action, false, 135)
	back_button.name = "InventoryBackButton"
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back_button)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(titles)
	titles.add_child(app._label("MEU INVENTÁRIO", 29, app.COLOR_TEXT))
	titles.add_child(app._label("Equipamentos e recompensas da sua conta", 13, app.COLOR_MUTED))
	top.add_child(app._currency_chip())

func _build_scrolling_collection() -> void:
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.name = "InventoryScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	body.add_child(_summary_panel())
	body.add_child(_category_tabs())
	var entries := _owned_entries()
	if entries.is_empty():
		var empty_panel: PanelContainer = app._panel()
		empty_panel.custom_minimum_size.y = 170
		var empty_label: Label = app._label("Nenhum item adquirido nesta categoria.", 18, app.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_panel.add_child(empty_label)
		body.add_child(empty_panel)
	else:
		var grid := GridContainer.new()
		grid.name = "InventoryGrid"
		grid.columns = app._responsive_menu_columns()
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		body.add_child(grid)
		for entry: Dictionary in entries:
			grid.add_child(_item_card(entry))
	body.add_child(app._button("ABRIR CATÁLOGO DE EQUIPAMENTOS", app.show_shop, false))

func _summary_panel() -> PanelContainer:
	var panel: PanelContainer = app._panel()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var owned_cues := Array(SaveService.data.get("unlocked_cues", [])).size()
	var owned_visuals := Array(CosmeticManager.state.get("owned", [])).size() - 1
	var consumables := 0
	for powerup: Dictionary in GameContent.POWERUPS:
		consumables += SaveService.powerup_count(String(powerup.id))
	row.add_child(_summary_value("TACOS", owned_cues))
	row.add_child(_summary_value("VISUAIS", maxi(0, owned_visuals)))
	row.add_child(_summary_value("CONSUMÍVEIS", consumables))
	return panel

func _summary_value(title: String, value: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(app._label(str(value), 27, app.COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(app._label(title, 11, app.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return box

func _category_tabs() -> GridContainer:
	var tabs := GridContainer.new()
	tabs.columns = app._responsive_menu_columns()
	tabs.add_theme_constant_override("h_separation", 7)
	tabs.add_theme_constant_override("v_separation", 7)
	var definitions := [
		["all", "TUDO"], ["cues", "TACOS"], ["table", "MESAS"],
		["cloth", "TECIDOS"], ["balls", "BOLAS"], ["effects", "EFEITOS"],
		["powerups", "POWER-UPS"],
	]
	for definition: Array in definitions:
		var category_id := String(definition[0])
		var button: Button = app._button(String(definition[1]), app.show_inventory.bind(category_id), category_id == active_category, 125)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(button)
	return tabs

func _owned_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if active_category in ["all", "cues"]:
		for cue_data: Dictionary in GameContent.cues():
			if Array(SaveService.data.get("unlocked_cues", [])).has(String(cue_data.id)):
				result.append({"kind":"cue", "data":cue_data})
	for item_data: Dictionary in CosmeticData.ITEMS:
		var item_id := String(item_data.id)
		if item_id == "cue_equipment" or not CosmeticManager.is_owned(item_id):
			continue
		if active_category == "all" or _matches_cosmetic_category(item_data):
			result.append({"kind":"cosmetic", "data":item_data})
	if active_category in ["all", "powerups"]:
		for powerup: Dictionary in GameContent.POWERUPS:
			if SaveService.powerup_count(String(powerup.id)) > 0:
				result.append({"kind":"powerup", "data":powerup})
	return result

func _matches_cosmetic_category(item_data: Dictionary) -> bool:
	var item_category := String(item_data.category)
	if active_category == "effects":
		return item_category in ["shot_effect", "ball_effect", "pocket_effect", "trajectory"]
	return item_category == active_category

func _item_card(entry: Dictionary) -> PanelContainer:
	var kind := String(entry.kind)
	var item_data: Dictionary = entry.data
	var item_id := String(item_data.id)
	var panel: PanelContainer = app._panel()
	panel.custom_minimum_size = Vector2(190, 265)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	if kind == "cue":
		box.add_child(app._cue_preview(item_data, Vector2(160, 78)))
	else:
		var icon_color := Color(String(item_data.get("color", "#36d8e8"))) if kind == "powerup" else CosmeticData.rarity_color(String(item_data.get("rarity", "common")))
		box.add_child(app._label(String(item_data.get("icon", "◆")), 42, icon_color, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(app._label(String(item_data.name), 17, app.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var detail_text := _detail_text(kind, item_data)
	box.add_child(app._label(detail_text, 12, _detail_color(kind, item_data), HORIZONTAL_ALIGNMENT_CENTER))
	var description: Label = app._label(String(item_data.get("description", "Item adquirido.")), 12, app.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y = 48
	box.add_child(description)
	if int(roulette_inventory.get(item_id, 0)) > 0:
		box.add_child(app._label("RECOMPENSA DA ROLETA", 10, app.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	if kind == "cue":
		_add_cue_action(box, item_id)
	elif kind == "cosmetic":
		_add_cosmetic_action(box, item_id)
	return panel

func _detail_text(kind: String, item_data: Dictionary) -> String:
	if kind == "powerup":
		return "EM ESTOQUE · %d" % SaveService.powerup_count(String(item_data.id))
	if kind == "cue":
		return "EQUIPADO" if String(SaveService.data.selected_cue) == String(item_data.id) else String(item_data.rarity)
	return "EQUIPADO" if CosmeticManager.is_equipped(String(item_data.id)) else CosmeticData.rarity_label(String(item_data.rarity))

func _detail_color(kind: String, item_data: Dictionary) -> Color:
	if kind == "powerup" or (kind == "cue" and String(SaveService.data.selected_cue) == String(item_data.id)):
		return app.COLOR_CYAN
	if kind == "cosmetic":
		return app.COLOR_CYAN if CosmeticManager.is_equipped(String(item_data.id)) else CosmeticData.rarity_color(String(item_data.rarity))
	return Color(String(item_data.get("accent", "#36d8e8")))

func _add_cue_action(box: VBoxContainer, cue_id: String) -> void:
	var selected := String(SaveService.data.selected_cue) == cue_id
	var action: Button = app._button("EM USO" if selected else "EQUIPAR", _equip_cue.bind(cue_id), not selected, 150)
	action.disabled = selected
	box.add_child(action)

func _add_cosmetic_action(box: VBoxContainer, item_id: String) -> void:
	var equipped := CosmeticManager.is_equipped(item_id)
	var action: Button = app._button("EM USO" if equipped else "EQUIPAR", _equip_cosmetic.bind(item_id), not equipped, 150)
	action.disabled = equipped
	box.add_child(action)

func _equip_cue(cue_id: String) -> void:
	if SaveService.select_cue(cue_id):
		app.current_cue = GameContent.cue(cue_id)
		app.show_inventory(active_category)

func _equip_cosmetic(item_id: String) -> void:
	if CosmeticManager.equip(item_id):
		app.show_inventory(active_category)
