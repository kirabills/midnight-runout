class_name OnlineModeSelectionScreen
extends VBoxContainer

signal back_requested()
signal mode_confirmed(mode: StringName)

const ONLINE_MODES := preload("res://network/online_mode_catalog.gd")
const ONLINE_MODE_CARD := preload("res://ui/online/online_mode_card.gd")
const SHELL := preload("res://ui/premium/premium_shell.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")

var _selected_mode: StringName = ONLINE_MODES.DEFAULT_MODE
var _cards: Dictionary = {}
var _summary: Label
var _continue_button: Button

func build(host: Control, initial_mode: StringName) -> void:
	name = "OnlineModeSelectionScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	_selected_mode = ONLINE_MODES.normalize(initial_mode)
	add_child(_header())
	var scroll := TOUCH_SCROLL.new() as ScrollContainer
	scroll.name = "OnlineModeSelectionScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.call("set_scrollbars_hidden", true)
	add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	content.add_child(_hero())
	content.add_child(_mode_cards(host))
	content.add_child(_confirmation_panel())
	MOBILE_UI.enforce_touch_targets(self)
	_refresh_selection()

func _header() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 58
	row.add_theme_constant_override("separation", 12)
	var back := SHELL.button("MENU", func() -> void: back_requested.emit(), false, 126)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(back)
	var title := SHELL.label("JOGAR ONLINE", 27, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(_online_badge())
	return row

func _online_badge() -> PanelContainer:
	var panel := SHELL.panel(SHELL.COLOR_GREEN, false, 12)
	panel.custom_minimum_size = Vector2(126, 48)
	var label := SHELL.label("●  EOS ONLINE", 10, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	label.tooltip_text = "Conexão protegida pelo Epic Online Services"
	label.accessibility_name = "Epic Online Services disponível"
	panel.add_child(label)
	return panel

func _hero() -> PanelContainer:
	var panel := SHELL.panel(SHELL.COLOR_GOLD, true, 20)
	panel.custom_minimum_size.y = 104
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	box.add_child(SHELL.label("ESCOLHA AS REGRAS DA MESA", 23, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var subtitle := SHELL.label("Primeiro escolha como quer jogar. Na próxima etapa você procura um rival ou cria uma sala privada.", 12, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size.y = 26
	box.add_child(subtitle)
	return panel

func _mode_cards(host: Control) -> BoxContainer:
	var compact := bool(host.call("_is_compact_layout")) or host.get_viewport_rect().size.x < 920.0
	var row: BoxContainer
	if compact:
		row = VBoxContainer.new()
	else:
		row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_cards.clear()
	for mode: StringName in ONLINE_MODES.MODES:
		var card := ONLINE_MODE_CARD.new() as OnlineModeCard
		card.name = "OnlineMode61Card" if mode == &"mode_61" else "OnlineModeEightBallCard"
		card.configure(mode, compact)
		card.mode_selected.connect(_select_mode)
		row.add_child(card)
		_cards[mode] = card
	return row

func _confirmation_panel() -> PanelContainer:
	var panel := SHELL.panel(SHELL.COLOR_GREEN, true, 16)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 1)
	row.add_child(copy)
	copy.add_child(SHELL.label("MODO SELECIONADO", 10, SHELL.COLOR_GREEN))
	_summary = SHELL.label("", 15, SHELL.COLOR_TEXT)
	_summary.name = "OnlineModeSelectionSummary"
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.custom_minimum_size.y = 36
	copy.add_child(_summary)
	_continue_button = SHELL.button("CONTINUAR", _confirm_mode, true, 300)
	_continue_button.name = "OnlineModeContinueButton"
	_continue_button.custom_minimum_size.y = 64
	_continue_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(_continue_button)
	return panel

func _select_mode(mode: StringName) -> void:
	_selected_mode = ONLINE_MODES.normalize(mode)
	_refresh_selection()

func _refresh_selection() -> void:
	for mode: StringName in ONLINE_MODES.MODES:
		var card := _cards.get(mode) as OnlineModeCard
		if card != null:
			card.set_selected(mode == _selected_mode)
	if _summary != null:
		_summary.text = "%s  •  %s" % [ONLINE_MODES.label(_selected_mode), ONLINE_MODES.description(_selected_mode)]
	if _continue_button != null:
		_continue_button.text = "CONTINUAR COM %s" % ONLINE_MODES.label(_selected_mode)

func _confirm_mode() -> void:
	mode_confirmed.emit(_selected_mode)
