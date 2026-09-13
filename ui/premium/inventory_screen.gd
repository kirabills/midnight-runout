class_name PremiumInventoryScreen
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const COSMETIC_PREVIEW := preload("res://ui/cosmetic_preview.gd")

var _host: Control
var _active_category := "cues"
var _focus_id := ""

func build(host: Control, category: String = "cues", focus_id: String = "") -> void:
	_host = host
	_active_category = _normalize_category(category)
	_focus_id = focus_id
	name = "PremiumInventoryScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override("separation", 7)
	add_child(SHELL.header(host, MOBILE_UI.is_compact(host.get_viewport_rect().size)))
	var tabs_data: Array[Dictionary] = [
		{"id":&"cues", "label":"TACOS", "action":Callable(host, "show_inventory").bind("cues", "")},
		{"id":&"table", "label":"MESAS", "action":Callable(host, "show_inventory").bind("table", "")},
		{"id":&"balls", "label":"BOLAS", "action":Callable(host, "show_inventory").bind("balls", "")},
		{"id":&"effects", "label":"EFEITOS", "action":Callable(host, "show_inventory").bind("effects", "")},
		{"id":&"cosmetics", "label":"COSMÉTICOS", "action":Callable(host, "show_inventory").bind("cosmetics", "")},
	]
	add_child(SHELL.tabs(host, tabs_data, StringName(_active_category)))
	if _active_category == "cues":
		_build_cues()
	else:
		_build_cosmetics()
	add_child(SHELL.bottom_navigation(host, &"inventory"))
	MOBILE_UI.enforce_touch_targets(self)

func _build_cues() -> void:
	var owned_ids: Array = SaveService.data.get("unlocked_cues", [])
	var owned_cues: Array[Dictionary] = []
	for cue_data: Dictionary in GameContent.cues():
		if owned_ids.has(String(cue_data.get("id", ""))):
			owned_cues.append(cue_data)
	var selected_id := _focus_id if owned_ids.has(_focus_id) else String(SaveService.data.get("selected_cue", "aurora"))
	if not owned_ids.has(selected_id) and not owned_cues.is_empty():
		selected_id = String(owned_cues[0].get("id", ""))
	var content := HBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	add_child(content)
	var catalog: ScrollContainer = TOUCH_SCROLL.new()
	catalog.name = "InventoryScroll"
	catalog.custom_minimum_size.x = 590
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	catalog.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	catalog.follow_focus = true
	content.add_child(catalog)
	var grid := GridContainer.new()
	grid.name = "InventoryGrid"
	grid.columns = 4 if _host.get_viewport_rect().size.x >= 1180.0 else 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	catalog.add_child(grid)
	for cue_data: Dictionary in owned_cues:
		grid.add_child(_cue_card(cue_data, selected_id))
	if owned_cues.is_empty():
		content.add_child(_empty_collection("Você ainda não possui tacos.", "cues"))
	else:
		content.add_child(_cue_detail(GameContent.cue(selected_id)))

func _cue_card(cue_data: Dictionary, selected_id: String) -> PanelContainer:
	var cue_id := String(cue_data.get("id", ""))
	var selected := cue_id == selected_id
	var equipped := cue_id == String(SaveService.data.get("selected_cue", ""))
	var accent := Color(String(cue_data.get("accent", "#18df78")))
	var card := SHELL.panel(accent, selected, 10)
	card.custom_minimum_size = Vector2(135, 178)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	var preview_value: Variant = _host.call("_cue_preview", cue_data, Vector2(112, 72))
	var preview := preview_value as Control
	if preview != null:
		box.add_child(preview)
	box.add_child(SHELL.label(String(cue_data.get("name", "Taco")), 12, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.label("EQUIPADO" if equipped else String(cue_data.get("rarity", "")), 9, SHELL.COLOR_GREEN if equipped else accent, HORIZONTAL_ALIGNMENT_CENTER))
	var choose := SHELL.button("VER", Callable(_host, "show_inventory").bind("cues", cue_id), selected)
	choose.custom_minimum_size.y = 43
	choose.disabled = selected
	box.add_child(choose)
	return card

func _cue_detail(cue_data: Dictionary) -> PanelContainer:
	var accent := Color(String(cue_data.get("accent", "#f1c55b")))
	var card := SHELL.panel(accent, true)
	card.name = "InventoryDetailPanel"
	card.custom_minimum_size.x = 390
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var cue_id := String(cue_data.get("id", ""))
	var equipped := cue_id == String(SaveService.data.get("selected_cue", ""))
	var title_row := HBoxContainer.new()
	box.add_child(title_row)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(titles)
	titles.add_child(SHELL.label(String(cue_data.get("name", "Taco")), 24, SHELL.COLOR_TEXT))
	titles.add_child(SHELL.label(String(cue_data.get("rarity", "")), 12, accent))
	title_row.add_child(SHELL.label("✓ EQUIPADO" if equipped else "ADQUIRIDO", 10, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_RIGHT))
	var preview_value: Variant = _host.call("_cue_preview", cue_data, Vector2(350, 136))
	var preview := preview_value as Control
	if preview != null:
		box.add_child(preview)
	var description := SHELL.label(String(cue_data.get("description", "")), 11, SHELL.COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(description)
	_add_attribute(box, "FORÇA", float(cue_data.get("power", 1.0)))
	_add_attribute(box, "PRECISÃO", float(cue_data.get("aim", 1.0)))
	_add_attribute(box, "CONTROLE", float(cue_data.get("control", 1.0)))
	_add_attribute(box, "EFEITO", float(cue_data.get("spin", 1.0)))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	if equipped:
		var equipped_button := SHELL.button("TACO EQUIPADO", func() -> void: return, true)
		equipped_button.disabled = true
		box.add_child(equipped_button)
	else:
		box.add_child(SHELL.button("EQUIPAR", Callable(_host, "_equip_cue").bind(cue_id), true))
	return card

func _add_attribute(parent: VBoxContainer, title_text: String, raw_value: float) -> void:
	var normalized := clampf((raw_value - 0.75) / 0.5, 0.0, 1.0)
	var row := HBoxContainer.new()
	parent.add_child(row)
	var title := SHELL.label(title_text, 10, SHELL.COLOR_MUTED)
	title.custom_minimum_size.x = 78
	row.add_child(title)
	row.add_child(SHELL.progress_bar(normalized, SHELL.COLOR_GREEN, 9))
	row.add_child(SHELL.label(str(roundi(normalized * 100.0)), 10, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_RIGHT))

func _build_cosmetics() -> void:
	var content := HBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	add_child(content)
	var catalog: ScrollContainer = TOUCH_SCROLL.new()
	catalog.name = "InventoryScroll"
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(catalog)
	var grid := GridContainer.new()
	grid.name = "InventoryGrid"
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	catalog.add_child(grid)
	var shown := 0
	for item_data: Dictionary in CosmeticData.ITEMS:
		if not _matches_category(String(item_data.get("category", ""))):
			continue
		if not CosmeticManager.is_owned(String(item_data.get("id", ""))):
			continue
		grid.add_child(_cosmetic_card(item_data))
		shown += 1
	if shown == 0:
		content.add_child(_empty_collection("Você ainda não possui itens nesta categoria.", _shop_category()))

func _cosmetic_card(item_data: Dictionary) -> PanelContainer:
	var item_id := String(item_data.get("id", ""))
	var equipped := CosmeticManager.is_equipped(item_id)
	var accent := CosmeticData.rarity_color(String(item_data.get("rarity", "common")))
	var card := SHELL.panel(accent, equipped, 10)
	card.custom_minimum_size = Vector2(165, 202)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(_cosmetic_preview(item_data, Vector2(145, 82)))
	box.add_child(SHELL.label(String(item_data.get("name", "Visual")), 13, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.label("EQUIPADO" if equipped else CosmeticData.rarity_label(String(item_data.get("rarity", "common"))), 9, SHELL.COLOR_GREEN if equipped else accent, HORIZONTAL_ALIGNMENT_CENTER))
	if not equipped:
		box.add_child(SHELL.button("EQUIPAR", Callable(_host, "_equip_cosmetic").bind(item_id, _active_category), true))
	return card

func _cosmetic_preview(item_data: Dictionary, minimum_size: Vector2) -> Control:
	var preview: Control = COSMETIC_PREVIEW.new()
	preview.custom_minimum_size = minimum_size
	preview.call("configure", item_data)
	return preview

func _empty_collection(message: String, shop_category: String) -> PanelContainer:
	var empty := SHELL.panel(SHELL.COLOR_GOLD)
	empty.custom_minimum_size.x = 390
	empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	empty.add_child(box)
	box.add_child(SHELL.label("COLEÇÃO VAZIA", 19, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.label(message, 12, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.button("IR PARA A LOJA", Callable(_host, "show_shop").bind("", shop_category), true, 190))
	return empty

func _matches_category(item_category: String) -> bool:
	if _active_category == "effects":
		return item_category in ["shot_effect", "ball_effect", "pocket_effect", "trajectory"]
	if _active_category == "cosmetics":
		return item_category == "cloth"
	return item_category == _active_category

func _normalize_category(value: String) -> String:
	if value in ["cues", "table", "balls", "effects", "cosmetics"]:
		return value
	return "cues"

func _shop_category() -> String:
	return "cosmetics" if _active_category in ["effects", "cosmetics"] else _active_category
