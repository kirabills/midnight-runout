extends Control

const STORY_STATE := preload("res://data/story_state.gd")
const COSMETIC_PREVIEW := preload("res://ui/cosmetic_preview.gd")
const MOBILE_UI_POLICY := preload("res://ui/core/mobile_ui_policy.gd")
const APP_ICON_LIBRARY := preload("res://ui/core/app_icon_library.gd")
const APP_UI_FACTORY := preload("res://ui/core/app_ui_factory.gd")
const COIN_STORE_SCREEN := preload("res://ui/screens/coin_store_screen.gd")
const ROULETTE_SCREEN := preload("res://ui/roulette/roulette_screen.gd")
const INVENTORY_SCREEN := preload("res://ui/screens/inventory_screen.gd")
const TROPHY_ROOM_SCREEN := preload("res://ui/screens/trophy_room_screen.gd")
const PREMIUM_HOME_SCREEN := preload("res://ui/premium/home_screen.gd")
const PREMIUM_COMPETITION_SCREEN := preload("res://ui/premium/competition_screen.gd")
const PREMIUM_PROFILE_SCREEN := preload("res://ui/premium/profile_screen.gd")
const PREMIUM_INVENTORY_SCREEN := preload("res://ui/premium/inventory_screen.gd")
const PREMIUM_SHOP_SCREEN := preload("res://ui/premium/shop_screen.gd")
const PREMIUM_MATCH_RESULT_PANEL := preload("res://ui/premium/match_result_panel.gd")
const PREMIUM_SETTINGS_SCREEN := preload("res://ui/premium/settings_screen.gd")
const PREMIUM_SHELL := preload("res://ui/premium/premium_shell.gd")
const CHALLENGE_MAP_VIEW := preload("res://ui/challenge_map_view.gd")
const CHALLENGE_FAMILY_CATALOG := preload("res://challenge/challenge_family_catalog.gd")
const CHALLENGE_SAVE_DATA := preload("res://challenge/challenge_save_data.gd")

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
const GAME_TITLE := "MIDNIGHT RUNOUT"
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
const EDITOR_ADMIN_UNLOCK_CODE := "MIDNIGHT-TESTE-60"

const COLOR_BG := Color("#04100f")
const COLOR_PANEL := Color("#08171c")
const COLOR_PANEL_LIGHT := Color("#102a2a")
const COLOR_CYAN := Color("#19dc7b")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")
const PROFILE_AVATAR_CHOICES: Array[int] = [0, 3, 7, 11, 15, 19, 23, 27, 30, 34, 38, 42, 45, 49, 53, 57]
const STARTUP_RESOURCE_PATHS: Array[String] = [
	"res://gameplay/physics/pool_simulation.gd",
	"res://ui/touch_scroll_container.gd",
	"res://assets/icons/midnight_runout_icon.png",
	"res://assets/environments/premium_lounge_menu.png",
]
const NPC_RESOURCE_PATHS: Array[String] = [
	"res://assets/characters/npc_atlas_a.png",
	"res://assets/characters/npc_atlas_b.png",
	"res://assets/characters/npc_atlas_c.png",
	"res://assets/characters/npc_atlas_d.png",
]
const SHOP_RESOURCE_PATHS: Array[String] = [
	"res://assets/cues/cue_atlas_premium_redesign.png",
	"res://assets/cues/cue_atlas_professional_2_redesign.png",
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
]

var screen: StringName = &"splash"
var game: PoolSimulation
var safe_root: MarginContainer
var _screen_transition_overlay: ColorRect
var _screen_transition_tween: Tween
var _screen_transition_revision: int = 0
var _rendered_screen: StringName = &""
var _screen_scroll_positions: Dictionary = {}
var _scroll_restore_revision: int = 0
var _modal_layout_revision: int = 0
var status_label: Label
var turn_label: Label
var group_label: Label
var _player_turn_ring: Control
var _rival_turn_ring: Control
var _match_clock_seconds: int = -1
var _match_clock_limit: int = 20
var _match_clock_player: int = -1
var _match_clock_label: Label
var _ring_progress: float = 0.0
var _ring_tween: Tween
var modal: Control
var _modal_entry_tween: Tween
var current_mode: StringName = &"quick_match"
var current_region: Dictionary = GameContent.REGIONS[0]
var current_cue: Dictionary = GameContent.cues()[0]
var current_npc: Dictionary = GameContent.npc("n00")
var pull_label: Label
var spin_button: Button
var powerup_button: Button
var aim_left_button: Button
var aim_right_button: Button
var _match_table_slot: Control
var _match_power_slot: Control
var _match_play_area := Rect2()
var _match_layout_revision: int = 0
var _match_controls_on_side: bool = false
var _aim_hold_timer: Timer
var _aim_hold_direction: int = 0
var _aim_hold_ticks: int = 0
var mode_stats_label: Label
var mode_61_hud: Mode61HUD
var ball_drawer: PocketedBallDrawer
var level_hud_label: Label
var level_hud_bar: ProgressBar
var _dialogue_region: Dictionary = {}
var _dialogue_npc: Dictionary = {}
var _dialogue_lines: Array = []
var _dialogue_index: int = 0
var _dialogue_speaker_label: Label
var _dialogue_body_label: Label
var _dialogue_progress_label: Label
var _dialogue_next_button: Button
var _dialogue_portrait: TextureRect
var _dialogue_tween: Tween
var _last_random_npc_id: String = ""
var _group_notice: Control
var _lan_status_label: Label
var _lan_address_input: LineEdit
var _lan_address_text: String = ""
var _lan_room_code_label: Label
var selected_match_difficulty: StringName = &"normal"
var _selected_difficulty_active := false
var story_match_active := false
var tournament_match_active := false
var career_match_active := false
var challenge_match_active := false
var challenge_training_active := false
var challenge_training_config: Dictionary = {}
var challenge_training_failures := 0
var _tournament_automated_test := false
var _editor_story_unlock_all := false
var _progression_match_event_id := ""
var _progression_match_started_msec := 0
var _profile_name_input: LineEdit
var _profile_avatar_preview: TextureRect
var _profile_avatar_selection: int = 0
var _profile_avatar_buttons: Dictionary = {}

var _mission_completed_titles: Array[String] = []

func _ready() -> void:
	_configure_mobile_orientation()
	await _start_global_preload()
	
	MissionManager.completed.connect(_on_mission_completed)
	set_process_unhandled_key_input(true)
	selected_match_difficulty = _normalize_match_difficulty(StringName(SaveService.data.settings.get("match_difficulty", "normal")))
	if not get_viewport().size_changed.is_connected(_on_viewport_size_changed):
		get_viewport().size_changed.connect(_on_viewport_size_changed)
	if not MonetizationService.purchase_completed.is_connected(_on_purchase_completed):
		MonetizationService.purchase_completed.connect(_on_purchase_completed)
		MonetizationService.purchase_failed.connect(_on_monetization_message)
		MonetizationService.purchase_pending.connect(_on_monetization_message)
		MonetizationService.reward_completed.connect(_on_reward_completed)
		MonetizationService.store_updated.connect(_on_store_updated)
	if not MultiplayerManager.status_changed.is_connected(_on_lan_status_changed):
		MultiplayerManager.status_changed.connect(_on_lan_status_changed)
		MultiplayerManager.room_created.connect(_on_online_room_created)
		MultiplayerManager.match_started.connect(_on_lan_match_started)
		MultiplayerManager.opponent_disconnected.connect(_on_lan_opponent_disconnected)
		MultiplayerManager.connection_recovering.connect(_on_online_connection_recovering)
		MultiplayerManager.connection_recovered.connect(_on_online_connection_recovered)
		MultiplayerManager.state_received.connect(_on_lan_state_received)
		MultiplayerManager.remote_shot_received.connect(_on_lan_remote_shot)
		MultiplayerManager.authoritative_shot_received.connect(_on_authoritative_shot_received)
		MultiplayerManager.remote_cue_placement_received.connect(_on_lan_remote_cue_placement)
		MultiplayerManager.remote_cue_pose_received.connect(_on_remote_cue_pose_received)
	TranslationServer.set_locale(String(SaveService.data.settings.language))
	var launch_args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	if launch_args.has("--mission-smoke"):
		_run_mission_smoke.call_deferred()
		return
	if launch_args.has("--mission-reload-smoke"):
		_run_mission_reload_smoke.call_deferred()
		return
	if launch_args.has("inventory-smoke") or launch_args.has("--inventory-smoke"):
		_run_inventory_smoke.call_deferred()
		return
	if launch_args.has("visual-test-menu") or launch_args.has("--visual-test-menu"):
		show_main_menu()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-match-result") or launch_args.has("--visual-test-match-result"):
		show_main_menu()
		_show_premium_match_result(true, 7, 180, {"xp_awarded": 95})
		screen = &"match_result"
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-competition-hub") or launch_args.has("--visual-test-competition-hub"):
		_prepare_career_visual_state()
		show_competition_hub()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-rewards-hub") or launch_args.has("--visual-test-rewards-hub"):
		show_rewards_hub()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-settings") or launch_args.has("--visual-test-settings"):
		show_main_menu()
		show_settings()
		screen = &"settings"
		for argument_value: Variant in launch_args:
			var argument := String(argument_value).trim_prefix("--")
			if argument.begins_with("settings-tab="):
				var settings_view := find_child("SettingsScreen", true, false) as PremiumSettingsScreen
				if settings_view != null:
					settings_view.show_tab(StringName(argument.trim_prefix("settings-tab=")))
				break
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-accessibility") or launch_args.has("--visual-test-accessibility"):
		SaveService.data.settings["text_scale"] = 1.15
		SaveService.data.settings["high_contrast"] = true
		show_main_menu()
		screen = &"accessibility_menu"
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-quick-match") or launch_args.has("--visual-test-quick-match"):
		show_main_menu()
		show_quick_match_setup()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-loading") or launch_args.has("--visual-test-loading"):
		show_main_menu()
		await get_tree().create_timer(0.20).timeout
		LoadingManager.show_context_preview(&"default")
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-career") or launch_args.has("--visual-test-career"):
		_prepare_career_visual_state()
		show_career_hub()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-career-pre-match") or launch_args.has("--visual-test-career-pre-match"):
		_prepare_career_visual_state()
		show_career_pre_match()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-career-standings") or launch_args.has("--visual-test-career-standings"):
		_prepare_career_visual_state()
		show_career_section("standings")
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-career-history") or launch_args.has("--visual-test-career-history"):
		_prepare_career_visual_state()
		for visual_round in range(7, CareerSeasonManager.league_round_count()):
			CareerManager.complete_real_match(visual_round != 12, 4 if visual_round != 12 else 2, 2 if visual_round != 12 else 4)
		show_career_section("history")
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-progression") or launch_args.has("--visual-test-progression"):
		show_progression()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-trophy-room") or launch_args.has("--visual-test-trophy-room"):
		show_trophy_room()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-challenge") or launch_args.has("--visual-test-challenge"):
		ChallengeModeManager.start_run(424242, 1)
		show_challenge_map()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-challenge-details"):
		ChallengeModeManager.start_run(424242, 1)
		show_challenge_map()
		_on_challenge_node_selected(ChallengeModeManager.available_node_ids()[0])
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-challenge-match") or launch_args.has("--visual-test-challenge-match"):
		ChallengeModeManager.start_run(606060, 1)
		var visual_nodes: Array[String] = ChallengeModeManager.available_node_ids()
		if not visual_nodes.is_empty():
			ChallengeModeManager.select_node(visual_nodes[0])
			_start_selected_challenge()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("reference-opening-smoke"):
		await _run_reference_opening_smoke(launch_args.has("capture-ui") or launch_args.has("--capture-ui"))
		return
	if launch_args.has("challenge-integration-smoke") or launch_args.has("--challenge-integration-smoke"):
		await _run_challenge_integration_smoke()
		return
	if launch_args.has("challenge-reload-smoke") or launch_args.has("--challenge-reload-smoke"):
		await _run_challenge_reload_smoke()
		return
	if launch_args.has("visual-test-profile-editor") or launch_args.has("--visual-test-profile-editor"):
		show_profile_editor()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-level-up") or launch_args.has("--visual-test-level-up"):
		SaveService.data = SaveService.defaults()
		SaveService.data["tutorial_complete"] = true
		CosmeticManager.persistence_enabled = false
		CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
		SaveService.data["cosmetics"] = CosmeticManager.state
		ProgressionManager.persistence_enabled = false
		ProgressionManager.reset_for_tests(145)
		current_mode = &"quick_match"
		story_match_active = false
		tournament_match_active = false
		career_match_active = false
		_selected_difficulty_active = true
		show_match()
		game._rack_shot_number = 3
		_on_match_finished(true, 4)
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("progression-integration-smoke") or launch_args.has("--progression-integration-smoke"):
		await _run_progression_integration_smoke()
		return
	if launch_args.has("progression-reload-smoke") or launch_args.has("--progression-reload-smoke"):
		await _run_progression_reload_smoke()
		return
	if launch_args.has("profile-integration-smoke") or launch_args.has("--profile-integration-smoke"):
		await _run_profile_integration_smoke()
		return
	if launch_args.has("profile-reload-smoke") or launch_args.has("--profile-reload-smoke"):
		await _run_profile_reload_smoke()
		return
	if launch_args.has("music-integration-smoke") or launch_args.has("--music-integration-smoke"):
		await _run_music_integration_smoke()
		return
	if launch_args.has("music-reload-smoke") or launch_args.has("--music-reload-smoke"):
		await _run_music_reload_smoke()
		return
	if launch_args.has("career-integration-smoke") or launch_args.has("--career-integration-smoke"):
		await _run_career_integration_smoke()
		return
	if launch_args.has("career-reload-smoke") or launch_args.has("--career-reload-smoke"):
		await _run_career_reload_smoke()
		return
	if launch_args.has("visual-test-customization") or launch_args.has("--visual-test-customization"):
		show_customization("table")
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-cosmetic-match") or launch_args.has("--visual-test-cosmetic-match"):
		CosmeticManager.persistence_enabled = false
		CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
		for cosmetic_id in ["table_neon", "cloth_neon", "balls_neon", "shot_neon", "ball_fx_energy", "pocket_neon", "trajectory_neon"]:
			if not CosmeticManager.state.owned.has(cosmetic_id):
				CosmeticManager.state.owned.append(cosmetic_id)
			CosmeticManager.equip(cosmetic_id)
		SaveService.data.selected_cue = "cue_09"
		show_match()
		_prepare_static_visual_match_turn()
		game.aim_angle = -0.08
		game._spawn_cosmetic_effect(game.shot_cosmetic_visual, Vector2(250, 250), Vector2.RIGHT, 0.65, 6.0)
		game.queue_redraw()
		await get_tree().create_timer(0.08).timeout
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-editor-admin") or launch_args.has("--visual-test-editor-admin"):
		show_main_menu()
		show_settings()
		screen = &"editor_admin"
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-tournament-selection") or launch_args.has("--visual-test-tournament-selection"):
		show_tournament_mode_selection()
		screen = &"tournament_selection"
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-tournament-draw") or launch_args.has("--visual-test-tournament-draw"):
		_prepare_tournament_visual_state(&"groups")
		show_tournament_draw()
		screen = &"tournament_draw"
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-tournament-groups") or launch_args.has("--visual-test-tournament-groups"):
		_prepare_tournament_visual_state(&"groups")
		show_tournament_groups()
		screen = &"tournament_groups"
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-tournament-bracket") or launch_args.has("--visual-test-tournament-bracket"):
		_prepare_tournament_visual_state(&"bracket")
		show_tournament_bracket()
		screen = &"tournament_bracket"
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-tournament-champion") or launch_args.has("--visual-test-tournament-champion"):
		_prepare_tournament_visual_state(&"champion")
		show_tournament_champion()
		screen = &"tournament_champion"
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-tournament-eliminated") or launch_args.has("--visual-test-tournament-eliminated"):
		_prepare_tournament_visual_state(&"eliminated")
		show_tournament_eliminated()
		screen = &"tournament_eliminated"
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("tournament-integration-smoke") or launch_args.has("--tournament-integration-smoke"):
		await _run_tournament_integration_smoke()
		return
	if launch_args.has("ui-translation-smoke") or launch_args.has("--ui-translation-smoke"):
		show_main_menu()
		await _run_translation_refresh_smoke()
		return
	if launch_args.has("visual-test-spin") or launch_args.has("--visual-test-spin"):
		show_match()
		show_spin_selector.call_deferred()
		return
	if launch_args.has("visual-test-match") or launch_args.has("--visual-test-match"):
		show_match()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-rival-cue") or launch_args.has("--visual-test-rival-cue"):
		show_match()
		_prepare_static_visual_match_turn()
		game.rules.current_player = 1
		game.controls_locked = true
		game._ai_cue_visible = true
		game.aim_angle = -0.28
		game.cue_pull = 0.34
		_on_turn_changed(1, &"group_open")
		_on_status_changed("%s PREPARA A TACADA" % String(current_npc.name).to_upper())
		game.queue_redraw()
		screen = &"rival_cue"
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-ball-in-hand") or launch_args.has("--visual-test-ball-in-hand"):
		show_match()
		_prepare_static_visual_match_turn()
		game.controls_locked = false
		game.rules.current_player = 0
		game.ball_in_hand = true
		game._opening_placement_active = false
		_on_turn_clock_changed(24, 24, 0)
		game.queue_redraw()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-ai-ball-in-hand") or launch_args.has("--visual-test-ai-ball-in-hand"):
		show_match()
		_prepare_static_visual_match_turn()
		game.controls_locked = true
		var visual_cue: Variant = game._ball_by_number(0)
		game._ai_ball_in_hand_visual_start = Vector2(220, 250)
		game._ai_ball_in_hand_visual_target = Vector2(390, 155)
		game._ai_ball_in_hand_visual_progress = 0.58
		game._ai_ball_in_hand_visual_active = true
		visual_cue.position = game._ai_ball_in_hand_visual_start.lerp(game._ai_ball_in_hand_visual_target, game._ai_ball_in_hand_visual_progress)
		visual_cue.previous_position = visual_cue.position
		game.queue_redraw()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-target-feedback") or launch_args.has("--visual-test-target-feedback"):
		show_match()
		_prepare_static_visual_match_turn()
		game.rules.groups = [EightBallRules.Group.SOLIDS, EightBallRules.Group.STRIPES]
		for visual_ball in game.balls:
			visual_ball.pocketed = visual_ball.number not in [0, 10]
		var visual_cue: Variant = game._ball_by_number(0)
		var visual_target: Variant = game._ball_by_number(10)
		visual_cue.position = Vector2(260, 250)
		visual_target.position = Vector2(720, 250)
		game.aim_angle = 0.0
		game.queue_redraw()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-rolling") or launch_args.has("--visual-test-rolling"):
		show_match()
		await _run_rolling_visual_test(launch_args)
		return
	if launch_args.has("watch-spin-test") or launch_args.has("--watch-spin-test"):
		await _run_watch_spin_test()
		return
	if launch_args.has("watch-cue-attributes") or launch_args.has("--watch-cue-attributes"):
		await _run_watch_cue_attributes()
		return
	if launch_args.has("visual-test-mode61") or launch_args.has("--visual-test-mode61"):
		_start_special_mode(&"mode_61")
		game.point_rules.scores = [34, 42]
		game.point_rules.current_player = 1
		game._sync_point_race_scores()
		_on_point_race_changed([34, 42], 1, 1, 12, [12], "FALTAM 19 PONTOS")
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("watch-master-match") or launch_args.has("--watch-master-match"):
		await _run_watch_master_match()
		return
	if launch_args.has("visual-test-corner-aim") or launch_args.has("--visual-test-corner-aim"):
		show_match()
		var cue: Variant = game.balls[0]
		game.aim_angle = cue.position.direction_to(Vector2(50, 0)).angle()
		game.queue_redraw()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-regions") or launch_args.has("--visual-test-regions"):
		show_regions()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-story-slots") or launch_args.has("--visual-test-story-slots"):
		show_story_entry()
		await _capture_visual_if_requested(launch_args)
		return
	var visual_shop_category := ""
	var visual_shop_item := ""
	for launch_argument: String in launch_args:
		if launch_argument.begins_with("--visual-test-shop=") or launch_argument.begins_with("visual-test-shop="):
			visual_shop_category = launch_argument.get_slice("=", 1)
		elif launch_argument.begins_with("--visual-test-shop-item=") or launch_argument.begins_with("visual-test-shop-item="):
			visual_shop_item = launch_argument.get_slice("=", 1)
	if not visual_shop_category.is_empty() or launch_args.has("visual-test-shop") or launch_args.has("--visual-test-shop"):
		show_shop(visual_shop_item, visual_shop_category if not visual_shop_category.is_empty() else "cues")
		await get_tree().create_timer(1.25).timeout
		if not visual_shop_item.is_empty():
			screen = StringName("shop-%s" % visual_shop_item)
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-inventory") or launch_args.has("--visual-test-inventory"):
		show_inventory()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-powerups") or launch_args.has("--visual-test-powerups"):
		show_powerup_shop()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-coins") or launch_args.has("--visual-test-coins"):
		show_coin_store()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-roulette") or launch_args.has("--visual-test-roulette"):
		show_roulette()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-missions") or launch_args.has("--visual-test-missions"):
		show_missions()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("roulette-smoke") or launch_args.has("--roulette-smoke"):
		show_roulette()
		var roulette_view := safe_root.find_child("RouletteScreen", true, false) as RouletteScreen
		var roulette_ok := await roulette_view.run_smoke_test()
		get_tree().quit(0 if roulette_ok else 1)
		return
	if launch_args.has("visual-test-dialogue") or launch_args.has("--visual-test-dialogue"):
		show_region_story(GameContent.REGIONS[0])
		_show_npc_dialogue(GameContent.REGIONS[0], GameContent.npc("n00"))
		await get_tree().create_timer(1.6).timeout
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-story-choice") or launch_args.has("--visual-test-story-choice"):
		show_regions()
		var choice_npc := GameContent.npc("n09")
		_show_story_choice(GameContent.REGIONS[1], choice_npc, choice_npc.choice)
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("pc-input-smoke") or launch_args.has("--pc-input-smoke"):
		show_match()
		game._opening_player_override = 0
		game.new_match()
		await _run_pc_input_smoke_test()
		return
	if launch_args.has("special-rival-smoke") or launch_args.has("--special-rival-smoke"):
		_start_special_mode(&"arcade")
		await _run_special_rival_smoke_test()
		return
	if launch_args.has("mode61-smoke") or launch_args.has("--mode61-smoke"):
		_start_special_mode(&"mode_61")
		await _run_mode_61_smoke_test()
		return
	if launch_args.has("visual-test-modes") or launch_args.has("--visual-test-modes"):
		show_modes()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("special-modes-scroll-smoke") or launch_args.has("--special-modes-scroll-smoke"):
		await _run_special_modes_scroll_smoke_test()
		return
	if launch_args.has("visual-test-online") or launch_args.has("--visual-test-online"):
		show_lan_lobby()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-special") or launch_args.has("--visual-test-special"):
		_start_special_mode(&"arcade")
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-drawer") or launch_args.has("--visual-test-drawer"):
		show_match()
		# Estado estático de inspeção: exibe mesa, gaveta e slider sem aguardar o
		# sorteio de abertura nem iniciar física.
		_prepare_static_visual_match_turn()
		for ball_number in [1, 9, 3, 11, 8, 14]:
			ball_drawer.add_ball(ball_number)
		await get_tree().create_timer(0.32).timeout
		game.queue_redraw()
		await _capture_visual_if_requested(launch_args)
		return
	show_splash()
	await get_tree().create_timer(1.15).timeout
	if screen == &"splash":
		show_main_menu()

func _configure_mobile_orientation() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_ORIENTATION):
		return
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	if not DisplayServer.orientation_changed.is_connected(_on_device_orientation_changed):
		DisplayServer.orientation_changed.connect(_on_device_orientation_changed)

func _on_device_orientation_changed(_orientation: int) -> void:
	# Paisagem normal e invertida preservam as dimensões, mas o recorte da câmera
	# e a barra de gestos mudam de lado. Recalcule as margens no quadro seguinte.
	_apply_safe_margins.call_deferred()

func _start_global_preload() -> void:
	await LoadingManager.preload_resources(STARTUP_RESOURCE_PATHS, &"default")

func _prepare_static_visual_match_turn() -> void:
	game._ai_analysis_token += 1
	game._lag_active = false
	game._opening_draw_visible = false
	game._opening_draw_result_revealed = true
	game._opening_placement_active = false
	game.rules.current_player = game.local_player
	game.nine_rules.current_player = game.local_player
	game.point_rules.current_player = game.local_player
	game.controls_locked = false

func _capture_visual_if_requested(launch_args: Array) -> void:
	if not launch_args.has("capture-ui") and not launch_args.has("--capture-ui"):
		return
	await get_tree().create_timer(0.30).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var viewport_texture := get_viewport().get_texture()
	if viewport_texture == null:
		push_error("Captura visual indisponível no renderizador atual")
		get_tree().quit(1)
		return
	var image := viewport_texture.get_image()
	if image == null:
		push_error("Captura visual não produziu uma imagem")
		get_tree().quit(1)
		return
	var capture_directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.tooling"))
	var capture_error := image.save_png("res://.tooling/capture-%s.png" % String(screen)) if capture_directory_error == OK else capture_directory_error
	if capture_error != OK:
		push_error("Não foi possível salvar a captura visual: erro %d" % capture_error)
		get_tree().quit(1)
		return
	get_tree().quit()

func _prepare_career_visual_state() -> void:
	CareerManager.persistence_enabled = false
	CareerManager.state = CareerManager._default_state()
	CareerManager.create_career("Você")
	for index in range(7):
		var won: bool = index not in [2, 5]
		CareerManager.complete_real_match(won, 4 if won else 2, 2 if won else 4)

func _prepare_tournament_visual_state(target: StringName) -> void:
	TournamentManager.persistence_enabled = false
	TournamentManager.create_tournament(&"mode_61", 32, 61061)
	if target == &"groups":
		var opening_match := TournamentManager.current_human_match()
		TournamentManager.begin_human_match(String(opening_match.match_id))
		TournamentManager.record_human_result(true, 61, 37)
		return
	if target == &"eliminated":
		for loss_index in range(3):
			var losing_match := TournamentManager.current_human_match()
			TournamentManager.begin_human_match(String(losing_match.match_id))
			TournamentManager.record_human_result(false, 38 + loss_index, 61)
		return
	for group_win in range(3):
		var group_match := TournamentManager.current_human_match()
		TournamentManager.begin_human_match(String(group_match.match_id))
		TournamentManager.record_human_result(true, 61, 31 + group_win * 4)
	if target == &"bracket":
		return
	var safety_counter := 0
	while String(TournamentManager.state.status) == "active" and safety_counter < 4:
		var knockout_match := TournamentManager.current_human_match()
		if knockout_match.is_empty():
			break
		TournamentManager.begin_human_match(String(knockout_match.match_id))
		TournamentManager.record_human_result(true, 61, 48)
		safety_counter += 1

func _run_tournament_integration_smoke() -> void:
	_tournament_automated_test = true
	TournamentManager.persistence_enabled = false
	var passed := true
	for mode_id in [&"eight_ball", &"nine_ball", &"mode_61"]:
		TournamentManager.create_tournament(mode_id, 32, 73000 + String(mode_id).length())
		var match_data := TournamentManager.current_human_match()
		_start_tournament_match(String(match_data.match_id))
		var configured: bool = game != null and game.game_mode == mode_id and tournament_match_active
		if mode_id == &"mode_61" and game != null:
			game.point_rules.scores = [61, 44]
		_finish_tournament_match(true, 3)
		var recorded: bool = String(TournamentManager.match_by_id(String(match_data.match_id)).status) == TournamentManager.MATCH_FINISHED
		passed = passed and configured and recorded
		_close_modal()
		await get_tree().process_frame
	if passed:
		print("TOURNAMENT INTEGRATION SMOKE: PASS • 8 Ball, 9 Ball e 61")
		_finish_pc_smoke(0)
	else:
		push_error("TOURNAMENT INTEGRATION SMOKE: FAIL")
		_finish_pc_smoke(1)

func _run_translation_refresh_smoke() -> void:
	# Reproduz a notificacao que acontece ao salvar o idioma nos ajustes.
	# O log do Godot detecta qualquer mutacao indevida da arvore durante o teste.
	var original_locale := TranslationServer.get_locale()
	var test_locale := "en" if original_locale != "en" else "pt_BR"
	TranslationServer.set_locale(test_locale)
	await get_tree().process_frame
	await get_tree().process_frame
	TranslationServer.set_locale(original_locale)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen == &"menu" and safe_root != null and is_instance_valid(safe_root):
		print("UI TRANSLATION SMOKE: PASS")
		_finish_pc_smoke(0)
	else:
		push_error("UI TRANSLATION SMOKE: FAIL - menu nao foi reconstruido")
		_finish_pc_smoke(1)

func _run_rolling_visual_test(launch_args: Array) -> void:
	# Cenário visual reproduzível: uma listrada lenta cruza o pano na diagonal
	# enquanto número e faixa percorrem a superfície orientada pelo quaternion.
	game._ai_analysis_token += 1
	game._opening_draw_visible = false
	game._opening_placement_active = false
	game.ball_in_hand = false
	game.controls_locked = true
	game._rack_shot_number = 1
	for ball in game.balls:
		ball.pocketed = ball.number != 10
	var test_ball: Variant = game._ball_by_number(10)
	test_ball.pocketed = false
	test_ball.position = Vector2(185, 155)
	test_ball.previous_position = test_ball.position
	game._prepare_ball_shot(test_ball, Vector2(0.82, 0.57).normalized(), 175.0, Vector2(0.08, 0.18))
	game._shot_active = true
	game.motion_changed.emit(true)
	var capture_delays: Array[float] = [0.03, 0.14, 0.14]
	for frame_index in range(3):
		await get_tree().create_timer(capture_delays[frame_index]).timeout
		if launch_args.has("capture-ui") or launch_args.has("--capture-ui"):
			await get_tree().process_frame
			var image := get_viewport().get_texture().get_image()
			image.save_png("res://.tooling/capture-rolling-%d.png" % (frame_index + 1))
	if launch_args.has("capture-ui") or launch_args.has("--capture-ui"):
		game._shot_active = false
		test_ball.pocketed = true
		var cue_ball: Variant = game._ball_by_number(0)
		cue_ball.pocketed = false
		cue_ball.position = Vector2(360, 250)
		cue_ball.previous_position = cue_ball.position
		game._reset_ball_motion(cue_ball)
		game.controls_locked = false
		game.aim_angle = -0.22
		game.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		var cue_image := get_viewport().get_texture().get_image()
		cue_image.save_png("res://.tooling/capture-cue-antialias.png")
		game.controls_locked = true
		for ball in game.balls:
			ball.pocketed = ball.number < 9
		for striped_number in range(9, 16):
			var striped_ball: Variant = game._ball_by_number(striped_number)
			striped_ball.pocketed = false
			striped_ball.position = Vector2(350.0 + float(striped_number - 9) * 48.0, 250.0)
			striped_ball.previous_position = striped_ball.position
			striped_ball.orientation = (Quaternion(Vector3.RIGHT, -PI * 0.5 + float(striped_number - 9) * 0.32) * Quaternion(Vector3.UP, float(striped_number - 9) * 0.18)).normalized()
			striped_ball.previous_orientation = striped_ball.orientation
			game._reset_ball_motion(striped_ball)
		game.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		var striped_image := get_viewport().get_texture().get_image()
		striped_image.save_png("res://.tooling/capture-striped-lighting.png")
		get_tree().quit()

func _run_watch_spin_test() -> void:
	# Diagnóstico observável com a física autoritativa. As quatro tacadas usam
	# a branca real da partida e permitem comparar avanço, recuo e efeito lateral.
	current_mode = &"practice"
	show_match()
	game._ai_analysis_token += 1
	game._opening_draw_visible = false
	game._opening_placement_active = false
	game.ball_in_hand = false
	game.controls_locked = true
	game.physics_debug_enabled = true
	var log_file := FileAccess.open("res://.tooling/watch-spin-test.jsonl", FileAccess.WRITE)
	await get_tree().create_timer(2.0).timeout
	var results: Array[Dictionary] = []
	results.append(await _run_spin_collision_case("EFEITO PARA FRENTE", Vector2(0.0, 0.88), true, log_file))
	results.append(await _run_spin_collision_case("EFEITO PARA TRÁS", Vector2(0.0, -0.88), false, log_file))
	results.append(await _run_spin_cushion_case("EFEITO LATERAL DIREITO", 0.92, 1.0, log_file))
	results.append(await _run_spin_cushion_case("EFEITO LATERAL ESQUERDO", -0.92, -1.0, log_file))
	var passed: bool = results.all(func(result: Dictionary) -> bool: return bool(result.get("passed", false)))
	var summary := "SPIN CONFIRMADO: 4/4 testes físicos aprovados" if passed else "SPIN: foi encontrada uma divergência"
	game.status_changed.emit(summary)
	print(summary, " • ", results)
	if log_file != null:
		log_file.store_line(JSON.stringify({"event":"summary", "passed":passed, "results":results}))
		log_file.close()
	await get_tree().create_timer(7.0).timeout
	get_tree().quit(0 if passed else 1)

func _run_watch_cue_attributes() -> void:
	current_mode = &"practice"
	show_match()
	game._ai_analysis_token += 1
	game._opening_draw_visible = false
	game._opening_placement_active = false
	game.ball_in_hand = false
	game.controls_locked = true
	game.physics_debug_enabled = true
	var starter: Dictionary = GameContent.cues()[0]
	var best: Dictionary = GameContent.cues()[-1]
	var log_file := FileAccess.open("res://.tooling/watch-cue-attributes.jsonl", FileAccess.WRITE)
	await get_tree().create_timer(1.8).timeout
	await _show_cue_aim_comparison(starter, "TACO INICIAL", log_file)
	await _show_cue_aim_comparison(best, "TACO LENDÁRIO", log_file)
	var starter_result := await _run_cue_attribute_shot(starter, "TACO INICIAL", log_file)
	var best_result := await _run_cue_attribute_shot(best, "TACO LENDÁRIO", log_file)
	var passed := (
		float(best_result.launch_speed) > float(starter_result.launch_speed) + 180.0
		and float(best_result.applied_spin) > float(starter_result.applied_spin) + 0.20
		and float(best_result.aim_distance) > float(starter_result.aim_distance) + 500.0
		and float(best_result.fine_aim_degrees) < float(starter_result.fine_aim_degrees)
		and float(best_result.minimum_speed) < float(starter_result.minimum_speed)
	)
	var summary := "ATRIBUTOS CONFIRMADOS: 4/4 afetam a jogabilidade" if passed else "ATRIBUTOS: comparação encontrou divergência"
	game.status_changed.emit(summary)
	print(summary, " • inicial=", starter_result, " • lendário=", best_result)
	if log_file != null:
		log_file.store_line(JSON.stringify({"event":"summary", "passed":passed, "starter":starter_result, "best":best_result}))
		log_file.close()
	await get_tree().create_timer(7.0).timeout
	get_tree().quit(0 if passed else 1)

func _show_cue_aim_comparison(cue_data: Dictionary, tier_label: String, log_file: FileAccess) -> void:
	game.configure_content(cue_data, current_region)
	var setup := _prepare_spin_test_table(true)
	var cue: Variant = setup[0]
	var target: Variant = setup[1]
	cue.position = Vector2(210, 250)
	cue.previous_position = cue.position
	target.position = Vector2(850, 250)
	target.previous_position = target.position
	game.aim_angle = 0.0
	game.shot_power = 0.72
	game.queue_redraw()
	var effects: Dictionary = game.cue_attribute_effects()
	var message := "%s • MIRA %.0f px • CONTROLE %.3f°" % [tier_label, float(effects.aim_line_distance), rad_to_deg(game.player_aim_step())]
	game.status_changed.emit(message)
	if log_file != null:
		log_file.store_line(JSON.stringify({"event":"aim", "tier":tier_label, "cue":String(cue_data.name), "aim_distance":effects.aim_line_distance, "fine_aim_degrees":rad_to_deg(game.player_aim_step())}))
		log_file.flush()
	await get_tree().create_timer(3.0).timeout

func _run_cue_attribute_shot(cue_data: Dictionary, tier_label: String, log_file: FileAccess) -> Dictionary:
	game.configure_content(cue_data, current_region)
	var setup := _prepare_spin_test_table(false)
	var cue: Variant = setup[0]
	cue.position = Vector2(220, 250)
	cue.previous_position = cue.position
	var requested_spin := Vector2(0.72, 0.0)
	var applied_spin: Vector2 = game._cue_strike_spin(requested_spin)
	var launch_speed: float = game._cue_shot_speed(1.0)
	var effects: Dictionary = game.cue_attribute_effects()
	var result := {
		"tier": tier_label,
		"cue": String(cue_data.name),
		"launch_speed": launch_speed,
		"applied_spin": applied_spin.length(),
		"aim_distance": effects.aim_line_distance,
		"fine_aim_degrees": rad_to_deg(game.player_aim_step()),
		"minimum_speed": game._cue_shot_speed(0.0),
	}
	game.status_changed.emit("%s • mesma força: %.0f px/s • spin aplicado %.2f" % [tier_label, launch_speed, applied_spin.length()])
	game._prepare_ball_shot(cue, Vector2.RIGHT, launch_speed, applied_spin)
	game._shot_active = true
	game.motion_changed.emit(true)
	print("CUE ATTRIBUTE TEST • ", result)
	if log_file != null:
		log_file.store_line(JSON.stringify({"event":"shot", "result":result}))
		log_file.flush()
	await get_tree().create_timer(1.0).timeout
	game._shot_active = false
	game._reset_ball_motion(cue)
	await get_tree().create_timer(2.2).timeout
	return result

func _prepare_spin_test_table(include_target: bool) -> Array:
	game._shot_active = false
	game._first_hit = -1
	game._pocketed_this_shot.clear()
	game._rail_after_contact = false
	game._rail_balls.clear()
	for ball in game.balls:
		ball.pocketed = ball.number != 0 and not (include_target and ball.number == 1)
		game._reset_ball_motion(ball)
	var cue: Variant = game._ball_by_number(0)
	var target: Variant = game._ball_by_number(1)
	cue.pocketed = false
	cue.position = Vector2(260, 250)
	cue.previous_position = cue.position
	if include_target:
		target.pocketed = false
		target.position = Vector2(520, 250)
		target.previous_position = target.position
	game.queue_redraw()
	return [cue, target]

func _run_spin_collision_case(label: String, spin: Vector2, expect_forward: bool, log_file: FileAccess) -> Dictionary:
	var setup := _prepare_spin_test_table(true)
	var cue: Variant = setup[0]
	game.status_changed.emit("%s: observe a branca depois do contato" % label)
	await get_tree().create_timer(1.4).timeout
	game._prepare_ball_shot(cue, Vector2.RIGHT, 640.0, spin)
	var launch_angular: Vector3 = cue.angular_velocity
	game._shot_active = true
	game.motion_changed.emit(true)
	var elapsed := 0.0
	while elapsed < 2.0 and game._first_hit != 1:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	var contact_x: float = cue.position.x
	var velocity_after_contact: Vector2 = cue.velocity
	var observe_time := 0.0
	while observe_time < 0.62:
		await get_tree().process_frame
		observe_time += get_process_delta_time()
	var displacement: float = cue.position.x - contact_x
	var passed: bool = game._first_hit == 1 and (displacement > 8.0 if expect_forward else displacement < -8.0)
	var action := "avançou" if displacement >= 0.0 else "recuou"
	var result := {
		"case": label,
		"passed": passed,
		"spin": spin,
		"launch_angular": launch_angular,
		"velocity_after_contact": velocity_after_contact,
		"cue_displacement_after_contact": displacement,
	}
	game._shot_active = false
	game._reset_ball_motion(cue)
	game.status_changed.emit("%s: branca %s %.1f px • %s" % [label, action, absf(displacement), "PASSOU" if passed else "FALHOU"])
	print("SPIN TEST • ", result)
	if log_file != null:
		log_file.store_line(JSON.stringify(result))
		log_file.flush()
	await get_tree().create_timer(2.4).timeout
	return result

func _run_spin_cushion_case(label: String, side_spin: float, expected_x_sign: float, log_file: FileAccess) -> Dictionary:
	var setup := _prepare_spin_test_table(false)
	var cue: Variant = setup[0]
	# Longe da caçapa central: a trajetória precisa atingir borracha contínua.
	cue.position = Vector2(330, 310)
	cue.previous_position = cue.position
	game.status_changed.emit("%s: observe a saída da tabela" % label)
	game.queue_redraw()
	await get_tree().create_timer(1.4).timeout
	game._prepare_ball_shot(cue, Vector2.UP, 610.0, Vector2(side_spin, 0.0))
	var launch_angular: Vector3 = cue.angular_velocity
	game._shot_active = true
	game.motion_changed.emit(true)
	var elapsed := 0.0
	var bounced := false
	while elapsed < 2.0:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		if cue.velocity.y > 20.0:
			bounced = true
			break
	var rebound_x: float = cue.velocity.x
	var rebound_position: Vector2 = cue.position
	var observe_time := 0.0
	while observe_time < 0.55:
		await get_tree().process_frame
		observe_time += get_process_delta_time()
	var lateral_displacement: float = cue.position.x - rebound_position.x
	var passed := bounced and signf(lateral_displacement) == expected_x_sign and absf(lateral_displacement) > 6.0
	var direction_label := "esquerda" if lateral_displacement < 0.0 else "direita"
	var result := {
		"case": label,
		"passed": passed,
		"spin": Vector2(side_spin, 0.0),
		"launch_angular": launch_angular,
		"rebound_velocity_x": rebound_x,
		"lateral_displacement_after_cushion": lateral_displacement,
	}
	game._shot_active = false
	game._reset_ball_motion(cue)
	game.status_changed.emit("%s: desviou %.1f px para %s • %s" % [label, absf(lateral_displacement), direction_label, "PASSOU" if passed else "FALHOU"])
	print("SPIN TEST • ", result)
	if log_file != null:
		log_file.store_line(JSON.stringify(result))
		log_file.flush()
	await get_tree().create_timer(2.4).timeout
	return result

func _run_pc_input_smoke_test() -> void:
	var opening_wait := 0.0
	while opening_wait < 3.2 and game._opening_draw_visible:
		await get_tree().process_frame
		opening_wait += get_process_delta_time()
	if game.ball_in_hand:
		game._finish_ball_in_hand_placement()
	var cue: Variant = game.balls[0]
	var cue_screen: Vector2 = game._table_to_screen(cue.position)
	var cue_direction := Vector2.RIGHT.rotated(game.aim_angle)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = cue_screen - cue_direction * 110.0
	get_viewport().push_input(press, true)
	await get_tree().process_frame
	var drag := InputEventMouseMotion.new()
	drag.position = press.position - cue_direction * 210.0
	drag.relative = -cue_direction * 210.0
	get_viewport().push_input(drag, true)
	await get_tree().process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = drag.position
	get_viewport().push_input(release, true)
	await get_tree().process_frame
	if game.controls_locked and cue.velocity.length() > 200.0:
		print("PC INPUT SMOKE: PASS • mouse atravessou o HUD e iniciou a tacada")
		_finish_pc_smoke(0)
	else:
		push_error("PC INPUT SMOKE: FAIL • o HUD bloqueou o gesto do mouse")
		_finish_pc_smoke(1)

func _run_watch_master_match() -> void:
	# Observable diagnostic match: the local side is driven at a human-readable
	# pace while the opponent uses the production Master controller unchanged.
	selected_match_difficulty = &"master"
	_start_special_mode(&"mode_61")
	game._opening_player_override = 0
	game.new_match()
	var player_driver := PoolAI.new()
	player_driver.configure(&"master", &"strategic")
	player_driver.configure_quality(&"high")
	player_driver.set_deterministic_seed(6102026)
	game.ai.set_deterministic_seed(6192026)
	var log_file := FileAccess.open("res://.tooling/watch-master-match-final.jsonl", FileAccess.WRITE)
	var shot_index := 0
	var rival_shot_was_active := false
	await get_tree().create_timer(2.5).timeout
	while is_inside_tree() and not game._mode_finished and shot_index < 160:
		if game._shot_active:
			if game.point_rules.current_player == 1 and not rival_shot_was_active:
				rival_shot_was_active = true
				shot_index += 1
				_watch_log_decision(log_file, shot_index, "MESTRE", game.ai)
			await get_tree().process_frame
			continue
		rival_shot_was_active = false
		if game.point_rules.current_player != 0 or game.controls_locked or game._opening_draw_visible:
			await get_tree().create_timer(0.08).timeout
			continue
		var legal_numbers: Array[int] = game.point_rules.legal_targets(game.balls)
		if game.ball_in_hand:
			var cue_ball: Variant = game._ball_by_number(0)
			if cue_ball != null:
				cue_ball.position = player_driver.choose_ball_in_hand_position(game.balls, legal_numbers, PoolSimulation.BALL_RADIUS, game._ai_context())
				cue_ball.previous_position = cue_ball.position
				game.queue_redraw()
				await get_tree().create_timer(0.75).timeout
				game._finish_ball_in_hand_placement()
		var shot := player_driver.choose_shot(game.balls, legal_numbers, PoolSimulation.BALL_RADIUS, game._ai_context())
		shot_index += 1
		_watch_log_decision(log_file, shot_index, "CODEX", player_driver)
		game.aim_angle = Vector2(shot.direction).angle()
		game.shot_power = float(shot.power)
		game.selected_spin = Vector2(shot.spin)
		game.status_changed.emit("CODEX: observando a mesa e preparando a tacada...")
		game.queue_redraw()
		await get_tree().create_timer(1.05).timeout
		if game._mode_finished or game.point_rules.current_player != 0 or game.controls_locked:
			continue
		await game._animate_ai_cue(Vector2(shot.direction), float(shot.power), &"master", game._ai_shot_visual_complexity(shot))
		var shot_started := game.shoot()
		if shot_started:
			game._complete_ai_cue_visual()
		else:
			game._reset_ai_cue_visual()
		await get_tree().create_timer(0.18).timeout
	if log_file != null:
		log_file.store_line(JSON.stringify({
			"event": "finished",
			"shots": shot_index,
			"scores": game.point_rules.scores,
			"winner": game.point_rules.winner,
		}))
		log_file.close()
	print("WATCH MASTER FINISHED • shots=", shot_index, " scores=", game.point_rules.scores, " winner=", game.point_rules.winner)
	await get_tree().create_timer(10.0).timeout
	get_tree().quit()

func _watch_log_decision(log_file: FileAccess, shot_index: int, side: String, controller: PoolAI) -> void:
	if controller.last_result == null or controller.last_result.selected == null:
		return
	var selected: AIShotCandidate = controller.last_result.selected
	var alternatives: Array[Dictionary] = []
	for candidate in controller.planner.last_candidates.slice(0, mini(10, controller.planner.last_candidates.size())):
		alternatives.append(candidate.to_dictionary())
	var record := {
		"event": "shot",
		"index": shot_index,
		"side": side,
		"scores": game.point_rules.scores.duplicate(),
		"selected": selected.to_dictionary(),
		"alternatives": alternatives,
		"balls": game.balls.map(func(ball: Variant) -> Dictionary: return {"number": ball.number, "position": ball.position, "pocketed": ball.pocketed}),
	}
	if log_file != null:
		log_file.store_line(JSON.stringify(record))
		log_file.flush()
	print("WATCH SHOT ", shot_index, " • ", side, " • bola ", selected.object_number, " • ", selected.shot_type, " • chance ", snappedf(selected.success_probability, 0.001), " • força ", snappedf(selected.power, 0.001))

func _finish_pc_smoke(exit_code: int) -> void:
	AudioService.stop_all()
	var tree := get_tree()
	tree.create_timer(0.06).timeout.connect(tree.quit.bind(exit_code))
	queue_free()

func _run_special_modes_scroll_smoke_test() -> void:
	show_modes()
	await get_tree().process_frame
	await get_tree().process_frame
	var scroll: ScrollContainer = null
	for candidate: Node in safe_root.find_children("*", "ScrollContainer", true, false):
		if candidate is ScrollContainer:
			scroll = candidate as ScrollContainer
			break
	if scroll == null:
		push_error("SPECIAL_MODES_SCROLL_SMOKE: lista rolável ausente")
		get_tree().quit(1)
		return
	var maximum_scroll: int = roundi(scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page)
	var scroll_rect: Rect2 = scroll.get_global_rect()
	var center: Vector2 = scroll_rect.position + Vector2(scroll_rect.size.x * 0.5, minf(110.0, scroll_rect.size.y * 0.3))
	var wheel := InputEventMouseButton.new()
	wheel.position = center
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	get_viewport().push_input(wheel, true)
	await get_tree().process_frame
	var wheel_ok: bool = scroll.scroll_vertical > 0
	scroll.scroll_vertical = 0
	var mouse_down := InputEventMouseButton.new()
	mouse_down.position = center
	mouse_down.button_index = MOUSE_BUTTON_LEFT
	mouse_down.pressed = true
	get_viewport().push_input(mouse_down, true)
	var mouse_drag := InputEventMouseMotion.new()
	mouse_drag.position = center + Vector2(0, -120)
	mouse_drag.relative = Vector2(0, -120)
	get_viewport().push_input(mouse_drag, true)
	await get_tree().process_frame
	var mouse_up := InputEventMouseButton.new()
	mouse_up.position = mouse_drag.position
	mouse_up.button_index = MOUSE_BUTTON_LEFT
	mouse_up.pressed = false
	get_viewport().push_input(mouse_up, true)
	await get_tree().process_frame
	var mouse_drag_ok: bool = scroll.scroll_vertical > 0
	scroll.scroll_vertical = 0
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.position = center
	touch_down.pressed = true
	get_viewport().push_input(touch_down, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = center + Vector2(0, -120)
	drag.relative = Vector2(0, -120)
	get_viewport().push_input(drag, true)
	await get_tree().process_frame
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.position = drag.position
	touch_up.pressed = false
	get_viewport().push_input(touch_up, true)
	await get_tree().process_frame
	var touch_ok: bool = scroll.scroll_vertical > 0
	if maximum_scroll > 0 and wheel_ok and mouse_drag_ok and touch_ok:
		print("SPECIAL_MODES_SCROLL_SMOKE: PASS • roda, arrasto do mouse e toque Android em toda a tela")
		get_tree().quit(0)
		return
	push_error("SPECIAL_MODES_SCROLL_SMOKE: FAIL • max=%d roda=%s mouse=%s toque=%s" % [maximum_scroll, str(wheel_ok), str(mouse_drag_ok), str(touch_ok)])
	get_tree().quit(1)

func _run_special_rival_smoke_test() -> void:
	var opening_wait := 0.0
	while opening_wait < 3.2 and game._opening_draw_visible:
		await get_tree().process_frame
		opening_wait += get_process_delta_time()
	if not game._special_rival_active:
		game._start_special_rival_turn()
	var elapsed := 0.0
	while elapsed < 2.5 and not game._special_rival_physical_shot:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	if game._special_rival_physical_shot and game._maximum_ball_speed() > 40.0:
		print("SPECIAL RIVAL SMOKE: PASS • NPC animou e executou uma tacada física")
		_finish_pc_smoke(0)
	else:
		push_error("SPECIAL RIVAL SMOKE: FAIL • NPC não colocou a bola em movimento")
		_finish_pc_smoke(1)

func _run_mode_61_smoke_test() -> void:
	game._ai_analysis_token += 1
	game._opening_draw_visible = false
	game.point_rules.current_player = 0
	game.point_rules.scores = [49, 20]
	game._first_hit = 12
	game._pocketed_this_shot = [12]
	game._rail_after_contact = true
	game._finish_point_race_player_shot(false)
	await get_tree().process_frame
	var victory_ok: bool = game._mode_finished and game.point_rules.scores[0] == 61 and modal != null
	_restart_match()
	await get_tree().process_frame
	var restart_ok: bool = game.point_rules.scores == [0, 0] and mode_61_hud != null and mode_61_hud.score_texts_for_test() == PackedStringArray(["0", "0"])
	_return_to_menu()
	_start_special_mode(&"mode_61")
	await get_tree().process_frame
	var reentry_ok: bool = game.point_rules.scores == [0, 0] and current_mode == &"mode_61"
	if victory_ok and restart_ok and reentry_ok:
		print("MODE 61 SMOKE: PASS • vitória, reinício, menu e nova partida sem placar antigo")
		_finish_pc_smoke(0)
	else:
		push_error("MODE 61 SMOKE: FAIL • fluxo de estado ou HUD inconsistente")
		_finish_pc_smoke(1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		if screen == &"menu":
			# TranslationServer notifica a arvore enquanto ela ainda pode estar
			# processando o sinal de um botao. Reconstruir a tela nesse instante
			# tenta remover/adicionar filhos com o parent bloqueado pelo Godot.
			show_main_menu.call_deferred()

func _on_viewport_size_changed() -> void:
	var window := get_window()
	if window != null and not is_equal_approx(window.content_scale_factor, 1.0):
		# `canvas_items + expand` já fornece o espaço lógico correto. Escalar de
		# novo em telas ultrawide encolhia mesa, HUD e áreas de toque.
		window.content_scale_factor = 1.0

	# Com stretch expand, proporcoes como 18:9, 19.5:9 e 20:9 ganham area
	# logica extra em vez de barras pretas. Reaplica as margens sem esticar o HUD.
	_apply_safe_margins()
	if safe_root != null and is_instance_valid(safe_root):
		safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if modal != null:
		_schedule_modal_layout()
	if screen == &"match":
		_match_layout_revision += 1
		_settle_match_layout.call_deferred(_match_layout_revision)

func _settle_match_layout(revision: int) -> void:
	# Orientation changes and desktop resizing can emit many events in a row.
	# Apply only the final settled geometry so the table does not keep jumping.
	await get_tree().create_timer(0.12).timeout
	if revision == _match_layout_revision and screen == &"match":
		_sync_match_play_area(true)

func _clear_screen() -> void:
	_capture_screen_scroll_positions()
	if _screen_transition_tween != null and _screen_transition_tween.is_valid():
		_screen_transition_tween.kill()
	if _modal_entry_tween != null and _modal_entry_tween.is_valid():
		_modal_entry_tween.kill()
	_modal_entry_tween = null
	for child in get_children():
		remove_child(child)
		child.queue_free()
	game = null
	modal = null
	pull_label = null
	_player_turn_ring = null
	_rival_turn_ring = null
	_match_clock_label = null
	if _ring_tween != null and _ring_tween.is_valid():
		_ring_tween.kill()
	_ring_tween = null
	spin_button = null
	powerup_button = null
	aim_left_button = null
	aim_right_button = null
	_match_table_slot = null
	_match_power_slot = null
	_match_play_area = Rect2()
	_match_layout_revision = 0
	_match_controls_on_side = false
	_aim_hold_timer = null
	_aim_hold_direction = 0
	_aim_hold_ticks = 0
	ball_drawer = null
	mode_61_hud = null
	level_hud_label = null
	level_hud_bar = null
	_lan_status_label = null
	_lan_address_input = null
	_profile_name_input = null
	_profile_avatar_preview = null
	_profile_avatar_buttons.clear()
	var background := TextureRect.new()
	background.texture = BACKDROP
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.018, 0.018, 0.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var glow_left := ColorRect.new()
	glow_left.color = Color(0.18, 0.11, 0.02, 0.16)
	glow_left.position = Vector2.ZERO
	glow_left.size = Vector2(260, 10000)
	glow_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow_left)
	var glow_right := ColorRect.new()
	glow_right.color = Color(0.0, 0.34, 0.18, 0.13)
	glow_right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	glow_right.offset_left = -190.0
	glow_right.offset_right = 0.0
	glow_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow_right)
	safe_root = MarginContainer.new()
	safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_root.clip_contents = true
	# A simulação possui sprites filhos com z local positivo. Reservar uma camada
	# explícita para o HUD impede que bolas ou tacos atravessem qualquer controle.
	safe_root.z_index = 10
	safe_root.child_entered_tree.connect(_configure_screen_content_root)
	_apply_safe_margins()
	add_child(safe_root)
	_screen_transition_revision += 1
	_screen_transition_overlay = ColorRect.new()
	_screen_transition_overlay.name = "ScreenTransitionOverlay"
	_screen_transition_overlay.color = Color(0.015, 0.018, 0.055, 0.88)
	_screen_transition_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_screen_transition_overlay.z_index = 100
	_screen_transition_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen_transition_overlay)
	_rendered_screen = screen
	_scroll_restore_revision += 1
	_animate_screen_in.call_deferred(_screen_transition_revision)

func _capture_screen_scroll_positions() -> void:
	if _rendered_screen == &"" or safe_root == null or not is_instance_valid(safe_root):
		return
	var positions: Array[Vector2i] = []
	for node: Node in safe_root.find_children("*", "ScrollContainer", true, false):
		var scroll := node as ScrollContainer
		positions.append(Vector2i(scroll.scroll_horizontal, scroll.scroll_vertical))
	_screen_scroll_positions[_rendered_screen] = positions

func _restore_screen_scroll_positions(target_screen: StringName, revision: int) -> void:
	var scene_tree := get_tree()
	if scene_tree == null:
		return
	var restore_callback := _restore_screen_scroll_positions_after_frame.bind(target_screen, revision, 2)
	if not scene_tree.process_frame.is_connected(restore_callback):
		scene_tree.process_frame.connect(restore_callback, CONNECT_ONE_SHOT)

func _restore_screen_scroll_positions_after_frame(target_screen: StringName, revision: int, frames_left: int) -> void:
	if frames_left > 1:
		var scene_tree := get_tree()
		if scene_tree != null:
			var restore_callback := _restore_screen_scroll_positions_after_frame.bind(target_screen, revision, frames_left - 1)
			if not scene_tree.process_frame.is_connected(restore_callback):
				scene_tree.process_frame.connect(restore_callback, CONNECT_ONE_SHOT)
		return
	if revision != _scroll_restore_revision or target_screen != screen or safe_root == null:
		return
	var positions: Array = _screen_scroll_positions.get(target_screen, [])
	if positions.is_empty():
		return
	var scroll_nodes: Array[Node] = safe_root.find_children("*", "ScrollContainer", true, false)
	for index: int in mini(positions.size(), scroll_nodes.size()):
		var scroll := scroll_nodes[index] as ScrollContainer
		var saved_position: Vector2i = positions[index]
		scroll.scroll_horizontal = saved_position.x
		scroll.scroll_vertical = saved_position.y

func _animate_screen_in(revision: int) -> void:
	if revision != _screen_transition_revision or safe_root == null or not is_instance_valid(safe_root):
		return
	var transition_overlay: ColorRect = _screen_transition_overlay
	if transition_overlay == null or not is_instance_valid(transition_overlay):
		return
	var quality: StringName = _screen_transition_quality()
	var duration: float = 0.16 if quality == &"low" else (0.22 if quality == &"medium" else 0.26)
	# A mesa e desenhada fora de safe_root. Mover o HUD durante a entrada criava
	# por alguns frames duas coordenadas diferentes para a mesma area de jogo.
	var travel: float = 0.0 if screen == &"match" else (6.0 if quality == &"low" else (11.0 if quality == &"medium" else 15.0))
	safe_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
	safe_root.position.y = travel
	_screen_transition_tween = create_tween().set_parallel(true)
	_screen_transition_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_screen_transition_tween.tween_property(safe_root, "modulate", Color.WHITE, duration)
	_screen_transition_tween.tween_property(safe_root, "position:y", 0.0, duration)
	_screen_transition_tween.tween_property(transition_overlay, "modulate:a", 0.0, duration * 0.86)
	_screen_transition_tween.chain().tween_callback(_finish_screen_transition.bind(revision, transition_overlay))

func _finish_screen_transition(revision: int, transition_overlay: ColorRect) -> void:
	if revision != _screen_transition_revision:
		return
	# Wrapped labels can briefly request a tall minimum before containers settle.
	# Clear offsets left by the position tween after that first layout pass.
	safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if screen == &"match":
		_match_layout_revision += 1
		_settle_match_layout.call_deferred(_match_layout_revision)
	if transition_overlay != null and is_instance_valid(transition_overlay):
		transition_overlay.queue_free()
	if _screen_transition_overlay == transition_overlay:
		_screen_transition_overlay = null

func _screen_transition_quality() -> StringName:
	var configured: StringName = StringName(SaveService.data.settings.get("graphics", "auto"))
	if configured == &"auto":
		return &"low" if OS.has_feature("mobile") else &"medium"
	return configured if configured in [&"low", &"medium", &"high"] else &"medium"

func _apply_safe_margins() -> void:
	if safe_root == null:
		return
	var viewport_size := get_viewport_rect().size
	var base_margin := clampf(minf(viewport_size.x, viewport_size.y) * 0.035, 18.0, 38.0)
	var safe_margins := _display_safe_margins(viewport_size)
	safe_root.add_theme_constant_override("margin_left", int(maxf(base_margin, safe_margins.x)))
	safe_root.add_theme_constant_override("margin_top", int(maxf(base_margin, safe_margins.y)))
	safe_root.add_theme_constant_override("margin_right", int(maxf(base_margin, safe_margins.z)))
	safe_root.add_theme_constant_override("margin_bottom", int(maxf(base_margin, safe_margins.w)))

func _display_safe_margins(viewport_size: Vector2) -> Vector4:
	var window_size := Vector2(DisplayServer.window_get_size())
	var safe_area := Rect2(DisplayServer.get_display_safe_area())
	return MOBILE_UI_POLICY.display_safe_margins(viewport_size, window_size, safe_area, DisplayServer.get_name() == "headless")

func _configure_screen_content_root(node: Node) -> void:
	if screen == &"match":
		return
	if node is VBoxContainer:
		_center_vertical_menu(node as VBoxContainer)
	elif node is ScrollContainer:
		var scroll: ScrollContainer = node as ScrollContainer
		if not scroll.child_entered_tree.is_connected(_configure_screen_scroll_content):
			scroll.child_entered_tree.connect(_configure_screen_scroll_content)
		for child: Node in scroll.get_children():
			_configure_screen_scroll_content(child)
	_restore_screen_scroll_positions.call_deferred(_rendered_screen, _scroll_restore_revision)

func _configure_screen_scroll_content(node: Node) -> void:
	if node is VBoxContainer:
		_center_vertical_menu(node as VBoxContainer)

func _center_vertical_menu(box: VBoxContainer) -> void:
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL

func _is_compact_layout() -> bool:
	return MOBILE_UI_POLICY.is_compact(get_viewport_rect().size)

func _responsive_menu_columns() -> int:
	return MOBILE_UI_POLICY.menu_columns(Vector2i(get_viewport_rect().size))

func show_splash() -> void:
	screen = &"splash"
	_clear_screen()
	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center.position = Vector2(-240, -245)
	center.size = Vector2(480, 490)
	center.add_theme_constant_override("separation", 10)
	safe_root.add_child(center)
	var icon := TextureRect.new()
	icon.texture = ICON
	icon.custom_minimum_size = Vector2(300, 300)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	center.add_child(icon)
	center.add_child(_label(GAME_TITLE, 40, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	center.add_child(_label(tr(&"tagline"), 18, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))

func show_main_menu() -> void:
	screen = &"menu"
	tournament_match_active = false
	challenge_match_active = false
	challenge_training_active = false
	_selected_difficulty_active = false
	_clear_screen()
	current_cue = GameContent.cue(String(SaveService.data.selected_cue))
	current_region = GameContent.region(String(SaveService.data.selected_region))
	if not _is_story_region_unlocked(current_region):
		current_region = GameContent.furthest_unlocked_region(SaveService.data.defeated_npcs)
		SaveService.data.selected_region = String(current_region.id)
	current_npc = GameContent.npcs_for_region(String(current_region.id))[0]
	var home: VBoxContainer = PREMIUM_HOME_SCREEN.new()
	safe_root.add_child(home)
	home.build(self)

func show_play_mode_selection() -> void:
	if modal != null:
		return
	var dialog := _modal_panel(Vector2(900, 590))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	dialog.add_child(box)
	box.add_child(_label("ESCOLHA COMO JOGAR", 30, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Somente modos disponíveis no jogo", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var grid := GridContainer.new()
	grid.name = "PlayModeSelectionGrid"
	grid.columns = 3 if get_viewport_rect().size.x >= 900.0 else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	box.add_child(grid)
	var actions: Array = [
		["HISTÓRIA PRINCIPAL\nA Última Tacada", func() -> void: _close_modal(); show_story_entry(), false],
		["PARTIDA RÁPIDA\nDuelo contra IA", func() -> void: _close_modal(); show_quick_match_setup(), true],
		["1x1 ONLINE\nMatchmaking e salas", func() -> void: _close_modal(); show_lan_lobby(), false],
		["MODOS ESPECIAIS\nOito regras competitivas", func() -> void: _close_modal(); show_modes(), false],
		["TORNEIOS\nGrupos, mata-mata e final", func() -> void: _close_modal(); show_tournament(), false],
		["LIGAS\nTemporada individual", func() -> void: _close_modal(); show_competition_hub(&"leagues"), false],
		["TREINO LIVRE\nMira, força, efeito e controle", func() -> void: _close_modal(); _start_region_match(current_region, true), false],
	]
	for action_data: Array in actions:
		var action: Callable = action_data[1]
		var action_button := _button(String(action_data[0]), action, bool(action_data[2]))
		action_button.custom_minimum_size.y = 105
		action_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(action_button)
	box.add_child(_button("FECHAR", _close_modal))

func _show_legacy_main_menu() -> void:
	screen = &"menu"
	tournament_match_active = false
	challenge_match_active = false
	challenge_training_active = false
	_selected_difficulty_active = false
	_clear_screen()
	current_cue = GameContent.cue(String(SaveService.data.selected_cue))
	current_region = GameContent.region(String(SaveService.data.selected_region))
	if not _is_story_region_unlocked(current_region):
		current_region = GameContent.furthest_unlocked_region(SaveService.data.defeated_npcs)
		SaveService.data.selected_region = String(current_region.id)
	current_npc = GameContent.npcs_for_region(String(current_region.id))[0]
	var compact_layout := _is_compact_layout()
	var menu_scroll: ScrollContainer = TouchScrollContainerScene.new()
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	menu_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe_root.add_child(menu_scroll)
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 8)
	menu_scroll.add_child(root_box)
	# No menu principal, a área livre pertence às ações: o cabeçalho fica no topo,
	# o grid cresce entre eles e a navegação permanece junto à borda inferior.
	root_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	var top_bar := HBoxContainer.new()
	top_bar.name = "MainMenuTopBar"
	top_bar.custom_minimum_size.y = 58
	top_bar.add_theme_constant_override("separation", 12)
	root_box.add_child(top_bar)
	var mini_icon := TextureRect.new()
	mini_icon.texture = ICON
	mini_icon.custom_minimum_size = Vector2(52, 52)
	mini_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mini_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_bar.add_child(mini_icon)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title_box)
	var game_title_label := _label(GAME_TITLE, 24 if compact_layout else 30, COLOR_TEXT)
	game_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_box.add_child(game_title_label)
	var season_label := _label("CIRCUITO NOTURNO  •  TEMPORADA 1", 11, COLOR_CYAN)
	season_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_box.add_child(season_label)
	top_bar.add_child(_level_chip(compact_layout))
	top_bar.add_child(_currency_chip())
	top_bar.add_child(_button("EQUIPAR", show_shop, false, 132))
	top_bar.add_child(_button("AJUSTES", show_settings, false, 132))

	var menu_heading := HBoxContainer.new()
	root_box.add_child(menu_heading)
	var play_title := _label("ESCOLHA COMO JOGAR", 26, COLOR_TEXT)
	play_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	play_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_heading.add_child(play_title)
	var menu_subtitle := _label("Todos os modos principais", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	menu_subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	menu_heading.add_child(menu_subtitle)
	var menu_grid := GridContainer.new()
	menu_grid.name = "MainMenuGrid"
	menu_grid.columns = _responsive_menu_columns()
	menu_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_grid.add_theme_constant_override("h_separation", 12)
	menu_grid.add_theme_constant_override("v_separation", 12)
	root_box.add_child(menu_grid)
	var menu_actions: Array = [
		["HISTÓRIA\nA Última Tacada", show_story_entry, false],
		["PARTIDA RÁPIDA\n%s  •  %s" % [String(current_region.room), String(current_npc.name)], show_quick_match_setup, true],
		["MODOS COMPETITIVOS\nOito variações de regras", show_modes, false],
		["TREINO LIVRE\nMira, força, efeito e controle", func() -> void: _start_region_match(current_region, true), false],
		["TORNEIO\nGrupos, mata-mata e final", show_tournament, false],
		["MULTIJOGADOR ONLINE\nMatchmaking e salas EOS", show_lan_lobby, false],
	]
	for menu_action in menu_actions:
		var action: Callable = menu_action[1]
		var menu_button := _button(String(menu_action[0]), action, bool(menu_action[2]))
		menu_button.custom_minimum_size.y = 76 if compact_layout else 90
		menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		menu_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		menu_grid.add_child(menu_button)
	var navigation := GridContainer.new()
	navigation.name = "MainMenuNavigation"
	navigation.columns = 4
	navigation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.custom_minimum_size.y = 72
	navigation.add_theme_constant_override("h_separation", 8)
	root_box.add_child(navigation)
	var destinations: Array = [
		["COMPETIR", show_competition_hub, false],
		["INVENTÁRIO", show_inventory, false],
		["RECOMPENSAS", show_rewards_hub, false],
		["PERFIL", show_progression, false],
	]
	for destination_data in destinations:
		var destination_action: Callable = destination_data[1]
		var destination_button := _button(String(destination_data[0]), destination_action, bool(destination_data[2]))
		destination_button.custom_minimum_size.y = 72
		destination_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		navigation.add_child(destination_button)

func show_competition_hub(section: StringName = &"leagues") -> void:
	screen = &"competition_hub"
	_clear_screen()
	var competition: VBoxContainer = PREMIUM_COMPETITION_SCREEN.new()
	safe_root.add_child(competition)
	competition.build(self, section)

func _show_legacy_competition_hub() -> void:
	screen = &"competition_hub"
	_clear_screen()
	var root := _career_screen_root("COMPETIR", show_main_menu, false)
	root.add_child(_label("Campanhas competitivas de longa duração.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	_add_hub_actions(root, [
		["CIRCUITO INFINITO\nMapa procedural, riscos e estrelas", show_challenge_map, true],
		["LIGA COMPETITIVA\nDivisões, classificação e temporadas", show_career_hub, true],
	])

func show_rewards_hub() -> void:
	screen = &"rewards_hub"
	_clear_screen()
	var root := _career_screen_root("RECOMPENSAS", show_main_menu, false)
	root.add_child(_label("Objetivos e bônus que aguardam resgate.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	_add_hub_actions(root, [
		["MISSÕES E CONQUISTAS\nObjetivos ativos e recompensas", show_missions, true],
		["ROLETA PREMIADA\nAnúncios e prêmios diários", show_roulette, true],
	])

func _add_hub_actions(parent: VBoxContainer, actions: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 2 if get_viewport_rect().size.x < 1000.0 or actions.size() == 4 else mini(3, actions.size())
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	parent.add_child(grid)
	for action_data in actions:
		var action: Callable = action_data[1]
		var button := _button(String(action_data[0]), action, bool(action_data[2]))
		button.custom_minimum_size.y = 120
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(button)

func show_challenge_map() -> void:
	screen = &"challenge_map"
	challenge_match_active = false
	challenge_training_active = false
	_clear_screen()
	var run: Dictionary = ChallengeModeManager.resume_or_start()
	var map_data: Dictionary = run.get("map", {})
	var compact: bool = _is_compact_layout()
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 8)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	top.custom_minimum_size.y = 56
	top.add_theme_constant_override("separation", 8)
	root_box.add_child(top)
	var menu_button := _button("‹  MENU", show_main_menu, false, 130)
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(menu_button)
	var heading_box := VBoxContainer.new()
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading_box)
	var theme_data: Dictionary = map_data.get("theme", {})
	var map_title := _label("CIRCUITO INFINITO", 20 if compact else 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	map_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_box.add_child(map_title)
	var sector_plan: Dictionary = map_data.get("sector_plan", {})
	var primary_family: Dictionary = CHALLENGE_FAMILY_CATALOG.family_data(String(sector_plan.get("primary_family", "precision")))
	var sector_label := _label("SETOR %d  •  %s  •  %s" % [int(run.get("sector", 1)), String(theme_data.get("name", "Circuito procedural")).to_upper(), String(primary_family.get("name", "Corte Cirúrgico")).to_upper()], 11, Color(String(theme_data.get("color", "#36d8e8"))), HORIZONTAL_ALIGNMENT_CENTER)
	sector_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_box.add_child(sector_label)
	var rule_label := _label("%s  •  %s" % [String(sector_plan.get("rule_name", "Linha de Ouro")).to_upper(), String(sector_plan.get("rule_description", ""))], 10, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	rule_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_box.add_child(rule_label)
	var meta: Dictionary = Dictionary(ChallengeModeManager.state.get("meta", {}))
	var run_stats := _label("FÔLEGO ♥ %d/%d   •   ★ %d\n%d PTS  •  RECORDE %d" % [int(run.get("breath", 3)), int(run.get("max_breath", 3)), int(run.get("stars", 0)), int(run.get("score", 0)), int(meta.get("best_score", 0))], 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	run_stats.custom_minimum_size.x = 130
	root_box.add_child(run_stats)
	var map_view: ChallengeMapView = CHALLENGE_MAP_VIEW.new()
	map_view.name = "ChallengeMapView"
	map_view.custom_minimum_size = Vector2(240.0, 160.0)
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.configure(map_data, run.get("completed", []), ChallengeModeManager.available_node_ids())
	map_view.node_selected.connect(_on_challenge_node_selected)
	root_box.add_child(map_view)
	var bottom := HFlowContainer.new()
	bottom.alignment = FlowContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("h_separation", 8)
	bottom.add_theme_constant_override("v_separation", 8)
	root_box.add_child(bottom)
	bottom.add_child(_button("−", map_view.zoom_out, false, 58))
	bottom.add_child(_button("CENTRALIZAR", map_view.center_map, false, 210))
	bottom.add_child(_button("+", map_view.zoom_in, false, 58))
	bottom.add_child(_button("NOVA RUN", _confirm_new_challenge_run, false, 180))
	if OS.is_debug_build():
		bottom.add_child(_button("DEBUG", _show_challenge_debug, false, 140))
	for child: Control in bottom.get_children():
		child.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var route_legend := _label("CONTROLE — margem maior   •   TÉCNICA — domínio   •   PRESSÃO — risco e recompensa   •   ♥ recupera fôlego", 11, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	route_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(route_legend)

func _on_challenge_node_selected(node_id: String) -> void:
	var node: Dictionary = {}
	var run: Dictionary = ChallengeModeManager.current_run()
	for node_value: Variant in Dictionary(run.get("map", {})).get("nodes", []):
		if node_value is Dictionary and String(Dictionary(node_value).get("id", "")) == node_id:
			node = Dictionary(node_value)
			break
	if node.is_empty():
		return
	if String(node.get("kind", "")) == "recovery":
		var recovery_result: Dictionary = ChallengeModeManager.collect_recovery_node(node_id)
		show_challenge_map()
		_show_challenge_reward_notice(recovery_result)
		return
	if String(node.get("kind", "")) == "reward":
		var reward_result: Dictionary = ChallengeModeManager.collect_reward_node(node_id)
		show_challenge_map()
		_show_challenge_reward_notice(reward_result)
		return
	var challenge: Dictionary = ChallengeModeManager.select_node(node_id)
	if challenge.is_empty():
		return
	var dialog := _modal_panel(Vector2(590, 650))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	box.add_child(_label("%s  %s" % [String(challenge.get("icon", "◆")), String(challenge.get("name", "DESAFIO")).to_upper()], 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("%s  •  ROTA %s  •  %s" % [String(challenge.get("family_name", challenge.get("category", "Precisão"))).to_upper(), String(challenge.get("route_label", "CONTROLE")), String(challenge.get("role", "prática")).to_upper()], 12, Color(String(challenge.get("route_color", "#23d8e6"))), HORIZONTAL_ALIGNMENT_CENTER))
	var difficulty: Dictionary = challenge.get("difficulty", {})
	box.add_child(_label("EXECUÇÃO %d/5  •  PLANO %d/5  •  PRESSÃO %d/5  •  REGRAS %d/5" % [int(difficulty.get("execution", 1)), int(difficulty.get("planning", 1)), int(difficulty.get("pressure", 1)), int(difficulty.get("restrictions", 1))], 12, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var sector_rule_text := _label("REGRA DO SETOR • %s\n%s" % [String(challenge.get("sector_rule_name", "Linha de Ouro")).to_upper(), String(challenge.get("sector_rule_description", ""))], 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	sector_rule_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sector_rule_text)
	var objective := _label(String(challenge.get("objective", "Conclua o objetivo.")), 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(objective)
	var failure_condition := _label("RISCO: " + String(challenge.get("failure_condition", "A prova termina quando as tacadas acabam.")), 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	failure_condition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(failure_condition)
	var hint_label := _label(String(challenge.get("hint", ChallengeContent.hint(String(challenge.get("type", "precision"))))), 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint_label)
	var limits := "TACADAS %d" % int(challenge.get("shot_limit", 0))
	if int(challenge.get("time_limit", 0)) > 0:
		limits += "  •  TEMPO %ds" % int(challenge.time_limit)
	box.add_child(_label(limits, 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var target_text := _number_list_text(challenge.get("target_numbers", []))
	var obstacle_count: int = Array(Dictionary(challenge.get("layout", {})).get("obstacles", [])).size()
	box.add_child(_label("ALVOS: %s%s" % [target_text, "  •  OBSTÁCULOS ESTÁTICOS: %d" % obstacle_count if obstacle_count > 0 else ""], 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var modifiers: Array = challenge.get("modifiers", [])
	if modifiers.is_empty():
		box.add_child(_label("SEM MODIFICADORES", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		for modifier_value: Variant in modifiers:
			var modifier: Dictionary = ChallengeContent.modifier_data(String(modifier_value))
			box.add_child(_label("• %s — %s" % [String(modifier.get("name", modifier_value)), String(modifier.get("description", ""))], 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var reward: Dictionary = challenge.get("reward", {})
	var criteria: Array = challenge.get("star_criteria", [])
	for criterion_index in range(criteria.size()):
		var criterion_label := _label("%s  %s" % ["★".repeat(criterion_index + 1), String(criteria[criterion_index])], 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		criterion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(criterion_label)
	var active_run: Dictionary = ChallengeModeManager.current_run()
	box.add_child(_label("FÔLEGO %d/%d  •  UMA FALHA CONSOME 1" % [int(active_run.get("breath", 3)), int(active_run.get("max_breath", 3))], 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("ATÉ +%d MOEDAS  •  +%d XP" % [int(reward.get("coins", 0)), int(reward.get("xp", 0))], 16, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("JOGAR", _start_selected_challenge, true))
	box.add_child(_button("TREINAR ESTA MESA", func() -> void: _start_challenge_training(challenge)))
	box.add_child(_button("VOLTAR AO MAPA", _close_modal))

func _start_selected_challenge() -> void:
	var challenge: Dictionary = ChallengeModeManager.current_challenge()
	if challenge.is_empty():
		_close_modal()
		show_challenge_map()
		return
	_close_modal()
	current_mode = &"challenge"
	challenge_match_active = true
	story_match_active = false
	tournament_match_active = false
	career_match_active = false
	var sector_theme: Dictionary = ChallengeContent.sector_theme(int(ChallengeModeManager.current_run().get("seed", 0)), int(challenge.get("sector", 1)))
	current_region = {
		"id":"challenge", "name":String(sector_theme.name), "room":String(sector_theme.name),
		"felt":"#127b91", "rail":"#35144e", "accent":String(sector_theme.color), "difficulty":&"normal",
	}
	current_npc = {
		"id":"challenge_core", "name":"NÚCLEO INFINITO", "rank":1, "reward":0,
		"difficulty":&"normal", "personality":&"strategic", "portrait":0,
		"win":"Rota estabilizada.", "loss":"A run terminou.",
	}
	show_match()

func _start_challenge_training(challenge: Dictionary) -> void:
	if challenge.is_empty():
		return
	if challenge_training_config != challenge:
		challenge_training_failures = 0
	challenge_training_config = challenge.duplicate(true)
	_close_modal()
	challenge_match_active = false
	challenge_training_active = true
	story_match_active = false
	career_match_active = false
	tournament_match_active = false
	current_mode = &"challenge"
	current_region = {"id":"challenge_training", "name":"Treino de desafios", "room":"Treino", "felt":"#127b91", "rail":"#35144e", "accent":"#58e39b", "difficulty":&"normal"}
	current_npc = {"id":"challenge_training", "name":"TREINO", "rank":1, "reward":0, "difficulty":&"normal", "personality":&"strategic", "portrait":0, "win":"Técnica dominada.", "loss":"Tente de novo."}
	show_match()

func _finish_challenge_training(success: bool) -> void:
	if not success:
		challenge_training_failures += 1
	var dialog := _modal_panel(Vector2(560, 530))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	box.add_child(_label("TREINO CONCLUÍDO" if success else "TENTE NOVAMENTE", 28, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var message := "Você cumpriu as regras. O treino não altera a run nem concede recompensas." if success else game.challenge_failure_reason
	var detail := _label(message, 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(detail)
	if challenge_training_failures >= 1:
		var help_text := _label("DICA DO TREINADOR: " + String(challenge_training_config.get("hint", ChallengeContent.hint(String(challenge_training_config.get("type", "precision"))))), 15, COLOR_GOLD)
		help_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(help_text)
	if challenge_training_failures >= 3:
		box.add_child(_button("DEMONSTRAR UMA TACADA", _demonstrate_challenge_training))
	box.add_child(_button("REPETIR TREINO", func() -> void: _start_challenge_training(challenge_training_config), true))
	box.add_child(_button("OBJETIVO E DICA", _show_challenge_hint))
	box.add_child(_button("VOLTAR AO MAPA", func() -> void: _close_modal(); show_challenge_map()))

func _demonstrate_challenge_training() -> void:
	_start_challenge_training(challenge_training_config)
	var training_game: PoolSimulation = game
	training_game.controls_locked = true
	training_game.paused = true
	training_game.status_changed.emit("TREINADOR • preparando uma tacada válida…")
	var shot: Dictionary = await ChallengeDemonstration.find_first_shot(challenge_training_config.duplicate(true), current_cue.duplicate(true), get_tree(), func() -> bool: return not is_instance_valid(training_game) or game != training_game or not challenge_training_active)
	if not is_instance_valid(training_game) or game != training_game or not challenge_training_active:
		return
	training_game.paused = modal != null
	while game.paused:
		await get_tree().process_frame
		if not is_instance_valid(training_game) or game != training_game:
			return
	training_game.controls_locked = false
	if shot.is_empty():
		training_game.status_changed.emit("O treinador não encontrou uma demonstração segura nesta mesa. Consulte a dica e tente outra linha.")
		return
	training_game._execute_shot(float(shot.angle), float(shot.power), Vector2(shot.spin))

func _confirm_new_challenge_run() -> void:
	var dialog := _modal_panel(Vector2(500, 300))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 15)
	dialog.add_child(box)
	box.add_child(_label("NOVA RUN", 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var warning := _label("A run atual será encerrada. Recordes, estrelas e recompensas já recebidas permanecem.", 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(warning)
	box.add_child(_button("COMEÇAR NOVA RUN", _start_new_challenge_run, true))
	box.add_child(_button("CANCELAR", _close_modal))

func _start_new_challenge_run() -> void:
	_close_modal()
	ChallengeModeManager.abandon_run()
	ChallengeModeManager.start_checkpoint_run()
	show_challenge_map()

func _show_challenge_reward_notice(result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		return
	var dialog := _modal_panel(Vector2(440, 250))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	var recovered: bool = bool(result.get("recovery_node", false))
	box.add_child(_label("FÔLEGO RECUPERADO" if recovered else "RECOMPENSA COLETADA", 25, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var notice_text := "FÔLEGO %d/%d" % [int(result.get("breath", 3)), CHALLENGE_SAVE_DATA.MAX_BREATH] if recovered else "+%d MOEDAS" % int(result.get("coins", 0))
	if recovered and int(result.get("restored", 0)) == 0:
		notice_text = "FÔLEGO JÁ ESTAVA COMPLETO"
	box.add_child(_label(notice_text, 20, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("CONTINUAR", _close_modal, true))

func _show_challenge_debug() -> void:
	var dialog := _modal_panel(Vector2(570, 520))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 11)
	dialog.add_child(box)
	box.add_child(_label("DEBUG • DESAFIO PROCEDURAL", 24, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var run: Dictionary = ChallengeModeManager.current_run()
	var map_validation: Dictionary = ChallengeMapGenerator.validate(run.get("map", {}))
	box.add_child(_label("SEED %d  •  SETOR %d  •  MAPA %s" % [int(run.get("seed", 0)), int(run.get("sector", 1)), "VÁLIDO" if bool(map_validation.get("valid", false)) else "INVÁLIDO"], 14, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("REGERAR SETOR (+1 SEED)", func() -> void: ChallengeModeManager.regenerate_current_sector(); _close_modal(); show_challenge_map()))
	for amount in [100, 500, 1000]:
		box.add_child(_button("VALIDAR %d MAPAS" % amount, func(batch_size: int = amount) -> void: _run_challenge_debug_batch(batch_size)))
	box.add_child(_button("FECHAR", _close_modal))

func _run_challenge_debug_batch(amount: int) -> void:
	var report: Dictionary = ChallengeModeManager.debug_generate_batch(amount)
	print("CHALLENGE DEBUG: %s" % JSON.stringify(report))
	_close_modal()
	var dialog := _modal_panel(Vector2(480, 280))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	box.add_child(_label("VALIDAÇÃO CONCLUÍDA", 24, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("%d provas  •  %d inválidas  •  %d fallbacks\n%d impressões  •  %d estruturas semânticas\n%.3f ms por prova" % [int(report.requested), int(report.invalid), int(report.fallbacks), int(report.unique_signatures), int(report.get("unique_semantic_keys", 0)), float(report.get("average_ms", 0.0))], 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("OK", _close_modal, true))

func show_progression() -> void:
	screen = &"progression"
	_clear_screen()
	var profile: VBoxContainer = PREMIUM_PROFILE_SCREEN.new()
	safe_root.add_child(profile)
	profile.build(self)

func _show_legacy_progression() -> void:
	screen = &"progression"
	_clear_screen()
	var progression: Dictionary = ProgressionManager.snapshot()
	var compact: bool = _is_compact_layout()
	var root := _career_screen_root("PERFIL E PROGRESSÃO", show_main_menu)

	var hero := _panel()
	root.add_child(hero)
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 18)
	hero.add_child(hero_row)
	var profile: Dictionary = SaveService.player_profile()
	var avatar := _portrait(int(profile.get("avatar", 0)), Vector2(82, 82) if compact else Vector2(112, 112))
	hero_row.add_child(avatar)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 5)
	hero_row.add_child(identity)
	identity.add_child(_label(_progression_player_name().to_upper(), 14, COLOR_CYAN))
	var level: int = int(progression.get("level", 1))
	identity.add_child(_label("NÍVEL %d" % level, 34 if compact else 42, COLOR_GOLD))
	var current_xp: int = int(progression.get("current_xp", 0))
	var required_xp: int = int(progression.get("xp_required", 0))
	identity.add_child(_xp_progress_bar(current_xp, required_xp, 18))
	var xp_copy: String = "NÍVEL MÁXIMO  •  %s XP TOTAL" % _format_number(int(progression.get("total_xp", 0))) if required_xp <= 0 else "%s / %s XP  •  FALTAM %s XP PARA O NÍVEL %d" % [_format_number(current_xp), _format_number(required_xp), _format_number(int(progression.get("xp_remaining", 0))), level + 1]
	var xp_label := _label(xp_copy, 13, COLOR_TEXT)
	xp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(xp_label)
	var edit_profile := _button("EDITAR PERFIL", show_profile_editor, false, 150)
	edit_profile.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	identity.add_child(edit_profile)
	var trophy_summary: Dictionary = TROPHY_ROOM_SCREEN.collection_summary()
	var trophy_room_button := _button("MEDALHAS E TROFÉUS\n%d/%d CONQUISTADOS" % [int(trophy_summary.unlocked), int(trophy_summary.total)], show_trophy_room, true, 285)
	trophy_room_button.name = "TrophyRoomButton"
	trophy_room_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	identity.add_child(trophy_room_button)

	var next_reward: Dictionary = progression.get("next_reward", {})
	var reward_panel := _panel()
	root.add_child(reward_panel)
	var reward_row := HBoxContainer.new()
	reward_row.add_theme_constant_override("separation", 14)
	reward_panel.add_child(reward_row)
	reward_row.add_child(_label("◆", 34, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var reward_copy := VBoxContainer.new()
	reward_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_row.add_child(reward_copy)
	reward_copy.add_child(_label("PRÓXIMA RECOMPENSA", 12, COLOR_CYAN))
	if next_reward.is_empty():
		reward_copy.add_child(_label("TODAS AS RECOMPENSAS DE NÍVEL CONQUISTADAS", 19, COLOR_TEXT))
	else:
		reward_copy.add_child(_label("NÍVEL %d  •  %s" % [int(next_reward.get("level", level)), String(next_reward.get("label", "Recompensa"))], 19, COLOR_TEXT))

	var metrics_panel := _panel()
	root.add_child(metrics_panel)
	var metrics_box := VBoxContainer.new()
	metrics_box.add_theme_constant_override("separation", 9)
	metrics_panel.add_child(metrics_box)
	metrics_box.add_child(_label("PERFIL DO JOGADOR", 14, COLOR_CYAN))
	var metrics := GridContainer.new()
	metrics.columns = 2 if compact else 4
	metrics.add_theme_constant_override("h_separation", 12)
	metrics.add_theme_constant_override("v_separation", 9)
	metrics_box.add_child(metrics)
	metrics.add_child(_progression_metric("VITÓRIAS", str(int(SaveService.data.get("wins", 0)))))
	metrics.add_child(_progression_metric("DERROTAS", str(int(SaveService.data.get("losses", 0)))))
	metrics.add_child(_progression_metric("LIGA", _progression_league_label()))
	metrics.add_child(_progression_metric("RANKING", _progression_ranking_label()))
	metrics.add_child(_progression_metric("TÍTULOS DE TORNEIO", str(int(progression.get("tournament_titles", 0)))))
	metrics.add_child(_progression_metric("TÍTULOS DE LIGA", str(int(progression.get("league_titles", 0)))))
	metrics.add_child(_progression_metric("TÍTULOS", str(Array(progression.get("unlocked_titles", [])).size())))
	metrics.add_child(_progression_metric("BADGES", str(Array(progression.get("unlocked_badges", [])).size())))

	var history_panel := _panel()
	root.add_child(history_panel)
	var history_box := VBoxContainer.new()
	history_box.add_theme_constant_override("separation", 7)
	history_panel.add_child(history_box)
	history_box.add_child(_label("XP RECENTE", 14, COLOR_CYAN))
	var recent: Array = progression.get("recent_xp", [])
	if recent.is_empty():
		history_box.add_child(_label("Conclua uma partida ou desafio para iniciar sua jornada.", 14, COLOR_MUTED))
	else:
		for index in range(mini(recent.size(), 6)):
			var entry: Dictionary = recent[index]
			var detail: String = "  •  %s" % ", ".join(PackedStringArray(entry.get("bonuses", []))) if not Array(entry.get("bonuses", [])).is_empty() else ""
			history_box.add_child(_label("+%d XP  —  %s%s" % [int(entry.get("xp", 0)), String(entry.get("source", "Atividade")), detail], 14, COLOR_TEXT))

	var track_panel := _panel()
	root.add_child(track_panel)
	var track_box := VBoxContainer.new()
	track_box.add_theme_constant_override("separation", 6)
	track_panel.add_child(track_box)
	track_box.add_child(_label("TRILHA DE RECOMPENSAS", 14, COLOR_CYAN))
	var shown := 0
	for reward: Dictionary in PlayerProgressionConfig.LEVEL_REWARDS:
		if int(reward.get("level", 0)) < maxi(2, level - 1):
			continue
		var unlocked: bool = Array(progression.get("claimed_rewards", [])).has(String(reward.get("id", "")))
		track_box.add_child(_label("%s  NÍVEL %d  •  %s" % ["✓" if unlocked else "◇", int(reward.get("level", 0)), String(reward.get("label", "Recompensa"))], 13, COLOR_GOLD if unlocked else COLOR_MUTED))
		shown += 1
		if shown >= 6:
			break
	MOBILE_UI_POLICY.enforce_touch_targets(root)

func _progression_metric(title_text: String, value_text: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_label(title_text, 10, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(value_text, 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	return box

func _progression_player_name() -> String:
	return String(SaveService.player_profile().get("name", "Jogador"))

func show_trophy_room() -> void:
	screen = &"trophy_room"
	_clear_screen()
	var root := _career_screen_root("SALA DE MEDALHAS E TROFÉUS", show_progression, false)
	var room: VBoxContainer = TROPHY_ROOM_SCREEN.new()
	root.add_child(room)
	room.build(self)

func show_profile_editor() -> void:
	screen = &"profile_editor"
	_clear_screen()
	var profile: Dictionary = SaveService.player_profile()
	_profile_avatar_selection = int(profile.get("avatar", 0))
	var compact: bool = _is_compact_layout()
	var root := _career_screen_root("EDITAR PERFIL", show_progression, false)

	var identity_panel := _panel()
	root.add_child(identity_panel)
	var identity_row := HBoxContainer.new()
	identity_row.add_theme_constant_override("separation", 16)
	identity_panel.add_child(identity_row)
	_profile_avatar_preview = _portrait(_profile_avatar_selection, Vector2(82, 82) if compact else Vector2(104, 104))
	identity_row.add_child(_profile_avatar_preview)
	var name_box := VBoxContainer.new()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.add_theme_constant_override("separation", 6)
	identity_row.add_child(name_box)
	name_box.add_child(_label("NOME DO JOGADOR", 13, COLOR_CYAN))
	_profile_name_input = _android_text_input()
	_profile_name_input.name = "PlayerNameInput"
	_profile_name_input.text = String(profile.get("name", "Jogador"))
	_profile_name_input.placeholder_text = "Digite seu nome"
	_profile_name_input.max_length = SaveService.PLAYER_NAME_MAX_LENGTH
	_profile_name_input.custom_minimum_size = Vector2(0, 54)
	_profile_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_name_input.accessibility_name = "Nome do jogador"
	name_box.add_child(_profile_name_input)
	name_box.add_child(_label("Até %d caracteres" % SaveService.PLAYER_NAME_MAX_LENGTH, 11, COLOR_MUTED))

	var avatars_panel := _panel()
	root.add_child(avatars_panel)
	var avatars_box := VBoxContainer.new()
	avatars_box.add_theme_constant_override("separation", 10)
	avatars_panel.add_child(avatars_box)
	avatars_box.add_child(_label("ESCOLHA SEU AVATAR", 14, COLOR_CYAN))
	var grid := GridContainer.new()
	grid.columns = 4 if compact else 8
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	avatars_box.add_child(grid)
	for avatar_index: int in PROFILE_AVATAR_CHOICES:
		var avatar_button := Button.new()
		avatar_button.name = "Avatar%d" % avatar_index
		avatar_button.icon = _portrait_texture(avatar_index)
		avatar_button.expand_icon = true
		avatar_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		avatar_button.custom_minimum_size = Vector2(68, 68) if compact else Vector2(82, 82)
		avatar_button.tooltip_text = "Avatar %d" % (PROFILE_AVATAR_CHOICES.find(avatar_index) + 1)
		avatar_button.accessibility_name = avatar_button.tooltip_text
		avatar_button.toggle_mode = true
		avatar_button.pressed.connect(_select_profile_avatar.bind(avatar_index))
		_profile_avatar_buttons[avatar_index] = avatar_button
		grid.add_child(avatar_button)
	_select_profile_avatar(_profile_avatar_selection)
	var save_button := _button("SALVAR PERFIL", _save_player_profile, true)
	root.add_child(save_button)
	MOBILE_UI_POLICY.enforce_touch_targets(root)

func _select_profile_avatar(avatar_index: int) -> void:
	_profile_avatar_selection = clampi(avatar_index, 0, SaveService.PLAYER_AVATAR_COUNT - 1)
	if _profile_avatar_preview != null and is_instance_valid(_profile_avatar_preview):
		_profile_avatar_preview.texture = _portrait_texture(_profile_avatar_selection)
	for key: Variant in _profile_avatar_buttons:
		var avatar_button: Button = _profile_avatar_buttons[key]
		avatar_button.set_pressed_no_signal(int(key) == _profile_avatar_selection)
		avatar_button.modulate = Color.WHITE if int(key) == _profile_avatar_selection else Color(0.62, 0.66, 0.76, 0.82)

func _save_player_profile() -> void:
	if _profile_name_input == null or not is_instance_valid(_profile_name_input):
		return
	SaveService.update_player_profile(_profile_name_input.text, _profile_avatar_selection, false)
	var profile: Dictionary = SaveService.player_profile()
	CareerManager.update_player_name(String(profile.get("name", "Jogador")), false)
	SaveService.save_now()
	show_progression()

func _progression_league_label() -> String:
	if not CareerManager.has_career():
		return "NÃO INICIADA"
	return String(Dictionary(CareerManager.summary().get("division", {})).get("name", "Liga"))

func _progression_ranking_label() -> String:
	if not CareerManager.has_career():
		return "—"
	return "#%d" % int(Dictionary(CareerManager.state.get("ranking", {})).get("position", 72))

func show_quick_match_setup() -> void:
	screen = &"quick_match_setup"
	_clear_screen()
	var compact_layout := _is_compact_layout()
	var root_box := _career_screen_root("PARTIDA RÁPIDA", show_main_menu)
	root_box.add_child(_label("Defina o nível do rival para este duelo. A dificuldade altera decisões e execução, nunca as regras ou a física.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	root_box.add_child(_difficulty_selector_panel("NÍVEL DO RIVAL", "Escolha o desafio antes de entrar na mesa."))
	var duel_panel := _panel()
	if compact_layout:
		duel_panel.custom_minimum_size.y = 90
	else:
		duel_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(duel_panel)
	var duel_box := VBoxContainer.new()
	duel_box.alignment = BoxContainer.ALIGNMENT_CENTER
	duel_box.add_theme_constant_override("separation", 10)
	duel_panel.add_child(duel_box)
	duel_box.add_child(_label("%s  ×  %s" % [tr(&"player_you").to_upper(), String(current_npc.name).to_upper()], 24, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	duel_box.add_child(_label("%s  •  %s" % [String(current_region.room), String(current_region.name)], 15, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	duel_box.add_child(_label("Bola 8 • partida sem taxa • recompensa baseada no resultado", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	root_box.add_child(_button("ENTRAR NA MESA  →", _start_quick_match_from_setup, true))

func _start_quick_match_from_setup() -> void:
	_selected_difficulty_active = true
	_start_region_match(current_region, false)

func show_career_hub() -> void:
	screen = &"career_hub"
	career_match_active = false
	_clear_screen()
	if not CareerManager.has_career():
		_show_career_welcome()
		return
	if not Dictionary(CareerManager.state.get("pending_match", {})).is_empty():
		CareerManager.recover_interrupted_match()
	var summary: Dictionary = CareerManager.summary()
	var season: Dictionary = summary.get("season", {})
	var division: Dictionary = summary.get("division", {})
	var standing: Dictionary = summary.get("standing", {})
	var ranking: Dictionary = summary.get("ranking", {})
	var competitive_context: Dictionary = summary.get("competitive_context", {})
	var root := _career_screen_root("LIGA COMPETITIVA", show_main_menu)
	var overview := _panel()
	root.add_child(overview)
	var overview_box := VBoxContainer.new()
	overview_box.add_theme_constant_override("separation", 9)
	overview.add_child(overview_box)
	overview_box.add_child(_label("%s" % String(division.get("name", "Circuito Regional")).to_upper(), 27, COLOR_GOLD))
	overview_box.add_child(_label("TEMPORADA %02d  •  CIRCUITO DE TORNEIOS: %s" % [int(season.get("number", 1)), CareerConfig.tournament_circuit(int(division.get("tier", 0))).to_upper()], 13, COLOR_CYAN))
	overview_box.add_child(_label("RODADA %d/%d  •  RANKING MUNDIAL #%d" % [mini(int(season.get("current_round", 1)), CareerSeasonManager.league_round_count()), CareerSeasonManager.league_round_count(), int(ranking.get("position", 72))], 13, COLOR_CYAN))
	var metrics := GridContainer.new()
	metrics.columns = 3 if get_viewport_rect().size.x >= 900.0 else 2
	metrics.add_theme_constant_override("h_separation", 10)
	metrics.add_theme_constant_override("v_separation", 6)
	overview_box.add_child(metrics)
	metrics.add_child(_career_metric("POSIÇÃO", "#%d" % int(standing.get("position", 12))))
	metrics.add_child(_career_metric("PONTOS", str(int(standing.get("points", 0)))))
	metrics.add_child(_career_metric("PARTIDAS", str(int(standing.get("played", 0)))))
	metrics.add_child(_career_metric("VITÓRIAS", str(int(standing.get("wins", 0)))))
	metrics.add_child(_career_metric("DERROTAS", str(int(standing.get("losses", 0)))))
	metrics.add_child(_career_metric("RESTANTES", str(int(competitive_context.get("matches_remaining", 0)))))
	_add_career_competitive_context(overview_box, competitive_context)
	if bool(season.get("finished", false)):
		var outcome: Dictionary = CareerSeasonManager.season_outcome(season)
		var status_text := "CAMPEÃO" if bool(outcome.get("champion", false)) else ("PROMOVIDO" if bool(outcome.get("promoted", false)) else ("REBAIXADO" if bool(outcome.get("relegated", false)) else "PERMANECEU"))
		overview_box.add_child(_label(status_text, 22, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		overview_box.add_child(_button("INICIAR NOVA TEMPORADA", _career_start_next_season, true))
	else:
		var match_data: Dictionary = summary.get("match", {})
		if not match_data.is_empty():
			var stakes: Dictionary = match_data.get("stakes", {})
			overview_box.add_child(_label("PRÓXIMA PARTIDA  •  %s  •  %s" % [String(match_data.get("stage", "Rodada")), String(match_data.get("venue", "CASA"))], 13, COLOR_CYAN))
			overview_box.add_child(_label("VOCÊ  ×  %s" % String(match_data.get("opponent_name", "Adversário")), 22, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			overview_box.add_child(_label("#%d  %d PTS     ×     #%d  %d PTS" % [int(stakes.get("player_position", 0)), int(stakes.get("player_points", 0)), int(stakes.get("opponent_position", 0)), int(stakes.get("opponent_points", 0))], 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			var stakes_label := _label(String(stakes.get("statement", "Cada partida move a classificação.")), 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
			stakes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			overview_box.add_child(stakes_label)
			overview_box.add_child(_button("JOGAR PRÓXIMA PARTIDA  →", show_career_pre_match, true))
	var navigation := GridContainer.new()
	navigation.columns = _responsive_menu_columns()
	navigation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.add_theme_constant_override("h_separation", 10)
	navigation.add_theme_constant_override("v_separation", 10)
	root.add_child(navigation)
	for item in [["CLASSIFICAÇÃO", "standings"], ["CALENDÁRIO", "calendar"], ["RANKING", "ranking"], ["HISTÓRICO", "history"]]:
		navigation.add_child(_button(String(item[0]), Callable(self, "show_career_section").bind(String(item[1])), false))
	_enforce_career_touch_targets(root)

func _show_career_welcome() -> void:
	var root := _career_screen_root("LIGA COMPETITIVA", show_main_menu)
	var panel := _panel()
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(_label("SUA JORNADA COMPETITIVA", 30, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Dispute temporadas, suba de divisão e avance no ranking mundial. Resultados em mesa definem sua trajetória.", 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("A liga possui 12 jogadores por divisão, turno e returno, promoção, playoffs e rebaixamento.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("INICIAR NA LIGA", _create_default_career, true))

func _create_default_career() -> void:
	CareerManager.create_career(_progression_player_name())
	show_career_hub()

func _career_start_next_season() -> void:
	if CareerManager.start_next_season():
		show_career_hub()

func _career_screen_root(title_text: String, back_action: Callable, include_currency: bool = true) -> VBoxContainer:
	var shell := VBoxContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", 10)
	safe_root.add_child(shell)
	var top := HBoxContainer.new()
	top.name = "FixedScreenHeader"
	top.custom_minimum_size.y = 58
	top.add_theme_constant_override("separation", 10)
	shell.add_child(top)
	var back_button := _button("‹  VOLTAR", back_action, false, 135)
	back_button.name = "FixedBackButton"
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back_button)
	var heading := _label(title_text, 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	if include_currency:
		var currency := _currency_chip()
		currency.size_flags_horizontal = Control.SIZE_SHRINK_END
		top.add_child(currency)
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	scroll.add_child(root)
	return root

func _career_metric(title_text: String, value_text: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_label(title_text, 11, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(value_text, 21, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	return box

func _add_career_competitive_context(parent: VBoxContainer, context: Dictionary) -> void:
	if context.is_empty():
		return
	var panel := _panel()
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var title_text := "TÍTULO  •  VOCÊ LIDERA" if int(context.get("position", 0)) == 1 else "TÍTULO  •  %d PTS DE DISTÂNCIA" % int(context.get("points_to_title", 0))
	box.add_child(_label(title_text, 13, COLOR_GOLD))
	if int(context.get("tier", 0)) < CareerConfig.DIVISION_COUNT - 1:
		var promotion_text := "PROMOÇÃO DIRETA  •  DENTRO DA ZONA" if int(context.get("position", 0)) <= CareerConfig.DIRECT_PROMOTION_COUNT else "PROMOÇÃO DIRETA  •  %d PTS DE DISTÂNCIA" % int(context.get("points_to_promotion", 0))
		box.add_child(_label(promotion_text, 13, Color("#76e6a5")))
	if int(context.get("tier", 0)) == 0:
		box.add_child(_label("REBAIXAMENTO  •  NÃO SE APLICA À DIVISÃO INICIAL", 13, COLOR_MUTED))
	elif bool(context.get("in_relegation", false)):
		box.add_child(_label("REBAIXAMENTO  •  NA ZONA  •  %d PTS PARA A SEGURANÇA" % int(context.get("points_to_safety", 0)), 13, Color("#ff668c")))
	else:
		box.add_child(_label("REBAIXAMENTO  •  MARGEM DE %d PTS" % int(context.get("safety_margin", 0)), 13, COLOR_MUTED))

func _format_number(value: int) -> String:
	var negative := value < 0
	var source := str(absi(value))
	var grouped := ""
	while source.length() > 3:
		grouped = ".%s%s" % [source.right(3), grouped]
		source = source.left(source.length() - 3)
	return ("-" if negative else "") + source + grouped

func show_career_section(section: String) -> void:
	if not CareerManager.has_career():
		show_career_hub()
		return
	screen = StringName("career_%s" % section)
	_clear_screen()
	var titles := {"standings":"CLASSIFICAÇÃO", "calendar":"CALENDÁRIO", "ranking":"RANKING", "history":"HISTÓRICO"}
	var root := _career_screen_root(String(titles.get(section, "LIGA COMPETITIVA")), show_career_hub)
	match section:
		"standings": _populate_career_standings(root)
		"calendar": _populate_career_calendar(root)
		"ranking": _populate_career_ranking(root)
		"history": _populate_career_history(root)
		_: _populate_career_standings(root)
	_enforce_career_touch_targets(root)

func _populate_career_standings(root: VBoxContainer) -> void:
	var season: Dictionary = CareerManager.state.get("season", {})
	var division: Dictionary = CareerSeasonManager.player_division(season)
	var context: Dictionary = CareerSeasonManager.competitive_context(season)
	var compact: bool = DisplayServer.window_get_size().x < 900
	root.add_child(_label("%s  •  TEMPORADA %d" % [String(division.get("name", "Liga")).to_upper(), int(season.get("number", 1))], 20, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("SUA POSIÇÃO  #%d  •  %d PTS  •  %d PJ  •  %dV/%dD" % [int(context.get("position", 0)), int(context.get("points", 0)), int(context.get("played", 0)), int(context.get("wins", 0)), int(context.get("losses", 0))], 17, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var grid := GridContainer.new()
	grid.columns = 6 if compact else 7
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12 if compact else 16)
	grid.add_theme_constant_override("v_separation", 5)
	root.add_child(grid)
	var headers: Array[String] = ["POS", "JOGADOR", "PJ", "V", "D", "PTS"]
	if not compact:
		headers.insert(5, "SD")
	for header: String in headers:
		var alignment := HORIZONTAL_ALIGNMENT_LEFT if header == "JOGADOR" else HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(_label(header, 16 if compact else 13, COLOR_CYAN, alignment))
	for row: Dictionary in CareerSeasonManager.standings(season):
		var difference: int = int(row.get("frame_difference", 0))
		var color: Color = COLOR_CYAN if bool(row.get("player", false)) else _career_zone_color(String(row.get("zone", "neutral")))
		var player_name := "VOCÊ" if bool(row.get("player", false)) else String(row.get("name", "Jogador")).left(22)
		var values: Array[String] = [str(int(row.get("position", 0))), player_name, str(int(row.get("played", 0))), str(int(row.get("wins", 0))), str(int(row.get("losses", 0)))]
		if not compact:
			values.append("%+d" % difference)
		values.append(str(int(row.get("points", 0))))
		for value: String in values:
			var alignment := HORIZONTAL_ALIGNMENT_LEFT if value == player_name else HORIZONTAL_ALIGNMENT_CENTER
			var cell := _label(value, 18 if compact else 14, color, alignment)
			if value == player_name:
				cell.custom_minimum_size.x = 250.0 if compact else 290.0
			grid.add_child(cell)
	var legend := _label(CareerConfig.zone_legend(int(division.get("tier", 0))), 15 if compact else 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(legend)

func _career_zone_color(zone: String) -> Color:
	return {"title":COLOR_GOLD, "direct_promotion":Color("#76e6a5"), "playoffs":Color("#5aa9ff"), "relegation":Color("#ff668c")}.get(zone, COLOR_TEXT)

func _populate_career_calendar(root: VBoxContainer) -> void:
	var season: Dictionary = CareerManager.state.get("season", {})
	var next_match: Dictionary = CareerSeasonManager.next_match(season)
	root.add_child(_label("TEMPORADA %d  •  %d RODADAS" % [int(season.get("number", 1)), CareerSeasonManager.league_round_count()], 18, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	for match_data: Dictionary in CareerSeasonManager.player_calendar(season):
		var status: String = "PRÓXIMA" if bool(match_data.get("is_next", false)) else ("ENCERRADA" if String(match_data.get("status", "")) == CareerSeasonManager.MATCH_FINISHED else "AGENDADA")
		var location := "CASA" if bool(match_data.get("home", false)) else "FORA"
		var line := "RODADA %02d  •  %-9s  •  %s  •  %s" % [int(match_data.get("round", 1)), status, String(match_data.get("opponent", "Adversário")), location]
		if not Dictionary(match_data.get("result", {})).is_empty():
			line += "  •  %d × %d" % [int(match_data.get("player_frames", 0)), int(match_data.get("opponent_frames", 0))]
		root.add_child(_label(line, 14, COLOR_GOLD if bool(match_data.get("is_next", false)) else COLOR_TEXT))
		if bool(match_data.get("is_next", false)):
			var stakes: Dictionary = CareerSeasonManager.match_stakes(season, next_match)
			root.add_child(_label("EM JOGO  •  %s" % String(stakes.get("statement", "A classificação segue aberta.")), 13, COLOR_CYAN))

func _populate_career_ranking(root: VBoxContainer) -> void:
	var ranking: Dictionary = CareerManager.state.get("ranking", {})
	root.add_child(_label("#%d DO MUNDO" % int(ranking.get("position", 72)), 42, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("Melhor posição: #%d  •  Pontos: %d" % [int(ranking.get("best_position", 72)), int(ranking.get("points", 120))], 17, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var season: Dictionary = CareerManager.state.get("season", {})
	var division: Dictionary = CareerSeasonManager.player_division(season)
	_populate_career_ranking_list(root, "RANKING MUNDIAL", CareerRankingManager.ranking_scope(season), 25)
	_populate_career_ranking_list(root, "RANKING DA DIVISÃO", CareerRankingManager.ranking_scope(season, String(division.get("id", ""))), CareerConfig.PLAYERS_PER_DIVISION)

func _populate_career_ranking_list(root: VBoxContainer, title_text: String, ranking_rows: Array[Dictionary], limit: int) -> void:
	root.add_child(_label(title_text, 18, COLOR_GOLD))
	for index in range(mini(limit, ranking_rows.size())):
		var competitor: Dictionary = ranking_rows[index]
		var is_player: bool = String(competitor.get("id", "")) == CareerSeasonManager.PLAYER_ID
		root.add_child(_label("#%d  %s  •  %d PTS  •  %dV/%dD" % [int(competitor.get("ranking_position", index + 1)), String(competitor.get("name", "Jogador")), int(competitor.get("ranking_points", 0)), int(competitor.get("wins", 0)), int(competitor.get("losses", 0))], 13, COLOR_CYAN if is_player else COLOR_TEXT))

func _populate_career_history(root: VBoxContainer) -> void:
	var history: Array = CareerManager.state.get("history", [])
	if history.is_empty():
		root.add_child(_label("Nenhuma temporada concluída.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		return
	for outcome_value: Variant in history:
		if not outcome_value is Dictionary:
			continue
		var outcome: Dictionary = outcome_value
		var status := "CAMPEÃO" if bool(outcome.get("champion", false)) else ("PROMOVIDO" if bool(outcome.get("promoted", false)) else ("REBAIXADO" if bool(outcome.get("relegated", false)) else "PERMANECEU"))
		var history_panel := _panel()
		root.add_child(history_panel)
		var history_box := VBoxContainer.new()
		history_box.add_theme_constant_override("separation", 4)
		history_panel.add_child(history_box)
		history_box.add_child(_label("TEMPORADA %02d  •  %s" % [int(outcome.get("season", 1)), String(outcome.get("division", "Liga")).to_upper()], 13, COLOR_CYAN))
		var history_color: Color = COLOR_GOLD if bool(outcome.get("champion", false)) else _career_zone_color(String(outcome.get("zone", "neutral")))
		history_box.add_child(_label("#%d  •  %d PTS  •  %dV/%dD  •  %s" % [int(outcome.get("position", 0)), int(outcome.get("points", 0)), int(outcome.get("wins", 0)), int(outcome.get("losses", 0)), status], 17, history_color))
		var rewards: Array = outcome.get("rewards", [])
		if not rewards.is_empty():
			var reward_labels: Array[String] = []
			for reward_value: Variant in rewards:
				if reward_value is Dictionary:
					var reward: Dictionary = reward_value
					var reward_suffix := " +%d" % int(reward.get("amount", 0)) if String(reward.get("type", "")) == "coins" else ""
					reward_labels.append("%s%s" % [String(reward.get("label", "Recompensa")), reward_suffix])
			history_box.add_child(_label("RECOMPENSAS  •  %s" % "  •  ".join(reward_labels), 12, COLOR_MUTED))

func show_career_pre_match() -> void:
	var match_data: Dictionary = CareerManager.next_match()
	if match_data.is_empty():
		show_career_hub()
		return
	screen = &"career_pre_match"
	_clear_screen()
	var root := _career_screen_root("PARTIDA DE LIGA", show_career_hub)
	var opponent: Dictionary = match_data.get("opponent", {})
	var stakes: Dictionary = match_data.get("stakes", {})
	root.add_child(_label("VOCÊ  ×  %s" % String(opponent.get("name", "Adversário")).to_upper(), 29, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("%s  •  %s  •  %s" % [String(match_data.get("competition", "Liga")), String(match_data.get("stage", "Rodada")), String(match_data.get("venue", "CASA"))], 15, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var details := _panel()
	root.add_child(details)
	var details_box := VBoxContainer.new()
	details_box.add_theme_constant_override("separation", 8)
	details.add_child(details_box)
	details_box.add_child(_label("ADVERSÁRIO", 15, COLOR_GOLD))
	details_box.add_child(_label("%s  •  FORÇA %d/100  •  %s" % [CareerConfig.personality_label(opponent.get("personality", &"strategic")), int(opponent.get("overall", 55)), String(opponent.get("nationality", ""))], 16, COLOR_TEXT))
	details_box.add_child(_label("Precisão %d  •  Defesa %d  •  Efeito %d  •  Controle %d" % [int(opponent.get("precision", 55)), int(opponent.get("defense", 55)), int(opponent.get("spin", 55)), int(opponent.get("power_control", 55))], 13, COLOR_CYAN))
	var style_summary := _label(CareerConfig.personality_summary(opponent.get("personality", &"strategic")), 13, COLOR_MUTED)
	style_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_box.add_child(style_summary)
	details_box.add_child(_label("Melhor de %d frames  •  vitória vale %d pontos" % [int(Dictionary(match_data.get("rules", {})).get("best_of", 7)), CareerConfig.LEAGUE_WIN_POINTS], 13, COLOR_MUTED))
	details_box.add_child(_label("VOCÊ #%d • %d PTS     ×     ADVERSÁRIO #%d • %d PTS" % [int(stakes.get("player_position", 0)), int(stakes.get("player_points", 0)), int(stakes.get("opponent_position", 0)), int(stakes.get("opponent_points", 0))], 14, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var stakes_summary := _label(String(stakes.get("statement", "Cada partida move a classificação.")), 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	stakes_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_box.add_child(stakes_summary)
	details_box.add_child(_label("IA LOCAL  •  PROGRESSO SALVO OFFLINE", 12, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	root.add_child(actions)
	actions.add_child(_button("JOGAR", _start_career_match, true))
	_enforce_career_touch_targets(root)

func _career_difficulty_for_overall(overall: int) -> StringName:
	if overall >= 88:
		return &"master"
	if overall >= 78:
		return &"professional"
	if overall >= 68:
		return &"hard"
	if overall >= 56:
		return &"normal"
	if overall >= 46:
		return &"easy"
	return &"beginner"

func _start_career_match() -> void:
	var context: Dictionary = CareerManager.prepare_match()
	if context.is_empty():
		return
	var opponent: Dictionary = context.get("opponent", {})
	current_npc = {
		"id":String(opponent.get("id", "league_opponent")), "name":String(opponent.get("name", "Adversário")),
		"portrait":int(opponent.get("portrait", 0)), "difficulty":_career_difficulty_for_overall(int(opponent.get("overall", 55))),
		"personality":opponent.get("personality", &"strategic"), "win":"Vitória na liga.", "loss":"A temporada continua.",
	}
	current_region = GameContent.region("velvet")
	current_mode = &"career_match"
	story_match_active = false
	tournament_match_active = false
	career_match_active = true
	_selected_difficulty_active = false
	show_match()

func _simulate_career_match() -> void:
	var result: Dictionary = CareerManager.simulate_next_match()
	if result.is_empty():
		return
	var title := "VITÓRIA NA SIMULAÇÃO" if bool(result.get("won", false)) else "DERROTA NA SIMULAÇÃO"
	var body := "Placar %d × %d  •  Chance calculada %d%%  •  Ranking: %s%d" % [int(result.get("player_score", 0)), int(result.get("opponent_score", 0)), roundi(float(result.get("win_probability", 0.5)) * 100.0), "+" if int(result.get("ranking_delta", 0)) >= 0 else "", int(result.get("ranking_delta", 0))]
	_show_career_message(title, body, show_career_hub)

func _show_career_message(title_text: String, body_text: String, continue_action: Callable) -> void:
	var dialog := _modal_panel(Vector2(520, 300))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	dialog.add_child(box)
	box.add_child(_label(title_text, 27, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var body := _label(body_text, 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	box.add_child(_button("CONTINUAR", func() -> void: _close_modal(); continue_action.call(), true))

func _enforce_career_touch_targets(root: Node) -> void:
	MOBILE_UI_POLICY.enforce_touch_targets(root)

func _run_career_integration_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data["tutorial_complete"] = true
	CosmeticManager.persistence_enabled = false
	CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
	SaveService.data["cosmetics"] = CosmeticManager.state
	var legacy: Dictionary = {
		"created":true, "ranking":{"points":640, "position":24, "best_position":18},
		"roster":[{"name":"Jogador Legado"}], "club":{"facilities":{"training":5}},
		"training_session":{"attribute":"precision"}, "career_credits":900000,
		"season":{"number":3, "seed":991, "league_wins":5, "league_losses":2, "world":{}},
	}
	var migrated: Dictionary = CareerManager._normalize(legacy)
	if migrated.has("club") or migrated.has("roster") or migrated.has("training_session") or int(Dictionary(migrated.get("ranking", {})).get("points", 0)) != 640:
		push_error("LEAGUE_SMOKE: migração de save antigo manteve dados exclusivos ou perdeu ranking")
		get_tree().quit(1)
		return
	CareerManager.persistence_enabled = false
	CareerManager.state = CareerManager._default_state()
	ProgressionManager.reset_for_tests()
	if not CareerManager.create_career("Você"):
		push_error("LEAGUE_SMOKE: liga competitiva não iniciou")
		get_tree().quit(1)
		return
	var initial_rows: Array[Dictionary] = CareerSeasonManager.standings(CareerManager.state.season)
	if initial_rows.size() != CareerConfig.PLAYERS_PER_DIVISION:
		push_error("LEAGUE_SMOKE: classificação incompleta")
		get_tree().quit(1)
		return
	var initial_context: Dictionary = CareerSeasonManager.competitive_context(CareerManager.state.season)
	var initial_match: Dictionary = CareerManager.next_match()
	if int(initial_context.get("matches_remaining", 0)) != CareerSeasonManager.league_round_count() or String(Dictionary(initial_match.get("stakes", {})).get("statement", "")).is_empty():
		push_error("LEAGUE_SMOKE: contexto competitivo ou importância da próxima partida ausente")
		get_tree().quit(1)
		return
	_start_career_match()
	await get_tree().process_frame
	await get_tree().process_frame
	if screen != &"match" or game == null or current_mode != &"career_match":
		push_error("LEAGUE_SMOKE: partida real de liga não iniciou na mesa principal")
		get_tree().quit(1)
		return
	game.paused = true
	game._rack_shot_number = 3
	var xp_before_league: int = ProgressionManager.total_xp()
	_finish_career_match(true, 3)
	var result_saved: bool = SaveService.save_now()
	var updated_rows: Array[Dictionary] = CareerSeasonManager.standings(CareerManager.state.season)
	var player_row: Dictionary = {}
	for row: Dictionary in updated_rows:
		if bool(row.get("player", false)):
			player_row = row
			break
	if not result_saved or int(player_row.get("played", 0)) != 1 or int(player_row.get("wins", 0)) != 1 or int(player_row.get("points", 0)) != CareerConfig.LEAGUE_WIN_POINTS or ProgressionManager.total_xp() <= xp_before_league:
		push_error("LEAGUE_SMOKE: resultado não atualizou a classificação")
		get_tree().quit(1)
		return
	_close_modal()
	for round_index in range(1, CareerSeasonManager.league_round_count() - 1):
		var settled: Dictionary = CareerManager.complete_real_match(true, 4, 2)
		if settled.is_empty():
			push_error("LEAGUE_SMOKE: avanço estatístico leve dos adversários falhou na rodada %d" % (round_index + 1))
			get_tree().quit(1)
			return
	var coins_before_title: int = int(SaveService.data.get("coins", 0))
	var xp_before_title: int = ProgressionManager.total_xp()
	_finish_career_match(true, 3)
	var final_report: Dictionary = Dictionary(CareerManager.state.season.get("final_report", {})).get("player", {})
	var title_coin_delta: int = int(SaveService.data.get("coins", 0)) - coins_before_title
	var league_reward_coins := 0
	for reward_value: Variant in final_report.get("rewards", []):
		if reward_value is Dictionary and String(Dictionary(reward_value).get("type", "")) == "coins":
			league_reward_coins += int(Dictionary(reward_value).get("amount", 0))
	if not bool(final_report.get("champion", false)) or not bool(final_report.get("promoted", false)) or Array(final_report.get("rewards", [])).size() != 4 or league_reward_coins != 1100 or title_coin_delta < league_reward_coins or not CosmeticManager.is_owned("cloth_green") or ProgressionManager.total_xp() <= xp_before_title:
		push_error("LEAGUE_SMOKE: integração final inválida • campeão=%s promovido=%s recompensas=%d moedas_liga=%d moedas_totais=%d cosmético=%s xp=%d" % [str(bool(final_report.get("champion", false))), str(bool(final_report.get("promoted", false))), Array(final_report.get("rewards", [])).size(), league_reward_coins, title_coin_delta, str(CosmeticManager.is_owned("cloth_green")), ProgressionManager.total_xp() - xp_before_title])
		get_tree().quit(1)
		return
	var coins_after_title: int = int(SaveService.data.get("coins", 0))
	CareerManager._finish_season()
	if int(SaveService.data.get("coins", 0)) != coins_after_title or Array(CareerManager.state.get("history", [])).size() != 1:
		push_error("LEAGUE_SMOKE: recompensa duplicada ou histórico sazonal incorreto")
		get_tree().quit(1)
		return
	_close_modal()
	if not CareerManager.start_next_season():
		push_error("LEAGUE_SMOKE: nova temporada não iniciou após o título")
		get_tree().quit(1)
		return
	var promoted_division: Dictionary = CareerSeasonManager.player_division(CareerManager.state.season)
	if int(promoted_division.get("tier", 0)) != 1 or Array(CareerManager.state.get("history", [])).size() != 1:
		push_error("LEAGUE_SMOKE: promoção não moveu o jogador ou perdeu o histórico")
		get_tree().quit(1)
		return
	CareerManager.complete_real_match(true, 4, 2)
	var current_state_v5: Dictionary = CareerManager.state.duplicate(true)
	current_state_v5["version"] = 5
	current_state_v5.erase("claimed_season_rewards")
	var current_migration: Dictionary = CareerManager._normalize(current_state_v5)
	if int(current_migration.get("version", 0)) != CareerConfig.STATE_VERSION or int(Dictionary(CareerSeasonManager.competitive_context(Dictionary(current_migration.get("season", {})))).get("played", 0)) != 1:
		push_error("LEAGUE_SMOKE: migração da Liga atual perdeu a temporada em andamento")
		get_tree().quit(1)
		return
	SaveService.save_now()
	show_career_section("standings")
	await get_tree().process_frame
	print("LEAGUE_INTEGRATION_SMOKE: PASS • mesa real, contexto, título, promoção, recompensas, XP, histórico, nova temporada e migrações")
	get_tree().quit(0)

func _run_career_reload_smoke() -> void:
	if not CareerManager.has_career():
		push_error("LEAGUE_RELOAD_SMOKE: save competitivo não carregou após reinicialização")
		get_tree().quit(1)
		return
	var player_row: Dictionary = {}
	for row: Dictionary in CareerSeasonManager.standings(CareerManager.state.season):
		if bool(row.get("player", false)):
			player_row = row
			break
	if int(player_row.get("played", 0)) < 1:
		push_error("LEAGUE_RELOAD_SMOKE: progresso da classificação não sobreviveu ao restart")
		get_tree().quit(1)
		return
	var division: Dictionary = CareerSeasonManager.player_division(CareerManager.state.season)
	if int(division.get("tier", 0)) != 1 or Array(CareerManager.state.get("history", [])).size() != 1 or Array(CareerManager.state.get("claimed_season_rewards", [])).size() != 4 or not CosmeticManager.is_owned("cloth_green") or int(ProgressionManager.state.get("league_titles", 0)) != 1:
		push_error("LEAGUE_RELOAD_SMOKE: divisão, histórico, recompensa cosmética ou XP de título não sobreviveram ao restart")
		get_tree().quit(1)
		return
	show_career_section("standings")
	await get_tree().process_frame
	print("LEAGUE_RELOAD_SMOKE: PASS • divisão, classificação, histórico, recompensas e XP carregados após processo fechado")
	get_tree().quit(0)

func _run_reference_opening_smoke(capture_result: bool = false) -> void:
	# O smoke valida a disputa diretamente; o tutorial modal bloquearia a física
	# antes da primeira tacada e não faz parte deste fluxo.
	SaveService.data["tutorial_complete"] = true
	current_mode = &"eight_ball"
	if current_region.is_empty():
		current_region = {"id":"opening_test", "name":"Saída", "felt":"#127b91", "rail":"#35144e", "accent":"#58e39b", "difficulty":&"normal"}
	current_npc = {"id":"opening_test", "name":"Rival", "rank":1, "reward":0, "difficulty":&"normal", "portrait":0}
	show_match()
	await get_tree().process_frame
	# O jogador só consegue atirar depois de a tela aparecer. Deixar a primeira
	# compilação visual terminar impede que o perfil da física conte o warm-up.
	await get_tree().create_timer(0.35).timeout
	var passed := game != null and game._lag_active and not game.controls_locked
	if passed:
		passed = game._execute_shot(0, 0.46, Vector2.ZERO)
	var deadline := Time.get_ticks_msec() + 35000
	var max_frame_ms := 0.0
	var saw_retained_player_ball := false
	var saw_visible_result := false
	var result_captured := false
	while passed and Time.get_ticks_msec() < deadline and (game._lag_active or game._opening_draw_visible):
		await get_tree().process_frame
		max_frame_ms = maxf(max_frame_ms, get_process_delta_time() * 1000.0)
		if game._lag_player == 1 and game._lag_finished[0]:
			saw_retained_player_ball = game._lag_positions[0] != Vector2.ZERO
		if game._lag_result_visible and game._lag_finished[0] and game._lag_finished[1]:
			saw_visible_result = true
			if capture_result and not result_captured:
				var result_image := get_viewport().get_texture().get_image()
				if result_image != null:
					var capture_directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.tooling"))
					if capture_directory_error == OK and result_image.save_png("res://.tooling/capture-opening-result.png") == OK:
						result_captured = true
	passed = passed and saw_retained_player_ball and saw_visible_result and not game._lag_active and game.balls.size() == 16 and game._rack_shot_number == 0 and (not capture_result or result_captured)
	if passed and game.opening_player == 0:
		game._ball_by_number(0).position = Vector2(230, 250)
		game._set_ball_in_hand(false)
		passed = game._execute_shot(0, 0.92, Vector2.ZERO)
		deadline = Time.get_ticks_msec() + 20000
		while game._shot_active and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		passed = passed and not game._shot_active
	if not passed:
		print("REFERENCE_OPENING_STATE lag=", game._lag_active, " player=", game._lag_player, " shot=", game._shot_active, " finished=", game._lag_finished, " distances=", game._lag_distances, " retained=", saw_retained_player_ball, " result=", saw_visible_result, " balls=", game.balls.size(), " rack=", game._rack_shot_number, " locked=", game.controls_locked)
	print("REFERENCE_OPENING_SMOKE: ", "PASS" if passed else "FAIL", " • duas brancas visíveis, vencedor, reorganização e saída • pico frame=", max_frame_ms, "ms")
	if not passed:
		push_error("Disputa de saída não chegou à partida")
	get_tree().quit(0 if passed else 1)

func _run_challenge_integration_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data["tutorial_complete"] = true
	ProgressionManager.reset_for_tests()
	ChallengeModeManager.reset_for_tests()
	var coins_before: int = int(SaveService.data.get("coins", 0))
	ChallengeModeManager.start_run(606060, 1)
	var fixture: Dictionary = ProceduralChallengeGenerator.generate(606060, 1, 0, "challenge")
	fixture.merge({"type":"pocket_target", "name":"Caçapa marcada", "target_numbers":[2], "modifiers":[], "required_pocket":2, "shot_limit":1, "time_limit":0, "objective":"Encaçape a bola 2 na caçapa superior direita.", "layout":{"cue":[650.0, 350.0], "balls":[{"number":2, "target":true, "position":[850.0, 150.0]}], "obstacles":[]}}, true)
	ChallengeModeManager.state.run.map.nodes[0]["challenge"] = fixture
	show_challenge_map()
	await get_tree().process_frame
	var available: Array[String] = ChallengeModeManager.available_node_ids()
	if available.is_empty():
		push_error("CHALLENGE_INTEGRATION_SMOKE: mapa sem primeiro nó disponível")
		get_tree().quit(1)
		return
	_on_challenge_node_selected(available[0])
	await get_tree().process_frame
	var selected: Dictionary = ChallengeModeManager.current_challenge()
	if selected.is_empty() or modal == null:
		push_error("CHALLENGE_INTEGRATION_SMOKE: seleção do nó falhou")
		get_tree().quit(1)
		return
	var play_button: Button = null
	for button_node: Node in modal.find_children("*", "Button", true, false):
		var candidate_button := button_node as Button
		if candidate_button.text == "JOGAR":
			play_button = candidate_button
			break
	if play_button == null:
		push_error("CHALLENGE_INTEGRATION_SMOKE: detalhes sem botão JOGAR")
		get_tree().quit(1)
		return
	play_button.pressed.emit()
	await get_tree().process_frame
	var selected_targets: Array = selected.get("target_numbers", [])
	var selected_obstacles: Array = Dictionary(selected.get("layout", {})).get("obstacles", [])
	var physics_ready := game != null and game.game_mode == &"challenge" and game.balls.size() == selected_targets.size() + 1 and game.challenge_obstacles.size() == selected_obstacles.size()
	if physics_ready:
		physics_ready = game._execute_shot(Vector2(1, -1).angle(), 0.35, Vector2(0, -0.3))
		var deadline := Time.get_ticks_msec() + 20000
		while game != null and not game._mode_finished and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
	await get_tree().process_frame
	var meta: Dictionary = ChallengeModeManager.state.get("meta", {})
	var run: Dictionary = ChallengeModeManager.current_run()
	var passed := (
		physics_ready
		and Array(run.get("completed", [])).size() == 1
		and int(run.get("score", 0)) > 0
		and int(meta.get("total_challenges", 0)) == 1
		and int(SaveService.data.get("coins", 0)) > coins_before
		and ProgressionManager.total_xp() > 0
		and SaveService.save_now()
	)
	if passed:
		print("CHALLENGE_INTEGRATION_SMOKE: PASS • mapa, seleção, mesa física, conclusão, estrelas, moedas, XP e save")
		get_tree().quit(0)
		return
	push_error("CHALLENGE_INTEGRATION_SMOKE: FAIL • physics=%s • type=%s • targets=%s • obstacles=%d • balls=%d • run=%s" % [physics_ready, String(selected.get("type", "")), selected_targets, selected_obstacles.size(), game.balls.size() if game != null else -1, JSON.stringify(run)])
	get_tree().quit(1)

func _run_challenge_reload_smoke() -> void:
	var state_snapshot: Dictionary = ChallengeModeManager.snapshot()
	var meta: Dictionary = state_snapshot.get("meta", {})
	var run: Dictionary = state_snapshot.get("run", {})
	var map_validation: Dictionary = ChallengeMapGenerator.validate(run.get("map", {}))
	var passed := (
		bool(run.get("active", false))
		and Array(run.get("completed", [])).size() == 1
		and int(run.get("score", 0)) > 0
		and int(meta.get("total_challenges", 0)) == 1
		and bool(map_validation.get("valid", false))
		and ProgressionManager.total_xp() > 0
	)
	show_challenge_map()
	await get_tree().process_frame
	if passed and screen == &"challenge_map":
		print("CHALLENGE_RELOAD_SMOKE: PASS • run, mapa, recordes, moedas e XP carregados após processo fechado")
		get_tree().quit(0)
		return
	push_error("CHALLENGE_RELOAD_SMOKE: FAIL")
	get_tree().quit(1)

func _run_progression_integration_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data["tutorial_complete"] = true
	SaveService.data["mode_61_tutorial_complete"] = true
	CosmeticManager.persistence_enabled = false
	CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
	SaveService.data["cosmetics"] = CosmeticManager.state
	ProgressionManager.persistence_enabled = false
	ProgressionManager.reset_for_tests()
	current_mode = &"ten_ball"
	story_match_active = false
	tournament_match_active = false
	career_match_active = false
	_selected_difficulty_active = true
	show_match()
	game._rack_shot_number = 2
	_on_match_finished(false, 3)
	var loss_level: int = ProgressionManager.level_value()
	var loss_total: int = ProgressionManager.total_xp()
	_close_modal()
	var common_context := {"completed":true, "actions":5, "won":true, "pocketed":3, "table_clear":false}
	var trick_result: Dictionary = ProgressionManager.award_activity("trick_shot", common_context, "progression-smoke:trick", false)
	var league_context: Dictionary = common_context.duplicate(true)
	league_context["promoted"] = true
	var league_result: Dictionary = ProgressionManager.award_activity("league_match", league_context, "progression-smoke:league", false)
	var tournament_context: Dictionary = common_context.duplicate(true)
	tournament_context["stage"] = "final"
	tournament_context["champion"] = true
	var tournament_result: Dictionary = ProgressionManager.award_activity("tournament_match", tournament_context, "progression-smoke:tournament", false)
	var duplicate_result: Dictionary = ProgressionManager.award_activity("tournament_match", tournament_context, "progression-smoke:tournament", false)
	var progression: Dictionary = ProgressionManager.snapshot()
	var passed: bool = (
		loss_total == int(Dictionary(PlayerProgressionConfig.ACTIVITY_XP["ten_ball"]).get("loss_cap", 0))
		and loss_level == 1
		and bool(trick_result.get("ok", false))
		and bool(league_result.get("ok", false))
		and bool(tournament_result.get("ok", false))
		and String(duplicate_result.get("reason", "")) == "duplicate_event"
		and int(progression.get("level", 1)) > 1
		and not Array(progression.get("claimed_rewards", [])).is_empty()
		and Array(progression.get("recent_xp", [])).size() == 4
		and CosmeticManager.is_owned("pocket_stars")
	)
	ProgressionManager.persistence_enabled = true
	CosmeticManager.persistence_enabled = true
	var saved: bool = SaveService.save_now()
	show_progression()
	await get_tree().process_frame
	if passed and saved and screen == &"progression":
		print("PROGRESSION_INTEGRATION_SMOKE: PASS • derrota, Bola 10, Trick Shot, Liga, Torneio, anti-duplicação e recompensas")
		get_tree().quit(0)
		return
	push_error("PROGRESSION_INTEGRATION_SMOKE: FAIL")
	get_tree().quit(1)

func _run_progression_reload_smoke() -> void:
	var progression: Dictionary = ProgressionManager.snapshot()
	var passed: bool = (
		int(progression.get("level", 1)) > 1
		and int(progression.get("total_xp", 0)) > 0
		and Array(progression.get("recent_xp", [])).size() == 4
		and not Array(progression.get("claimed_rewards", [])).is_empty()
		and CosmeticManager.is_owned("pocket_stars")
	)
	show_progression()
	await get_tree().process_frame
	if passed and screen == &"progression":
		print("PROGRESSION_RELOAD_SMOKE: PASS • nível, XP, histórico e recompensas sobreviveram ao processo fechado")
		get_tree().quit(0)
		return
	push_error("PROGRESSION_RELOAD_SMOKE: FAIL")
	get_tree().quit(1)

func _run_profile_integration_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data["tutorial_complete"] = true
	CareerManager.persistence_enabled = false
	CareerManager.state = CareerManager._default_state()
	CareerManager.create_career("Jogador")
	show_profile_editor()
	await get_tree().process_frame
	if _profile_name_input == null or not is_instance_valid(_profile_name_input):
		push_error("PROFILE_INTEGRATION_SMOKE: editor não criou o campo de nome")
		get_tree().quit(1)
		return
	_profile_name_input.text = "Alexandre"
	_select_profile_avatar(23)
	_save_player_profile()
	var profile: Dictionary = SaveService.player_profile()
	var player: Dictionary = CareerSeasonManager.competitor_by_id(Dictionary(CareerManager.state.get("season", {})), CareerSeasonManager.PLAYER_ID)
	var saved: bool = SaveService.save_now()
	CareerManager.persistence_enabled = true
	var passed: bool = (
		saved
		and screen == &"progression"
		and String(profile.get("name", "")) == "Alexandre"
		and int(profile.get("avatar", -1)) == 23
		and String(CareerManager.state.get("player_name", "")) == "Alexandre"
		and String(player.get("name", "")) == "Alexandre"
	)
	if passed:
		print("PROFILE_INTEGRATION_SMOKE: PASS • nome, avatar, tela de perfil, Liga e save sincronizados")
		get_tree().quit(0)
		return
	push_error("PROFILE_INTEGRATION_SMOKE: FAIL")
	get_tree().quit(1)

func _run_profile_reload_smoke() -> void:
	var profile: Dictionary = SaveService.player_profile()
	var player: Dictionary = CareerSeasonManager.competitor_by_id(Dictionary(CareerManager.state.get("season", {})), CareerSeasonManager.PLAYER_ID)
	var passed: bool = (
		String(profile.get("name", "")) == "Alexandre"
		and int(profile.get("avatar", -1)) == 23
		and String(CareerManager.state.get("player_name", "")) == "Alexandre"
		and String(player.get("name", "")) == "Alexandre"
	)
	show_progression()
	await get_tree().process_frame
	if passed and screen == &"progression":
		print("PROFILE_RELOAD_SMOKE: PASS • nome e avatar sobreviveram ao processo fechado")
		get_tree().quit(0)
		return
	push_error("PROFILE_RELOAD_SMOKE: FAIL")
	get_tree().quit(1)

func _run_music_integration_smoke() -> void:
	SaveService.data = SaveService.defaults()
	AudioService.apply_audio_settings(SaveService.data.settings)
	show_settings()
	await get_tree().process_frame
	var music_toggle := modal.find_child("MusicEnabledToggle", true, false) as CheckButton
	var music_slider := modal.find_child("MusicVolumeSlider", true, false) as HSlider
	var save_button: Button = null
	for button_node: Node in modal.find_children("*", "Button", true, false):
		if button_node is Button and (button_node as Button).text == tr(&"save_close"):
			save_button = button_node as Button
			break
	if music_toggle == null or music_slider == null or save_button == null:
		push_error("MUSIC_INTEGRATION_SMOKE: controles de música ausentes nas opções")
		get_tree().quit(1)
		return
	music_toggle.button_pressed = false
	save_button.pressed.emit()
	await get_tree().process_frame
	var disabled_ok: bool = not bool(SaveService.data.settings.get("music_enabled", true)) and not AudioService.music_should_play() and not AudioService.music_is_playing()
	show_settings()
	await get_tree().process_frame
	music_toggle = modal.find_child("MusicEnabledToggle", true, false) as CheckButton
	music_slider = modal.find_child("MusicVolumeSlider", true, false) as HSlider
	save_button = null
	for button_node: Node in modal.find_children("*", "Button", true, false):
		if button_node is Button and (button_node as Button).text == tr(&"save_close"):
			save_button = button_node as Button
			break
	music_toggle.button_pressed = true
	music_slider.value = 60.0
	save_button.pressed.emit()
	await _wait_for_music_smoke()
	var enabled_ok: bool = (
		bool(SaveService.data.settings.get("music_enabled", false))
		and is_equal_approx(float(SaveService.data.settings.get("music_volume", 0.0)), 0.6)
		and AudioService.music_should_play()
		and (AudioService.music_is_playing() or not AudioService.music_playback_allowed())
		and AudioService.music_loops()
		and is_equal_approx(AudioService.music_volume_value(), 0.6)
	)
	if disabled_ok and enabled_ok and SaveService.save_now():
		print("MUSIC_INTEGRATION_SMOKE: PASS • opções, volume, desligamento, loop e save")
		await AudioService.shutdown_music_for_quit()
		get_tree().quit(0)
		return
	push_error("MUSIC_INTEGRATION_SMOKE: FAIL")
	get_tree().quit(1)

func _run_music_reload_smoke() -> void:
	await _wait_for_music_smoke()
	var passed: bool = (
		bool(SaveService.data.settings.get("music_enabled", false))
		and is_equal_approx(float(SaveService.data.settings.get("music_volume", 0.0)), 0.6)
		and AudioService.music_should_play()
		and (AudioService.music_is_playing() or not AudioService.music_playback_allowed())
		and AudioService.music_loops()
		and is_equal_approx(AudioService.music_volume_value(), 0.6)
	)
	if passed:
		print("MUSIC_RELOAD_SMOKE: PASS • música e volume sobreviveram ao processo fechado")
		await AudioService.shutdown_music_for_quit()
		get_tree().quit(0)
		return
	push_error("MUSIC_RELOAD_SMOKE: FAIL")
	get_tree().quit(1)

func _wait_for_music_smoke() -> void:
	if not AudioService.music_should_play() or not AudioService.music_playback_allowed():
		return
	var deadline: int = Time.get_ticks_msec() + 10000
	while not AudioService.music_is_playing() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame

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
	screen = &"lan_lobby"
	_clear_screen()
	if MultiplayerManager.active:
		MultiplayerManager.disconnect_session()
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 16)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var back_button := _button("‹  MENU", _leave_lan_lobby, false, 130)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back_button)
	var heading := _label("MULTIJOGADOR ONLINE", 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	var top_spacer := Control.new()
	top_spacer.custom_minimum_size.x = 130
	top.add_child(top_spacer)
	root_box.add_child(_label("Encontre um jogador automaticamente ou use uma sala por código no Epic Online Services.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var matchmaking_button := _button("PROCURAR PARTIDA PÚBLICA", _matchmake_online_game, true)
	matchmaking_button.custom_minimum_size.y = 68
	root_box.add_child(matchmaking_button)
	var columns: BoxContainer
	if _is_compact_layout():
		columns = VBoxContainer.new()
	else:
		columns = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 18)
	root_box.add_child(columns)
	var host_panel := _panel()
	host_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(host_panel)
	var host_box := VBoxContainer.new()
	host_box.add_theme_constant_override("separation", 14)
	host_panel.add_child(host_box)
	host_box.add_child(_label("CRIAR PARTIDA", 26, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	host_box.add_child(_label("Você joga como anfitrião autoritativo. A sala fica pública até outro jogador entrar.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	host_box.add_child(_label("CÓDIGO DA SALA", 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	_lan_room_code_label = _label("— — — — — —", 29, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	host_box.add_child(_lan_room_code_label)
	var host_spacer := Control.new()
	host_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host_box.add_child(host_spacer)
	host_box.add_child(_button("CRIAR SALA", _host_online_game, true))
	var join_panel := _panel()
	join_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(join_panel)
	var join_box := VBoxContainer.new()
	join_box.add_theme_constant_override("separation", 14)
	join_panel.add_child(join_box)
	join_box.add_child(_label("ENTRAR NA PARTIDA", 26, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	join_box.add_child(_label("Digite apenas o código enviado pelo anfitrião.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	_lan_address_input = _android_text_input()
	_lan_address_input.placeholder_text = "CÓDIGO DE 6 CARACTERES"
	_lan_address_input.max_length = 6
	_lan_address_input.text = _lan_address_text
	_lan_address_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_lan_address_input.clear_button_enabled = true
	_lan_address_input.focus_mode = Control.FOCUS_ALL
	_lan_address_input.custom_minimum_size.y = 60
	_lan_address_input.add_theme_font_size_override("font_size", 22)
	_lan_address_input.add_theme_color_override("font_color", COLOR_TEXT)
	_lan_address_input.add_theme_color_override("font_placeholder_color", Color(COLOR_MUTED, 0.78))
	_lan_address_input.add_theme_color_override("caret_color", COLOR_CYAN)
	_lan_address_input.add_theme_color_override("selection_color", Color(COLOR_CYAN, 0.34))
	var address_style := StyleBoxFlat.new()
	address_style.bg_color = Color("#0d1024")
	address_style.border_color = Color("#4b4966")
	address_style.set_border_width_all(2)
	address_style.set_corner_radius_all(12)
	address_style.content_margin_left = 18
	address_style.content_margin_right = 18
	_lan_address_input.add_theme_stylebox_override("normal", address_style)
	var address_focus_style := address_style.duplicate() as StyleBoxFlat
	address_focus_style.border_color = COLOR_CYAN
	_lan_address_input.add_theme_stylebox_override("focus", address_focus_style)
	_lan_address_input.text_changed.connect(_on_lan_address_text_changed)
	_lan_address_input.text_submitted.connect(func(_value: String) -> void: _join_lan_game())
	join_box.add_child(_lan_address_input)
	var join_spacer := Control.new()
	join_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	join_box.add_child(join_spacer)
	join_box.add_child(_button("CONECTAR", _join_lan_game, true))
	_lan_status_label = _label("Pronto para autenticar e procurar jogadores no EOS.", 16, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	root_box.add_child(_lan_status_label)
	root_box.add_child(_label("Lobby e transporte usam EOS; nenhuma porta do roteador precisa ser aberta.", 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))

func _leave_lan_lobby() -> void:
	MultiplayerManager.disconnect_session()
	show_main_menu()

func _host_online_game() -> void:
	MultiplayerManager.create_room()

func _matchmake_online_game() -> void:
	MultiplayerManager.find_match()

func _join_lan_game() -> void:
	if _lan_address_input != null:
		_lan_address_text = MultiplayerManager.normalize_room_code(_lan_address_input.text)
		_lan_address_input.text = _lan_address_text
		MultiplayerManager.join_room(_lan_address_text)

func _on_lan_address_text_changed(value: String) -> void:
	_lan_address_text = MultiplayerManager.normalize_room_code(value)
	if _lan_address_input != null and is_instance_valid(_lan_address_input):
		if _lan_address_input.text != _lan_address_text:
			_lan_address_input.text = _lan_address_text
			_lan_address_input.caret_column = _lan_address_text.length()
		_lan_address_input.queue_redraw()

func _on_online_room_created(code: String) -> void:
	if _lan_room_code_label != null and is_instance_valid(_lan_room_code_label):
		_lan_room_code_label.text = "  ".join(code.split(""))

func _on_lan_status_changed(message: String, is_error: bool) -> void:
	if _lan_status_label != null and is_instance_valid(_lan_status_label):
		_lan_status_label.text = message
		_lan_status_label.modulate = Color("#ff7b82") if is_error else COLOR_CYAN

func _on_lan_match_started(player: int) -> void:
	story_match_active = false
	current_mode = &"lan_versus"
	_selected_difficulty_active = false
	current_region = GameContent.region(String(SaveService.data.selected_region))
	current_npc = GameContent.npcs_for_region(String(current_region.id))[0]
	MultiplayerManager.local_player = player
	show_match()

func _on_lan_state_received(state: Dictionary) -> void:
	if current_mode == &"lan_versus" and game != null:
		game.apply_network_state(state)

func _on_lan_remote_shot(angle: float, power: float, spin: Vector2, cue_id: String) -> void:
	if current_mode == &"lan_versus" and game != null:
		if not game.perform_remote_shot(angle, power, spin, GameContent.cue(cue_id)):
			MultiplayerManager.reject_remote_action()

func _on_lan_remote_cue_placement(requested_position: Vector2, committed: bool) -> void:
	if current_mode == &"lan_versus" and game != null:
		if not game.perform_remote_cue_placement(requested_position, committed):
			MultiplayerManager.reject_remote_action()

func _on_remote_cue_pose_received(angle: float, power: float, spin: Vector2, phase: int, cosmetic_cue_id: String) -> void:
	if current_mode == &"lan_versus" and game != null:
		game.perform_remote_cue_pose(angle, power, spin, phase, cosmetic_cue_id)

func _on_authoritative_shot_received(angle: float, power: float, spin: Vector2, cue_id: String) -> void:
	if current_mode == &"lan_versus" and game != null:
		game.perform_authoritative_shot_event(angle, power, spin, cue_id)

func _on_online_connection_recovering(seconds_remaining: int) -> void:
	if current_mode == &"lan_versus" and status_label != null and is_instance_valid(status_label):
		status_label.text = "RECONECTANDO • %ds" % seconds_remaining
		status_label.modulate = COLOR_GOLD

func _on_online_connection_recovered() -> void:
	if current_mode == &"lan_versus" and status_label != null and is_instance_valid(status_label):
		status_label.text = "CONEXÃO RESTAURADA • estado sincronizado"
		status_label.modulate = COLOR_CYAN

func _on_lan_opponent_disconnected() -> void:
	if screen != &"match" or current_mode != &"lan_versus" or modal != null:
		return
	var dialog := _modal_panel(Vector2(470, 280))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	dialog.add_child(box)
	box.add_child(_label("CONEXÃO ENCERRADA", 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("O outro jogador saiu ou perdeu a conexão de rede.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("VOLTAR AO MENU", _return_to_menu, true))

func show_modes() -> void:
	screen = &"modes"
	_clear_screen()
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 14)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var modes_back := _button("‹  MENU", show_main_menu, false, 130)
	modes_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(modes_back)
	var heading := _label("MODOS COMPETITIVOS", 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.call("set_scrollbars_hidden", false)
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	content.add_child(_label("Oito desafios jogáveis, cada um com mesa, objetivo e condição de vitória próprios.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	content.add_child(_difficulty_selector_panel("DIFICULDADE DO RIVAL", "Vale para os oito modos abaixo, todos disputados contra a IA."))
	var grid := GridContainer.new()
	grid.columns = _responsive_menu_columns()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	content.add_child(grid)
	for mode_data in SPECIAL_MODES:
		var card := _panel()
		card.custom_minimum_size.y = 245
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 9)
		card.add_child(box)
		box.add_child(_label(String(mode_data.name), 23, COLOR_CYAN))
		box.add_child(_label(String(mode_data.subtitle), 15, COLOR_GOLD))
		var description := _label(String(mode_data.description), 15, COLOR_MUTED)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(description)
		box.add_child(_label("RECOMPENSA  %d" % int(mode_data.reward), 14, COLOR_GOLD))
		box.add_child(_button("JOGAR AGORA", func() -> void: _start_special_mode(mode_data.id), true))

func show_tournament() -> void:
	TournamentManager.recover_interrupted_match()
	if TournamentManager.has_tournament():
		show_tournament_resume()
	else:
		show_tournament_mode_selection()

func show_tournament_mode_selection() -> void:
	var root_box := _tournament_screen_root("NOVO TORNEIO", show_main_menu)
	root_box.add_child(_label("ESCOLHA A MODALIDADE", 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	if CareerManager.has_career():
		var league_division: Dictionary = CareerSeasonManager.player_division(Dictionary(CareerManager.state.get("season", {})))
		root_box.add_child(_label("FAIXA COMPETITIVA DA LIGA  •  %s" % CareerConfig.tournament_circuit(int(league_division.get("tier", 0))).to_upper(), 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var introduction := _label("A modalidade escolhida permanece durante toda a competição: fase de grupos, mata-mata e final.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	introduction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(introduction)
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = _responsive_menu_columns()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	scroll.add_child(grid)
	var tournament_modes: Array[Dictionary] = [
		{"id": &"eight_ball", "label": "8 BALL", "subtitle": "Clássico competitivo", "description": "Grupos e eliminatórias usando integralmente as regras atuais do 8 Ball."},
		{"id": &"nine_ball", "label": "9 BALL", "subtitle": "Ordem e pressão", "description": "Todos os confrontos seguem a ordem legal e a vitória pela bola 9."},
		{"id": &"mode_61", "label": "61", "subtitle": "Corrida por pontos", "description": "Cada bola soma seu número. O primeiro participante a alcançar 61 vence."},
	]
	for mode_data in tournament_modes:
		var card := _panel()
		card.custom_minimum_size.y = 300
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 13)
		card.add_child(box)
		box.add_child(_label(String(mode_data.label), 34, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(mode_data.subtitle).to_upper(), 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var description := _label(String(mode_data.description), 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(description)
		box.add_child(_label("32 PARTICIPANTES  •  8 GRUPOS  •  OITAVAS  •  FINAL", 12, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_button("CRIAR TORNEIO", Callable(self, "_create_tournament_from_ui").bind(StringName(mode_data.id)), true))

func _create_tournament_from_ui(game_mode: StringName) -> void:
	if TournamentManager.create_tournament(game_mode, 32):
		show_tournament_draw()

func show_tournament_resume() -> void:
	if not TournamentManager.has_tournament():
		show_tournament_mode_selection()
		return
	var root_box := _tournament_screen_root("TORNEIO", show_main_menu)
	var tournament_state: Dictionary = TournamentManager.state
	var completed := String(tournament_state.status) == "completed"
	root_box.add_child(_label("TORNEIO CONCLUÍDO" if completed else "TORNEIO EM ANDAMENTO", 31, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	root_box.add_child(_label("%s  •  %d PARTICIPANTES  •  %s" % [String(tournament_state.mode_label), tournament_state.participants.size(), TournamentManager.stage_label(String(tournament_state.get("current_stage", tournament_state.phase)))], 15, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var summary_panel := _panel()
	summary_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(summary_panel)
	var summary_box := VBoxContainer.new()
	summary_box.alignment = BoxContainer.ALIGNMENT_CENTER
	summary_box.add_theme_constant_override("separation", 14)
	summary_panel.add_child(summary_box)
	var campaign := TournamentManager.player_campaign()
	summary_box.add_child(_label("SUA CAMPANHA", 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	summary_box.add_child(_label("%d partidas  •  %d vitórias  •  %d derrotas" % [int(campaign.played), int(campaign.wins), int(campaign.losses)], 21, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	if not completed:
		var next_match := TournamentManager.current_human_match()
		if not next_match.is_empty():
			var opponent := TournamentManager.opponent_for_match(next_match)
			summary_box.add_child(_label("PRÓXIMO: VOCÊ × %s" % String(opponent.get("name", "RIVAL")).to_upper(), 17, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	root_box.add_child(_button("CONTINUAR", show_tournament_hub, true))
	if not tournament_state.bracket_rounds.is_empty():
		root_box.add_child(_button("VER CHAVE", show_tournament_bracket, false))
	root_box.add_child(_button("EXCLUIR TORNEIO", _confirm_delete_tournament, false))

func show_tournament_draw() -> void:
	if not TournamentManager.has_tournament():
		show_tournament_mode_selection()
		return
	var root_box := _tournament_screen_root("SORTEIO DOS GRUPOS", show_tournament_resume)
	root_box.add_child(_label("SORTEIO CONCLUÍDO", 30, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	root_box.add_child(_label("Os participantes foram distribuídos sem repetição. Todos jogam contra todos dentro do grupo.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var groups_row := HBoxContainer.new()
	groups_row.add_theme_constant_override("separation", 18)
	scroll.add_child(groups_row)
	var reveal_cards: Array[Control] = []
	var groups: Array = TournamentManager.state.groups
	for group_data: Dictionary in groups:
		var card := _panel()
		card.custom_minimum_size = Vector2(520 if not _is_compact_layout() else 330, 380)
		card.modulate = Color(1, 1, 1, 0)
		groups_row.add_child(card)
		reveal_cards.append(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 10)
		card.add_child(box)
		box.add_child(_label(String(group_data.name), 27, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var participant_ids: Array = group_data.participant_ids
		for participant_value: Variant in participant_ids:
			_add_tournament_identity(box, String(participant_value), COLOR_TEXT)
	root_box.add_child(_button("VER FASE DE GRUPOS  →", show_tournament_groups, true))
	var reveal_tween := create_tween()
	for card in reveal_cards:
		reveal_tween.tween_property(card, "modulate", Color.WHITE, 0.24)
		reveal_tween.tween_interval(0.07)

func show_tournament_hub() -> void:
	if not TournamentManager.has_tournament():
		show_tournament_mode_selection()
		return
	var tournament_state: Dictionary = TournamentManager.state
	if String(tournament_state.status) == "completed":
		if String(tournament_state.champion_id) == TournamentManager.HUMAN_ID:
			show_tournament_champion()
		else:
			show_tournament_eliminated()
	elif String(tournament_state.phase) == "groups":
		show_tournament_groups()
	else:
		show_tournament_bracket()

func show_tournament_groups() -> void:
	if not TournamentManager.has_tournament():
		show_tournament_mode_selection()
		return
	var root_box := _tournament_screen_root("FASE DE GRUPOS  •  %s" % String(TournamentManager.state.mode_label), show_tournament_resume)
	_add_tournament_next_match(root_box)
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var groups_layout: BoxContainer = HBoxContainer.new()
	groups_layout.add_theme_constant_override("separation", 16)
	scroll.add_child(groups_layout)
	var groups: Array = TournamentManager.state.groups
	for group_data: Dictionary in groups:
		var card := _panel()
		card.custom_minimum_size = Vector2(0 if _is_compact_layout() else 570, 390)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		groups_layout.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 8)
		card.add_child(box)
		box.add_child(_label(String(group_data.name), 24, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var table := GridContainer.new()
		table.columns = 7
		table.add_theme_constant_override("h_separation", 8)
		table.add_theme_constant_override("v_separation", 7)
		box.add_child(table)
		for header in ["POS", "JOGADOR", "J", "V", "D", "PTS", "SITUAÇÃO"]:
			table.add_child(_label(header, 11, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var standings := TournamentManager.group_standings(String(group_data.id))
		for standing in standings:
			var finished := bool(standing.get("qualified", false)) or int(standing.played) >= 3
			var status_text := "CLASSIFICADO" if bool(standing.get("qualified", false)) else ("ELIMINADO" if finished else "EM DISPUTA")
			var row_color := COLOR_CYAN if status_text == "CLASSIFICADO" else (Color("#ff7b82") if status_text == "ELIMINADO" else COLOR_MUTED)
			table.add_child(_label(str(int(standing.position)), 13, row_color, HORIZONTAL_ALIGNMENT_CENTER))
			table.add_child(_label(String(standing.name), 13, COLOR_TEXT))
			table.add_child(_label(str(int(standing.played)), 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			table.add_child(_label(str(int(standing.wins)), 13, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			table.add_child(_label(str(int(standing.losses)), 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			table.add_child(_label(str(int(standing.points)), 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
			table.add_child(_label(status_text, 10, row_color, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label("Vitória = %d pontos  •  Desempate: vitórias, confronto direto e desempenho" % int(TournamentManager.state.win_points), 11, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))

func show_tournament_bracket() -> void:
	if not TournamentManager.has_tournament():
		show_tournament_mode_selection()
		return
	var root_box := _tournament_screen_root("CHAVE DO TORNEIO  •  %s" % String(TournamentManager.state.mode_label), show_tournament_hub if String(TournamentManager.state.status) == "completed" else show_tournament_resume)
	if String(TournamentManager.state.get("current_stage", "")) == "final" and String(TournamentManager.state.status) != "completed":
		var final_banner := _panel()
		root_box.add_child(final_banner)
		var final_box := VBoxContainer.new()
		final_box.add_theme_constant_override("separation", 4)
		final_banner.add_child(final_box)
		final_box.add_child(_label("◆  FINAL DO TORNEIO  ◆", 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		final_box.add_child(_label("Uma partida decide o campeão de %s." % String(TournamentManager.state.mode_label), 14, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		_animate_tournament_highlight.call_deferred(final_banner)
	_add_tournament_next_match(root_box)
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var bracket := HBoxContainer.new()
	bracket.add_theme_constant_override("separation", 22)
	scroll.add_child(bracket)
	var rounds: Array = TournamentManager.state.bracket_rounds
	if rounds.is_empty():
		bracket.add_child(_label("A chave será formada quando a fase de grupos terminar.", 18, COLOR_MUTED))
	var visible_round_ids: Array[String] = []
	for round_data: Dictionary in rounds:
		visible_round_ids.append(String(round_data.id))
		var round_panel := _panel()
		round_panel.custom_minimum_size = Vector2(330, 0)
		bracket.add_child(round_panel)
		var round_box := VBoxContainer.new()
		round_box.add_theme_constant_override("separation", 13)
		round_panel.add_child(round_box)
		round_box.add_child(_label(String(round_data.label), 21, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var match_ids: Array = round_data.match_ids
		for match_value: Variant in match_ids:
			var match_data := TournamentManager.match_by_id(String(match_value))
			var match_panel := _panel()
			match_panel.custom_minimum_size.y = 124
			round_box.add_child(match_panel)
			var match_box := VBoxContainer.new()
			match_box.add_theme_constant_override("separation", 4)
			match_panel.add_child(match_box)
			_add_tournament_bracket_row(match_box, String(match_data.player_a), match_data)
			_add_tournament_bracket_row(match_box, String(match_data.player_b), match_data)
			var match_status := "AGUARDANDO" if String(match_data.status) != TournamentManager.MATCH_FINISHED else "%d × %d" % [int(match_data.score_a), int(match_data.score_b)]
			match_box.add_child(_label(match_status, 11, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var bracket_blueprint: Array[Dictionary] = [
		{"id":"round_of_16", "matches":8},
		{"id":"quarterfinal", "matches":4},
		{"id":"semifinal", "matches":2},
		{"id":"final", "matches":1},
	]
	for future_round in bracket_blueprint:
		if visible_round_ids.has(String(future_round.id)):
			continue
		var future_panel := _panel()
		future_panel.custom_minimum_size = Vector2(300, 0)
		bracket.add_child(future_panel)
		var future_box := VBoxContainer.new()
		future_box.add_theme_constant_override("separation", 13)
		future_panel.add_child(future_box)
		future_box.add_child(_label(TournamentManager.stage_label(String(future_round.id)), 20, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		for _future_match_index in range(int(future_round.matches)):
			var future_match_panel := _panel()
			future_match_panel.custom_minimum_size.y = 88
			future_box.add_child(future_match_panel)
			var future_match_box := VBoxContainer.new()
			future_match_box.alignment = BoxContainer.ALIGNMENT_CENTER
			future_match_panel.add_child(future_match_box)
			future_match_box.add_child(_label("A DEFINIR", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			future_match_box.add_child(_label("Vencedores da fase anterior", 10, Color("#737389"), HORIZONTAL_ALIGNMENT_CENTER))
	if String(TournamentManager.state.status) == "completed":
		root_box.add_child(_button("VER RESULTADO", show_tournament_hub, true))

func show_tournament_eliminated() -> void:
	var root_box := _tournament_screen_root("RESULTADO DO TORNEIO", show_main_menu)
	var campaign := TournamentManager.player_campaign()
	root_box.add_child(_label("VOCÊ FOI ELIMINADO", 35, Color("#ff7b82"), HORIZONTAL_ALIGNMENT_CENTER))
	var eliminated_stage := String(campaign.eliminated_stage)
	var detail := "%s  •  %s" % [String(TournamentManager.state.mode_label), TournamentManager.stage_label(eliminated_stage)]
	if eliminated_stage == "groups":
		detail += "  •  %dº NO GRUPO" % int(campaign.group_position)
	root_box.add_child(_label(detail, 16, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var champion := TournamentManager.participant(String(TournamentManager.state.champion_id))
	var champion_panel := _panel()
	root_box.add_child(champion_panel)
	var champion_box := VBoxContainer.new()
	champion_box.add_theme_constant_override("separation", 8)
	champion_panel.add_child(champion_box)
	champion_box.add_child(_label("CAMPEÃO DO TORNEIO", 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	_add_tournament_identity(champion_box, String(champion.get("id", "")), COLOR_GOLD)
	champion_box.add_child(_label("Sua campanha: %d partidas  •  %d vitórias  •  %d derrotas" % [int(campaign.played), int(campaign.wins), int(campaign.losses)], 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	_add_tournament_campaign_results(root_box)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	root_box.add_child(actions)
	actions.add_child(_button("VER CHAVE", show_tournament_bracket, true))
	actions.add_child(_button("NOVO TORNEIO", _start_new_tournament, false))
	actions.add_child(_button("MENU PRINCIPAL", show_main_menu, false))

func show_tournament_champion() -> void:
	var root_box := _tournament_screen_root("CAMPEÃO", show_main_menu)
	var trophy_panel := _panel()
	trophy_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(trophy_panel)
	var trophy_box := VBoxContainer.new()
	trophy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	trophy_box.add_theme_constant_override("separation", 8)
	trophy_panel.add_child(trophy_box)
	trophy_box.add_child(_label("🏆", 72, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	trophy_box.add_child(_label("CAMPEÃO DO TORNEIO", 38, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	trophy_box.add_child(_label("VOCÊ  •  %s" % String(TournamentManager.state.mode_label), 23, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var campaign := TournamentManager.player_campaign()
	trophy_box.add_child(_label("%d partidas  •  %d vitórias  •  %d derrotas" % [int(campaign.played), int(campaign.wins), int(campaign.losses)], 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var defeated_names: Array[String] = []
	var defeated_ids: Array = campaign.opponents_defeated
	for opponent_value: Variant in defeated_ids:
		var opponent := TournamentManager.participant(String(opponent_value))
		defeated_names.append(String(opponent.get("name", opponent_value)))
	if not defeated_names.is_empty():
		var path_label := _label("TRAJETÓRIA  •  %s" % "  →  ".join(defeated_names), 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		path_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		trophy_box.add_child(path_label)
	_animate_tournament_highlight.call_deferred(trophy_panel)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	root_box.add_child(actions)
	actions.add_child(_button("VER CHAVE", show_tournament_bracket, true))
	actions.add_child(_button("NOVO TORNEIO", _start_new_tournament, false))
	actions.add_child(_button("MENU PRINCIPAL", show_main_menu, false))

func _tournament_screen_root(title_text: String, back_action: Callable) -> VBoxContainer:
	screen = &"tournament"
	_clear_screen()
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 13)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root_box.add_child(top)
	top.add_child(_button("‹  VOLTAR", back_action, false, 145))
	var heading := _label(title_text, 25 if _is_compact_layout() else 29, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	return root_box

func _add_tournament_next_match(parent: VBoxContainer) -> void:
	var match_data := TournamentManager.current_human_match()
	if match_data.is_empty():
		return
	var opponent := TournamentManager.opponent_for_match(match_data)
	var panel := _panel()
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(_label("PRÓXIMA PARTIDA  •  %s" % TournamentManager.stage_label(String(match_data.stage)), 14, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var versus := HBoxContainer.new()
	versus.alignment = BoxContainer.ALIGNMENT_CENTER
	versus.add_theme_constant_override("separation", 16)
	box.add_child(versus)
	versus.add_child(_label("VOCÊ", 21, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	versus.add_child(_label("×", 24, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	versus.add_child(_label(String(opponent.get("name", "RIVAL")).to_upper(), 21, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("JOGAR", Callable(self, "_start_tournament_match").bind(String(match_data.match_id)), true))

func _add_tournament_identity(parent: VBoxContainer, participant_id: String, name_color: Color) -> void:
	var participant_data := TournamentManager.participant(participant_id)
	if participant_data.is_empty():
		return
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 62
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	if bool(participant_data.get("is_human", false)):
		var player_icon := TextureRect.new()
		player_icon.texture = ICON
		player_icon.custom_minimum_size = Vector2(54, 54)
		player_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		player_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(player_icon)
	else:
		row.add_child(_portrait(int(participant_data.get("portrait", 0)), Vector2(54, 54)))
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(identity)
	identity.add_child(_label(String(participant_data.name), 18, name_color))
	var subtitle := "JOGADOR HUMANO" if bool(participant_data.is_human) else "%s  •  IA %s" % [String(participant_data.personality).to_upper(), String(participant_data.difficulty).to_upper()]
	identity.add_child(_label(subtitle, 11, COLOR_MUTED))

func _add_tournament_bracket_row(parent: VBoxContainer, participant_id: String, match_data: Dictionary) -> void:
	var participant_data := TournamentManager.participant(participant_id)
	var finished := String(match_data.status) == TournamentManager.MATCH_FINISHED
	var won := finished and String(match_data.winner_id) == participant_id
	var row_color := COLOR_GOLD if won else (Color("#737389") if finished else (COLOR_CYAN if participant_id == TournamentManager.HUMAN_ID else COLOR_TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	parent.add_child(row)
	if bool(participant_data.get("is_human", false)):
		var player_icon := TextureRect.new()
		player_icon.texture = ICON
		player_icon.custom_minimum_size = Vector2(32, 32)
		player_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		player_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(player_icon)
	else:
		row.add_child(_portrait(int(participant_data.get("portrait", 0)), Vector2(32, 32)))
	var name_label := _label(String(participant_data.get("name", "A DEFINIR")), 14, row_color)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	if won:
		row.add_child(_label("VENCEU", 10, COLOR_GOLD))

func _add_tournament_campaign_results(parent: VBoxContainer) -> void:
	var results := TournamentManager.human_matches().filter(func(match_data: Dictionary) -> bool: return String(match_data.status) == TournamentManager.MATCH_FINISHED)
	if results.is_empty():
		return
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 125
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	list.add_child(_label("RESULTADOS DA CAMPANHA", 13, COLOR_CYAN))
	for match_data: Dictionary in results:
		var opponent := TournamentManager.opponent_for_match(match_data)
		var won := String(match_data.winner_id) == TournamentManager.HUMAN_ID
		list.add_child(_label("%s  •  %s  •  %d × %d  •  %s" % [TournamentManager.stage_label(String(match_data.stage)), String(opponent.get("name", "RIVAL")), int(match_data.score_a) if String(match_data.player_a) == TournamentManager.HUMAN_ID else int(match_data.score_b), int(match_data.score_b) if String(match_data.player_a) == TournamentManager.HUMAN_ID else int(match_data.score_a), "VITÓRIA" if won else "DERROTA"], 12, COLOR_GOLD if won else COLOR_MUTED))

func _start_tournament_match(match_id: String) -> void:
	var match_data := TournamentManager.match_by_id(match_id)
	if match_data.is_empty() or not TournamentManager.begin_human_match(match_id):
		return
	var opponent := TournamentManager.opponent_for_match(match_data)
	current_npc = GameContent.npc(String(opponent.get("npc_id", opponent.get("id", "n00"))))
	current_region = GameContent.region(String(opponent.get("region_id", "velvet")))
	current_mode = StringName(TournamentManager.state.mode)
	story_match_active = false
	tournament_match_active = true
	_selected_difficulty_active = false
	show_match()

func _finish_tournament_match(player_won: bool, pocketed_count: int) -> void:
	var finished_match := TournamentManager.current_human_match().duplicate(true)
	if finished_match.is_empty():
		tournament_match_active = false
		return
	var human_score := 1 if player_won else 0
	var opponent_score := 0 if player_won else 1
	if current_mode == &"mode_61" and game != null:
		var point_result: Dictionary = game.get_point_race_result()
		var scores: Array = point_result.get("scores", [human_score, opponent_score])
		human_score = int(scores[0])
		opponent_score = int(scores[1])
	var xp_result: Dictionary = {}
	if not _tournament_automated_test:
		var progression_context := _match_progression_context(player_won, pocketed_count)
		progression_context["activity_id"] = "tournament_match"
		progression_context["stage"] = String(finished_match.get("stage", "groups"))
		progression_context["champion"] = player_won and String(finished_match.get("stage", "")) == "final"
		SaveService.record_match(player_won, pocketed_count, 0, false)
		xp_result = ProgressionManager.award_activity("tournament_match", progression_context, "tournament:%s" % String(finished_match.get("match_id", "")), false)
	TournamentManager.record_human_result(player_won, human_score, opponent_score)
	tournament_match_active = false
	var dialog := _modal_panel(Vector2(610, 620))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 13)
	scroll.add_child(box)
	box.add_child(_label("VITÓRIA" if player_won else "DERROTA", 38, COLOR_GOLD if player_won else Color("#ff7b82"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(TournamentManager.stage_label(String(finished_match.stage)), 15, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("PLACAR  •  %d × %d" % [human_score, opponent_score], 21, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var continuation := "Você segue vivo na competição." if player_won else ("A classificação ainda depende das partidas restantes." if String(finished_match.stage) == "groups" else "Sua campanha terminou, mas o torneio continuou até definir o campeão.")
	var continuation_label := _label(continuation, 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	continuation_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(continuation_label)
	_append_progression_result(box, xp_result)
	box.add_child(_button("CONTINUAR TORNEIO", _continue_tournament_after_match, true))
	box.add_child(_button("MENU PRINCIPAL", _return_to_menu, false))

func _continue_tournament_after_match() -> void:
	_close_modal()
	show_tournament_hub()

func _confirm_delete_tournament() -> void:
	var dialog := _modal_panel(Vector2(470, 290))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	box.add_child(_label("EXCLUIR TORNEIO?", 26, Color("#ff7b82"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Todo o progresso desta competição será removido. Seu progresso geral permanece intacto.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("EXCLUIR", _delete_tournament_from_ui, false))
	box.add_child(_button("CANCELAR", _close_modal, true))

func _delete_tournament_from_ui() -> void:
	_close_modal()
	TournamentManager.delete_tournament()
	show_tournament_mode_selection()

func _start_new_tournament() -> void:
	TournamentManager.delete_tournament()
	show_tournament_mode_selection()

func _animate_tournament_highlight(control: Control) -> void:
	if not is_instance_valid(control):
		return
	control.modulate = Color(1, 1, 1, 0.35)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate", Color.WHITE, 0.48)

func _start_region_match(region_data: Dictionary, practice: bool) -> void:
	if not _is_story_region_unlocked(region_data):
		return
	var entry := 0 if practice else int(region_data.entry)
	if entry > 0 and not SaveService.spend_coins(entry):
		show_not_enough_coins()
		return
	current_region = region_data
	current_npc = GameContent.npcs_for_region(String(region_data.id))[0] if practice else _pick_random_npc(region_data)
	SaveService.data.selected_region = String(region_data.id)
	SaveService.save_now()
	story_match_active = false
	current_mode = &"practice" if practice else &"quick_match"
	_selected_difficulty_active = not practice
	show_match()

func _start_npc_match(region_data: Dictionary, npc_data: Dictionary) -> void:
	if not _is_story_region_unlocked(region_data):
		return
	if not _editor_story_unlock_all and not GameContent.is_npc_unlocked(npc_data, SaveService.data.defeated_npcs):
		return
	if not _editor_story_unlock_all and int(region_data.entry) > 0 and not SaveService.spend_coins(int(region_data.entry)):
		show_not_enough_coins()
		return
	current_region = region_data
	current_npc = npc_data.duplicate(true)
	story_match_active = true
	current_mode = StoryContent.random_story_mode()
	current_npc.match_mode = current_mode
	current_npc.mode_label = StoryContent.mode_label(current_mode)
	_selected_difficulty_active = false
	if not _editor_story_unlock_all:
		SaveService.data.selected_region = String(region_data.id)
		SaveService.save_now()
	show_match()

func show_story_entry() -> void:
	screen = &"story_entry"
	_clear_screen()
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 14)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var back := _button("‹  MENU", show_main_menu, false, 130)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back)
	var heading := _label("HISTÓRIA • A ÚLTIMA TACADA", 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	var introduction := _label("Continue a investigação atual ou carregue outro save. Moedas, tacos e ajustes continuam compartilhados; cada slot guarda sua própria história.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	introduction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(introduction)

	var summaries := SaveService.story_slot_summaries()
	var active_index := SaveService.active_story_slot_index()
	var active_summary: Dictionary = summaries[active_index]
	var active_region := GameContent.region(String(active_summary.region_id))
	var continue_text := "CONTINUAR HISTÓRIA  →\nSLOT %d • %s • %d/60 VITÓRIAS" % [active_index + 1, String(active_region.name).to_upper(), int(active_summary.defeated)]
	if not String(active_summary.ending).is_empty():
		continue_text = "REVER A ÚLTIMA TACADA  →\nSLOT %d • CAMPANHA CONCLUÍDA" % (active_index + 1)
	var continue_button := _button(continue_text, _continue_active_story_slot, true)
	continue_button.custom_minimum_size.y = 86
	root_box.add_child(continue_button)
	root_box.add_child(_label("CARREGAR SAVE", 22, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.call(&"set_scrollbars_hidden", false)
	root_box.add_child(scroll)
	var slots_grid := GridContainer.new()
	slots_grid.columns = _responsive_menu_columns()
	slots_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots_grid.add_theme_constant_override("h_separation", 14)
	slots_grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(slots_grid)
	for summary_value in summaries:
		var summary: Dictionary = summary_value
		var card := _panel()
		card.custom_minimum_size.y = 250
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slots_grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 10)
		card.add_child(box)
		box.add_child(_label("SLOT %d%s" % [int(summary.index) + 1, " • ATIVO" if bool(summary.active) else ""], 22, COLOR_CYAN if bool(summary.active) else COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		if bool(summary.occupied):
			var region_data := GameContent.region(String(summary.region_id))
			box.add_child(_label(String(region_data.name).to_upper(), 16, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(_label("%d/60 VITÓRIAS • CAPÍTULO %d/6" % [int(summary.defeated), maxi(1, int(summary.chapter))], 15, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			var ending_id := String(summary.ending)
			var state_text := "INVESTIGAÇÃO EM ANDAMENTO" if ending_id.is_empty() else "FINAL • %s" % String(STORY_STATE.ending_definition(ending_id).get("title", ending_id)).to_upper()
			box.add_child(_label(state_text, 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(_button("CONTINUAR ESTE SAVE" if bool(summary.active) else "CARREGAR SAVE", Callable(self, "_load_story_slot").bind(int(summary.index)), bool(summary.active)))
		else:
			box.add_child(_label("ESPAÇO VAZIO", 17, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(_label("Comece uma nova investigação sem apagar os outros slots.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(_button("INICIAR NOVO SAVE", Callable(self, "_create_story_slot").bind(int(summary.index)), true))

func _continue_active_story_slot() -> void:
	if not String(SaveService.story_state().get("ending", "")).is_empty():
		show_story_ending()
		return
	show_regions()

func _load_story_slot(index: int) -> void:
	if SaveService.load_story_slot(index):
		current_region = GameContent.region(String(SaveService.data.selected_region))
		current_npc = GameContent.npcs_for_region(String(current_region.id))[0]
		_continue_active_story_slot()

func _create_story_slot(index: int) -> void:
	if SaveService.create_story_slot(index):
		current_region = GameContent.REGIONS[0]
		current_npc = GameContent.npcs_for_region(String(current_region.id))[0]
		show_regions()

func show_regions() -> void:
	await LoadingManager.preload_resources(NPC_RESOURCE_PATHS, &"story")
	screen = &"regions"
	_clear_screen()
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 14)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var story_back := _button("‹  SAVES", show_story_entry, false, 130)
	story_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(story_back)
	var heading := _label("HISTÓRIA • A ÚLTIMA TACADA", 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	var story_state := SaveService.story_state()
	root_box.add_child(_label("INVESTIGAÇÃO  •  %d/60 PISTAS  •  CAPÍTULO %d/6" % [story_state.clues_found.size(), maxi(1, int(story_state.chapter))], 13, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.call(&"set_scrollbars_hidden", false)
	root_box.add_child(scroll)
	var cards := GridContainer.new()
	cards.columns = _responsive_menu_columns()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("h_separation", 14)
	cards.add_theme_constant_override("v_separation", 14)
	scroll.add_child(cards)
	for region_data in GameContent.REGIONS:
		var unlocked := _is_story_region_unlocked(region_data)
		var progress := GameContent.region_progress(region_data, SaveService.data.defeated_npcs)
		var card := _panel()
		card.custom_minimum_size.y = 520
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 7)
		card.add_child(box)
		box.add_child(_portrait(int(region_data.portrait), Vector2(225, 190)))
		box.add_child(_label(String(region_data.name).to_upper(), 20, Color(String(region_data.accent)), HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(region_data.room), 16, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label("10 RIVAIS • %d/10 VENCIDOS" % progress, 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(region_data.difficulty_label), 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var quote_text := String(region_data.story) if unlocked else "Complete o capítulo anterior para revelar este trecho da investigação."
		var quote := _label(quote_text, 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quote.custom_minimum_size.y = 125
		box.add_child(quote)
		if unlocked:
			var access_text := "SESSÃO DE TESTE • SEM SALVAR" if _editor_story_unlock_all else "SEM TAXA DE ENTRADA • BÔNUS FINAL %d" % int(region_data.completion_bonus)
			box.add_child(_label(access_text, 14, COLOR_CYAN if _editor_story_unlock_all else COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(_button("ENTRAR NO CAPÍTULO", Callable(self, "show_region_story").bind(region_data), true))
		else:
			var previous_region: Dictionary = GameContent.REGIONS[maxi(GameContent.region_index(region_data) - 1, 0)]
			box.add_child(_label("CONCLUA OS 10 RIVAIS DE %s" % String(previous_region.name).to_upper(), 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			var locked_button := _button("CAPÍTULO BLOQUEADO", func() -> void: return)
			locked_button.disabled = true
			box.add_child(locked_button)

func show_region_story(region_data: Dictionary) -> void:
	if not _is_story_region_unlocked(region_data):
		show_regions()
		return
	screen = &"story"
	current_region = region_data
	if not _editor_story_unlock_all:
		SaveService.data.selected_region = String(region_data.id)
		SaveService.save_now()
	_clear_screen()
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 12)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	top.add_child(_button("‹  REGIÕES", show_regions, false, 150))
	var heading := _label("%s • %s" % [String(region_data.name).to_upper(), String(region_data.story_title)], 26, Color(String(region_data.accent)), HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	var story := _label(String(region_data.story), 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size.y = 80
	root_box.add_child(story)
	var progress_text := "SESSÃO ADMINISTRATIVA • TODOS OS RIVAIS DISPONÍVEIS • PROGRESSO NÃO SERÁ SALVO" if _editor_story_unlock_all else "PROGRESSO DO DISTRITO  •  %d/10 RIVAIS VENCIDOS  •  VENÇA TODOS PARA AVANÇAR" % GameContent.region_progress(region_data, SaveService.data.defeated_npcs)
	root_box.add_child(_label(progress_text, 13, COLOR_CYAN if _editor_story_unlock_all else COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.call(&"set_scrollbars_hidden", false)
	root_box.add_child(scroll)
	var roster := GridContainer.new()
	roster.columns = _responsive_menu_columns()
	roster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster.add_theme_constant_override("h_separation", 12)
	roster.add_theme_constant_override("v_separation", 12)
	scroll.add_child(roster)
	var region_npcs := GameContent.npcs_for_region(String(region_data.id))
	for npc_data in region_npcs:
		var previous_defeated: bool = _editor_story_unlock_all or GameContent.is_npc_unlocked(npc_data, SaveService.data.defeated_npcs)
		var defeated: bool = SaveService.data.defeated_npcs.has(String(npc_data.id))
		var card := _panel()
		card.custom_minimum_size.y = 460
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		roster.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 7)
		card.add_child(box)
		box.add_child(_portrait(int(npc_data.portrait), Vector2(190, 165)))
		box.add_child(_label("RIVAL %d • MODALIDADE SORTEADA AO JOGAR" % int(npc_data.rank), 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(npc_data.match_context), 10, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(npc_data.name), 20, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(npc_data.role).to_upper(), 11, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var dialogue := _label("“%s”" % String(npc_data.intro), 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dialogue.custom_minimum_size.y = 95
		box.add_child(dialogue)
		var displayed_reward := EconomyBalance.rematch_reward(int(npc_data.reward)) if defeated else int(npc_data.reward)
		box.add_child(_label("Prêmio %d moedas%s" % [displayed_reward, " • revanche" if defeated else ""], 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		if defeated:
			box.add_child(_button("REVANCHE", Callable(self, "_show_npc_dialogue").bind(region_data, npc_data), false))
		elif previous_defeated:
			box.add_child(_button("OUVIR E ENFRENTAR", Callable(self, "_show_npc_dialogue").bind(region_data, npc_data), true))
		else:
			var locked := _button("VENÇA O RIVAL ANTERIOR", func() -> void: return)
			locked.disabled = true
			box.add_child(locked)

func _show_npc_dialogue(region_data: Dictionary, npc_data: Dictionary) -> void:
	if modal != null:
		return
	_dialogue_region = region_data
	_dialogue_npc = npc_data
	_dialogue_lines = StoryContent.conversation_for(npc_data, SaveService.story_state())
	_dialogue_index = 0
	var dialog_panel := _modal_panel(Vector2(920, 500))
	var dialogue_scroll: ScrollContainer = TouchScrollContainerScene.new()
	dialogue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialogue_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	dialogue_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_scroll.call(&"set_scrollbars_hidden", false)
	dialog_panel.add_child(dialogue_scroll)
	var stack_dialogue := get_viewport_rect().size.x < 720.0
	var layout: BoxContainer
	if stack_dialogue:
		layout = VBoxContainer.new()
	else:
		layout = HBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 26)
	dialogue_scroll.add_child(layout)
	var identity := VBoxContainer.new()
	identity.custom_minimum_size.x = 0 if stack_dialogue else 245
	identity.add_theme_constant_override("separation", 9)
	layout.add_child(identity)
	_dialogue_portrait = _portrait(int(npc_data.portrait), Vector2(170, 155) if stack_dialogue else Vector2(225, 280))
	identity.add_child(_dialogue_portrait)
	identity.add_child(_label(String(npc_data.name), 26, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	identity.add_child(_label(String(npc_data.role).to_upper(), 12, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var dialogue_reward := EconomyBalance.rematch_reward(int(npc_data.reward)) if SaveService.data.defeated_npcs.has(String(npc_data.id)) else int(npc_data.reward)
	identity.add_child(_label("RIVAL %d • PRÊMIO %d" % [int(npc_data.rank), dialogue_reward], 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var conversation := VBoxContainer.new()
	conversation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conversation.add_theme_constant_override("separation", 14)
	layout.add_child(conversation)
	conversation.add_child(_label("CAPÍTULO  •  %s" % String(region_data.story_title), 14, Color(String(region_data.accent))))
	conversation.add_child(_label("CONVERSA PRÉ-PARTIDA  •  %s" % String(region_data.room).to_upper(), 24, COLOR_TEXT))
	var bubble := PanelContainer.new()
	bubble.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bubble_style := StyleBoxFlat.new()
	bubble_style.bg_color = Color(COLOR_PANEL_LIGHT, 0.84)
	bubble_style.border_color = Color(String(region_data.accent), 0.58)
	bubble_style.set_border_width_all(1)
	bubble_style.set_corner_radius_all(18)
	bubble_style.content_margin_left = 24
	bubble_style.content_margin_right = 24
	bubble_style.content_margin_top = 22
	bubble_style.content_margin_bottom = 22
	bubble.add_theme_stylebox_override("panel", bubble_style)
	conversation.add_child(bubble)
	var speech_box := VBoxContainer.new()
	speech_box.add_theme_constant_override("separation", 13)
	bubble.add_child(speech_box)
	_dialogue_speaker_label = _label("", 14, COLOR_GOLD)
	speech_box.add_child(_dialogue_speaker_label)
	_dialogue_body_label = _label("", 20, COLOR_TEXT)
	_dialogue_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	speech_box.add_child(_dialogue_body_label)
	_dialogue_progress_label = _label("", 16, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	speech_box.add_child(_dialogue_progress_label)
	var actions: Container
	if stack_dialogue:
		actions = VBoxContainer.new()
	else:
		actions = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	conversation.add_child(actions)
	actions.add_child(_button("AGORA NÃO", _close_modal, false))
	actions.add_child(_button("PULAR DIÁLOGO", _skip_npc_dialogue, false, 170))
	_dialogue_next_button = _button("CONTINUAR  ›", _advance_npc_dialogue, true, 220)
	actions.add_child(_dialogue_next_button)
	_render_npc_dialogue_page()

func _render_npc_dialogue_page() -> void:
	var line: Dictionary = _dialogue_lines[_dialogue_index]
	var is_player := String(line.speaker) == "VOCÊ"
	_dialogue_speaker_label.text = "VOCÊ" if is_player else String(_dialogue_npc.name).to_upper()
	_dialogue_speaker_label.modulate = COLOR_CYAN if is_player else COLOR_GOLD
	_dialogue_body_label.text = "“%s”" % String(line.text)
	_dialogue_body_label.visible_characters = 0
	_dialogue_portrait.modulate = Color(0.58, 0.66, 0.82, 0.72) if is_player else Color.WHITE
	var dots := ""
	for index in range(_dialogue_lines.size()):
		dots += "●  " if index == _dialogue_index else ("•  " if index < _dialogue_index else "○  ")
	_dialogue_progress_label.text = dots.strip_edges()
	var next_action_text := "ACEITAR DESAFIO" if _dialogue_index == _dialogue_lines.size() - 1 else "CONTINUAR  ›"
	_dialogue_next_button.text = APP_ICON_LIBRARY.clean_button_label(next_action_text)
	_dialogue_next_button.icon = APP_ICON_LIBRARY.texture(APP_ICON_LIBRARY.icon_id_for_text(next_action_text))
	if _dialogue_tween != null and _dialogue_tween.is_valid():
		_dialogue_tween.kill()
	_dialogue_tween = create_tween()
	_dialogue_tween.tween_property(_dialogue_body_label, "visible_characters", _dialogue_body_label.text.length(), clampf(_dialogue_body_label.text.length() * 0.018, 0.45, 1.5))

func _advance_npc_dialogue() -> void:
	if _dialogue_body_label.visible_characters >= 0 and _dialogue_body_label.visible_characters < _dialogue_body_label.text.length():
		_dialogue_body_label.visible_characters = -1
		if _dialogue_tween != null and _dialogue_tween.is_valid():
			_dialogue_tween.kill()
		return
	_dialogue_index += 1
	if _dialogue_index >= _dialogue_lines.size():
		var region_data := _dialogue_region
		var npc_data := _dialogue_npc
		_finish_npc_dialogue(region_data, npc_data)
		return
	_render_npc_dialogue_page()

func _skip_npc_dialogue() -> void:
	var region_data := _dialogue_region
	var npc_data := _dialogue_npc
	_finish_npc_dialogue(region_data, npc_data)

func _finish_npc_dialogue(region_data: Dictionary, npc_data: Dictionary) -> void:
	_close_modal()
	var choice: Dictionary = npc_data.get("choice", {})
	var choice_already_made: bool = not STORY_STATE.choice_for(SaveService.story_state(), String(npc_data.id)).is_empty()
	if not _editor_story_unlock_all and not choice.is_empty() and not choice_already_made:
		_show_story_choice(region_data, npc_data, choice)
		return
	_start_npc_match(region_data, npc_data)

func _show_story_choice(region_data: Dictionary, npc_data: Dictionary, choice: Dictionary) -> void:
	var viewport_size := get_viewport_rect().size
	var choice_size := Vector2(
		minf(760.0, maxf(320.0, viewport_size.x - 40.0)),
		minf(540.0, maxf(300.0, viewport_size.y - 32.0))
	)
	var choice_panel := _modal_panel(choice_size)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	choice_panel.add_child(box)
	box.add_child(_label("ESCOLHA", 14, Color(String(region_data.accent)), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(String(choice.get("prompt", "O que você decide?")), 25, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var warning := _label("A consequência pode aparecer muito depois. Nenhuma opção é marcada como certa ou errada.", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(warning)
	var options_scroll: ScrollContainer = TouchScrollContainerScene.new()
	options_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	options_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	options_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(options_scroll)
	var options_box := GridContainer.new()
	options_box.columns = 2 if _responsive_menu_columns() == 2 else 3
	options_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_theme_constant_override("h_separation", 9)
	options_box.add_theme_constant_override("v_separation", 9)
	options_scroll.add_child(options_box)
	for option_value in choice.get("options", []):
		var option: Dictionary = option_value
		var option_button := _button(String(option.get("text", "Decidir")), Callable(self, "_select_story_choice").bind(region_data, npc_data, option), false)
		option_button.custom_minimum_size.y = 58
		option_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		options_box.add_child(option_button)
	box.add_child(_button("VOLTAR À CONVERSA", func() -> void: _close_modal(); _show_npc_dialogue(region_data, npc_data), false))

func _select_story_choice(region_data: Dictionary, npc_data: Dictionary, option: Dictionary) -> void:
	if not SaveService.apply_story_choice(String(npc_data.id), option):
		return
	_close_modal()
	_start_npc_match(region_data, npc_data)

func show_shop(focus_id: String = "", category: String = "featured") -> void:
	await LoadingManager.preload_resources(SHOP_RESOURCE_PATHS, &"shop")
	screen = &"shop"
	_clear_screen()
	var shop: VBoxContainer = PREMIUM_SHOP_SCREEN.new()
	safe_root.add_child(shop)
	shop.build(self, focus_id, category)

func _show_legacy_shop(focus_id: String = "") -> void:
	await LoadingManager.preload_resources(SHOP_RESOURCE_PATHS, &"shop")
	screen = &"shop"
	_clear_screen()
	var focus := GameContent.cue(focus_id if not focus_id.is_empty() else String(SaveService.data.selected_cue))
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var shop_back := _button("‹  VOLTAR", show_main_menu, false, 130)
	shop_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(shop_back)
	var heading := _label("EQUIPAMENTOS • TACOS", 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	root_box.add_child(_workshop_tabs(&"cues"))
	var content := HBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	root_box.add_child(content)
	var catalog: ScrollContainer = TouchScrollContainerScene.new()
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	catalog.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	catalog.follow_focus = true
	content.add_child(catalog)
	var cue_grid := GridContainer.new()
	cue_grid.columns = _responsive_menu_columns()
	cue_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cue_grid.add_theme_constant_override("h_separation", 12)
	cue_grid.add_theme_constant_override("v_separation", 12)
	catalog.add_child(cue_grid)
	for cue_data in GameContent.cues():
		var owned: bool = SaveService.data.unlocked_cues.has(String(cue_data.id))
		var selected: bool = String(SaveService.data.selected_cue) == String(cue_data.id)
		var card := _panel()
		card.custom_minimum_size = Vector2(178, 278)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cue_grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 5)
		card.add_child(box)
		box.add_child(_cue_preview(cue_data, Vector2(145, 78)))
		box.add_child(_label(String(cue_data.name), 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(cue_data.rarity), 11, Color(String(cue_data.accent)), HORIZONTAL_ALIGNMENT_CENTER))
		if selected:
			box.add_child(_label("EQUIPADO", 12, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		elif owned:
			box.add_child(_label("ADQUIRIDO", 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		else:
			box.add_child(_label("%d MOEDAS" % int(cue_data.price), 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_button("VER ATRIBUTOS", Callable(self, "show_shop").bind(String(cue_data.id)), String(cue_data.id) == String(focus.id), 135))
		if owned and not selected:
			box.add_child(_button("EQUIPAR TACO", Callable(self, "_equip_cue").bind(String(cue_data.id)), true, 135))
		elif selected:
			var using_button := _button("EM USO", func() -> void: return, true, 135)
			using_button.disabled = true
			box.add_child(using_button)

	var detail_scroll: ScrollContainer = TouchScrollContainerScene.new()
	detail_scroll.custom_minimum_size.x = 330
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(detail_scroll)
	var detail := _panel()
	detail.custom_minimum_size.x = 310
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(detail)
	var detail_box := VBoxContainer.new()
	detail_box.add_theme_constant_override("separation", 9)
	detail.add_child(detail_box)
	detail_box.add_child(_cue_preview(focus, Vector2(285, 170)))
	detail_box.add_child(_label(String(focus.name), 26, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	detail_box.add_child(_label(String(focus.rarity), 13, Color(String(focus.accent)), HORIZONTAL_ALIGNMENT_CENTER))
	detail_box.add_child(_label("COLEÇÃO  %d / %d" % [SaveService.data.unlocked_cues.size(), GameContent.cues().size()], 12, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var description := _label(String(focus.description), 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y = 78
	detail_box.add_child(description)
	detail_box.add_child(_attribute_row("FORÇA", float(focus.power)))
	detail_box.add_child(_attribute_row("MIRA", float(focus.aim)))
	detail_box.add_child(_attribute_row("EFEITO", float(focus.spin)))
	detail_box.add_child(_attribute_row("CONTROLE", float(focus.control)))
	var focus_owned: bool = SaveService.data.unlocked_cues.has(String(focus.id))
	var focus_selected: bool = String(SaveService.data.selected_cue) == String(focus.id)
	if focus_selected:
		var equipped := _button("TACO EQUIPADO", func() -> void: return, true)
		equipped.disabled = true
		detail_box.add_child(equipped)
	elif focus_owned:
		detail_box.add_child(_button("EQUIPAR AGORA", Callable(self, "_equip_cue").bind(String(focus.id)), true))
	else:
			detail_box.add_child(_button("COMPRAR • %d MOEDAS" % int(focus.price), func() -> void:
				if SaveService.buy_cue(String(focus.id), int(focus.price)):
					show_shop(String(focus.id))
				else:
					show_not_enough_coins()
			, true))

func _confirm_shop_purchase(kind: String, item_id: String, category: String) -> void:
	if modal != null:
		return
	var item_name := "Item"
	var price := 0
	match kind:
		"cue":
			var cue_data := GameContent.cue(item_id)
			item_name = String(cue_data.get("name", item_name))
			price = int(cue_data.get("price", 0))
		"cosmetic":
			var cosmetic_data := CosmeticData.item(item_id)
			item_name = String(cosmetic_data.get("name", item_name))
			price = int(cosmetic_data.get("price", 0))
		"powerup":
			for powerup: Dictionary in GameContent.POWERUPS:
				if String(powerup.get("id", "")) == item_id:
					item_name = String(powerup.get("name", item_name))
					price = int(powerup.get("price", 0))
					break
	var dialog := _modal_panel(Vector2(500, 320))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	box.add_child(_label("CONFIRMAR COMPRA", 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var copy := _label("Comprar %s por %s moedas?" % [item_name, _format_number(price)], 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(copy)
	box.add_child(_label("Saldo atual: %s moedas" % _format_number(int(SaveService.data.get("coins", 0))), 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	actions.add_child(_button("CANCELAR", _close_modal))
	actions.add_child(_button("COMPRAR", Callable(self, "_complete_shop_purchase").bind(kind, item_id, category, price), true))

func _complete_shop_purchase(kind: String, item_id: String, category: String, price: int) -> void:
	_close_modal()
	var purchased := false
	match kind:
		"cue": purchased = SaveService.buy_cue(item_id, price)
		"cosmetic": purchased = bool(CosmeticManager.purchase(item_id).get("ok", false))
		"powerup": purchased = SaveService.buy_powerup(item_id, price)
	if purchased:
		show_shop(item_id, category)
	else:
		show_not_enough_coins()

func _equip_cue(cue_id: String) -> void:
	if SaveService.select_cue(cue_id):
		current_cue = GameContent.cue(cue_id)
		if screen == &"inventory":
			show_inventory("cues", cue_id)
		else:
			show_shop(cue_id, "cues")

func _open_customization() -> void:
	show_customization("table")

func show_customization(category: String = "cue", focus_id: String = "") -> void:
	if category == "cue":
		show_shop(focus_id)
		return
	screen = &"customization"
	_clear_screen()
	CosmeticManager.refresh_unlocks()
	var items := CosmeticData.items_for(category)
	if items.is_empty():
		category = "table"
		items = CosmeticData.items_for(category)
	var focus: Dictionary = items[0]
	if focus_id.is_empty():
		var category_definition: Dictionary = _cosmetic_category(category)
		var slots: Array = category_definition.get("slots", [String(category_definition.get("slot", category))])
		focus_id = String(Dictionary(CosmeticManager.state.get("equipped", {})).get(String(slots[0]), ""))
	for item_data in items:
		if String(item_data.id) == focus_id:
			focus = item_data
			break
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 9)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var customization_back := _button("‹  VOLTAR", show_main_menu, false, 130)
	customization_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(customization_back)
	var heading := _label("EQUIPAMENTOS • VISUAIS", 27, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	root_box.add_child(_workshop_tabs(&"cosmetics"))
	var categories := GridContainer.new()
	categories.columns = _responsive_menu_columns()
	categories.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	categories.add_theme_constant_override("h_separation", 7)
	categories.add_theme_constant_override("v_separation", 7)
	root_box.add_child(categories)
	for category_data in CosmeticData.CATEGORIES:
		var category_id := String(category_data.id)
		categories.add_child(_button(String(category_data.label), Callable(self, "show_customization").bind(category_id, ""), category_id == category, 126))
	if category == "effects":
		root_box.add_child(_cosmetic_effect_settings())
	var viewport_width := get_viewport_rect().size.x
	var content: BoxContainer
	if viewport_width < 900.0:
		content = VBoxContainer.new()
	else:
		content = HBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	root_box.add_child(content)
	var catalog: ScrollContainer = TouchScrollContainerScene.new()
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	catalog.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	catalog.follow_focus = true
	content.add_child(catalog)
	var cosmetic_grid := GridContainer.new()
	cosmetic_grid.columns = _responsive_menu_columns()
	cosmetic_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cosmetic_grid.add_theme_constant_override("h_separation", 10)
	cosmetic_grid.add_theme_constant_override("v_separation", 10)
	catalog.add_child(cosmetic_grid)
	for item_data in items:
		var cosmetic_card := _cosmetic_card(item_data, category, String(focus.id))
		cosmetic_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cosmetic_grid.add_child(cosmetic_card)
	var detail_scroll: ScrollContainer = TouchScrollContainerScene.new()
	detail_scroll.custom_minimum_size = Vector2(310, 250)
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(detail_scroll)
	detail_scroll.add_child(_cosmetic_detail(focus, category))

func _cosmetic_category(category: String) -> Dictionary:
	for definition in CosmeticData.CATEGORIES:
		if String(definition.id) == category:
			return definition
	return CosmeticData.CATEGORIES[0]

func _cosmetic_card(item_data: Dictionary, category: String, focus_id: String) -> PanelContainer:
	var card := _panel()
	card.custom_minimum_size = Vector2(172, 224)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	box.add_child(_label(String(item_data.icon), 34, CosmeticData.rarity_color(String(item_data.rarity)), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(String(item_data.name), 15, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(CosmeticData.rarity_label(String(item_data.rarity)), 11, CosmeticData.rarity_color(String(item_data.rarity)), HORIZONTAL_ALIGNMENT_CENTER))
	var item_id := String(item_data.id)
	if CosmeticManager.is_equipped(item_id):
		box.add_child(_label("EQUIPADO", 11, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	elif CosmeticManager.is_owned(item_id):
		box.add_child(_label("ADQUIRIDO", 11, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	elif not Dictionary(item_data.get("unlock", {})).is_empty():
		box.add_child(_label("CONQUISTA", 11, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		box.add_child(_label("%s MOEDAS" % _format_number(int(item_data.price)), 11, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("VISUALIZAR", Callable(self, "show_customization").bind(category, item_id), item_id == focus_id, 130))
	return card

func _cosmetic_detail(item_data: Dictionary, category: String) -> PanelContainer:
	var detail := _panel()
	detail.custom_minimum_size.x = 300
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	detail.add_child(box)
	var preview: Control = COSMETIC_PREVIEW.new()
	preview.custom_minimum_size = Vector2(278, 150)
	preview.configure(item_data)
	box.add_child(preview)
	box.add_child(_label(String(item_data.name), 23, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(CosmeticData.rarity_label(String(item_data.rarity)), 12, CosmeticData.rarity_color(String(item_data.rarity)), HORIZONTAL_ALIGNMENT_CENTER))
	var description := _label(String(item_data.description), 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y = 48
	box.add_child(description)
	box.add_child(_label("SOMENTE VISUAL • SEM BÔNUS DE FÍSICA", 11, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var set_id := String(item_data.get("set_id", ""))
	if not set_id.is_empty():
		var progress := CosmeticManager.set_progress(set_id)
		box.add_child(_label("%s  %d/%d" % [String(progress.get("name", "CONJUNTO")), int(progress.get("owned", 0)), int(progress.get("total", 0))], 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var item_id := String(item_data.id)
	if CosmeticManager.is_equipped(item_id):
		var equipped := _button("EQUIPADO", func() -> void: return, true)
		equipped.disabled = true
		box.add_child(equipped)
	elif CosmeticManager.is_owned(item_id):
		box.add_child(_button("EQUIPAR", Callable(self, "_equip_cosmetic").bind(item_id, category), true))
	else:
		var requirement: Dictionary = item_data.get("unlock", {})
		if not requirement.is_empty():
			var requirement_label := _label(String(requirement.get("label", "Conquista necessária")), 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
			requirement_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(requirement_label)
		else:
			box.add_child(_button("COMPRAR • %s MOEDAS" % _format_number(int(item_data.price)), Callable(self, "_buy_cosmetic").bind(item_id, category), true))
	return detail

func _buy_cosmetic(item_id: String, category: String) -> void:
	var result := CosmeticManager.purchase(item_id)
	if bool(result.get("ok", false)):
		show_customization(category, item_id)
	else:
		show_not_enough_coins()

func _equip_cosmetic(item_id: String, category: String) -> void:
	if CosmeticManager.equip(item_id):
		if screen == &"inventory":
			show_inventory(category, item_id)
		elif screen == &"shop":
			show_shop(item_id, category)
		else:
			show_customization(category, item_id)

func _cosmetic_effect_settings() -> PanelContainer:
	var panel := _panel()
	var grid := GridContainer.new()
	grid.columns = _responsive_menu_columns()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	panel.add_child(grid)
	var enabled := bool(CosmeticManager.state.get("effects_enabled", true))
	grid.add_child(_button("EFEITOS: %s" % ("ATIVOS" if enabled else "DESLIGADOS"), Callable(self, "_set_cosmetic_effects").bind(not enabled), enabled, 180))
	for quality_data in [["low", "BAIXO"], ["medium", "MÉDIO"], ["high", "ALTO"], ["ultra", "ULTRA"]]:
		var quality_id := String(quality_data[0])
		grid.add_child(_button(String(quality_data[1]), Callable(self, "_set_cosmetic_quality").bind(quality_id), String(CosmeticManager.state.get("quality", "auto")) == quality_id, 104))
	return panel

func _set_cosmetic_effects(enabled: bool) -> void:
	CosmeticManager.set_effects_enabled(enabled)
	show_customization("effects")

func _set_cosmetic_quality(quality_id: String) -> void:
	CosmeticManager.set_quality(quality_id)
	show_customization("effects")

func show_powerup_shop() -> void:
	screen = &"powerup_shop"
	_clear_screen()
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 18)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var powerup_back := _button("‹  MENU", show_main_menu, false, 130)
	powerup_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(powerup_back)
	var heading := _label("EQUIPAMENTOS • POWER-UPS", 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	root_box.add_child(_workshop_tabs(&"powerups"))
	var copy := _label("Compre consumíveis táticos e leve-os para qualquer duelo. Cada unidade é usada uma vez.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(copy)
	var cards_scroll: ScrollContainer = TouchScrollContainerScene.new()
	cards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cards_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	cards_scroll.follow_focus = true
	root_box.add_child(cards_scroll)
	var cards := GridContainer.new()
	cards.columns = _responsive_menu_columns()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("h_separation", 20)
	cards.add_theme_constant_override("v_separation", 20)
	cards_scroll.add_child(cards)
	for powerup in GameContent.POWERUPS:
		var card := _panel()
		card.custom_minimum_size.y = 360
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 14)
		card.add_child(box)
		box.add_child(_label(String(powerup.icon), 66, Color(String(powerup.color)), HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(powerup.name), 22, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		var description := _label(String(powerup.description), 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size.y = 72
		box.add_child(description)
		box.add_child(_label("NO ESTOQUE  %d" % SaveService.powerup_count(String(powerup.id)), 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_button("COMPRAR • %d MOEDAS" % int(powerup.price), Callable(self, "_buy_powerup").bind(String(powerup.id), int(powerup.price)), true, 230))

func _buy_powerup(powerup_id: String, price: int) -> void:
	if SaveService.buy_powerup(powerup_id, price):
		show_powerup_shop()
	else:
		show_not_enough_coins()

func _workshop_tabs(active_tab: StringName) -> GridContainer:
	var tabs := GridContainer.new()
	tabs.columns = _responsive_menu_columns()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override("h_separation", 10)
	tabs.add_theme_constant_override("v_separation", 10)
	var cue_tab := _button("TACOS  •  %d" % GameContent.cues().size(), show_shop, active_tab == &"cues", 210)
	var cosmetic_tab := _button("VISUAIS  •  %d" % (CosmeticData.ITEMS.size() - 1), _open_customization, active_tab == &"cosmetics", 230)
	var powerup_tab := _button("POWER-UPS  •  %d" % GameContent.POWERUPS.size(), show_powerup_shop, active_tab == &"powerups", 210)
	cue_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cosmetic_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	powerup_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(cue_tab)
	tabs.add_child(cosmetic_tab)
	tabs.add_child(powerup_tab)
	return tabs

func show_not_enough_coins() -> void:
	var dialog := _modal_panel(Vector2(430, 250))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	dialog.add_child(box)
	box.add_child(_label("MOEDAS INSUFICIENTES", 24, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Vença rivais ou visite a loja para ganhar moedas.", 16, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("ABRIR LOJA DE MOEDAS", func() -> void: _close_modal(); show_coin_store(), true))
	box.add_child(_button("ENTENDI", _close_modal, true))

func show_match() -> void:
	screen = &"match"
	_clear_screen()
	_progression_match_started_msec = Time.get_ticks_msec()
	_progression_match_event_id = _new_progression_event_id(String(current_mode))
	game = PoolSimulationScene.new()
	game.name = "PoolSimulation"
	var simulation_mode: StringName = current_mode if current_mode in [&"practice", &"eight_ball", &"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade", &"challenge"] else &"eight_ball"
	game.configure_mode(simulation_mode)
	if current_mode == &"challenge":
		game.configure_challenge(challenge_training_config if challenge_training_active else ChallengeModeManager.current_challenge())
	if current_mode == &"lan_versus":
		game.configure_lan(MultiplayerManager.local_player, MultiplayerManager.is_host)
	current_cue = GameContent.cue(String(SaveService.data.selected_cue))
	game.configure_content(current_cue, current_region)
	game.configure_graphics_quality(StringName(SaveService.data.settings.get("graphics", "auto")))
	game.configure_cosmetics(CosmeticManager.match_loadout(), CosmeticManager.effect_quality(StringName(SaveService.data.settings.get("graphics", "auto"))))
	game.configure_ai_quality(&"high")
	var rival_cue := GameContent.cue(String(current_npc.get("cue_id", "cue_01")))
	game.configure_rival(String(current_npc.name), _rival_difficulty_for_match(), current_npc.get("personality", &"strategic"), rival_cue)
	game.status_changed.connect(_on_status_changed)
	game.turn_changed.connect(_on_turn_changed)
	game.turn_clock_changed.connect(_on_turn_clock_changed)
	game.match_finished.connect(_on_match_finished)
	game.motion_changed.connect(_on_motion_changed)
	game.pull_changed.connect(_on_pull_changed)
	game.mode_stats_changed.connect(_on_mode_stats_changed)
	game.point_race_changed.connect(_on_point_race_changed)
	game.group_assigned.connect(_on_group_assigned)
	game.ball_in_hand_changed.connect(_on_ball_in_hand_changed)
	if current_mode == &"lan_versus":
		game.lan_shot_requested.connect(MultiplayerManager.send_shot)
		game.lan_cue_placement_requested.connect(MultiplayerManager.send_cue_placement)
		game.network_cue_pose_requested.connect(MultiplayerManager.send_cue_pose)
		game.network_authoritative_shot_started.connect(MultiplayerManager.send_authoritative_shot_started)
		game.network_state_ready.connect(MultiplayerManager.send_state)
	add_child(game)
	move_child(game, 4)
	var overlay := VBoxContainer.new()
	overlay.clip_contents = true
	overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	overlay.add_theme_constant_override("separation", 8)
	safe_root.add_child(overlay)
	var compact := _is_compact_layout()
	var controls_on_side := get_viewport_rect().size.x >= get_viewport_rect().size.y * 1.45
	_match_controls_on_side = controls_on_side
	_aim_hold_timer = Timer.new()
	_aim_hold_timer.one_shot = true
	_aim_hold_timer.timeout.connect(_on_aim_hold_timeout)
	overlay.add_child(_aim_hold_timer)
	var top := HBoxContainer.new()
	top.clip_contents = true
	top.custom_minimum_size.y = 68 if current_mode == &"mode_61" else (52 if compact else 60)
	top.add_theme_constant_override("separation", 8 if compact else 15)
	overlay.add_child(top)
	var player_profile: Dictionary = SaveService.data.get("player_profile", {})
	var player_avatar_idx: int = int(player_profile.get("avatar", 0))
	var player_portrait := _portrait(player_avatar_idx, Vector2(52, 52))
	var circle_shader := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nvarying vec2 local_pos;\nvoid vertex() {\n\tlocal_pos = VERTEX;\n}\nvoid fragment() {\n\tvec2 center = vec2(26.0, 26.0);\n\tfloat d = length(local_pos - center);\n\tvec4 tex = texture(TEXTURE, UV);\n\ttex.a *= 1.0 - smoothstep(23.0, 24.0, d);\n\tCOLOR = tex;\n}"
	circle_shader.shader = shader
	player_portrait.material = circle_shader
	var player_avatar_container := Control.new()
	player_avatar_container.custom_minimum_size = Vector2(52, 52)
	player_avatar_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	player_avatar_container.visible = not compact
	player_avatar_container.add_child(player_portrait)
	_player_turn_ring = Control.new()
	_player_turn_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player_turn_ring.draw.connect(_draw_avatar_ring.bind(_player_turn_ring, true))
	player_avatar_container.add_child(_player_turn_ring)
	top.add_child(player_avatar_container)
	var player_panel := _panel()
	player_panel.custom_minimum_size.x = 148 if compact else 220
	top.add_child(player_panel)
	var player_stack := VBoxContainer.new()
	player_stack.add_theme_constant_override("separation", 2)
	player_panel.add_child(player_stack)
	var player_box := HBoxContainer.new()
	player_box.add_theme_constant_override("separation", 10)
	player_stack.add_child(player_box)
	turn_label = _label(tr(&"player_you"), 20, COLOR_CYAN)
	player_box.add_child(turn_label)
	group_label = _label(tr(&"group_open"), 16, COLOR_MUTED)
	group_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	group_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	player_box.add_child(group_label)
	var hud_progression: Dictionary = ProgressionManager.snapshot()
	var level_row := HBoxContainer.new()
	level_row.add_theme_constant_override("separation", 6)
	player_stack.add_child(level_row)
	level_hud_label = _label("LV. %d" % int(hud_progression.get("level", 1)), 10, COLOR_GOLD)
	level_row.add_child(level_hud_label)
	level_hud_bar = _xp_progress_bar(int(hud_progression.get("current_xp", 0)), int(hud_progression.get("xp_required", 0)), 6)
	level_row.add_child(level_hud_bar)
	var rival_portrait := _portrait(int(current_npc.portrait), Vector2(52, 52))
	var shader2 := Shader.new()
	shader2.code = "shader_type canvas_item;\nvarying vec2 local_pos;\nvoid vertex() {\n\tlocal_pos = VERTEX;\n}\nvoid fragment() {\n\tvec2 center = vec2(26.0, 26.0);\n\tfloat d = length(local_pos - center);\n\tvec4 tex = texture(TEXTURE, UV);\n\ttex.a *= 1.0 - smoothstep(23.0, 24.0, d);\n\tCOLOR = tex;\n}"
	var circle_shader2 := ShaderMaterial.new()
	circle_shader2.shader = shader2
	rival_portrait.material = circle_shader2
	var rival_avatar_container := Control.new()
	rival_avatar_container.custom_minimum_size = Vector2(52, 52)
	rival_avatar_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rival_avatar_container.visible = not compact
	rival_avatar_container.add_child(rival_portrait)
	_rival_turn_ring = Control.new()
	_rival_turn_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rival_turn_ring.draw.connect(_draw_avatar_ring.bind(_rival_turn_ring, false))
	rival_avatar_container.add_child(_rival_turn_ring)
	var rival_info := VBoxContainer.new()
	rival_info.custom_minimum_size.x = 118 if compact else 170
	var opponent_name := ("CONVIDADO" if MultiplayerManager.is_host else "ANFITRIÃO") if current_mode == &"lan_versus" else String(current_npc.name)
	var opponent_name_label := _label(opponent_name, 17, COLOR_GOLD)
	opponent_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	opponent_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rival_info.add_child(opponent_name_label)
	var active_difficulty_label := _match_difficulty_label(game.ai_difficulty).to_upper()
	var opponent_subtitle := "LIGA • PARTIDA OFICIAL" if career_match_active else ("TORNEIO • %s • IA %s" % [TournamentManager.stage_label(String(TournamentManager.state.get("current_stage", "groups"))), active_difficulty_label] if tournament_match_active else ("MULTIJOGADOR ONLINE" if current_mode == &"lan_versus" else (("%s • %s • IA %s" % [String(current_npc.match_context), String(current_npc.mode_label).to_upper(), active_difficulty_label]) if story_match_active else (("%s • IA %s" % [_current_mode_name(), active_difficulty_label]) if _is_special_mode() else (("PARTIDA RÁPIDA • IA %s" % active_difficulty_label) if _selected_difficulty_active else String(current_region.difficulty_label))))))
	var opponent_subtitle_label := _label(opponent_subtitle, 12, COLOR_MUTED)
	opponent_subtitle_label.visible = not compact
	opponent_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rival_info.add_child(opponent_subtitle_label)
	var match_center := VBoxContainer.new()
	match_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match_center.alignment = BoxContainer.ALIGNMENT_CENTER
	match_center.add_theme_constant_override("separation", 0)
	if compact:
		overlay.add_child(match_center)
	else:
		top.add_child(match_center)
	top.add_child(rival_info)
	top.add_child(rival_avatar_container)
	status_label = _label(tr(&"status_your_turn"), 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	status_label.autowrap_mode = TextServer.AUTOWRAP_OFF if controls_on_side else TextServer.AUTOWRAP_WORD_SMART
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label.visible = current_mode != &"mode_61"
	match_center.add_child(status_label)
	_match_clock_label = _label("", 13, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	_match_clock_label.visible = false
	match_center.add_child(_match_clock_label)
	mode_stats_label = _label(game.get_mode_summary(), 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	mode_stats_label.autowrap_mode = TextServer.AUTOWRAP_OFF if controls_on_side else TextServer.AUTOWRAP_WORD_SMART
	mode_stats_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mode_stats_label.visible = _is_special_mode() and current_mode != &"mode_61"
	match_center.add_child(mode_stats_label)
	if current_mode == &"mode_61":
		player_panel.visible = false
		rival_portrait.visible = false
		rival_info.visible = false
		mode_61_hud = Mode61HUD.new()
		mode_61_hud.configure("JOGADOR", opponent_name.to_upper(), game.point_rules.target_score)
		match_center.add_child(mode_61_hud)
	var clock_snapshot := game.get_turn_clock_snapshot()
	_on_turn_clock_changed(int(clock_snapshot.seconds), int(clock_snapshot.limit), int(clock_snapshot.player))
	var pause_button := _button("Ⅱ", show_pause, false, 68)
	pause_button.custom_minimum_size.y = 66
	pause_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	top.add_child(pause_button)

	var play_row := HBoxContainer.new()
	play_row.clip_contents = true
	play_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	play_row.add_theme_constant_override("separation", 8)
	overlay.add_child(play_row)
	ball_drawer = PocketedBallDrawer.new()
	ball_drawer.custom_minimum_size = Vector2(66 if compact else 80, 160)
	play_row.add_child(ball_drawer)
	game.ball_pocketed.connect(ball_drawer.add_ball)
	game.ball_respotted.connect(ball_drawer.remove_ball)
	_match_power_slot = Control.new()
	_match_power_slot.name = "PowerCueArea"
	_match_power_slot.custom_minimum_size = Vector2(86 if compact else 98, 236)
	_match_power_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_match_power_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_row.add_child(_match_power_slot)
	_match_table_slot = Control.new()
	_match_table_slot.name = "TablePlayArea"
	_match_table_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_match_table_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_match_table_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_row.add_child(_match_table_slot)
	_sync_match_play_area.call_deferred()

	var controls_host: BoxContainer
	if controls_on_side:
		var side_controls := VBoxContainer.new()
		side_controls.name = "MatchControls"
		side_controls.custom_minimum_size.x = 98 if compact else 110
		side_controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
		side_controls.alignment = BoxContainer.ALIGNMENT_CENTER
		side_controls.add_theme_constant_override("separation", 8)
		play_row.add_child(side_controls)
		controls_host = side_controls
		pull_label = _label("ARRASTE PARA MIRAR  •  PUXE O TACO PARA A FORÇA", 12, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER)
		match_center.add_child(pull_label)
	else:
		var bottom_panel := _panel()
		overlay.add_child(bottom_panel)
		var bottom_stack := VBoxContainer.new()
		bottom_panel.add_child(bottom_stack)
		var bottom := HBoxContainer.new()
		bottom.add_theme_constant_override("separation", 8 if compact else 14)
		bottom.alignment = BoxContainer.ALIGNMENT_CENTER
		controls_host = bottom
		var aim_hint := _label("MOUSE/TOQUE: ARRASTE PARA MIRAR", 15, COLOR_CYAN)
		aim_hint.visible = not compact
		bottom.add_child(aim_hint)
		pull_label = _label("PUXE O TACO E SOLTE PARA TACAR", 14 if compact else 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		pull_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pull_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bottom_stack.add_child(pull_label)
		bottom_stack.add_child(bottom)
	pull_label.autowrap_mode = TextServer.AUTOWRAP_OFF if controls_on_side else TextServer.AUTOWRAP_WORD_SMART
	pull_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var aim_controls: BoxContainer
	if controls_on_side:
		aim_controls = VBoxContainer.new()
	else:
		aim_controls = HBoxContainer.new()
	aim_controls.add_theme_constant_override("separation", 7)
	if controls_on_side:
		aim_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_host.add_child(aim_controls)
	var side_button_width := (98 if compact else 110) if controls_on_side else 0
	aim_left_button = _button("◀", Callable(self, "_adjust_player_aim").bind(-1), false, side_button_width if controls_on_side else 68)
	var match_control_height := 68.0 if compact else 76.0
	aim_left_button.custom_minimum_size.y = match_control_height
	aim_left_button.add_theme_font_size_override("font_size", 25)
	aim_left_button.tooltip_text = "Ajustar a linha de direção para a esquerda"
	aim_left_button.accessibility_name = "Mira para a esquerda"
	aim_left_button.button_down.connect(Callable(self, "_start_aim_hold").bind(-1))
	aim_left_button.button_up.connect(_stop_aim_hold)
	aim_controls.add_child(aim_left_button)
	aim_right_button = _button("▶", Callable(self, "_adjust_player_aim").bind(1), false, side_button_width if controls_on_side else 68)
	aim_right_button.custom_minimum_size.y = match_control_height
	aim_right_button.add_theme_font_size_override("font_size", 25)
	aim_right_button.tooltip_text = "Ajustar a linha de direção para a direita"
	aim_right_button.accessibility_name = "Mira para a direita"
	aim_right_button.button_down.connect(Callable(self, "_start_aim_hold").bind(1))
	aim_right_button.button_up.connect(_stop_aim_hold)
	aim_controls.add_child(aim_right_button)
	powerup_button = _button("⚡" if compact or controls_on_side else "⚡  %d" % _powerup_total(), show_match_powerups, false, side_button_width if controls_on_side else (68 if compact else 104))
	powerup_button.custom_minimum_size.y = match_control_height
	powerup_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if controls_on_side else Control.SIZE_SHRINK_END
	powerup_button.tooltip_text = "Abrir inventário de power-ups"
	powerup_button.visible = current_mode not in [&"lan_versus", &"challenge"] and not career_match_active and not (story_match_active and _editor_story_unlock_all)
	controls_host.add_child(powerup_button)
	spin_button = _button("●", show_spin_selector, false, side_button_width if controls_on_side else 72)
	spin_button.custom_minimum_size.y = match_control_height
	spin_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if controls_on_side else Control.SIZE_SHRINK_END
	spin_button.add_theme_font_size_override("font_size", 36)
	spin_button.add_theme_color_override("font_color", Color.WHITE)
	spin_button.tooltip_text = "Escolher topspin, backspin ou efeito lateral"
	spin_button.accessibility_name = "Efeito da bola branca"
	controls_host.add_child(spin_button)
	var launch_args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	var automated_preview := (
		launch_args.has("pc-input-smoke") or launch_args.has("--pc-input-smoke")
		or launch_args.has("special-rival-smoke") or launch_args.has("--special-rival-smoke")
		or launch_args.has("mode61-smoke") or launch_args.has("--mode61-smoke")
		or launch_args.has("visual-test-match") or launch_args.has("--visual-test-match")
		or launch_args.has("visual-test-rival-cue") or launch_args.has("--visual-test-rival-cue")
		or launch_args.has("visual-test-mode61") or launch_args.has("--visual-test-mode61")
		or launch_args.has("visual-test-special") or launch_args.has("--visual-test-special")
		or launch_args.has("visual-test-drawer") or launch_args.has("--visual-test-drawer")
		or launch_args.has("visual-test-ball-in-hand") or launch_args.has("--visual-test-ball-in-hand")
		or launch_args.has("visual-test-ai-ball-in-hand") or launch_args.has("--visual-test-ai-ball-in-hand")
		or launch_args.has("watch-spin-test") or launch_args.has("--watch-spin-test")
		or launch_args.has("watch-cue-attributes") or launch_args.has("--watch-cue-attributes")
	)
	var editor_story_test := story_match_active and _editor_story_unlock_all
	if current_mode == &"mode_61" and not bool(SaveService.data.get("mode_61_tutorial_complete", false)) and not automated_preview and not editor_story_test:
		show_mode_61_tutorial.call_deferred()
	elif current_mode != &"lan_versus" and not bool(SaveService.data.tutorial_complete) and not automated_preview and not editor_story_test:
		show_controls_tutorial.call_deferred()
	if mode_61_hud != null:
		mode_61_hud.update_scores(game.point_rules.scores.duplicate(), game.point_rules.current_player, -1, 0, [], "PRIMEIRO A 61 VENCE", false)
	_sync_match_input_state.call_deferred()

func _powerup_total() -> int:
	var total := 0
	for powerup in GameContent.POWERUPS:
		total += SaveService.powerup_count(String(powerup.id))
	return total

func show_match_powerups() -> void:
	if game == null or modal != null:
		return
	var dialog := _modal_panel(Vector2(760, 500))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_label("POWER-UPS DA PARTIDA", 27, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Escolha um consumível. Ele será removido do estoque somente ao ativar.", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var powerup_grid := GridContainer.new()
	powerup_grid.columns = _responsive_menu_columns()
	powerup_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	powerup_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	powerup_grid.add_theme_constant_override("h_separation", 10)
	powerup_grid.add_theme_constant_override("v_separation", 10)
	box.add_child(powerup_grid)
	for powerup in GameContent.POWERUPS:
		var card := _panel()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		powerup_grid.add_child(card)
		var item_box := VBoxContainer.new()
		item_box.alignment = BoxContainer.ALIGNMENT_CENTER
		item_box.add_theme_constant_override("separation", 8)
		card.add_child(item_box)
		item_box.add_child(_label(String(powerup.icon), 34, Color(String(powerup.color)), HORIZONTAL_ALIGNMENT_CENTER))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_box.add_child(info)
		info.add_child(_label(String(powerup.name), 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		var description := _label("%s  •  ESTOQUE: %d" % [String(powerup.description), SaveService.powerup_count(String(powerup.id))], 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(description)
		var use_button := _button("USAR", Callable(self, "_use_match_powerup").bind(String(powerup.id)), true, 105)
		use_button.disabled = SaveService.powerup_count(String(powerup.id)) <= 0
		item_box.add_child(use_button)
	box.add_child(_button("FECHAR", _close_modal, false))

func _use_match_powerup(powerup_id: String) -> void:
	if game == null or SaveService.powerup_count(powerup_id) <= 0:
		return
	if game.activate_powerup(powerup_id) and SaveService.consume_powerup(powerup_id):
		_close_modal()
		if powerup_button != null and is_instance_valid(powerup_button):
			powerup_button.text = "⚡  %d" % _powerup_total()

func show_controls_tutorial() -> void:
	if modal != null or game == null:
		return
	game.paused = true
	var tutorial := _modal_panel(Vector2(640, 430))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	tutorial.add_child(box)
	box.add_child(_label("CONTROLE DIRETO DO TACO", 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("MOUSE NO PC  •  TOUCH NO CELULAR", 13, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var steps := [
		["01", "MIRAR", "Arraste em qualquer área livre da mesa para girar a linha de mira."],
		["02", "CARREGAR", "Clique ou toque no taco atrás da bola branca e puxe para trás."],
		["03", "TACAR", "Solte o mouse ou o dedo. A distância puxada define a força."],
	]
	for step_data in steps:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		box.add_child(row)
		row.add_child(_label(String(step_data[0]), 23, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var step_copy := _label("%s\n%s" % [String(step_data[1]), String(step_data[2])], 14, COLOR_TEXT)
		step_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		step_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(step_copy)
	box.add_child(_button("ENTENDI • COMEÇAR", func() -> void:
		SaveService.data.tutorial_complete = true
		SaveService.save_now()
		_close_modal()
		if game != null:
			game.paused = false
	, true))

func show_mode_61_tutorial() -> void:
	if modal != null or game == null:
		return
	game.paused = true
	var tutorial := _modal_panel(Vector2(520, 360))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	tutorial.add_child(box)
	box.add_child(_label("MODO 61", 32, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Cada bola vale seu número.\n\nEncaçape bolas para somar pontos.\n\nPrimeiro a chegar a 61 vence.", 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("ENTENDI", func() -> void:
		SaveService.data.mode_61_tutorial_complete = true
		SaveService.save_now()
		_close_modal()
		if game != null:
			game.paused = false
	, true))

func _on_status_changed(key: String) -> void:
	if current_mode == &"mode_61" and mode_61_hud != null:
		mode_61_hud.set_status(tr(key))
	if status_label != null:
		var translated := tr(key)
		if status_label.text != translated:
			status_label.text = translated
	_sync_match_input_state()
	_sync_match_input_state.call_deferred()

func _on_turn_changed(player: int, group_key: StringName) -> void:
	if turn_label == null:
		_sync_match_input_state.call_deferred()
		return
	var local_turn: bool = player == (game.local_player if current_mode == &"lan_versus" and game != null else 0)
	turn_label.text = tr(&"player_you") if local_turn else tr(&"player_rival")
	turn_label.modulate = COLOR_CYAN if local_turn else COLOR_GOLD
	if current_mode == &"mode_61" and mode_61_hud != null and game != null:
		mode_61_hud.update_scores(game.point_rules.scores.duplicate(), game.point_rules.current_player, -1, 0, [], "", true)
	var local_group: StringName = game.rules.group_label(game.local_player) if current_mode == &"lan_versus" and game != null else group_key
	group_label.text = tr(local_group)
	_sync_match_input_state()
	_sync_match_input_state.call_deferred()

func _on_turn_clock_changed(seconds_remaining: int, time_limit: int, player: int) -> void:
	_match_clock_seconds = seconds_remaining
	_match_clock_limit = time_limit
	if _match_clock_player != player:
		_match_clock_player = player
		_ring_progress = float(seconds_remaining) / float(time_limit) if time_limit > 0 else 0.0
		if _ring_tween != null and _ring_tween.is_valid():
			_ring_tween.kill()
	if seconds_remaining < 0:
		AudioService.stop_tick()
		_ring_progress = 0.0
		if _ring_tween != null and _ring_tween.is_valid():
			_ring_tween.kill()
	else:
		if _ring_tween != null and _ring_tween.is_valid():
			_ring_tween.kill()
		_ring_tween = create_tween()
		var target_progress := float(seconds_remaining - 1) / float(time_limit) if seconds_remaining > 0 and time_limit > 0 else 0.0
		_ring_tween.tween_method(_update_ring_progress, float(seconds_remaining) / float(time_limit) if time_limit > 0 else 0.0, target_progress, 1.0)
		if seconds_remaining <= 5 and seconds_remaining > 0:
			AudioService.start_tick(seconds_remaining)
		else:
			AudioService.stop_tick()
	var local_player_index := game.local_player if current_mode == &"lan_versus" and game != null else 0
	var local_clock := player == local_player_index
	if _match_clock_label != null and is_instance_valid(_match_clock_label):
		_match_clock_label.visible = seconds_remaining >= 0
		_match_clock_label.text = ("SUA TACADA • %02d s" if local_clock else "TACADA DO ADVERSÁRIO • %02d s") % maxi(seconds_remaining, 0)
		_match_clock_label.modulate = Color("#ff6f76") if seconds_remaining <= 5 else (COLOR_CYAN if local_clock else COLOR_GOLD)
	var owner_name := "sua tacada" if local_clock else "tacada do adversário"
	if _player_turn_ring != null and is_instance_valid(_player_turn_ring):
		_player_turn_ring.tooltip_text = "%s • limite: %d s" % [owner_name, time_limit] if local_clock else ""
	if _rival_turn_ring != null and is_instance_valid(_rival_turn_ring):
		_rival_turn_ring.tooltip_text = "%s • limite: %d s" % [owner_name, time_limit] if not local_clock else ""

func _update_ring_progress(val: float) -> void:
	_ring_progress = val
	if _player_turn_ring != null and is_instance_valid(_player_turn_ring):
		_player_turn_ring.queue_redraw()
	if _rival_turn_ring != null and is_instance_valid(_rival_turn_ring):
		_rival_turn_ring.queue_redraw()

func _draw_avatar_ring(ring: Control, is_player_ring: bool) -> void:
	if current_mode in [&"practice", &"challenge"]:
		return
	if _match_clock_seconds < 0:
		return
	var local_player_index := game.local_player if current_mode == &"lan_versus" and game != null else 0
	if is_player_ring != (_match_clock_player == local_player_index):
		return
	var center := ring.size / 2.0
	var radius := minf(ring.size.x, ring.size.y) / 2.0 - 1.0
	ring.draw_arc(center, radius, 0, TAU, 32, Color(0, 0, 0, 0.4), 3.0, true)
	if _ring_progress > 0.0:
		var end_angle := -PI/2.0 + (TAU * _ring_progress)
		var color := Color("#ff6f76") if _match_clock_seconds <= 5 else (COLOR_GOLD if _match_clock_seconds <= 10 else COLOR_CYAN)
		ring.draw_arc(center, radius, -PI/2.0, end_angle, 32, color, 3.0, true)

func _on_group_assigned(player: int, group_key: StringName) -> void:
	var local_index: int = game.local_player if current_mode == &"lan_versus" and game != null else 0
	if player != local_index:
		return
	var group_name: String = {&"group_solids":"LISAS", &"group_stripes":"LISTRADAS", &"group_even":"PARES", &"group_odd":"ÍMPARES"}.get(group_key, "ABERTO")
	if status_label != null:
		status_label.text = "SEU GRUPO: %s • ATÉ O FIM DA PARTIDA" % group_name
	_show_group_notice(group_name)

func _show_group_notice(group_name: String) -> void:
	if _group_notice != null and is_instance_valid(_group_notice):
		_group_notice.queue_free()
	_group_notice = Control.new()
	_group_notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_group_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_group_notice.z_index = 100
	add_child(_group_notice)
	var panel := _panel()
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.position = Vector2(-235, 86)
	panel.size = Vector2(470, 112)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_group_notice.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(_label("GRUPO DEFINIDO", 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("VOCÊ JOGA COM AS %s" % group_name, 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Esse grupo permanece até o fim da partida.", 13, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	panel.modulate = Color(1, 1, 1, 0)
	panel.position.y -= 18.0
	var tween := create_tween()
	tween.tween_property(panel, "modulate", Color.WHITE, 0.2)
	tween.parallel().tween_property(panel, "position:y", 86.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(2.8)
	tween.tween_property(panel, "modulate", Color(1, 1, 1, 0), 0.35)
	tween.tween_callback(_group_notice.queue_free)

func _on_motion_changed(moving: bool) -> void:
	if moving:
		_stop_aim_hold()
	_sync_match_input_state(moving)

func _sync_match_input_state(moving_override: Variant = null) -> void:
	var moving := game != null and game._shot_active if moving_override == null else bool(moving_override)
	var local_turn := game != null and game._is_local_turn()
	var input_locked := game == null or moving or game.controls_locked or game.paused or game.ball_in_hand or not local_turn
	_update_pull_instruction(moving)
	if spin_button != null and is_instance_valid(spin_button):
		spin_button.disabled = input_locked
	if aim_left_button != null and is_instance_valid(aim_left_button):
		aim_left_button.disabled = input_locked
	if aim_right_button != null and is_instance_valid(aim_right_button):
		aim_right_button.disabled = input_locked

func _update_pull_instruction(moving: bool) -> void:
	if pull_label == null or not is_instance_valid(pull_label):
		return
	if game != null and game._lag_active:
		if game._lag_result_visible:
			pull_label.text = "RESULTADO DA DISPUTA • A PARTIDA COMEÇA EM INSTANTES"
			pull_label.modulate = COLOR_GOLD
		elif moving:
			pull_label.text = "BOLA DA DISPUTA EM MOVIMENTO…"
			pull_label.modulate = COLOR_MUTED
		elif game._lag_player == 1:
			pull_label.text = "VEZ DO RIVAL • COMPARE AS POSIÇÕES FINAIS"
			pull_label.modulate = COLOR_GOLD
		else:
			pull_label.text = "AJUSTE A FORÇA • TOQUE A TABELA DIREITA E VOLTE"
			pull_label.modulate = COLOR_TEXT
		return
	if game != null and game.ball_in_hand and game._is_local_turn():
		pull_label.text = "BOLA NA MÃO • ARRASTE A BRANCA E SOLTE"
		pull_label.modulate = COLOR_CYAN
		return
	var waiting := game == null or game.controls_locked or game.paused or not game._is_local_turn()
	pull_label.text = "BOLAS EM MOVIMENTO…" if moving else ("AGUARDE A VEZ DO RIVAL…" if waiting else "PUXE O TACO E SOLTE PARA TACAR")
	pull_label.modulate = COLOR_MUTED if moving or waiting else COLOR_TEXT

func _on_ball_in_hand_changed(active: bool) -> void:
	if active:
		_stop_aim_hold()
	_sync_match_input_state()
	_sync_match_input_state.call_deferred()

func _on_pull_changed(value: float) -> void:
	if pull_label != null and value > 0.01:
		pull_label.text = "FORÇA  %d%%  •  SOLTE PARA TACAR" % roundi(value * 100.0)

func _on_mode_stats_changed(summary: String) -> void:
	if mode_stats_label != null and mode_stats_label.text != summary:
		mode_stats_label.text = summary

func _on_point_race_changed(scores: Array[int], current_player: int, scoring_player: int, shot_gain: int, shot_balls: Array[int], message: String) -> void:
	if mode_61_hud != null and is_instance_valid(mode_61_hud):
		mode_61_hud.update_scores(scores, current_player, scoring_player, shot_gain, shot_balls, message, true)

func _adjust_player_aim(direction: int) -> void:
	if game != null:
		game.adjust_aim(game.player_aim_step() * float(direction))

func _start_aim_hold(direction: int) -> void:
	if _aim_hold_timer == null or not is_instance_valid(_aim_hold_timer):
		return
	_aim_hold_direction = signi(direction)
	_aim_hold_ticks = 0
	# Clique curto continua produzindo um único passo pelo sinal `pressed`.
	# A repetição começa só depois de uma pausa deliberada.
	_aim_hold_timer.start(0.28)

func _stop_aim_hold() -> void:
	_aim_hold_direction = 0
	_aim_hold_ticks = 0
	if _aim_hold_timer != null and is_instance_valid(_aim_hold_timer):
		_aim_hold_timer.stop()

func _on_aim_hold_timeout() -> void:
	if _aim_hold_direction == 0 or game == null or not is_instance_valid(game):
		_stop_aim_hold()
		return
	if game.controls_locked or game.paused or game.ball_in_hand:
		_stop_aim_hold()
		return
	# Aceleração gradual: o começo ainda permite microajuste, mas manter o botão
	# pressionado gira o taco rapidamente sem adicionar trabalho por frame.
	_aim_hold_ticks += 1
	var acceleration := lerpf(1.15, 3.2, clampf(float(_aim_hold_ticks) / 28.0, 0.0, 1.0))
	game.adjust_aim(game.player_aim_step() * float(_aim_hold_direction) * acceleration)
	_aim_hold_timer.start(lerpf(0.050, 0.030, clampf(float(_aim_hold_ticks) / 28.0, 0.0, 1.0)))

func _sync_match_play_area(force: bool = false) -> void:
	if screen != &"match" or game == null or _match_table_slot == null or not is_instance_valid(_match_table_slot):
		return
	var area := _match_table_slot.get_global_rect()
	# Margem inferior dedicada: a mesa respira sem que HUD ou botões invadam a
	# área física. O espaço é retirado antes do ajuste proporcional.
	var bottom_margin := 18.0 if _match_controls_on_side else 12.0
	area.size.y = maxf(1.0, area.size.y - bottom_margin)
	if area.size.x > 1.0 and area.size.y > 1.0 and (force or not _match_play_area.is_equal_approx(area)):
		_match_play_area = area
		game.set_play_area(area)
	if _match_power_slot != null and is_instance_valid(_match_power_slot):
		var power_area := _match_power_slot.get_global_rect()
		if power_area.size.x > 1.0 and power_area.size.y > 1.0:
			game.set_power_control_area(power_area)

func show_spin_selector() -> void:
	if modal != null or game == null or game.controls_locked or game.paused or game.ball_in_hand:
		return
	var dialog := _modal_panel(Vector2(520, 420))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_label("ONDE O TACO ATINGE A BRANCA?", 24, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Arraste o ponto: alto = topspin • baixo = backspin", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var spin_pad := SpinPad.new()
	spin_pad.set_value(game.selected_spin)
	spin_pad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(spin_pad)
	var actions := HBoxContainer.new()
	box.add_child(actions)
	actions.add_child(_button(tr(&"center"), func() -> void: spin_pad.set_value(Vector2.ZERO)))
	actions.add_child(_button(tr(&"confirm"), func() -> void: game.set_spin(spin_pad.value); _close_modal(), true))

func show_pause() -> void:
	if screen != &"match" or modal != null:
		return
	game.cancel_pointer_control()
	game.paused = current_mode != &"lan_versus"
	var dialog := _modal_panel(Vector2(420, 390))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_label(tr(&"paused"), 32, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button(tr(&"resume"), _resume_match, true))
	if career_match_active:
		box.add_child(_button("ABANDONAR PARTIDA", _leave_career_match, false))
	elif challenge_training_active:
		box.add_child(_button("OBJETIVO E DICA", _show_challenge_hint))
		box.add_child(_button("REPETIR TREINO", func() -> void: _start_challenge_training(challenge_training_config)))
		box.add_child(_button("VOLTAR AO MAPA", func() -> void: _close_modal(); show_challenge_map()))
	elif challenge_match_active:
		box.add_child(_button("OBJETIVO E DICA", _show_challenge_hint))
		box.add_child(_button("ABANDONAR RUN", _abandon_challenge_run, false))
	elif current_mode != &"lan_versus":
		box.add_child(_button(tr(&"restart"), _restart_match))
		box.add_child(_button(tr(&"settings"), func() -> void: _close_modal(); show_settings()))
	if not career_match_active and not challenge_match_active:
		box.add_child(_button(tr(&"main_menu"), _return_to_menu))

func _show_challenge_hint() -> void:
	_close_modal()
	if game == null:
		return
	game.paused = true
	var dialog := _modal_panel(Vector2(540, 490))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	box.add_child(_label("OBJETIVO E DICA", 24, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var challenge: Dictionary = game.challenge_config
	for text_value: String in [String(challenge.get("objective", "")), String(challenge.get("hint", ChallengeContent.hint(String(challenge.get("type", "precision")))) )]:
		var detail := _label(text_value, 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(detail)
	box.add_child(_button("REPETIR TREINO", func() -> void: _start_challenge_training(challenge_training_config), true) if game._mode_finished and challenge_training_active else _button("CONTINUAR", _resume_match, true))

func _abandon_challenge_run() -> void:
	_close_modal()
	if game != null:
		game.paused = false
	ChallengeModeManager.abandon_run()
	challenge_match_active = false
	challenge_training_active = false
	show_main_menu()

func _resume_match() -> void:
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
	_close_modal()
	CareerManager.recover_interrupted_match()
	career_match_active = false
	show_career_hub()

func _on_match_finished(player_won: bool, pocketed_count: int) -> void:
	if challenge_training_active:
		_finish_challenge_training(player_won)
		return
	if challenge_match_active:
		_finish_challenge_match(player_won, pocketed_count)
		return
	if career_match_active:
		_finish_career_match(player_won, pocketed_count)
		return
	if tournament_match_active:
		_finish_tournament_match(player_won, pocketed_count)
		return
	var editor_story_test := story_match_active and _editor_story_unlock_all
	var already_defeated: bool = bool(SaveService.data.defeated_npcs.has(String(current_npc.id)))
	var first_story_victory: bool = story_match_active and player_won and not already_defeated and not editor_story_test
	var district_completed_now: bool = first_story_victory and int(current_npc.rank) == 10
	var ending_definition: Dictionary = {}
	var xp_result: Dictionary = {}
	var reward := 0
	if current_mode not in [&"practice", &"lan_versus"] and not editor_story_test and player_won:
		if story_match_active:
			reward = int(current_npc.reward) if not already_defeated else EconomyBalance.rematch_reward(int(current_npc.reward))
			if district_completed_now:
				reward += int(current_region.completion_bonus)
		elif _is_special_mode():
			reward = _special_mode_reward()
		else:
			reward = EconomyBalance.quick_match_reward(_rival_difficulty_for_match())
	if editor_story_test:
		pass
	elif story_match_active:
		var story_context := _match_progression_context(player_won, pocketed_count)
		story_context["activity_id"] = "story_match"
		SaveService.record_match(player_won, pocketed_count, reward, false)
		xp_result = ProgressionManager.award_activity("story_match", story_context, _progression_match_event_id)
		if first_story_victory:
			SaveService.record_story_victory(current_npc, GameContent.region_index(current_region))
			if String(current_npc.id) == "n59":
				ending_definition = SaveService.resolve_story_ending()
	elif _is_special_mode():
		var challenge_context := _match_progression_context(player_won, pocketed_count)
		challenge_context["activity_id"] = String(current_mode)
		SaveService.record_challenge(player_won, pocketed_count, reward, false)
		xp_result = ProgressionManager.award_activity(String(current_mode), challenge_context, _progression_match_event_id)
	elif current_mode not in [&"practice", &"lan_versus"]:
		var match_context := _match_progression_context(player_won, pocketed_count)
		match_context["activity_id"] = "quick_match"
		SaveService.record_match(player_won, pocketed_count, reward, false)
		xp_result = ProgressionManager.award_activity("quick_match", match_context, _progression_match_event_id)
	if not story_match_active and current_mode != &"mode_61":
		var premium_coins := EconomyBalance.earned_coins(player_won, pocketed_count, reward)
		_show_premium_match_result(player_won, pocketed_count, premium_coins, xp_result)
		return
	var dialog := _modal_panel(Vector2(620, 680) if story_match_active or current_mode == &"mode_61" else Vector2(560, 610))
	var result_scroll: ScrollContainer = TouchScrollContainerScene.new()
	result_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(result_scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	result_scroll.add_child(box)
	var result_title := String(ending_definition.get("title", "")) if not ending_definition.is_empty() else ("VITÓRIA DE TESTE" if player_won and editor_story_test else ("DERROTA DE TESTE" if editor_story_test else ("DISTRITO CONCLUÍDO" if district_completed_now else (tr(&"victory") if player_won else tr(&"defeat")))))
	box.add_child(_label(result_title, 38, COLOR_GOLD if player_won else COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var result_text := String(ending_definition.get("body", "")) if not ending_definition.is_empty() else (String(current_npc.win if player_won else current_npc.loss) if story_match_active else (("Você venceu o duelo na rede local!" if player_won else "O outro jogador venceu o duelo.") if current_mode == &"lan_versus" else (("Você venceu o Modo 61!" if player_won else "%s venceu o Modo 61." % String(current_npc.name)) if current_mode == &"mode_61" else (("Objetivo cumprido. Recompensa do desafio recebida!" if player_won else "Objetivo não concluído. Ajuste a estratégia e tente novamente.") if _is_special_mode() else String(current_npc.win if player_won else current_npc.loss)))))
	var story_line := _label(result_text, 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	story_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(story_line)
	_append_progression_result(box, xp_result)
	var earned_coins := EconomyBalance.earned_coins(player_won, pocketed_count, reward)
	var score_text := "SESSÃO DO EDITOR • moedas e progresso não foram salvos" if editor_story_test else ("Partida amistosa • sem gasto ou recompensa de moedas" if current_mode == &"lan_versus" else "Bolas: %d   •   Moedas: +%d" % [pocketed_count, earned_coins])
	var point_detail_text := ""
	if current_mode == &"mode_61" and game != null:
		var point_result: Dictionary = game.get_point_race_result()
		var scores: Array = point_result.get("scores", [0, 0])
		var runs: Array = point_result.get("largest_runs", [0, 0])
		var pocketed: Array = point_result.get("pocketed_counts", [0, 0])
		var elapsed_seconds: int = roundi(float(point_result.get("elapsed_seconds", 0.0)))
		var elapsed_minutes := floori(float(elapsed_seconds) / 60.0)
		score_text = "%d  ×  %d   •   META %d" % [int(scores[0]), int(scores[1]), int(point_result.get("target", 61))]
		point_detail_text = ("Bolas encaçapadas: %d × %d   •   Maior sequência: %d × %d\nDuração: %02d:%02d   •   SESSÃO SEM SAVE" % [int(pocketed[0]), int(pocketed[1]), int(runs[0]), int(runs[1]), elapsed_minutes, elapsed_seconds % 60]) if editor_story_test else ("Bolas encaçapadas: %d × %d   •   Maior sequência: %d × %d\nDuração: %02d:%02d   •   Moedas: +%d" % [int(pocketed[0]), int(pocketed[1]), int(runs[0]), int(runs[1]), elapsed_minutes, elapsed_seconds % 60, earned_coins])
	box.add_child(_label(score_text, 19, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	if not point_detail_text.is_empty():
		box.add_child(_label(point_detail_text, 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	if story_match_active:
		var continue_label := "VER EPÍLOGO" if not ending_definition.is_empty() else ("CONTINUAR HISTÓRIA" if player_won else "TENTAR NOVAMENTE")
		box.add_child(_button(continue_label, _continue_story_after_match if player_won else _restart_match, true))
	elif current_mode != &"lan_versus":
		box.add_child(_button(tr(&"play_again"), _restart_match, true))
	box.add_child(_button(tr(&"main_menu"), _return_to_menu))

func _show_premium_match_result(player_won: bool, pocketed_count: int, earned_coins: int, xp_result: Dictionary) -> void:
	var dialog := _modal_panel(Vector2(1060, 650))
	var result_panel: VBoxContainer = PREMIUM_MATCH_RESULT_PANEL.new()
	dialog.add_child(result_panel)
	result_panel.build(self, {
		"won": player_won,
		"opponent": "Convidado" if current_mode == &"lan_versus" else String(current_npc.get("name", "Adversário")),
		"opponent_avatar": int(current_npc.get("portrait", 0)),
		"mode": "Multijogador online" if current_mode == &"lan_versus" else _current_mode_name(),
		"coins": earned_coins,
		"xp": int(xp_result.get("xp_awarded", 0)),
		"pocketed": pocketed_count,
	}, _restart_match, _return_to_menu)

func _finish_challenge_match(player_won: bool, pocketed_count: int) -> void:
	var performance: Dictionary = game.get_challenge_result(player_won) if game != null else {"success":player_won, "pocketed":pocketed_count}
	var mission_context: Dictionary = game.get_mission_match_snapshot(player_won) if game != null else {}
	mission_context.merge(performance, true)
	mission_context.completed = true
	mission_context.won = player_won
	mission_context.pocketed = pocketed_count
	mission_context.game_mode = "challenge"
	mission_context.event_id = _progression_match_event_id
	MissionManager.record_activity("challenge", mission_context)
	var failed_config: Dictionary = game.challenge_config.duplicate(true) if game != null else {}
	var result: Dictionary = ChallengeModeManager.complete_current(performance)
	challenge_match_active = false
	challenge_training_active = false
	var run_ended: bool = bool(result.get("run_ended", false))
	var dialog := _modal_panel(Vector2(560, 600))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	scroll.add_child(box)
	var result_title := "DESAFIO CONCLUÍDO" if player_won else ("RUN ENCERRADA" if run_ended else "TENTATIVA ENCERRADA")
	box.add_child(_label(result_title, 34, COLOR_GOLD if player_won else COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	if not player_won:
		var failure_label := _label(String(performance.get("failure_reason", "Objetivo não concluído.")), 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		failure_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(failure_label)
		box.add_child(_label("FÔLEGO %d/%d" % [int(result.get("breath", 0)), CHALLENGE_SAVE_DATA.MAX_BREATH], 17, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var stars: int = int(result.get("stars", 0))
	box.add_child(_label("★".repeat(stars) + "☆".repeat(3 - stars), 34, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("%d PONTOS  •  +%d MOEDAS  •  +%d XP" % [int(result.get("score", 0)), int(result.get("coins", 0)), int(result.get("xp", 0))], 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Tacadas: %d  •  Tempo: %.1fs  •  Faltas: %d\nMaior combo: x%d" % [int(performance.get("shots_taken", 0)), float(performance.get("elapsed", 0.0)), int(performance.get("scratch_count", 0)), int(performance.get("max_combo", 0))], 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	if player_won and not String(result.get("feedback", "")).is_empty():
		box.add_child(_label(String(result.get("feedback", "")), 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	if bool(result.get("sector_advanced", false)):
		box.add_child(_label("SETOR SUPERADO  •  CHECKPOINT ATUALIZADO", 16, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	if not String(result.get("cosmetic", "")).is_empty():
		var cosmetic: Dictionary = CosmeticData.item(String(result.cosmetic))
		box.add_child(_label("VISUAL PERMANENTE  •  %s" % String(cosmetic.get("name", "RECOMPENSA")).to_upper(), 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	if player_won:
		box.add_child(_button("CONTINUAR NO MAPA", func() -> void: _close_modal(); show_challenge_map(), true))
	elif not run_ended:
		box.add_child(_button("REPETIR A MESMA MESA", func() -> void: _close_modal(); _start_selected_challenge(), true))
		box.add_child(_button("TREINAR ESTA MESA", func() -> void: _start_challenge_training(failed_config)))
		box.add_child(_button("ESCOLHER OUTRA ROTA", func() -> void: _close_modal(); show_challenge_map()))
	else:
		box.add_child(_label("As recompensas anteriores foram preservadas. Uma nova run criará outra rota.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_button("TREINAR ESTA MESA", func() -> void: _start_challenge_training(failed_config)))
		box.add_child(_button("NOVA RUN", func() -> void: _close_modal(); ChallengeModeManager.start_checkpoint_run(); show_challenge_map(), true))
	box.add_child(_button("MENU PRINCIPAL", func() -> void: _close_modal(); show_main_menu()))

func _finish_career_match(player_won: bool, pocketed_count: int) -> void:
	var match_snapshot: Dictionary = CareerManager.next_match().duplicate(true)
	var result: Dictionary = CareerManager.complete_real_match(player_won, 4 if player_won else 2, 2 if player_won else 4)
	var progression_context := _match_progression_context(player_won, pocketed_count)
	progression_context["activity_id"] = "league_match"
	var season_outcome: Dictionary = result.get("season_outcome", {})
	progression_context["promoted"] = bool(season_outcome.get("promoted", false))
	progression_context["league_champion"] = bool(season_outcome.get("champion", false))
	var xp_result: Dictionary = ProgressionManager.award_activity("league_match", progression_context, "league:%s" % String(match_snapshot.get("id", _progression_match_event_id)))
	career_match_active = false
	var dialog := _modal_panel(Vector2(600, 620))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	scroll.add_child(box)
	box.add_child(_label("VITÓRIA" if player_won else "DERROTA", 38, COLOR_GOLD if player_won else COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("PARTIDA DE LIGA", 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var detail_text := "Bolas encaçapadas: %d  •  Placar: %d × %d  •  Ranking: %s%d" % [pocketed_count, int(result.get("player_score", 0)), int(result.get("opponent_score", 0)), "+" if int(result.get("ranking_delta", 0)) >= 0 else "", int(result.get("ranking_delta", 0))]
	box.add_child(_label(detail_text, 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var competitive_context: Dictionary = result.get("competitive_context", {})
	box.add_child(_label("CLASSIFICAÇÃO  •  #%d  •  %d PTS" % [int(competitive_context.get("position", 0)), int(competitive_context.get("points", 0))], 15, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	if bool(result.get("season_finished", false)):
		var completed_outcome: Dictionary = result.get("season_outcome", {})
		var outcome_label := "CAMPEÃO" if bool(completed_outcome.get("champion", false)) else ("PROMOVIDO" if bool(completed_outcome.get("promoted", false)) else ("REBAIXADO" if bool(completed_outcome.get("relegated", false)) else "PERMANECEU"))
		box.add_child(_label("TEMPORADA CONCLUÍDA  •  %s" % outcome_label, 21, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		for reward_value: Variant in completed_outcome.get("rewards", []):
			if not reward_value is Dictionary:
				continue
			var season_reward: Dictionary = reward_value
			var reward_detail := "+%d MOEDAS" % int(season_reward.get("amount", 0)) if String(season_reward.get("type", "")) == "coins" else String(season_reward.get("label", "ITEM VISUAL")).to_upper()
			box.add_child(_label("RECOMPENSA  •  %s" % reward_detail, 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	_append_progression_result(box, xp_result)
	box.add_child(_button("CONTINUAR NA LIGA", func() -> void: _close_modal(); show_career_hub(), true))

func _continue_story_after_match() -> void:
	_close_modal()
	if not String(SaveService.story_state().get("ending", "")).is_empty():
		show_story_ending()
		return
	if GameContent.is_region_completed(current_region, SaveService.data.defeated_npcs):
		var following_region := GameContent.next_region(current_region)
		if not following_region.is_empty():
			current_region = following_region
			SaveService.data.selected_region = String(following_region.id)
			SaveService.save_now()
			show_region_story(following_region)
			return
	show_region_story(current_region)

func show_story_ending() -> void:
	screen = &"story_ending"
	story_match_active = false
	_clear_screen()
	var story_state := SaveService.story_state()
	var ending_id := String(story_state.get("ending", "champion"))
	if ending_id.is_empty():
		show_regions()
		return
	var ending: Dictionary = STORY_STATE.ending_definition(ending_id)
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe_root.add_child(scroll)
	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 16)
	scroll.add_child(outer)
	outer.add_child(_label("A ÚLTIMA TACADA", 16, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	outer.add_child(_label(String(ending.title), 40, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var reunion := _panel()
	reunion.custom_minimum_size.y = 245
	outer.add_child(reunion)
	var reunion_box := VBoxContainer.new()
	reunion_box.add_theme_constant_override("separation", 12)
	reunion.add_child(reunion_box)
	reunion_box.add_child(_label("REENCONTRO", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	reunion_box.add_child(_label("MIGUEL:  “Você cresceu.”", 20, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	reunion_box.add_child(_label("VOCÊ:  “Você sabia que eu estava procurando?”", 18, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	reunion_box.add_child(_label("MIGUEL:  “Sabia que um dia você viria. Não sabia o que faria quando me encontrasse.”", 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var ending_body := _label(String(ending.body), 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	ending_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ending_body.custom_minimum_size.y = 105
	outer.add_child(ending_body)
	outer.add_child(_label("PISTAS %d/60  •  FINAIS DESCOBERTOS %d" % [story_state.clues_found.size(), story_state.endings_seen.size()], 14, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	outer.add_child(actions)
	actions.add_child(_button("REVER DISTRITOS", show_regions, false, 190))
	actions.add_child(_button("NOVA INVESTIGAÇÃO", _confirm_new_story_campaign, true, 220))
	actions.add_child(_button("MENU PRINCIPAL", show_main_menu, false, 190))

func _confirm_new_story_campaign() -> void:
	var dialog := _modal_panel(Vector2(600, 300))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	dialog.add_child(box)
	box.add_child(_label("NOVA INVESTIGAÇÃO", 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var explanation := _label("Reinicia apenas a campanha e as escolhas. Tacos, moedas, estatísticas e finais já descobertos serão preservados.", 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(explanation)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(actions)
	actions.add_child(_button("CANCELAR", _close_modal, false))
	actions.add_child(_button("RECOMEÇAR", _start_new_story_campaign, true))

func _start_new_story_campaign() -> void:
	if not SaveService.reset_story_campaign():
		return
	_close_modal()
	current_region = GameContent.REGIONS[0]
	current_npc = GameContent.npcs_for_region(String(current_region.id))[0]
	show_regions()

func _is_special_mode() -> bool:
	return current_mode in [&"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade", &"challenge"]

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
	screen = &"coin_store"
	_clear_screen()
	var root_box: VBoxContainer = COIN_STORE_SCREEN.new()
	safe_root.add_child(root_box)
	root_box.build(show_main_menu, _responsive_menu_columns())

func show_roulette() -> void:
	screen = &"roulette"
	_clear_screen()
	var roulette_shell := VBoxContainer.new()
	roulette_shell.name = "PremiumRouletteScreen"
	roulette_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roulette_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roulette_shell.alignment = BoxContainer.ALIGNMENT_BEGIN
	roulette_shell.add_theme_constant_override("separation", 7)
	safe_root.add_child(roulette_shell)
	var roulette_screen: VBoxContainer = ROULETTE_SCREEN.new()
	roulette_screen.name = "RouletteScreen"
	roulette_shell.add_child(roulette_screen)
	var window_size := DisplayServer.window_get_size()
	var roulette_compact := _is_compact_layout() or window_size.x < 1000 or window_size.x < window_size.y
	roulette_screen.build(show_main_menu, roulette_compact)
	roulette_shell.add_child(PREMIUM_SHELL.bottom_navigation(self, &"roulette"))

func show_inventory(category: String = "cues", focus_id: String = "") -> void:
	screen = &"inventory"
	_clear_screen()
	CosmeticManager.refresh_unlocks()
	var inventory: VBoxContainer = PREMIUM_INVENTORY_SCREEN.new()
	safe_root.add_child(inventory)
	inventory.build(self, category, focus_id)

func _show_legacy_inventory(category: String = "all") -> void:
	screen = &"inventory"
	_clear_screen()
	CosmeticManager.refresh_unlocks()
	var inventory_screen: VBoxContainer = INVENTORY_SCREEN.new()
	safe_root.add_child(inventory_screen)
	inventory_screen.build(self, show_main_menu, category)

func _on_store_updated() -> void:
	if screen == &"coin_store" and modal == null:
		show_coin_store()

func _on_purchase_completed(_product_id: String, coins: int) -> void:
	_on_monetization_message("Compra validada: +%d moedas." % coins)

func _on_reward_completed(coins: int) -> void:
	_on_monetization_message("Recompensa recebida: +%d moedas." % coins)

func _on_monetization_message(message: String) -> void:
	if not is_inside_tree():
		return
	if screen == &"coin_store":
		show_coin_store()
	var dialog := _modal_panel(Vector2(480, 250))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	dialog.add_child(box)
	box.add_child(_label("COFRE DE MOEDAS", 25, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var copy := _label(message, 15, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(copy)
	box.add_child(_button("CONTINUAR", _close_modal, true))

func show_settings() -> void:
	if modal != null:
		return
	var was_playing := screen == &"match" and game != null
	if was_playing:
		game.paused = true
	var dialog := _modal_panel(Vector2(1210, 660))
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#061317e8")
	panel_style.border_color = Color("#47cdd5")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(18)
	panel_style.shadow_color = Color(0, 0, 0, 0.72)
	panel_style.shadow_size = 18
	panel_style.shadow_offset = Vector2(0, 8)
	dialog.add_theme_stylebox_override("panel", panel_style)
	dialog.clip_contents = true
	var settings_view := PREMIUM_SETTINGS_SCREEN.new() as PremiumSettingsScreen
	settings_view.name = "SettingsScreen"
	settings_view.finished.connect(_on_settings_finished.bind(was_playing))
	settings_view.credits_requested.connect(_on_settings_credits_requested)
	settings_view.quit_requested.connect(_on_settings_quit_requested)
	dialog.add_child(settings_view)
	settings_view.build(self, was_playing)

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
	var dialog := _modal_panel(Vector2(560, 390))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_label(tr(&"credits"), 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var body := _label(tr(&"credits_body"), 18, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	box.add_child(_button(tr(&"close"), _close_modal, true))

func show_quit_confirmation() -> void:
	var dialog := _modal_panel(Vector2(450, 260))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	dialog.add_child(box)
	box.add_child(_label(tr(&"quit_confirm"), 24, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	box.add_child(actions)
	actions.add_child(_button(tr(&"cancel"), _close_modal))
	actions.add_child(_button(tr(&"quit"), func() -> void: SaveService.save_now(); get_tree().quit(), true))

func _modal_panel(panel_size: Vector2) -> PanelContainer:
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.z_index = 100
	add_child(modal)
	var shade := ColorRect.new()
	shade.name = "ModalShade"
	shade.color = Color(0, 0, 0, 0.72)
	shade.modulate.a = 0.0
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(shade)
	var viewport_size := get_viewport_rect().size
	var fitted_size := Vector2(minf(panel_size.x, viewport_size.x - 32.0), minf(panel_size.y, viewport_size.y - 32.0))
	var panel := _panel()
	panel.name = "ModalPanel"
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.95, 0.95)
	panel.set_meta("requested_size", panel_size)
	panel.child_entered_tree.connect(_configure_modal_content_root)
	_set_centered_modal_size(panel, fitted_size)
	modal.add_child(panel)
	_schedule_modal_layout()
	return panel

func _configure_modal_content_root(node: Node) -> void:
	if node is VBoxContainer:
		_center_vertical_menu(node as VBoxContainer)
	elif node is ScrollContainer:
		var scroll: ScrollContainer = node as ScrollContainer
		if not scroll.child_entered_tree.is_connected(_configure_modal_scroll_content):
			scroll.child_entered_tree.connect(_configure_modal_scroll_content)
		for child: Node in scroll.get_children():
			_configure_modal_scroll_content(child)

func _configure_modal_scroll_content(node: Node) -> void:
	if node is VBoxContainer:
		_center_vertical_menu(node as VBoxContainer)

func _schedule_modal_layout() -> void:
	_modal_layout_revision += 1
	_fit_open_modal.call_deferred(_modal_layout_revision)

func _fit_open_modal(revision: int) -> void:
	await get_tree().process_frame
	if revision != _modal_layout_revision or modal == null or not is_instance_valid(modal):
		return
	var panel := modal.get_node_or_null("ModalPanel") as PanelContainer
	if panel == null:
		return
	var requested_size: Vector2 = panel.get_meta("requested_size", panel.size)
	var viewport_size: Vector2 = get_viewport_rect().size
	var maximum_size := Vector2(
		minf(requested_size.x, maxf(1.0, viewport_size.x - 32.0)),
		minf(requested_size.y, maxf(1.0, viewport_size.y - 32.0))
	)
	_set_centered_modal_size(panel, maximum_size)
	await get_tree().process_frame
	if revision != _modal_layout_revision or not is_instance_valid(panel):
		return
	var content_minimum_height: float = _modal_content_minimum_height(panel)
	var panel_style: StyleBox = panel.get_theme_stylebox("panel")
	var vertical_padding: float = panel_style.get_minimum_size().y if panel_style != null else 32.0
	# A folga cobre variações tardias de fonte/autowrap sem voltar aos painéis
	# superdimensionados. Em telas baixas, o limite acima mantém a rolagem ativa.
	var fitted_height: float = minf(maximum_size.y, maxf(180.0, content_minimum_height + vertical_padding + 48.0))
	var fitted_size := Vector2(maximum_size.x, fitted_height)
	_set_centered_modal_size(panel, fitted_size)
	_animate_modal_entry(panel, revision)

func _animate_modal_entry(panel: PanelContainer, revision: int) -> void:
	if revision != _modal_layout_revision or modal == null or not is_instance_valid(panel):
		return
	if _modal_entry_tween != null and _modal_entry_tween.is_valid():
		_modal_entry_tween.kill()
	var shade := modal.get_node_or_null("ModalShade") as ColorRect
	var quality := _screen_transition_quality()
	var duration := 0.12 if quality == &"low" else (0.17 if quality == &"medium" else 0.2)
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.97, 0.97) if quality == &"low" else Vector2(0.94, 0.94)
	panel.modulate.a = 0.0
	_modal_entry_tween = create_tween().set_parallel(true)
	_modal_entry_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_modal_entry_tween.tween_property(panel, "scale", Vector2.ONE, duration)
	_modal_entry_tween.tween_property(panel, "modulate:a", 1.0, duration * 0.72)
	if shade != null:
		_modal_entry_tween.tween_property(shade, "modulate:a", 1.0, duration)

func _set_centered_modal_size(panel: PanelContainer, panel_size: Vector2) -> void:
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -panel_size.x * 0.5
	panel.offset_top = -panel_size.y * 0.5
	panel.offset_right = panel_size.x * 0.5
	panel.offset_bottom = panel_size.y * 0.5

func _modal_content_minimum_height(panel: PanelContainer) -> float:
	if panel.get_child_count() == 0:
		return 0.0
	var content := panel.get_child(0) as Control
	if content == null:
		return 0.0
	if content is ScrollContainer and content.get_child_count() > 0:
		var scroll_content := content.get_child(0) as Control
		if scroll_content != null:
			return scroll_content.get_combined_minimum_size().y
	return content.get_combined_minimum_size().y

func _close_modal() -> void:
	if _dialogue_tween != null and _dialogue_tween.is_valid():
		_dialogue_tween.kill()
	_dialogue_tween = null
	_modal_layout_revision += 1
	if modal != null:
		if _modal_entry_tween != null and _modal_entry_tween.is_valid():
			_modal_entry_tween.kill()
		_modal_entry_tween = null
		var closing_modal := modal
		modal = null
		var close_duration := 0.08 if _screen_transition_quality() == &"low" else 0.12
		var close_tween := create_tween()
		close_tween.tween_property(closing_modal, "modulate:a", 0.0, close_duration)
		close_tween.tween_callback(closing_modal.queue_free)
	_sync_match_input_state.call_deferred()

func _android_text_input() -> LineEdit:
	var text_input := LineEdit.new()
	text_input.virtual_keyboard_enabled = true
	text_input.focus_mode = Control.FOCUS_ALL
	text_input.set_meta("android_keyboard_configured", true)
	text_input.focus_entered.connect(_request_android_text_keyboard.bind(text_input))
	text_input.gui_input.connect(_on_android_text_input_gui_input.bind(text_input))
	return text_input

func _on_android_text_input_gui_input(event: InputEvent, text_input: LineEdit) -> void:
	var pressed := (
		event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed
	) or (
		event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	)
	if pressed:
		_request_android_text_keyboard(text_input)

func _request_android_text_keyboard(text_input: LineEdit) -> void:
	if not is_instance_valid(text_input) or not text_input.editable:
		return
	if bool(text_input.get_meta("android_keyboard_request_pending", false)):
		return
	text_input.set_meta("android_keyboard_request_pending", true)
	_show_android_text_keyboard.call_deferred(text_input)

func _show_android_text_keyboard(text_input: LineEdit) -> void:
	if not is_instance_valid(text_input):
		return
	text_input.set_meta("android_keyboard_request_pending", false)
	if not text_input.is_visible_in_tree() or not text_input.editable:
		return
	text_input.grab_focus()
	text_input.caret_column = text_input.text.length()
	if OS.has_feature("android") or OS.has_feature("mobile"):
		var caret := text_input.caret_column
		var keyboard_type := _display_keyboard_type_for(text_input)
		var keyboard_max_length := text_input.max_length if text_input.max_length > 0 else -1
		DisplayServer.virtual_keyboard_show(
			text_input.text,
			text_input.get_global_rect(),
			keyboard_type,
			keyboard_max_length,
			caret,
			caret
		)

func _display_keyboard_type_for(text_input: LineEdit) -> DisplayServer.VirtualKeyboardType:
	if text_input.secret:
		return DisplayServer.KEYBOARD_TYPE_PASSWORD
	match text_input.virtual_keyboard_type:
		LineEdit.KEYBOARD_TYPE_MULTILINE:
			return DisplayServer.KEYBOARD_TYPE_MULTILINE
		LineEdit.KEYBOARD_TYPE_NUMBER:
			return DisplayServer.KEYBOARD_TYPE_NUMBER
		LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL:
			return DisplayServer.KEYBOARD_TYPE_NUMBER_DECIMAL
		LineEdit.KEYBOARD_TYPE_PHONE:
			return DisplayServer.KEYBOARD_TYPE_PHONE
		LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS:
			return DisplayServer.KEYBOARD_TYPE_EMAIL_ADDRESS
		LineEdit.KEYBOARD_TYPE_PASSWORD:
			return DisplayServer.KEYBOARD_TYPE_PASSWORD
		LineEdit.KEYBOARD_TYPE_URL:
			return DisplayServer.KEYBOARD_TYPE_URL
		_:
			return DisplayServer.KEYBOARD_TYPE_DEFAULT

func _option_row(parent: VBoxContainer, label_key: StringName, items: Array, values: Array, selected_value: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 58
	row.add_theme_constant_override("separation", 10)
	row.set_meta("selected_value", selected_value)
	parent.add_child(row)
	var title := _label(tr(label_key), 18, COLOR_MUTED)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(title)
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 6)
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(choices)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	var buttons: Array[Button] = []
	for index in range(items.size()):
		var choice_value := String(values[index])
		var compact_width := 68.0 if items.size() > 3 else 76.0
		var button := _selector_button(String(items[index]), compact_width if _is_compact_layout() else 86.0)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = choice_value == selected_value
		button.pressed.connect(func() -> void:
			AudioService.play_ui()
			row.set_meta("selected_value", choice_value)
		)
		buttons.append(button)
		choices.add_child(button)
	if not buttons.is_empty() and group.get_pressed_button() == null:
		buttons[0].button_pressed = true
		row.set_meta("selected_value", String(values[0]))
	return row

func _difficulty_selector_panel(title_text: String, subtitle_text: String) -> PanelContainer:
	var panel := _panel()
	var compact_layout := _is_compact_layout()
	panel.custom_minimum_size.y = 210 if compact_layout else 188
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 9)
	panel.add_child(root)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	root.add_child(row)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 1)
	row.add_child(copy)
	copy.add_child(_label(title_text, 14, COLOR_GOLD))
	var subtitle := _label(subtitle_text, 12, COLOR_MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(subtitle)
	var selected_label := _label(_match_difficulty_label(selected_match_difficulty).to_upper(), 15, COLOR_CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
	selected_label.custom_minimum_size.x = 130
	selected_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(selected_label)
	var choices := GridContainer.new()
	choices.name = "MatchDifficultySelectorGrid"
	choices.columns = _responsive_menu_columns()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("h_separation", 8)
	choices.add_theme_constant_override("v_separation", 8)
	root.add_child(choices)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	for difficulty_data in MATCH_DIFFICULTIES:
		var difficulty_id := StringName(difficulty_data.id)
		var button := _selector_button(String(difficulty_data.label), 0.0)
		if compact_layout:
			button.custom_minimum_size.y = MOBILE_UI_POLICY.MINIMUM_TOUCH_TARGET
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = difficulty_id == selected_match_difficulty
		button.pressed.connect(func() -> void:
			AudioService.play_ui()
			_set_match_difficulty(difficulty_id)
			selected_label.text = _match_difficulty_label(difficulty_id).to_upper()
		)
		choices.add_child(button)
	return panel

func _selector_button(text_value: String, minimum_width: float) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(minimum_width, maxf(54.0, MOBILE_UI_POLICY.MINIMUM_TOUCH_TARGET))
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", MOBILE_UI_POLICY.font_size(15, SaveService.data.settings))
	button.add_theme_color_override("font_color", COLOR_MUTED)
	button.add_theme_color_override("font_hover_color", COLOR_TEXT)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#11132a")
	normal.border_color = Color("#3d4161")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(13)
	normal.content_margin_left = 13
	normal.content_margin_right = 13
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#1d2542")
	hover.border_color = COLOR_CYAN
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#126a77")
	pressed.border_color = COLOR_GOLD
	pressed.set_border_width_all(2)
	var focus := pressed.duplicate() as StyleBoxFlat
	focus.border_color = COLOR_CYAN
	focus.set_border_width_all(3)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	return button

func _segmented_value_selector(items: Array, values: Array, selected_value: String, columns: int = 2) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = maxi(1, columns)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	grid.set_meta("selected_value", selected_value)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	for index in range(mini(items.size(), values.size())):
		var choice_value := String(values[index])
		var button := _selector_button(String(items[index]), 0.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = choice_value == selected_value
		button.pressed.connect(func() -> void:
			AudioService.play_ui()
			grid.set_meta("selected_value", choice_value)
		)
		grid.add_child(button)
	if grid.get_child_count() > 0 and group.get_pressed_button() == null:
		var first_button := grid.get_child(0) as Button
		first_button.button_pressed = true
		grid.set_meta("selected_value", String(values[0]))
	return grid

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
	if tournament_match_active:
		return StringName(current_npc.get("difficulty", current_region.difficulty))
	if _selected_difficulty_active:
		return selected_match_difficulty
	return StringName(current_region.difficulty)

func _panel() -> PanelContainer:
	return APP_UI_FACTORY.panel(COLOR_PANEL, bool(SaveService.data.settings.get("high_contrast", false)))

func _currency_chip(clickable: bool = true) -> PanelContainer:
	var panel := _panel()
	panel.custom_minimum_size = Vector2(170, 52)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	row.add_child(CoinIcon.new())
	row.add_child(_label("%d" % int(SaveService.data.coins), 20, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	if clickable:
		row.add_child(_label("+", 22, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var open_store := Button.new()
		open_store.flat = true
		open_store.text = ""
		open_store.tooltip_text = "Abrir cofre de moedas"
		open_store.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		open_store.add_theme_color_override("font_color", COLOR_CYAN)
		open_store.pressed.connect(show_coin_store)
		panel.add_child(open_store)
	return panel

func _level_chip(compact: bool = false) -> PanelContainer:
	var progression: Dictionary = ProgressionManager.snapshot()
	var panel := _panel()
	panel.custom_minimum_size = Vector2(112 if compact else 140, 52)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	box.add_child(_label("LV. %d" % int(progression.get("level", 1)), 15, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_xp_progress_bar(int(progression.get("current_xp", 0)), int(progression.get("xp_required", 0)), 7))
	var open_progression := Button.new()
	open_progression.flat = true
	open_progression.text = ""
	open_progression.tooltip_text = "Abrir progressão do jogador"
	open_progression.accessibility_name = "Progressão do jogador, nível %d" % int(progression.get("level", 1))
	open_progression.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	open_progression.pressed.connect(show_progression)
	panel.add_child(open_progression)
	return panel

func _xp_progress_bar(current_xp: int, required_xp: int, height: float = 14.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.name = "XPProgressBar"
	bar.custom_minimum_size = Vector2(90, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = float(required_xp) if required_xp > 0 else 100.0
	bar.value = float(current_xp) if required_xp > 0 else 100.0
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#0b1022")
	background.border_color = Color(0.34, 0.45, 0.68, 0.55)
	background.set_border_width_all(1)
	background.set_corner_radius_all(roundi(height * 0.5))
	var fill := StyleBoxFlat.new()
	fill.bg_color = COLOR_CYAN
	fill.border_color = Color("#91f5ff")
	fill.set_border_width_all(1)
	fill.set_corner_radius_all(roundi(height * 0.5))
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	return bar

func _append_progression_result(parent: VBoxContainer, result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		return
	_refresh_level_hud()
	var card := _panel()
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var xp_amount: int = int(result.get("xp_awarded", 0))
	var xp_label := _label("+0 XP", 24, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(xp_label)
	var new_level: int = int(result.get("new_level", 1))
	var old_level: int = int(result.get("old_level", 1))
	var old_required: int = PlayerProgressionConfig.xp_for_next_level(old_level)
	var bar := _xp_progress_bar(int(result.get("old_current_xp", 0)), old_required, 12)
	box.add_child(bar)
	var level_status := _label("NÍVEL %d  •  %s" % [old_level, "MÁXIMO" if old_required <= 0 else "%d / %d XP" % [int(result.get("old_current_xp", 0)), old_required]], 12, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(level_status)
	var levels: Array = result.get("levels_gained", [])
	var level_up_label: Label = null
	if not levels.is_empty():
		level_up_label = _label("LEVEL UP!  •  NÍVEL %d" % new_level, 22, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		level_up_label.visible = false
		box.add_child(level_up_label)
	var rewards: Array = result.get("rewards", [])
	for reward_value: Variant in rewards:
		if reward_value is Dictionary:
			box.add_child(_label("◆  NOVA RECOMPENSA  •  %s" % String(Dictionary(reward_value).get("label", "Recompensa")), 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var duration: float = 0.14 if _screen_transition_quality() == &"low" else 0.28
	xp_label.modulate = Color(1, 1, 1, 0)
	var reveal := create_tween().set_parallel()
	reveal.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	reveal.tween_property(xp_label, "modulate", Color.WHITE, duration)
	reveal.tween_method(Callable(self, "_set_xp_counter_text").bind(xp_label), 0.0, float(xp_amount), duration)
	_animate_xp_bar_sequence.call_deferred(bar, level_status, level_up_label, result.duplicate(true))

func _refresh_level_hud() -> void:
	if level_hud_label == null or level_hud_bar == null or not is_instance_valid(level_hud_label) or not is_instance_valid(level_hud_bar):
		return
	var progression: Dictionary = ProgressionManager.snapshot()
	level_hud_label.text = "LV. %d" % int(progression.get("level", 1))
	var required: int = int(progression.get("xp_required", 0))
	level_hud_bar.max_value = float(required) if required > 0 else 100.0
	level_hud_bar.value = float(progression.get("current_xp", 0)) if required > 0 else 100.0

func _set_xp_counter_text(value: float, label_value: Variant) -> void:
	if is_instance_valid(label_value) and label_value is Label:
		var label: Label = label_value
		label.text = "+%d XP" % roundi(value)

func _animate_xp_bar_sequence(bar: ProgressBar, level_status: Label, level_up_label: Label, result: Dictionary) -> void:
	if bar == null or not is_instance_valid(bar):
		return
	var duration: float = 0.16 if _screen_transition_quality() == &"low" else 0.30
	var level: int = int(result.get("old_level", 1))
	var current: int = int(result.get("old_current_xp", 0))
	var remaining: int = int(result.get("xp_awarded", 0))
	var new_level: int = int(result.get("new_level", level))
	while level < new_level and is_instance_valid(bar):
		var required: int = PlayerProgressionConfig.xp_for_next_level(level)
		bar.max_value = float(required)
		bar.value = float(current)
		if is_instance_valid(level_status):
			level_status.text = "NÍVEL %d  •  %d / %d XP" % [level, current, required]
		var chunk: int = maxi(0, required - current)
		var fill_tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fill_tween.tween_property(bar, "value", float(required), duration)
		await fill_tween.finished
		if not is_instance_valid(bar):
			return
		remaining = maxi(0, remaining - chunk)
		level += 1
		current = 0
		if level_up_label != null and is_instance_valid(level_up_label):
			level_up_label.text = "LEVEL UP!  •  NÍVEL %d" % level
			level_up_label.visible = true
			level_up_label.modulate = Color(1, 1, 1, 0)
			var level_reveal := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			level_reveal.tween_property(level_up_label, "modulate", Color.WHITE, duration * 0.65)
		if level < PlayerProgressionConfig.MAX_LEVEL:
			bar.max_value = float(PlayerProgressionConfig.xp_for_next_level(level))
			bar.value = 0.0
			if is_instance_valid(level_status):
				level_status.text = "NÍVEL %d  •  0 / %d XP" % [level, PlayerProgressionConfig.xp_for_next_level(level)]
	if not is_instance_valid(bar):
		return
	var final_required: int = PlayerProgressionConfig.xp_for_next_level(new_level)
	if final_required <= 0:
		bar.max_value = 100.0
		bar.value = 100.0
		if is_instance_valid(level_status):
			level_status.text = "NÍVEL %d  •  MÁXIMO" % new_level
		return
	bar.max_value = float(final_required)
	var final_value: int = int(result.get("new_current_xp", remaining))
	var final_tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	final_tween.tween_property(bar, "value", float(final_value), duration)
	await final_tween.finished
	if is_instance_valid(level_status):
		level_status.text = "NÍVEL %d  •  %d / %d XP" % [new_level, final_value, final_required]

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
	var portrait := TextureRect.new()
	portrait.texture = _portrait_texture(index)
	portrait.custom_minimum_size = minimum_size
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return portrait

func _portrait_texture(index: int) -> Texture2D:
	var atlas := AtlasTexture.new()
	var source: Texture2D
	index = clampi(index, 0, SaveService.PLAYER_AVATAR_COUNT - 1)
	if index < 15:
		source = NPC_ATLAS_A
	elif index < 30:
		source = NPC_ATLAS_B
	elif index < 45:
		source = NPC_ATLAS_C
	else:
		source = NPC_ATLAS_D
	var local_index := index % 15
	atlas.atlas = source
	var cell := Vector2(source.get_size().x / 5.0, source.get_size().y / 3.0)
	atlas.region = Rect2(Vector2(local_index % 5, floori(float(local_index) / 5.0)) * cell, cell)
	return atlas

func _cue_preview(cue_data: Dictionary, minimum_size: Vector2) -> Control:
	var atlas := AtlasTexture.new()
	var cue_index := int(cue_data.sprite_index)
	var source: Texture2D = CUE_ATLAS if cue_index < 35 else CUE_ATLAS_PRO_2
	var local_index := cue_index if cue_index < 35 else cue_index - 35
	var rows := 7 if cue_index < 35 else 6
	var cell := Vector2(source.get_size().x / 5.0, source.get_size().y / float(rows))
	atlas.atlas = source
	atlas.region = Rect2(Vector2(local_index % 5, floori(float(local_index) / 5.0)) * cell + Vector2(5, 5), cell - Vector2(10, 10))
	atlas.filter_clip = true
	var preview := TextureRect.new()
	preview.texture = atlas
	preview.custom_minimum_size = minimum_size
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return preview

func _attribute_row(title: String, value: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	var normalized := clampf((value - 0.75) / 0.5, 0.0, 1.0)
	var header := HBoxContainer.new()
	box.add_child(header)
	var name_label := _label(title, 13, COLOR_MUTED)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)
	header.add_child(_label("%d / 100" % roundi(normalized * 100.0), 13, COLOR_TEXT))
	box.add_child(_stat_bar("", normalized))
	return box

func _stat_bar(title: String, value: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(_label(title, 11, COLOR_MUTED))
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = clampf(value, 0.0, 1.0)
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	box.add_child(bar)
	return box

func _button(text_value: String, action: Callable, primary: bool = false, minimum_width: float = 150.0) -> Button:
	var button: Button = APP_UI_FACTORY.button(APP_ICON_LIBRARY.clean_button_label(text_value), action, primary, minimum_width, COLOR_TEXT, COLOR_CYAN, COLOR_GOLD)
	var icon_id: StringName = APP_ICON_LIBRARY.icon_id_for_text(text_value)
	if icon_id != &"":
		button.icon = APP_ICON_LIBRARY.texture(icon_id)
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width", 26)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if button.text.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	button.accessibility_name = APP_ICON_LIBRARY.accessibility_label(text_value)
	button.add_theme_font_size_override("font_size", MOBILE_UI_POLICY.font_size(17, SaveService.data.settings))
	return button

func _label(text_value: String, font_size: int, color: Color, text_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var accessible_color: Color = MOBILE_UI_POLICY.text_color(color, COLOR_MUTED, SaveService.data.settings)
	return APP_UI_FACTORY.label(text_value, MOBILE_UI_POLICY.font_size(font_size, SaveService.data.settings), accessible_color, text_alignment)

func _number_list_text(value: Variant) -> String:
	if not value is Array:
		return ""
	var labels := PackedStringArray()
	for number_value: Variant in value:
		labels.append(str(int(number_value)))
	return ", ".join(labels)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") and not event.is_action_pressed(&"pause"):
		return
	get_viewport().set_input_as_handled()
	if modal != null:
		if screen == &"match" and game != null:
			_resume_match()
		else:
			_close_modal()
	elif screen == &"match":
		show_pause()
	elif screen == &"customization" or screen == &"shop" or screen == &"powerup_shop":
		show_main_menu()
	elif screen == &"quick_match_setup":
		show_main_menu()
	elif screen == &"profile_editor":
		show_progression()
	elif screen == &"trophy_room":
		show_progression()
	elif screen == &"regions" or screen == &"modes" or screen == &"lan_lobby" or screen == &"progression" or screen == &"missions" or screen == &"roulette" or screen == &"inventory" or screen == &"competition_hub" or screen == &"rewards_hub":
		if screen == &"lan_lobby":
			MultiplayerManager.disconnect_session()
		show_main_menu()
	elif screen == &"story":
		show_regions()
	elif screen == &"menu":
		show_quit_confirmation()

func show_missions() -> void:
	screen = &"missions"
	_clear_screen()
	var missions_shell := VBoxContainer.new()
	missions_shell.name = "PremiumMissionsScreen"
	missions_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	missions_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	missions_shell.alignment = BoxContainer.ALIGNMENT_BEGIN
	missions_shell.add_theme_constant_override("separation", 7)
	safe_root.add_child(missions_shell)
	missions_shell.add_child(PREMIUM_SHELL.header(self, _is_compact_layout()))
	var missions_scroll: ScrollContainer = TouchScrollContainerScene.new()
	missions_scroll.name = "MissionsScroll"
	missions_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	missions_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	missions_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	missions_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	missions_scroll.follow_focus = true
	missions_shell.add_child(missions_scroll)
	var mission_screen := preload("res://ui/mission_screen.gd").new()
	missions_scroll.add_child(mission_screen)
	mission_screen.setup(self)
	missions_shell.add_child(PREMIUM_SHELL.bottom_navigation(self, &"missions"))

func _run_inventory_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data.tutorial_complete = true
	for cue_index in range(1, 14):
		SaveService.data.unlocked_cues.append("cue_%02d" % cue_index)
	SaveService.data.powerups.precision_line = 2
	CosmeticManager.persistence_enabled = false
	CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
	CosmeticManager.grant("table_modern", false)
	CosmeticManager.grant("shot_neon", false)
	SaveService.data.cosmetics = CosmeticManager.state
	show_inventory()
	await get_tree().create_timer(0.5).timeout
	var inventory_scroll: ScrollContainer = safe_root.find_child("InventoryScroll", true, false)
	var inventory_grid: GridContainer = safe_root.find_child("InventoryGrid", true, false)
	var navigation: GridContainer = safe_root.find_child("MainMenuNavigation", true, false)
	var owned_cue_count := Array(SaveService.data.unlocked_cues).size()
	if inventory_scroll == null or inventory_grid == null or navigation == null or inventory_grid.get_child_count() != owned_cue_count:
		push_error("INVENTORY_SMOKE: coleção ou navegação fixa não foi exibida")
		get_tree().quit(1)
		return
	for label_node: Node in safe_root.find_children("*", "Label", true, false):
		var inventory_label := label_node as Label
		if inventory_label != null and inventory_label.text.contains("BLOQUEADO"):
			push_error("INVENTORY_SMOKE: inventário exibiu item não adquirido")
			get_tree().quit(1)
			return
	if inventory_scroll.is_ancestor_of(navigation) or not navigation.is_visible_in_tree():
		push_error("INVENTORY_SMOKE: navegação inferior não ficou fixa")
		get_tree().quit(1)
		return
	var maximum_scroll := maxi(0, roundi(inventory_scroll.get_v_scroll_bar().max_value - inventory_scroll.get_v_scroll_bar().page))
	var expected_scroll := mini(260, maximum_scroll)
	inventory_scroll.scroll_vertical = expected_scroll
	await get_tree().process_frame
	SaveService.select_cue("cue_01")
	show_inventory()
	await get_tree().create_timer(0.5).timeout
	var rebuilt_scroll: ScrollContainer = safe_root.find_child("InventoryScroll", true, false)
	if rebuilt_scroll == null or rebuilt_scroll.scroll_vertical != expected_scroll:
		push_error("INVENTORY_SMOKE: atualização alterou a posição da lista")
		get_tree().quit(1)
		return
	show_inventory("table")
	await get_tree().create_timer(0.5).timeout
	var table_grid: GridContainer = safe_root.find_child("InventoryGrid", true, false)
	if table_grid == null or table_grid.get_child_count() != 2:
		push_error("INVENTORY_SMOKE: categoria de mesas não filtrou somente os itens adquiridos")
		get_tree().quit(1)
		return
	print("INVENTORY_SMOKE: somente itens adquiridos, equipamento, posição e navegação fixa passaram")
	get_tree().quit()


func _run_mission_smoke() -> void:
	SaveService.data = SaveService.defaults()
	SaveService.data.tutorial_complete = true
	ProgressionManager.reset_for_tests()
	MissionManager.state = {}
	MissionManager.refresh()
	show_main_menu()
	current_mode = &"eight_ball"
	show_match()
	game._rack_shot_number = 2
	_on_match_finished(true, 7)
	_close_modal()
	show_missions()
	await get_tree().create_timer(0.5).timeout
	var view: Control = safe_root.find_child("*", false, false)
	var mission_view: Node = null
	var pending: Array[Node] = [view]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node.get_script() == preload("res://ui/mission_screen.gd"):
			mission_view = node
			break
		for child: Node in node.get_children():
			pending.append(child)
	if mission_view == null:
		push_error("MISSION_SMOKE: screen missing")
		get_tree().quit(1)
		return
	for category: String in ["daily", "weekly", "monthly", "achievements"]:
		mission_view._select(category)
		await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	var first: Dictionary = MissionManager.definition_by_id("achievements_quick_first")
	if first.is_empty() or MissionManager.progress(first) != 1:
		push_error("MISSION_SMOKE: real match did not progress")
		get_tree().quit(1)
		return
	var claim_button: Button = mission_view.find_child(first.id, true, false)
	if claim_button == null:
		push_error("MISSION_SMOKE: completed achievement is not visible")
		get_tree().quit(1)
		return
	var mission_scroll := mission_view.get_parent().get_parent() as ScrollContainer
	if mission_scroll == null:
		push_error("MISSION_SMOKE: scrolling list missing")
		get_tree().quit(1)
		return
	var maximum_scroll := maxi(0, roundi(mission_scroll.get_v_scroll_bar().max_value - mission_scroll.get_v_scroll_bar().page))
	var expected_scroll := mini(320, maximum_scroll)
	mission_scroll.scroll_vertical = expected_scroll
	await get_tree().process_frame
	claim_button.pressed.emit()
	await get_tree().create_timer(0.6).timeout
	if not MissionManager.is_claimed(first):
		push_error("MISSION_SMOKE: UI claim failed")
		get_tree().quit(1)
		return
	if mission_scroll.scroll_vertical != expected_scroll:
		push_error("MISSION_SMOKE: resgate alterou a posição da lista (%d -> %d)" % [expected_scroll, mission_scroll.scroll_vertical])
		get_tree().quit(1)
		return
	var fixed_back: Button = safe_root.find_child("FixedBackButton", true, false)
	if fixed_back == null or mission_scroll.is_ancestor_of(fixed_back) or not fixed_back.is_visible_in_tree():
		push_error("MISSION_SMOKE: botão Voltar não está fixo e acessível")
		get_tree().quit(1)
		return
	get_viewport().get_texture().get_image().save_png("res://.tooling/mission-screen.png")
	print("MISSION_SMOKE: fluxo real, resgate sem salto e botão Voltar fixo passaram")
	get_tree().quit()

func _run_mission_reload_smoke() -> void:
	var first: Dictionary = MissionManager.definition_by_id("achievements_quick_first")
	if first.is_empty() or MissionManager.progress(first) != 1 or not MissionManager.is_claimed(first):
		push_error("MISSION_RELOAD: persistent progress or reward missing")
		get_tree().quit(1)
		return
	show_missions()
	await get_tree().create_timer(0.5).timeout
	print("MISSION_RELOAD: fresh process persistence passed")
	get_tree().quit()



func _on_mission_completed(title: String, achievement: bool) -> void:
	if not bool(SaveService.data.settings.get("notifications_enabled", true)):
		return
	_mission_completed_titles.append(("Conquista: " if achievement else "Missão: ") + title)
	if _mission_completed_titles.size() == 1:
		_show_mission_notice.call_deferred()

func _show_mission_notice() -> void:
	if _mission_completed_titles.is_empty():
		return
	var notice := _panel()
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.z_index = 110
	add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice.position = Vector2(maxf(16.0, (size.x - 520.0) * 0.5), 16.0)
	notice.size.x = minf(520.0, size.x - 32.0)
	var message := _mission_completed_titles[0] if _mission_completed_titles.size() == 1 else "%d objetivos concluídos!" % _mission_completed_titles.size()
	var text_label := _label(message + "\nResgate suas recompensas em Missões", 20, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.add_child(text_label)
	_mission_completed_titles.clear()
	get_tree().create_timer(4.0).timeout.connect(notice.queue_free)
