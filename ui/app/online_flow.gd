class_name OnlineFlow
extends RefCounted
## Estado e eventos do fluxo multijogador online.
##
## Mantém a fachada pública no AppRoot e não altera o protocolo EOS nem a
## autoridade física existente.

const COLOR_CYAN := Color("#19dc7b")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_MUTED := Color("#aab7b4")
const COLOR_TEXT := Color("#f3f6f4")

var _app_root: Control

func _init(app_root: Control) -> void:
	_app_root = app_root

func show_lobby() -> void:
	_app_root.set("screen", &"lan_lobby")
	_app_root.call("_clear_screen")
	if MultiplayerManager.active:
		MultiplayerManager.disconnect_session()
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 16)
	var safe_root := _app_root.get("safe_root") as MarginContainer
	safe_root.add_child(root_box)

	var top := HBoxContainer.new()
	root_box.add_child(top)
	var back_button := _button("‹  MENU", Callable(_app_root, "_leave_lan_lobby"), false, 130)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back_button)
	var heading := _label("MULTIJOGADOR ONLINE", 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	var top_spacer := Control.new()
	top_spacer.custom_minimum_size.x = 130
	top.add_child(top_spacer)
	root_box.add_child(_label("Encontre um jogador automaticamente ou use uma sala por código no Epic Online Services.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var matchmaking_button := _button("PROCURAR PARTIDA PÚBLICA", Callable(_app_root, "_matchmake_online_game"), true)
	matchmaking_button.custom_minimum_size.y = 68
	root_box.add_child(matchmaking_button)

	var columns: BoxContainer
	if bool(_app_root.call("_is_compact_layout")):
		columns = VBoxContainer.new()
	else:
		columns = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 18)
	root_box.add_child(columns)
	_build_host_panel(columns)
	_build_join_panel(columns)

	var status := _label("Pronto para autenticar e procurar jogadores no EOS.", 16, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_app_root.set("lan_status_label", status)
	root_box.add_child(status)
	root_box.add_child(_label("Lobby e transporte usam EOS; nenhuma porta do roteador precisa ser aberta.", 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))

func _build_host_panel(columns: BoxContainer) -> void:
	var host_panel := _panel()
	host_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(host_panel)
	var host_box := VBoxContainer.new()
	host_box.add_theme_constant_override("separation", 14)
	host_panel.add_child(host_box)
	host_box.add_child(_label("CRIAR PARTIDA", 26, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	host_box.add_child(_label("Você joga como anfitrião autoritativo. A sala fica pública até outro jogador entrar.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	host_box.add_child(_label("CÓDIGO DA SALA", 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var room_code := _label("— — — — — —", 29, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_app_root.set("lan_room_code_label", room_code)
	host_box.add_child(room_code)
	var host_spacer := Control.new()
	host_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host_box.add_child(host_spacer)
	host_box.add_child(_button("CRIAR SALA", Callable(_app_root, "_host_online_game"), true))

func _build_join_panel(columns: BoxContainer) -> void:
	var join_panel := _panel()
	join_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(join_panel)
	var join_box := VBoxContainer.new()
	join_box.add_theme_constant_override("separation", 14)
	join_panel.add_child(join_box)
	join_box.add_child(_label("ENTRAR NA PARTIDA", 26, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	join_box.add_child(_label("Digite apenas o código enviado pelo anfitrião.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var address_input := _app_root.call("_android_text_input") as LineEdit
	_app_root.set("lan_address_input", address_input)
	address_input.placeholder_text = "CÓDIGO DE 6 CARACTERES"
	address_input.max_length = 6
	address_input.text = String(_app_root.get("lan_address_text"))
	address_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	address_input.clear_button_enabled = true
	address_input.focus_mode = Control.FOCUS_ALL
	address_input.custom_minimum_size.y = 60
	address_input.add_theme_font_size_override("font_size", 22)
	address_input.add_theme_color_override("font_color", COLOR_TEXT)
	address_input.add_theme_color_override("font_placeholder_color", Color(COLOR_MUTED, 0.78))
	address_input.add_theme_color_override("caret_color", COLOR_CYAN)
	address_input.add_theme_color_override("selection_color", Color(COLOR_CYAN, 0.34))
	var address_style := StyleBoxFlat.new()
	address_style.bg_color = Color("#0d1024")
	address_style.border_color = Color("#4b4966")
	address_style.set_border_width_all(2)
	address_style.set_corner_radius_all(12)
	address_style.content_margin_left = 18
	address_style.content_margin_right = 18
	address_input.add_theme_stylebox_override("normal", address_style)
	var address_focus_style := address_style.duplicate() as StyleBoxFlat
	address_focus_style.border_color = COLOR_CYAN
	address_input.add_theme_stylebox_override("focus", address_focus_style)
	address_input.text_changed.connect(Callable(_app_root, "_on_lan_address_text_changed"))
	address_input.text_submitted.connect(func(_value: String) -> void: join_game())
	join_box.add_child(address_input)
	var join_spacer := Control.new()
	join_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	join_box.add_child(join_spacer)
	join_box.add_child(_button("CONECTAR", Callable(_app_root, "_join_lan_game"), true))

func _button(text_value: String, action: Callable, primary: bool = false, minimum_width: float = 0.0) -> Button:
	return _app_root.call("_button", text_value, action, primary, minimum_width) as Button

func _label(text_value: String, font_size: int, color: Color, alignment: HorizontalAlignment) -> Label:
	return _app_root.call("_label", text_value, font_size, color, alignment) as Label

func _panel() -> PanelContainer:
	return _app_root.call("_panel") as PanelContainer

func leave_lobby() -> void:
	MultiplayerManager.disconnect_session()
	_app_root.call("show_main_menu")

func host_game() -> void:
	MultiplayerManager.create_room()

func matchmake_game() -> void:
	MultiplayerManager.find_match()

func join_game() -> void:
	var address_input := _app_root.get("lan_address_input") as LineEdit
	if address_input == null:
		return
	var normalized_code := MultiplayerManager.normalize_room_code(address_input.text)
	_app_root.set("lan_address_text", normalized_code)
	address_input.text = normalized_code
	MultiplayerManager.join_room(normalized_code)

func on_address_text_changed(value: String) -> void:
	var normalized_code := MultiplayerManager.normalize_room_code(value)
	_app_root.set("lan_address_text", normalized_code)
	var address_input := _app_root.get("lan_address_input") as LineEdit
	if address_input != null and is_instance_valid(address_input) and address_input.text != normalized_code:
		address_input.text = normalized_code
		address_input.caret_column = normalized_code.length()
		address_input.queue_redraw()

func on_room_created(code: String) -> void:
	var room_code_label := _app_root.get("lan_room_code_label") as Label
	if room_code_label != null and is_instance_valid(room_code_label):
		room_code_label.text = "  ".join(code.split(""))

func on_status_changed(message: String, is_error: bool) -> void:
	var status := _app_root.get("lan_status_label") as Label
	if status != null and is_instance_valid(status):
		status.text = message
		status.modulate = Color("#ff7b82") if is_error else COLOR_CYAN

func on_match_started(player: int) -> void:
	_app_root.set("story_match_active", false)
	_app_root.set("current_mode", &"lan_versus")
	_app_root.set("_selected_difficulty_active", false)
	var region := GameContent.region(String(SaveService.data.selected_region))
	_app_root.set("current_region", region)
	_app_root.set("current_npc", GameContent.npcs_for_region(String(region.id))[0])
	MultiplayerManager.local_player = player
	_app_root.call("show_match")

func on_state_received(state: Dictionary) -> void:
	var game := _online_game()
	if game != null:
		game.apply_network_state(state)

func on_remote_shot(angle: float, power: float, spin: Vector2, cue_id: String) -> void:
	var game := _online_game()
	if game != null and not game.perform_remote_shot(angle, power, spin, GameContent.cue(cue_id)):
		MultiplayerManager.reject_remote_action()

func on_remote_cue_placement(requested_position: Vector2, committed: bool) -> void:
	var game := _online_game()
	if game != null and not game.perform_remote_cue_placement(requested_position, committed):
		MultiplayerManager.reject_remote_action()

func on_remote_cue_pose(
	angle: float,
	power: float,
	spin: Vector2,
	phase: int,
	cosmetic_cue_id: String,
) -> void:
	var game := _online_game()
	if game != null:
		game.perform_remote_cue_pose(angle, power, spin, phase, cosmetic_cue_id)

func on_authoritative_shot(
	angle: float,
	power: float,
	spin: Vector2,
	cue_id: String,
) -> void:
	var game := _online_game()
	if game != null:
		game.perform_authoritative_shot_event(angle, power, spin, cue_id)

func on_connection_recovering(seconds_remaining: int) -> void:
	if _app_root.get("current_mode") != &"lan_versus":
		return
	var status := _app_root.get("status_label") as Label
	if status != null and is_instance_valid(status):
		status.text = "RECONECTANDO • %ds" % seconds_remaining
		status.modulate = COLOR_GOLD

func on_connection_recovered() -> void:
	if _app_root.get("current_mode") != &"lan_versus":
		return
	var status := _app_root.get("status_label") as Label
	if status != null and is_instance_valid(status):
		status.text = "CONEXÃO RESTAURADA • estado sincronizado"
		status.modulate = COLOR_CYAN

func on_opponent_disconnected() -> void:
	if (
		_app_root.get("screen") != &"match"
		or _app_root.get("current_mode") != &"lan_versus"
		or _app_root.get("modal") != null
	):
		return
	var dialog := _app_root.call("_modal_panel", Vector2(470, 280)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	dialog.add_child(box)
	box.add_child(_app_root.call("_label", "CONEXÃO ENCERRADA", 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_label", "O outro jogador saiu ou perdeu a conexão de rede.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_button", "VOLTAR AO MENU", Callable(_app_root, "_return_to_menu"), true))

func _online_game() -> PoolSimulation:
	if _app_root.get("current_mode") != &"lan_versus":
		return null
	return _app_root.get("game") as PoolSimulation
