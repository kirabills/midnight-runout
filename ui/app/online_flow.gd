class_name OnlineFlow
extends RefCounted
## Coordena as duas etapas do multiplayer sem construir as telas no AppRoot.

const COLOR_CYAN := Color("#19dc7b")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_MUTED := Color("#aab7b4")
const ONLINE_MODES := preload("res://network/online_mode_catalog.gd")
const MODE_SELECTION_SCREEN := preload("res://ui/online/online_mode_selection_screen.gd")
const ROOM_SETUP_SCREEN := preload("res://ui/online/online_room_setup_screen.gd")

var _app_root: Control
var _mode_screen: Variant
var _room_screen: Variant

func _init(app_root: Control) -> void:
	_app_root = app_root

func show_lobby() -> void:
	show_mode_selection(true)

func show_mode_selection(disconnect_active_session: bool = false) -> void:
	_app_root.set("screen", &"online_mode_selection")
	_app_root.call("_clear_screen")
	if disconnect_active_session and MultiplayerManager.active:
		MultiplayerManager.disconnect_session()
	_room_screen = null
	_mode_screen = MODE_SELECTION_SCREEN.new()
	var safe_root := _app_root.get("safe_root") as MarginContainer
	safe_root.add_child(_mode_screen)
	_mode_screen.build(_app_root, MultiplayerManager.selected_mode)
	_mode_screen.back_requested.connect(leave_lobby)
	_mode_screen.mode_confirmed.connect(_confirm_mode)

func show_room_setup() -> void:
	_app_root.set("screen", &"online_room_setup")
	_app_root.call("_clear_screen")
	_mode_screen = null
	_room_screen = ROOM_SETUP_SCREEN.new()
	var safe_root := _app_root.get("safe_root") as MarginContainer
	safe_root.add_child(_room_screen)
	_room_screen.build(_app_root, MultiplayerManager.selected_mode, String(_app_root.get("lan_address_text")))
	_room_screen.back_requested.connect(_back_to_mode_selection)
	_room_screen.quick_match_requested.connect(matchmake_game)
	_room_screen.create_room_requested.connect(host_game)
	_room_screen.join_room_requested.connect(join_game)
	_room_screen.room_code_changed.connect(on_address_text_changed)
	_app_root.set("lan_room_code_label", _room_screen.room_code_label)
	_app_root.set("lan_address_input", _room_screen.join_input)
	_app_root.set("lan_status_label", _room_screen.status_label)

func _confirm_mode(mode: StringName) -> void:
	MultiplayerManager.select_mode(mode)
	show_room_setup()

func _back_to_mode_selection() -> void:
	show_mode_selection(false)

func leave_lobby() -> void:
	MultiplayerManager.disconnect_session()
	_app_root.call("show_main_menu")

func host_game() -> void:
	MultiplayerManager.create_room()

func matchmake_game() -> void:
	MultiplayerManager.find_match()

func join_game(code: String = "") -> void:
	var source := code
	if source.is_empty() and _room_screen != null and is_instance_valid(_room_screen) and _room_screen.join_input != null:
		source = _room_screen.join_input.text
	if source.is_empty():
		source = String(_app_root.get("lan_address_text"))
	var normalized_code := MultiplayerManager.normalize_room_code(source)
	_app_root.set("lan_address_text", normalized_code)
	if _room_screen != null and is_instance_valid(_room_screen):
		_room_screen.set_join_code(normalized_code)
	MultiplayerManager.join_room(normalized_code)

func on_address_text_changed(value: String) -> void:
	var normalized_code := MultiplayerManager.normalize_room_code(value)
	_app_root.set("lan_address_text", normalized_code)
	if _room_screen != null and is_instance_valid(_room_screen):
		_room_screen.set_join_code(normalized_code)

func on_room_created(code: String) -> void:
	if _room_screen != null and is_instance_valid(_room_screen):
		_room_screen.set_room_code(code)
	_app_root.set("lan_room_code_label", _room_screen.room_code_label if _room_screen != null else null)
	on_status_changed("Sala %s • %s • aguardando adversário." % [code, ONLINE_MODES.label(MultiplayerManager.selected_mode)], false)

func on_status_changed(message: String, is_error: bool) -> void:
	if _room_screen != null and is_instance_valid(_room_screen):
		_room_screen.set_status(message, is_error)

func on_match_started(player: int) -> void:
	_app_root.set("story_match_active", false)
	_app_root.set("current_mode", ONLINE_MODES.normalize(MultiplayerManager.selected_mode))
	_app_root.set("_selected_difficulty_active", false)
	var region := GameContent.region(String(SaveService.data.selected_region))
	_app_root.set("current_region", region)
	_app_root.set("current_npc", GameContent.npcs_for_region(String(region.id))[0])
	MultiplayerManager.local_player = player
	_app_root.call("show_match")
	MultiplayerManager.notify_state_receiver_ready()
	var local_profile := SaveService.player_profile().duplicate(true)
	local_profile["level"] = int(ProgressionManager.snapshot().get("level", 1))
	MultiplayerManager.send_player_profile(local_profile)

func on_state_received(state: Dictionary) -> void:
	var game := _online_game()
	var authoritative_mode := ONLINE_MODES.normalize(state.get("game_mode", MultiplayerManager.selected_mode))
	if game != null and game.game_mode != authoritative_mode:
		_app_root.set("current_mode", authoritative_mode)
		_app_root.call("show_match")
		game = _online_game()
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

func on_remote_cue_pose(angle: float, power: float, spin: Vector2, phase: int, cosmetic_cue_id: String) -> void:
	var game := _online_game()
	if game != null:
		game.perform_remote_cue_pose(angle, power, spin, phase, cosmetic_cue_id)

func on_authoritative_shot(angle: float, power: float, spin: Vector2, cue_id: String) -> void:
	var game := _online_game()
	if game != null:
		game.perform_authoritative_shot_event(angle, power, spin, cue_id)

func on_connection_recovering(seconds_remaining: int) -> void:
	if not MultiplayerManager.active:
		return
	var status := _app_root.get("status_label") as Label
	if status != null and is_instance_valid(status):
		status.text = "RECONECTANDO • %ds" % seconds_remaining
		status.modulate = COLOR_GOLD

func on_connection_recovered() -> void:
	if not MultiplayerManager.active:
		return
	var status := _app_root.get("status_label") as Label
	if status != null and is_instance_valid(status):
		status.text = "CONEXÃO RESTAURADA • estado sincronizado"
		status.modulate = COLOR_CYAN

func on_opponent_disconnected() -> void:
	if _app_root.get("screen") != &"match" or not MultiplayerManager.active or _app_root.get("modal") != null:
		return
	var dialog := _app_root.call("_modal_panel", Vector2(470, 280)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	dialog.add_child(box)
	box.add_child(_app_root.call("_label", "CONEXÃO ENCERRADA", 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_label", "O outro jogador saiu ou perdeu a conexão de rede.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_button", "VOLTAR AO MENU", Callable(_app_root, "_return_to_menu"), true))

func on_rematch_started() -> void:
	if not MultiplayerManager.active:
		return
	_app_root.call("show_match")
	MultiplayerManager.notify_state_receiver_ready()
	var local_profile := SaveService.player_profile().duplicate(true)
	local_profile["level"] = int(ProgressionManager.snapshot().get("level", 1))
	MultiplayerManager.send_player_profile(local_profile)

func _online_game() -> PoolSimulation:
	if not MultiplayerManager.active:
		return null
	return _app_root.get("game") as PoolSimulation
