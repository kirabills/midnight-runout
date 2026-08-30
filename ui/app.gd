extends Control

const STORY_STATE := preload("res://data/story_state.gd")
const COSMETIC_PREVIEW := preload("res://ui/cosmetic_preview.gd")
const CAREER_CLUB_ENVIRONMENT := preload("res://ui/career/club_environment.tscn")
const MOBILE_UI_POLICY := preload("res://ui/core/mobile_ui_policy.gd")
const APP_UI_FACTORY := preload("res://ui/core/app_ui_factory.gd")
const COIN_STORE_SCREEN := preload("res://ui/screens/coin_store_screen.gd")
const CLUB_DEPARTMENT_VISUALS: Dictionary = {
	"bar":"res://assets/environments/club/club_room_bar.png",
	"shop":"res://assets/environments/club/club_room_shop.png",
	"training":"res://assets/environments/club/club_room_training.png",
}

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
			_resources_cache["backdrop"] = ResourceLoader.load("res://assets/environments/night_lounge.png")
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

const COLOR_BG := Color("#07091a")
const COLOR_PANEL := Color("#17152b")
const COLOR_PANEL_LIGHT := Color("#242044")
const COLOR_CYAN := Color("#36d8e8")
const COLOR_GOLD := Color("#d7a84a")
const COLOR_TEXT := Color("#f0f2f8")
const COLOR_MUTED := Color("#a9a8bf")
const STARTUP_RESOURCE_PATHS: Array[String] = [
	"res://gameplay/physics/pool_simulation.gd",
	"res://ui/touch_scroll_container.gd",
	"res://assets/icons/midnight_runout_icon.png",
	"res://assets/environments/night_lounge.png",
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
var status_label: Label
var turn_label: Label
var group_label: Label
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
var _lan_keyboard_request_pending: bool = false
var _lan_room_code_label: Label
var selected_match_difficulty: StringName = &"normal"
var _selected_difficulty_active := false
var story_match_active := false
var tournament_match_active := false
var career_match_active := false
var career_watch_active := false
var career_match_assumed := false
var career_training_active := false
var career_underground_active := false
var _tournament_automated_test := false
var _editor_story_unlock_all := false
var _customization_back_to_career := false

func _ready() -> void:
	await _start_global_preload()
	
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
	if launch_args.has("visual-test-menu") or launch_args.has("--visual-test-menu"):
		show_main_menu()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-settings") or launch_args.has("--visual-test-settings"):
		show_main_menu()
		show_settings()
		screen = &"settings"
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
		LoadingManager.show_context_preview(&"club")
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-career") or launch_args.has("--visual-test-career"):
		CareerManager.persistence_enabled = false
		CareerManager.state = CareerManager._default_state()
		CareerManager.create_career("Clube Aurora")
		show_career_hub()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-career-pre-match") or launch_args.has("--visual-test-career-pre-match"):
		CareerManager.persistence_enabled = false
		CareerManager.state = CareerManager._default_state()
		CareerManager.create_career("Clube Aurora")
		show_career_pre_match()
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-career-negotiation") or launch_args.has("--visual-test-career-negotiation"):
		CareerManager.persistence_enabled = false
		CareerManager.state = CareerManager._default_state()
		CareerManager.create_career("Clube Aurora")
		CareerManager.state["career_credits"] = 5000000
		CareerManager.state.club["money"] = 5000000
		show_career_section("market")
		for candidate: Dictionary in CareerManager.state.market:
			if String(candidate.get("transfer_status", "")) == "transfer":
				_show_career_transfer_negotiation(String(candidate.id))
				break
		await _capture_visual_if_requested(launch_args)
		return
	if launch_args.has("visual-test-career-bet-selector") or launch_args.has("--visual-test-career-bet-selector"):
		CareerManager.persistence_enabled = false
		CareerManager.state = CareerManager._default_state()
		CareerManager.create_career("Clube Aurora")
		show_career_section("underground")
		var opponents: Array[Dictionary] = CareerManager.underground_opponents()
		if not opponents.is_empty():
			_show_career_underground_bet(String(opponents[0].id))
		await _capture_visual_if_requested(launch_args)
		return
	var classic_club_visual: bool = launch_args.has("visual-test-career-club-classic") or launch_args.has("--visual-test-career-club-classic")
	var sporting_club_visual: bool = launch_args.has("visual-test-career-club-sporting") or launch_args.has("--visual-test-career-club-sporting")
	if launch_args.has("visual-test-career-club") or launch_args.has("--visual-test-career-club") or classic_club_visual or sporting_club_visual:
		CareerManager.persistence_enabled = false
		CareerManager.state = CareerManager._default_state()
		CareerManager.create_career("Clube Aurora")
		CareerManager.state["career_credits"] = 650000
		CareerManager.state["reputation"] = 46
		var visual_facilities: Dictionary = CareerManager.state.club.facilities
		for visual_facility: String in ["arena", "training", "office", "player_area", "workshop", "analysis", "trophy_room"]:
			visual_facilities[visual_facility] = 2 if visual_facility in ["arena", "training", "office"] else 1
		CareerManager.state.club["facilities"] = visual_facilities
		CareerManager.state["trophies"] = [{"season":1, "competition":"Copa Regional", "type":"tournament"}, {"season":2, "competition":"Liga Paulista", "type":"league"}]
		CareerManager.state["sponsor_offers"] = CareerSponsorManager.available_offers(46, 2)
		CareerSponsorManager.sign(CareerManager.state, "carbon_cue")
		CareerTrainingManager.schedule_team(CareerManager.state, "strategy", "balanced")
		CareerClubManager.start_upgrade(CareerManager.state, "recovery")
		if classic_club_visual or sporting_club_visual:
			CareerManager.state["reputation"] = 92
			for advanced_facility: String in CareerClubManager.FACILITIES:
				CareerManager.state.club.facilities[advanced_facility] = 4
			CareerClubManager.update_development(CareerManager.state)
			CareerManager.state.club["development_stage"] = 8
			CareerManager.state.club["level"] = 8
			CareerClubOperations.normalize_state(CareerManager.state)
			CareerManager.state.club_business["architecture_style"] = "classic" if classic_club_visual else "sporting"
		CareerClubManager.update_development(CareerManager.state)
		show_career_section("club")
		await _capture_visual_if_requested(launch_args)
		return
	for career_visual in ["club_shop", "club_bar", "club_staff", "club_events", "training", "market", "competitions", "calendar", "ranking", "underground", "history", "finances", "news"]:
		if launch_args.has("visual-test-career-%s" % career_visual) or launch_args.has("--visual-test-career-%s" % career_visual):
			CareerManager.persistence_enabled = false
			CareerManager.state = CareerManager._default_state()
			CareerManager.create_career("Clube Aurora")
			if career_visual in ["club_shop", "club_bar", "club_staff", "club_events"]:
				CareerManager.state["career_credits"] = 280000
				for business_facility: String in ["arena", "reception", "bar", "shop", "storage", "office", "events"]:
					CareerManager.state.club.facilities[business_facility] = 2
				CareerClubOperations.normalize_state(CareerManager.state)
				for product_id: String in CareerClubCommerce.PRODUCTS:
					if CareerClubCommerce.is_unlocked(CareerManager.state, product_id):
						CareerClubCommerce.restock(CareerManager.state, product_id, 8)
				CareerClubOperations.simulate_day(CareerManager.state, 9)
			elif career_visual == "training":
				CareerManager.state.club.facilities["training"] = 2
				CareerTrainingManager.schedule_team(CareerManager.state, "strategy", "balanced")
			show_career_section(career_visual)
			await _capture_visual_if_requested(launch_args)
			return
	if launch_args.has("career-integration-smoke") or launch_args.has("--career-integration-smoke"):
		await _run_career_integration_smoke()
		return
	if launch_args.has("club-ui-smoke") or launch_args.has("--club-ui-smoke"):
		await _run_club_ui_smoke()
		return
	if launch_args.has("club-reload-smoke") or launch_args.has("--club-reload-smoke"):
		await _run_club_reload_smoke()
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
	if launch_args.has("visual-test-ball-in-hand") or launch_args.has("--visual-test-ball-in-hand"):
		show_match()
		_prepare_static_visual_match_turn()
		game.controls_locked = false
		game.rules.current_player = 0
		game.ball_in_hand = true
		game._opening_placement_active = false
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
	if launch_args.has("visual-test-shop") or launch_args.has("--visual-test-shop"):
		show_shop()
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

func _start_global_preload() -> void:
	await LoadingManager.preload_resources(STARTUP_RESOURCE_PATHS, &"default")

func _prepare_static_visual_match_turn() -> void:
	game._ai_analysis_token += 1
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
	image.save_png("res://.tooling/capture-%s.png" % String(screen))
	get_tree().quit()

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
	if _screen_transition_tween != null and _screen_transition_tween.is_valid():
		_screen_transition_tween.kill()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	game = null
	modal = null
	pull_label = null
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
	_lan_status_label = null
	_lan_address_input = null
	_lan_keyboard_request_pending = false
	var background := TextureRect.new()
	background.texture = BACKDROP
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.018, 0.055, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var glow_left := ColorRect.new()
	glow_left.color = Color(0.12, 0.02, 0.28, 0.28)
	glow_left.position = Vector2.ZERO
	glow_left.size = Vector2(260, 10000)
	glow_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow_left)
	var glow_right := ColorRect.new()
	glow_right.color = Color(0.0, 0.35, 0.45, 0.16)
	glow_right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	glow_right.offset_left = -190.0
	glow_right.offset_right = 0.0
	glow_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow_right)
	safe_root = MarginContainer.new()
	safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# A simulação possui sprites filhos com z local positivo. Reservar uma camada
	# explícita para o HUD impede que bolas ou tacos atravessem qualquer controle.
	safe_root.z_index = 10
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
	_animate_screen_in.call_deferred(_screen_transition_revision)

func _animate_screen_in(revision: int) -> void:
	if revision != _screen_transition_revision or safe_root == null or not is_instance_valid(safe_root):
		return
	var transition_overlay: ColorRect = _screen_transition_overlay
	if transition_overlay == null or not is_instance_valid(transition_overlay):
		return
	var quality: StringName = _screen_transition_quality()
	var duration: float = 0.16 if quality == &"low" else (0.22 if quality == &"medium" else 0.26)
	var travel: float = 6.0 if quality == &"low" else (11.0 if quality == &"medium" else 15.0)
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

func _is_compact_layout() -> bool:
	return MOBILE_UI_POLICY.is_compact(get_viewport_rect().size)

func _responsive_menu_columns() -> int:
	return MOBILE_UI_POLICY.menu_columns(DisplayServer.window_get_size())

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
	menu_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe_root.add_child(menu_scroll)
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 8)
	menu_scroll.add_child(root_box)
	var top_bar := HBoxContainer.new()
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
	title_box.add_child(_label(GAME_TITLE, 24 if compact_layout else 30, COLOR_TEXT))
	title_box.add_child(_label("NIGHT CIRCUIT  /  TEMPORADA 01", 11, COLOR_CYAN))
	top_bar.add_child(_currency_chip())
	top_bar.add_child(_button("OFICINA", show_shop, false, 132))
	top_bar.add_child(_button("AJUSTES", show_settings, false, 132))

	var district_progress := GameContent.region_progress(current_region, SaveService.data.defeated_npcs)
	var menu_heading := HBoxContainer.new()
	root_box.add_child(menu_heading)
	var play_title := _label("JOGAR AGORA", 26, COLOR_TEXT)
	play_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_heading.add_child(play_title)
	menu_heading.add_child(_label("Escolha uma experiência", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	var menu_grid := GridContainer.new()
	menu_grid.name = "MainMenuGrid"
	menu_grid.columns = _responsive_menu_columns()
	menu_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_grid.add_theme_constant_override("h_separation", 12)
	menu_grid.add_theme_constant_override("v_separation", 12)
	root_box.add_child(menu_grid)
	var menu_actions: Array = [
		["MODO HISTÓRIA  ›\n%s  •  %d/10 RIVAIS" % [String(current_region.name).to_upper(), district_progress], show_story_entry, true],
		["PARTIDA RÁPIDA  ›\n%s  •  %s" % [String(current_region.room), String(current_npc.name)], show_quick_match_setup, false],
		["PRÁTICA LIVRE  ›\nMira, força, efeito e controle", func() -> void: _start_region_match(current_region, true), false],
		["MODOS ESPECIAIS  ›\nOito desafios competitivos", show_modes, false],
		["TORNEIO  ›\nGrupos, mata-mata e final", show_tournament, true],
		["CARREIRA — TREINADOR  ›\nConstrua seu clube", show_career_hub, true],
		["VERSUS ONLINE  ›\nMatchmaking e salas EOS", show_lan_lobby, true],
	]
	for menu_action in menu_actions:
		var action: Callable = menu_action[1]
		var menu_button := _button(String(menu_action[0]), action, bool(menu_action[2]))
		menu_button.custom_minimum_size.y = 64 if compact_layout else 88
		menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		menu_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		menu_grid.add_child(menu_button)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	root_box.add_child(bottom)
	bottom.add_child(_button("CRÉDITOS", show_credits, false, 150))
	bottom.add_child(_button("SAIR", show_quit_confirmation, false, 150))

func show_quick_match_setup() -> void:
	screen = &"quick_match_setup"
	_clear_screen()
	var compact_layout := _is_compact_layout()
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe_root.add_child(scroll)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 14)
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(root_box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	root_box.add_child(top)
	top.add_child(_button("‹  MENU", show_main_menu, false, 130))
	var heading := _label("PARTIDA RÁPIDA", 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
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
	career_watch_active = false
	career_training_active = false
	career_underground_active = false
	_clear_screen()
	if not CareerManager.has_career():
		_show_career_welcome()
		return
	if not Dictionary(CareerManager.state.get("pending_match", {})).is_empty():
		CareerManager.recover_interrupted_match()
	if not Dictionary(CareerManager.state.get("training_session", {})).is_empty():
		CareerManager.recover_interrupted_training()
	var summary := CareerManager.summary()
	var root := _career_screen_root("CARREIRA — TREINADOR", show_main_menu)
	var club: Dictionary = summary.club
	var season: Dictionary = summary.season
	var athlete: Dictionary = summary.athlete
	var match_data: Dictionary = summary.match
	var overview := _panel()
	root.add_child(overview)
	var overview_box := VBoxContainer.new()
	overview_box.add_theme_constant_override("separation", 9)
	overview.add_child(overview_box)
	overview_box.add_child(_label("%s  •  NÍVEL %d" % [String(club.name).to_upper(), int(club.level)], 24, COLOR_GOLD))
	overview_box.add_child(_label("TEMPORADA %d  •  %s  •  SEMANA %d" % [int(season.number), String(season.competition).to_upper(), int(season.week)], 13, COLOR_CYAN))
	var metrics := GridContainer.new()
	metrics.columns = _responsive_menu_columns()
	metrics.add_theme_constant_override("separation", 18)
	overview_box.add_child(metrics)
	metrics.add_child(_career_metric("CRÉDITOS", "€ %s" % _format_number(int(summary.credits))))
	metrics.add_child(_career_metric("REPUTAÇÃO", "%d / 100" % int(summary.reputation)))
	metrics.add_child(_career_metric("TORCIDA", "%d / 100" % int(summary.fan_reputation)))
	metrics.add_child(_career_metric("RANKING", "#%d" % int(Dictionary(summary.ranking).position)))
	metrics.add_child(_career_metric("LIGA", "%dV  %dD  •  %dPTS" % [int(season.league_wins), int(season.league_losses), int(season.points)]))
	if not match_data.is_empty():
		var next_panel := _panel()
		root.add_child(next_panel)
		var next_box := VBoxContainer.new()
		next_box.add_theme_constant_override("separation", 8)
		next_panel.add_child(next_box)
		next_box.add_child(_label("PRÓXIMO JOGO  •  SEMANA %d" % int(match_data.week), 13, COLOR_CYAN))
		next_box.add_child(_label("%s  ×  %s" % [String(athlete.name), String(Dictionary(match_data.opponent).name)], 25, COLOR_TEXT))
		next_box.add_child(_label("%s  •  %s" % [String(match_data.opponent_club), String(match_data.competition)], 14, COLOR_MUTED))
		next_box.add_child(_label("%s  •  melhor de %d frames" % [String(match_data.stage), int(Dictionary(match_data.rules).get("best_of", 7))], 12, COLOR_CYAN))
		next_box.add_child(_button("PREPARAR PARTIDA  →", show_career_pre_match, true))
	else:
		root.add_child(_label("Calendário concluído. A próxima temporada será criada após o fechamento.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var nav := GridContainer.new()
	nav.name = "CareerNavigationGrid"
	nav.columns = _responsive_menu_columns()
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_theme_constant_override("h_separation", 10)
	nav.add_theme_constant_override("v_separation", 10)
	root.add_child(nav)
	var round_results: Array = summary.get("round_results", [])
	if not round_results.is_empty():
		root.add_child(_label("ÚLTIMA RODADA  •  TODOS OS RESULTADOS", 17, COLOR_GOLD))
		for round_match: Dictionary in round_results:
			var home_club: Dictionary = CareerSeasonManager.club_by_id(season, String(round_match.get("club_a_id", "")))
			var away_club: Dictionary = CareerSeasonManager.club_by_id(season, String(round_match.get("club_b_id", "")))
			var round_result: Dictionary = round_match.get("result", {})
			root.add_child(_label("%s  %d × %d  %s" % [String(home_club.get("short", "CLU")), int(round_result.get("club_a_frames", 0)), int(round_result.get("club_b_frames", 0)), String(away_club.get("short", "CLU"))], 13, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var sections := [
		["CLUBE", "club"], ["ELENCO", "squad"], ["MERCADO", "market"], ["TREINAMENTO", "training"],
		["ACADEMIA", "academy"], ["COMPETIÇÕES", "competitions"], ["RANKING", "ranking"], ["PATROCINADORES", "sponsors"],
		["CALENDÁRIO", "calendar"], ["CLANDESTINO", "underground"], ["HISTÓRICO", "history"], ["LOJA OFICIAL", "official_shop"],
		["NOTÍCIAS", "news"], ["FINANÇAS", "finances"],
	]
	for section_data in sections:
		var section_button := _button(String(section_data[0]), Callable(self, "show_career_section").bind(String(section_data[1])), false, 190)
		section_button.custom_minimum_size.y = 68
		section_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_child(section_button)
	_enforce_career_touch_targets(root)

func _show_career_welcome() -> void:
	var center := VBoxContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center.position = Vector2(-340, -250)
	center.size = Vector2(680, 500)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 18)
	safe_root.add_child(center)
	center.add_child(_label("MODO CARREIRA", 16, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	center.add_child(_label("COMECE COM QUASE NADA.\nCONSTRUA UM CAMPEÃO.", 38, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var copy := _label("Administre um clube pequeno, forme atletas, conquiste patrocinadores e alcance o Campeonato Mundial. A carreira usa créditos próprios; moeda premium é apenas cosmética.", 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center.add_child(copy)
	center.add_child(_button("CRIAR CLUBE AURORA", _create_default_career, true, 280))
	center.add_child(_button("‹  MENU PRINCIPAL", show_main_menu, false, 240))
	_enforce_career_touch_targets(center)

func _create_default_career() -> void:
	if CareerManager.create_career("Clube Aurora"):
		show_career_hub.call_deferred()

func _career_screen_root(title_text: String, back_action: Callable) -> VBoxContainer:
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe_root.add_child(scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 14)
	scroll.add_child(root)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	root.add_child(top)
	var back_button := _button("‹  VOLTAR", back_action, false, 130)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back_button)
	var title := _label(title_text, 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var state_credits := int(CareerManager.state.get("career_credits", 0)) if CareerManager.has_career() else 0
	top.add_child(_label("€ %s" % _format_number(state_credits), 19, COLOR_GOLD, HORIZONTAL_ALIGNMENT_RIGHT))
	return root

func _career_metric(title_text: String, value_text: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_label(title_text, 11, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(value_text, 19, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	return box

func _format_number(value: int) -> String:
	var text := str(absi(value))
	var index := text.length() - 3
	while index > 0:
		text = text.insert(index, ".")
		index -= 3
	return ("-" if value < 0 else "") + text

func _amount_selector(parent: VBoxContainer, title_text: String, minimum: int, maximum: int, selected: int, step: int, prefix: String = "€ ") -> Dictionary:
	var safe_step: int = maxi(1, step)
	var safe_maximum: int = maxi(minimum, maximum)
	var selected_value: int = clampi(selected, minimum, safe_maximum)
	var panel := _panel()
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	box.add_child(_label(title_text, 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var selected_label := _label("%s%s" % [prefix, _format_number(selected_value)], 24, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(selected_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = safe_maximum
	slider.step = safe_step
	slider.value = selected_value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(260, 54)
	var minus := _button("−", func() -> void: slider.value = maxf(slider.min_value, slider.value - safe_step), false, 68)
	var plus := _button("+", func() -> void: slider.value = minf(slider.max_value, slider.value + safe_step), true, 68)
	row.add_child(minus)
	row.add_child(slider)
	row.add_child(plus)
	var limits := _label("MÍN. %s%s     •     PASSO %s%s     •     MÁX. %s%s" % [prefix, _format_number(minimum), prefix, _format_number(safe_step), prefix, _format_number(safe_maximum)], 11, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(limits)
	slider.value_changed.connect(func(value: float) -> void: selected_label.text = "%s%s" % [prefix, _format_number(roundi(value))])
	return {"slider":slider, "label":selected_label, "minus":minus, "plus":plus}

func _career_advance_day() -> void:
	var notifications: Array[Dictionary] = CareerManager.advance_career_day(1)
	if notifications.is_empty():
		_show_career_message("DIA %d" % CareerTransferManager.current_day(CareerManager.state), "A rotina do clube avançou sem ocorrências importantes. Treinos, obras e negociações continuam na agenda.", Callable(self, "show_career_section").bind("calendar"))
		return
	var lines: Array[String] = []
	for agenda_notice: Dictionary in notifications:
		lines.append("%s\n%s" % [String(agenda_notice.title), String(agenda_notice.body)])
	_show_career_message("ATUALIZAÇÃO DA AGENDA" if notifications.size() == 1 else "%d ATUALIZAÇÕES DA AGENDA" % notifications.size(), "\n\n".join(lines), Callable(self, "show_career_section").bind("calendar"))

func show_career_section(section: String) -> void:
	if not CareerManager.has_career():
		show_career_hub()
		return
	if section in ["squad", "market", "academy", "underground"]:
		await LoadingManager.preload_resources(NPC_RESOURCE_PATHS, &"club")
	screen = StringName("career_%s" % section)
	_clear_screen()
	if section == "official_shop":
		_customization_back_to_career = true
		show_shop("", true)
		return
	var titles := {"club":"CLUBE", "club_shop":"LOJA DO CLUBE", "club_bar":"BAR DO CLUBE", "club_staff":"EQUIPE DO CLUBE", "club_events":"EVENTOS DO CLUBE", "squad":"ELENCO", "market":"MERCADO", "training":"TREINAMENTO", "academy":"ACADEMIA DE JOVENS", "competitions":"COMPETIÇÕES", "ranking":"RANKINGS", "sponsors":"PATROCINADORES", "calendar":"CALENDÁRIO", "underground":"CIRCUITO CLANDESTINO", "history":"HISTÓRICO", "news":"NOTÍCIAS", "finances":"FINANÇAS"}
	var root := _career_screen_root(String(titles.get(section, "CARREIRA")), show_career_hub)
	match section:
		"club": _populate_career_club(root)
		"club_shop": _populate_career_club_shop(root, "shop")
		"club_bar": _populate_career_club_shop(root, "bar")
		"club_staff": _populate_career_club_staff(root)
		"club_events": _populate_career_club_events(root)
		"squad": _populate_career_squad(root)
		"market": _populate_career_market(root)
		"training": _populate_career_training(root)
		"academy": _populate_career_academy(root)
		"competitions": _populate_career_competitions(root)
		"calendar": _populate_career_calendar(root)
		"ranking": _populate_career_ranking(root)
		"underground": _populate_career_underground(root)
		"history": _populate_career_history(root)
		"sponsors": _populate_career_sponsors(root)
		"news": _populate_career_news(root)
		"finances": _populate_career_finances(root)
		_: root.add_child(_label("Seção indisponível.", 16, COLOR_MUTED))
	_enforce_career_touch_targets(root)

func _populate_career_club(root: VBoxContainer) -> void:
	var club: Dictionary = CareerManager.state.club
	CareerClubOperations.normalize_state(CareerManager.state)
	var dashboard: BoxContainer
	var navigation: Container
	if get_viewport_rect().size.x >= 960.0:
		dashboard = HBoxContainer.new()
		var side_navigation := VBoxContainer.new()
		side_navigation.custom_minimum_size.x = 176.0
		navigation = side_navigation
	else:
		dashboard = VBoxContainer.new()
		var compact_navigation := GridContainer.new()
		compact_navigation.columns = 3
		navigation = compact_navigation
	dashboard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dashboard.add_theme_constant_override("separation", 12)
	root.add_child(dashboard)
	navigation.add_theme_constant_override("separation", 6)
	dashboard.add_child(navigation)
	var environment: CareerClubEnvironment = CAREER_CLUB_ENVIRONMENT.instantiate()
	navigation.add_child(_button("VISÃO GERAL", Callable(environment, "show_overview"), true, 150))
	navigation.add_child(_button("INSTALAÇÕES", Callable(environment, "show_all_facilities"), false, 150))
	navigation.add_child(_button("LOJA", Callable(self, "show_career_section").bind("club_shop"), false, 150))
	navigation.add_child(_button("BAR", Callable(self, "show_career_section").bind("club_bar"), false, 150))
	navigation.add_child(_button("FINANÇAS", Callable(self, "show_career_section").bind("finances"), false, 150))
	navigation.add_child(_button("FUNCIONÁRIOS", Callable(self, "show_career_section").bind("club_staff"), false, 150))
	navigation.add_child(_button("EVENTOS", Callable(self, "show_career_section").bind("club_events"), false, 150))
	dashboard.add_child(environment)
	environment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	environment.facility_upgrade_requested.connect(_career_upgrade_facility)
	environment.facility_manage_requested.connect(_career_manage_facility)
	environment.configure(CareerManager.state)
	var customers: Dictionary = CareerManager.state.club_business.customers
	var last_report: Dictionary = Dictionary(Array(CareerManager.state.club_business.reports)[0]) if not Array(CareerManager.state.club_business.reports).is_empty() else {}
	var metrics := GridContainer.new()
	metrics.columns = 4 if get_viewport_rect().size.x >= 820.0 else 2
	metrics.add_theme_constant_override("h_separation", 8)
	metrics.add_theme_constant_override("v_separation", 8)
	root.add_child(metrics)
	metrics.add_child(_career_club_metric("CLIENTES HOJE", str(int(customers.get("last_visitors", 0))), "capacidade e movimento"))
	metrics.add_child(_career_club_metric("RECEITA", "+€ %s" % _format_number(int(last_report.get("revenue", 0))), "último dia"))
	metrics.add_child(_career_club_metric("SATISFAÇÃO", "%.0f%%" % float(customers.get("satisfaction", 0.0)), "fidelidade %.0f%%" % float(customers.get("loyalty", 0.0))))
	metrics.add_child(_career_club_metric("PRESTÍGIO", "%d/100" % int(club.get("prestige", 0)), String(club.get("city", "Brasil"))))
	var upcoming: Dictionary = CareerManager.next_match()
	if not upcoming.is_empty():
		root.add_child(_label("PRÓXIMA  •  %s × %s  •  %s" % [String(club.name), String(upcoming.opponent_club), String(upcoming.stage)], 13, COLOR_TEXT))
	var board: Dictionary = CareerManager.state.get("board", {})
	root.add_child(_label("DIRETORIA  •  %s  •  CONFIANÇA %d/100  •  REPUTAÇÃO DO TREINADOR %d/100" % [CareerBoardManager.status_label(board).to_upper(), int(board.get("confidence", 55)), int(CareerManager.state.get("coach_reputation", 5))], 15, COLOR_CYAN))
	for objective: Dictionary in board.get("objectives", []):
		var objective_color: Color = Color("#63e6a5") if bool(objective.get("completed", false)) else (COLOR_TEXT if bool(objective.get("mandatory", false)) else COLOR_MUTED)
		root.add_child(_label("%s  %s  •  %d/%d%s" % ["✓" if bool(objective.get("completed", false)) else "○", String(objective.label), int(objective.progress), int(objective.target), "  •  OPCIONAL" if not bool(objective.get("mandatory", false)) else ""], 13, objective_color))
	for decision: Dictionary in CareerManager.state.get("club_decisions", []):
		var decision_panel := _panel()
		root.add_child(decision_panel)
		var decision_box := VBoxContainer.new()
		decision_box.add_theme_constant_override("separation", 8)
		decision_panel.add_child(decision_box)
		decision_box.add_child(_label(String(decision.title).to_upper(), 18, COLOR_GOLD))
		var decision_body := _label(String(decision.body), 13, COLOR_TEXT)
		decision_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		decision_box.add_child(decision_body)
		for choice: Dictionary in decision.get("choices", []):
			decision_box.add_child(_button(String(choice.label), Callable(self, "_career_respond_club_decision").bind(String(decision.id), String(choice.id)), false))
	if int(club.get("development_stage", 1)) >= 6:
		root.add_child(_label("IDENTIDADE ARQUITETÔNICA", 20, COLOR_GOLD))
		var architecture_grid := GridContainer.new()
		architecture_grid.columns = 3 if get_viewport_rect().size.x >= 760.0 else 1
		architecture_grid.add_theme_constant_override("h_separation", 8)
		architecture_grid.add_theme_constant_override("v_separation", 8)
		root.add_child(architecture_grid)
		var active_architecture: String = String(CareerManager.state.club_business.get("architecture_style", "modern"))
		for architecture_id: String in CareerClubOperations.ARCHITECTURES:
			var architecture: Dictionary = CareerClubOperations.ARCHITECTURES[architecture_id]
			var architecture_button: Button = _button(String(architecture.label).to_upper(), Callable(self, "_career_set_club_architecture").bind(architecture_id), architecture_id == active_architecture, 210)
			architecture_button.tooltip_text = String(architecture.description)
			architecture_grid.add_child(architecture_button)
	for project: Dictionary in CareerClubManager.upcoming_projects(CareerManager.state):
		root.add_child(_label("🚧  %s  •  nível %d  •  entrega dia %d" % [String(project.label), int(project.target_level), int(project.completion_day)], 14, Color("#f2c84b")))
	if Array(CareerManager.state.get("trophies", [])).is_empty():
		root.add_child(_label("SALA DE TROFÉUS  •  Ainda vazia", 16, COLOR_MUTED))
	else:
		root.add_child(_label("SALA DE TROFÉUS", 18, COLOR_GOLD))
		for trophy: Dictionary in CareerManager.state.trophies:
			root.add_child(_label("🏆  %s  •  Temporada %d" % [String(trophy.competition), int(trophy.season)], 15, COLOR_TEXT))

func _career_upgrade_facility(facility_id: String) -> void:
	var result := CareerManager.upgrade_club(facility_id)
	_show_career_message("OBRA INICIADA" if bool(result.get("ok", false)) else "NÃO FOI POSSÍVEL", "Entrega prevista para o dia %d. Trabalhadores e andaimes já aparecem no ambiente." % int(result.get("completion_day", 0)) if bool(result.get("ok", false)) else String(result.get("reason", "Erro")), Callable(self, "show_career_section").bind("club"))

func _career_manage_facility(facility_id: String) -> void:
	if facility_id == "bar":
		show_career_section("club_bar")
	elif facility_id == "shop":
		show_career_section("club_shop")
	elif facility_id == "training":
		show_career_section("training")
	elif facility_id == "events":
		show_career_section("club_events")
	else:
		var definition: Dictionary = CareerClubManager.FACILITIES.get(facility_id, {})
		_show_career_message(String(definition.get("label", "INSTALAÇÃO")).to_upper(), String(definition.get("benefit", "Área integrada ao clube.")), Callable(self, "show_career_section").bind("club"))

func _career_club_metric(title_text: String, value_text: String, detail_text: String) -> PanelContainer:
	var panel: PanelContainer = _panel()
	panel.custom_minimum_size = Vector2(190, 96)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	box.add_child(_label(title_text, 11, COLOR_MUTED))
	box.add_child(_label(value_text, 22, COLOR_GOLD))
	box.add_child(_label(detail_text, 11, COLOR_CYAN))
	return panel

func _career_department_hero(root: VBoxContainer, department_id: String, eyebrow: String, title_text: String, detail_text: String) -> void:
	var hero := PanelContainer.new()
	hero.custom_minimum_size.y = 250.0 if get_viewport_rect().size.x >= 720.0 else 205.0
	hero.clip_contents = true
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hero_style := StyleBoxFlat.new()
	hero_style.bg_color = Color("#090b18")
	hero_style.border_color = Color(COLOR_CYAN, 0.56)
	hero_style.set_border_width_all(1)
	hero_style.set_corner_radius_all(18)
	hero.add_theme_stylebox_override("panel", hero_style)
	root.add_child(hero)

	var canvas := Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.clip_contents = true
	hero.add_child(canvas)

	var visual := TextureRect.new()
	visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	visual.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	visual.modulate = Color(0.82, 0.86, 0.92, 1.0)
	canvas.add_child(visual)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color(0.008, 0.012, 0.035, 0.34)
	canvas.add_child(shade)

	var caption_shade := ColorRect.new()
	caption_shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	caption_shade.offset_top = -94.0
	caption_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_shade.color = Color(0.008, 0.012, 0.035, 0.88)
	canvas.add_child(caption_shade)

	var caption := VBoxContainer.new()
	caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_left = 22.0
	caption.offset_top = -82.0
	caption.offset_right = -22.0
	caption.offset_bottom = -14.0
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_constant_override("separation", 2)
	canvas.add_child(caption)
	caption.add_child(_label(eyebrow, 11, COLOR_CYAN))
	caption.add_child(_label(title_text, 25, COLOR_TEXT))
	var detail := _label(detail_text, 12, COLOR_GOLD)
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail.tooltip_text = detail_text
	caption.add_child(detail)

	var visual_path: String = String(CLUB_DEPARTMENT_VISUALS.get(department_id, ""))
	if not visual_path.is_empty():
		_load_career_department_visual.call_deferred(visual_path, visual, StringName(department_id))

func _load_career_department_visual(path: String, target: TextureRect, context: StringName) -> void:
	var resource: Resource = await LoadingManager.load_resource(path, context)
	if resource is not Texture2D or not is_instance_valid(target):
		return
	var texture := resource as Texture2D
	target.texture = texture
	LoadingManager.register_context_backdrop(context, texture)

func _career_set_club_architecture(architecture_id: String) -> void:
	CareerManager.set_club_architecture(architecture_id)
	show_career_section.call_deferred("club")

func _career_respond_club_decision(decision_id: String, choice_id: String) -> void:
	var result := CareerManager.respond_club_decision(decision_id, choice_id)
	_show_career_message("DECISÃO REGISTRADA" if bool(result.get("ok", false)) else "DECISÃO INDISPONÍVEL", String(result.get("result", result.get("reason", "Não foi possível registrar."))), Callable(self, "show_career_section").bind("club"))

func _populate_career_club_shop(root: VBoxContainer, channel_filter: String = "") -> void:
	CareerClubCommerce.normalize_state(CareerManager.state)
	var inventory: Dictionary = CareerManager.state.club_business.inventory
	var last_report: Dictionary = Dictionary(Array(CareerManager.state.club_business.reports)[0]) if not Array(CareerManager.state.club_business.reports).is_empty() else {}
	var department_id := "shop" if channel_filter == "shop" else "bar"
	var facility_level: int = int(CareerManager.state.club.facilities.get(department_id, 0))
	var hero_detail := "NÍVEL %d  •  estoque físico %d itens  •  vendas ontem %d" % [facility_level, _career_department_stock(channel_filter), int(last_report.get("items", 0))]
	if channel_filter == "shop":
		_career_department_hero(root, "shop", "LOJA FÍSICA DO CLUBE", "VITRINE & PRO SHOP", hero_detail)
	else:
		var customers: Dictionary = CareerManager.state.club_business.customers
		hero_detail = "NÍVEL %d  •  satisfação %.0f%%  •  receita operacional € %s" % [facility_level, float(customers.get("satisfaction", 0.0)), _format_number(int(last_report.get("revenue", 0)))]
		_career_department_hero(root, "bar", "OPERAÇÃO DO CLUBE", "BAR & HOSPITALIDADE", hero_detail)
	root.add_child(_label("Defina preços, compre estoque e acompanhe a resposta de públicos diferentes. Estoque parado prende capital; preço agressivo reduz margem.", 14, COLOR_MUTED))
	var grid := GridContainer.new()
	grid.columns = _responsive_menu_columns()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	root.add_child(grid)
	for product_id: String in CareerClubCommerce.PRODUCTS:
		var definition: Dictionary = CareerClubCommerce.PRODUCTS[product_id]
		if not channel_filter.is_empty() and String(definition.channel) != channel_filter:
			continue
		var item: Dictionary = inventory[product_id]
		var unlocked: bool = CareerClubCommerce.is_unlocked(CareerManager.state, product_id)
		var analysis: Dictionary = CareerClubCommerce.price_analysis(CareerManager.state, product_id)
		var card := _panel()
		card.custom_minimum_size.y = 238
		grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 5)
		card.add_child(box)
		var channel_label: String = "LOJA" if String(definition.channel) == "shop" else "BAR"
		box.add_child(_label("%s  •  %s" % [String(definition.label).to_upper(), channel_label], 15, COLOR_GOLD if unlocked else COLOR_MUTED))
		if not unlocked:
			box.add_child(_label("BLOQUEADO  •  %s NÍVEL %d" % [String(definition.channel).to_upper(), int(definition.unlock)], 12, COLOR_MUTED))
			continue
		box.add_child(_label("ESTOQUE %d/%d  •  VENDAS ONTEM %d" % [int(item.stock), CareerClubCommerce.stock_capacity(CareerManager.state, product_id), int(item.last_sold)], 12, COLOR_TEXT))
		box.add_child(_label("CUSTO € %s  •  MERCADO € %s  •  MARGEM € %s" % [_format_number(int(analysis.cost)), _format_number(int(analysis.market)), _format_number(int(analysis.margin))], 11, COLOR_CYAN))
		box.add_child(_label("PREÇO € %s  •  DEMANDA %s  •  RECOMENDADO € %s–%s" % [_format_number(int(item.price)), String(analysis.demand).to_upper(), _format_number(int(analysis.recommended_min)), _format_number(int(analysis.recommended_max))], 11, COLOR_TEXT))
		var price_row := HBoxContainer.new()
		price_row.add_theme_constant_override("separation", 6)
		box.add_child(price_row)
		var step: int = maxi(1, roundi(float(definition.market) * 0.10))
		price_row.add_child(_button("− € %s" % _format_number(step), Callable(self, "_career_adjust_club_price").bind(product_id, -step), false, 90))
		price_row.add_child(_button("+ € %s" % _format_number(step), Callable(self, "_career_adjust_club_price").bind(product_id, step), false, 90))
		box.add_child(_button("REPOR 5  •  € %s" % _format_number(int(definition.cost) * 5), Callable(self, "_career_restock_club_product").bind(product_id, 5), true))

func _career_department_stock(channel_filter: String) -> int:
	var total := 0
	var inventory: Dictionary = CareerManager.state.club_business.inventory
	for product_id: String in CareerClubCommerce.PRODUCTS:
		var definition: Dictionary = CareerClubCommerce.PRODUCTS[product_id]
		if String(definition.channel) == channel_filter:
			total += int(Dictionary(inventory.get(product_id, {})).get("stock", 0))
	return total

func _career_adjust_club_price(product_id: String, delta: int) -> void:
	var current: int = int(CareerManager.state.club_business.inventory[product_id].price)
	CareerManager.set_club_product_price(product_id, current + delta)
	var channel: String = String(CareerClubCommerce.PRODUCTS.get(product_id, {}).get("channel", "shop"))
	show_career_section.call_deferred("club_bar" if channel == "bar" else "club_shop")

func _career_restock_club_product(product_id: String, quantity: int) -> void:
	var result: Dictionary = CareerManager.restock_club_product(product_id, quantity)
	var channel: String = String(CareerClubCommerce.PRODUCTS.get(product_id, {}).get("channel", "shop"))
	var target_section: String = "club_bar" if channel == "bar" else "club_shop"
	if bool(result.get("ok", false)):
		show_career_section.call_deferred(target_section)
	else:
		_show_career_message("REPOSIÇÃO INDISPONÍVEL", String(result.get("reason", "Não foi possível repor.")), Callable(self, "show_career_section").bind(target_section))

func _populate_career_club_staff(root: VBoxContainer) -> void:
	CareerClubOperations.normalize_state(CareerManager.state)
	root.add_child(_label("Contratações são graduais e opcionais. Cada profissional melhora uma área, mas adiciona custo diário permanente.", 14, COLOR_MUTED))
	for role_id: String in CareerClubOperations.STAFF_ROLES:
		var definition: Dictionary = CareerClubOperations.STAFF_ROLES[role_id]
		var member: Dictionary = CareerManager.state.club_business.staff[role_id]
		var panel := _panel()
		root.add_child(panel)
		var box := VBoxContainer.new()
		panel.add_child(box)
		box.add_child(_label("%s  •  %s" % [String(definition.label).to_upper(), "CONTRATADO" if bool(member.hired) else "VAGA ABERTA"], 16, COLOR_GOLD if bool(member.hired) else COLOR_TEXT))
		box.add_child(_label("%s  •  SALÁRIO € %s/dia  •  EXPERIÊNCIA %d/100  •  SATISFAÇÃO %d/100" % [String(definition.effect), _format_number(int(definition.salary) * int(member.level)), int(member.experience), int(member.satisfaction)], 12, COLOR_MUTED))
		if bool(member.hired):
			box.add_child(_button("ENCERRAR CONTRATO", Callable(self, "_career_dismiss_club_staff").bind(role_id), false))
		else:
			box.add_child(_button("CONTRATAR  •  € %s" % _format_number(int(definition.salary) * 5), Callable(self, "_career_hire_club_staff").bind(role_id), true))

func _career_hire_club_staff(role_id: String) -> void:
	var result: Dictionary = CareerManager.hire_club_staff(role_id)
	_show_career_message("CONTRATAÇÃO CONCLUÍDA" if bool(result.get("ok", false)) else "CONTRATAÇÃO INDISPONÍVEL", "A equipe do clube foi atualizada." if bool(result.get("ok", false)) else String(result.get("reason", "Não foi possível contratar.")), Callable(self, "show_career_section").bind("club_staff"))

func _career_dismiss_club_staff(role_id: String) -> void:
	CareerManager.dismiss_club_staff(role_id)
	show_career_section.call_deferred("club_staff")

func _populate_career_club_events(root: VBoxContainer) -> void:
	CareerClubOperations.normalize_state(CareerManager.state)
	root.add_child(_label("ESPECIALIZAÇÃO  •  %s" % String(CareerClubOperations.SPECIALIZATIONS[String(CareerManager.state.club_business.specialization)].label).to_upper(), 18, COLOR_GOLD))
	if int(CareerManager.state.club.get("development_stage", 1)) >= 6:
		var specialization_row := GridContainer.new()
		specialization_row.columns = _responsive_menu_columns()
		specialization_row.add_theme_constant_override("h_separation", 6)
		specialization_row.add_theme_constant_override("v_separation", 6)
		root.add_child(specialization_row)
		for specialization_id: String in CareerClubOperations.SPECIALIZATIONS:
			var specialization: Dictionary = CareerClubOperations.SPECIALIZATIONS[specialization_id]
			specialization_row.add_child(_button(String(specialization.label).replace("Clube ", "").to_upper(), Callable(self, "_career_set_club_specialization").bind(specialization_id), specialization_id == String(CareerManager.state.club_business.specialization), 105))
	else:
		root.add_child(_label("As especializações estratégicas são desbloqueadas no estágio 6.", 12, COLOR_MUTED))
	var pending: Array = CareerManager.state.club_business.pending_events
	if pending.is_empty():
		root.add_child(_label("NENHUMA DECISÃO PENDENTE", 18, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		root.add_child(_label("Oportunidades de fornecedores, comunidade, mídia e concorrência surgem de forma determinística conforme os dias avançam.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		for event: Dictionary in pending:
			var panel := _panel()
			root.add_child(panel)
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 8)
			panel.add_child(box)
			box.add_child(_label(String(event.title).to_upper(), 20, COLOR_GOLD))
			var body := _label(String(event.body), 14, COLOR_TEXT)
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(body)
			for choice: Dictionary in event.choices:
				box.add_child(_button(String(choice.label), Callable(self, "_career_respond_business_event").bind(String(event.id), String(choice.id)), true))
	var weekly: Dictionary = CareerClubOperations.weekly_summary(CareerManager.state)
	root.add_child(_label("RELATÓRIO DOS ÚLTIMOS %d DIAS" % int(weekly.days), 20, COLOR_GOLD))
	root.add_child(_label("RECEITA +€ %s  •  DESPESAS −€ %s  •  RESULTADO %s€ %s" % [_format_number(int(weekly.revenue)), _format_number(int(weekly.expenses)), "+" if int(weekly.net) >= 0 else "−", _format_number(absi(int(weekly.net)))], 15, COLOR_CYAN if int(weekly.net) >= 0 else Color("#ef6b7b")))
	root.add_child(_label("CLIENTES %d  •  ITENS VENDIDOS %d  •  PERDIDOS POR PREÇO %d" % [int(weekly.visitors), int(weekly.items), int(weekly.lost_to_price)], 13, COLOR_TEXT))
	if not String(weekly.best_product).is_empty():
		root.add_child(_label("MAIS VENDIDO  •  %s     ENCALHADO  •  %s" % [String(weekly.best_product), String(weekly.stalled_product)], 13, COLOR_MUTED))

func _career_respond_business_event(event_id: String, choice_id: String) -> void:
	var result: Dictionary = CareerManager.respond_club_business_event(event_id, choice_id)
	_show_career_message("DECISÃO REGISTRADA" if bool(result.get("ok", false)) else "DECISÃO INDISPONÍVEL", String(result.get("result", result.get("reason", "Não foi possível registrar."))), Callable(self, "show_career_section").bind("club_events"))

func _career_set_club_specialization(specialization_id: String) -> void:
	CareerManager.set_club_specialization(specialization_id)
	show_career_section.call_deferred("club_events")

func _populate_career_squad(root: VBoxContainer) -> void:
	for athlete: Dictionary in CareerManager.state.roster:
		var active := String(athlete.id) == String(CareerManager.state.active_athlete_id)
		var card := _panel()
		root.add_child(card)
		var box := VBoxContainer.new()
		card.add_child(box)
		box.add_child(_label("%s%s" % [String(athlete.name).to_upper(), "  •  TITULAR" if active else ""], 20, COLOR_GOLD if active else COLOR_TEXT))
		box.add_child(_label("%d anos  •  %s  •  OVR %d  •  POT %d  •  %s" % [int(athlete.age), String(athlete.nationality), int(athlete.overall), int(athlete.potential), String(athlete.personality).to_upper()], 13, COLOR_MUTED))
		box.add_child(_label("Precisão %d  •  Força %d  •  Efeito %d  •  Defesa %d  •  Posição %d  •  Energia %d" % [int(athlete.precision), int(athlete.power_control), int(athlete.spin), int(athlete.defense), int(athlete.get("positioning", athlete.strategy)), int(athlete.energy)], 14, COLOR_CYAN))
		box.add_child(_label("%dJ  %dV  %dD  •  FRAMES %d–%d  •  FORMA %d  •  MORAL %d" % [int(athlete.get("matches", 0)), int(athlete.get("wins", 0)), int(athlete.get("losses", 0)), int(athlete.get("frames_won", 0)), int(athlete.get("frames_lost", 0)), int(athlete.get("form", 70)), int(athlete.get("morale", 65))], 12, COLOR_TEXT))
		box.add_child(_label("VALOR € %s  •  SALÁRIO € %s/ANO  •  CONTRATO %dT  •  RANK #%d" % [_format_number(int(athlete.get("market_value", 0))), _format_number(int(athlete.get("salary", 0))), int(athlete.get("contract_seasons", 0)), int(athlete.get("ranking_position", 999))], 12, COLOR_GOLD))
		if not active:
			box.add_child(_button("DEFINIR COMO TITULAR", Callable(self, "_career_select_athlete").bind(String(athlete.id)), false))

func _career_select_athlete(athlete_id: String) -> void:
	CareerManager.select_athlete(athlete_id)
	show_career_section.call_deferred("squad")

func _populate_career_market(root: VBoxContainer) -> void:
	if Array(CareerManager.state.get("market", [])).is_empty():
		CareerManager.refresh_market()
	var market_context: Dictionary = CareerManager.state.get("market_context", {})
	var overview := _panel()
	root.add_child(overview)
	var overview_box := VBoxContainer.new()
	overview_box.add_theme_constant_override("separation", 9)
	overview.add_child(overview_box)
	var overview_title := HBoxContainer.new()
	overview_box.add_child(overview_title)
	var title := _label("CENTRAL DE TRANSFERÊNCIAS", 21, COLOR_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overview_title.add_child(title)
	overview_title.add_child(_label("JANELA %s  •  SEMANA %02d" % [String(market_context.get("window", "ABERTA")), int(Dictionary(CareerManager.state.season).get("week", 1))], 13, COLOR_CYAN, HORIZONTAL_ALIGNMENT_RIGHT))
	var market_metrics := GridContainer.new()
	market_metrics.columns = 4
	market_metrics.add_theme_constant_override("h_separation", 18)
	overview_box.add_child(market_metrics)
	market_metrics.add_child(_career_metric("ORÇAMENTO", "€ %s" % _format_number(int(CareerManager.state.career_credits))))
	market_metrics.add_child(_career_metric("FOLHA ANUAL", "€ %s" % _format_number(CareerTransferManager.squad_payroll(CareerManager.state))))
	market_metrics.add_child(_career_metric("ELENCO", "%d / 8" % Array(CareerManager.state.roster).size()))
	market_metrics.add_child(_career_metric("OBSERVADOS", "%d" % Array(CareerManager.state.get("shortlist", [])).size()))
	root.add_child(_label("Negociações usam apenas créditos da carreira. O custo total inclui taxa, agente e luvas; moeda premium nunca interfere.", 13, COLOR_MUTED))
	var toolbar := GridContainer.new()
	toolbar.columns = 2
	toolbar.add_theme_constant_override("h_separation", 10)
	root.add_child(toolbar)
	toolbar.add_child(_button("ATUALIZAR RELATÓRIOS", _career_refresh_market, false))
	toolbar.add_child(_button("AVANÇAR 1 DIA  •  DIA %d" % CareerTransferManager.current_day(CareerManager.state), _career_advance_day, true))
	var negotiations: Array[Dictionary] = CareerTransferManager.player_negotiations(CareerManager.state, false)
	if not negotiations.is_empty():
		root.add_child(_label("CENTRAL DE NEGOCIAÇÕES", 18, COLOR_GOLD))
		var negotiation_grid := GridContainer.new()
		negotiation_grid.columns = _responsive_menu_columns()
		negotiation_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		negotiation_grid.add_theme_constant_override("h_separation", 10)
		negotiation_grid.add_theme_constant_override("v_separation", 10)
		root.add_child(negotiation_grid)
		for negotiation: Dictionary in negotiations:
			var negotiation_card := _panel()
			negotiation_card.custom_minimum_size.y = 185
			negotiation_grid.add_child(negotiation_card)
			var negotiation_box := VBoxContainer.new()
			negotiation_box.add_theme_constant_override("separation", 6)
			negotiation_card.add_child(negotiation_box)
			var negotiated_athlete: Dictionary = negotiation.get("athlete", {})
			var displayed_offer: int = int(Dictionary(negotiation.get("player_offer", {})).get("fee", 0))
			var waiting_days: int = maxi(0, CareerTransferManager.current_day(CareerManager.state) - int(negotiation.get("waiting_since_day", CareerTransferManager.current_day(CareerManager.state))))
			negotiation_box.add_child(_label(String(negotiated_athlete.get("name", "Atleta")).to_upper(), 17, COLOR_TEXT))
			negotiation_box.add_child(_label(String(negotiation.get("club_name", "Sem clube")), 12, COLOR_MUTED))
			negotiation_box.add_child(_label("€ %s  •  %s" % [_format_number(displayed_offer), _career_negotiation_status(String(negotiation.get("status", "")))], 12, COLOR_CYAN))
			negotiation_box.add_child(_label("%d DIA(S) AGUARDANDO  •  RODADA %d/%d" % [waiting_days, int(negotiation.get("round", 0)) + int(negotiation.get("contract_round", 0)), CareerTransferManager.MAX_ROUNDS * 2], 11, COLOR_MUTED))
			negotiation_box.add_child(_button("ABRIR NEGOCIAÇÃO", Callable(self, "_show_career_transfer_negotiation").bind(String(negotiation.athlete_id)), true, 170))
	var incoming_offers: Array = CareerManager.state.get("transfer_offers", [])
	if not incoming_offers.is_empty():
		root.add_child(_label("PROPOSTAS RECEBIDAS", 18, COLOR_GOLD))
		var offers_grid := GridContainer.new()
		offers_grid.columns = _responsive_menu_columns()
		offers_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		offers_grid.add_theme_constant_override("h_separation", 10)
		offers_grid.add_theme_constant_override("v_separation", 10)
		root.add_child(offers_grid)
		for offer: Dictionary in incoming_offers:
			var offer_card := _panel()
			offer_card.custom_minimum_size.y = 170
			offer_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			offers_grid.add_child(offer_card)
			var offer_box := VBoxContainer.new()
			offer_box.add_theme_constant_override("separation", 7)
			offer_card.add_child(offer_box)
			offer_box.add_child(_label("OFERTA OFICIAL  •  %s" % String(offer.club).to_upper(), 12, COLOR_CYAN))
			offer_box.add_child(_label(String(offer.athlete_name), 21, COLOR_TEXT))
			offer_box.add_child(_label("€ %s  •  expira na semana %02d" % [_format_number(int(offer.value)), int(offer.expires_week)], 15, COLOR_GOLD))
			var offer_actions := HBoxContainer.new()
			offer_actions.add_theme_constant_override("separation", 8)
			offer_box.add_child(offer_actions)
			offer_actions.add_child(_button("RECUSAR", Callable(self, "_career_respond_transfer_offer").bind(String(offer.id), false), false, 110))
			offer_actions.add_child(_button("ACEITAR", Callable(self, "_career_respond_transfer_offer").bind(String(offer.id), true), true, 110))
	root.add_child(_label("ATLETAS MONITORADOS  •  %d RELATÓRIOS" % Array(CareerManager.state.market).size(), 18, COLOR_TEXT))
	var market_grid := GridContainer.new()
	market_grid.columns = _responsive_menu_columns()
	market_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	market_grid.add_theme_constant_override("h_separation", 12)
	market_grid.add_theme_constant_override("v_separation", 12)
	root.add_child(market_grid)
	for athlete: Dictionary in CareerManager.state.market:
		var card := _panel()
		card.custom_minimum_size.y = 355
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		market_grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		card.add_child(box)
		var athlete_header := HBoxContainer.new()
		box.add_child(athlete_header)
		var identity := VBoxContainer.new()
		identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		athlete_header.add_child(identity)
		identity.add_child(_label(String(athlete.name).to_upper(), 18, COLOR_TEXT))
		identity.add_child(_label("%d ANOS  •  %s" % [int(athlete.age), String(athlete.nationality).to_upper()], 11, COLOR_MUTED))
		var overall := _label("%d" % int(athlete.overall), 31, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		overall.custom_minimum_size.x = 54
		athlete_header.add_child(overall)
		box.add_child(_label("%s  •  %s" % [_career_transfer_status(String(athlete.transfer_status)), String(athlete.current_club).to_upper()], 12, COLOR_CYAN))
		box.add_child(_label("%s  •  %s" % [String(athlete.role).to_upper(), String(athlete.personality).to_upper()], 12, COLOR_MUTED))
		box.add_child(_label("OVR %d  •  POT %d  •  FORMA %d  •  CONS %d" % [int(athlete.overall), int(athlete.potential), int(athlete.form), int(athlete.consistency)], 12, COLOR_TEXT))
		box.add_child(_stat_bar("INTERESSE  %s" % _career_interest_label(int(athlete.interest)), float(athlete.interest) / 100.0))
		var quote := CareerManager.transfer_quote(String(athlete.id))
		box.add_child(_label("VALOR DE MERCADO  € %s" % _format_number(int(quote.get("market_value", 0))), 14, COLOR_GOLD))
		box.add_child(_label("FAIXA  € %s — € %s" % [_format_number(int(quote.get("minimum_fee", 0))), _format_number(int(quote.get("maximum_fee", 0)))], 11, COLOR_CYAN) if bool(quote.get("affordable", false)) else _label("MÍNIMO € %s  •  ORÇAMENTO INSUFICIENTE" % _format_number(int(quote.get("minimum_fee", 0))), 11, Color("#ff9d67")))
		box.add_child(_label("SALÁRIO  € %s/ANO  •  AGENTE  € %s" % [_format_number(int(quote.get("salary", 0))), _format_number(int(quote.get("agent_fee", 0)))], 11, COLOR_MUTED))
		box.add_child(_label("RELATÓRIO %d%% CONFIÁVEL" % int(athlete.scout_confidence), 11, COLOR_CYAN))
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 7)
		box.add_child(actions)
		actions.add_child(_button("★" if bool(athlete.shortlisted) else "☆", Callable(self, "_career_toggle_shortlist").bind(String(athlete.id)), bool(athlete.shortlisted), 62))
		actions.add_child(_button("NEGOCIAR", Callable(self, "_show_career_transfer_negotiation").bind(String(athlete.id)), bool(quote.get("affordable", false)), 145))
	root.add_child(_label("GESTÃO DE CONTRATOS", 18, COLOR_TEXT))
	var contracts := GridContainer.new()
	contracts.columns = _responsive_menu_columns()
	contracts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contracts.add_theme_constant_override("h_separation", 10)
	contracts.add_theme_constant_override("v_separation", 10)
	root.add_child(contracts)
	for roster_athlete: Dictionary in CareerManager.state.roster:
		var contract_card := _panel()
		contract_card.custom_minimum_size.y = 145
		contract_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contracts.add_child(contract_card)
		var contract_box := VBoxContainer.new()
		contract_card.add_child(contract_box)
		contract_box.add_child(_label(String(roster_athlete.name), 17, COLOR_TEXT))
		contract_box.add_child(_label("%d TEMPORADAS  •  € %s/ANO" % [int(roster_athlete.contract_seasons), _format_number(int(roster_athlete.salary))], 12, COLOR_CYAN))
		contract_box.add_child(_button("RENOVAR CONTRATO", Callable(self, "_career_renew_contract").bind(String(roster_athlete.id)), int(roster_athlete.contract_seasons) <= 1, 150))

func _career_transfer_status(status: String) -> String:
	return {"free_agent":"AGENTE LIVRE", "loan":"EMPRÉSTIMO", "transfer":"TRANSFERÊNCIA"}.get(status, status.to_upper())

func _career_negotiation_status(status: String) -> String:
	return {"preparing_proposal":"PREPARANDO PROPOSTA", "awaiting_club_response":"AGUARDANDO CLUBE", "counter_offer_received":"CONTRAPROPOSTA",
		"preparing_contract":"NEGOCIANDO CONTRATO", "awaiting_player_response":"AGUARDANDO ATLETA", "contract_counter_received":"CONTRAPROPOSTA DO ATLETA",
		"completed":"CONTRATO FECHADO", "rejected":"RECUSADA", "closed":"ENCERRADA", "lost":"ATLETA INDISPONÍVEL"}.get(status, status.replace("_", " ").to_upper())

func _career_interest_label(value: int) -> String:
	if value < 30: return "BAIXO"
	if value < 50: return "MODERADO"
	if value < 72: return "ALTO"
	return "MUITO ALTO"

func _career_refresh_market() -> void:
	CareerManager.refresh_market()
	show_career_section.call_deferred("market")

func _career_toggle_shortlist(athlete_id: String) -> void:
	CareerManager.toggle_shortlist(athlete_id)
	show_career_section.call_deferred("market")

func _show_career_transfer_negotiation(athlete_id: String) -> void:
	var started: Dictionary = CareerManager.start_transfer_negotiation(athlete_id)
	var quote: Dictionary = started.get("quote", CareerManager.transfer_quote(athlete_id))
	if not bool(quote.get("ok", false)):
		_show_career_message("NEGOCIAÇÃO INDISPONÍVEL", String(started.get("reason", quote.get("reason", "Atleta indisponível"))), Callable(self, "show_career_section").bind("market"))
		return
	var athlete: Dictionary = quote.athlete
	var negotiation: Dictionary = started.get("negotiation", quote.get("negotiation", {}))
	var dialog := _modal_panel(Vector2(780, 650))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialog.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	box.add_child(_label("MESA DE NEGOCIAÇÃO", 13, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var identity := HBoxContainer.new()
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.add_theme_constant_override("separation", 14)
	box.add_child(identity)
	identity.add_child(_portrait(absi(hash(String(athlete.id))) % 60, Vector2(92, 92)))
	var identity_text := VBoxContainer.new()
	identity.add_child(identity_text)
	identity_text.add_child(_label(String(athlete.name).to_upper(), 27, COLOR_GOLD))
	identity_text.add_child(_label("%s  •  %d ANOS  •  OVR %d  •  POT %d" % [String(athlete.get("current_club", "Sem clube")), int(athlete.age), int(athlete.overall), int(athlete.potential)], 13, COLOR_TEXT))
	identity_text.add_child(_label("%s  •  %d CLUBE(S) INTERESSADO(S)" % [_career_interest_label(int(quote.interest)), Array(quote.get("competing_bids", [])).size()], 12, COLOR_CYAN))
	var finance_panel := _panel()
	box.add_child(finance_panel)
	var finance_grid := GridContainer.new()
	finance_grid.columns = 3
	finance_grid.add_theme_constant_override("h_separation", 18)
	finance_grid.add_theme_constant_override("v_separation", 10)
	finance_panel.add_child(finance_grid)
	finance_grid.add_child(_career_metric("VALOR DE MERCADO", "€ %s" % _format_number(int(quote.market_value))))
	finance_grid.add_child(_career_metric("SALDO DO CLUBE", "€ %s" % _format_number(int(CareerManager.state.career_credits))))
	finance_grid.add_child(_career_metric("STATUS", _career_negotiation_status(String(negotiation.get("status", "preparing_proposal")))))
	var window: Dictionary = quote.get("window", {})
	if bool(window.get("open", false)) and int(window.get("days_remaining", 99)) <= 4:
		box.add_child(_label("ATENÇÃO  •  %d DIA(S) PARA O FECHAMENTO. O ACORDO PODE NÃO SER CONCLUÍDO." % int(window.days_remaining), 12, Color("#ff9d67"), HORIZONTAL_ALIGNMENT_CENTER))
	var status: String = String(negotiation.get("status", "preparing_proposal"))
	if status in ["preparing_proposal", "counter_offer_received"]:
		var default_fee: int = int(Dictionary(negotiation.get("counter_offer", {})).get("fee", quote.fee))
		var fee_selector: Dictionary = _amount_selector(box, "VALOR DA PROPOSTA", int(quote.minimum_fee), int(quote.maximum_fee), default_fee, int(quote.fee_step))
		var quality_label := _label(CareerTransferManager.offer_quality(default_fee, quote), 13, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER)
		box.add_child(quality_label)
		var fee_slider: HSlider = fee_selector.slider
		fee_slider.value_changed.connect(func(value: float) -> void: quality_label.text = CareerTransferManager.offer_quality(roundi(value), quote))
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 10)
		box.add_child(actions)
		actions.add_child(_button("FECHAR", _close_modal, false))
		actions.add_child(_button("ENCERRAR NEGOCIAÇÃO", Callable(self, "_career_close_transfer_negotiation").bind(athlete_id), false))
		actions.add_child(_button("ENVIAR PROPOSTA", func() -> void: _career_submit_transfer_offer(athlete_id, roundi(fee_slider.value)), true))
	elif status in ["preparing_contract", "contract_counter_received"]:
		var counter: Dictionary = negotiation.get("contract_counter", {})
		var salary_selector: Dictionary = _amount_selector(box, "SALÁRIO ANUAL", int(quote.minimum_salary), int(quote.maximum_salary), int(counter.get("salary", quote.salary)), int(quote.salary_step))
		var bonus_selector: Dictionary = _amount_selector(box, "BÔNUS DE ASSINATURA", int(quote.minimum_bonus), int(quote.maximum_bonus), int(counter.get("bonus", quote.signing_bonus)), int(quote.bonus_step))
		var contract_selector: Dictionary = _amount_selector(box, "DURAÇÃO DO CONTRATO (TEMPORADAS)", 1, 5, int(counter.get("contract_seasons", 3)), 1, "")
		box.add_child(_label("PAPEL ESPERADO", 13, COLOR_MUTED))
		var role_select := _segmented_value_selector(["PROSPECÇÃO", "ROTAÇÃO", "IMPORTANTE", "ESTRELA"], ["prospect", "rotation", "important", "star"], String(counter.get("role", "rotation")), 4)
		box.add_child(role_select)
		var contract_actions := HBoxContainer.new()
		contract_actions.add_theme_constant_override("separation", 10)
		box.add_child(contract_actions)
		contract_actions.add_child(_button("FECHAR", _close_modal, false))
		contract_actions.add_child(_button("ENCERRAR NEGOCIAÇÃO", Callable(self, "_career_close_transfer_negotiation").bind(athlete_id), false))
		contract_actions.add_child(_button("ENVIAR CONTRATO", func() -> void:
			_career_submit_transfer_contract(athlete_id, roundi((salary_selector.slider as HSlider).value), roundi((contract_selector.slider as HSlider).value), roundi((bonus_selector.slider as HSlider).value), String(role_select.get_meta("selected_value", "rotation"))), true))
	else:
		var waiting_days: int = maxi(0, CareerTransferManager.current_day(CareerManager.state) - int(negotiation.get("waiting_since_day", CareerTransferManager.current_day(CareerManager.state))))
		box.add_child(_label("AGUARDANDO RESPOSTA  •  %d DIA(S)" % waiting_days, 18, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label("O calendário pode continuar. A resposta será registrada pela central de negociações.", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_button("VOLTAR À CENTRAL", _close_modal, true))
	if not Array(negotiation.get("history", [])).is_empty():
		box.add_child(_label("HISTÓRICO DA NEGOCIAÇÃO", 16, COLOR_GOLD))
		for history_item: Dictionary in negotiation.get("history", []):
			box.add_child(_label(_career_negotiation_history_line(history_item), 12, COLOR_MUTED))

func _career_submit_transfer_offer(athlete_id: String, fee: int) -> void:
	_close_modal()
	var result: Dictionary = CareerManager.submit_transfer_offer(athlete_id, fee, 0, 3)
	_show_career_message("PROPOSTA ENVIADA" if bool(result.get("ok", false)) else "PROPOSTA INVÁLIDA", String(result.get("reason", "A proposta foi registrada.")), Callable(self, "show_career_section").bind("market"))

func _career_submit_transfer_contract(athlete_id: String, salary: int, seasons: int, bonus: int, role: String) -> void:
	_close_modal()
	var result: Dictionary = CareerManager.submit_transfer_contract(athlete_id, salary, seasons, bonus, role)
	_show_career_message("CONTRATO ENVIADO" if bool(result.get("ok", false)) else "CONTRATO INVÁLIDO", String(result.get("reason", "O contrato foi registrado.")), Callable(self, "show_career_section").bind("market"))

func _career_close_transfer_negotiation(athlete_id: String) -> void:
	_close_modal()
	CareerManager.close_transfer_negotiation(athlete_id)
	show_career_section.call_deferred("market")

func _career_negotiation_history_line(item: Dictionary) -> String:
	var values: Dictionary = item.get("values", {})
	var details: Array[String] = []
	if values.has("fee"): details.append("€ %s" % _format_number(int(values.fee)))
	if values.has("salary"): details.append("salário € %s" % _format_number(int(values.salary)))
	if values.has("bonus"): details.append("bônus € %s" % _format_number(int(values.bonus)))
	return "DIA %02d  •  %s%s" % [int(item.get("day", 1)), String(item.get("label", "Atualização")), "  •  %s" % "  •  ".join(details) if not details.is_empty() else ""]

func _career_sign_athlete(athlete_id: String) -> void:
	var result := CareerManager.sign_athlete(athlete_id)
	var body := String(result.get("reason", "A proposta foi registrada e agora aguarda resposta."))
	_show_career_message("PROPOSTA ENVIADA" if bool(result.get("ok", false)) else "NEGOCIAÇÃO INDISPONÍVEL", body, Callable(self, "show_career_section").bind("market"))

func _career_renew_contract(athlete_id: String) -> void:
	var result := CareerManager.renew_athlete_contract(athlete_id)
	_show_career_message("RENOVAÇÃO CONFIRMADA" if bool(result.get("ok", false)) else "RENOVAÇÃO PENDENTE", "Novo vínculo por três temporadas." if bool(result.get("ok", false)) else String(result.get("reason", "Não foi possível renovar.")), Callable(self, "show_career_section").bind("market"))

func _career_respond_transfer_offer(offer_id: String, accept: bool) -> void:
	var result := CareerManager.respond_transfer_offer(offer_id, accept)
	_show_career_message("PROPOSTA ACEITA" if accept and bool(result.get("ok", false)) else ("PROPOSTA RECUSADA" if bool(result.get("ok", false)) else "DECISÃO INDISPONÍVEL"), "A diretoria atualizou o elenco e o orçamento." if bool(result.get("ok", false)) else String(result.get("reason", "Oferta expirada.")), Callable(self, "show_career_section").bind("market"))

func _populate_career_training(root: VBoxContainer) -> void:
	var athlete: Dictionary = CareerManager.active_athlete()
	var training_level: int = int(CareerManager.state.club.facilities.get("training", 0))
	var scheduled_count: int = Array(CareerManager.state.get("training_activities", [])).size()
	_career_department_hero(root, "training", "CENTRO DE DESENVOLVIMENTO", "TREINAMENTO PROFISSIONAL", "NÍVEL %d  •  %d sessão(ões) agendada(s)  •  atleta ativo %s" % [training_level, scheduled_count, String(athlete.get("name", "Atleta"))])
	root.add_child(_label("PLANEJAMENTO DA COMISSÃO", 22, COLOR_GOLD))
	root.add_child(_label("Escolha foco e carga. A atividade ocupa o próximo dia, custa recursos e gera progresso gradual; carga excessiva cobra fadiga e moral.", 14, COLOR_MUTED))
	var plan_actions := HBoxContainer.new()
	plan_actions.add_theme_constant_override("separation", 10)
	root.add_child(plan_actions)
	plan_actions.add_child(_button("PROGRAMAR INDIVIDUAL", Callable(self, "_show_training_plan_dialog").bind(false), true))
	plan_actions.add_child(_button("PROGRAMAR COLETIVO", Callable(self, "_show_training_plan_dialog").bind(true), false))
	for activity: Dictionary in CareerManager.state.get("training_activities", []):
		root.add_child(_label("DIA %d  •  %s  •  %s  •  CARGA %s  •  € %s" % [int(activity.day), String(activity.athlete_name).to_upper(), String(CareerTrainingManager.TRAINING_LABELS[activity.attribute]).to_upper(), String(CareerTrainingManager.LOADS[activity.load].label).to_upper(), _format_number(int(activity.cost))], 14, COLOR_CYAN))
	if Array(CareerManager.state.get("training_activities", [])).is_empty():
		root.add_child(_label("Nenhuma atividade programada. Preservar energia também é uma decisão.", 13, COLOR_MUTED))
	root.add_child(_label("SESSÃO NA MESA  •  %s  •  FADIGA %d" % [String(athlete.name).to_upper(), int(athlete.fatigue)], 18, COLOR_CYAN))
	root.add_child(_label("A sessão jogável continua disponível e gera bônus para a próxima partida, além de progresso permanente acumulado.", 14, COLOR_MUTED))
	for attribute in CareerTrainingManager.TRAINING_LABELS:
		root.add_child(_button(String(CareerTrainingManager.TRAINING_LABELS[attribute]).to_upper(), Callable(self, "_start_career_training").bind(String(attribute)), false))
	root.add_child(_button("PRESERVAR ENERGIA  •  VOLTAR À PRÉ-PARTIDA", show_career_pre_match, true))

func _show_training_plan_dialog(team: bool) -> void:
	var dialog := _modal_panel(Vector2(720, 660 if not team else 540))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_label("TREINO COLETIVO" if team else "TREINO INDIVIDUAL", 25, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var athlete_labels: Array[String] = []
	var athlete_values: Array[String] = []
	if not team:
		box.add_child(_label("ATLETA", 12, COLOR_MUTED))
		for athlete: Dictionary in CareerManager.state.roster:
			athlete_labels.append("%s\nOVR %d • FAD %d" % [String(athlete.name), int(athlete.overall), int(athlete.fatigue)])
			athlete_values.append(String(athlete.id))
	var athlete_select := _segmented_value_selector(athlete_labels, athlete_values, String(CareerManager.state.active_athlete_id), 2)
	if not team:
		box.add_child(athlete_select)
	box.add_child(_label("FOCO", 12, COLOR_MUTED))
	var attribute_labels: Array[String] = []
	var attribute_values: Array[String] = []
	for attribute: String in CareerTrainingManager.TRAINING_LABELS:
		attribute_labels.append(String(CareerTrainingManager.TRAINING_LABELS[attribute]))
		attribute_values.append(attribute)
	var attribute_select := _segmented_value_selector(attribute_labels, attribute_values, "precision", 4)
	box.add_child(attribute_select)
	box.add_child(_label("CARGA", 12, COLOR_MUTED))
	var load_labels: Array[String] = []
	var load_values: Array[String] = []
	for load_id: String in CareerTrainingManager.LOADS:
		var load_data: Dictionary = CareerTrainingManager.LOADS[load_id]
		load_labels.append("%s\nFAD +%d • € %s" % [String(load_data.label), int(load_data.fatigue), _format_number(int(load_data.cost))])
		load_values.append(load_id)
	var load_select := _segmented_value_selector(load_labels, load_values, "balanced", 3)
	box.add_child(load_select)
	box.add_child(_label("A atividade será realizada no dia %d e aparecerá no clube e no calendário." % (CareerTransferManager.current_day(CareerManager.state) + 1), 12, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("CONFIRMAR PLANO", func() -> void:
		var athlete_id := "team" if team else String(athlete_select.get_meta("selected_value", ""))
		var attribute := String(attribute_select.get_meta("selected_value", "precision"))
		var load_id := String(load_select.get_meta("selected_value", "balanced"))
		_close_modal()
		_confirm_training_plan(team, athlete_id, attribute, load_id), true))

func _confirm_training_plan(team: bool, athlete_id: String, attribute: String, training_load: String) -> void:
	var result: Dictionary = CareerManager.schedule_team_training(attribute, training_load) if team else CareerManager.schedule_individual_training(athlete_id, attribute, training_load)
	_show_career_message("ATIVIDADE PROGRAMADA" if bool(result.get("ok", false)) else "PLANO INDISPONÍVEL", "O treino foi incluído no próximo dia da agenda." if bool(result.get("ok", false)) else String(result.get("reason", "Não foi possível programar.")), Callable(self, "show_career_section").bind("training"))

func _populate_career_academy(root: VBoxContainer) -> void:
	root.add_child(_button("ENVIAR OLHEIRO  •  € 7.000", _career_scout_youth, true))
	for athlete: Dictionary in CareerManager.state.academy:
		var estimate: Dictionary = athlete.get("scouting_range", {})
		root.add_child(_label("%s  •  %d anos  •  OVR %d–%d  •  POT %d–%d" % [String(athlete.name), int(athlete.age), int(estimate.get("overall_min", athlete.overall)), int(estimate.get("overall_max", athlete.overall)), int(estimate.get("potential_min", athlete.potential)), int(estimate.get("potential_max", athlete.potential))], 15, COLOR_TEXT))
		root.add_child(_button("PROMOVER AO ELENCO", Callable(self, "_career_promote_youth").bind(String(athlete.id)), false))

func _career_scout_youth() -> void:
	var result := CareerManager.scout_youth()
	_show_career_message("TALENTO ENCONTRADO" if bool(result.get("ok", false)) else "OLHEIRO NÃO VIAJOU", String(Dictionary(result.get("athlete", {})).get("name", result.get("reason", ""))), Callable(self, "show_career_section").bind("academy"))

func _career_promote_youth(athlete_id: String) -> void:
	CareerManager.promote_youth(athlete_id)
	show_career_section.call_deferred("academy")

func _populate_career_competitions(root: VBoxContainer) -> void:
	var season: Dictionary = CareerManager.state.season
	var tier: Dictionary = season.get("tier", CareerSeasonManager.competition_for_reputation(int(CareerManager.state.reputation)))
	var standings: Array[Dictionary] = CareerSeasonManager.standings(season, String(CareerManager.state.club.name))
	var player_position := CareerConfig.CLUBS_PER_DIVISION
	for row: Dictionary in standings:
		if bool(row.player):
			player_position = int(row.position)
			break
	var hero := _panel()
	root.add_child(hero)
	var hero_box := VBoxContainer.new()
	hero_box.add_theme_constant_override("separation", 9)
	hero.add_child(hero_box)
	var league_header := HBoxContainer.new()
	hero_box.add_child(league_header)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	league_header.add_child(identity)
	identity.add_child(_label("COMPETIÇÃO PRINCIPAL", 12, Color(String(tier.color))))
	identity.add_child(_label(String(tier.name).to_upper(), 27, COLOR_TEXT))
	identity.add_child(_label("%s  •  %s  •  %s" % [String(tier.division), String(tier.region), String(tier.format)], 13, COLOR_MUTED))
	var position_box := VBoxContainer.new()
	league_header.add_child(position_box)
	position_box.add_child(_label("POSIÇÃO", 11, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	position_box.add_child(_label("#%d" % player_position, 34, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var competition_metrics := GridContainer.new()
	competition_metrics.columns = 4
	competition_metrics.add_theme_constant_override("h_separation", 16)
	hero_box.add_child(competition_metrics)
	competition_metrics.add_child(_career_metric("PONTOS", "%d" % int(season.points)))
	competition_metrics.add_child(_career_metric("CAMPANHA", "%dV  %dD" % [int(season.league_wins), int(season.league_losses)]))
	competition_metrics.add_child(_career_metric("PREMIAÇÃO", "€ %s" % _format_number(int(tier.prize))))
	competition_metrics.add_child(_career_metric("RODADA", "%d / 22" % int(season.league_played)))
	var is_top_division: bool = int(CareerSeasonManager.player_division(season).get("tier_index", 0)) == CareerConfig.DIVISION_COUNT - 1
	var objective_text := "TOP 2 CLASSIFICA AO MUNDIAL" if is_top_division else "1º–3º SOBEM • 4º–7º PLAYOFF"
	hero_box.add_child(_label("REGULAMENTO  •  %s  •  ÚLTIMOS 4 REBAIXADOS" % objective_text, 12, COLOR_CYAN))

	root.add_child(_label("CLASSIFICAÇÃO AO VIVO", 19, COLOR_GOLD))
	var table_panel := _panel()
	root.add_child(table_panel)
	var table := GridContainer.new()
	table.columns = 9
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("h_separation", 12)
	table.add_theme_constant_override("v_separation", 7)
	table_panel.add_child(table)
	for header in ["POS", "CLUBE", "J", "V", "D", "GP", "GC", "+/−", "PTS"]:
		var header_cell := _label(header, 11, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER if header != "CLUBE" else HORIZONTAL_ALIGNMENT_LEFT)
		if header == "CLUBE":
			header_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(header_cell)
	for row: Dictionary in standings:
		var row_color: Color = COLOR_CYAN if bool(row.player) else _career_zone_color(String(row.zone))
		table.add_child(_label("%d" % int(row.position), 13, row_color, HORIZONTAL_ALIGNMENT_CENTER))
		var club_cell := _label(("◆  " if bool(row.player) else "") + String(row.club), 13, row_color)
		club_cell.custom_minimum_size.x = 260
		club_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(club_cell)
		table.add_child(_label("%d" % int(row.played), 13, row_color, HORIZONTAL_ALIGNMENT_CENTER))
		table.add_child(_label("%d" % int(row.wins), 13, row_color, HORIZONTAL_ALIGNMENT_CENTER))
		table.add_child(_label("%d" % int(row.losses), 13, row_color, HORIZONTAL_ALIGNMENT_CENTER))
		table.add_child(_label("%d" % int(row.frames_for), 13, row_color, HORIZONTAL_ALIGNMENT_CENTER))
		table.add_child(_label("%d" % int(row.frames_against), 13, row_color, HORIZONTAL_ALIGNMENT_CENTER))
		table.add_child(_label("%+d" % int(row.frame_difference), 13, row_color, HORIZONTAL_ALIGNMENT_CENTER))
		table.add_child(_label("%d" % int(row.points), 14, row_color, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("■ ACESSO DIRETO / MUNDIAL    ■ PLAYOFF    ■ REBAIXAMENTO", 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var last_results: Array = season.get("last_round_results", [])
	if not last_results.is_empty():
		root.add_child(_label("RESULTADOS DA ÚLTIMA RODADA", 17, COLOR_GOLD))
		for fixture: Dictionary in last_results:
			var home: Dictionary = CareerSeasonManager.club_by_id(season, String(fixture.club_a_id))
			var away: Dictionary = CareerSeasonManager.club_by_id(season, String(fixture.club_b_id))
			var score: Dictionary = fixture.get("result", {})
			root.add_child(_label("%s  %d × %d  %s" % [String(home.get("name", "Clube")), int(score.get("club_a_frames", 0)), int(score.get("club_b_frames", 0)), String(away.get("name", "Clube"))], 13, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))

	root.add_child(_label("TORNEIOS DA TEMPORADA", 19, COLOR_GOLD))
	var tournament_grid := GridContainer.new()
	tournament_grid.columns = _responsive_menu_columns()
	tournament_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tournament_grid.add_theme_constant_override("h_separation", 12)
	tournament_grid.add_theme_constant_override("v_separation", 12)
	root.add_child(tournament_grid)
	for tournament: Dictionary in season.get("tournaments", []):
		var cup_card := _panel()
		cup_card.custom_minimum_size.y = 205
		cup_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tournament_grid.add_child(cup_card)
		var cup_box := VBoxContainer.new()
		cup_box.add_theme_constant_override("separation", 7)
		cup_card.add_child(cup_box)
		var cup_color: Color = COLOR_GOLD if String(tournament.id).begins_with("world") else COLOR_CYAN
		cup_box.add_child(_label("🏆  %s" % String(tournament.name).to_upper(), 18, cup_color))
		var current_round: Dictionary = CareerSeasonManager.tournament_round(tournament, String(tournament.get("current_stage", "")))
		cup_box.add_child(_label("%s  •  %d PARTICIPANTES" % [String(current_round.get("label", "Encerrado")).to_upper(), Array(tournament.participants).size()], 12, COLOR_CYAN))
		cup_box.add_child(_label("ELIMINATÓRIA  •  regras de frames crescem até a final", 13, COLOR_MUTED))
		var champion: Dictionary = CareerSeasonManager.club_by_id(season, String(tournament.get("champion_id", "")))
		if not champion.is_empty():
			cup_box.add_child(_label("CAMPEÃO  •  %s" % String(champion.name).to_upper(), 13, COLOR_GOLD))
		cup_box.add_child(_label(_career_competition_status(String(tournament.status)), 14, COLOR_TEXT))

	root.add_child(_label("PIRÂMIDE COMPETITIVA", 19, COLOR_GOLD))
	var pyramid := GridContainer.new()
	pyramid.columns = _responsive_menu_columns()
	pyramid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pyramid.add_theme_constant_override("h_separation", 10)
	pyramid.add_theme_constant_override("v_separation", 10)
	root.add_child(pyramid)
	for competition: Dictionary in CareerSeasonManager.COMPETITION_TIERS:
		var tier_card := _panel()
		tier_card.custom_minimum_size.y = 108
		tier_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pyramid.add_child(tier_card)
		var tier_box := VBoxContainer.new()
		tier_card.add_child(tier_box)
		var is_current := String(competition.id) == String(tier.id)
		var unlocked := int(CareerManager.state.reputation) >= int(competition.min_reputation)
		tier_box.add_child(_label(("●  " if is_current else "") + String(competition.name).to_upper(), 14, Color(String(competition.color)) if unlocked else COLOR_MUTED))
		tier_box.add_child(_label("%s  •  REP %d" % [String(competition.division), int(competition.min_reputation)], 11, COLOR_CYAN if is_current else COLOR_MUTED))
		tier_box.add_child(_label("ATUAL" if is_current else ("LIBERADA" if unlocked else "BLOQUEADA"), 11, COLOR_GOLD if is_current else COLOR_MUTED))

func _career_competition_status(status: String) -> String:
	return {"scheduled":"AGENDADO", "active":"EM DISPUTA", "completed":"ENCERRADO", "champion":"CAMPEÃO", "eliminated":"ELIMINADO", "finished":"ENCERRADO"}.get(status, status.to_upper())

func _career_zone_color(zone: String) -> Color:
	return {"world":COLOR_GOLD, "direct_promotion":Color("#63e6a5"), "playoffs":Color("#5aa9ff"), "relegation":Color("#ff668c")}.get(zone, COLOR_TEXT)

func _populate_career_calendar(root: VBoxContainer) -> void:
	var season: Dictionary = CareerManager.state.season
	var next_match: Dictionary = CareerManager.next_match()
	var calendar: Array[Dictionary] = CareerSeasonManager.player_calendar(season)
	var summary_panel := _panel()
	root.add_child(summary_panel)
	var summary_box := VBoxContainer.new()
	summary_box.add_theme_constant_override("separation", 8)
	summary_panel.add_child(summary_box)
	summary_box.add_child(_label("AGENDA OFICIAL  •  TEMPORADA %d" % int(season.number), 13, COLOR_CYAN))
	summary_box.add_child(_label("DIA %d  •  JANELA %s" % [CareerTransferManager.current_day(CareerManager.state), String(CareerTransferManager.transfer_window_info(CareerManager.state).label)], 15, COLOR_GOLD))
	if not next_match.is_empty():
		summary_box.add_child(_label("PRÓXIMO  •  SEMANA %02d  •  %s" % [int(next_match.week), String(next_match.competition).to_upper()], 23, COLOR_GOLD))
		summary_box.add_child(_label("%s  ×  %s  •  %s  •  %s" % [String(CareerManager.state.club.name), String(next_match.opponent_club), String(next_match.venue), String(next_match.location)], 15, COLOR_TEXT))
		summary_box.add_child(_label("%s  •  %s  •  prêmio € %s" % [String(next_match.stage), String(next_match.broadcast), _format_number(int(next_match.prize))], 12, COLOR_MUTED))
	var progress := float(int(season.current_event_index)) / maxf(1.0, float(calendar.size()))
	summary_box.add_child(_stat_bar("TEMPORADA  %d / %d EVENTOS" % [int(season.current_event_index), calendar.size()], progress))
	summary_box.add_child(_button("AVANÇAR 1 DIA", _career_advance_day, true, 210))
	var transfer_notifications: Array = CareerManager.state.get("career_notifications", [])
	if not transfer_notifications.is_empty():
		summary_box.add_child(_label("ÚLTIMAS RESPOSTAS DA CENTRAL", 13, COLOR_CYAN))
		for index in range(mini(3, transfer_notifications.size())):
			var transfer_notice: Dictionary = transfer_notifications[index]
			summary_box.add_child(_label("DIA %02d  •  %s  —  %s" % [int(transfer_notice.get("day", 1)), String(transfer_notice.get("title", "Atualização")), String(transfer_notice.get("body", ""))], 11, COLOR_MUTED))
	root.add_child(_label("AGENDA DO CLUBE", 19, COLOR_GOLD))
	var club_agenda: Array[Dictionary] = []
	for project: Dictionary in CareerClubManager.upcoming_projects(CareerManager.state):
		club_agenda.append({"day":int(project.completion_day), "kind":"OBRA", "title":"Entrega: %s nível %d" % [String(project.label), int(project.target_level)], "color":Color("#f2c84b")})
	for activity: Dictionary in CareerManager.state.get("training_activities", []):
		club_agenda.append({"day":int(activity.day), "kind":"TREINO", "title":"%s — %s (%s)" % [String(activity.athlete_name), String(CareerTrainingManager.TRAINING_LABELS[activity.attribute]), String(CareerTrainingManager.LOADS[activity.load].label)], "color":COLOR_CYAN})
	for negotiation: Dictionary in CareerManager.state.get("negotiations", []):
		var response_day: int = int(negotiation.get("response_due_day", 0))
		if response_day > 0:
			club_agenda.append({"day":response_day, "kind":"NEGOCIAÇÃO", "title":"Resposta esperada por %s" % String(negotiation.get("athlete_name", "atleta")), "color":Color("#b680ff")})
	club_agenda.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.day) < int(b.day))
	if club_agenda.is_empty():
		root.add_child(_label("Sem treinos, obras ou respostas programadas nos próximos dias.", 13, COLOR_MUTED))
	for item: Dictionary in club_agenda:
		root.add_child(_label("DIA %02d  •  %s  •  %s" % [int(item.day), String(item.kind), String(item.title)], 13, Color(item.color)))
	root.add_child(_label("CALENDÁRIO COMPLETO", 19, COLOR_GOLD))
	var calendar_grid := GridContainer.new()
	calendar_grid.columns = _responsive_menu_columns()
	calendar_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	calendar_grid.add_theme_constant_override("h_separation", 12)
	calendar_grid.add_theme_constant_override("v_separation", 12)
	root.add_child(calendar_grid)
	for match_data: Dictionary in calendar:
		var is_next: bool = bool(match_data.get("is_next", false))
		var status := "ENCERRADO" if String(match_data.status) == "finished" else ("PRÓXIMO EVENTO" if is_next else "AGENDADO")
		var result: Dictionary = match_data.get("result", {})
		var card := _panel()
		card.custom_minimum_size.y = 215
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		calendar_grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		card.add_child(box)
		var event_color: Color = COLOR_GOLD if String(match_data.event_type) == "tournament" else COLOR_CYAN
		box.add_child(_label("%s  •  %s" % [String(match_data.date_label), "TORNEIO" if String(match_data.event_type) == "tournament" else "LIGA"], 11, event_color))
		box.add_child(_label(String(match_data.competition).to_upper(), 16, COLOR_TEXT))
		box.add_child(_label(String(match_data.stage), 12, COLOR_MUTED))
		box.add_child(_label("%s  ×  %s" % [String(CareerManager.state.club.name), String(match_data.opponent_club)], 14, COLOR_TEXT))
		box.add_child(_label("%s  •  %s" % [String(match_data.venue), String(match_data.location)], 11, COLOR_MUTED))
		if not result.is_empty():
			var won: bool = bool(match_data.get("won", false))
			box.add_child(_label("PLACAR  %d × %d  •  %s" % [int(match_data.get("player_frames", 0)), int(match_data.get("opponent_frames", 0)), "VITÓRIA" if won else "DERROTA"], 14, COLOR_GOLD if won else COLOR_MUTED))
		elif not bool(match_data.get("participating", true)):
			box.add_child(_label("%s  •  clube não classificado ou já eliminado" % status, 12, COLOR_MUTED))
		else:
			var rules: Dictionary = match_data.get("rules", {})
			box.add_child(_label("%s  •  MELHOR DE %d" % [status, int(rules.get("best_of", 7))], 13, COLOR_GOLD if is_next else COLOR_MUTED))

func _populate_career_ranking(root: VBoxContainer) -> void:
	var ranking: Dictionary = CareerManager.state.ranking
	root.add_child(_label("#%d DO MUNDO" % int(ranking.position), 42, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("Melhor posição: #%d  •  Pontos: %d" % [int(ranking.best_position), int(ranking.points)], 17, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("O ranking avança exclusivamente por resultados e força dos adversários. Não pode ser comprado.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var season: Dictionary = CareerManager.state.season
	var division: Dictionary = CareerSeasonManager.player_division(season)
	var world_ranking: Array[Dictionary] = CareerRankingManager.ranking_scope(season, "world")
	var national_ranking: Array[Dictionary] = CareerRankingManager.ranking_scope(season, "national")
	var division_ranking: Array[Dictionary] = CareerRankingManager.ranking_scope(season, "division", "", String(division.get("id", "")))
	var club_ranking: Array[Dictionary] = CareerRankingManager.ranking_scope(season, "club", CareerSeasonManager.PLAYER_CLUB_ID)
	_populate_career_ranking_list(root, "TOP 25 MUNDIAL", world_ranking, 25)
	_populate_career_ranking_list(root, "TOP 15 NACIONAL", national_ranking, 15)
	_populate_career_ranking_list(root, "RANKING DA DIVISÃO", division_ranking, 12)
	_populate_career_ranking_list(root, "RANKING DO CLUBE", club_ranking, 8)

func _populate_career_ranking_list(root: VBoxContainer, title_text: String, ranking_rows: Array[Dictionary], limit: int) -> void:
	root.add_child(_label(title_text, 18, COLOR_GOLD))
	for index in range(mini(limit, ranking_rows.size())):
		var athlete: Dictionary = ranking_rows[index]
		var club: Dictionary = CareerSeasonManager.club_by_id(CareerManager.state.season, String(athlete.get("club_id", "")))
		var is_player: bool = String(athlete.get("club_id", "")) == CareerSeasonManager.PLAYER_CLUB_ID
		root.add_child(_label("#%d  %s  •  %s  •  %d PTS  •  %dV/%dD" % [int(athlete.get("ranking_position", index + 1)), String(athlete.get("name", "Atleta")), String(club.get("short", "LIVRE")), int(athlete.get("ranking_points", 0)), int(athlete.get("wins", 0)), int(athlete.get("losses", 0))], 13, COLOR_CYAN if is_player else COLOR_TEXT))

func _populate_career_underground(root: VBoxContainer) -> void:
	var underground: Dictionary = CareerManager.state.get("underground", {})
	root.add_child(_label("CRÉDITOS VIRTUAIS DA CARREIRA  •  SEM DINHEIRO REAL", 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("REPUTAÇÃO %d/100  •  %dV %dD  •  MELHOR SEQUÊNCIA %d" % [int(underground.get("reputation", 0)), int(underground.get("wins", 0)), int(underground.get("losses", 0)), int(underground.get("best_streak", 0))], 20, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var last_risk: Dictionary = underground.get("last_risk", {})
	if bool(last_risk.get("occurred", false)):
		root.add_child(_label("ÚLTIMA CONSEQUÊNCIA  •  %s" % String(last_risk.get("label", "")), 13, Color("#ff668c"), HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("Adversários, apostas e retorno crescem com sua reputação clandestina. Riscos podem afetar fadiga, moral, finanças e disponibilidade.", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var grid := GridContainer.new()
	grid.columns = _responsive_menu_columns()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	root.add_child(grid)
	for opponent: Dictionary in CareerManager.underground_opponents():
		var card := _panel()
		card.custom_minimum_size.y = 245
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		card.add_child(box)
		box.add_child(_label(String(opponent.name).to_upper(), 18, COLOR_TEXT))
		box.add_child(_label("OVR %d  •  %s  •  RISCO %s" % [int(opponent.overall), String(opponent.difficulty), String(opponent.risk)], 12, COLOR_CYAN))
		box.add_child(_label("APOSTA € %s–€ %s  •  RETORNO %.2fx" % [_format_number(int(opponent.min_bet)), _format_number(int(opponent.max_bet)), float(opponent.return_multiplier)], 12, COLOR_GOLD))
		box.add_child(_button("DEFINIR APOSTA", Callable(self, "_show_career_underground_bet").bind(String(opponent.id)), bool(CareerManager.underground_bet_quote(String(opponent.id)).get("ok", false)), 180))

func _show_career_underground_bet(opponent_id: String) -> void:
	var quote: Dictionary = CareerManager.underground_bet_quote(opponent_id)
	if not bool(quote.get("ok", false)):
		_show_career_message("APOSTA INDISPONÍVEL", String(quote.get("reason", "Saldo insuficiente.")), Callable(self, "show_career_section").bind("underground"))
		return
	var opponent: Dictionary = quote.opponent
	var dialog := _modal_panel(Vector2(720, 620))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_label("MESA DE APOSTAS", 13, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(String(opponent.name).to_upper(), 27, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("OVR %d  •  %s  •  RISCO %s  •  CIRCUITO %s" % [int(opponent.overall), String(opponent.difficulty), String(opponent.risk), String(quote.tier)], 13, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var bet_selector: Dictionary = _amount_selector(box, "APOSTA SELECIONADA", int(quote.minimum), int(quote.maximum), int(quote.selected), int(quote.step))
	var bet_slider: HSlider = bet_selector.slider
	var return_label := _label("RETORNO TOTAL  € %s  •  LUCRO POTENCIAL  € %s" % [_format_number(int(quote.total_return)), _format_number(int(quote.profit))], 18, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(return_label)
	box.add_child(_label("SALDO DISPONÍVEL  € %s  •  RETORNO %.2fx" % [_format_number(int(quote.balance)), float(quote.multiplier)], 13, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	bet_slider.value_changed.connect(func(value: float) -> void:
		var live_quote: Dictionary = CareerManager.underground_bet_quote(opponent_id, roundi(value))
		return_label.text = "RETORNO TOTAL  € %s  •  LUCRO POTENCIAL  € %s" % [_format_number(int(live_quote.total_return)), _format_number(int(live_quote.profit))])
	box.add_child(_label("O valor da aposta não altera a dificuldade nem o resultado da partida.", 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	actions.add_child(_button("CANCELAR", _close_modal, false))
	actions.add_child(_button("CONFIRMAR E JOGAR", func() -> void: _confirm_career_underground_bet(opponent_id, roundi(bet_slider.value), "play"), true))
	actions.add_child(_button("CONFIRMAR E SIMULAR", func() -> void: _confirm_career_underground_bet(opponent_id, roundi(bet_slider.value), "simulate"), false))

func _confirm_career_underground_bet(opponent_id: String, bet: int, mode: String) -> void:
	_close_modal()
	_start_career_underground_match(opponent_id, bet, mode)

func _start_career_underground_match(opponent_id: String, bet: int, mode: String) -> void:
	var prepared: Dictionary = CareerManager.prepare_underground_match(opponent_id, bet, mode)
	if not bool(prepared.get("ok", false)):
		_show_career_message("DESAFIO INDISPONÍVEL", String(prepared.get("reason", "Não foi possível reservar a aposta.")), Callable(self, "show_career_section").bind("underground"))
		return
	if mode == "simulate":
		var simulated: Dictionary = CareerManager.simulate_underground_match()
		var title_text := "VITÓRIA CLANDESTINA" if bool(simulated.get("won", false)) else "DERROTA CLANDESTINA"
		var body_text := "Placar %d × %d  •  aposta € %s  •  retorno € %s  •  saldo %s€ %s" % [int(simulated.get("club_a_frames", 0)), int(simulated.get("club_b_frames", 0)), _format_number(int(simulated.get("bet", 0))), _format_number(int(simulated.get("payout", 0))), "+" if int(simulated.get("net", 0)) >= 0 else "", _format_number(int(simulated.get("net", 0)))]
		_show_career_message(title_text, body_text, Callable(self, "show_career_section").bind("underground"))
		return
	var pending: Dictionary = prepared.pending_match
	var opponent: Dictionary = Dictionary(pending.opponent).athlete
	current_npc = {"id":String(opponent.id), "name":String(opponent.name), "portrait":absi(hash(String(opponent.id))) % 60, "difficulty":String(CareerAIStrategy._difficulty_for_overall(int(opponent.overall))), "personality":String(opponent.personality), "win":"A casa pagou a aposta.", "loss":"A banca ficou com os créditos."}
	current_region = GameContent.region("velvet")
	current_mode = &"career_match"
	story_match_active = false
	tournament_match_active = false
	career_match_active = true
	career_underground_active = true
	career_watch_active = false
	career_match_assumed = false
	_selected_difficulty_active = false
	show_match()

func _populate_career_history(root: VBoxContainer) -> void:
	var history: Dictionary = CareerManager.state.get("history", {})
	root.add_child(_label("%d TÍTULOS  •  %d ACESSOS  •  %d REBAIXAMENTOS  •  %d CLASSIFICAÇÕES MUNDIAIS" % [int(history.get("titles", 0)), int(history.get("promotions", 0)), int(history.get("relegations", 0)), int(history.get("world_qualifications", 0))], 19, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var largest_transfer: Dictionary = history.get("largest_transfer", {})
	if not largest_transfer.is_empty():
		root.add_child(_label("MAIOR TRANSFERÊNCIA  •  %s  •  € %s" % [String(largest_transfer.get("athlete_name", "Atleta")), _format_number(int(largest_transfer.get("fee", 0)))], 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var seasons: Array = history.get("seasons", [])
	if seasons.is_empty():
		root.add_child(_label("A primeira temporada ainda está em andamento.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	for record: Dictionary in seasons:
		var badges: Array[String] = []
		if bool(record.get("champion", false)): badges.append("CAMPEÃO")
		if bool(record.get("promoted", false)): badges.append("ACESSO")
		if bool(record.get("relegated", false)): badges.append("REBAIXADO")
		if bool(record.get("qualified_world", false)): badges.append("MUNDIAL")
		root.add_child(_label("T%d  •  %s  •  #%d  •  %d PTS  •  %dV/%dD%s" % [int(record.season), String(record.competition), int(record.position), int(record.points), int(record.wins), int(record.losses), "  •  " + ", ".join(badges) if not badges.is_empty() else ""], 14, COLOR_CYAN if bool(record.get("champion", false)) else COLOR_TEXT))
		var best_player: Dictionary = record.get("best_player", {})
		var revelation: Dictionary = record.get("revelation", {})
		root.add_child(_label("Melhor jogador: %s  •  Revelação: %s" % [String(best_player.get("name", "—")), String(revelation.get("name", "—"))], 12, COLOR_MUTED))
		for tournament_record: Dictionary in record.get("tournaments", []):
			var champion: Dictionary = CareerSeasonManager.club_by_id(CareerManager.state.season, String(tournament_record.get("champion_id", "")))
			root.add_child(_label("🏆 %s  •  %s" % [String(tournament_record.get("name", "Torneio")), String(champion.get("name", tournament_record.get("champion_id", "—")))], 12, COLOR_GOLD))

func _populate_career_sponsors(root: VBoxContainer) -> void:
	var active: Dictionary = CareerManager.state.get("sponsor", {})
	if not active.is_empty():
		var palette: Array = active.get("palette", ["#d7a84a"])
		var sponsor_color := Color(String(palette[0])) if not palette.is_empty() else COLOR_GOLD
		var active_panel := _panel()
		root.add_child(active_panel)
		var active_box := VBoxContainer.new()
		active_box.add_theme_constant_override("separation", 7)
		active_panel.add_child(active_box)
		active_box.add_child(_label("PATROCINADOR PRINCIPAL  •  NÍVEL %d" % int(active.get("tier", 1)), 12, sponsor_color))
		active_box.add_child(_label(String(active.name).to_upper(), 27, sponsor_color))
		active_box.add_child(_label("€ %s/TEMPORADA  •  bônus € %s" % [_format_number(int(active.value)), _format_number(int(active.bonus))], 15, COLOR_TEXT))
		active_box.add_child(_label("META  •  %s  •  %d/%d" % [String(active.get("objective", "%d vitórias" % int(active.wins))), int(active.get("objective_progress", 0)), int(active.wins)], 13, COLOR_CYAN))
		active_box.add_child(_label("A identidade da marca já aparece nos banners do salão, centro de treino e escritório.", 12, COLOR_MUTED))
	root.add_child(_label("PROPOSTAS DISPONÍVEIS", 19, COLOR_GOLD))
	for offer: Dictionary in CareerManager.state.sponsor_offers:
		var offer_panel := _panel()
		root.add_child(offer_panel)
		var offer_box := VBoxContainer.new()
		offer_box.add_theme_constant_override("separation", 7)
		offer_panel.add_child(offer_box)
		offer_box.add_child(_label("NÍVEL %d  •  EXIGE REPUTAÇÃO %d" % [int(offer.get("tier", 1)), int(offer.required)], 11, COLOR_CYAN))
		offer_box.add_child(_label(String(offer.name).to_upper(), 19, COLOR_TEXT))
		offer_box.add_child(_label("FIXO € %s  •  BÔNUS € %s  •  %s" % [_format_number(int(offer.value)), _format_number(int(offer.bonus)), String(offer.get("objective", "Meta esportiva"))], 13, COLOR_MUTED))
		offer_box.add_child(_button("ASSINAR E APLICAR MARCA AO CLUBE", Callable(self, "_career_sign_sponsor").bind(String(offer.id)), false))

func _career_sign_sponsor(sponsor_id: String) -> void:
	var ok := CareerManager.sign_sponsor(sponsor_id)
	_show_career_message("PATROCÍNIO FECHADO" if ok else "OFERTA INDISPONÍVEL", "O valor foi creditado na conta do clube." if ok else "A proposta não pôde ser aceita.", Callable(self, "show_career_section").bind("sponsors"))

func _populate_career_news(root: VBoxContainer) -> void:
	var news: Array = CareerManager.state.get("news", [])
	if news.is_empty():
		root.add_child(_label("A redação ainda não publicou notícias nesta temporada.", 16, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var featured: Dictionary = news[0]
	var featured_meta: Dictionary = CareerEventManager.CATEGORY_META.get(String(featured.get("category", "club")), CareerEventManager.CATEGORY_META.club)
	var lead := _panel()
	lead.custom_minimum_size.y = 210
	root.add_child(lead)
	var lead_box := VBoxContainer.new()
	lead_box.add_theme_constant_override("separation", 10)
	lead.add_child(lead_box)
	var lead_top := HBoxContainer.new()
	lead_box.add_child(lead_top)
	var category := _label("%s  %s" % [String(featured.get("icon", featured_meta.icon)), String(featured.get("category_label", featured_meta.label))], 12, Color(String(featured.get("color", featured_meta.color))))
	category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lead_top.add_child(category)
	lead_top.add_child(_label(String(featured.get("kicker", "DESTAQUE")), 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_RIGHT))
	lead_box.add_child(_label(String(featured.title), 30, COLOR_TEXT))
	var lead_body := _label(String(featured.body), 16, COLOR_MUTED)
	lead_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lead_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lead_box.add_child(lead_body)
	lead_box.add_child(_label("%s  •  TEMPORADA %d  •  SEMANA %02d" % [String(featured.get("source", featured_meta.source)), int(featured.get("season", 1)), int(featured.get("week", 1))], 12, COLOR_CYAN))

	var category_counts := {}
	for item: Dictionary in news:
		var category_id := String(item.get("category", "club"))
		category_counts[category_id] = int(category_counts.get(category_id, 0)) + 1
	var categories := GridContainer.new()
	categories.columns = _responsive_menu_columns()
	categories.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	categories.add_theme_constant_override("h_separation", 8)
	categories.add_theme_constant_override("v_separation", 8)
	root.add_child(categories)
	for category_id in category_counts:
		var meta: Dictionary = CareerEventManager.CATEGORY_META.get(String(category_id), CareerEventManager.CATEGORY_META.club)
		var category_panel := _panel()
		category_panel.custom_minimum_size.y = 62
		category_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		categories.add_child(category_panel)
		var category_label := _label("%s  %s  •  %d" % [String(meta.icon), String(meta.label), int(category_counts[category_id])], 13, Color(String(meta.color)), HORIZONTAL_ALIGNMENT_CENTER)
		category_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		category_panel.add_child(category_label)

	root.add_child(_label("ÚLTIMAS NOTÍCIAS", 19, COLOR_GOLD))
	var feed := GridContainer.new()
	feed.columns = _responsive_menu_columns()
	feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed.add_theme_constant_override("h_separation", 12)
	feed.add_theme_constant_override("v_separation", 12)
	root.add_child(feed)
	for index in range(1, mini(news.size(), 13)):
		var item: Dictionary = news[index]
		var item_meta: Dictionary = CareerEventManager.CATEGORY_META.get(String(item.get("category", "club")), CareerEventManager.CATEGORY_META.club)
		var card := _panel()
		card.custom_minimum_size.y = 210
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		feed.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 7)
		card.add_child(box)
		var item_top := HBoxContainer.new()
		box.add_child(item_top)
		var item_category := _label("%s  %s" % [String(item.get("icon", item_meta.icon)), String(item.get("category_label", item_meta.label))], 11, Color(String(item.get("color", item_meta.color))))
		item_category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_top.add_child(item_category)
		item_top.add_child(_label("S%02d  •  T%d" % [int(item.get("week", 1)), int(item.get("season", 1))], 10, COLOR_MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
		var item_title := _label(String(item.title), 18, COLOR_TEXT)
		item_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(item_title)
		var item_body := _label(String(item.body), 13, COLOR_MUTED)
		item_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(item_body)
		box.add_child(_label(String(item.get("source", item_meta.source)), 11, COLOR_CYAN))
	if news.size() > 13:
		root.add_child(_label("Arquivo da redação  •  exibindo 13 de %d publicações" % news.size(), 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))

func _populate_career_finances(root: VBoxContainer) -> void:
	root.add_child(_label("SALDO  •  € %s" % _format_number(int(CareerManager.state.career_credits)), 28, COLOR_GOLD))
	root.add_child(_label("TORCIDA %d/100  •  FOLHA € %s/ANO  •  receitas de bilheteria, produtos, sócios, prêmios e patrocínio" % [int(CareerManager.state.get("fan_reputation", 55)), _format_number(CareerTransferManager.squad_payroll(CareerManager.state))], 14, COLOR_CYAN))
	root.add_child(_label("Cosméticos ficam na Loja Oficial do jogo e o item equipado também aparece nas partidas da carreira.", 15, COLOR_CYAN))
	for transaction: Dictionary in CareerManager.state.transactions:
		var amount := int(transaction.amount)
		root.add_child(_label("%s€ %s  •  %s" % ["+" if amount > 0 else "", _format_number(amount), String(transaction.category).replace("_", " ").to_upper()], 14, COLOR_TEXT))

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

func show_career_pre_match() -> void:
	if not CareerManager.has_career() or CareerManager.next_match().is_empty():
		show_career_hub()
		return
	screen = &"career_pre_match"
	_clear_screen()
	var root := _career_screen_root("PRÉ-PARTIDA", show_career_hub)
	var athlete := CareerManager.active_athlete()
	var match_data := CareerManager.next_match()
	var opponent: Dictionary = match_data.opponent
	root.add_child(_label("%s  ×  %s" % [String(athlete.name).to_upper(), String(opponent.name).to_upper()], 29, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	root.add_child(_label("%s  •  %s" % [String(match_data.opponent_club), String(match_data.competition)], 15, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var analysis := _panel()
	root.add_child(analysis)
	var analysis_box := VBoxContainer.new()
	analysis.add_child(analysis_box)
	analysis_box.add_child(_label("ANÁLISE DO ADVERSÁRIO", 17, COLOR_GOLD))
	analysis_box.add_child(_label("Precisão %d  •  Efeito %d  •  Defesa %d  •  Controle %d  •  Mentalidade %d" % [int(opponent.precision), int(opponent.spin), int(opponent.defense), int(opponent.power_control), int(opponent.emotional_control)], 15, COLOR_TEXT))
	analysis_box.add_child(_label(_career_opponent_tendency(opponent), 14, COLOR_MUTED))
	var strategy_labels := {"balanced":"EQUILIBRADO", "aggressive":"AGRESSIVO", "defensive":"DEFENSIVO", "position":"POSIÇÃO", "precision":"PRECISÃO"}
	root.add_child(_label("ESTRATÉGIA  •  %s" % String(strategy_labels.get(String(CareerManager.state.strategy), "EQUILIBRADO")), 16, COLOR_CYAN))
	var strategies := GridContainer.new()
	strategies.name = "CareerStrategiesGrid"
	strategies.columns = _responsive_menu_columns()
	strategies.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strategies.add_theme_constant_override("h_separation", 8)
	strategies.add_theme_constant_override("v_separation", 8)
	root.add_child(strategies)
	for strategy_data in [["EQUILIBRADO", "balanced"], ["AGRESSIVO", "aggressive"], ["DEFENSIVO", "defensive"], ["POSIÇÃO", "position"], ["PRECISÃO", "precision"]]:
		strategies.add_child(_button(String(strategy_data[0]), Callable(self, "_career_set_strategy").bind(String(strategy_data[1])), String(CareerManager.state.strategy) == String(strategy_data[1]), 120))
	var bonuses: Dictionary = athlete.get("temporary_bonuses", {})
	var bonus_text := "Nenhum bônus preparado" if bonuses.is_empty() else "Bônus temporários: %s" % JSON.stringify(bonuses)
	root.add_child(_label("ENERGIA %d  •  FADIGA %d  •  %s" % [int(athlete.energy), int(athlete.fatigue), bonus_text], 14, COLOR_MUTED))
	root.add_child(_button("TREINO NA MESA REAL", Callable(self, "show_career_section").bind("training"), false))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	root.add_child(actions)
	actions.add_child(_button("JOGAR", Callable(self, "_start_career_match").bind("play"), true))
	actions.add_child(_button("ASSISTIR", Callable(self, "_start_career_match").bind("watch"), false))
	actions.add_child(_button("SIMULAR", _simulate_career_match, false))
	_enforce_career_touch_targets(root)

func _career_opponent_tendency(opponent: Dictionary) -> String:
	var weakest := "defesa"
	var weakest_value := int(opponent.get("defense", 50))
	for item in [["efeito lateral", "spin"], ["controle de força", "power_control"], ["jogo de tabela", "bank_shot"], ["controle emocional", "emotional_control"]]:
		if int(opponent.get(String(item[1]), 50)) < weakest_value:
			weakest = String(item[0])
			weakest_value = int(opponent.get(String(item[1]), 50))
	return "Tendência: perde eficiência sob pressão quando precisa de %s." % weakest

func _career_set_strategy(strategy: String) -> void:
	CareerManager.set_strategy(strategy)
	show_career_pre_match.call_deferred()

func _start_career_training(attribute: String) -> void:
	if not CareerManager.begin_training(attribute):
		return
	career_training_active = true
	career_match_active = false
	career_watch_active = false
	story_match_active = false
	tournament_match_active = false
	current_mode = &"practice"
	current_region = GameContent.region("velvet")
	current_npc = GameContent.npc("n00")
	show_match()

func _finish_career_training() -> void:
	if not career_training_active:
		return
	if game != null:
		game.paused = true
	var result := CareerManager.finish_training()
	career_training_active = false
	var score := int(result.get("score", 0))
	var bonus := int(result.get("bonus", 0))
	_show_career_message("TREINO %d/100" % score, "Bônus temporário +%d para a próxima partida. Fadiga +%d." % [bonus, int(result.get("fatigue", 0))], show_career_pre_match)

func _start_career_match(mode: String) -> void:
	var context := CareerManager.prepare_match(mode)
	if context.is_empty():
		return
	var opponent: Dictionary = context.opponent
	current_npc = {
		"id":String(opponent.id), "name":String(opponent.name), "portrait":absi(hash(String(opponent.id))) % 60,
		"difficulty":String(CareerAIStrategy._difficulty_for_overall(int(opponent.overall))), "personality":String(opponent.personality),
		"win":"Vitória importante para o clube.", "loss":"O calendário continua; é hora de ajustar a preparação.",
	}
	current_region = GameContent.region("velvet")
	current_mode = &"career_match"
	story_match_active = false
	tournament_match_active = false
	career_match_active = true
	career_watch_active = mode == "watch"
	career_match_assumed = false
	_selected_difficulty_active = false
	show_match()

func _simulate_career_match() -> void:
	var result := CareerManager.simulate_next_match()
	if result.is_empty():
		return
	var title := "VITÓRIA NA SIMULAÇÃO" if bool(result.won) else "DERROTA NA SIMULAÇÃO"
	var body := "Placar %d × %d  •  Chance calculada %d%%  •  Prêmio € %s" % [int(result.home_score), int(result.away_score), roundi(float(result.win_probability) * 100.0), _format_number(int(result.reward))]
	_show_career_message(title, body, show_career_hub)

func _assume_career_match() -> void:
	if game != null and game.assume_local_control():
		career_watch_active = false
		career_match_assumed = true

func _enforce_career_touch_targets(root: Node) -> void:
	MOBILE_UI_POLICY.enforce_touch_targets(root)
	var portrait := get_viewport_rect().size.y > get_viewport_rect().size.x
	if not portrait:
		return
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is Button:
			var button := current as Button
			button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 86.0)
		for child in current.get_children():
			pending.append(child)

func _run_career_integration_smoke() -> void:
	CareerManager.persistence_enabled = false
	CareerManager.state = CareerManager._default_state()
	if not CareerManager.create_career("Clube Teste"):
		push_error("CAREER_SMOKE: não criou carreira")
		get_tree().quit(1)
		return
	var base_profile := AIDifficultyProfile.for_id(&"normal")
	var base_sigma := base_profile.aim_sigma
	_start_career_match("watch")
	await get_tree().process_frame
	await get_tree().process_frame
	if game == null or not career_match_active or not game.career_watch_mode:
		push_error("CAREER_SMOKE: assistir não iniciou na mesa existente")
		get_tree().quit(1)
		return
	if game.ai.profile == base_profile or game.local_ai.profile == base_profile:
		push_error("CAREER_SMOKE: perfis da carreira não são isolados")
		get_tree().quit(1)
		return
	var neutral_cue := GameContent.cue("aurora")
	if not is_equal_approx(game.cue_power_multiplier, float(neutral_cue.power)) or not is_equal_approx(game.cue_spin_multiplier, float(neutral_cue.spin)):
		push_error("CAREER_SMOKE: cosmético oficial alterou a física da carreira")
		get_tree().quit(1)
		return
	if not is_equal_approx(AIDifficultyProfile.for_id(&"normal").aim_sigma, base_sigma):
		push_error("CAREER_SMOKE: perfil global da IA foi alterado")
		get_tree().quit(1)
		return
	if not game.assume_local_control():
		push_error("CAREER_SMOKE: não foi possível assumir a partida")
		get_tree().quit(1)
		return
	CareerManager.recover_interrupted_match()
	if not CareerManager.begin_training("precision"):
		push_error("CAREER_SMOKE: treino não iniciou")
		get_tree().quit(1)
		return
	CareerManager.record_training_pocket(3)
	var training_result := CareerManager.finish_training(91)
	if int(training_result.get("bonus", 0)) != 4 or int(CareerManager.active_athlete().precision) == int(CareerAthleteManager.effective_attributes(CareerManager.active_athlete()).precision):
		push_error("CAREER_SMOKE: bônus temporário inválido")
		get_tree().quit(1)
		return
	if not SaveService.defaults().has("career") or not SaveService.defaults().has("cosmetics") or int(SaveService.defaults().version) != SaveService.CURRENT_VERSION:
		push_error("CAREER_SMOKE: migração do save ausente")
		get_tree().quit(1)
		return
	career_training_active = false
	career_match_active = false
	career_watch_active = false
	career_underground_active = false
	_clear_screen()
	await get_tree().process_frame
	await get_tree().process_frame
	print("CAREER_INTEGRATION_SMOKE: PASS • mesa real, IA isolada, assumir, treino e save")
	get_tree().quit(0)

func _run_club_ui_smoke() -> void:
	if CareerManager.has_career():
		push_error("CLUB UI SMOKE: perfil isolado não iniciou vazio")
		get_tree().quit(1)
		return
	if not CareerManager.create_career("Clube Smoke"):
		push_error("CLUB UI SMOKE: criação da carreira falhou")
		get_tree().quit(1)
		return
	CareerManager.state["career_credits"] = 250000
	CareerManager.state.club["money"] = 250000
	for facility_id: String in ["training", "bar", "shop", "storage"]:
		CareerManager.state.club.facilities[facility_id] = 1
	CareerClubOperations.normalize_state(CareerManager.state)
	CareerManager._persist_changed()

	show_career_section("club")
	await get_tree().process_frame
	await get_tree().process_frame
	var environment: Node = safe_root.find_child("ClubEnvironment", true, false)
	if environment == null or screen != &"career_club":
		push_error("CLUB UI SMOKE: ClubEnvironment não abriu na cena principal")
		get_tree().quit(1)
		return
	var bar_area: ClubInteractable = environment.get_node_or_null("ClubCanvas/ClubWorld/PhysicalWorld/Building/Bar/InteractionArea") as ClubInteractable
	if bar_area == null:
		push_error("CLUB UI SMOKE: Area2D física do bar não foi encontrada")
		get_tree().quit(1)
		return
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	bar_area.call("_on_input_event", get_viewport(), touch, 0)
	await get_tree().process_frame
	var context_panel: Control = environment.get_node_or_null("ContextPanel") as Control
	if context_panel == null or not context_panel.visible:
		push_error("CLUB UI SMOKE: toque no bar não abriu a UI contextual")
		get_tree().quit(1)
		return

	var upgrade_result: Dictionary = CareerManager.upgrade_club("arena")
	if not bool(upgrade_result.get("ok", false)) or Array(CareerManager.state.club.get("construction_projects", [])).is_empty():
		push_error("CLUB UI SMOKE: obra real não foi iniciada")
		get_tree().quit(1)
		return

	for section_id: String in ["club_shop", "club_bar", "training", "finances", "club"]:
		show_career_section(section_id)
		await get_tree().process_frame
		await get_tree().process_frame
	show_career_hub()
	await get_tree().process_frame
	if screen != &"career_hub" or not SaveService.save_now():
		push_error("CLUB UI SMOKE: fechamento do clube ou persistência falhou")
		get_tree().quit(1)
		return
	print("CLUB UI SMOKE: PASS • abriu, navegou, iniciou obra, fechou e salvou")
	get_tree().quit(0)

func _run_club_reload_smoke() -> void:
	if not CareerManager.has_career() or String(CareerManager.state.club.get("name", "")) != "Clube Smoke":
		push_error("CLUB RELOAD SMOKE: carreira persistida não foi carregada na inicialização")
		get_tree().quit(1)
		return
	var projects: Array = CareerManager.state.club.get("construction_projects", [])
	if projects.is_empty() or String(Dictionary(projects[0]).get("facility_id", "")) != "arena":
		push_error("CLUB RELOAD SMOKE: obra não sobreviveu ao save/restart")
		get_tree().quit(1)
		return
	show_career_section("club")
	await get_tree().process_frame
	await get_tree().process_frame
	var restored_environment: Node = safe_root.find_child("ClubEnvironment", true, false)
	if restored_environment == null or restored_environment.get_node_or_null("ClubCanvas/ClubWorld/PhysicalWorld/Building/MainHall/Table01") == null:
		push_error("CLUB RELOAD SMOKE: clube salvo não reabriu")
		get_tree().quit(1)
		return
	show_career_hub()
	await get_tree().process_frame
	print("CLUB RELOAD SMOKE: PASS • save carregado após processo fechado e clube reaberto")
	get_tree().quit(0)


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
	var heading := _label("VERSUS • SALA ONLINE", 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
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
	_lan_address_input = LineEdit.new()
	_lan_address_input.placeholder_text = "CÓDIGO DE 6 CARACTERES"
	_lan_address_input.max_length = 6
	_lan_address_input.text = _lan_address_text
	_lan_address_input.virtual_keyboard_enabled = true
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
	_lan_address_input.focus_entered.connect(_request_lan_address_keyboard)
	_lan_address_input.gui_input.connect(func(event: InputEvent) -> void:
		if (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
			_request_lan_address_keyboard.call_deferred()
	)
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

func _request_lan_address_keyboard() -> void:
	if _lan_address_input == null or not is_instance_valid(_lan_address_input):
		return
	if _lan_keyboard_request_pending:
		return
	_lan_keyboard_request_pending = true
	_show_lan_address_keyboard.call_deferred()

func _show_lan_address_keyboard() -> void:
	_lan_keyboard_request_pending = false
	if _lan_address_input == null or not is_instance_valid(_lan_address_input):
		return
	_lan_address_input.grab_focus()
	_lan_address_input.caret_column = _lan_address_input.text.length()
	if OS.has_feature("android") or OS.has_feature("mobile"):
		var caret := _lan_address_input.caret_column
		DisplayServer.virtual_keyboard_show(
			_lan_address_input.text,
			_lan_address_input.get_global_rect(),
			DisplayServer.KEYBOARD_TYPE_DEFAULT,
			128,
			caret,
			caret
		)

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

func _on_lan_remote_cue_placement(requested_position: Vector2) -> void:
	if current_mode == &"lan_versus" and game != null:
		if not game.perform_remote_cue_placement(requested_position):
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
	root_box.add_theme_constant_override("separation", 14)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var modes_back := _button("‹  MENU", show_main_menu, false, 130)
	modes_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(modes_back)
	var heading := _label("MODOS ESPECIAIS", 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	root_box.add_child(_label("Oito desafios jogáveis, cada um com mesa, objetivo e condição de vitória próprios.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	root_box.add_child(_difficulty_selector_panel("DIFICULDADE DO RIVAL", "Vale para os oito modos abaixo, todos disputados contra a IA."))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = _responsive_menu_columns()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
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
	if not _tournament_automated_test:
		SaveService.record_match(player_won, pocketed_count, 0)
	TournamentManager.record_human_result(player_won, human_score, opponent_score)
	tournament_match_active = false
	var dialog := _modal_panel(Vector2(570, 470))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 13)
	dialog.add_child(box)
	box.add_child(_label("VITÓRIA" if player_won else "DERROTA", 38, COLOR_GOLD if player_won else Color("#ff7b82"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(TournamentManager.stage_label(String(finished_match.stage)), 15, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("PLACAR  •  %d × %d" % [human_score, opponent_score], 21, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var continuation := "Você segue vivo na competição." if player_won else ("A classificação ainda depende das partidas restantes." if String(finished_match.stage) == "groups" else "Sua campanha terminou, mas o torneio continuou até definir o campeão.")
	var continuation_label := _label(continuation, 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	continuation_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(continuation_label)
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
	root_box.add_theme_constant_override("separation", 14)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var back := _button("‹  MENU", show_main_menu, false, 130)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back)
	var heading := _label("MODO HISTÓRIA • A ÚLTIMA TACADA", 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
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
	root_box.add_theme_constant_override("separation", 14)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var story_back := _button("‹  SAVES", show_story_entry, false, 130)
	story_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(story_back)
	var heading := _label("MODO HISTÓRIA • A ÚLTIMA TACADA", 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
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
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 26)
	dialog_panel.add_child(layout)
	var identity := VBoxContainer.new()
	identity.custom_minimum_size.x = 285
	identity.add_theme_constant_override("separation", 9)
	layout.add_child(identity)
	_dialogue_portrait = _portrait(int(npc_data.portrait), Vector2(265, 315))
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
	var actions := HBoxContainer.new()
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
	_dialogue_next_button.text = "ACEITAR DESAFIO" if _dialogue_index == _dialogue_lines.size() - 1 else "CONTINUAR  ›"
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

func show_shop(focus_id: String = "", preserve_career_return: bool = false) -> void:
	await LoadingManager.preload_resources(SHOP_RESOURCE_PATHS, &"shop")
	if preserve_career_return:
		_customization_back_to_career = true
	elif screen != &"shop" and screen != &"customization":
		_customization_back_to_career = false
	screen = &"shop"
	_clear_screen()
	var focus := GameContent.cue(focus_id if not focus_id.is_empty() else String(SaveService.data.selected_cue))
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	safe_root.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var shop_back_action := show_career_hub if _customization_back_to_career else show_main_menu
	top.add_child(_button("‹  VOLTAR", shop_back_action, false, 130))
	var heading := _label("LOJA OFICIAL • TACOS", 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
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

func _equip_cue(cue_id: String) -> void:
	if SaveService.select_cue(cue_id):
		current_cue = GameContent.cue(cue_id)
		show_shop(cue_id)

func _open_customization() -> void:
	show_customization("table")

func show_customization(category: String = "cue", focus_id: String = "") -> void:
	if category == "cue":
		show_shop(focus_id, _customization_back_to_career)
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
	var back_action := show_career_hub if _customization_back_to_career else show_main_menu
	top.add_child(_button("‹  VOLTAR", back_action, false, 130))
	var heading := _label("LOJA OFICIAL • VISUAIS", 27, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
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
	var content: BoxContainer = VBoxContainer.new() if viewport_width < 900.0 else HBoxContainer.new()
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
	top.add_child(_button("‹  MENU", show_main_menu, false, 130))
	var heading := _label("OFICINA NEON", 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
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
	var cue_tab := _button("EQUIPAMENTO  •  %d" % GameContent.cues().size(), show_shop, active_tab == &"cues", 210)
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
	game = PoolSimulationScene.new()
	game.name = "PoolSimulation"
	var simulation_mode: StringName = current_mode if current_mode in [&"practice", &"eight_ball", &"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade"] else &"eight_ball"
	game.configure_mode(simulation_mode)
	if current_mode == &"lan_versus":
		game.configure_lan(MultiplayerManager.local_player, MultiplayerManager.is_host)
	current_cue = GameContent.cue(String(SaveService.data.selected_cue))
	game.configure_content(current_cue, current_region)
	game.configure_graphics_quality(StringName(SaveService.data.settings.get("graphics", "auto")))
	game.configure_cosmetics(CosmeticManager.match_loadout(), CosmeticManager.effect_quality(StringName(SaveService.data.settings.get("graphics", "auto"))))
	game.configure_ai_quality(&"high")
	game.configure_rival(String(current_npc.name), _rival_difficulty_for_match(), current_npc.get("personality", &"strategic"))
	game.status_changed.connect(_on_status_changed)
	game.turn_changed.connect(_on_turn_changed)
	game.match_finished.connect(_on_match_finished)
	game.motion_changed.connect(_on_motion_changed)
	game.pull_changed.connect(_on_pull_changed)
	game.mode_stats_changed.connect(_on_mode_stats_changed)
	game.point_race_changed.connect(_on_point_race_changed)
	game.group_assigned.connect(_on_group_assigned)
	game.ball_in_hand_changed.connect(_on_ball_in_hand_changed)
	if career_training_active:
		game.ball_pocketed.connect(CareerManager.record_training_pocket)
	if current_mode == &"lan_versus":
		game.lan_shot_requested.connect(MultiplayerManager.send_shot)
		game.lan_cue_placement_requested.connect(MultiplayerManager.send_cue_placement)
		game.network_cue_pose_requested.connect(MultiplayerManager.send_cue_pose)
		game.network_authoritative_shot_started.connect(MultiplayerManager.send_authoritative_shot_started)
		game.network_state_ready.connect(MultiplayerManager.send_state)
	add_child(game)
	move_child(game, 4)
	if career_match_active:
		var career_match_data := CareerManager.next_match()
		if not career_match_data.is_empty():
			game.configure_career_duel(
				CareerManager.ai_context_for(CareerManager.active_athlete(), true),
				CareerManager.ai_context_for(Dictionary(career_match_data.opponent), false),
				career_watch_active
			)
	if career_match_active or career_training_active:
		game.configure_career_cosmetic_physics(GameContent.cue("aurora"))

	var overlay := VBoxContainer.new()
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
	top.custom_minimum_size.y = 68 if current_mode == &"mode_61" else (52 if compact else 60)
	top.add_theme_constant_override("separation", 8 if compact else 15)
	overlay.add_child(top)
	var player_panel := _panel()
	player_panel.custom_minimum_size.x = 140 if compact else 210
	top.add_child(player_panel)
	var player_box := HBoxContainer.new()
	player_box.add_theme_constant_override("separation", 10)
	player_panel.add_child(player_box)
	turn_label = _label(String(CareerManager.active_athlete().get("name", tr(&"player_you"))) if career_match_active else tr(&"player_you"), 20, COLOR_CYAN)
	player_box.add_child(turn_label)
	group_label = _label(tr(&"group_open"), 16, COLOR_MUTED)
	group_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	player_box.add_child(group_label)
	var rival_portrait := _portrait(int(current_npc.portrait), Vector2(48, 48))
	rival_portrait.visible = not compact
	top.add_child(rival_portrait)
	var rival_info := VBoxContainer.new()
	rival_info.custom_minimum_size.x = 118 if compact else 170
	top.add_child(rival_info)
	var opponent_name := ("CONVIDADO" if MultiplayerManager.is_host else "ANFITRIÃO") if current_mode == &"lan_versus" else String(current_npc.name)
	rival_info.add_child(_label(opponent_name, 17, COLOR_GOLD))
	var active_difficulty_label := _match_difficulty_label(game.ai_difficulty).to_upper()
	var opponent_subtitle := "CARREIRA • %s" % ("CIRCUITO CLANDESTINO" if career_underground_active else ("ASSISTINDO IA × IA" if career_watch_active else "PARTIDA OFICIAL")) if career_match_active else ("TORNEIO • %s • IA %s" % [TournamentManager.stage_label(String(TournamentManager.state.get("current_stage", "groups"))), active_difficulty_label] if tournament_match_active else ("VERSUS • SALA ONLINE" if current_mode == &"lan_versus" else (("%s • %s • IA %s" % [String(current_npc.match_context), String(current_npc.mode_label).to_upper(), active_difficulty_label]) if story_match_active else (("%s • IA %s" % [_current_mode_name(), active_difficulty_label]) if _is_special_mode() else (("PARTIDA RÁPIDA • IA %s" % active_difficulty_label) if _selected_difficulty_active else String(current_region.difficulty_label))))))
	var opponent_subtitle_label := _label(opponent_subtitle, 12, COLOR_MUTED)
	opponent_subtitle_label.visible = not compact
	rival_info.add_child(opponent_subtitle_label)
	var match_center := VBoxContainer.new()
	match_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match_center.alignment = BoxContainer.ALIGNMENT_CENTER
	match_center.add_theme_constant_override("separation", 0)
	top.add_child(match_center)
	status_label = _label(tr(&"status_your_turn"), 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	status_label.visible = current_mode != &"mode_61"
	match_center.add_child(status_label)
	mode_stats_label = _label(game.get_mode_summary(), 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	mode_stats_label.visible = _is_special_mode() and current_mode != &"mode_61"
	match_center.add_child(mode_stats_label)
	if current_mode == &"mode_61":
		player_panel.visible = false
		rival_portrait.visible = false
		rival_info.visible = false
		mode_61_hud = Mode61HUD.new()
		mode_61_hud.configure("JOGADOR", opponent_name.to_upper(), game.point_rules.target_score)
		match_center.add_child(mode_61_hud)
	if career_watch_active:
		var assume_button := _button("ASSUMIR", _assume_career_match, true, 112)
		assume_button.custom_minimum_size.y = 62
		top.add_child(assume_button)
	elif career_training_active:
		var finish_training_button := _button("FINALIZAR TREINO", _finish_career_training, true, 180)
		finish_training_button.custom_minimum_size.y = 62
		top.add_child(finish_training_button)
	var pause_button := _button("Ⅱ", show_pause, false, 64)
	pause_button.custom_minimum_size.y = 62
	pause_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	top.add_child(pause_button)

	var play_row := HBoxContainer.new()
	play_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	play_row.add_theme_constant_override("separation", 8)
	overlay.add_child(play_row)
	ball_drawer = PocketedBallDrawer.new()
	ball_drawer.custom_minimum_size = Vector2(62 if compact else 76, 160)
	play_row.add_child(ball_drawer)
	game.ball_pocketed.connect(ball_drawer.add_ball)
	game.ball_respotted.connect(ball_drawer.remove_ball)
	_match_power_slot = Control.new()
	_match_power_slot.name = "PowerCueArea"
	_match_power_slot.custom_minimum_size = Vector2(82 if compact else 92, 236)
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
		side_controls.custom_minimum_size.x = 92 if compact else 104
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
		var bottom := HBoxContainer.new()
		bottom.add_theme_constant_override("separation", 8 if compact else 14)
		bottom_panel.add_child(bottom)
		controls_host = bottom
		var aim_hint := _label("MOUSE/TOQUE: ARRASTE PARA MIRAR", 15, COLOR_CYAN)
		aim_hint.visible = not compact
		bottom.add_child(aim_hint)
		pull_label = _label("PUXE O TACO E SOLTE PARA TACAR", 14 if compact else 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		pull_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bottom.add_child(pull_label)
	var aim_controls: BoxContainer
	if controls_on_side:
		aim_controls = VBoxContainer.new()
	else:
		aim_controls = HBoxContainer.new()
	aim_controls.add_theme_constant_override("separation", 7)
	if controls_on_side:
		aim_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_host.add_child(aim_controls)
	var side_button_width := (92 if compact else 104) if controls_on_side else 0
	aim_left_button = _button("◀", Callable(self, "_adjust_player_aim").bind(-1), false, side_button_width if controls_on_side else 68)
	aim_left_button.custom_minimum_size.y = 72
	aim_left_button.add_theme_font_size_override("font_size", 25)
	aim_left_button.tooltip_text = "Ajustar a linha de direção para a esquerda"
	aim_left_button.accessibility_name = "Mira para a esquerda"
	aim_left_button.button_down.connect(Callable(self, "_start_aim_hold").bind(-1))
	aim_left_button.button_up.connect(_stop_aim_hold)
	aim_controls.add_child(aim_left_button)
	aim_right_button = _button("▶", Callable(self, "_adjust_player_aim").bind(1), false, side_button_width if controls_on_side else 68)
	aim_right_button.custom_minimum_size.y = 72
	aim_right_button.add_theme_font_size_override("font_size", 25)
	aim_right_button.tooltip_text = "Ajustar a linha de direção para a direita"
	aim_right_button.accessibility_name = "Mira para a direita"
	aim_right_button.button_down.connect(Callable(self, "_start_aim_hold").bind(1))
	aim_right_button.button_up.connect(_stop_aim_hold)
	aim_controls.add_child(aim_right_button)
	powerup_button = _button("⚡" if compact or controls_on_side else "⚡  %d" % _powerup_total(), show_match_powerups, false, side_button_width if controls_on_side else (68 if compact else 104))
	powerup_button.custom_minimum_size.y = 72
	powerup_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if controls_on_side else Control.SIZE_SHRINK_END
	powerup_button.tooltip_text = "Abrir inventário de power-ups"
	powerup_button.visible = current_mode != &"lan_versus" and not career_match_active and not career_training_active and not (story_match_active and _editor_story_unlock_all)
	controls_host.add_child(powerup_button)
	spin_button = _button("●", show_spin_selector, false, side_button_width if controls_on_side else 72)
	spin_button.custom_minimum_size.y = 72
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

func _on_turn_changed(player: int, group_key: StringName) -> void:
	if turn_label == null:
		return
	var local_turn: bool = player == (game.local_player if current_mode == &"lan_versus" and game != null else 0)
	turn_label.text = tr(&"player_you") if local_turn else tr(&"player_rival")
	turn_label.modulate = COLOR_CYAN if local_turn else COLOR_GOLD
	if current_mode == &"mode_61" and mode_61_hud != null and game != null:
		mode_61_hud.update_scores(game.point_rules.scores.duplicate(), game.point_rules.current_player, -1, 0, [], "", true)
	var local_group: StringName = game.rules.group_label(game.local_player) if current_mode == &"lan_versus" and game != null else group_key
	group_label.text = tr(local_group)
	if spin_button != null and is_instance_valid(spin_button):
		spin_button.disabled = not local_turn or (game != null and game.ball_in_hand)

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
	if pull_label != null:
		pull_label.text = "BOLAS EM MOVIMENTO…" if moving else "PUXE O TACO E SOLTE PARA TACAR"
		pull_label.modulate = COLOR_MUTED if moving else COLOR_TEXT
	if spin_button != null and is_instance_valid(spin_button):
		spin_button.disabled = moving
	if aim_left_button != null and is_instance_valid(aim_left_button):
		aim_left_button.disabled = moving
	if aim_right_button != null and is_instance_valid(aim_right_button):
		aim_right_button.disabled = moving

func _on_ball_in_hand_changed(active: bool) -> void:
	if active:
		_stop_aim_hold()
	if pull_label != null and is_instance_valid(pull_label):
		pull_label.text = "BOLA NA MÃO • ARRASTE A BRANCA E SOLTE" if active else "PUXE O TACO E SOLTE PARA TACAR"
		pull_label.modulate = COLOR_CYAN if active else COLOR_TEXT
	if spin_button != null and is_instance_valid(spin_button):
		spin_button.disabled = active
	if aim_left_button != null and is_instance_valid(aim_left_button):
		aim_left_button.disabled = active
	if aim_right_button != null and is_instance_valid(aim_right_button):
		aim_right_button.disabled = active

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
	if career_training_active:
		box.add_child(_button("FINALIZAR TREINO", func() -> void: _close_modal(); _finish_career_training(), true))
	elif career_match_active:
		box.add_child(_button("ABANDONAR PARTIDA", _leave_career_match, false))
	elif current_mode != &"lan_versus":
		box.add_child(_button(tr(&"restart"), _restart_match))
		box.add_child(_button(tr(&"settings"), func() -> void: _close_modal(); show_settings()))
	if not career_training_active and not career_match_active:
		box.add_child(_button(tr(&"main_menu"), _return_to_menu))

func _resume_match() -> void:
	_close_modal()
	if game != null:
		game.paused = false

func _restart_match() -> void:
	_close_modal()
	if game != null:
		game.paused = false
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
	career_watch_active = false
	career_match_assumed = false
	career_underground_active = false
	show_career_hub()

func _on_match_finished(player_won: bool, pocketed_count: int) -> void:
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
		SaveService.record_match(player_won, pocketed_count, reward)
		if first_story_victory:
			SaveService.record_story_victory(current_npc, GameContent.region_index(current_region))
			if String(current_npc.id) == "n59":
				ending_definition = SaveService.resolve_story_ending()
	elif _is_special_mode():
		SaveService.record_challenge(player_won, pocketed_count, reward)
	elif current_mode not in [&"practice", &"lan_versus"]:
		SaveService.record_match(player_won, pocketed_count, reward)
	var dialog := _modal_panel(Vector2(560, 490) if story_match_active or current_mode == &"mode_61" else Vector2(470, 360))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	var result_title := String(ending_definition.get("title", "")) if not ending_definition.is_empty() else ("VITÓRIA DE TESTE" if player_won and editor_story_test else ("DERROTA DE TESTE" if editor_story_test else ("DISTRITO CONCLUÍDO" if district_completed_now else (tr(&"victory") if player_won else tr(&"defeat")))))
	box.add_child(_label(result_title, 38, COLOR_GOLD if player_won else COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var result_text := String(ending_definition.get("body", "")) if not ending_definition.is_empty() else (String(current_npc.win if player_won else current_npc.loss) if story_match_active else (("Você venceu o duelo na rede local!" if player_won else "O outro jogador venceu o duelo.") if current_mode == &"lan_versus" else (("Você venceu o Modo 61!" if player_won else "%s venceu o Modo 61." % String(current_npc.name)) if current_mode == &"mode_61" else (("Objetivo cumprido. Recompensa do desafio recebida!" if player_won else "Objetivo não concluído. Ajuste a estratégia e tente novamente.") if _is_special_mode() else String(current_npc.win if player_won else current_npc.loss)))))
	var story_line := _label(result_text, 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	story_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(story_line)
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

func _finish_career_match(player_won: bool, pocketed_count: int) -> void:
	var result: Dictionary = CareerManager.complete_underground_match(player_won, {"home_score":1 if player_won else 0, "away_score":0 if player_won else 1, "mode":"play"}) if career_underground_active else CareerManager.complete_real_match(player_won, 1 if player_won else 0, 0 if player_won else 1, career_match_assumed)
	career_match_active = false
	career_watch_active = false
	var was_underground: bool = career_underground_active
	career_underground_active = false
	var dialog := _modal_panel(Vector2(540, 410))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	box.add_child(_label("VITÓRIA" if player_won else "DERROTA", 38, COLOR_GOLD if player_won else COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("CIRCUITO CLANDESTINO" if was_underground else "PARTIDA DA CARREIRA%s" % (" • VOCÊ ASSUMIU O CONTROLE" if career_match_assumed else ""), 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var detail_text: String = "Aposta € %s  •  Retorno € %s  •  Saldo %s€ %s" % [_format_number(int(result.get("bet", 0))), _format_number(int(result.get("payout", 0))), "+" if int(result.get("net", 0)) >= 0 else "", _format_number(int(result.get("net", 0)))] if was_underground else "Bolas encaçapadas: %d  •  Prêmio: € %s  •  Ranking: %s%d" % [pocketed_count, _format_number(int(result.get("reward", 0))), "+" if int(result.get("ranking_delta", 0)) >= 0 else "", int(result.get("ranking_delta", 0))]
	box.add_child(_label(detail_text, 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	if was_underground and bool(Dictionary(result.get("risk", {})).get("occurred", false)):
		box.add_child(_label("CONSEQUÊNCIA  •  %s" % String(Dictionary(result.risk).get("label", "Risco concretizado")), 13, Color("#ff668c"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_button("CONTINUAR CARREIRA", func() -> void: _close_modal(); show_career_hub(), true))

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
	return current_mode in [&"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade"]

func _current_mode_name() -> String:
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
	var dialog := _modal_panel(Vector2(680, 720) if _editor_admin_available() else Vector2(680, 660))
	var scroll: ScrollContainer = TouchScrollContainerScene.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialog.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	box.add_child(_label(tr(&"settings"), 30, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var language := _option_row(box, &"language", ["Português", "English", "Español"], ["pt_BR", "en", "es"], String(SaveService.data.settings.language))
	var scheme := _option_row(box, &"control_scheme", [tr(&"simplified"), tr(&"advanced")], ["simplified", "advanced"], String(SaveService.data.settings.control_scheme))
	var vibration := _option_row(box, &"vibration", [tr(&"reduced"), tr(&"enabled"), tr(&"disabled")], ["reduced", "on", "off"], String(SaveService.data.settings.vibration))
	var graphics := _option_row(box, &"GRÁFICOS", ["Automático", "Baixo", "Médio", "Alto"], ["auto", "low", "medium", "high"], String(SaveService.data.settings.get("graphics", "auto")))
	var sensitivity_value := snappedf(float(SaveService.data.settings.get("sensitivity", 1.0)), 0.2)
	var sensitivity := _option_row(box, &"SENSIBILIDADE DA MIRA", ["Precisa", "Equilibrada", "Rápida"], ["0.8", "1.0", "1.2"], "%.1f" % sensitivity_value)
	var text_scale_value := snappedf(float(SaveService.data.settings.get("text_scale", 1.0)), 0.05)
	var selected_text_scale := "0.9" if text_scale_value < 0.95 else ("1.15" if text_scale_value > 1.075 else "1.0")
	var text_scale := _option_row(box, &"TAMANHO DO TEXTO", ["Compacto", "Padrão", "Grande"], ["0.9", "1.0", "1.15"], selected_text_scale)
	var aim := CheckButton.new()
	aim.text = tr(&"aim_assist")
	aim.button_pressed = bool(SaveService.data.settings.aim_assist)
	aim.custom_minimum_size.y = 48
	box.add_child(aim)
	var high_contrast := CheckButton.new()
	high_contrast.text = "Alto contraste"
	high_contrast.button_pressed = bool(SaveService.data.settings.get("high_contrast", false))
	high_contrast.custom_minimum_size.y = MOBILE_UI_POLICY.MINIMUM_TOUCH_TARGET
	box.add_child(high_contrast)
	if _editor_admin_available():
		var admin_panel := _panel()
		box.add_child(admin_panel)
		var admin_box := VBoxContainer.new()
		admin_box.add_theme_constant_override("separation", 7)
		admin_panel.add_child(admin_box)
		admin_box.add_child(_label("FERRAMENTAS DO EDITOR", 15, COLOR_GOLD))
		admin_box.add_child(_label("Libera temporariamente os distritos sem alterar moedas, vitórias ou o save.", 12, COLOR_MUTED))
		var admin_row := HBoxContainer.new()
		admin_row.add_theme_constant_override("separation", 8)
		admin_box.add_child(admin_row)
		var admin_code := LineEdit.new()
		admin_code.placeholder_text = "Código administrativo"
		admin_code.secret = true
		admin_code.custom_minimum_size = Vector2(0, 50)
		admin_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		admin_code.add_theme_font_size_override("font_size", 17)
		admin_row.add_child(admin_code)
		var admin_feedback := _label("Disponível somente ao executar pelo editor Godot.", 12, COLOR_CYAN)
		admin_box.add_child(admin_feedback)
		var unlock_action := func() -> void:
			_apply_editor_admin_code(admin_code.text, admin_feedback)
		var admin_button := _button("DESBLOQUEAR", unlock_action, true, 155)
		admin_button.size_flags_horizontal = Control.SIZE_SHRINK_END
		admin_row.add_child(admin_button)
		admin_code.text_submitted.connect(func(_value: String) -> void: unlock_action.call())
	var save_action := func() -> void:
		SaveService.data.settings.language = String(language.get_meta("selected_value", "pt_BR"))
		SaveService.data.settings.control_scheme = String(scheme.get_meta("selected_value", "simplified"))
		SaveService.data.settings.vibration = String(vibration.get_meta("selected_value", "reduced"))
		SaveService.data.settings.graphics = String(graphics.get_meta("selected_value", "auto"))
		SaveService.data.settings.sensitivity = clampf(float(sensitivity.get_meta("selected_value", "1.0")), 0.8, 1.2)
		SaveService.data.settings.text_scale = clampf(float(text_scale.get_meta("selected_value", "1.0")), 0.9, 1.2)
		SaveService.data.settings.high_contrast = high_contrast.button_pressed
		SaveService.data.settings.ai_quality = "high"
		SaveService.data.settings.aim_assist = aim.button_pressed
		TranslationServer.set_locale(String(SaveService.data.settings.language))
		SaveService.save_now()
		_close_modal()
		if was_playing and game != null:
			game.paused = false
	box.add_child(_button(tr(&"save_close"), save_action, true))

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
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(shade)
	var viewport_size := get_viewport_rect().size
	var fitted_size := Vector2(minf(panel_size.x, viewport_size.x - 32.0), minf(panel_size.y, viewport_size.y - 32.0))
	var panel := _panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = -fitted_size * 0.5
	panel.size = fitted_size
	modal.add_child(panel)
	return panel

func _close_modal() -> void:
	if _dialogue_tween != null and _dialogue_tween.is_valid():
		_dialogue_tween.kill()
	_dialogue_tween = null
	if modal != null:
		modal.queue_free()
		modal = null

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

func _portrait(index: int, minimum_size: Vector2) -> TextureRect:
	var atlas := AtlasTexture.new()
	var source: Texture2D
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
	var portrait := TextureRect.new()
	portrait.texture = atlas
	portrait.custom_minimum_size = minimum_size
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return portrait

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
	var button: Button = APP_UI_FACTORY.button(text_value, action, primary, minimum_width, COLOR_TEXT, COLOR_CYAN, COLOR_GOLD)
	button.add_theme_font_size_override("font_size", MOBILE_UI_POLICY.font_size(17, SaveService.data.settings))
	return button

func _label(text_value: String, font_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var accessible_color: Color = MOBILE_UI_POLICY.text_color(color, COLOR_MUTED, SaveService.data.settings)
	return APP_UI_FACTORY.label(text_value, MOBILE_UI_POLICY.font_size(font_size, SaveService.data.settings), accessible_color, alignment)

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
	elif screen == &"customization":
		if _customization_back_to_career:
			show_career_hub()
		else:
			show_main_menu()
	elif screen == &"quick_match_setup":
		show_main_menu()
	elif screen == &"regions" or screen == &"shop" or screen == &"modes" or screen == &"lan_lobby":
		if screen == &"lan_lobby":
			MultiplayerManager.disconnect_session()
		show_main_menu()
	elif screen == &"story":
		show_regions()
	elif screen == &"menu":
		show_quit_confirmation()
