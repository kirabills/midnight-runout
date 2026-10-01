class_name ModesScreen
extends VBoxContainer
## Catálogo rolável dos modos competitivos, separado do roteamento do AppRoot.

func build(app: Control, modes: Array) -> void:
	var top := HBoxContainer.new()
	add_child(top)
	var modes_back := app.call("_button", "‹  MENU", Callable(app, "show_main_menu"), false, 130) as Button
	modes_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(modes_back)
	var heading := app.call("_label", "MODOS COMPETITIVOS", 30, Color("#f3f6f4"), HORIZONTAL_ALIGNMENT_CENTER) as Label
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(app.call("_currency_chip"))

	var scroll_script := app.get("TouchScrollContainerScene") as Script
	var scroll := scroll_script.new() as ScrollContainer
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.call("set_scrollbars_hidden", false)
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	content.add_child(app.call("_label", "%d desafios jogáveis, cada um com mesa, objetivo e condição de vitória próprios." % modes.size(), 15, Color("#aab7b4"), HORIZONTAL_ALIGNMENT_CENTER))
	content.add_child(app.call("_difficulty_selector_panel", "DIFICULDADE DO RIVAL", "Vale para todos os modos abaixo, disputados contra a IA."))
	var grid := GridContainer.new()
	grid.columns = int(app.call("_responsive_menu_columns"))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	content.add_child(grid)
	for mode_value: Variant in modes:
		var mode_data: Dictionary = mode_value
		var card := app.call("_panel") as PanelContainer
		# Mantém texto e CTA confortáveis no touch e garante rolagem em telas
		# quadradas/altas, onde quatro linhas quase cabem por poucos pixels.
		card.custom_minimum_size.y = 340
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 9)
		card.add_child(box)
		box.add_child(app.call("_label", String(mode_data.name), 23, Color("#19dc7b")))
		box.add_child(app.call("_label", String(mode_data.subtitle), 15, Color("#e5b94f")))
		var description := app.call("_label", String(mode_data.description), 15, Color("#aab7b4")) as Label
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(description)
		box.add_child(app.call("_label", "RECOMPENSA  %d" % int(mode_data.reward), 14, Color("#e5b94f")))
		box.add_child(app.call("_button", "JOGAR AGORA", Callable(app, "_start_special_mode").bind(mode_data.id), true))
