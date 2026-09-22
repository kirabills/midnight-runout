class_name CoinStoreScreen
extends VBoxContainer

const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const UI_FACTORY := preload("res://ui/core/app_ui_factory.gd")
const UI_POLICY := preload("res://ui/core/mobile_ui_policy.gd")
const COLOR_PANEL := Color("#17152b")
const COLOR_CYAN := Color("#36d8e8")
const COLOR_GOLD := Color("#d7a84a")
const COLOR_TEXT := Color("#f0f2f8")
const COLOR_MUTED := Color("#a9a8bf")

func build(back_action: Callable, columns: int) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var back_slot := get_node("Header/BackSlot") as Control
	var back_button := _button("‹  VOLTAR", back_action, false, 140)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_slot.add_child(back_button)
	var currency_slot := get_node("Header/CurrencySlot") as Control
	currency_slot.add_child(_currency_chip())
	var content := get_node("ContentScroll/ContentBox/ProductGrid") as GridContainer
	content.columns = columns
	for product: Dictionary in MonetizationService.PRODUCTS:
		content.add_child(_product_card(product))
	content.add_child(_reward_card())

	var status := get_node("ContentScroll/ContentBox/StoreStatus") as Label
	status.text = MonetizationService.store_status()
	var restore_slot := get_node("ContentScroll/ContentBox/RestoreSlot") as CenterContainer
	var restore_button := _button("RESTAURAR COMPRAS PENDENTES", MonetizationService.restore_purchases, false, 260)
	restore_button.disabled = not MonetizationService.purchase_enabled()
	restore_slot.add_child(restore_button)
	UI_POLICY.enforce_touch_targets(self)

func _product_card(product: Dictionary) -> PanelContainer:
	var card := _panel()
	card.custom_minimum_size.y = 300
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var icon := CoinIcon.new()
	icon.custom_minimum_size = Vector2(70, 70)
	box.add_child(icon)
	box.add_child(_label(String(product.label), 21, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Pacote consumível", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(MonetizationService.product_price(String(product.id)), 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var buy_text := "COMPRAR" if MonetizationService.purchase_enabled(String(product.id)) else ("VALIDAÇÃO INDISPONÍVEL" if MonetizationService.billing_available() else "ANDROID")
	var buy := _button(buy_text, Callable(MonetizationService, "purchase").bind(String(product.id)), true, 180)
	buy.disabled = not MonetizationService.purchase_enabled(String(product.id))
	buy.tooltip_text = "A entrega exige confirmação da Google Play e do servidor autoritativo."
	box.add_child(buy)
	return card

func _reward_card() -> PanelContainer:
	var card := _panel()
	card.custom_minimum_size.y = 300
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	box.add_child(_label("RECOMPENSA", 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("+%d MOEDAS" % MonetizationService.REWARDED_COINS, 25, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var description := _label("Disponível somente com callback SSV do AdMob confirmado pelo servidor.", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(description)
	var reward_button := _button("ASSISTIR ANÚNCIO", MonetizationService.show_rewarded_ad, true, 210)
	reward_button.disabled = not MonetizationService.rewarded_available()
	box.add_child(reward_button)
	return card

func _currency_chip() -> PanelContainer:
	var chip := _panel()
	chip.custom_minimum_size = Vector2(150, 52)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	chip.add_child(row)
	row.add_child(CoinIcon.new())
	row.add_child(_label("%d" % int(SaveService.data.coins), 20, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	return chip

func _panel() -> PanelContainer:
	return UI_FACTORY.panel(COLOR_PANEL, bool(SaveService.data.settings.get("high_contrast", false)))

func _label(text_value: String, base_size: int, color: Color, text_alignment: HorizontalAlignment) -> Label:
	return UI_FACTORY.label(
		text_value,
		UI_POLICY.font_size(base_size, SaveService.data.settings),
		UI_POLICY.text_color(color, COLOR_MUTED, SaveService.data.settings),
		text_alignment
	)

func _button(text_value: String, action: Callable, primary: bool, minimum_width: float) -> Button:
	var result := UI_FACTORY.button(text_value, action, primary, minimum_width, COLOR_TEXT, COLOR_CYAN, COLOR_GOLD)
	result.add_theme_font_size_override("font_size", UI_POLICY.font_size(17, SaveService.data.settings))
	return result
