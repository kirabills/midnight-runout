class_name PoolSimulation
extends Node2D

class AITaskWrapper extends RefCounted:
	var ai: PoolAIController
	var result: Dictionary
	func execute(b: Array, l: Array[int], r: float, c: Dictionary) -> void:
		result = ai.choose_shot(b, l, r, c)

class BallInHandTaskWrapper extends RefCounted:
	var ai: PoolAIController
	var result: Vector2 = Vector2.ZERO
	func execute(b: Array, l: Array[int], r: float, c: Dictionary) -> void:
		result = ai.choose_ball_in_hand_position(b, l, r, c)

signal status_changed(message_key: String)
signal turn_changed(player: int, group_key: StringName)
signal match_finished(player_won: bool, pocketed_count: int)
signal motion_changed(moving: bool)
signal pull_changed(value: float)
signal mode_stats_changed(summary: String)
signal ball_pocketed(ball_number: int)
signal ball_respotted(ball_number: int)
signal group_assigned(player: int, group_key: StringName)
signal ball_in_hand_changed(active: bool)
signal point_race_changed(scores: Array[int], current_player: int, scoring_player: int, shot_gain: int, shot_balls: Array[int], message: String)
signal lan_shot_requested(angle: float, power: float, spin: Vector2, cue_id: String)
signal lan_cue_placement_requested(position: Vector2)
signal network_state_ready(state: Dictionary)

class BallState extends RefCounted:
	var number: int
	var position: Vector2
	var previous_position: Vector2
	var velocity: Vector2 = Vector2.ZERO
	var spin: Vector2 = Vector2.ZERO
	var angular_velocity: Vector3 = Vector3.ZERO
	var orientation: Quaternion = Quaternion()
	var previous_orientation: Quaternion = Quaternion()
	var rolling_ratio: float = 1.0
	var motion_state: StringName = &"stopped"
	var distance_travelled: float = 0.0
	var rotation: float = 0.0
	var pocketed: bool = false

	func _init(ball_number: int, start: Vector2) -> void:
		number = ball_number
		position = start
		previous_position = start
		if ball_number != 0:
			# Os selos opostos começam voltados para a câmera e depois percorrem
			# naturalmente a esfera conforme distância / raio.
			orientation = Quaternion(Vector3.RIGHT, -PI * 0.5)
		previous_orientation = orientation

const TABLE_SIZE := Vector2(1000.0, 500.0)
const BALL_RADIUS := 12.0
const HEAD_STRING_X := TABLE_SIZE.x * 0.25
const OPENING_PLACEMENT_MAX_X := HEAD_STRING_X - 0.5
const POCKET_RADIUS := 21.5
const CORNER_POCKET_RADIUS := 22.5
const CUSHION_DEPTH := 17.0
const CORNER_MOUTH_GAP := 34.0
const MIDDLE_MOUTH_GAP := 33.5
const CORNER_JAW_BEVEL := 15.0
const MIDDLE_JAW_BEVEL := 10.0
const JAW_FACE_THICKNESS := 1.8
const NUMBER_MARKING_RADIUS_RATIO := 0.445
const TABLE_CORNER_BLOCK_RADIUS := 32.0
const CORNER_POCKET_COLLAR_RADIUS := 27.5
const MIDDLE_POCKET_COLLAR_RADIUS := 29.0
const FIXED_STEP := 1.0 / 120.0
const COLORS: Array[Color] = [
	Color.WHITE, Color("#f7d047"), Color("#2b70d6"), Color("#dc3d44"), Color("#7f43c8"),
	Color("#f08a31"), Color("#2f9a66"), Color("#77352d"), Color("#161a25"), Color("#f7d047"),
	Color("#2b70d6"), Color("#dc3d44"), Color("#7f43c8"), Color("#f08a31"), Color("#2f9a66"), Color("#77352d")
]
const CUE_ATLAS := preload("res://assets/cues/cue_atlas_premium.png")
const CUE_ATLAS_PRO_2 := preload("res://assets/cues/cue_atlas_professional_2.png")
const BALL_SURFACE_3D_SHADER := preload("res://gameplay/physics/ball_surface_3d.gdshader")

# Faixas usadas pelo catálogo de tacos. Os valores exibidos permanecem os do
# conteúdo, mas a física os converte em capacidades claras e sem saturação.
const CUE_POWER_STAT_RANGE := Vector2(0.90, 1.20)
const CUE_AIM_STAT_RANGE := Vector2(0.92, 1.25)
const CUE_SPIN_STAT_RANGE := Vector2(0.82, 1.25)
const CUE_CONTROL_STAT_RANGE := Vector2(0.94, 1.24)

var balls: Array[BallState] = []
var profile: PhysicsProfile = PhysicsProfile.balanced()
var rules := EightBallRules.new()
var nine_rules := NineBallRules.new()
var point_rules := PointRaceRules.new()
var ai := PoolAI.new()
@export_group("Modo 61")
@export_range(1, 999, 1) var mode_61_winning_score: int = 61
@export var mode_61_continue_turn_after_pot: bool = true
@export_range(0, 100, 1) var mode_61_foul_point_penalty: int = 0
@export var mode_61_show_remaining_points: bool = true
@export_group("")
var aim_angle: float = 0.0
var shot_power: float = 0.55
var selected_spin := Vector2.ZERO
var controls_locked: bool = false
var paused: bool = false
var practice_mode: bool = false
var game_mode: StringName = &"eight_ball"
var mode_time_remaining: float = 0.0
var mode_score: int = 0
var mode_shots_left: int = 0
var mode_combo: int = 0
var felt_color := Color("#1689ae")
var rail_color := Color("#731d22")
var table_accent := Color("#75d7ed")
var cue_color := Color("#b67b3d")
var cue_accent := Color("#54e4ef")
var cue_power_multiplier: float = 1.0
var cue_spin_multiplier: float = 1.0
var cue_aim_multiplier: float = 1.0
var cue_control_multiplier: float = 1.0
var cue_design_index: int = 0
var cue_content_id: String = "aurora"
var ai_difficulty: StringName = &"normal"
var ai_personality: Variant = &"strategic"
var ai_quality: StringName = &"high"
var cue_pull: float = 0.0
var rival_name: String = "Rival"
var rival_target: int = 0
var rival_score: int = 0
var rival_combo: int = 0
var rival_turns: int = 0
var rival_skill: float = 0.58
var legendary_trajectory: bool = false
var ball_in_hand: bool = false
var _powerup_trajectory_shots: int = 0
var _powerup_control_shots: int = 0

var _accumulator: float = 0.0
var _still_time: float = 0.0
var _shot_active: bool = false
var _first_hit: int = -1
var _pocketed_this_shot: Array[int] = []
var _total_player_pocketed: int = 0
var _drag_touch: int = -1
var _pull_touch: int = -1
var _pull_start := Vector2.ZERO
var _last_drag := Vector2.ZERO
var _play_area := Rect2()
var _table_origin := Vector2.ZERO
var _render_scale: float = 1.0
var _mode_finished: bool = false
var _required_ball_at_shot_start: int = -1
var _pocket_effects: Array[Dictionary] = []
var _impact_effects: Array[Dictionary] = []
var _mouse_restore_position := Vector2.ZERO
var _pull_inverted: bool = false
var _cue_sprite: Sprite2D
var _duel_rng := RandomNumberGenerator.new()
var _special_rival_active := false
var _special_rival_physical_shot := false
var _special_rival_final_turn := false
var _placing_touch: int = -1
var _ai_cue_visible: bool = false
var _rack_shot_number: int = 0
var _rail_after_contact: bool = false
var _rail_balls: Dictionary = {}
var lan_mode: bool = false
var lan_authoritative: bool = false
var local_player: int = 0
var _network_sync_accumulator: float = 0.0
var _network_status: String = ""
var _network_result_emitted: bool = false
var _network_position_targets: Dictionary = {}
var _network_rotation_targets: Dictionary = {}
var _network_orientation_targets: Dictionary = {}
var physics_debug_enabled: bool = false
var _ai_analysis_token: int = 0
var _ai_debug_visualizer: AIDebugVisualizer
var _ai_has_ball_in_hand: bool = false
var opening_player: int = 0
var _opening_player_override: int = -1
var _starter_rng := RandomNumberGenerator.new()
var _opening_placement_active: bool = false
var _opening_draw_visible: bool = false
var _opening_draw_result_revealed: bool = false
var _opening_draw_phase: float = 0.0
var _match_started_msec: int = 0
var _ball_viewport_3d: SubViewport
var _ball_world_3d: Node3D
var _ball_meshes_3d: Dictionary = {}
var _ball_textures_3d: Dictionary = {}
var _ball_sphere_mesh_3d: SphereMesh

func _ready() -> void:
	set_process(true)
	set_process_input(true)
	_starter_rng.randomize()
	ai.configure_quality(ai_quality)
	ai.configure(ai_difficulty, ai_personality)
	if OS.is_debug_build():
		physics_debug_enabled = bool(ProjectSettings.get_setting("debug/physics_visualizer", false))
		_ai_debug_visualizer = AIDebugVisualizer.new()
		_ai_debug_visualizer.enabled = bool(ProjectSettings.get_setting("debug/ai_visualizer", false))
		add_child(_ai_debug_visualizer)
	_setup_equipped_cue_sprite()
	new_match()
	_setup_ball_3d_renderer()
	_sync_ball_3d_visuals()
	_refresh_layout()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _pull_touch == 999:
		cancel_pointer_control()

func configure_content(cue_data: Dictionary, region_data: Dictionary) -> void:
	felt_color = Color(String(region_data.felt))
	rail_color = Color(String(region_data.rail))
	table_accent = Color(String(region_data.accent))
	cue_color = Color(String(cue_data.color))
	cue_accent = Color(String(cue_data.accent))
	_assign_cue_attributes(cue_data)
	cue_design_index = int(cue_data.get("sprite_index", 0))
	legendary_trajectory = String(cue_data.get("rarity", "")) == "LENDÁRIO"
	ai_difficulty = region_data.difficulty

func _assign_cue_attributes(cue_data: Dictionary) -> void:
	cue_content_id = String(cue_data.get("id", "aurora"))
	cue_power_multiplier = float(cue_data.get("power", 0.90))
	cue_spin_multiplier = float(cue_data.get("spin", 0.82))
	cue_aim_multiplier = float(cue_data.get("aim", 0.92))
	cue_control_multiplier = float(cue_data.get("control", 0.94))

func _cue_stat_quality(value: float, stat_range: Vector2) -> float:
	return clampf(inverse_lerp(stat_range.x, stat_range.y, value), 0.0, 1.0)

func cue_attribute_effects() -> Dictionary:
	var power_quality := _cue_stat_quality(cue_power_multiplier, CUE_POWER_STAT_RANGE)
	var aim_quality := _cue_stat_quality(cue_aim_multiplier, CUE_AIM_STAT_RANGE)
	var spin_quality := _cue_stat_quality(cue_spin_multiplier, CUE_SPIN_STAT_RANGE)
	var control_quality := _cue_stat_quality(cue_control_multiplier, CUE_CONTROL_STAT_RANGE)
	return {
		"power_quality": power_quality,
		"aim_quality": aim_quality,
		"spin_quality": spin_quality,
		"control_quality": control_quality,
		"maximum_speed_multiplier": lerpf(0.88, 1.08, power_quality),
		"spin_capacity": lerpf(0.68, 1.0, spin_quality),
		"aim_line_distance": lerpf(520.0, 1120.0, aim_quality),
		"object_line_distance": lerpf(105.0, 260.0, aim_quality),
		"cushion_line_distance": lerpf(240.0, 430.0, aim_quality),
		"aim_input_scale": lerpf(1.08, 0.64, control_quality),
		"minimum_speed_multiplier": lerpf(1.12, 0.72, control_quality),
	}

func _cue_shot_speed(normalized_power: float, boost_multiplier: float = 1.0) -> float:
	var effects := cue_attribute_effects()
	var shaped_power := pow(clampf(normalized_power, 0.0, 1.0), profile.power_curve_exponent)
	var minimum_speed := profile.minimum_strike_speed * float(effects.minimum_speed_multiplier)
	var maximum_speed := profile.maximum_speed * float(effects.maximum_speed_multiplier) * boost_multiplier
	return lerpf(minimum_speed, maximum_speed, shaped_power)

func _cue_strike_spin(requested_spin: Vector2, boosted: bool = false) -> Vector2:
	var capacity := float(cue_attribute_effects().spin_capacity) * (1.12 if boosted else 1.0)
	return (requested_spin.limit_length(1.0) * capacity).limit_length(1.0)

func player_aim_step() -> float:
	var aim_scale := float(cue_attribute_effects().aim_input_scale)
	if _powerup_control_shots > 0:
		aim_scale *= 0.72
	return deg_to_rad(0.35) * aim_scale

func _player_aim_input_scale() -> float:
	var aim_scale := float(cue_attribute_effects().aim_input_scale)
	return aim_scale * (0.72 if _powerup_control_shots > 0 else 1.0)

func configure_mode(mode: StringName) -> void:
	game_mode = mode
	practice_mode = mode == &"practice"

func configure_lan(player: int, authoritative: bool) -> void:
	lan_mode = true
	local_player = clampi(player, 0, 1)
	lan_authoritative = authoritative
	ai_difficulty = &"normal"

func configure_ai_quality(_value: StringName) -> void:
	# A qualidade computacional é fixa no máximo. A dificuldade continua sendo
	# definida pelo perfil do rival, nunca por reduzir a leitura da mesa.
	ai_quality = &"high"
	ai.configure_quality(&"high")

func configure_rival(opponent_name: String, difficulty: StringName, personality_descriptor: Variant = &"strategic") -> void:
	rival_name = opponent_name
	ai_personality = personality_descriptor
	ai.configure(difficulty, personality_descriptor)
	ai_difficulty = ai.profile.id
	var level: int = int({&"beginner":0, &"easy":1, &"normal":2, &"hard":3, &"professional":4, &"master":5}.get(ai_difficulty, 2))
	rival_skill = [0.34, 0.44, 0.56, 0.70, 0.84, 0.985][level]
	match game_mode:
		&"nine_ball": rival_target = 1
		&"mode_61": rival_target = mode_61_winning_score
		&"time_attack": rival_target = 1500
		&"precision": rival_target = 4
		&"trick_shot": rival_target = 3
		&"arcade": rival_target = 1500
	_duel_rng.seed = hash("%s:%s" % [opponent_name, game_mode])

func new_match() -> void:
	_ai_analysis_token += 1
	_ai_has_ball_in_hand = false
	_play_audio(&"stop_cue")
	balls.clear()
	rules.reset()
	nine_rules.reset()
	point_rules.target_score = mode_61_winning_score
	point_rules.continue_turn_after_pot = mode_61_continue_turn_after_pot
	point_rules.foul_point_penalty = mode_61_foul_point_penalty
	point_rules.show_remaining_points = mode_61_show_remaining_points
	point_rules.reset()
	_match_started_msec = Time.get_ticks_msec()
	_rack_shot_number = 0
	_rail_after_contact = false
	_rail_balls.clear()
	aim_angle = 0.0
	shot_power = 0.55
	selected_spin = Vector2.ZERO
	cue_pull = 0.0
	controls_locked = false
	_shot_active = false
	_total_player_pocketed = 0
	_mode_finished = false
	mode_score = 0
	mode_combo = 0
	rival_score = 0
	rival_combo = 0
	rival_turns = 0
	_special_rival_active = false
	_special_rival_physical_shot = false
	_special_rival_final_turn = false
	_placing_touch = -1
	_ai_cue_visible = false
	ball_in_hand = false
	_powerup_trajectory_shots = 0
	_powerup_control_shots = 0
	_network_sync_accumulator = 0.0
	_network_result_emitted = false
	_network_position_targets.clear()
	_network_rotation_targets.clear()
	_network_orientation_targets.clear()
	_opening_placement_active = true
	_opening_draw_visible = false
	_opening_draw_result_revealed = false
	_opening_draw_phase = 0.0
	ball_in_hand_changed.emit(false)
	mode_time_remaining = 75.0 if game_mode == &"time_attack" else 0.0
	mode_shots_left = {&"precision": 6, &"trick_shot": 3, &"arcade": 12}.get(game_mode, 0)
	# A saída começa com bola na mão atrás da linha de cabeça.
	balls.append(BallState.new(0, Vector2(230, 250)))
	if game_mode == &"nine_ball":
		_rack_nine_ball()
	elif game_mode == &"precision":
		_rack_positions([1, 2, 3, 4, 5, 6], [Vector2(790, 70), Vector2(790, 430), Vector2(520, 70), Vector2(520, 430), Vector2(845, 250), Vector2(610, 250)])
	elif game_mode == &"trick_shot":
		_rack_positions([3, 7, 11], [Vector2(865, 75), Vector2(505, 250), Vector2(865, 425)])
	else:
		_rack_standard()
	opening_player = _draw_opening_player()
	rules.current_player = opening_player
	nine_rules.current_player = opening_player
	point_rules.current_player = opening_player
	_network_status = "SORTEANDO QUEM COMEÇA…"
	status_changed.emit(_network_status)
	turn_changed.emit(opening_player, rules.group_label(opening_player))
	controls_locked = true
	if is_inside_tree():
		_opening_draw_visible = true
		if not lan_mode or lan_authoritative:
			_run_opening_draw_sequence.call_deferred(_ai_analysis_token)
	else:
		_activate_opening_turn(_ai_analysis_token)
	_emit_mode_stats()
	if game_mode == &"mode_61":
		_emit_initial_point_race_state.call_deferred(_ai_analysis_token)
	_emit_network_state_now.call_deferred()
	queue_redraw()

func _emit_initial_point_race_state(expected_token: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree() or expected_token != _ai_analysis_token or game_mode != &"mode_61":
		return
	_sync_point_race_scores()
	_emit_point_race_update(-1, 0, [], "PRIMEIRO A %d VENCE" % point_rules.target_score)

func _run_opening_draw_sequence(expected_token: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree() or expected_token != _ai_analysis_token or _rack_shot_number != 0:
		return
	_opening_draw_visible = true
	_opening_draw_result_revealed = false
	_network_status = "SORTEANDO QUEM COMEÇA…"
	status_changed.emit(_network_status)
	_emit_network_state_now()
	var elapsed := 0.0
	while elapsed < 1.35:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if not is_inside_tree() or expected_token != _ai_analysis_token:
			return
		var frame_delta := minf(get_process_delta_time(), 0.05)
		elapsed += frame_delta
		queue_redraw()
	_opening_draw_result_revealed = true
	_network_status = "SORTEIO • %s COMEÇA" % _opening_starter_name()
	status_changed.emit(_network_status)
	turn_changed.emit(opening_player, rules.group_label(opening_player))
	_emit_network_state_now()
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree() or expected_token != _ai_analysis_token:
		return
	_opening_draw_visible = false
	_activate_opening_turn(expected_token)

func _opening_starter_name() -> String:
	if opening_player == local_player:
		return "VOCÊ"
	if lan_mode:
		return "CONVIDADO" if local_player == 0 else "ANFITRIÃO"
	return rival_name.to_upper()

func _activate_opening_turn(expected_token: int) -> void:
	if expected_token != _ai_analysis_token or _rack_shot_number != 0:
		return
	_network_status = "SORTEIO • %s COMEÇA • posicione a branca atrás da linha" % _opening_starter_name()
	if lan_mode:
		_begin_ball_in_hand(false)
		controls_locked = not _is_local_turn()
	elif opening_player == 0:
		_begin_ball_in_hand(false)
		controls_locked = false
	else:
		_ai_has_ball_in_hand = true
		controls_locked = true
		if is_inside_tree():
			_begin_opening_ai_turn.call_deferred(expected_token)
	status_changed.emit(_network_status)
	turn_changed.emit(opening_player, rules.group_label(opening_player))
	ball_in_hand_changed.emit(ball_in_hand)
	_emit_network_state_now()
	queue_redraw()

func _draw_opening_player() -> int:
	if practice_mode:
		return 0
	if _opening_player_override in [0, 1]:
		return _opening_player_override
	if lan_mode and not lan_authoritative:
		return 0
	if not is_inside_tree():
		return 0
	return _starter_rng.randi_range(0, 1)

func _begin_opening_ai_turn(expected_token: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.25).timeout
	if not is_inside_tree() or expected_token != _ai_analysis_token or opening_player != 1 or rules.is_finished or _mode_finished:
		return
	if _is_special_mode():
		_start_special_rival_turn(false)
	else:
		_start_ai_turn()

func _rack_standard() -> void:
	# 8 no centro; uma lisa e uma listrada nos dois cantos inferiores (WPA 4.2).
	var rack_numbers: Array[int] = [1, 9, 2, 10, 8, 3, 11, 4, 12, 5, 6, 13, 14, 7, 15]
	var index := 0
	for row in range(5):
		for column in range(row + 1):
			var x := 675.0 + row * BALL_RADIUS * 1.76
			var y := TABLE_SIZE.y * 0.5 + (column - row * 0.5) * BALL_RADIUS * 2.04
			balls.append(BallState.new(rack_numbers[index], Vector2(x, y)))
			index += 1

func _rack_nine_ball() -> void:
	_rack_positions(
		[1, 2, 3, 4, 9, 5, 6, 7, 8],
		[Vector2(675, 250), Vector2(697, 238), Vector2(697, 262), Vector2(719, 226), Vector2(719, 250), Vector2(719, 274), Vector2(741, 238), Vector2(741, 262), Vector2(763, 250)]
	)

func _rack_positions(numbers: Array, positions: Array) -> void:
	for index in range(mini(numbers.size(), positions.size())):
		balls.append(BallState.new(int(numbers[index]), positions[index]))

func _refresh_layout() -> void:
	var viewport_size := get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	var play_area := _play_area if _play_area.size.x > 1.0 and _play_area.size.y > 1.0 else Rect2(Vector2(20, 75), Vector2(viewport_size.x - 40.0, viewport_size.y - 155.0))
	var visual_margin := Vector2(80.0, 80.0)
	_render_scale = minf(play_area.size.x / (TABLE_SIZE.x + visual_margin.x), play_area.size.y / (TABLE_SIZE.y + visual_margin.y))
	_render_scale = maxf(_render_scale, 0.05)
	var visual_size := (TABLE_SIZE + visual_margin) * _render_scale
	var visual_origin := play_area.position + (play_area.size - visual_size) * 0.5
	_table_origin = visual_origin + visual_margin * 0.5 * _render_scale
	if _ai_debug_visualizer != null:
		_ai_debug_visualizer.position = _table_origin
		_ai_debug_visualizer.scale = Vector2.ONE * _render_scale
	queue_redraw()

func set_play_area(area: Rect2) -> void:
	if _play_area.is_equal_approx(area):
		return
	_play_area = area
	_refresh_layout()

func adjust_aim(delta_radians: float) -> void:
	if controls_locked or paused or ball_in_hand or not _is_local_turn() or rules.is_finished or _mode_finished:
		return
	aim_angle = wrapf(aim_angle + delta_radians, -PI, PI)
	queue_redraw()

func set_power(value: float) -> void:
	shot_power = clampf(value, 0.08, 1.0)
	queue_redraw()

func set_spin(value: Vector2) -> void:
	selected_spin = value.limit_length(1.0)
	queue_redraw()

func activate_powerup(powerup_id: String) -> bool:
	if lan_mode or paused or controls_locked or not _is_local_turn() or rules.is_finished or _mode_finished:
		return false
	match powerup_id:
		"ball_in_hand":
			if ball_in_hand:
				return false
			_begin_ball_in_hand(false)
			status_changed.emit("POWER-UP: MOVA A BOLA BRANCA")
		"precision_line":
			if _powerup_trajectory_shots > 0:
				return false
			_powerup_trajectory_shots = 1
			status_changed.emit("POWER-UP: LINHA PRO ATIVA")
		"control_boost":
			if _powerup_control_shots > 0:
				return false
			_powerup_control_shots = 1
			status_changed.emit("POWER-UP: CONTROLE TOTAL ATIVO")
		_:
			return false
	queue_redraw()
	return true

func shoot() -> bool:
	if controls_locked or paused or ball_in_hand or not _is_local_turn() or rules.is_finished or _mode_finished:
		return false
	if lan_mode and not lan_authoritative:
		controls_locked = true
		lan_shot_requested.emit(aim_angle, shot_power, selected_spin, cue_content_id)
		status_changed.emit("Tacada enviada ao anfitrião…")
		return true
	return _execute_shot(aim_angle, shot_power, selected_spin)

func perform_remote_shot(angle: float, power: float, spin: Vector2, remote_cue_data: Dictionary = {}) -> bool:
	if not lan_mode or not lan_authoritative or rules.current_player != 1 or _shot_active or paused or ball_in_hand or rules.is_finished:
		return false
	var local_cue_attributes := {
		"id": cue_content_id,
		"power": cue_power_multiplier,
		"spin": cue_spin_multiplier,
		"aim": cue_aim_multiplier,
		"control": cue_control_multiplier,
	}
	if not remote_cue_data.is_empty():
		_assign_cue_attributes(remote_cue_data)
	var started := _execute_shot(angle, power, spin)
	_assign_cue_attributes(local_cue_attributes)
	return started

func _execute_shot(angle: float, power: float, spin: Vector2) -> bool:
	if not is_finite(angle) or not is_finite(power) or not is_finite(spin.x) or not is_finite(spin.y):
		return false
	aim_angle = angle
	shot_power = clampf(power, 0.08, 1.0)
	selected_spin = spin.limit_length(1.0)
	var cue := _ball_by_number(0)
	if cue == null or cue.pocketed:
		return false
	_opening_placement_active = false
	controls_locked = true
	_shot_active = true
	_first_hit = -1
	_pocketed_this_shot.clear()
	_rail_after_contact = false
	_rail_balls.clear()
	_required_ball_at_shot_start = _lowest_active_object_ball()
	_still_time = 0.0
	var boosted := _powerup_control_shots > 0
	var boost_multiplier: float = 1.10 if boosted else 1.0
	var strike_spin := _cue_strike_spin(selected_spin, boosted)
	_prepare_ball_shot(cue, Vector2.RIGHT.rotated(aim_angle), _cue_shot_speed(shot_power, boost_multiplier), strike_spin)
	if boosted:
		_powerup_control_shots = 0
	if _powerup_trajectory_shots > 0:
		_powerup_trajectory_shots -= 1
	_play_audio(&"play_cue", shot_power)
	motion_changed.emit(true)
	_network_status = String(&"status_balls_moving")
	status_changed.emit(_network_status)
	_haptic(20)
	_emit_network_state_now()
	return true

func _process(delta: float) -> void:
	if paused:
		_play_audio(&"stop_cue")
		_play_audio(&"update_roll", 0.0)
		return
	if _opening_draw_visible:
		_opening_draw_phase += delta
	if lan_mode and not lan_authoritative:
		for ball in balls:
			if _network_position_targets.has(ball.number) and not ball.pocketed and not (ball.number == 0 and ball_in_hand and _placing_touch != -1):
				ball.position = ball.position.lerp(Vector2(_network_position_targets[ball.number]), clampf(delta * 18.0, 0.0, 1.0))
				ball.rotation = lerp_angle(ball.rotation, float(_network_rotation_targets.get(ball.number, ball.rotation)), clampf(delta * 18.0, 0.0, 1.0))
				if _network_orientation_targets.has(ball.number):
					ball.orientation = ball.orientation.slerp(Quaternion(_network_orientation_targets[ball.number]), clampf(delta * 18.0, 0.0, 1.0)).normalized()
					ball.previous_orientation = ball.orientation
		_update_visual_effects(delta)
		_sync_ball_3d_visuals()
		queue_redraw()
		return
	if game_mode == &"time_attack" and not _mode_finished and not _special_rival_active:
		mode_time_remaining = maxf(0.0, mode_time_remaining - delta)
		_emit_mode_stats()
		if mode_time_remaining <= 0.0:
			_finish_special_mode(mode_score >= rival_target or mode_score > rival_score)
			return
	if _shot_active:
		_accumulator += minf(delta, 0.05)
		while _accumulator >= FIXED_STEP:
			_step_simulation(FIXED_STEP)
			_accumulator -= FIXED_STEP
		if _all_stopped():
			_play_audio(&"stop_cue")
			_still_time += delta
			if _still_time >= 0.28:
				_finish_shot()
		else:
			_still_time = 0.0
		_play_audio(&"update_roll", clampf(_maximum_ball_speed() / 760.0, 0.0, 1.0))
	else:
		_play_audio(&"update_roll", 0.0)
	_update_visual_effects(delta)
	_sync_ball_3d_visuals()
	if lan_mode and lan_authoritative:
		_network_sync_accumulator += delta
		if _network_sync_accumulator >= 0.05:
			_network_sync_accumulator = 0.0
			network_state_ready.emit(get_network_state())
	queue_redraw()

func _update_visual_effects(delta: float) -> void:
	for effect in _pocket_effects:
		effect.time = float(effect.time) + delta
	for effect in _impact_effects:
		effect.time = float(effect.time) + delta
	_pocket_effects = _pocket_effects.filter(func(effect: Dictionary) -> bool: return float(effect.time) < 0.42)
	_impact_effects = _impact_effects.filter(func(effect: Dictionary) -> bool: return float(effect.time) < 0.16)

func _step_simulation(delta: float) -> void:
	var maximum_velocity := 0.0
	for ball in balls:
		if not ball.pocketed:
			ball.previous_position = ball.position
			ball.previous_orientation = ball.orientation
			maximum_velocity = maxf(maximum_velocity, ball.velocity.length())
	var substeps := clampi(ceili(maximum_velocity * delta / (BALL_RADIUS * 0.55)), 1, profile.maximum_substeps)
	var sub_delta := delta / float(substeps)
	for _substep in range(substeps):
		for ball in balls:
			if ball.pocketed:
				continue
			var start_position: Vector2 = ball.position
			ball.position += ball.velocity * sub_delta
			ball.distance_travelled += start_position.distance_to(ball.position)
			_apply_motion_decay(ball, sub_delta)
			_integrate_ball_orientation(ball, sub_delta)
			_check_pocket_or_cushion(ball, sub_delta)
		for first_index in range(balls.size()):
			for second_index in range(first_index + 1, balls.size()):
				_resolve_ball_collision(balls[first_index], balls[second_index])

func _apply_motion_decay(ball: BallState, delta: float) -> void:
	var speed: float = ball.velocity.length()
	var planar_angular := Vector2(ball.angular_velocity.x, ball.angular_velocity.y)
	var rolling_angular := Vector2(ball.velocity.y, -ball.velocity.x) / BALL_RADIUS
	var angular_slip: float = planar_angular.distance_to(rolling_angular)
	if speed <= profile.sleep_speed and angular_slip <= profile.sleep_angular_speed:
		ball.velocity = Vector2.ZERO
		ball.angular_velocity = Vector3(0.0, 0.0, move_toward(ball.angular_velocity.z, 0.0, profile.spin_decay * delta))
		ball.spin = ball.spin.move_toward(Vector2.ZERO, profile.spin_decay * delta)
		ball.rolling_ratio = 1.0
		ball.motion_state = &"stopped"
		return
	var surface_velocity := Vector2(-ball.angular_velocity.y, ball.angular_velocity.x) * BALL_RADIUS
	var slip_velocity := ball.velocity - surface_velocity
	if slip_velocity.length() > 5.0 and speed > profile.sleep_speed:
		ball.motion_state = &"sliding"
		ball.rolling_ratio = move_toward(ball.rolling_ratio, 0.0, profile.rolling_transition_rate * delta)
		ball.velocity = ball.velocity.move_toward(surface_velocity, profile.sliding_deceleration * 0.34 * delta)
		var transition: float = clampf(profile.rolling_transition_rate * delta, 0.0, 1.0)
		planar_angular = planar_angular.lerp(rolling_angular, transition)
		ball.angular_velocity.x = planar_angular.x
		ball.angular_velocity.y = planar_angular.y
	else:
		ball.motion_state = &"rolling"
		ball.rolling_ratio = move_toward(ball.rolling_ratio, 1.0, profile.rolling_transition_rate * delta)
		ball.velocity = ball.velocity.move_toward(Vector2.ZERO, profile.cloth_deceleration * delta)
		if ball.velocity.length() < profile.sleep_speed * 4.0:
			ball.velocity *= exp(-profile.low_speed_damping * delta)
		ball.angular_velocity.x = ball.velocity.y / BALL_RADIUS
		ball.angular_velocity.y = -ball.velocity.x / BALL_RADIUS
	ball.angular_velocity.z *= exp(-profile.spin_decay * delta)
	ball.spin *= exp(-profile.spin_decay * delta)
	if ball.velocity.length() > profile.maximum_speed:
		ball.velocity = ball.velocity.limit_length(profile.maximum_speed)

func _prepare_ball_shot(ball: BallState, direction: Vector2, speed: float, english: Vector2) -> void:
	var safe_direction: Vector2 = direction.normalized()
	if safe_direction.length_squared() < 0.5:
		safe_direction = Vector2.RIGHT
	ball.velocity = safe_direction * clampf(speed, profile.minimum_strike_speed * 0.68, profile.maximum_speed * 1.12)
	ball.spin = english.limit_length(1.0)
	var rolling_axis := Vector3(safe_direction.y, -safe_direction.x, 0.0)
	var rolling_speed: float = ball.velocity.length() / BALL_RADIUS
	var launch_roll: float = clampf(0.12 + ball.spin.y * 1.12, -0.72, 1.48)
	ball.angular_velocity = rolling_axis * rolling_speed * launch_roll
	ball.angular_velocity.z = ball.spin.x * rolling_speed * 0.68
	ball.motion_state = &"sliding"
	ball.rolling_ratio = 0.0

func _integrate_ball_orientation(ball: BallState, delta: float) -> void:
	# Converte o eixo da simulação 2D (x, y, câmera) para o mundo 3D
	# (x, altura, profundidade). Assim uma bola indo para a direita gira em
	# torno de -Z e uma bola descendo a mesa gira em torno de +X.
	var world_angular_velocity := Vector3(ball.angular_velocity.x, ball.angular_velocity.z, ball.angular_velocity.y)
	var angular_speed: float = world_angular_velocity.length()
	if angular_speed <= 0.0001:
		return
	var angular_step := Quaternion(world_angular_velocity / angular_speed, angular_speed * delta)
	ball.orientation = (angular_step * ball.orientation).normalized()
	ball.rotation += ball.angular_velocity.z * delta

func _check_pocket_or_cushion(ball: BallState, delta: float = FIXED_STEP) -> void:
	for pocket in _pocket_positions():
		var pocket_distance: float = ball.position.distance_to(pocket)
		var capture_radius: float = _pocket_capture_radius(pocket)
		var assist_radius: float = capture_radius * profile.pocket_assist_radius
		if pocket_distance < assist_radius and pocket_distance > capture_radius and pocket_distance > 0.001:
			var inward: Vector2 = ball.position.direction_to(pocket)
			var capture_strength: float = 1.0 - pocket_distance / assist_radius
			var escaping_speed: float = -ball.velocity.dot(inward)
			if escaping_speed < ball.velocity.length() * 0.62:
				ball.velocity += inward * capture_strength * profile.pocket_funnel_acceleration * delta
		if pocket_distance <= capture_radius:
			var pocket_speed := ball.velocity.length()
			ball.pocketed = true
			ball.velocity = Vector2.ZERO
			ball.angular_velocity = Vector3.ZERO
			ball.motion_state = &"pocketed"
			if not _pocketed_this_shot.has(ball.number):
				_pocketed_this_shot.append(ball.number)
			var local_player_scored := (point_rules.current_player == local_player) if game_mode == &"mode_61" else (rules.current_player == local_player if not _is_special_mode() else not _special_rival_physical_shot)
			if local_player_scored and not _special_rival_physical_shot and ball.number != 0:
				_total_player_pocketed += 1
			_haptic(14)
			_play_audio(&"play_pocket", clampf(pocket_speed / 720.0, 0.2, 1.0))
			_pocket_effects.append({"position":pocket, "color":COLORS[ball.number], "time":0.0, "number":ball.number})
			ball_pocketed.emit(ball.number)
			return
	var speed_before_cushion := ball.velocity.length()
	var bounced := _resolve_cushion_collision(ball)
	if ball.position.x < BALL_RADIUS:
		ball.position.x = BALL_RADIUS
		bounced = _apply_cushion_response(ball, Vector2.RIGHT) or bounced
	elif ball.position.x > TABLE_SIZE.x - BALL_RADIUS:
		ball.position.x = TABLE_SIZE.x - BALL_RADIUS
		bounced = _apply_cushion_response(ball, Vector2.LEFT) or bounced
	if ball.position.y < BALL_RADIUS:
		ball.position.y = BALL_RADIUS
		bounced = _apply_cushion_response(ball, Vector2.DOWN) or bounced
	elif ball.position.y > TABLE_SIZE.y - BALL_RADIUS:
		ball.position.y = TABLE_SIZE.y - BALL_RADIUS
		bounced = _apply_cushion_response(ball, Vector2.UP) or bounced
	if bounced:
		if ball.number != 0:
			_rail_balls[ball.number] = true
		if _first_hit != -1:
			_rail_after_contact = true
		_play_audio(&"play_cushion", clampf(speed_before_cushion / 850.0, 0.08, 1.0))
		_impact_effects.append({"position":ball.position, "color":table_accent, "time":0.0, "size":clampf(speed_before_cushion / 140.0, 2.0, 8.0)})

func _resolve_ball_collision(a: BallState, b: BallState) -> void:
	if a.pocketed or b.pocketed:
		return
	var delta := b.position - a.position
	var distance_squared := delta.length_squared()
	var diameter := BALL_RADIUS * 2.0
	if distance_squared >= diameter * diameter or distance_squared < 0.0001:
		return
	var distance := sqrt(distance_squared)
	var normal := delta / distance
	var overlap := diameter - distance
	a.position -= normal * overlap * 0.5
	b.position += normal * overlap * 0.5
	var relative_speed: float = (b.velocity - a.velocity).dot(normal)
	if relative_speed >= 0.0:
		return
	var impact_speed: float = -relative_speed
	var restitution: float = lerpf(0.82, profile.ball_restitution, clampf(impact_speed / 320.0, 0.0, 1.0))
	var impulse: float = -(1.0 + restitution) * relative_speed * 0.5
	a.velocity -= normal * impulse
	b.velocity += normal * impulse
	var tangent: Vector2 = normal.orthogonal()
	var relative_tangent: float = (b.velocity - a.velocity).dot(tangent)
	var spin_transfer: float = (a.spin.x - b.spin.x) * impact_speed * 0.018
	var tangent_impulse: float = clampf(
		-relative_tangent * profile.ball_tangent_friction + spin_transfer,
		-absf(impulse) * 0.075,
		absf(impulse) * 0.075
	)
	a.velocity -= tangent * tangent_impulse
	b.velocity += tangent * tangent_impulse
	a.angular_velocity.z += tangent_impulse / BALL_RADIUS
	b.angular_velocity.z -= tangent_impulse / BALL_RADIUS
	var cue_ball: BallState = a if a.number == 0 else (b if b.number == 0 else null)
	if cue_ball != null and absf(cue_ball.spin.y) > 0.02:
		var follow_direction: Vector2 = normal if cue_ball == a else -normal
		var follow_factor: float = profile.top_spin_collision_factor if cue_ball.spin.y > 0.0 else profile.back_spin_collision_factor
		cue_ball.velocity += follow_direction * impact_speed * cue_ball.spin.y * follow_factor
		cue_ball.spin.y *= 0.46
	a.spin.x *= 0.82
	b.spin.x *= 0.82
	var collision_strength := clampf(-relative_speed / 900.0, 0.04, 1.0)
	_play_audio(&"play_ball_collision", collision_strength)
	_impact_effects.append({"position":a.position.lerp(b.position, 0.5), "color":Color.WHITE, "time":0.0, "size":lerpf(2.0, 7.0, collision_strength)})
	if _shot_active and _first_hit == -1:
		if a.number == 0 and b.number != 0:
			_first_hit = b.number
		elif b.number == 0 and a.number != 0:
			_first_hit = a.number

func _finish_shot() -> void:
	_shot_active = false
	if _special_rival_physical_shot:
		_finish_special_rival_shot()
		return
	var scratch := _pocketed_this_shot.has(0)
	if _is_special_mode():
		_finish_special_shot(scratch)
		return
	if practice_mode:
		var practice_opening_miss := _rack_shot_number == 0 and _first_hit < 0
		if _rack_shot_number == 0:
			_rack_shot_number += 1
		if practice_opening_miss:
			_restore_cue_after_opening_miss()
			_begin_ball_in_hand(false)
		elif scratch:
			_begin_ball_in_hand()
		controls_locked = false
		var practice_status := "FALTA NA SAÍDA • reposicione a branca na área inicial" if practice_opening_miss else ("BOLA NA MÃO • arraste a branca e solte para posicionar" if scratch else "status_your_turn")
		status_changed.emit(practice_status)
		motion_changed.emit(false)
		return
	var previous_groups := rules.groups.duplicate()
	var shooter := rules.current_player
	var is_break := _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome := rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, balls, _rail_after_contact, is_break, _rail_balls.size())
	if shooter == 1:
		ai.metrics.record_outcome(bool(outcome.foul), scratch, _pocketed_this_shot.any(func(number: int) -> bool: return number != 0))
	_rack_shot_number += 1
	if bool(outcome.get("spot_eight", false)):
		_respot_object_ball(8)
	for player in range(2):
		if previous_groups[player] == EightBallRules.Group.OPEN and rules.groups[player] != EightBallRules.Group.OPEN:
			group_assigned.emit(player, rules.group_label(player))
	if outcome.foul:
		_play_audio(&"play_foul")
	if opening_no_contact:
		_restore_cue_after_opening_miss()
	elif scratch:
		_respot_cue()
	if rules.is_finished:
		controls_locked = true
		_network_status = String(outcome.reason)
		status_changed.emit(_network_status)
		match_finished.emit(rules.winner == local_player, _total_player_pocketed)
		_emit_network_state_now()
		return
	turn_changed.emit(rules.current_player, rules.group_label(rules.current_player))
	_network_status = String(outcome.reason if outcome.foul else (&"status_your_turn" if _is_local_turn() else &"status_ai_thinking"))
	status_changed.emit(_network_status)
	motion_changed.emit(false)
	if lan_mode:
		if outcome.foul:
			_begin_ball_in_hand(false)
		controls_locked = not _is_local_turn()
		_emit_network_state_now()
		return
	if rules.current_player == 0:
		controls_locked = false
		if outcome.foul:
			_begin_ball_in_hand(false)
	else:
		_set_ball_in_hand(false)
		if outcome.foul:
			# Após qualquer falta, a IA recebe bola na mão e escolhe a partir de
			# uma posição livre em vez de ser obrigada a jogar de onde ficou.
			if not opening_no_contact:
				_respot_cue()
			_ai_has_ball_in_hand = true
		controls_locked = true
		_start_ai_turn()

func _finish_special_shot(scratch: bool) -> void:
	var pocketed_objects := 0
	for ball_number in _pocketed_this_shot:
		if ball_number != 0:
			pocketed_objects += 1
	if game_mode == &"nine_ball":
		_finish_nine_ball_player_shot(scratch)
		return
	if game_mode == &"mode_61":
		_finish_point_race_player_shot(scratch)
		return
	var opening_no_contact := _rack_shot_number == 0 and _first_hit < 0
	_rack_shot_number += 1
	if opening_no_contact:
		_restore_cue_after_opening_miss()
		_set_ball_in_hand(false)
		_ai_has_ball_in_hand = true
		mode_combo = 0
	elif scratch:
		# A bola na mão pertence ao rival que entra, não ao jogador que faltou.
		_respot_cue()
		_set_ball_in_hand(false)
		_ai_has_ball_in_hand = true
		mode_combo = 0
	var valid_pocketed := 0 if scratch else pocketed_objects
	if game_mode == &"time_attack":
		mode_score += valid_pocketed * 100
		status_changed.emit("Relógio correndo: encaçape todas as bolas!")
	elif game_mode == &"precision":
		mode_shots_left -= 1
		mode_score += valid_pocketed
		status_changed.emit("Precisão: %d de 4 bolas necessárias." % mode_score)
	elif game_mode == &"trick_shot":
		mode_shots_left -= 1
		mode_score += valid_pocketed
		status_changed.emit("Trick shot: use tabelas e efeito para limpar a mesa.")
	elif game_mode == &"arcade":
		mode_shots_left -= 1
		mode_combo = mode_combo + 1 if valid_pocketed > 0 else 0
		mode_score += valid_pocketed * 100 * maxi(mode_combo, 1)
		status_changed.emit("Arcade: mantenha a sequência para multiplicar pontos.")
	_emit_mode_stats()
	if mode_score >= rival_target:
		_finish_special_mode(true)
		return
	if _object_balls_remaining() == 0:
		_finish_special_mode(mode_score > rival_score)
		return
	var no_attempts_left := game_mode != &"time_attack" and mode_shots_left <= 0
	_start_special_rival_turn(no_attempts_left)

func _finish_point_race_player_shot(scratch: bool) -> void:
	var is_break: bool = _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome: Dictionary = point_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, _rail_after_contact, is_break, _rail_balls.size(), _active_object_numbers())
	_rack_shot_number += 1
	_apply_point_race_penalty_ball(int(outcome.get("penalty_ball_removed", -1)))
	_sync_point_race_scores()
	var foul: bool = bool(outcome.foul)
	var gained: int = int(outcome.points_gained)
	var scoring_player: int = int(outcome.get("scoring_player", 0))
	var scored_balls: Array[int] = []
	for value: Variant in Array(outcome.scored_balls):
		scored_balls.append(int(value))
	if foul:
		_play_audio(&"play_foul")
		if opening_no_contact:
			_restore_cue_after_opening_miss()
		else:
			_respot_cue()
		_set_ball_in_hand(false)
		_ai_has_ball_in_hand = true
	_emit_point_race_update(scoring_player, gained, scored_balls, String(outcome.milestone))
	_emit_mode_stats()
	motion_changed.emit(false)
	if point_rules.is_finished:
		_finish_special_mode(point_rules.winner == 0)
		return
	if _object_balls_remaining() == 0:
		_rerack_point_race_tiebreak()
	if bool(outcome.continue_turn):
		turn_changed.emit(0, &"group_open")
		status_changed.emit("+%d pontos • continue jogando" % gained)
		controls_locked = false
		return
	turn_changed.emit(1, &"group_open")
	status_changed.emit("FALTA • bola na mão para %s" % rival_name if foul else "%s vai jogar." % rival_name)
	controls_locked = true
	_start_special_rival_turn(false)

func _finish_nine_ball_player_shot(scratch: bool) -> void:
	var is_break := _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome := nine_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, _rail_after_contact, _required_ball_at_shot_start, is_break, _rail_balls.size())
	_rack_shot_number += 1
	if bool(outcome.spot_nine):
		_respot_object_ball(9)
	if outcome.foul:
		_play_audio(&"play_foul")
		if opening_no_contact:
			_restore_cue_after_opening_miss()
		else:
			_respot_cue()
		_set_ball_in_hand(false)
		_ai_has_ball_in_hand = true
	if nine_rules.is_finished:
		mode_score = 1 if nine_rules.winner == 0 else 0
		_finish_special_mode(nine_rules.winner == 0)
		return
	_emit_mode_stats()
	motion_changed.emit(false)
	if outcome.continue_turn:
		turn_changed.emit(0, &"group_open")
		status_changed.emit("Tacada legal • continue na menor bola da mesa.")
		controls_locked = false
		return
	turn_changed.emit(1, &"group_open")
	status_changed.emit("FALTA • bola na mão para %s" % rival_name if outcome.foul else "%s vai jogar." % rival_name)
	_start_special_rival_turn(false)

func _start_special_rival_turn(final_turn: bool = false) -> void:
	if not is_inside_tree() or _mode_finished or _special_rival_active:
		return
	_special_rival_active = true
	_ai_analysis_token += 1
	var analysis_token := _ai_analysis_token
	controls_locked = true
	motion_changed.emit(false)
	turn_changed.emit(1, &"group_open")
	status_changed.emit("%s: analisando a mesa..." % rival_name)
	status_changed.emit("%s está fazendo a jogada do duelo…" % rival_name)
	await get_tree().create_timer(0.18).timeout
	while paused:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or _mode_finished or analysis_token != _ai_analysis_token:
		return
	var legal_numbers: Array[int] = []
	if game_mode == &"nine_ball":
		var lowest := _lowest_active_object_ball()
		if lowest >= 0:
			legal_numbers.append(lowest)
	elif game_mode == &"mode_61":
		legal_numbers = point_rules.legal_targets(balls)
	else:
		for ball in balls:
			if ball.number != 0 and not ball.pocketed:
				legal_numbers.append(ball.number)
	if _ai_has_ball_in_hand:
		var cue_for_hand := _ball_by_number(0)
		if cue_for_hand != null:
			var _bih_balls_clone: Array[BallState] = []
			for _b in balls:
				if _b == null: continue
				var _s := BallState.new(_b.number, _b.position)
				_s.pocketed = _b.pocketed
				_bih_balls_clone.append(_s)
			var _bih_wrapper := BallInHandTaskWrapper.new()
			_bih_wrapper.ai = ai
			var _bih_task_id: int = WorkerThreadPool.add_task(_bih_wrapper.execute.bind(_bih_balls_clone, legal_numbers.duplicate(), BALL_RADIUS, _ai_context().duplicate(true)))
			while not WorkerThreadPool.is_task_completed(_bih_task_id):
				if not is_inside_tree():
					WorkerThreadPool.add_task(WorkerThreadPool.wait_for_task_completion.bind(_bih_task_id))
					return
				await get_tree().process_frame
			WorkerThreadPool.wait_for_task_completion(_bih_task_id)
			if is_inside_tree():
				cue_for_hand.position = _bih_wrapper.result
		_ai_has_ball_in_hand = false
		queue_redraw()
	status_changed.emit("%s: escolhendo a jogada..." % rival_name)
	var balls_clone: Array[BallState] = []
	for b in balls:
		if b == null:
			continue
		var state := BallState.new(b.number, b.position)
		state.pocketed = b.pocketed
		balls_clone.append(state)
	var legal_numbers_clone := legal_numbers.duplicate()
	var context_clone := _ai_context().duplicate(true)
	var wrapper := AITaskWrapper.new()
	wrapper.ai = ai
	var ai_task_id: int = WorkerThreadPool.add_task(wrapper.execute.bind(balls_clone, legal_numbers_clone, BALL_RADIUS, context_clone))
	while not WorkerThreadPool.is_task_completed(ai_task_id):
		if not is_inside_tree():
			# Aborted. Let another thread wait for it to prevent blocking the main thread on exit.
			WorkerThreadPool.add_task(WorkerThreadPool.wait_for_task_completion.bind(ai_task_id))
			return
		if paused:
			await get_tree().process_frame
			continue
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(ai_task_id)
	if not is_inside_tree() or _mode_finished or analysis_token != _ai_analysis_token:
		return
	var rival_shot: Dictionary = wrapper.result
	_update_ai_debug()
	var rival_direction: Vector2 = rival_shot.direction
	status_changed.emit("%s: preparando a tacada..." % rival_name)
	await get_tree().create_timer(ai.thinking_duration()).timeout
	if not is_inside_tree() or _mode_finished or analysis_token != _ai_analysis_token:
		return
	await _animate_ai_cue(rival_direction, 0.46)
	if not is_inside_tree() or _mode_finished or analysis_token != _ai_analysis_token:
		return
	var cue := _ball_by_number(0)
	if cue == null:
		_special_rival_active = false
		return
	_opening_placement_active = false
	_special_rival_final_turn = final_turn
	_special_rival_physical_shot = true
	_shot_active = true
	_first_hit = -1
	_pocketed_this_shot.clear()
	_rail_after_contact = false
	_rail_balls.clear()
	_required_ball_at_shot_start = _lowest_active_object_ball()
	_still_time = 0.0
	# Execute exactly the force that the planner validated. A hidden multiplier here
	# made Mode 61 shots weaker than their simulated trajectory.
	_prepare_ball_shot(cue, rival_direction, profile.shot_speed(float(rival_shot.power)), Vector2(rival_shot.spin))
	_play_audio(&"play_cue", float(rival_shot.power))
	status_changed.emit("%s TACOU • acompanhe a jogada" % rival_name.to_upper())
	motion_changed.emit(true)

func _finish_special_rival_shot() -> void:
	_special_rival_physical_shot = false
	var scratch := _pocketed_this_shot.has(0)
	if game_mode == &"nine_ball":
		_finish_nine_ball_rival_shot(scratch)
		return
	if game_mode == &"mode_61":
		_finish_point_race_rival_shot(scratch)
		return
	var opening_no_contact := _rack_shot_number == 0 and _first_hit < 0
	_rack_shot_number += 1
	var pocketed_objects := 0
	for ball_number in _pocketed_this_shot:
		if ball_number != 0:
			pocketed_objects += 1
	ai.metrics.record_outcome(opening_no_contact or scratch, scratch, pocketed_objects > 0)
	if opening_no_contact:
		_restore_cue_after_opening_miss()
		_begin_ball_in_hand(false)
		rival_combo = 0
	elif scratch:
		_begin_ball_in_hand()
		rival_combo = 0
	rival_turns += 1
	if pocketed_objects > 0 and not scratch:
		match game_mode:
			&"time_attack": rival_score += pocketed_objects * 100
			&"precision", &"trick_shot": rival_score += pocketed_objects
			&"arcade":
				rival_combo += pocketed_objects
				rival_score += pocketed_objects * 100 * maxi(rival_combo, 1)
	else:
		rival_combo = 0
	rival_score = mini(rival_score, rival_target)
	_emit_mode_stats()
	motion_changed.emit(false)
	_special_rival_active = false
	if rival_score >= rival_target:
		_finish_special_mode(false)
		return
	if _object_balls_remaining() == 0:
		_finish_special_mode(mode_score > rival_score)
		return
	if _special_rival_final_turn:
		_finish_special_mode(mode_score > rival_score)
		return
	turn_changed.emit(0, &"group_open")
	status_changed.emit("BOLA NA MÃO • arraste a branca e solte" if ball_in_hand else "Sua vez • você %d × %s %d" % [mode_score, rival_name, rival_score])
	controls_locked = false

func _finish_point_race_rival_shot(scratch: bool) -> void:
	var is_break: bool = _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome: Dictionary = point_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, _rail_after_contact, is_break, _rail_balls.size(), _active_object_numbers())
	_rack_shot_number += 1
	_apply_point_race_penalty_ball(int(outcome.get("penalty_ball_removed", -1)))
	_sync_point_race_scores()
	var foul: bool = bool(outcome.foul)
	var gained: int = int(outcome.points_gained)
	var scoring_player: int = int(outcome.get("scoring_player", 1))
	var scored_balls: Array[int] = []
	for value: Variant in Array(outcome.scored_balls):
		scored_balls.append(int(value))
	ai.metrics.record_outcome(foul, scratch, gained > 0)
	rival_turns += 1
	_special_rival_active = false
	if foul:
		_play_audio(&"play_foul")
		if opening_no_contact:
			_restore_cue_after_opening_miss()
			_begin_ball_in_hand(false)
		else:
			_begin_ball_in_hand()
	_emit_point_race_update(scoring_player, gained, scored_balls, String(outcome.milestone))
	_emit_mode_stats()
	motion_changed.emit(false)
	if point_rules.is_finished:
		_finish_special_mode(point_rules.winner == 0)
		return
	if _object_balls_remaining() == 0:
		_rerack_point_race_tiebreak()
	if bool(outcome.continue_turn):
		status_changed.emit("%s marcou +%d e continua." % [rival_name, gained])
		_start_special_rival_turn.call_deferred(false)
		return
	turn_changed.emit(0, &"group_open")
	status_changed.emit("BOLA NA MÃO • arraste a branca e solte" if foul else "Sua vez • alcance 61 pontos.")
	controls_locked = false

func _finish_nine_ball_rival_shot(scratch: bool) -> void:
	rival_turns += 1
	var is_break := _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome := nine_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, _rail_after_contact, _required_ball_at_shot_start, is_break, _rail_balls.size())
	_rack_shot_number += 1
	if bool(outcome.spot_nine):
		_respot_object_ball(9)
	_special_rival_active = false
	motion_changed.emit(false)
	if outcome.foul:
		_play_audio(&"play_foul")
		if opening_no_contact:
			_restore_cue_after_opening_miss()
			_begin_ball_in_hand(false)
		else:
			_begin_ball_in_hand()
	if nine_rules.is_finished:
		rival_score = 1 if nine_rules.winner == 1 else 0
		_finish_special_mode(nine_rules.winner == 0)
		return
	_emit_mode_stats()
	if outcome.continue_turn:
		status_changed.emit("%s encaçapou legalmente e continua." % rival_name)
		_start_special_rival_turn.call_deferred(false)
		return
	turn_changed.emit(0, &"group_open")
	status_changed.emit("BOLA NA MÃO • arraste a branca e solte" if outcome.foul else "Sua vez • acerte primeiro a menor bola.")
	controls_locked = false

func _sync_point_race_scores() -> void:
	mode_score = point_rules.scores[0]
	rival_score = point_rules.scores[1]
	rival_target = point_rules.target_score

func _emit_point_race_update(scoring_player: int, gained: int, scored_balls: Array[int], message: String = "") -> void:
	point_race_changed.emit(point_rules.scores.duplicate(), point_rules.current_player, scoring_player, gained, scored_balls.duplicate(), message)

func _rerack_point_race_tiebreak() -> void:
	var cue := _ball_by_number(0)
	if cue == null:
		return
	balls.clear()
	balls.append(cue)
	_rack_standard()
	for number in range(1, 16):
		ball_respotted.emit(number)
	status_changed.emit("MESA LIMPA SEM VENCEDOR • novo rack, placar mantido")

func get_point_race_result() -> Dictionary:
	var elapsed := float(maxi(Time.get_ticks_msec() - _match_started_msec, 0)) / 1000.0
	return point_rules.result_snapshot(elapsed)

func _is_local_turn() -> bool:
	if game_mode == &"mode_61":
		return point_rules.current_player == local_player
	return rules.current_player == local_player

func _emit_network_state_now() -> void:
	if lan_mode and lan_authoritative:
		_network_sync_accumulator = 0.0
		network_state_ready.emit(get_network_state())

func get_network_state() -> Dictionary:
	var ball_states: Array[Dictionary] = []
	for ball in balls:
		ball_states.append({
			"number": ball.number,
			"position": ball.position,
			"velocity": ball.velocity,
			"spin": ball.spin,
			"angular_velocity": ball.angular_velocity,
			"orientation": ball.orientation,
			"motion_state": ball.motion_state,
			"rotation": ball.rotation,
			"pocketed": ball.pocketed,
		})
	return {
		"balls": ball_states,
		"current_player": point_rules.current_player if game_mode == &"mode_61" else rules.current_player,
		"groups": rules.groups.duplicate(),
		"winner": rules.winner,
		"finished": rules.is_finished,
		"shot_active": _shot_active,
		"ball_in_hand": ball_in_hand,
		"rack_shot_number": _rack_shot_number,
		"opening_player": opening_player,
		"opening_placement_active": _opening_placement_active,
		"opening_draw_visible": _opening_draw_visible,
		"opening_draw_result_revealed": _opening_draw_result_revealed,
		"opening_draw_phase": _opening_draw_phase,
		"aim_angle": aim_angle,
		"cue_pull": cue_pull,
		"status": _network_status,
		"pocketed_count": _total_player_pocketed,
	}

func apply_network_state(state: Dictionary) -> void:
	if not lan_mode or lan_authoritative:
		return
	var moving := bool(state.get("shot_active", false))
	var incoming_balls: Array = state.get("balls", [])
	for ball_data_value in incoming_balls:
		var ball_data: Dictionary = ball_data_value
		var ball := _ball_by_number(int(ball_data.get("number", -1)))
		if ball == null:
			continue
		var was_pocketed := ball.pocketed
		var incoming_pocketed := bool(ball_data.get("pocketed", false))
		var incoming_position := Vector2(ball_data.get("position", ball.position))
		var preserve_dragged_cue := ball.number == 0 and ball_in_hand and _placing_touch != -1
		if not preserve_dragged_cue:
			if moving and was_pocketed == incoming_pocketed:
				_network_position_targets[ball.number] = incoming_position
				_network_rotation_targets[ball.number] = float(ball_data.get("rotation", ball.rotation))
				_network_orientation_targets[ball.number] = Quaternion(ball_data.get("orientation", ball.orientation))
			else:
				ball.position = incoming_position
				ball.previous_position = incoming_position
		ball.velocity = Vector2(ball_data.get("velocity", Vector2.ZERO))
		ball.spin = Vector2(ball_data.get("spin", Vector2.ZERO))
		ball.angular_velocity = Vector3(ball_data.get("angular_velocity", Vector3.ZERO))
		ball.motion_state = StringName(ball_data.get("motion_state", &"stopped"))
		if not moving:
			ball.rotation = float(ball_data.get("rotation", ball.rotation))
			ball.orientation = Quaternion(ball_data.get("orientation", ball.orientation)).normalized()
			ball.previous_orientation = ball.orientation
		ball.pocketed = incoming_pocketed
		if not was_pocketed and ball.pocketed:
			ball_pocketed.emit(ball.number)
		elif was_pocketed and not ball.pocketed:
			ball_respotted.emit(ball.number)
	var previous_local_group := rules.groups[local_player]
	var incoming_groups: Array = state.get("groups", [EightBallRules.Group.OPEN, EightBallRules.Group.OPEN])
	if incoming_groups.size() >= 2:
		rules.groups = [int(incoming_groups[0]), int(incoming_groups[1])]
	if previous_local_group == EightBallRules.Group.OPEN and rules.groups[local_player] != EightBallRules.Group.OPEN:
		group_assigned.emit(local_player, rules.group_label(local_player))
	rules.current_player = clampi(int(state.get("current_player", 0)), 0, 1)
	rules.winner = int(state.get("winner", -1))
	rules.is_finished = bool(state.get("finished", false))
	_rack_shot_number = int(state.get("rack_shot_number", 0))
	opening_player = clampi(int(state.get("opening_player", opening_player)), 0, 1)
	_opening_placement_active = bool(state.get("opening_placement_active", _rack_shot_number == 0))
	_opening_draw_visible = bool(state.get("opening_draw_visible", false))
	_opening_draw_result_revealed = bool(state.get("opening_draw_result_revealed", false))
	_opening_draw_phase = float(state.get("opening_draw_phase", _opening_draw_phase))
	aim_angle = float(state.get("aim_angle", aim_angle))
	cue_pull = float(state.get("cue_pull", 0.0))
	if not moving:
		_network_position_targets.clear()
		_network_rotation_targets.clear()
		_network_orientation_targets.clear()
	var incoming_ball_in_hand := bool(state.get("ball_in_hand", false))
	if ball_in_hand != incoming_ball_in_hand:
		ball_in_hand = incoming_ball_in_hand
		ball_in_hand_changed.emit(ball_in_hand)
	controls_locked = moving or rules.is_finished or _opening_draw_visible or not _is_local_turn()
	turn_changed.emit(rules.current_player, rules.group_label(rules.current_player))
	motion_changed.emit(moving)
	var synced_status := String(state.get("status", ""))
	if moving:
		synced_status = String(&"status_balls_moving")
	elif synced_status in ["status_your_turn", "status_ai_thinking", "turn_changed", "continue_turn"]:
		synced_status = String(&"status_your_turn") if _is_local_turn() else "Vez do adversário…"
	if not synced_status.is_empty():
		status_changed.emit(synced_status)
	if rules.is_finished and not _network_result_emitted:
		_network_result_emitted = true
		match_finished.emit(rules.winner == local_player, int(state.get("pocketed_count", 0)))
	queue_redraw()

func _apply_special_rival_result(force_scored: int = -1) -> void:
	rival_turns += 1
	var scored := force_scored == 1 or (force_scored < 0 and _duel_rng.randf() <= rival_skill)
	if scored:
		match game_mode:
			&"nine_ball": rival_score += 1 + (1 if _duel_rng.randf() < rival_skill * 0.25 else 0)
			&"time_attack": rival_score += 100 + (100 if _duel_rng.randf() < rival_skill * 0.3 else 0)
			&"precision", &"trick_shot": rival_score += 1
			&"arcade":
				rival_combo += 1
				rival_score += 100 * rival_combo
	else:
		rival_combo = 0
	rival_score = mini(rival_score, rival_target)

func _finish_special_mode(success: bool) -> void:
	if _mode_finished:
		return
	_mode_finished = true
	controls_locked = true
	status_changed.emit("DESAFIO CONCLUÍDO" if success else "DESAFIO ENCERRADO")
	match_finished.emit(success, _total_player_pocketed)

func _is_special_mode() -> bool:
	return game_mode in [&"nine_ball", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade"]

func _object_balls_remaining() -> int:
	var count := 0
	for ball in balls:
		if ball.number != 0 and not ball.pocketed:
			count += 1
	return count

func _active_object_numbers() -> Array[int]:
	var active: Array[int] = []
	for ball in balls:
		if ball.number != 0 and not ball.pocketed:
			active.append(ball.number)
	return active

func _apply_point_race_penalty_ball(number: int) -> void:
	if number < 1:
		return
	var ball := _ball_by_number(number)
	if ball == null or ball.pocketed:
		return
	ball.pocketed = true
	ball.velocity = Vector2.ZERO
	ball.spin = Vector2.ZERO
	ball.angular_velocity = Vector3.ZERO
	ball.motion_state = &"pocketed"
	ball_pocketed.emit(number)
	queue_redraw()

func _maximum_ball_speed() -> float:
	var maximum := 0.0
	for ball in balls:
		if not ball.pocketed:
			maximum = maxf(maximum, ball.velocity.length())
	return maximum

func _lowest_active_object_ball() -> int:
	var lowest := 99
	for ball in balls:
		if ball.number != 0 and not ball.pocketed:
			lowest = mini(lowest, ball.number)
	return -1 if lowest == 99 else lowest

func _mode_objective() -> String:
	match game_mode:
		&"nine_ball": return "Bola 9 WPA: acerte primeiro a menor bola; encaçapar legalmente a 9 vence."
		&"mode_61": return "Modo 61: cada bola vale seu número; branca transfere pontos ao rival; primeiro a 61 vence."
		&"time_attack": return "Time Attack: supere o rival em 75 segundos do seu relógio."
		&"precision": return "Precisão: seja o primeiro a 4 alvos; você tem 6 tacadas."
		&"trick_shot": return "Trick Shot: marque 3 alvos antes do rival em 3 tentativas."
		&"arcade": return "Arcade: corrida até 1.500 pontos com multiplicador de combo."
		_: return &"status_your_turn"

func _emit_mode_stats() -> void:
	if not _is_special_mode():
		mode_stats_changed.emit("")
		return
	mode_stats_changed.emit(get_mode_summary())

func get_mode_summary() -> String:
	if game_mode == &"nine_ball":
		return "PRÓXIMA %d   •   FALTAS VOCÊ %d/3 × %s %d/3" % [maxi(_lowest_active_object_ball(), 0), nine_rules.consecutive_fouls[0], rival_name.to_upper(), nine_rules.consecutive_fouls[1]]
	if game_mode == &"mode_61":
		return "VOCÊ %d / %d   •   %s %d / %d" % [mode_score, point_rules.target_score, rival_name.to_upper(), rival_score, point_rules.target_score]
	var summary := ""
	match game_mode:
		&"time_attack": summary = "TEMPO %02d" % ceili(mode_time_remaining)
		&"precision": summary = "TACADAS %d" % mode_shots_left
		&"trick_shot": summary = "TENTATIVAS %d" % mode_shots_left
		&"arcade": summary = "TACADAS %d   •   COMBO x%d" % [mode_shots_left, mode_combo]
	if _is_special_mode():
		summary += "   •   VOCÊ %d × %s %d   •   META %d" % [mode_score, rival_name.to_upper(), rival_score, rival_target]
	return summary

func _start_ai_turn() -> void:
	if not is_inside_tree():
		return
	_ai_analysis_token += 1
	var analysis_token := _ai_analysis_token
	status_changed.emit("Rival: analisando a mesa...")
	await get_tree().create_timer(0.18).timeout
	while paused:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or rules.is_finished or rules.current_player != 1 or analysis_token != _ai_analysis_token:
		return
	if _ai_has_ball_in_hand:
		var cue_for_hand := _ball_by_number(0)
		if cue_for_hand != null:
			var _bih_balls_clone2: Array[BallState] = []
			for _b2 in balls:
				if _b2 == null: continue
				var _s2 := BallState.new(_b2.number, _b2.position)
				_s2.pocketed = _b2.pocketed
				_bih_balls_clone2.append(_s2)
			var _bih_wrapper2 := BallInHandTaskWrapper.new()
			_bih_wrapper2.ai = ai
			var _bih_task_id2: int = WorkerThreadPool.add_task(_bih_wrapper2.execute.bind(_bih_balls_clone2, rules.legal_targets(balls).duplicate(), BALL_RADIUS, _ai_context().duplicate(true)))
			while not WorkerThreadPool.is_task_completed(_bih_task_id2):
				if not is_inside_tree():
					WorkerThreadPool.add_task(WorkerThreadPool.wait_for_task_completion.bind(_bih_task_id2))
					return
				await get_tree().process_frame
			WorkerThreadPool.wait_for_task_completion(_bih_task_id2)
			if is_inside_tree():
				cue_for_hand.position = _bih_wrapper2.result
		_ai_has_ball_in_hand = false
		queue_redraw()
	status_changed.emit("Rival: escolhendo a jogada...")
	var balls_clone: Array[BallState] = []
	for b in balls:
		if b == null:
			continue
		var state := BallState.new(b.number, b.position)
		state.pocketed = b.pocketed
		balls_clone.append(state)
	var legal_numbers_clone := rules.legal_targets(balls).duplicate()
	var context_clone := _ai_context().duplicate(true)
	var wrapper := AITaskWrapper.new()
	wrapper.ai = ai
	var ai_task_id: int = WorkerThreadPool.add_task(wrapper.execute.bind(balls_clone, legal_numbers_clone, BALL_RADIUS, context_clone))
	while not WorkerThreadPool.is_task_completed(ai_task_id):
		if not is_inside_tree():
			# Aborted. Let another thread wait for it to prevent blocking the main thread on exit.
			WorkerThreadPool.add_task(WorkerThreadPool.wait_for_task_completion.bind(ai_task_id))
			return
		if paused:
			await get_tree().process_frame
			continue
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(ai_task_id)
	if not is_inside_tree() or analysis_token != _ai_analysis_token or rules.is_finished or rules.current_player != 1:
		return
	var shot: Dictionary = wrapper.result
	_update_ai_debug()
	var shot_direction: Vector2 = shot.direction
	var shot_spin: Vector2 = shot.spin
	aim_angle = shot_direction.angle()
	shot_power = shot.power
	selected_spin = shot_spin
	status_changed.emit("Rival: preparando a tacada...")
	await get_tree().create_timer(ai.thinking_duration()).timeout
	if not is_inside_tree() or analysis_token != _ai_analysis_token or rules.is_finished or rules.current_player != 1:
		return
	await _animate_ai_cue(shot_direction, 0.46)
	while paused:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or analysis_token != _ai_analysis_token or rules.is_finished or rules.current_player != 1:
		return
	var cue := _ball_by_number(0)
	if cue == null:
		return
	_opening_placement_active = false
	_shot_active = true
	_first_hit = -1
	_pocketed_this_shot.clear()
	_still_time = 0.0
	_prepare_ball_shot(cue, shot_direction, profile.shot_speed(float(shot.power)), shot_spin)
	_play_audio(&"play_cue", shot_power)
	status_changed.emit(&"status_balls_moving")
	motion_changed.emit(true)

func _ai_context() -> Dictionary:
	var placement_max_x := OPENING_PLACEMENT_MAX_X if _opening_placement_active else TABLE_SIZE.x - BALL_RADIUS - 3.0
	return {
		"mode": game_mode,
		"current_player": rules.current_player,
		"groups": rules.groups.duplicate() if game_mode == &"eight_ball" else [],
		"is_break": _rack_shot_number == 0 and game_mode in [&"eight_ball", &"nine_ball", &"mode_61"],
		"point_scores": point_rules.scores.duplicate() if game_mode == &"mode_61" else [0, 0],
		"target_score": point_rules.target_score,
		"opening_placement": _opening_placement_active,
		"ball_in_hand_bounds": Rect2(
			Vector2(BALL_RADIUS + 3.0, BALL_RADIUS + 3.0),
			Vector2(placement_max_x - BALL_RADIUS - 3.0, TABLE_SIZE.y - (BALL_RADIUS + 3.0) * 2.0)
		),
		"table_size": TABLE_SIZE,
		"pockets": _pocket_positions(),
		"physics": {
			"maximum_speed": profile.maximum_speed,
			"minimum_strike_speed": profile.minimum_strike_speed,
			"power_curve_exponent": profile.power_curve_exponent,
			"cloth_deceleration": profile.cloth_deceleration,
			"sliding_deceleration": profile.sliding_deceleration,
			"rolling_transition_rate": profile.rolling_transition_rate,
			"spin_decay": profile.spin_decay,
			"side_spin_cushion_factor": profile.side_spin_cushion_factor,
			"ball_restitution": profile.ball_restitution,
			"cushion_restitution": profile.cushion_restitution,
			"ball_tangent_friction": profile.ball_tangent_friction,
			"cushion_tangent_friction": profile.cushion_tangent_friction,
			"top_spin_collision_factor": profile.top_spin_collision_factor,
			"back_spin_collision_factor": profile.back_spin_collision_factor,
			"pocket_assist_radius": profile.pocket_assist_radius,
			"pocket_funnel_acceleration": profile.pocket_funnel_acceleration,
			"sleep_speed": profile.sleep_speed,
			"sleep_angular_speed": profile.sleep_angular_speed,
			"low_speed_damping": profile.low_speed_damping,
			"maximum_substeps": profile.maximum_substeps,
			"cushion_depth": CUSHION_DEPTH,
			"corner_mouth_gap": CORNER_MOUTH_GAP,
			"middle_mouth_gap": MIDDLE_MOUTH_GAP,
			"corner_jaw_bevel": CORNER_JAW_BEVEL,
			"middle_jaw_bevel": MIDDLE_JAW_BEVEL,
			"jaw_face_thickness": JAW_FACE_THICKNESS,
		},
	}

func _update_ai_debug() -> void:
	if _ai_debug_visualizer != null and _ai_debug_visualizer.enabled:
		_ai_debug_visualizer.update_snapshot(ai.debug_snapshot())

func _animate_ai_cue(direction: Vector2, duration: float) -> void:
	_ai_cue_visible = true
	aim_angle = direction.angle()
	cue_pull = 0.08
	queue_redraw()
	var tween := create_tween()
	tween.tween_property(self, "cue_pull", 0.5, duration * 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "cue_pull", 0.0, duration * 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await tween.finished
	_ai_cue_visible = false
	cue_pull = 0.0
	queue_redraw()

func _respot_cue() -> void:
	var cue := _ball_by_number(0)
	if cue == null:
		return
	cue.pocketed = false
	cue.position = Vector2(250, 250)
	for offset in [Vector2.ZERO, Vector2(0, 35), Vector2(0, -35), Vector2(-40, 0)]:
		cue.position = Vector2(250, 250) + offset
		if not _position_overlaps_ball(cue):
			break
	_reset_ball_motion(cue)

func _restore_cue_after_opening_miss() -> void:
	var cue := _ball_by_number(0)
	if cue == null:
		return
	cue.pocketed = false
	cue.position = Vector2(230, 250)
	for offset in [Vector2.ZERO, Vector2(0, 35), Vector2(0, -35), Vector2(-35, 0)]:
		cue.position = Vector2(230, 250) + offset
		if not _position_overlaps_ball(cue):
			break
	_reset_ball_motion(cue)
	_opening_placement_active = true

func _respot_object_ball(number: int) -> void:
	var ball := _ball_by_number(number)
	if ball == null:
		return
	ball.pocketed = false
	_reset_ball_motion(ball)
	var foot_spot := Vector2(675, 250)
	for offset_x in [0.0, -30.0, 30.0, -60.0, 60.0, -90.0, 90.0]:
		ball.position = foot_spot + Vector2(offset_x, 0)
		if not _position_overlaps_ball(ball):
			break
	ball.previous_position = ball.position
	ball_respotted.emit(number)

func _reset_ball_motion(ball: BallState) -> void:
	ball.velocity = Vector2.ZERO
	ball.spin = Vector2.ZERO
	ball.angular_velocity = Vector3.ZERO
	ball.motion_state = &"stopped"
	ball.rolling_ratio = 1.0
	ball.previous_position = ball.position
	ball.previous_orientation = ball.orientation

func _begin_ball_in_hand(respot: bool = true) -> void:
	if respot:
		_respot_cue()
	_set_ball_in_hand(true)

func _set_ball_in_hand(active: bool) -> void:
	ball_in_hand = active
	_placing_touch = -1
	ball_in_hand_changed.emit(active)
	queue_redraw()

func _move_cue_ball(screen_position: Vector2) -> void:
	var cue := _ball_by_number(0)
	if cue == null:
		return
	var candidate := (screen_position - _table_origin) / _render_scale
	var maximum_x := OPENING_PLACEMENT_MAX_X if _opening_placement_active else TABLE_SIZE.x - BALL_RADIUS - 3.0
	candidate.x = clampf(candidate.x, BALL_RADIUS + 3.0, maximum_x)
	candidate.y = clampf(candidate.y, BALL_RADIUS + 3.0, TABLE_SIZE.y - BALL_RADIUS - 3.0)
	var previous := cue.position
	cue.position = candidate
	if _position_overlaps_ball(cue):
		cue.position = previous
	cue.previous_position = cue.position
	queue_redraw()

func _finish_ball_in_hand_placement() -> void:
	if lan_mode and not lan_authoritative:
		var remote_cue := _ball_by_number(0)
		if remote_cue != null:
			lan_cue_placement_requested.emit(remote_cue.position)
		_set_ball_in_hand(false)
		controls_locked = true
		status_changed.emit("Posição enviada ao anfitrião…")
		return
	_set_ball_in_hand(false)
	status_changed.emit(&"status_your_turn")
	_emit_network_state_now()

func perform_remote_cue_placement(requested_position: Vector2) -> bool:
	if not lan_mode or not lan_authoritative or rules.current_player != 1 or not ball_in_hand:
		return false
	if not is_finite(requested_position.x) or not is_finite(requested_position.y):
		return false
	var cue := _ball_by_number(0)
	if cue == null:
		return false
	var previous := cue.position
	var maximum_x := OPENING_PLACEMENT_MAX_X if _opening_placement_active else TABLE_SIZE.x - BALL_RADIUS - 3.0
	cue.position.x = clampf(requested_position.x, BALL_RADIUS + 3.0, maximum_x)
	cue.position.y = clampf(requested_position.y, BALL_RADIUS + 3.0, TABLE_SIZE.y - BALL_RADIUS - 3.0)
	if _position_overlaps_ball(cue):
		cue.position = previous
		return false
	_set_ball_in_hand(false)
	controls_locked = true
	_network_status = String(&"status_ai_thinking")
	_emit_network_state_now()
	return true

func _position_overlaps_ball(candidate: BallState) -> bool:
	for ball in balls:
		if ball != candidate and not ball.pocketed and ball.position.distance_to(candidate.position) < BALL_RADIUS * 2.1:
			return true
	return false

func _all_stopped() -> bool:
	for ball in balls:
		if not ball.pocketed and ball.velocity.length_squared() > profile.sleep_speed * profile.sleep_speed:
			return false
	return true

func _ball_by_number(number: int) -> BallState:
	for ball in balls:
		if ball.number == number:
			return ball
	return null

func _pocket_positions() -> Array[Vector2]:
	return [Vector2.ZERO, Vector2(TABLE_SIZE.x * 0.5, 0), Vector2(TABLE_SIZE.x, 0), Vector2(0, TABLE_SIZE.y), Vector2(TABLE_SIZE.x * 0.5, TABLE_SIZE.y), TABLE_SIZE]

func _pocket_capture_radius(pocket: Vector2) -> float:
	return CORNER_POCKET_RADIUS if absf(pocket.x - TABLE_SIZE.x * 0.5) > 1.0 else POCKET_RADIUS

static func _pocket_corner_opening_for_test() -> float:
	return CORNER_MOUTH_GAP + CORNER_JAW_BEVEL

func _pocket_jaw_segments() -> Array[PackedVector2Array]:
	var width := TABLE_SIZE.x
	var height := TABLE_SIZE.y
	var center_x := width * 0.5
	return [
		# Almofada superior: canto esquerdo, duas faces da caçapa central e canto direito.
		PackedVector2Array([Vector2(CORNER_MOUTH_GAP, 0), Vector2(CORNER_MOUTH_GAP + CORNER_JAW_BEVEL, CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(center_x - MIDDLE_MOUTH_GAP, 0), Vector2(center_x - MIDDLE_MOUTH_GAP - MIDDLE_JAW_BEVEL, CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(center_x + MIDDLE_MOUTH_GAP, 0), Vector2(center_x + MIDDLE_MOUTH_GAP + MIDDLE_JAW_BEVEL, CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(width - CORNER_MOUTH_GAP, 0), Vector2(width - CORNER_MOUTH_GAP - CORNER_JAW_BEVEL, CUSHION_DEPTH)]),
		# Almofada inferior.
		PackedVector2Array([Vector2(CORNER_MOUTH_GAP, height), Vector2(CORNER_MOUTH_GAP + CORNER_JAW_BEVEL, height - CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(center_x - MIDDLE_MOUTH_GAP, height), Vector2(center_x - MIDDLE_MOUTH_GAP - MIDDLE_JAW_BEVEL, height - CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(center_x + MIDDLE_MOUTH_GAP, height), Vector2(center_x + MIDDLE_MOUTH_GAP + MIDDLE_JAW_BEVEL, height - CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(width - CORNER_MOUTH_GAP, height), Vector2(width - CORNER_MOUTH_GAP - CORNER_JAW_BEVEL, height - CUSHION_DEPTH)]),
		# Almofadas laterais.
		PackedVector2Array([Vector2(0, CORNER_MOUTH_GAP), Vector2(CUSHION_DEPTH, CORNER_MOUTH_GAP + CORNER_JAW_BEVEL)]),
		PackedVector2Array([Vector2(0, height - CORNER_MOUTH_GAP), Vector2(CUSHION_DEPTH, height - CORNER_MOUTH_GAP - CORNER_JAW_BEVEL)]),
		PackedVector2Array([Vector2(width, CORNER_MOUTH_GAP), Vector2(width - CUSHION_DEPTH, CORNER_MOUTH_GAP + CORNER_JAW_BEVEL)]),
		PackedVector2Array([Vector2(width, height - CORNER_MOUTH_GAP), Vector2(width - CUSHION_DEPTH, height - CORNER_MOUTH_GAP - CORNER_JAW_BEVEL)]),
	]

func _cushion_collision_segments() -> Array[PackedVector2Array]:
	var segments: Array[PackedVector2Array] = _pocket_jaw_segments()
	var width := TABLE_SIZE.x
	var height := TABLE_SIZE.y
	var center_x := width * 0.5
	var corner_inner := CORNER_MOUTH_GAP + CORNER_JAW_BEVEL
	var middle_inner := MIDDLE_MOUTH_GAP + MIDDLE_JAW_BEVEL
	# Os seis trechos abaixo são exatamente a borda interna azul indicada pela
	# linha vermelha: quatro horizontais e duas verticais.
	segments.append(PackedVector2Array([Vector2(corner_inner, CUSHION_DEPTH), Vector2(center_x - middle_inner, CUSHION_DEPTH)]))
	segments.append(PackedVector2Array([Vector2(center_x + middle_inner, CUSHION_DEPTH), Vector2(width - corner_inner, CUSHION_DEPTH)]))
	segments.append(PackedVector2Array([Vector2(corner_inner, height - CUSHION_DEPTH), Vector2(center_x - middle_inner, height - CUSHION_DEPTH)]))
	segments.append(PackedVector2Array([Vector2(center_x + middle_inner, height - CUSHION_DEPTH), Vector2(width - corner_inner, height - CUSHION_DEPTH)]))
	segments.append(PackedVector2Array([Vector2(CUSHION_DEPTH, corner_inner), Vector2(CUSHION_DEPTH, height - corner_inner)]))
	segments.append(PackedVector2Array([Vector2(width - CUSHION_DEPTH, corner_inner), Vector2(width - CUSHION_DEPTH, height - corner_inner)]))
	return segments

func _resolve_cushion_collision(ball: BallState) -> bool:
	# Colisor-cápsula: cobre a face inclinada e suas duas pontas. A normal vem
	# do ponto real de contato, então impactos vindos do centro da mesa, da
	# lateral ou da entrada da caçapa não atravessam a borracha azul.
	var collision_radius := BALL_RADIUS + JAW_FACE_THICKNESS
	for segment in _cushion_collision_segments():
		var start: Vector2 = segment[0]
		var finish: Vector2 = segment[1]
		var edge := finish - start
		var edge_length_squared := edge.length_squared()
		if edge_length_squared <= 0.001:
			continue
		var along := clampf((ball.position - start).dot(edge) / edge_length_squared, 0.0, 1.0)
		var closest := start + edge * along
		var delta := ball.position - closest
		var distance := delta.length()
		if distance >= collision_radius:
			continue
		var normal := delta / distance if distance > 0.001 else -ball.velocity.normalized()
		if normal.length_squared() < 0.5:
			normal = edge.orthogonal().normalized()
		ball.position = closest + normal * collision_radius
		return _apply_cushion_response(ball, normal)
	return false

func _apply_cushion_response(ball: BallState, normal: Vector2) -> bool:
	var incoming_speed: float = ball.velocity.dot(normal)
	if incoming_speed >= 0.0:
		return false
	var tangent: Vector2 = normal.orthogonal()
	var tangent_speed: float = ball.velocity.dot(tangent)
	var normal_speed: float = -incoming_speed * profile.cushion_restitution
	var retained_tangent: float = tangent_speed * (1.0 - profile.cushion_tangent_friction)
	var side_kick: float = ball.spin.x * absf(incoming_speed) * profile.side_spin_cushion_factor
	ball.velocity = normal * normal_speed + tangent * (retained_tangent + side_kick)
	ball.spin.x *= 0.58
	ball.angular_velocity.z *= 0.64
	ball.angular_velocity.x = lerpf(ball.angular_velocity.x, ball.velocity.y / BALL_RADIUS, 0.42)
	ball.angular_velocity.y = lerpf(ball.angular_velocity.y, -ball.velocity.x / BALL_RADIUS, 0.42)
	ball.motion_state = &"rolling"
	return true

func _input(event: InputEvent) -> void:
	if controls_locked or paused or not _is_local_turn():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if ball_in_hand:
			if touch.pressed and _screen_to_table(touch.position) != Vector2(-1, -1):
				_placing_touch = touch.index
				_move_cue_ball(touch.position)
			elif not touch.pressed and touch.index == _placing_touch:
				_finish_ball_in_hand_placement()
			return
		if touch.pressed:
			var cue := _ball_by_number(0)
			var edge_cue := _cue_uses_edge_handle()
			if cue != null and not (edge_cue and _edge_handle_overlaps_cue_ball()) and touch.position.distance_to(_table_to_screen(cue.position)) <= 32.0:
				_drag_touch = touch.index
				_last_drag = touch.position
			elif edge_cue and _is_touching_cue(touch.position):
				_pull_touch = touch.index
				_pull_start = touch.position
				_pull_inverted = true
				cue_pull = 0.0
			elif _is_touching_cue(touch.position):
				_pull_touch = touch.index
				_pull_start = touch.position
				_pull_inverted = false
				cue_pull = 0.0
			elif _screen_to_table(touch.position) != Vector2(-1, -1):
				_drag_touch = touch.index
				_last_drag = touch.position
		elif not touch.pressed and touch.index == _pull_touch:
			_pull_touch = -1
			_pull_inverted = false
			if cue_pull >= 0.1:
				shot_power = cue_pull
				cue_pull = 0.0
				pull_changed.emit(0.0)
				shoot()
			else:
				cue_pull = 0.0
				queue_redraw()
		elif not touch.pressed and touch.index == _drag_touch:
			_drag_touch = -1
	elif event is InputEventScreenDrag and ball_in_hand and (event as InputEventScreenDrag).index == _placing_touch:
		_move_cue_ball((event as InputEventScreenDrag).position)
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _pull_touch:
		var pull_drag := event as InputEventScreenDrag
		var back_direction := -Vector2.RIGHT.rotated(aim_angle)
		var signed_pull := (pull_drag.position - _pull_start).dot(back_direction)
		if _pull_inverted:
			# Perto da borda, aceita tanto puxar para fora quanto deslizar para dentro.
			signed_pull = absf(signed_pull)
		cue_pull = clampf(signed_pull / 240.0, 0.0, 1.0)
		pull_changed.emit(cue_pull)
		queue_redraw()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _drag_touch:
		var drag := event as InputEventScreenDrag
		var sensitivity := float(_setting(&"sensitivity", 1.0)) * _player_aim_input_scale()
		aim_angle += (drag.position.x - _last_drag.x) * 0.0045 * sensitivity
		_last_drag = drag.position
		queue_redraw()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mouse_button := event as InputEventMouseButton
		if ball_in_hand:
			if mouse_button.pressed and _screen_to_table(mouse_button.position) != Vector2(-1, -1):
				_placing_touch = 999
				_move_cue_ball(mouse_button.position)
			elif not mouse_button.pressed and _placing_touch == 999:
				_finish_ball_in_hand_placement()
			return
		if mouse_button.pressed:
			var cue := _ball_by_number(0)
			var edge_cue := _cue_uses_edge_handle()
			if cue != null and not (edge_cue and _edge_handle_overlaps_cue_ball()) and mouse_button.position.distance_to(_table_to_screen(cue.position)) <= 32.0:
				_drag_touch = 999
				_last_drag = mouse_button.position
			elif edge_cue and _is_touching_cue(mouse_button.position):
				_pull_touch = 999
				_pull_start = mouse_button.position
				_mouse_restore_position = mouse_button.position
				_pull_inverted = false
				cue_pull = 0.0
				if DisplayServer.get_name() != "headless":
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif _is_touching_cue(mouse_button.position):
				_pull_touch = 999
				_pull_start = mouse_button.position
				_mouse_restore_position = mouse_button.position
				_pull_inverted = false
				cue_pull = 0.0
				if DisplayServer.get_name() != "headless":
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif _screen_to_table(mouse_button.position) != Vector2(-1, -1):
				_drag_touch = 999
				_last_drag = mouse_button.position
		elif not mouse_button.pressed and _pull_touch == 999:
			_pull_touch = -1
			_pull_inverted = false
			_release_mouse_capture()
			if cue_pull >= 0.1:
				shot_power = cue_pull
				cue_pull = 0.0
				pull_changed.emit(0.0)
				shoot()
			else:
				cue_pull = 0.0
				queue_redraw()
		elif not mouse_button.pressed and _drag_touch == 999:
			_drag_touch = -1
	elif event is InputEventMouseMotion and ball_in_hand and _placing_touch == 999:
		_move_cue_ball((event as InputEventMouseMotion).position)
	elif event is InputEventMouseMotion and _pull_touch == 999:
		var mouse_pull := event as InputEventMouseMotion
		var mouse_back_direction := -Vector2.RIGHT.rotated(aim_angle)
		cue_pull = clampf(cue_pull + mouse_pull.relative.dot(mouse_back_direction) / 240.0, 0.0, 1.0)
		pull_changed.emit(cue_pull)
		queue_redraw()
	elif event is InputEventMouseMotion and _drag_touch == 999:
		var mouse_aim := event as InputEventMouseMotion
		var mouse_sensitivity := float(_setting(&"sensitivity", 1.0)) * _player_aim_input_scale()
		aim_angle += (mouse_aim.position.x - _last_drag.x) * 0.0045 * mouse_sensitivity
		_last_drag = mouse_aim.position
		queue_redraw()

func _release_mouse_capture() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.warp_mouse(_mouse_restore_position)

func cancel_pointer_control() -> void:
	_pull_touch = -1
	_drag_touch = -1
	_placing_touch = -1
	_pull_inverted = false
	cue_pull = 0.0
	pull_changed.emit(0.0)
	_release_mouse_capture()
	queue_redraw()

func _is_touching_cue(screen_position: Vector2) -> bool:
	var cue := _ball_by_number(0)
	if cue == null or cue.pocketed:
		return false
	var direction := Vector2.RIGHT.rotated(aim_angle)
	var cue_points := _cue_screen_segment(cue, direction)
	var near_end: Vector2 = cue_points.tip
	var far_end: Vector2 = cue_points.end
	if screen_position.distance_to(Vector2(cue_points.handle)) <= 56.0:
		return true
	if near_end.distance_to(far_end) < 34.0:
		return false
	var segment := far_end - near_end
	var t := clampf((screen_position - near_end).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
	return screen_position.distance_to(near_end + segment * t) <= 48.0

func _cue_uses_edge_handle() -> bool:
	var cue := _ball_by_number(0)
	if cue == null:
		return false
	var direction := Vector2.RIGHT.rotated(aim_angle)
	var cue_points := _cue_screen_segment(cue, direction)
	return Vector2(cue_points.tip).distance_to(Vector2(cue_points.end)) < 322.0 * _render_scale

func _edge_handle_overlaps_cue_ball() -> bool:
	var cue := _ball_by_number(0)
	if cue == null:
		return false
	var direction := Vector2.RIGHT.rotated(aim_angle)
	var cue_points := _cue_screen_segment(cue, direction)
	return Vector2(cue_points.handle).distance_to(_table_to_screen(cue.position)) <= 42.0

func _screen_to_table(screen_position: Vector2) -> Vector2:
	var local := (screen_position - _table_origin) / _render_scale
	if Rect2(Vector2.ZERO, TABLE_SIZE).has_point(local):
		return local
	return Vector2(-1, -1)

func _table_to_screen(table_position: Vector2) -> Vector2:
	return _table_origin + table_position * _render_scale

func _draw_table_frame(table_rect: Rect2, render_scale: float) -> void:
	# Chassi profundo e sombra macia, inspirados em mesas de salão premium.
	var table_shadow := table_rect.grow(45.0 * render_scale)
	table_shadow.position += Vector2(0, 11) * render_scale
	_draw_rounded_table_layer(table_shadow, Color(0.005, 0.008, 0.018, 0.48), 42.0 * render_scale)
	_draw_rounded_table_layer(table_rect.grow(38.0 * render_scale), Color("#080c18"), 38.0 * render_scale)
	_draw_rounded_table_layer(table_rect.grow(34.0 * render_scale), rail_color.darkened(0.46), 34.0 * render_scale)
	_draw_rounded_table_layer(table_rect.grow(30.0 * render_scale), rail_color.darkened(0.18), 30.0 * render_scale)
	_draw_rounded_table_layer(table_rect.grow(25.0 * render_scale), rail_color, 25.0 * render_scale)
	# Faixas de brilho fazem a madeira parecer envernizada sem usar textura raster.
	draw_line(table_rect.position + Vector2(-23, -24) * render_scale, Vector2(table_rect.end.x + 23 * render_scale, table_rect.position.y - 24 * render_scale), rail_color.lightened(0.34), 3.4 * render_scale, true)
	draw_line(Vector2(table_rect.position.x - 24 * render_scale, table_rect.position.y - 21 * render_scale), Vector2(table_rect.position.x - 24 * render_scale, table_rect.end.y + 21 * render_scale), rail_color.lightened(0.20), 2.4 * render_scale, true)
	draw_line(Vector2(table_rect.position.x - 22 * render_scale, table_rect.end.y + 25 * render_scale), table_rect.end + Vector2(22, 25) * render_scale, rail_color.darkened(0.45), 5.0 * render_scale, true)
	_draw_rounded_table_layer(table_rect.grow(10.0 * render_scale), Color("#101827"), 13.0 * render_scale)
	# Tecido com iluminação vertical discreta e centro levemente mais vivo.
	draw_rect(table_rect, felt_color.darkened(0.08), true, -1.0, true)
	for band_index in range(12):
		var progress := float(band_index) / 11.0
		var band_height := table_rect.size.y / 12.0 + 1.0
		var band := Rect2(table_rect.position + Vector2(0, band_index * table_rect.size.y / 12.0), Vector2(table_rect.size.x, band_height))
		var band_color := felt_color.lightened(0.13 * (1.0 - progress)).darkened(0.055 * progress)
		draw_rect(band, band_color, true, -1.0, true)
	draw_rect(table_rect.grow(-4.0 * render_scale), felt_color.lightened(0.16), false, 1.15 * render_scale, true)

func _draw_rounded_table_layer(rect: Rect2, color: Color, radius: float) -> void:
	var layer := StyleBoxFlat.new()
	layer.bg_color = color
	layer.set_corner_radius_all(roundi(radius))
	draw_style_box(layer, rect)

func _draw_table_corner_blocks(render_scale: float) -> void:
	# Blocos estruturais opacos: ficam claramente maiores que o colar da
	# caçapa e fazem o canto pertencer à mesa, não flutuar sobre o tecido.
	for corner in _pocket_positions():
		if absf(corner.x - TABLE_SIZE.x * 0.5) <= 1.0:
			continue
		var center := _table_to_screen(corner)
		draw_circle(center + Vector2(0, 2.5) * render_scale, (TABLE_CORNER_BLOCK_RADIUS + 1.0) * render_scale, Color("#060912"), true, -1.0, true)
		draw_circle(center, TABLE_CORNER_BLOCK_RADIUS * render_scale, rail_color.darkened(0.34), true, -1.0, true)
		draw_circle(center, (TABLE_CORNER_BLOCK_RADIUS - 3.0) * render_scale, rail_color, true, -1.0, true)
		draw_arc(center, (TABLE_CORNER_BLOCK_RADIUS - 1.5) * render_scale, PI * 1.04, PI * 1.96, 30, rail_color.lightened(0.22), 1.8 * render_scale, true)

func _draw_cushion(points: PackedVector2Array, edge_start: Vector2, edge_end: Vector2, render_scale: float) -> void:
	var shadow_points := PackedVector2Array()
	for point in points:
		shadow_points.append(point + Vector2(0, 2.5) * render_scale)
	draw_colored_polygon(shadow_points, Color(0, 0, 0, 0.32))
	var cushion_color := felt_color.darkened(0.10)
	draw_colored_polygon(points, cushion_color.darkened(0.10))
	var inset := PackedVector2Array()
	var center := Vector2.ZERO
	for point in points:
		center += point
	center /= points.size()
	for point in points:
		inset.append(center.lerp(point, 0.90))
	draw_colored_polygon(inset, cushion_color.lightened(0.08))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color("#0a2633"), maxf(1.2, 2.2 * render_scale), true)
	draw_line(edge_start, edge_end, cushion_color.lightened(0.30), maxf(1.0, 1.6 * render_scale), true)
	# As pontas terminam na própria geometria da almofada, sem bolinhas ou
	# pinos decorativos. A face inclinada visível é o próprio colisor.

func _draw_table_cushions(table_rect: Rect2, render_scale: float) -> void:
	var depth := CUSHION_DEPTH * render_scale
	var corner_gap := CORNER_MOUTH_GAP * render_scale
	var middle_gap := MIDDLE_MOUTH_GAP * render_scale
	var corner_bevel := CORNER_JAW_BEVEL * render_scale
	var middle_bevel := MIDDLE_JAW_BEVEL * render_scale
	var left := table_rect.position.x
	var right := table_rect.end.x
	var top := table_rect.position.y
	var bottom := table_rect.end.y
	var middle := table_rect.get_center().x
	var top_left := PackedVector2Array([Vector2(left + corner_gap, top), Vector2(middle - middle_gap, top), Vector2(middle - middle_gap - middle_bevel, top + depth), Vector2(left + corner_gap + corner_bevel, top + depth)])
	var top_right := PackedVector2Array([Vector2(middle + middle_gap, top), Vector2(right - corner_gap, top), Vector2(right - corner_gap - corner_bevel, top + depth), Vector2(middle + middle_gap + middle_bevel, top + depth)])
	var bottom_left := PackedVector2Array([Vector2(left + corner_gap + corner_bevel, bottom - depth), Vector2(middle - middle_gap - middle_bevel, bottom - depth), Vector2(middle - middle_gap, bottom), Vector2(left + corner_gap, bottom)])
	var bottom_right := PackedVector2Array([Vector2(middle + middle_gap + middle_bevel, bottom - depth), Vector2(right - corner_gap - corner_bevel, bottom - depth), Vector2(right - corner_gap, bottom), Vector2(middle + middle_gap, bottom)])
	var left_cushion := PackedVector2Array([Vector2(left, top + corner_gap), Vector2(left + depth, top + corner_gap + corner_bevel), Vector2(left + depth, bottom - corner_gap - corner_bevel), Vector2(left, bottom - corner_gap)])
	var right_cushion := PackedVector2Array([Vector2(right - depth, top + corner_gap + corner_bevel), Vector2(right, top + corner_gap), Vector2(right, bottom - corner_gap), Vector2(right - depth, bottom - corner_gap - corner_bevel)])
	_draw_cushion(top_left, top_left[3], top_left[2], render_scale)
	_draw_cushion(top_right, top_right[3], top_right[2], render_scale)
	_draw_cushion(bottom_left, bottom_left[0], bottom_left[1], render_scale)
	_draw_cushion(bottom_right, bottom_right[0], bottom_right[1], render_scale)
	_draw_cushion(left_cushion, left_cushion[1], left_cushion[2], render_scale)
	_draw_cushion(right_cushion, right_cushion[0], right_cushion[3], render_scale)

func _draw_table_pockets(render_scale: float) -> void:
	for pocket in _pocket_positions():
		var pocket_center := _table_to_screen(pocket)
		var is_corner := absf(pocket.x - TABLE_SIZE.x * 0.5) > 1.0
		var capture_radius := _pocket_capture_radius(pocket)
		var collar_radius := (CORNER_POCKET_COLLAR_RADIUS if is_corner else MIDDLE_POCKET_COLLAR_RADIUS) * render_scale
		# Colar largo sobre o trilho e poço escuro do tamanho coerente com a
		# captura física. O aro vinho replica a leitura circular da referência.
		draw_circle(pocket_center + Vector2(0, 4.5) * render_scale, collar_radius * 1.06, Color(0, 0, 0, 0.68), true, -1.0, true)
		draw_circle(pocket_center, collar_radius, rail_color.darkened(0.26), true, -1.0, true)
		draw_circle(pocket_center, collar_radius - 5.0 * render_scale, Color("#111827"), true, -1.0, true)
		draw_circle(pocket_center + Vector2(0, 2.5) * render_scale, capture_radius * 0.98 * render_scale, Color("#010207"), true, -1.0, true)
		draw_arc(pocket_center, collar_radius - 2.5 * render_scale, PI * 1.03, PI * 1.97, 32, rail_color.lightened(0.34), 2.2 * render_scale, true)
		draw_arc(pocket_center, capture_radius * 1.02 * render_scale, PI * 1.02, PI * 1.98, 30, Color("#596273"), 1.7 * render_scale, true)

func _setup_ball_3d_renderer() -> void:
	_ball_viewport_3d = SubViewport.new()
	_ball_viewport_3d.name = "BallRenderer3D"
	_ball_viewport_3d.size = Vector2i(roundi(TABLE_SIZE.x), roundi(TABLE_SIZE.y))
	_ball_viewport_3d.transparent_bg = true
	_ball_viewport_3d.own_world_3d = true
	_ball_viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_ball_viewport_3d.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_ball_viewport_3d)

	_ball_world_3d = Node3D.new()
	_ball_world_3d.name = "BallWorld"
	_ball_viewport_3d.add_child(_ball_world_3d)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = TABLE_SIZE.y
	camera.position = Vector3(TABLE_SIZE.x * 0.5, 900.0, TABLE_SIZE.y * 0.5)
	camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	camera.current = true
	_ball_world_3d.add_child(camera)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-52.0, -32.0, -12.0)
	key_light.light_color = Color("#fff5df")
	key_light.light_energy = 0.92
	key_light.shadow_enabled = false
	_ball_world_3d.add_child(key_light)

	var fill_light := OmniLight3D.new()
	fill_light.position = Vector3(TABLE_SIZE.x * 0.72, 260.0, TABLE_SIZE.y * 0.35)
	fill_light.omni_range = 1250.0
	fill_light.light_color = Color("#b9e9ff")
	fill_light.light_energy = 0.26
	fill_light.shadow_enabled = false
	_ball_world_3d.add_child(fill_light)

	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.0, 0.0, 0.0, 0.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d9e8f2")
	environment.ambient_light_energy = 0.40
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	_ball_world_3d.add_child(world_environment)

	_ball_sphere_mesh_3d = SphereMesh.new()
	_ball_sphere_mesh_3d.radius = BALL_RADIUS
	_ball_sphere_mesh_3d.height = BALL_RADIUS * 2.0
	_ball_sphere_mesh_3d.radial_segments = 32
	_ball_sphere_mesh_3d.rings = 16

func _create_ball_mesh_3d(ball: BallState) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Ball%d" % ball.number
	mesh_instance.mesh = _ball_sphere_mesh_3d
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ball_material := ShaderMaterial.new()
	ball_material.shader = BALL_SURFACE_3D_SHADER
	ball_material.set_shader_parameter("surface_texture", _create_ball_surface_texture(ball.number))
	ball_material.set_shader_parameter("surface_seed", float(ball.number) * 0.713)
	mesh_instance.material_override = ball_material
	_ball_world_3d.add_child(mesh_instance)
	_ball_meshes_3d[ball.number] = mesh_instance
	return mesh_instance

func _create_ball_surface_texture(number: int) -> Texture2D:
	var cached_texture: Texture2D = _ball_textures_3d.get(number) as Texture2D
	if cached_texture != null:
		return cached_texture
	var color_hex := "#%s" % COLORS[number].to_html(false)
	var background_hex := "#e8e5dd" if number >= 9 else color_hex
	var stripe_svg := ""
	if number >= 9:
		stripe_svg = '<rect x="0" y="39" width="256" height="50" fill="%s"/>' % color_hex
	var markings_svg := ""
	if number == 0:
		# Marcas discretas na branca tornam o giro legível sem transformar a
		# bola em um elemento chamativo.
		markings_svg = '<circle cx="64" cy="64" r="4" fill="#8d9ba5" opacity="0.42"/><circle cx="192" cy="64" r="4" fill="#8d9ba5" opacity="0.42"/>'
	else:
		var digit_scale: float = 1.16 if number >= 9 else 1.0
		var seam_left_digits := _number_digits_svg(number, Vector2(0.0, 64.0), digit_scale)
		var first_digits := _number_digits_svg(number, Vector2(64.0, 64.0), digit_scale)
		var middle_digits := _number_digits_svg(number, Vector2(128.0, 64.0), digit_scale)
		var second_digits := _number_digits_svg(number, Vector2(192.0, 64.0), digit_scale)
		var seam_right_digits := _number_digits_svg(number, Vector2(256.0, 64.0), digit_scale)
		markings_svg = (
			'<circle cx="0" cy="64" r="27" fill="#f7f4ec"/><circle cx="0" cy="64" r="27" fill="none" stroke="#c9c6bf" stroke-width="1.5"/>'
			+ seam_left_digits
			+ '<circle cx="64" cy="64" r="27" fill="#f7f4ec"/><circle cx="64" cy="64" r="27" fill="none" stroke="#c9c6bf" stroke-width="1.5"/>'
			+ first_digits
			+ '<circle cx="128" cy="64" r="27" fill="#f7f4ec"/><circle cx="128" cy="64" r="27" fill="none" stroke="#c9c6bf" stroke-width="1.5"/>'
			+ middle_digits
			+ '<circle cx="192" cy="64" r="27" fill="#f7f4ec"/><circle cx="192" cy="64" r="27" fill="none" stroke="#c9c6bf" stroke-width="1.5"/>'
			+ second_digits
			+ '<circle cx="256" cy="64" r="27" fill="#f7f4ec"/><circle cx="256" cy="64" r="27" fill="none" stroke="#c9c6bf" stroke-width="1.5"/>'
			+ seam_right_digits
		)
	var svg := (
		'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="128" viewBox="0 0 256 128">'
		+ '<rect width="256" height="128" fill="%s"/>' % background_hex
		+ stripe_svg
		+ markings_svg
		+ '</svg>'
	)
	var image := Image.new()
	var load_error: Error = image.load_svg_from_string(svg, 1.0)
	if load_error != OK:
		push_error("Falha ao criar textura 3D da bola %d" % number)
		return null
	var texture := ImageTexture.create_from_image(image)
	_ball_textures_3d[number] = texture
	return texture

func _number_digits_svg(number: int, center: Vector2, scale_multiplier: float = 1.0) -> String:
	if number < 10:
		return _seven_segment_digit_svg(number, center, 1.48 * scale_multiplier)
	var tens := floori(float(number) / 10.0)
	var units: int = number % 10
	return (
		_seven_segment_digit_svg(tens, center + Vector2(-8.5, 0.0) * scale_multiplier, 0.94 * scale_multiplier)
		+ _seven_segment_digit_svg(units, center + Vector2(8.5, 0.0) * scale_multiplier, 0.94 * scale_multiplier)
	)

func _seven_segment_digit_svg(digit: int, center: Vector2, scale_factor: float) -> String:
	const SEGMENTS: Array[String] = ["abcdef", "bc", "abdeg", "abcdg", "bcfg", "acdfg", "acdefg", "abc", "abcdefg", "abcdfg"]
	var active: String = SEGMENTS[clampi(digit, 0, 9)]
	var definitions: Dictionary = {
		"a": Rect2(-5.25, -13.0, 10.5, 3.5),
		"b": Rect2(3.75, -11.0, 3.5, 10.0),
		"c": Rect2(3.75, 2.0, 3.5, 10.0),
		"d": Rect2(-5.25, 9.5, 10.5, 3.5),
		"e": Rect2(-7.25, 2.0, 3.5, 10.0),
		"f": Rect2(-7.25, -11.0, 3.5, 10.0),
		"g": Rect2(-5.25, -1.75, 10.5, 3.5),
	}
	var svg := ""
	for segment in active:
		var rect: Rect2 = definitions[String(segment)]
		var segment_position: Vector2 = center + rect.position * scale_factor
		var segment_size: Vector2 = rect.size * scale_factor
		svg += '<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx="%.2f" fill="#12141b"/>' % [segment_position.x, segment_position.y, segment_size.x, segment_size.y, scale_factor]
	return svg

func _sync_ball_3d_visuals() -> void:
	if _ball_viewport_3d == null or _ball_world_3d == null:
		return
	var renderer_changed := false
	for ball in balls:
		var mesh_instance: MeshInstance3D = _ball_meshes_3d.get(ball.number) as MeshInstance3D
		if mesh_instance == null:
			mesh_instance = _create_ball_mesh_3d(ball)
			renderer_changed = true
		var should_be_visible: bool = not ball.pocketed
		if mesh_instance.visible != should_be_visible:
			mesh_instance.visible = should_be_visible
			renderer_changed = true
		if ball.pocketed:
			continue
		var visual_position: Vector2 = _visual_ball_position(ball)
		var target_position := Vector3(visual_position.x, BALL_RADIUS, visual_position.y)
		var target_orientation: Quaternion = _visual_ball_orientation(ball)
		if not mesh_instance.position.is_equal_approx(target_position):
			mesh_instance.position = target_position
			renderer_changed = true
		if not mesh_instance.quaternion.is_equal_approx(target_orientation):
			mesh_instance.quaternion = target_orientation
			renderer_changed = true
func _draw_ball_shadow(ball: BallState) -> void:
	var center: Vector2 = _table_to_screen(_visual_ball_position(ball))
	var radius: float = BALL_RADIUS * _render_scale
	draw_circle(center + Vector2(2.5, 3.8) * _render_scale, radius * 1.13, Color(0, 0, 0, 0.17), true, -1.0, true)
	draw_circle(center + Vector2(1.5, 2.4) * _render_scale, radius * 1.02, Color(0, 0, 0, 0.29), true, -1.0, true)

func _draw() -> void:
	var table_rect := Rect2(_table_origin, TABLE_SIZE * _render_scale)
	var table_scale := _render_scale
	_draw_table_frame(table_rect, table_scale)
	_draw_table_corner_blocks(table_scale)
	_draw_table_cushions(table_rect, table_scale)
	# Linha de saída discreta, como em uma mesa real.
	var head_x := table_rect.position.x + table_rect.size.x * 0.25
	var opening_hand_visible := _opening_placement_active and ball_in_hand
	if opening_hand_visible:
		draw_rect(Rect2(table_rect.position + Vector2(17, 17) * table_scale, Vector2(table_rect.size.x * 0.25 - 17 * table_scale, table_rect.size.y - 34 * table_scale)), Color(table_accent, 0.075), true)
	var head_line_color := Color(0.45, 0.96, 1.0, 0.76) if opening_hand_visible else Color(0.75, 0.94, 1.0, 0.10)
	draw_line(Vector2(head_x, table_rect.position.y + 20 * table_scale), Vector2(head_x, table_rect.end.y - 20 * table_scale), head_line_color, maxf(1.0, (2.2 if opening_hand_visible else 1.0) * table_scale), true)
	if opening_hand_visible:
		var opening_font := ThemeDB.fallback_font
		var opening_label := "ÁREA DE SAÍDA"
		var opening_font_size := maxi(12, roundi(14.0 * table_scale))
		var opening_text_size := opening_font.get_string_size(opening_label, HORIZONTAL_ALIGNMENT_LEFT, -1, opening_font_size)
		draw_string(opening_font, Vector2(table_rect.position.x + table_rect.size.x * 0.125 - opening_text_size.x * 0.5, table_rect.position.y + 46 * table_scale), opening_label, HORIZONTAL_ALIGNMENT_LEFT, -1, opening_font_size, Color(0.78, 0.98, 1.0, 0.84))
	draw_circle(Vector2(table_rect.position.x + table_rect.size.x * 0.68, table_rect.get_center().y), 2.2 * table_scale, Color(table_accent, 0.48), true, -1.0, true)
	for marker_x in range(1, 8):
		var marker_x_position := table_rect.position.x + table_rect.size.x * marker_x / 8.0
		for marker_y in [table_rect.position.y - 15.0 * table_scale, table_rect.end.y + 15.0 * table_scale]:
			draw_circle(Vector2(marker_x_position, marker_y) + Vector2(0, 1.2) * table_scale, 3.2 * table_scale, Color(0, 0, 0, 0.32), true, -1.0, true)
			draw_circle(Vector2(marker_x_position, marker_y), 2.5 * table_scale, Color("#e9f5f7"), true, -1.0, true)
			draw_circle(Vector2(marker_x_position, marker_y) - Vector2(0.7, 0.7) * table_scale, 0.8 * table_scale, Color.WHITE, true, -1.0, true)
	for marker_y_index in range(1, 4):
		var marker_y_position := table_rect.position.y + table_rect.size.y * marker_y_index / 4.0
		for marker_x_position in [table_rect.position.x - 15.0 * table_scale, table_rect.end.x + 15.0 * table_scale]:
			draw_circle(Vector2(marker_x_position, marker_y_position) + Vector2(0, 1.2) * table_scale, 3.2 * table_scale, Color(0, 0, 0, 0.32), true, -1.0, true)
			draw_circle(Vector2(marker_x_position, marker_y_position), 2.5 * table_scale, Color("#e9f5f7"), true, -1.0, true)
	_draw_table_pockets(table_scale)
	if _ball_viewport_3d != null:
		for ball in balls:
			if not ball.pocketed:
				_draw_ball_shadow(ball)
		draw_texture_rect(_ball_viewport_3d.get_texture(), table_rect, false)
	else:
		for ball in balls:
			if not ball.pocketed:
				_draw_ball(ball)
	if physics_debug_enabled:
		_draw_physics_debug()
	for effect in _impact_effects:
		var impact_progress := float(effect.time) / 0.16
		var impact_center := _table_to_screen(effect.position)
		draw_arc(impact_center, float(effect.size) * table_scale * (1.0 + impact_progress), 0, TAU, 18, Color(effect.color, (1.0 - impact_progress) * 0.48), maxf(1.0, 2.0 * table_scale), true)
	for effect in _pocket_effects:
		var pocket_progress := float(effect.time) / 0.42
		var effect_center := _table_to_screen(effect.position)
		var effect_radius := BALL_RADIUS * table_scale * lerpf(1.0, 0.18, pocket_progress)
		draw_circle(effect_center + Vector2(0, pocket_progress * 8.0), effect_radius, Color(effect.color, 1.0 - pocket_progress), true, -1.0, true)
		draw_arc(effect_center, _pocket_capture_radius(Vector2(effect.position)) * table_scale * (0.72 + pocket_progress * 0.6), 0, TAU, 24, Color(table_accent, (1.0 - pocket_progress) * 0.7), 2.0 * table_scale, true)
	if _cue_sprite != null:
		_cue_sprite.visible = false
	if ball_in_hand and not controls_locked:
		_draw_ball_in_hand()
	elif not controls_locked and _is_local_turn():
		_draw_aim()
	elif _ai_cue_visible:
		var ai_cue := _ball_by_number(0)
		if ai_cue != null and not ai_cue.pocketed:
			_draw_cue(ai_cue, Vector2.RIGHT.rotated(aim_angle))
	if _opening_draw_visible:
		_draw_opening_draw()

func _draw_opening_draw() -> void:
	# This transient card is shown only while controls are locked, before play.
	# Keeping it inside the stable table canvas restores the draw animation without
	# allowing it to influence the table layout.
	var table_rect := Rect2(_table_origin, TABLE_SIZE * _render_scale)
	var panel_size := Vector2(minf(410.0, table_rect.size.x * 0.62), minf(128.0, table_rect.size.y * 0.44))
	panel_size.x = maxf(panel_size.x, 270.0)
	panel_size.y = maxf(panel_size.y, 96.0)
	var panel := Rect2(table_rect.get_center() - panel_size * 0.5, panel_size)
	var pulse := 0.5 + sin(_opening_draw_phase * 5.2) * 0.5
	draw_rect(panel.grow(5.0), Color(0.02, 0.03, 0.08, 0.38), true)
	draw_rect(panel, Color(0.055, 0.06, 0.13, 0.96), true)
	draw_rect(panel, Color(table_accent, 0.62 + pulse * 0.22), false, 2.0, true)
	var font := ThemeDB.fallback_font
	var title := ("%s COMEÇA" % _opening_starter_name()) if _opening_draw_result_revealed else "SORTEANDO QUEM COMEÇA…"
	var title_size := maxi(15, roundi(20.0 * minf(_render_scale, 1.0)))
	_draw_opening_text(font, title, panel.position.y + 35.0, title_size, Color.WHITE, panel)
	var divider_y := panel.position.y + panel.size.y * 0.54
	draw_line(Vector2(panel.position.x + 22.0, divider_y), Vector2(panel.end.x - 22.0, divider_y), Color(table_accent, 0.26), 1.0, true)
	var left_color := Color("#43e4ef") if _opening_draw_result_revealed and opening_player == local_player else Color("#a9a8bf")
	var right_color := Color("#e4b85a") if _opening_draw_result_revealed and opening_player != local_player else Color("#a9a8bf")
	var token_y := panel.end.y - 24.0
	var token_radius := 8.0 + pulse * 1.5 if not _opening_draw_result_revealed else 9.0
	draw_circle(Vector2(panel.position.x + panel.size.x * 0.27, token_y - 5.0), token_radius, left_color, true, -1.0, true)
	draw_circle(Vector2(panel.position.x + panel.size.x * 0.73, token_y - 5.0), token_radius, right_color, true, -1.0, true)
	_draw_opening_text(font, "VOCÊ     ×     RIVAL", token_y, 13, Color("#d9dbe7"), panel)

func _draw_opening_text(font: Font, text: String, baseline_y: float, font_size: int, color: Color, panel: Rect2) -> void:
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, Vector2(panel.get_center().x - text_size.x * 0.5, baseline_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw_ball_in_hand() -> void:
	var cue := _ball_by_number(0)
	if cue == null:
		return
	var center := _table_to_screen(cue.position)
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.08
	draw_circle(center, BALL_RADIUS * 2.35 * _render_scale * pulse, Color(0.2, 0.92, 0.88, 0.12), true, -1.0, true)
	draw_arc(center, BALL_RADIUS * 2.05 * _render_scale * pulse, 0, TAU, 40, Color("#5ef0df"), 2.5, true)
	draw_line(center - Vector2(24, 0), center + Vector2(24, 0), Color(1, 1, 1, 0.32), 1.0, true)
	draw_line(center - Vector2(0, 24), center + Vector2(0, 24), Color(1, 1, 1, 0.32), 1.0, true)

func _draw_ball(ball: BallState) -> void:
	var visual_position: Vector2 = _visual_ball_position(ball)
	var visual_orientation: Quaternion = _visual_ball_orientation(ball)
	var center := _table_to_screen(visual_position)
	var radius := BALL_RADIUS * _render_scale
	draw_circle(center + Vector2(2.4, 3.6) * _render_scale, radius * 1.16, Color(0, 0, 0, 0.18), true, -1.0, true)
	draw_circle(center + Vector2(1.4, 2.2) * _render_scale, radius * 1.08, Color(0, 0, 0, 0.34), true, -1.0, true)
	if ball.number >= 9:
		draw_circle(center, radius, Color("#dedbd2").darkened(0.12), true, -1.0, true)
		draw_circle(center - Vector2(radius * 0.1, radius * 0.12), radius * 0.92, Color("#f7f4ec"), true, -1.0, true)
		_draw_spherical_stripe(center, radius * 0.94, COLORS[ball.number], visual_orientation)
	else:
		draw_circle(center, radius, COLORS[ball.number].darkened(0.28), true, -1.0, true)
		draw_circle(center - Vector2(radius * 0.08, radius * 0.1), radius * 0.92, COLORS[ball.number], true, -1.0, true)
	draw_arc(center, radius * 0.98, 0, TAU, 36, Color(1, 1, 1, 0.16), maxf(0.8, 1.1 * _render_scale), true)
	_draw_spherical_marking(ball, center, radius, visual_orientation)
	draw_circle(center - Vector2(radius * 0.34, radius * 0.36), radius * 0.19, Color(1, 1, 1, 0.7), true, -1.0, true)
	draw_circle(center - Vector2(radius * 0.39, radius * 0.41), radius * 0.075, Color.WHITE, true, -1.0, true)

func _visual_ball_position(ball: BallState) -> Vector2:
	if not _shot_active or (lan_mode and not lan_authoritative):
		return ball.position
	var interpolation: float = clampf(_accumulator / FIXED_STEP, 0.0, 1.0)
	return ball.previous_position.lerp(ball.position, interpolation)

func _visual_ball_orientation(ball: BallState) -> Quaternion:
	if not _shot_active or (lan_mode and not lan_authoritative):
		return ball.orientation
	var interpolation: float = clampf(_accumulator / FIXED_STEP, 0.0, 1.0)
	return ball.previous_orientation.slerp(ball.orientation, interpolation).normalized()

func _draw_spherical_stripe(center: Vector2, radius: float, color: Color, orientation: Quaternion) -> void:
	# Rasterização analítica e barata do hemisfério frontal. A faixa é testada
	# no espaço 3D da bola, portanto dobra no contorno em vez de girar como moeda.
	var stripe_axis: Vector3 = (orientation * Vector3.UP).normalized()
	const ROWS := 15
	const COLUMNS := 29
	var line_width: float = radius * 2.08 / float(ROWS)
	for row in range(ROWS):
		var normalized_y: float = lerpf(-0.94, 0.94, (float(row) + 0.5) / float(ROWS))
		var half_width: float = sqrt(maxf(0.0, 1.0 - normalized_y * normalized_y))
		var run_start: float = INF
		for column in range(COLUMNS + 1):
			var normalized_x: float = lerpf(-half_width, half_width, float(column) / float(COLUMNS))
			var normalized_z: float = sqrt(maxf(0.0, 1.0 - normalized_x * normalized_x - normalized_y * normalized_y))
			var on_stripe: bool = absf(stripe_axis.dot(Vector3(normalized_x, normalized_y, normalized_z))) <= 0.39
			if on_stripe and is_inf(run_start):
				run_start = normalized_x
			if (not on_stripe or column == COLUMNS) and not is_inf(run_start):
				var run_end: float = normalized_x if on_stripe else lerpf(-half_width, half_width, float(column - 1) / float(COLUMNS))
				var shade: float = clampf(0.88 + normalized_z * 0.12 - normalized_y * 0.035, 0.78, 1.05)
				draw_line(center + Vector2(run_start, normalized_y) * radius, center + Vector2(run_end, normalized_y) * radius, Color(color.r * shade, color.g * shade, color.b * shade), line_width, true)
				run_start = INF

func _draw_spherical_marking(ball: BallState, center: Vector2, radius: float, _orientation: Quaternion) -> void:
	if ball.number == 0:
		return
	# Referência mobile: o selo é uma âncora de leitura. A orientação física
	# gira faixa e cor, mas nunca desloca o número para fora do centro.
	var patch_center: Vector2 = center
	var patch_radius: float = radius * NUMBER_MARKING_RADIUS_RATIO
	draw_circle(patch_center + Vector2(0.55, 0.85) * _render_scale, patch_radius * 1.06, Color(0, 0, 0, 0.29), true, -1.0, true)
	draw_circle(patch_center, patch_radius, Color("#fffdf5"), true, -1.0, true)
	var font := ThemeDB.fallback_font
	var text := str(ball.number)
	var font_size := maxi(8, roundi((10.5 if ball.number >= 10 else 11.5) * _render_scale))
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, patch_center - text_size * 0.5 + Vector2(0, text_size.y * 0.72), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#11131a"))

func _draw_physics_debug() -> void:
	var font := ThemeDB.fallback_font
	for ball in balls:
		if ball.pocketed:
			continue
		var center: Vector2 = _table_to_screen(ball.position)
		var velocity_end: Vector2 = center + ball.velocity * _render_scale * 0.12
		draw_line(center, velocity_end, Color("#61f4ff"), 1.5, true)
		draw_circle(velocity_end, 2.2, Color("#61f4ff"), true)
		var label := "%d %s v%.1f w%.1f s(%.2f,%.2f)" % [ball.number, ball.motion_state, ball.velocity.length(), ball.angular_velocity.length(), ball.spin.x, ball.spin.y]
		draw_string(font, center + Vector2(13, -13), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#e9fdff"))
	var diagnostics := "FÍSICA 120 Hz  •  FPS %d  •  substeps ≤ %d" % [Engine.get_frames_per_second(), profile.maximum_substeps]
	draw_rect(Rect2(_table_origin + Vector2(18, 18) * _render_scale, Vector2(276, 25)), Color(0, 0, 0, 0.68), true)
	draw_string(font, _table_origin + Vector2(27, 36), diagnostics, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#74f3df"))

func _draw_aim() -> void:
	var cue := _ball_by_number(0)
	if cue == null or cue.pocketed:
		return
	var direction := Vector2.RIGHT.rotated(aim_angle)
	_draw_cue(cue, direction)
	var hit := _predict_first_hit(cue.position, direction)
	var aim_assist_enabled := bool(_setting(&"aim_assist", true))
	if not aim_assist_enabled:
		hit.position = cue.position + direction * minf(cue.position.distance_to(hit.position), 190.0)
		hit.number = -1
	else:
		var maximum_aim_distance := float(cue_attribute_effects().aim_line_distance)
		if cue.position.distance_to(Vector2(hit.position)) > maximum_aim_distance:
			hit.position = cue.position + direction * maximum_aim_distance
			hit.number = -1
	var start := _table_to_screen(cue.position + direction * BALL_RADIUS * 1.4)
	var finish := _table_to_screen(hit.position)
	draw_dashed_line(start, finish, Color("#76e9f5"), maxf(1.5, 2.5 * _render_scale), 10.0)
	if hit.number >= 0:
		draw_circle(finish, BALL_RADIUS * 2.0 * _render_scale, Color(0.3, 0.95, 1.0, 0.1))
		draw_arc(finish, BALL_RADIUS * 2.0 * _render_scale, 0, TAU, 40, Color("#8af7ff"), 2.0)
		var route := _predict_object_route(int(hit.number), hit.position, direction)
		if not route.is_empty():
			if not legendary_trajectory and _powerup_trajectory_shots <= 0:
				var short_start: Vector2 = route.start
				var short_normal: Vector2 = route.normal
				var shown_distance := minf(short_start.distance_to(Vector2(route.finish)), float(cue_attribute_effects().object_line_distance))
				route.finish = short_start + short_normal * shown_distance
				route.pocket = false
			var object_start := _table_to_screen(route.start)
			var object_finish := _table_to_screen(route.finish)
			draw_dashed_line(object_start, object_finish, Color("#f4c85a"), maxf(1.6, 2.8 * _render_scale), 9.0)
			draw_circle(object_finish, BALL_RADIUS * _render_scale, Color(0.96, 0.78, 0.28, 0.12))
			draw_arc(object_finish, BALL_RADIUS * _render_scale, 0, TAU, 32, Color("#f4c85a"), 2.0, true)
			if bool(route.get("pocket", false)):
				draw_arc(object_finish, POCKET_RADIUS * _render_scale, 0, TAU, 32, Color("#62efbd"), 3.0, true)
		var normal: Vector2 = Vector2(route.get("normal", Vector2.ZERO))
		var deflection := direction - normal * direction.dot(normal)
		if deflection.length_squared() > 0.025:
			var aim_quality := float(cue_attribute_effects().aim_quality)
			var exit_limit := lerpf(80.0, 180.0, aim_quality)
			var white_exit := Vector2(hit.position) + deflection.normalized() * minf(exit_limit, 70.0 + shot_power * 110.0)
			draw_dashed_line(finish, _table_to_screen(white_exit), Color(0.55, 0.94, 1.0, 0.68), 1.7, 8.0)
	elif aim_assist_enabled:
		var cue_route := _predict_cue_cushion_route(cue.position, direction)
		if not cue_route.is_empty():
			var route_finish := _table_to_screen(Vector2(cue_route.finish))
			var route_color := Color("#ff8e91") if bool(cue_route.pocket) else Color(0.55, 0.94, 1.0, 0.72)
			draw_dashed_line(finish, route_finish, route_color, maxf(1.4, 2.1 * _render_scale), 8.0)
			draw_circle(route_finish, BALL_RADIUS * _render_scale, Color(route_color, 0.12))
			draw_arc(route_finish, BALL_RADIUS * _render_scale, 0, TAU, 30, route_color, 1.8 * _render_scale, true)
			if bool(cue_route.pocket):
				draw_arc(route_finish, POCKET_RADIUS * _render_scale, 0, TAU, 32, Color("#ff6f76"), 3.0 * _render_scale, true)

func _draw_cue(cue: BallState, direction: Vector2) -> void:
	var pull_distance := cue_pull * 115.0
	var cue_points := _cue_screen_segment(cue, direction, pull_distance)
	var tip: Vector2 = cue_points.tip
	var end: Vector2 = cue_points.end
	var edge_handle: Vector2 = cue_points.handle
	if tip.distance_to(end) < 34.0:
		if _cue_sprite != null:
			_cue_sprite.visible = false
		draw_circle(edge_handle, 23.0, Color(0.03, 0.05, 0.11, 0.94), true, -1.0, true)
		draw_arc(edge_handle, 22.0, 0, TAU, 32, cue_accent, 3.0, true)
		draw_line(edge_handle - direction * 12.0, edge_handle + direction * 8.0, cue_color, 8.0, true)
		draw_circle(edge_handle, 4.0, table_accent, true, -1.0, true)
		var arrow_tip := edge_handle + direction * 15.0
		draw_line(edge_handle, arrow_tip, Color.WHITE, 2.0, true)
		draw_line(arrow_tip, arrow_tip - direction.rotated(0.6) * 7.0, Color.WHITE, 2.0, true)
		draw_line(arrow_tip, arrow_tip - direction.rotated(-0.6) * 7.0, Color.WHITE, 2.0, true)
		if cue_pull > 0.02:
			draw_arc(edge_handle, 29.0, -PI * 0.5, -PI * 0.5 + TAU * cue_pull, 36, Color("#f2c451"), 5.0, true)
		return
	_update_equipped_cue_sprite(tip, end, direction)
	if _cue_uses_edge_handle() and not _ai_cue_visible:
		draw_circle(edge_handle, 18.0, Color(0.03, 0.05, 0.11, 0.88), true, -1.0, true)
		draw_arc(edge_handle, 17.0, 0, TAU, 28, cue_accent, 2.5, true)
		draw_line(edge_handle - direction * 8.0, edge_handle + direction * 8.0, Color.WHITE, 2.0, true)
	if _cue_sprite != null:
		# The sprite is the exact shop atlas cell. Keep only a soft grounding shadow here.
		draw_line(end, tip, Color(0, 0, 0, 0.34), 12.0 * _render_scale, true)
		if cue_pull > 0.02:
			var sprite_meter_center := _table_to_screen(cue.position) - direction.orthogonal() * 46.0
			draw_arc(sprite_meter_center, 25.0, -PI * 0.5, -PI * 0.5 + TAU * cue_pull, 32, Color("#f2c451"), 6.0)
		return
	draw_line(end, tip, Color(0, 0, 0, 0.38), 13.0 * _render_scale, true)
	draw_line(end, tip, cue_color, 9.0 * _render_scale, true)
	var butt_finish := end.lerp(tip, 0.22)
	draw_line(end, butt_finish, cue_color.darkened(0.26), 10.5 * _render_scale, true)
	draw_line(end, butt_finish, cue_accent, 7.0 * _render_scale, true)
	draw_line(end + direction.orthogonal() * 1.5, tip + direction.orthogonal() * 1.5, Color(1, 1, 1, 0.2), 1.5 * _render_scale, true)
	var band_count := 2 + cue_design_index % 4
	for band_index in range(band_count):
		var band_t := 0.08 + float(band_index) * 0.035
		var band_center := end.lerp(tip, band_t)
		draw_line(band_center - direction * 2.5, band_center + direction * 2.5, table_accent, 10.5 * _render_scale, true)
	var forearm_start := end.lerp(tip, 0.25)
	var forearm_finish := end.lerp(tip, 0.54)
	draw_line(forearm_start, forearm_finish, cue_accent.lightened(0.18), 5.0 * _render_scale, true)
	if cue_design_index >= 14:
		for inlay_index in range(3):
			var inlay_center := forearm_start.lerp(forearm_finish, 0.2 + inlay_index * 0.3)
			draw_circle(inlay_center, (2.0 + float(cue_design_index % 3)) * _render_scale, table_accent)
	draw_line(tip - direction * 10.0 * _render_scale, tip, Color("#d8f5f4"), 7.0 * _render_scale, true)
	draw_line(tip - direction * 2.5 * _render_scale, tip, Color("#4cc8d7"), 7.5 * _render_scale, true)
	if cue_pull > 0.02:
		var meter_center := _table_to_screen(cue.position) - direction.orthogonal() * 46.0
		draw_arc(meter_center, 25.0, -PI * 0.5, -PI * 0.5 + TAU * cue_pull, 32, Color("#f2c451"), 6.0)

func _cue_screen_segment(cue: BallState, direction: Vector2, pull_distance: float = 0.0) -> Dictionary:
	var tip := _table_to_screen(cue.position - direction * (BALL_RADIUS + 10.0 + pull_distance))
	var back := -direction
	var viewport_size := get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	var margin := 24.0
	var available := 325.0 * _render_scale
	if absf(back.x) > 0.0001:
		var horizontal_limit := ((viewport_size.x - margin - tip.x) / back.x) if back.x > 0.0 else ((margin - tip.x) / back.x)
		available = minf(available, maxf(horizontal_limit, 0.0))
	if absf(back.y) > 0.0001:
		var vertical_limit := ((viewport_size.y - margin - tip.y) / back.y) if back.y > 0.0 else ((margin - tip.y) / back.y)
		available = minf(available, maxf(vertical_limit, 0.0))
	var end := tip + back * available
	var handle := Vector2(clampf(end.x, margin, viewport_size.x - margin), clampf(end.y, margin, viewport_size.y - margin))
	return {"tip":tip, "end":end, "handle":handle}

func _predict_first_hit(origin: Vector2, direction: Vector2) -> Dictionary:
	# A primeira linha sempre chega à almofada. Isso permite calcular o rebote
	# da branca mesmo quando a mira aponta para uma quina sem bola no caminho.
	var best_distance := _distance_to_playfield_edge(origin, direction)
	var hit_number := -1
	for ball in balls:
		if ball.number == 0 or ball.pocketed:
			continue
		var relative := ball.position - origin
		var along := relative.dot(direction)
		if along <= 0.0 or along >= best_distance:
			continue
		var perpendicular := absf(relative.cross(direction))
		if perpendicular <= BALL_RADIUS * 2.0:
			var offset := sqrt(maxf(0.0, BALL_RADIUS * BALL_RADIUS * 4.0 - perpendicular * perpendicular))
			best_distance = along - offset
			hit_number = ball.number
	var endpoint := origin + direction * best_distance
	return {"position": endpoint, "number": hit_number}

func _predict_cue_cushion_route(origin: Vector2, direction: Vector2) -> Dictionary:
	var first_distance := _distance_to_playfield_edge(origin, direction)
	if not is_finite(first_distance) or first_distance <= 0.0:
		return {}
	var contact := origin + direction * first_distance
	var nearest_pocket := Vector2.ZERO
	var nearest_distance := INF
	for pocket in _pocket_positions():
		var distance := contact.distance_to(pocket)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_pocket = pocket
	if nearest_distance <= _pocket_capture_radius(nearest_pocket) * 1.08:
		return {"contact":contact, "finish":nearest_pocket, "direction":Vector2.ZERO, "pocket":true}
	var reflected := direction
	var edge_epsilon := 0.65
	var inner_edge := CUSHION_DEPTH + BALL_RADIUS + JAW_FACE_THICKNESS
	if absf(contact.x - BALL_RADIUS) <= edge_epsilon or absf(contact.x - (TABLE_SIZE.x - BALL_RADIUS)) <= edge_epsilon or absf(contact.x - inner_edge) <= edge_epsilon or absf(contact.x - (TABLE_SIZE.x - inner_edge)) <= edge_epsilon:
		reflected.x = -reflected.x
	if absf(contact.y - BALL_RADIUS) <= edge_epsilon or absf(contact.y - (TABLE_SIZE.y - BALL_RADIUS)) <= edge_epsilon or absf(contact.y - inner_edge) <= edge_epsilon or absf(contact.y - (TABLE_SIZE.y - inner_edge)) <= edge_epsilon:
		reflected.y = -reflected.y
	reflected = reflected.normalized()
	var route_origin := contact + reflected * 0.25
	var shown_distance := minf(_distance_to_playfield_edge(route_origin, reflected), float(cue_attribute_effects().cushion_line_distance))
	# Se o rebote encontrar uma bola dentro do trecho mostrado, o fantasma da
	# branca para no ponto de contato em vez de atravessar o alvo.
	for ball in balls:
		if ball.number == 0 or ball.pocketed:
			continue
		var relative := ball.position - route_origin
		var along := relative.dot(reflected)
		if along <= 0.0 or along >= shown_distance:
			continue
		var perpendicular := absf(relative.cross(reflected))
		if perpendicular <= BALL_RADIUS * 2.0:
			shown_distance = along - sqrt(maxf(0.0, pow(BALL_RADIUS * 2.0, 2.0) - perpendicular * perpendicular))
	var route_finish := contact + reflected * maxf(shown_distance, BALL_RADIUS * 2.0)
	return {"contact":contact, "finish":route_finish, "direction":reflected, "pocket":false}

func _predict_object_route(ball_number: int, cue_contact: Vector2, incoming: Vector2) -> Dictionary:
	var target := _ball_by_number(ball_number)
	if target == null:
		return {}
	var normal: Vector2 = Vector2(cue_contact).direction_to(target.position)
	if normal.length_squared() < 0.01:
		normal = incoming
	var travel := _distance_to_playfield_edge(target.position, normal)
	travel = minf(travel, 320.0 + shot_power * 360.0)
	for other in balls:
		if other == target or other.pocketed:
			continue
		var relative: Vector2 = other.position - target.position
		var along := relative.dot(normal)
		if along <= BALL_RADIUS * 2.0 or along >= travel:
			continue
		var perpendicular := absf(relative.cross(normal))
		if perpendicular <= BALL_RADIUS * 2.0:
			travel = along - sqrt(maxf(0.0, pow(BALL_RADIUS * 2.0, 2.0) - perpendicular * perpendicular))
	var finish: Vector2 = target.position + normal * maxf(travel, BALL_RADIUS * 2.0)
	var pocket_hit := false
	for pocket in _pocket_positions():
		var capture_radius := _pocket_capture_radius(pocket)
		var along_pocket := (pocket - target.position).dot(normal)
		if along_pocket > 0.0 and along_pocket <= travel + capture_radius:
			var lane_error := absf((pocket - target.position).cross(normal))
			if lane_error <= capture_radius * 0.72:
				finish = pocket
				pocket_hit = true
				break
	return {"start":target.position, "finish":finish, "normal":normal, "pocket":pocket_hit}

func _distance_to_playfield_edge(origin: Vector2, direction: Vector2) -> float:
	var distance := INF
	var center_x := TABLE_SIZE.x * 0.5
	var corner_inner := CORNER_MOUTH_GAP + CORNER_JAW_BEVEL
	var middle_inner := MIDDLE_MOUTH_GAP + MIDDLE_JAW_BEVEL
	var ball_inset := CUSHION_DEPTH + BALL_RADIUS + JAW_FACE_THICKNESS
	# Primeiro testa a borda interna das almofadas. Nos vãos das caçapas ela
	# não existe, então a projeção pode continuar até o poço.
	if direction.y < -0.0001:
		var top_distance := (ball_inset - origin.y) / direction.y
		var top_x := origin.x + direction.x * top_distance
		if top_distance > 0.0 and ((top_x >= corner_inner and top_x <= center_x - middle_inner) or (top_x >= center_x + middle_inner and top_x <= TABLE_SIZE.x - corner_inner)):
			distance = minf(distance, top_distance)
	elif direction.y > 0.0001:
		var bottom_distance := (TABLE_SIZE.y - ball_inset - origin.y) / direction.y
		var bottom_x := origin.x + direction.x * bottom_distance
		if bottom_distance > 0.0 and ((bottom_x >= corner_inner and bottom_x <= center_x - middle_inner) or (bottom_x >= center_x + middle_inner and bottom_x <= TABLE_SIZE.x - corner_inner)):
			distance = minf(distance, bottom_distance)
	if direction.x < -0.0001:
		var left_distance := (ball_inset - origin.x) / direction.x
		var left_y := origin.y + direction.y * left_distance
		if left_distance > 0.0 and left_y >= corner_inner and left_y <= TABLE_SIZE.y - corner_inner:
			distance = minf(distance, left_distance)
	elif direction.x > 0.0001:
		var right_distance := (TABLE_SIZE.x - ball_inset - origin.x) / direction.x
		var right_y := origin.y + direction.y * right_distance
		if right_distance > 0.0 and right_y >= corner_inner and right_y <= TABLE_SIZE.y - corner_inner:
			distance = minf(distance, right_distance)
	if distance < INF:
		return distance
	# Dentro de uma boca de caçapa, usa o limite externo apenas como segurança;
	# a captura ou as faces inclinadas decidem o resultado físico.
	if direction.x > 0.0001:
		distance = minf(distance, (TABLE_SIZE.x - BALL_RADIUS - origin.x) / direction.x)
	elif direction.x < -0.0001:
		distance = minf(distance, (BALL_RADIUS - origin.x) / direction.x)
	if direction.y > 0.0001:
		distance = minf(distance, (TABLE_SIZE.y - BALL_RADIUS - origin.y) / direction.y)
	elif direction.y < -0.0001:
		distance = minf(distance, (BALL_RADIUS - origin.y) / direction.y)
	return maxf(distance, 0.0)

func _setup_equipped_cue_sprite() -> void:
	if _cue_sprite != null:
		return
	var atlas := AtlasTexture.new()
	var source: Texture2D = CUE_ATLAS if cue_design_index < 35 else CUE_ATLAS_PRO_2
	var local_index := cue_design_index if cue_design_index < 35 else cue_design_index - 35
	var rows := 7 if cue_design_index < 35 else 6
	var cell := Vector2(source.get_width() / 5.0, source.get_height() / float(rows))
	var cell_origin := Vector2(local_index % 5, floori(float(local_index) / 5.0)) * cell
	atlas.atlas = source
	# Recorte e filter_clip impedem que as linhas divisórias do atlas vazem
	# para a mesa quando o taco é rotacionado e redimensionado.
	atlas.region = Rect2(cell_origin + Vector2(7, 7), cell - Vector2(14, 14))
	atlas.filter_clip = true
	_cue_sprite = Sprite2D.new()
	_cue_sprite.texture = atlas
	_cue_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; void fragment(){ vec4 c=texture(TEXTURE,UV); float hi=max(c.r,max(c.g,c.b)); float dark_alpha=smoothstep(0.010,0.045,hi); float navy_relation=min(c.b-c.r*1.18,c.b-c.g*1.02); float navy=smoothstep(0.002,0.035,navy_relation)*(1.0-smoothstep(0.19,0.27,hi)); float edge_alpha=dark_alpha*(1.0-navy); COLOR=vec4(c.rgb,c.a*edge_alpha); }"
	var cue_material := ShaderMaterial.new()
	cue_material.shader = shader
	_cue_sprite.material = cue_material
	_cue_sprite.visible = false
	add_child(_cue_sprite)

func _update_equipped_cue_sprite(tip: Vector2, end: Vector2, direction: Vector2) -> void:
	if _cue_sprite == null:
		_setup_equipped_cue_sprite()
	if _cue_sprite == null:
		return
	_cue_sprite.visible = true
	_cue_sprite.position = end.lerp(tip, 0.5)
	_cue_sprite.rotation = direction.angle()
	var texture_width := maxf(1.0, _cue_sprite.texture.get_width())
	var cue_scale := end.distance_to(tip) / texture_width
	_cue_sprite.scale = Vector2(cue_scale, cue_scale)

func _haptic(milliseconds: int) -> void:
	var setting := String(_setting(&"vibration", "reduced"))
	if setting == "off":
		return
	var duration := floori(float(milliseconds) / 2.0) if setting == "reduced" else milliseconds
	Input.vibrate_handheld(duration)

func _setting(key: StringName, fallback: Variant) -> Variant:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return fallback
	var service := tree.root.get_node_or_null("SaveService")
	if service != null and service.data is Dictionary and service.data.has("settings"):
		return service.data.settings.get(String(key), fallback)
	return fallback

func _play_audio(method: StringName, intensity: float = 1.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var service := tree.root.get_node_or_null("AudioService")
	if service != null and service.has_method(method):
		service.call(method, intensity)
