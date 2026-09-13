class_name PremiumShopScreen
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const COSMETIC_PREVIEW := preload("res://ui/cosmetic_preview.gd")
const PAGE_SIZE := 15

var _host: Control
var _category := "featured"
var _focus_id := ""
var _products: Array[Dictionary] = []
var _page_index := 0
var _screen_scroll: ScrollContainer
var _catalog_grid: GridContainer
var _catalog_count_label: Label
var _previous_page_button: Button
var _next_page_button: Button

func build(host: Control, focus_id: String = "", category: String = "featured") -> void:
	_host = host
	_category = _normalize_category(category)
	_focus_id = focus_id
	_products = _products_for_category(_category)
	if _products.is_empty():
		_category = "featured"
		_products = _products_for_category(_category)
	if _focus_id.is_empty() or not _contains_product(_focus_id):
		_focus_id = String(_products[0].get("id", "")) if not _products.is_empty() else ""
	_page_index = _product_page(_focus_id)
	name = "PremiumShopScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override("separation", 7)
	_screen_scroll = TOUCH_SCROLL.new()
	_screen_scroll.name = "ShopScreenScroll"
	_screen_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_screen_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_screen_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_screen_scroll.follow_focus = true
	add_child(_screen_scroll)
	var body := VBoxContainer.new()
	body.name = "ShopScreenBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 7)
	_screen_scroll.add_child(body)
	body.add_child(SHELL.header(host, MOBILE_UI.is_compact(host.get_viewport_rect().size)))
	var tabs_data: Array[Dictionary] = [
		{"id":&"featured", "label":"DESTAQUES", "action":Callable(host, "show_shop").bind("", "featured")},
		{"id":&"cues", "label":"TACOS", "action":Callable(host, "show_shop").bind("", "cues")},
		{"id":&"cosmetics", "label":"COSMÉTICOS", "action":Callable(host, "show_shop").bind("", "cosmetics")},
		{"id":&"table", "label":"MESAS", "action":Callable(host, "show_shop").bind("", "table")},
		{"id":&"balls", "label":"BOLAS", "action":Callable(host, "show_shop").bind("", "balls")},
		{"id":&"others", "label":"OUTROS", "action":Callable(host, "show_shop").bind("", "others")},
	]
	body.add_child(SHELL.tabs(host, tabs_data, StringName(_category)))
	body.add_child(_featured_banner())
	var content := HBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	body.add_child(content)
	content.add_child(_catalog())
	content.add_child(_detail())
	add_child(SHELL.bottom_navigation(host, &"shop"))
	MOBILE_UI.enforce_touch_targets(self)

func _featured_banner() -> PanelContainer:
	var banner := SHELL.panel(SHELL.COLOR_GOLD, true)
	banner.name = "ShopFeaturedBanner"
	banner.custom_minimum_size.y = 72
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	banner.add_child(row)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	var banner_copy := _category_banner_copy()
	copy.add_child(SHELL.label(String(banner_copy.get("eyebrow", "COLEÇÃO EM DESTAQUE")), 11, SHELL.COLOR_GOLD))
	copy.add_child(SHELL.label(String(banner_copy.get("title", "EQUIPAMENTOS PROFISSIONAIS")), 25, SHELL.COLOR_TEXT))
	copy.add_child(SHELL.label(String(banner_copy.get("description", "Visual e desempenho integrados ao jogo.")), 11, SHELL.COLOR_MUTED))
	row.add_child(SHELL.label(String(banner_copy.get("status", "CATÁLOGO COMPLETO")), 12, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_RIGHT))
	row.add_child(SHELL.button("VER INVENTÁRIO", Callable(_host, "show_inventory"), false, 180))
	return banner

func _category_banner_copy() -> Dictionary:
	match _category:
		"cues", "featured":
			return {"eyebrow":"COLEÇÃO EM DESTAQUE", "title":"TACOS PROFISSIONAIS", "description":"Desempenho real, identidade premium e progressão permanente.", "status":"COLEÇÃO  %d / %d" % [Array(SaveService.data.get("unlocked_cues", [])).size(), GameContent.cues().size()]}
		"table":
			return {"eyebrow":"ESTRUTURA E ACABAMENTO", "title":"MESAS DE CAMPEONATO", "description":"Veja o chassi real combinado com seu ambiente e tecido atual.", "status":"6 MODELOS"}
		"balls":
			return {"eyebrow":"MATERIAL E LEGIBILIDADE", "title":"COLEÇÕES DE BOLAS", "description":"Shaders, reflexos e iluminação iguais aos usados durante a partida.", "status":"6 COLEÇÕES"}
		"cosmetics":
			return {"eyebrow":"PERSONALIZAÇÃO VISUAL", "title":"TECIDOS E EFEITOS", "description":"Cada preview reproduz o evento e o acabamento dentro da partida.", "status":"CATÁLOGO COMPLETO"}
		_:
			return {"eyebrow":"VANTAGEM PARA A PRÓXIMA TACADA", "title":"POWER-UPS", "description":"Ícones fiéis às três funções consumíveis usadas durante a partida.", "status":"3 POWER-UPS"}

func _catalog() -> VBoxContainer:
	var catalog := VBoxContainer.new()
	catalog.name = "ShopCatalog"
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog.add_theme_constant_override("separation", 6)
	var pager := HBoxContainer.new()
	pager.name = "ShopCatalogPager"
	pager.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pager.add_theme_constant_override("separation", 7)
	catalog.add_child(pager)
	_catalog_count_label = SHELL.label("", 10, SHELL.COLOR_MUTED)
	_catalog_count_label.name = "ShopCatalogCountLabel"
	_catalog_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pager.add_child(_catalog_count_label)
	_previous_page_button = SHELL.button("‹ ANTERIOR", Callable(self, "_change_page").bind(-1), false, 112)
	_previous_page_button.name = "ShopPreviousPageButton"
	_previous_page_button.tooltip_text = "Página anterior"
	pager.add_child(_previous_page_button)
	_next_page_button = SHELL.button("PRÓXIMA ›", Callable(self, "_change_page").bind(1), false, 112)
	_next_page_button.name = "ShopNextPageButton"
	_next_page_button.tooltip_text = "Próxima página"
	pager.add_child(_next_page_button)
	_catalog_grid = GridContainer.new()
	_catalog_grid.name = "ShopProductGrid"
	var viewport_width := _host.get_viewport_rect().size.x
	_catalog_grid.columns = 5 if viewport_width >= 1100.0 else (3 if viewport_width >= 800.0 else 2)
	_catalog_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_grid.add_theme_constant_override("h_separation", 7)
	_catalog_grid.add_theme_constant_override("v_separation", 7)
	catalog.add_child(_catalog_grid)
	_rebuild_catalog_page()
	return catalog

func _change_page(direction: int) -> void:
	var page_count := maxi(1, ceili(float(_products.size()) / float(PAGE_SIZE)))
	_page_index = clampi(_page_index + direction, 0, page_count - 1)
	_rebuild_catalog_page()

func _rebuild_catalog_page() -> void:
	if _catalog_grid == null:
		return
	for child: Node in _catalog_grid.get_children():
		_catalog_grid.remove_child(child)
		child.queue_free()
	var page_count := maxi(1, ceili(float(_products.size()) / float(PAGE_SIZE)))
	_page_index = clampi(_page_index, 0, page_count - 1)
	var start_index := _page_index * PAGE_SIZE
	var end_index := mini(start_index + PAGE_SIZE, _products.size())
	for index in range(start_index, end_index):
		_catalog_grid.add_child(_product_card(_products[index]))
	_catalog_count_label.text = "%d–%d DE %d ITENS  •  PÁGINA %d/%d" % [start_index + 1 if not _products.is_empty() else 0, end_index, _products.size(), _page_index + 1, page_count]
	_previous_page_button.disabled = _page_index == 0
	_next_page_button.disabled = _page_index >= page_count - 1
	if _screen_scroll != null:
		_screen_scroll.scroll_vertical = 0

func _product_page(product_id: String) -> int:
	for index in range(_products.size()):
		if String(_products[index].get("id", "")) == product_id:
			return floori(float(index) / float(PAGE_SIZE))
	return 0

func _product_card(product: Dictionary) -> PanelContainer:
	var selected := String(product.get("id", "")) == _focus_id
	var accent := _product_accent(product)
	var card := SHELL.panel(accent, selected, 10)
	card.custom_minimum_size = Vector2(132, 164)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	if String(product.get("kind", "")) == "cue":
		var preview_value: Variant = _host.call("_cue_preview", Dictionary(product.get("data", {})), Vector2(124, 58))
		var preview := preview_value as Control
		if preview != null:
			box.add_child(preview)
	else:
		var product_data: Dictionary = product.get("data", {})
		box.add_child(_product_visual_preview(product_data, String(product.get("kind", "")), Vector2(124, 70)))
	box.add_child(SHELL.label(String(product.get("name", "Item")), 12, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.label(String(product.get("rarity", "")), 9, accent, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.label(_product_status(product), 10, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var select_button := SHELL.button("VER", Callable(_host, "show_shop").bind(String(product.get("id", "")), _category), selected)
	select_button.custom_minimum_size.y = 40
	select_button.disabled = selected
	box.add_child(select_button)
	return card

func _detail() -> PanelContainer:
	var product := _product_by_id(_focus_id)
	var accent := _product_accent(product)
	var card := SHELL.panel(accent, true)
	card.name = "ShopDetailPanel"
	card.custom_minimum_size.x = 330
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(SHELL.label(String(product.get("name", "Item")), 22, SHELL.COLOR_TEXT))
	box.add_child(SHELL.label(String(product.get("rarity", "")), 11, accent))
	if String(product.get("kind", "")) == "cue":
		var cue_data: Dictionary = product.get("data", {})
		var preview_value: Variant = _host.call("_cue_preview", cue_data, Vector2(300, 104))
		var preview := preview_value as Control
		if preview != null:
			box.add_child(preview)
		_add_attribute(box, "FORÇA", float(cue_data.get("power", 1.0)))
		_add_attribute(box, "PRECISÃO", float(cue_data.get("aim", 1.0)))
		_add_attribute(box, "CONTROLE", float(cue_data.get("control", 1.0)))
	else:
		var item_data: Dictionary = product.get("data", {})
		var item_category := String(item_data.get("category", ""))
		var is_animated_effect := item_category in ["shot_effect", "ball_effect", "pocket_effect"] and String(Dictionary(item_data.get("visual", {})).get("effect", "none")) != "none"
		var preview_caption := "ÍCONE DA FUNÇÃO" if String(product.get("kind", "")) == "powerup" else ("EFEITO REAL ANIMADO" if is_animated_effect else "RENDER REAL DA PARTIDA")
		box.add_child(SHELL.label(preview_caption, 9, SHELL.COLOR_GREEN))
		box.add_child(_product_visual_preview(item_data, String(product.get("kind", "")), Vector2(300, 169)))
	var description := SHELL.label(String(product.get("description", "")), 11, SHELL.COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y = 46
	box.add_child(description)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	box.add_child(SHELL.label(_product_status(product), 17, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var kind := String(product.get("kind", ""))
	var product_id := String(product.get("id", ""))
	if _is_owned(product):
		if _is_equipped(product):
			var owned_button := SHELL.button("EQUIPADO", func() -> void: return, true)
			owned_button.disabled = true
			box.add_child(owned_button)
		elif kind == "cue":
			box.add_child(SHELL.button("EQUIPAR", Callable(_host, "_equip_cue").bind(product_id), true))
		elif kind == "cosmetic":
			box.add_child(SHELL.button("EQUIPAR", Callable(_host, "_equip_cosmetic").bind(product_id, _category), true))
	else:
		box.add_child(SHELL.button("COMPRAR", Callable(_host, "_confirm_shop_purchase").bind(kind, product_id, _category), true))
	return card

func _product_visual_preview(item_data: Dictionary, kind: String, minimum_size: Vector2) -> Control:
	var preview_data := item_data.duplicate(true)
	if kind == "powerup":
		preview_data["category"] = "powerup"
	var preview: Control = COSMETIC_PREVIEW.new()
	preview.custom_minimum_size = minimum_size
	preview.call("configure", preview_data)
	return preview

func _add_attribute(parent: VBoxContainer, title_text: String, raw_value: float) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var title := SHELL.label(title_text, 9, SHELL.COLOR_MUTED)
	title.custom_minimum_size.x = 72
	row.add_child(title)
	row.add_child(SHELL.progress_bar(clampf((raw_value - 0.75) / 0.5, 0.0, 1.0), SHELL.COLOR_GREEN, 8))

func _products_for_category(category: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if category in ["featured", "cues"]:
		var cues: Array[Dictionary] = GameContent.cues()
		var start_index := 0 if category == "cues" else maxi(0, cues.size() - 9)
		for index in range(start_index, cues.size()):
			var cue_data: Dictionary = cues[index]
			result.append({"kind":"cue", "id":String(cue_data.id), "name":String(cue_data.name), "rarity":String(cue_data.rarity), "price":int(cue_data.price), "description":String(cue_data.description), "data":cue_data})
		return result
	var cosmetic_categories: Array[String] = []
	match category:
		"table": cosmetic_categories = ["table"]
		"balls": cosmetic_categories = ["balls"]
		"cosmetics": cosmetic_categories = ["cloth", "shot_effect", "ball_effect", "pocket_effect", "trajectory"]
	if not cosmetic_categories.is_empty():
		for item_data: Dictionary in CosmeticData.ITEMS:
			if String(item_data.get("category", "")) not in cosmetic_categories:
				continue
			result.append({"kind":"cosmetic", "id":String(item_data.id), "name":String(item_data.name), "rarity":CosmeticData.rarity_label(String(item_data.rarity)), "price":int(item_data.price), "description":String(item_data.description), "data":item_data})
		return result
	for powerup: Dictionary in GameContent.POWERUPS:
		result.append({"kind":"powerup", "id":String(powerup.id), "name":String(powerup.name), "rarity":"CONSUMÍVEL", "price":int(powerup.price), "description":String(powerup.description), "data":powerup})
	return result

func _product_status(product: Dictionary) -> String:
	if _is_equipped(product):
		return "EQUIPADO"
	if _is_owned(product):
		return "ADQUIRIDO"
	return "%s MOEDAS" % SHELL.format_number(int(product.get("price", 0)))

func _is_owned(product: Dictionary) -> bool:
	match String(product.get("kind", "")):
		"cue": return Array(SaveService.data.get("unlocked_cues", [])).has(String(product.get("id", "")))
		"cosmetic": return CosmeticManager.is_owned(String(product.get("id", "")))
		_: return false

func _is_equipped(product: Dictionary) -> bool:
	match String(product.get("kind", "")):
		"cue": return String(SaveService.data.get("selected_cue", "")) == String(product.get("id", ""))
		"cosmetic": return CosmeticManager.is_equipped(String(product.get("id", "")))
		_: return false

func _product_accent(product: Dictionary) -> Color:
	if String(product.get("kind", "")) == "cue":
		return Color(String(Dictionary(product.get("data", {})).get("accent", "#f1c55b")))
	if String(product.get("kind", "")) == "cosmetic":
		return CosmeticData.rarity_color(String(Dictionary(product.get("data", {})).get("rarity", "common")))
	return Color(String(Dictionary(product.get("data", {})).get("color", "#18df78")))

func _product_by_id(product_id: String) -> Dictionary:
	for product: Dictionary in _products:
		if String(product.get("id", "")) == product_id:
			return product
	return _products[0] if not _products.is_empty() else {}

func _contains_product(product_id: String) -> bool:
	return not _product_by_id(product_id).is_empty()

func _normalize_category(value: String) -> String:
	return value if value in ["featured", "cues", "cosmetics", "table", "balls", "others"] else "featured"
