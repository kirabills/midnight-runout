extends Control

const MODES_SCREEN := preload("res://ui/screens/modes_screen.tscn")
const APP_BOOTSTRAP := preload("res://ui/app/app_bootstrap.gd")
const APP_SHELL := preload("res://ui/app/app_shell.gd")
const APP_LAUNCH_RUNNER := preload("res://ui/app/app_launch_runner.gd")
const COMMERCE_FLOW := preload("res://ui/app/commerce_flow.gd")
const APP_SESSION := preload("res://ui/app/app_session.gd")
const APP_NAVIGATOR := preload("res://ui/app/app_navigator.gd")
const APP_UI_SUPPORT := preload("res://ui/app/app_ui_support.gd")
const PROGRESSION_UI := preload("res://ui/app/progression_ui.gd")
const MATCH_COORDINATOR := preload("res://ui/app/match_coordinator.gd")
const MATCH_HUD := preload("res://ui/app/match_hud.gd")
const MATCH_RESULT_FLOW := preload("res://ui/app/match_result_flow.gd")
const ONLINE_FLOW := preload("res://ui/app/online_flow.gd")
const CHALLENGE_FLOW := preload("res://ui/app/challenge_flow.gd")
const CAREER_FLOW := preload("res://ui/app/career_flow.gd")
const TOURNAMENT_FLOW := preload("res://ui/app/tournament_flow.gd")
const CAMPAIGN_FLOW := preload("res://ui/app/campaign_flow.gd")
const FIRST_RUN_AUTH_FLOW := preload("res://ui/app/first_run_auth_flow.gd")
const MOBILE_ORIENTATION := preload("res://ui/core/mobile_orientation_controller.gd")

var PoolSimulationScene: Script:
	get:
		if not _resources_cache.has("pool"):
			_resources_cache["pool"] = ResourceLoader.load("res://gameplay/physics/pool_simulation.gd")
		return _resources_cache["pool"]
var TouchScrollContainerScene: Script:
	get:
		if not _resources_cache.has("scroll"):
			_resources_cache["scroll"] = ResourceLoader.load("res://ui/touch_scroll_container.gd")
		return _resources_cache["scroll"]
var ICON: Texture2D:
	get:
		if not _resources_cache.has("icon"):
			_resources_cache["icon"] = ResourceLoader.load("res://assets/icons/midnight_runout_icon.png")
		return _resources_cache["icon"]
var BACKDROP: Texture2D:
	get:
		if not _resources_cache.has("backdrop"):
			_resources_cache["backdrop"] = ResourceLoader.load("res://assets/environments/premium_lounge_menu.png")
		return _resources_cache["backdrop"]
var NPC_ATLAS_A: Texture2D:
	get:
		if not _resources_cache.has("npc_a"):
			_resources_cache["npc_a"] = load("res://assets/characters/npc_atlas_a.png")
		return _resources_cache["npc_a"]
var NPC_ATLAS_B: Texture2D:
	get:
		if not _resources_cache.has("npc_b"):
			_resources_cache["npc_b"] = load("res://assets/characters/npc_atlas_b.png")
		return _resources_cache["npc_b"]
var NPC_ATLAS_C: Texture2D:
	get:
		if not _resources_cache.has("npc_c"):
			_resources_cache["npc_c"] = load("res://assets/characters/npc_atlas_c.png")
		return _resources_cache["npc_c"]
var NPC_ATLAS_D: Texture2D:
	get:
		if not _resources_cache.has("npc_d"):
			_resources_cache["npc_d"] = load("res://assets/characters/npc_atlas_d.png")
		return _resources_cache["npc_d"]
var CUE_ATLAS: Texture2D:
	get:
		if not _resources_cache.has("cue"):
			_resources_cache["cue"] = load("res://assets/cues/cue_atlas_premium_redesign.png")
		return _resources_cache["cue"]
var CUE_ATLAS_PRO_2: Texture2D:
	get:
		if not _resources_cache.has("cue2"):
			_resources_cache["cue2"] = load("res://assets/cues/cue_atlas_professional_2_redesign.png")
		return _resources_cache["cue2"]

var _resources_cache := {}
var _app_bootstrap := APP_BOOTSTRAP.new()
var _app_shell := APP_SHELL.new(self)
var _app_launch_runner := APP_LAUNCH_RUNNER.new(self)
var _commerce_flow := COMMERCE_FLOW.new(self)
var _app_session := APP_SESSION.new()
var _app_navigator := APP_NAVIGATOR.new(_app_session)
var _app_ui_support := APP_UI_SUPPORT.new(self)
var _progression_ui := PROGRESSION_UI.new(self)
var _match_coordinator := MATCH_COORDINATOR.new(self)
var _match_hud := MATCH_HUD.new(self)
var _match_result_flow := MATCH_RESULT_FLOW.new(self)
var _online_flow := ONLINE_FLOW.new(self)
var _challenge_flow := CHALLENGE_FLOW.new(self)
var _career_flow := CAREER_FLOW.new(self)
var _tournament_flow := TOURNAMENT_FLOW.new(self)
var _campaign_flow := CAMPAIGN_FLOW.new(self)
var _first_run_auth_flow := FIRST_RUN_AUTH_FLOW.new(self)
var _mobile_orientation := MOBILE_ORIENTATION.new()
const EDITOR_ADMIN_UNLOCK_CODE := "MIDNIGHT-TESTE-60"

const COLOR_CYAN := Color("#19dc7b")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")
const STARTUP_RESOURCE_PATHS: Array[String] = [
	"res://gameplay/physics/pool_simulation.gd",
	"res://ui/touch_scroll_container.gd",
	"res://assets/icons/midnight_runout_icon.png",
	"res://assets/environments/premium_lounge_menu.png",
]
const MATCH_DIFFICULTIES := [
	{"id": &"beginner", "label": "Iniciante"},
	{"id": &"easy", "label": "Fácil"},
	{"id": &"normal", "label": "Médio"},
	{"id": &"hard", "label": "Difícil"},
	{"id": &"professional", "label": "Profissional"},
	{"id": &"master", "label": "Mestre"},
]
const SPECIAL_MODES := [
	{"id": &"nine_ball", "name": "BOLA 9 WPA", "subtitle": "Ordem e estratégia", "description": "Acerte primeiro a menor bola ativa. Uma combinação legal que encaçape a 9 vence; três faltas consecutivas perdem a partida.", "reward": 110},
	{"id": &"ten_ball", "name": "BOLA 10", "subtitle": "Ordem até a última", "description": "Acerte primeiro a menor bola ativa. A bola 10 volta se cair antes da hora e só vence quando for a última da mesa.", "reward": 125},
	{"id": &"odd_even", "name": "PAR OU ÍMPAR", "subtitle": "Regra brasileira • bola 1 castigo", "description": "A primeira bola define pares ou ímpares. Limpe seu grupo e, em uma tacada separada, encaçape a bola 1 para vencer.", "reward": 120},
	{"id": &"mode_61", "name": "MODO 61", "subtitle": "Some o valor das bolas", "description": "Cada bola vale seu número. Branca transfere pontos ao rival; sem bola numérica, sai a maior da mesa.", "reward": 140},
	{"id": &"time_attack", "name": "TIME ATTACK", "subtitle": "75 segundos", "description": "Duelo por pontos com 75 segundos no seu relógio. Cada bola legal vale 100; vence a maior pontuação.", "reward": 130},
	{"id": &"precision", "name": "DESAFIO DE PRECISÃO", "subtitle": "4 alvos • 6 tacadas", "description": "Corrida contra o rival: seja o primeiro a encaçapar quatro alvos, com no máximo seis tacadas.", "reward": 100},
	{"id": &"trick_shot", "name": "TRICK SHOT", "subtitle": "3 alvos • 3 tentativas", "description": "Use efeito e tabelas para marcar três alvos antes do rival. Faltas não pontuam.", "reward": 150},
	{"id": &"arcade", "name": "ARCADE COMBO", "subtitle": "Meta: 1.500 pontos", "description": "Corrida até 1.500 pontos: bolas legais consecutivas multiplicam o combo; uma falta zera a sequência.", "reward": 165},
	{"id": &"lucky_ball", "name": "BOLA DA SORTE", "subtitle": "Roleta dinâmica • alvo único", "description": "A cada turno, a roleta escolhe seu alvo. Encaçape a bola sorteada e faça mais pontos que seu adversário.", "reward": 145, "icon_slot": "lucky_ball"},
]


var screen: StringName:
	get:
		return _app_session.screen
	set(value):
		_app_session.screen = value
var game: PoolSimulation
var safe_root: MarginContainer
var status_label: Label
var turn_label: Label
var group_label: Label
var player_turn_ring: Control
var rival_turn_ring: Control
var match_clock_seconds: int = -1
var match_clock_limit: int = 20
var match_clock_player: int = -1
var match_clock_label: Label
var ring_progress: float = 0.0
var ring_tween: Tween
var modal: Control
var current_mode: StringName = &"quick_match"
var current_region: Dictionary = GameContent.REGIONS[0]
var current_cue: Dictionary = GameContent.cues()[0]
var current_npc: Dictionary = GameContent.npc("n00")
var pull_label: Label
var spin_button: Button
var powerup_button: Button
var aim_left_button: Button
var aim_right_button: Button
var match_table_slot: Control
var match_power_slot: Control
var match_play_area := Rect2()
var match_layout_revision: int = 0
var match_controls_on_side: bool = false
var aim_hold_timer: Timer
var aim_hold_direction: int = 0
var aim_hold_ticks: int = 0
var mode_stats_label: Label
var mode_61_hud: Mode61HUD
var ball_drawer: PocketedBallDrawer
var level_hud_label: Label
var level_hud_bar: ProgressBar
var _last_random_npc_id: String = ""
var group_notice: Control
var lan_status_label: Label
var lan_address_input: LineEdit
var lan_address_text: String = ""
var lan_room_code_label: Label
var selected_match_difficulty: StringName = &"normal"
var _selected_difficulty_active := false
var story_match_active := false
var tournament_match_active := false
var career_match_active := false
var challenge_match_active := false
var challenge_training_active := false
var challenge_training_config: Dictionary = {}
var challenge_training_failures := 0
var tournament_automated_test := false
var _automated_preview := false
var _editor_story_unlock_all := false
var _progression_match_event_id := ""
var _progression_match_started_msec := 0
var profile_name_input: LineEdit
var profile_avatar_preview: TextureRect
var profile_avatar_selection: int = 0
var profile_avatar_buttons: Dictionary = {}
var profile_editor_screen: ProfileEditorScreen

func _ready() -> void:
	_app_navigator.configure(self)
	await _start_global_preload()
	_app_bootstrap.configure(self)
	var launch_args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	if await _app_launch_runner.handle(launch_args):
		return
	# Testes, ferramentas e integrações podem solicitar uma rota enquanto o
	# preload inicial ainda está em andamento. Não sobrescreva essa navegação.
	if screen != &"splash" or _app_session.rendered_screen != &"":
		return
	show_splash()
	await get_tree().create_timer(1.15).timeout
	if screen == &"splash":
		if not _first_run_auth_flow.show_if_required():
			show_main_menu()

func _configure_mobile_orientation() -> void:
	_mobile_orientation.configure()
	if not DisplayServer.has_feature(DisplayServer.FEATURE_ORIENTATION):
		return
	if not DisplayServer.orientation_changed.is_connected(_on_device_orientation_changed):
		DisplayServer.orientation_changed.connect(_on_device_orientation_changed)

func _on_device_orientation_changed(_orientation: int) -> void:
	# Paisagem normal e invertida preservam as dimensões, mas o recorte da câmera
	# e a barra de gestos mudam de lado. Recalcule as margens no quadro seguinte.
	_apply_safe_margins.call_deferred()

func _start_global_preload() -> void:
	await LoadingManager.preload_resources(STARTUP_RESOURCE_PATHS, &"default")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_mobile_orientation.configure()
		_apply_safe_margins.call_deferred()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		_app_navigator.handle_native_back()
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		if screen == &"menu":
			# TranslationServer notifica a arvore enquanto ela ainda pode estar
			# processando o sinal de um botao. Reconstruir a tela nesse instante
			# tenta remover/adicionar filhos com o parent bloqueado pelo Godot.
			show_main_menu.call_deferred()

func _on_viewport_size_changed() -> void:
	_app_navigator.on_viewport_size_changed()

func _clear_screen() -> void:
	_campaign_flow.cancel_dialogue()
	_app_navigator.clear_screen(BACKDROP)

func _apply_safe_margins() -> void:
	_app_navigator.apply_safe_margins()

func _is_compact_layout() -> bool:
	return _app_navigator.is_compact_layout()

func _responsive_menu_columns() -> int:
	return _app_navigator.responsive_menu_columns()
func show_splash() -> void:
	_app_shell.show_splash()

func show_main_menu() -> void:
	_app_shell.show_main_menu()

func show_first_run_auth(force: bool = false) -> void:
	_first_run_auth_flow.show(force)

func show_play_mode_selection() -> void:
	_app_shell.show_play_mode_selection()

func show_competition_hub(section: StringName = &"leagues") -> void:
	_app_shell.show_competition_hub(section)

func show_rewards_hub() -> void:
	_app_shell.show_rewards_hub()

func show_events() -> void:
	_app_shell.show_events()

func show_challenge_map() -> void:
	_challenge_flow.show_map()

func _on_challenge_node_selected(node_id: String) -> void:
	_challenge_flow.on_node_selected(node_id)

func _start_selected_challenge() -> void:
	_challenge_flow.start_selected()

func _start_challenge_training(challenge: Dictionary) -> void:
	_challenge_flow.start_training(challenge)

func _finish_challenge_training(success: bool) -> void:
	_challenge_flow.finish_training(success)

func _demonstrate_challenge_training() -> void:
	await _challenge_flow.demonstrate_training()

func _confirm_new_challenge_run() -> void:
	_challenge_flow.confirm_new_run()

func _start_new_challenge_run() -> void:
	_challenge_flow.start_new_run()

func _show_challenge_reward_notice(result: Dictionary) -> void:
	_challenge_flow.show_reward_notice(result)

func _show_challenge_debug() -> void:
	_challenge_flow.show_debug()

func _run_challenge_debug_batch(amount: int) -> void:
	_challenge_flow.run_debug_batch(amount)

func show_progression() -> void:
	_app_shell.show_progression()

func _progression_player_name() -> String:
	return String(SaveService.player_profile().get("name", "Jogador"))

func show_trophy_room() -> void:
	_app_shell.show_trophy_room()

func show_profile_editor() -> void:
	_app_shell.show_profile_editor()

func _select_profile_avatar(avatar_index: int) -> void:
	_app_shell.select_profile_avatar(avatar_index)

func _save_player_profile() -> void:
	_app_shell.save_player_profile()
func show_quick_match_setup() -> void:
	_app_shell.show_quick_match_setup()

func _start_quick_match_from_setup() -> void:
	_app_shell.start_quick_match()

func show_career_hub() -> void:
	_career_flow.show_career_hub()

func _create_default_career() -> void:
	_career_flow._create_default_career()

func _career_start_next_season() -> void:
	_career_flow._career_start_next_season()

func _career_screen_root(title_text: String, back_action: Callable, include_currency: bool = true) -> VBoxContainer:
	return _career_flow.screen_root(title_text, back_action, include_currency)

func _format_number(value: int) -> String:
	var negative := value < 0
	var source := str(absi(value))
	var grouped := ""
	while source.length() > 3:
		grouped = ".%s%s" % [source.right(3), grouped]
		source = source.left(source.length() - 3)
	return ("-" if negative else "") + source + grouped

func show_career_section(section: String) -> void:
	_career_flow.show_career_section(section)

func show_career_pre_match() -> void:
	_career_flow.show_career_pre_match()

func _career_difficulty_for_overall(overall: int) -> StringName:
	return _career_flow.difficulty_for_overall(overall)

func _start_career_match() -> void:
	_career_flow.start_match()

func _simulate_career_match() -> void:
	_career_flow.simulate_match()

func _show_career_message(title_text: String, body_text: String, continue_action: Callable) -> void:
	_career_flow.show_message(title_text, body_text, continue_action)

func _enforce_career_touch_targets(root: Node) -> void:
	_career_flow.enforce_touch_targets(root)

func _start_mode(mode: StringName) -> void:
	story_match_active = false
	current_mode = mode
	_selected_difficulty_active = mode in [&"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade"]
	show_match()

func _start_special_mode(mode: StringName) -> void:
	story_match_active = false
	current_mode = mode
	_selected_difficulty_active = true
	current_region = GameContent.region(String(SaveService.data.selected_region))
	current_npc = _pick_random_npc(current_region)
	show_match()

func show_lan_lobby() -> void:
	_online_flow.show_lobby()

func show_online_room_setup() -> void:
	_online_flow.show_room_setup()

func _leave_lan_lobby() -> void:
	_online_flow.leave_lobby()

func _host_online_game() -> void:
	_online_flow.host_game()

func _matchmake_online_game() -> void:
	_online_flow.matchmake_game()

func _join_lan_game() -> void:
	_online_flow.join_game()

func _on_lan_address_text_changed(value: String) -> void:
	_online_flow.on_address_text_changed(value)

func _on_online_room_created(code: String) -> void:
	_online_flow.on_room_created(code)

func _on_lan_status_changed(message: String, is_error: bool) -> void:
	_online_flow.on_status_changed(message, is_error)

func _on_lan_match_started(player: int) -> void:
	_online_flow.on_match_started(player)

func _on_lan_state_received(state: Dictionary) -> void:
	_online_flow.on_state_received(state)

func _on_online_profile_received(profile: Dictionary) -> void:
	_match_hud.on_remote_profile_received(profile)

func _on_lan_remote_shot(angle: float, power: float, spin: Vector2, cue_id: String) -> void:
	_online_flow.on_remote_shot(angle, power, spin, cue_id)

func _on_lan_remote_cue_placement(requested_position: Vector2, committed: bool) -> void:
	_online_flow.on_remote_cue_placement(requested_position, committed)

func _on_remote_cue_pose_received(angle: float, power: float, spin: Vector2, phase: int, cosmetic_cue_id: String) -> void:
	_online_flow.on_remote_cue_pose(angle, power, spin, phase, cosmetic_cue_id)

func _on_authoritative_shot_received(angle: float, power: float, spin: Vector2, cue_id: String) -> void:
	_online_flow.on_authoritative_shot(angle, power, spin, cue_id)

func _on_online_connection_recovering(seconds_remaining: int) -> void:
	_online_flow.on_connection_recovering(seconds_remaining)

func _on_online_connection_recovered() -> void:
	_online_flow.on_connection_recovered()

func _on_lan_opponent_disconnected() -> void:
	_online_flow.on_opponent_disconnected()

func _on_online_rematch_started() -> void:
	_online_flow.on_rematch_started()

func show_modes() -> void:
	screen = &"modes"
	_clear_screen()
	var modes_screen := MODES_SCREEN.instantiate() as ModesScreen
	safe_root.add_child(modes_screen)
	modes_screen.build(self, SPECIAL_MODES)
func show_tournament() -> void:
	_tournament_flow.show_tournament()

func show_tournament_mode_selection() -> void:
	_tournament_flow.show_tournament_mode_selection()

func _create_tournament_from_ui(game_mode: StringName) -> void:
	_tournament_flow._create_tournament_from_ui(game_mode)

func show_tournament_resume() -> void:
	_tournament_flow.show_tournament_resume()

func show_tournament_draw() -> void:
	_tournament_flow.show_tournament_draw()

func show_tournament_hub() -> void:
	_tournament_flow.show_tournament_hub()

func show_tournament_groups() -> void:
	_tournament_flow.show_tournament_groups()

func show_tournament_bracket() -> void:
	_tournament_flow.show_tournament_bracket()

func show_tournament_eliminated() -> void:
	_tournament_flow.show_tournament_eliminated()

func show_tournament_champion() -> void:
	_tournament_flow.show_tournament_champion()

func _start_tournament_match(match_id: String) -> void:
	_tournament_flow.start_match(match_id)

func _finish_tournament_match(player_won: bool, pocketed_count: int) -> void:
	_tournament_flow.finish_match(player_won, pocketed_count)

func _continue_tournament_after_match() -> void:
	_tournament_flow.continue_after_match()

func _confirm_delete_tournament() -> void:
	_tournament_flow.confirm_delete()

func _delete_tournament_from_ui() -> void:
	_tournament_flow.delete_tournament()

func _start_new_tournament() -> void:
	_tournament_flow.start_new()

func _animate_tournament_highlight(control: Control) -> void:
	_tournament_flow.animate_highlight(control)
func _start_region_match(region_data: Dictionary, practice: bool) -> void:
	_campaign_flow.start_region_match(region_data, practice)

func _start_npc_match(region_data: Dictionary, npc_data: Dictionary) -> void:
	_campaign_flow.start_npc_match(region_data, npc_data)

func show_story_entry() -> void:
	_campaign_flow.show_story_entry()

func _continue_active_story_slot() -> void:
	_campaign_flow._continue_active_story_slot()

func _load_story_slot(index: int) -> void:
	_campaign_flow._load_story_slot(index)

func _create_story_slot(index: int) -> void:
	_campaign_flow._create_story_slot(index)

func show_regions() -> void:
	await _campaign_flow.show_regions()

func show_region_story(region_data: Dictionary) -> void:
	_campaign_flow.show_region_story(region_data)

func _show_npc_dialogue(region_data: Dictionary, npc_data: Dictionary) -> void:
	_campaign_flow._show_npc_dialogue(region_data, npc_data)

func _render_npc_dialogue_page() -> void:
	_campaign_flow._render_npc_dialogue_page()

func _advance_npc_dialogue() -> void:
	_campaign_flow._advance_npc_dialogue()

func _skip_npc_dialogue() -> void:
	_campaign_flow._skip_npc_dialogue()

func _finish_npc_dialogue(region_data: Dictionary, npc_data: Dictionary) -> void:
	_campaign_flow._finish_npc_dialogue(region_data, npc_data)

func _show_story_choice(region_data: Dictionary, npc_data: Dictionary, choice: Dictionary) -> void:
	_campaign_flow._show_story_choice(region_data, npc_data, choice)

func _select_story_choice(region_data: Dictionary, npc_data: Dictionary, option: Dictionary) -> void:
	_campaign_flow._select_story_choice(region_data, npc_data, option)
func show_shop(focus_id: String = "", category: String = "featured") -> void:
	await _commerce_flow.show_shop(focus_id, category)

func _confirm_shop_purchase(kind: String, item_id: String, category: String) -> void:
	_commerce_flow.confirm_purchase(kind, item_id, category)

func _complete_shop_purchase(kind: String, item_id: String, category: String, price: int) -> void:
	_commerce_flow.complete_purchase(kind, item_id, category, price)

func _equip_cue(cue_id: String) -> void:
	_commerce_flow.equip_cue(cue_id)

func show_customization(category: String = "cue", focus_id: String = "") -> void:
	await _commerce_flow.show_customization(category, focus_id)

func _equip_cosmetic(item_id: String, category: String) -> void:
	_commerce_flow.equip_cosmetic(item_id, category)

func show_powerup_shop() -> void:
	await _commerce_flow.show_powerup_shop()

func show_not_enough_coins() -> void:
	_commerce_flow.show_not_enough_coins()

func show_match() -> void:
	screen = &"match"
	_clear_screen()
	_progression_match_started_msec = Time.get_ticks_msec()
	_progression_match_event_id = _new_progression_event_id(String(current_mode))
	game = _match_coordinator.create_game()
	_app_navigator.attach_match_layer(game)
	_match_hud.build_match(game)
	var editor_story_test := story_match_active and _editor_story_unlock_all
	if current_mode == &"mode_61" and not MultiplayerManager.active and not bool(SaveService.data.get("mode_61_tutorial_complete", false)) and not _automated_preview and not editor_story_test:
		show_mode_61_tutorial.call_deferred()
	elif not MultiplayerManager.active and current_mode != &"lan_versus" and not bool(SaveService.data.tutorial_complete) and not _automated_preview and not editor_story_test:
		show_controls_tutorial.call_deferred()
	if mode_61_hud != null:
		_match_hud.reset_mode_61(game)
	_sync_match_input_state.call_deferred()

func _powerup_total() -> int:
	return _match_hud.powerup_total()

func show_match_powerups() -> void:
	_match_hud.show_powerups()

func _use_match_powerup(powerup_id: String) -> void:
	_match_hud.use_powerup(powerup_id)

func show_controls_tutorial() -> void:
	_match_hud.show_controls_tutorial()

func show_mode_61_tutorial() -> void:
	_match_hud.show_mode_61_tutorial()

func _on_status_changed(key: String) -> void:
	_match_hud.on_status_changed(key)

func _on_turn_changed(player: int, group_key: StringName) -> void:
	_match_hud.on_turn_changed(player, group_key)

func _on_turn_clock_changed(seconds_remaining: int, time_limit: int, player: int) -> void:
	_match_hud.on_turn_clock_changed(seconds_remaining, time_limit, player)

func _update_ring_progress(val: float) -> void:
	_match_hud.update_ring_progress(val)

func _draw_avatar_ring(ring: Control, is_player_ring: bool) -> void:
	_match_hud.draw_avatar_ring(ring, is_player_ring)

func _on_group_assigned(player: int, group_key: StringName) -> void:
	_match_hud.on_group_assigned(player, group_key)

func _show_group_notice(group_name: String) -> void:
	_match_hud.show_group_notice(group_name)

func _on_motion_changed(moving: bool) -> void:
	_match_hud.on_motion_changed(moving)

func _sync_match_input_state(moving_override: Variant = null) -> void:
	_match_hud.sync_input_state(moving_override)

func _update_pull_instruction(moving: bool) -> void:
	_match_hud.update_pull_instruction(moving)

func _on_ball_in_hand_changed(active: bool) -> void:
	_match_hud.on_ball_in_hand_changed(active)

func _on_pull_changed(value: float) -> void:
	_match_hud.on_pull_changed(value)

func _on_mode_stats_changed(summary: String) -> void:
	_match_hud.on_mode_stats_changed(summary)

func _on_point_race_changed(scores: Array[int], current_player: int, scoring_player: int, shot_gain: int, shot_balls: Array[int], message: String) -> void:
	_match_hud.on_point_race_changed(scores, current_player, scoring_player, shot_gain, shot_balls, message)

func _adjust_player_aim(direction: int) -> void:
	_match_hud.adjust_player_aim(direction)

func _start_aim_hold(direction: int) -> void:
	_match_hud.start_aim_hold(direction)

func _stop_aim_hold() -> void:
	_match_hud.stop_aim_hold()

func _on_aim_hold_timeout() -> void:
	_match_hud.on_aim_hold_timeout()

func _sync_match_play_area(force: bool = false) -> void:
	_match_hud.sync_match_play_area(force)

func show_spin_selector() -> void:
	_match_hud.show_spin_selector()

func show_pause() -> void:
	_match_hud.show_pause()

func _show_challenge_hint() -> void:
	_challenge_flow.show_hint()

func _abandon_challenge_run() -> void:
	_challenge_flow.abandon_run()

func _resume_match() -> void:
	if current_mode == &"career_match" and (CareerManager.commit_in_progress or bool(_career_flow.get("_frame_finished"))):
		return
	_close_modal()
	if game != null:
		game.paused = false

func _restart_match() -> void:
	_close_modal()
	if game != null:
		game.paused = false
		_progression_match_started_msec = Time.get_ticks_msec()
		_progression_match_event_id = _new_progression_event_id(String(current_mode))
		game.new_match()
		if current_mode == &"mode_61":
			_match_hud.reset_mode_61(game)
		if ball_drawer != null:
			ball_drawer.clear_balls()

func _return_to_menu() -> void:
	if current_mode == &"lan_versus" or MultiplayerManager.active:
		MultiplayerManager.disconnect_session()
	SaveService.save_now()
	story_match_active = false
	tournament_match_active = false
	show_main_menu()

func _leave_career_match() -> void:
	if CareerManager.commit_in_progress:
		return
	_close_modal()
	CareerManager.recover_interrupted_match()
	career_match_active = false
	show_career_hub()

func _on_match_finished(player_won: bool, pocketed_count: int) -> void:
	_match_result_flow.finish(player_won, pocketed_count)

func _show_premium_match_result(player_won: bool, pocketed_count: int, earned_coins: int, xp_result: Dictionary, options: Dictionary = {}) -> void:
	_match_hud.show_match_result(player_won, pocketed_count, earned_coins, xp_result, options)

func _finish_challenge_match(player_won: bool, pocketed_count: int) -> void:
	_challenge_flow.finish_match(player_won, pocketed_count)

func _finish_career_match(player_won: bool, pocketed_count: int) -> void:
	_career_flow.finish_match(player_won, pocketed_count)

func _continue_story_after_match() -> void:
	_campaign_flow.continue_after_match()

func show_story_ending() -> void:
	_campaign_flow.show_story_ending()

func _confirm_new_story_campaign() -> void:
	_campaign_flow.confirm_new_story_campaign()

func _start_new_story_campaign() -> void:
	_campaign_flow.start_new()

func _is_special_mode() -> bool:
	return current_mode in [&"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade", &"lucky_ball", &"challenge"]

func _current_mode_name() -> String:
	if current_mode == &"challenge":
		return "CIRCUITO INFINITO"
	for mode_data in SPECIAL_MODES:
		if mode_data.id == current_mode:
			return String(mode_data.name)
	return "PARTIDA"

func _special_mode_reward() -> int:
	for mode_data in SPECIAL_MODES:
		if mode_data.id == current_mode:
			return int(mode_data.reward)
	return 0

func _pick_random_npc(region_data: Dictionary) -> Dictionary:
	var candidates := GameContent.npcs_for_region(String(region_data.id))
	if candidates.is_empty():
		return GameContent.npc("n00")
	var pool := candidates.filter(func(npc_data: Dictionary) -> bool: return String(npc_data.id) != _last_random_npc_id)
	if pool.is_empty():
		pool = candidates
	var picked: Dictionary = pool[randi() % pool.size()]
	_last_random_npc_id = String(picked.id)
	return picked

func show_coin_store() -> void:
	_commerce_flow.show_coin_store()

func show_roulette() -> void:
	_commerce_flow.show_roulette()

func show_inventory(category: String = "cues", focus_id: String = "") -> void:
	_commerce_flow.show_inventory(category, focus_id)

func _on_store_updated() -> void:
	_commerce_flow.on_store_updated()

func _on_purchase_completed(_product_id: String, coins: int) -> void:
	_commerce_flow.on_purchase_completed(_product_id, coins)

func _on_reward_completed(coins: int) -> void:
	_commerce_flow.on_reward_completed(coins)

func _on_monetization_message(message: String) -> void:
	_commerce_flow.on_monetization_message(message)

func show_settings() -> void:
	_commerce_flow.show_settings()

func _on_runtime_profile_applied(game_state: Dictionary) -> void:
	_commerce_flow.apply_preferences(Dictionary(game_state.get("settings", {})))

func _on_event_notification(event_id: String, reward_id: String = "") -> void:
	if reward_id.is_empty():
		_app_shell.on_event_started(event_id)
	else:
		_app_shell.on_event_reward_available(event_id, reward_id)

func _on_settings_finished(_saved: bool, was_playing: bool) -> void:
	_close_modal()
	if was_playing and game != null:
		game.paused = false

func _on_settings_credits_requested() -> void:
	_close_modal()
	show_credits()

func _on_settings_quit_requested() -> void:
	_close_modal()
	show_quit_confirmation()

func _editor_admin_available() -> bool:
	return Engine.is_editor_hint() or OS.has_feature("editor")

func _is_story_region_unlocked(region_data: Dictionary) -> bool:
	return _editor_story_unlock_all or GameContent.is_region_unlocked(region_data, SaveService.data.defeated_npcs)

func _apply_editor_admin_code(code: String, feedback: Label = null) -> bool:
	if not _editor_admin_available():
		return false
	if code.strip_edges().to_upper() != EDITOR_ADMIN_UNLOCK_CODE:
		if feedback != null and is_instance_valid(feedback):
			feedback.text = "Código inválido. Nenhum progresso foi alterado."
			feedback.modulate = Color("#ff7b82")
		return false
	_editor_story_unlock_all = true
	if feedback != null and is_instance_valid(feedback):
		feedback.text = "6 distritos liberados nesta sessão. O save continua intacto."
		feedback.modulate = COLOR_CYAN
	return true

func show_credits() -> void:
	_app_shell.show_credits()

func show_quit_confirmation() -> void:
	_app_shell.show_quit_confirmation()

func _modal_panel(panel_size: Vector2) -> PanelContainer:
	return _app_navigator.modal_panel(panel_size)

func _schedule_modal_layout() -> void:
	_app_navigator.schedule_modal_layout()

func _close_modal() -> void:
	_campaign_flow.cancel_dialogue()
	_app_navigator.close_modal()
	_sync_match_input_state.call_deferred()

func _android_text_input() -> LineEdit:
	return _app_ui_support.android_text_input()

func _on_android_text_input_gui_input(event: InputEvent, text_input: LineEdit) -> void:
	_app_ui_support.on_android_text_input_gui_input(event, text_input)

func _request_android_text_keyboard(text_input: LineEdit) -> void:
	_app_ui_support.request_android_text_keyboard(text_input)

func _show_android_text_keyboard(text_input: LineEdit) -> void:
	_app_ui_support.show_android_text_keyboard(text_input)

func _display_keyboard_type_for(text_input: LineEdit) -> DisplayServer.VirtualKeyboardType:
	return _app_ui_support.display_keyboard_type_for(text_input)

func _option_row(parent: VBoxContainer, label_key: StringName, items: Array, values: Array, selected_value: String) -> HBoxContainer:
	return _app_ui_support.option_row(parent, label_key, items, values, selected_value)

func _difficulty_selector_panel(title_text: String, subtitle_text: String) -> PanelContainer:
	return _app_ui_support.difficulty_selector_panel(title_text, subtitle_text, MATCH_DIFFICULTIES)

func _selector_button(text_value: String, minimum_width: float) -> Button:
	return _app_ui_support.selector_button(text_value, minimum_width)

func _segmented_value_selector(items: Array, values: Array, selected_value: String, columns: int = 2) -> GridContainer:
	return _app_ui_support.segmented_value_selector(items, values, selected_value, columns)

func _normalize_match_difficulty(value: StringName) -> StringName:
	for difficulty_data in MATCH_DIFFICULTIES:
		if StringName(difficulty_data.id) == value:
			return value
	return &"normal"

func _set_match_difficulty(value: StringName, persist: bool = true) -> void:
	selected_match_difficulty = _normalize_match_difficulty(value)
	if persist:
		SaveService.data.settings.match_difficulty = String(selected_match_difficulty)
		SaveService.save_now()

func _match_difficulty_label(value: StringName) -> String:
	var normalized := _normalize_match_difficulty(value)
	for difficulty_data in MATCH_DIFFICULTIES:
		if StringName(difficulty_data.id) == normalized:
			return String(difficulty_data.label)
	return "Médio"

func _rival_difficulty_for_match() -> StringName:
	if tournament_match_active or career_match_active:
		return StringName(current_npc.get("difficulty", current_region.difficulty))
	if _selected_difficulty_active:
		return selected_match_difficulty
	return StringName(current_region.difficulty)

func _panel() -> PanelContainer:
	return _app_ui_support.panel()

func _currency_chip(clickable: bool = true) -> PanelContainer:
	return _app_ui_support.currency_chip(clickable)

func _level_chip(compact: bool = false) -> PanelContainer:
	return _app_ui_support.level_chip(compact)

func _xp_progress_bar(current_xp: int, required_xp: int, height: float = 14.0) -> ProgressBar:
	return _app_ui_support.xp_progress_bar(current_xp, required_xp, height)

func _append_progression_result(parent: VBoxContainer, result: Dictionary) -> void:
	_progression_ui.append_result(parent, result)

func _refresh_level_hud() -> void:
	_progression_ui.refresh_level_hud()

func _new_progression_event_id(activity_id: String) -> String:
	return "%s:%d:%d" % [activity_id, int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]

func _match_progression_context(player_won: bool, pocketed_count: int) -> Dictionary:
	var actions := 0
	var mission_metrics: Dictionary = {}
	if game != null:
		actions = maxi(0, int(game._rack_shot_number))
		mission_metrics = game.get_mission_match_snapshot(player_won)
	var context := {
		"completed":true,
		"actions":actions,
		"won":player_won,
		"pocketed":maxi(0, pocketed_count),
		"table_clear":player_won and pocketed_count >= 7,
		"duration_msec":maxi(0, Time.get_ticks_msec() - _progression_match_started_msec),
	}
	context.merge(mission_metrics, true)
	context["game_mode"] = String(current_mode)
	context["difficulty"] = String(_rival_difficulty_for_match())
	return context

func _portrait(index: int, minimum_size: Vector2) -> TextureRect:
	return _app_ui_support.portrait(index, minimum_size)

func _portrait_texture(index: int) -> Texture2D:
	return _app_ui_support.portrait_texture(index)

func _cue_preview(cue_data: Dictionary, minimum_size: Vector2) -> Control:
	return _app_ui_support.cue_preview(cue_data, minimum_size)

func _attribute_row(title: String, value: float) -> VBoxContainer:
	return _app_ui_support.attribute_row(title, value)

func _stat_bar(title: String, value: float) -> VBoxContainer:
	return _app_ui_support.stat_bar(title, value)

func _button(text_value: String, action: Callable, primary: bool = false, minimum_width: float = 150.0) -> Button:
	return _app_ui_support.button(text_value, action, primary, minimum_width)

func _label(text_value: String, font_size: int, color: Color, text_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return _app_ui_support.label(text_value, font_size, color, text_alignment)

func _unhandled_key_input(event: InputEvent) -> void:
	_app_navigator.handle_cancel_input(event)

func show_missions() -> void:
	_app_shell.show_missions()

func _on_mission_completed(title: String, achievement: bool) -> void:
	_app_shell.on_mission_completed(title, achievement)
