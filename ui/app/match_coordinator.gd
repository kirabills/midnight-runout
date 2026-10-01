class_name MatchCoordinator
extends RefCounted
## Cria e conecta uma partida sem alterar simulação, regras, IA ou protocolo.

var _app_root: Control

func _init(app_root: Control) -> void:
	_app_root = app_root

func create_game() -> PoolSimulation:
	var game_scene := _app_root.get("PoolSimulationScene") as Script
	var game := game_scene.new() as PoolSimulation
	game.name = "PoolSimulation"

	var current_mode: StringName = _app_root.get("current_mode")
	var simulation_mode: StringName = (
		current_mode
		if current_mode in [
			&"practice",
			&"eight_ball",
			&"nine_ball",
			&"ten_ball",
			&"odd_even",
			&"mode_61",
			&"time_attack",
			&"precision",
			&"trick_shot",
			&"arcade",
			&"lucky_ball",
			&"challenge",
		]
		else &"eight_ball"
	)
	game.configure_mode(simulation_mode)
	if current_mode == &"challenge":
		var training_active: bool = _app_root.get("challenge_training_active")
		var challenge_config: Dictionary = (
			_app_root.get("challenge_training_config")
			if training_active
			else ChallengeModeManager.current_challenge()
		)
		game.configure_challenge(challenge_config)
	if MultiplayerManager.active:
		game.configure_lan(MultiplayerManager.local_player, MultiplayerManager.is_host)

	var current_cue: Dictionary = GameContent.cue(String(SaveService.data.selected_cue))
	var current_region: Dictionary = _app_root.get("current_region")
	var current_npc: Dictionary = _app_root.get("current_npc")
	_app_root.set("current_cue", current_cue)
	game.configure_content(current_cue, current_region)
	var graphics_quality := StringName(SaveService.data.settings.get("graphics", "auto"))
	game.configure_graphics_quality(graphics_quality)
	game.configure_cosmetics(
		CosmeticManager.match_loadout(),
		CosmeticManager.effect_quality(graphics_quality),
	)
	game.configure_ai_quality(&"high")
	var rival_cue := GameContent.cue(String(current_npc.get("cue_id", "cue_01")))
	var rival_difficulty: StringName = _app_root.call("_rival_difficulty_for_match")
	game.configure_rival(
		String(current_npc.name),
		rival_difficulty,
		current_npc.get("personality", &"strategic"),
		rival_cue,
	)
	_connect_game_signals(game)
	if MultiplayerManager.active:
		_connect_online_signals(game)
	return game

func _connect_game_signals(game: PoolSimulation) -> void:
	game.status_changed.connect(Callable(_app_root, "_on_status_changed"))
	game.turn_changed.connect(Callable(_app_root, "_on_turn_changed"))
	game.turn_clock_changed.connect(Callable(_app_root, "_on_turn_clock_changed"))
	game.match_finished.connect(Callable(_app_root, "_on_match_finished"))
	game.motion_changed.connect(Callable(_app_root, "_on_motion_changed"))
	game.pull_changed.connect(Callable(_app_root, "_on_pull_changed"))
	game.mode_stats_changed.connect(Callable(_app_root, "_on_mode_stats_changed"))
	game.point_race_changed.connect(Callable(_app_root, "_on_point_race_changed"))
	game.group_assigned.connect(Callable(_app_root, "_on_group_assigned"))
	game.ball_in_hand_changed.connect(Callable(_app_root, "_on_ball_in_hand_changed"))

func _connect_online_signals(game: PoolSimulation) -> void:
	game.lan_shot_requested.connect(MultiplayerManager.send_shot)
	game.lan_cue_placement_requested.connect(MultiplayerManager.send_cue_placement)
	game.network_cue_pose_requested.connect(MultiplayerManager.send_cue_pose)
	game.network_authoritative_shot_started.connect(MultiplayerManager.send_authoritative_shot_started)
	game.network_state_ready.connect(MultiplayerManager.send_state)
	game.network_resync_requested.connect(MultiplayerManager.request_state_sync)
