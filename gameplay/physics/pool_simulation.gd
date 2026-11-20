class_name PoolSimulation
extends Node2D

const TEN_BALL_RULES := preload("res://gameplay/rules/ten_ball_rules.gd")
const ODD_EVEN_RULES := preload("res://gameplay/rules/odd_even_rules.gd")
const COSMETIC_EFFECT_POOL := preload("res://gameplay/visual/cosmetic_effect_pool.gd")
const TABLE_GEOMETRY := preload("res://gameplay/physics/pool_table_geometry.gd")
const MOTION_KERNEL := preload("res://gameplay/physics/pool_motion_kernel.gd")
const RACK_VARIATION := preload("res://gameplay/physics/rack_layout_variation.gd")
const RACK_PREPARATION_ANIMATION := preload("res://gameplay/visual/rack_preparation_animation.gd")
const MISSION_MATCH_TRACKER := preload("res://gameplay/mission_match_tracker.gd")
const CHALLENGE_METRICS := preload("res://challenge/challenge_metrics.gd")
const LUCKY_BALL_GAME_MODE := preload("res://gameplay/modes/lucky_ball/lucky_ball_game_mode.gd")
const LUCKY_BALL_AI_ADAPTER := preload("res://gameplay/modes/lucky_ball/lucky_ball_ai_adapter.gd")
const LUCKY_BALL_RESPOT := preload("res://gameplay/modes/lucky_ball/lucky_ball_respot.gd")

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
signal ball_pocketed(ball_number: int, pocket_index: int)
signal ball_respotted(ball_number: int)
signal group_assigned(player: int, group_key: StringName)
signal ball_in_hand_changed(active: bool)
signal point_race_changed(scores: Array[int], current_player: int, scoring_player: int, shot_gain: int, shot_balls: Array[int], message: String)
signal lan_shot_requested(angle: float, power: float, spin: Vector2, cue_id: String)
signal lan_cue_placement_requested(position: Vector2, committed: bool)
signal network_cue_pose_requested(angle: float, power: float, spin: Vector2, phase: int, cosmetic_cue_id: String)
signal network_authoritative_shot_started(angle: float, power: float, spin: Vector2, cue_id: String)
signal network_state_ready(state: Dictionary)
signal network_resync_requested()
signal ai_preparation_state_changed(state: StringName)
signal turn_clock_changed(seconds_remaining: int, time_limit: int, player: int)
signal turn_clock_expired(player: int)
signal lucky_ball_roulette_started(candidates: Array[int], duration: float, final_ball: bool)
signal lucky_ball_roulette_step(ball_number: int)
signal lucky_ball_target_selected(ball_number: int)
signal lucky_ball_score_changed(scores: Array[int], scoring_player: int, points: int)
signal lucky_ball_state_changed(state: StringName)
signal lucky_ball_feedback(kind: StringName, ball_number: int, message: String)

class BallState extends RefCounted:
	var number: int
	var position: Vector2
	var previous_position: Vector2
	var velocity := Vector2.ZERO
	var spin := Vector2.ZERO
	var angular_velocity := Vector3.ZERO
	var orientation := Quaternion()
	var previous_orientation := Quaternion()
	var visual_rotation_angle := 0.0
	var previous_visual_rotation_angle := 0.0
	var visual_roll_axis_angle := 0.0
	var rolling_ratio := 1.0
	var motion_state: StringName = &"SLEEPING"
	var distance_travelled := 0.0
	var rotation := 0.0
	var pocketed := false

	func _init(ball_number: int, start: Vector2) -> void:
		number = ball_number
		position = start
		previous_position = start
		var paint_tilt := deg_to_rad(-24.0 + fposmod(float(ball_number * 17), 49.0))
		orientation = (Quaternion(Vector3.RIGHT, -PI * 0.5) * Quaternion(Vector3.BACK, paint_tilt)).normalized()
		previous_orientation = orientation

class StaticObstacle extends RefCounted:
	var obstacle_id: String
	var position: Vector2
	var radius: float

	func _init(value_id: String, start: Vector2, collision_radius: float) -> void:
		obstacle_id = value_id
		position = start
		radius = collision_radius

const TABLE_SIZE := TABLE_GEOMETRY.TABLE_SIZE
const BALL_RADIUS := TABLE_GEOMETRY.BALL_RADIUS
const RACK_ROW_STEP_X := 20.7846096908 # sqrt(3) * BALL_RADIUS: triângulo sem folgas.
const RACK_ROW_STEP_Y := BALL_RADIUS * 2.0
const TABLE_VISUAL_MARGIN := Vector2(68.0, 68.0)
const HEAD_STRING_X := TABLE_SIZE.x * 0.25
const OPENING_PLACEMENT_MAX_X := HEAD_STRING_X - 0.5
const POCKET_RADIUS := TABLE_GEOMETRY.POCKET_RADIUS
const CORNER_POCKET_RADIUS := TABLE_GEOMETRY.CORNER_POCKET_RADIUS
const CUSHION_DEPTH := TABLE_GEOMETRY.CUSHION_DEPTH
const CORNER_MOUTH_GAP := TABLE_GEOMETRY.CORNER_MOUTH_GAP
const MIDDLE_MOUTH_GAP := TABLE_GEOMETRY.MIDDLE_MOUTH_GAP
const CORNER_JAW_BEVEL := TABLE_GEOMETRY.CORNER_JAW_BEVEL
const MIDDLE_JAW_BEVEL := TABLE_GEOMETRY.MIDDLE_JAW_BEVEL
const JAW_FACE_THICKNESS := TABLE_GEOMETRY.JAW_FACE_THICKNESS
const BALL_IN_HAND_CLEARANCE := 2.0
const TABLE_CORNER_BLOCK_RADIUS := 32.0
const CORNER_POCKET_COLLAR_RADIUS := 27.5
const MIDDLE_POCKET_COLLAR_RADIUS := 29.0
const FIXED_STEP := 1.0 / 120.0
const LAG_RETURN_DECAY_MULTIPLIER := 2.4
const MAX_IMPACT_EFFECTS := 18
const AI_IDLE: StringName = &"AI_IDLE"
const AI_THINKING: StringName = &"AI_THINKING"
const AI_PREPARING: StringName = &"AI_PREPARING"
const AI_AIMING: StringName = &"AI_AIMING"
const AI_ADJUSTING: StringName = &"AI_ADJUSTING"
const AI_PULLING: StringName = &"AI_PULLING"
const AI_SHOOTING: StringName = &"AI_SHOOTING"
const AI_WAITING: StringName = &"AI_WAITING"
const TURN_TIME_MIN_SECONDS := 20
const TURN_TIME_MAX_SECONDS := 30
const NETWORK_SNAPSHOT_INTERVAL := 1.0 / 15.0
const NETWORK_CUE_PLACEMENT_PREVIEW_INTERVAL_MSEC := 50
const NETWORK_EXTRAPOLATION_LIMIT := 0.16
const NETWORK_POSITION_LEAD_SECONDS := 0.035
const NETWORK_POCKET_DRAWER_DELAY := 0.34
const COLORS: Array[Color] = [
	Color.WHITE, Color("#f7d047"), Color("#2b70d6"), Color("#dc3d44"), Color("#7f43c8"),
	Color("#f08a31"), Color("#2f9a66"), Color("#77352d"), Color("#161a25"), Color("#f7d047"),
	Color("#2b70d6"), Color("#dc3d44"), Color("#7f43c8"), Color("#f08a31"), Color("#2f9a66"), Color("#77352d")
]
const CUE_ATLAS := preload("res://assets/cues/cue_atlas_premium_redesign.png")
const CUE_ATLAS_PRO_2 := preload("res://assets/cues/cue_atlas_professional_2_redesign.png")
const BALL_IN_HAND_GLOVE_TEXTURE := preload("res://assets/ui/ball_in_hand_glove.png")
const BALL_IN_HAND_GLOVE_BALL_CENTER := Vector2(411.0, 792.0)
const BALL_IN_HAND_GLOVE_BALL_DIAMETER := 430.0
const BALL_SPRITE_ATLAS := preload("res://assets/balls/pool_ball_64f_atlas.png")
const BALL_SURFACE_ATLAS := preload("res://assets/balls/pool_ball_surface_atlas.png")
const BALL_SPHERE_SHADER := preload("res://gameplay/visual/ball_sphere_2d.gdshader")
const SHOT_COSMETIC_VISUAL_SIZE := 8.0
const BALL_COSMETIC_VISUAL_MIN_SIZE := 4.0
const BALL_COSMETIC_VISUAL_MAX_SIZE := 9.0
const POCKET_COSMETIC_VISUAL_SIZE := 10.0

# Faixas usadas pelo catálogo de tacos. Os valores exibidos permanecem os do
# conteúdo, mas a física os converte em capacidades claras e sem saturação.
const CUE_POWER_STAT_RANGE := Vector2(0.90, 1.20)
const CUE_AIM_STAT_RANGE := Vector2(0.92, 1.25)
const CUE_SPIN_STAT_RANGE := Vector2(0.82, 1.25)
const CUE_CONTROL_STAT_RANGE := Vector2(0.94, 1.24)

var balls: Array[BallState] = []
var challenge_obstacles: Array[StaticObstacle] = []
var profile: PhysicsProfile = PhysicsProfile.balanced()
var rules := EightBallRules.new()
var nine_rules := NineBallRules.new()
var ten_rules := TEN_BALL_RULES.new()
var odd_even_rules := ODD_EVEN_RULES.new()
var point_rules := PointRaceRules.new()
var lucky_ball_mode: LuckyBallGameMode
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
var turn_time_limit: int = TURN_TIME_MAX_SECONDS
var turn_time_remaining: float = 0.0
var turn_clock_player: int = 0
var mode_score: int = 0
var mode_shots_left: int = 0
var mode_combo: int = 0
var challenge_config: Dictionary = {}
var challenge_elapsed: float = 0.0
var challenge_scratches: int = 0
var challenge_max_combo: int = 0
var challenge_spin_used: bool = false
var challenge_bank_used: bool = false
var challenge_failure_reason := ""
var challenge_shot := ChallengeShotRules.new()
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
var cue_texture_path: String = ""
var cue_power_preview_width_ratio: float = 0.0
var cue_visual_cross_center_ratio: float = 0.0
var rival_cue_content_id: String = "cue_01"
var rival_cue_name: String = "Taco do rival"
var rival_cue_design_index: int = 1
var rival_cue_color := Color("#174f99")
var rival_cue_accent := Color("#78e8ff")
var ai_difficulty: StringName = &"normal"
var ai_personality: Variant = &"strategic"
var ai_quality: StringName = &"high"
var graphics_quality: StringName = &"auto"
var _resolved_graphics_quality: StringName = &"medium"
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
var cosmetic_loadout: Dictionary = {}
var cosmetic_effect_quality: StringName = &"off"
var cosmetic_cue_content_id: String = "cue_equipment"
var table_cosmetic_style: String = "original"
var cloth_cosmetic_style: String = "original"
var ball_cosmetic_visual: Dictionary = {}
var trajectory_cosmetic_visual: Dictionary = {}
var shot_cosmetic_visual: Dictionary = {}
var ball_effect_cosmetic_visual: Dictionary = {}
var pocket_cosmetic_visual: Dictionary = {}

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
var _power_control_area := Rect2()
var _ball_return_rect := Rect2()
var _table_origin := Vector2.ZERO
var _render_scale: float = 1.0
var _mode_finished: bool = false
var _required_ball_at_shot_start: int = -1
var _pocket_effects: Array[Dictionary] = []
var _ball_return_events: Array[Dictionary] = []
var _impact_effects: Array[Dictionary] = []
var _mouse_restore_position := Vector2.ZERO
var _pull_inverted: bool = false
var _pull_from_side_control: bool = false
var _power_control_pressed: bool = false
var _cue_sprite: Sprite2D
var _power_cue_sprite: Sprite2D
var _power_cue_hint_tween: Tween
var _power_cue_hint_origin := Vector2(INF, INF)
var _rival_cue_sprite: Sprite2D
var _remote_cue_sprite: Sprite2D
var _ball_sphere_sprites: Array[Sprite2D] = []
var _ball_sphere_last_orientations: Array[Quaternion] = []
var _ball_sphere_last_diameter: float = -1.0
var _ball_sphere_base_scale := Vector2.ONE
var _ball_sphere_preparation_was_active := false
var _rack_preparation = null
var _duel_rng := RandomNumberGenerator.new()
var _rack_rng := RandomNumberGenerator.new()
var _special_rival_active := false
var _special_rival_physical_shot := false
var _special_rival_final_turn := false
var _placing_touch: int = -1
var _ai_cue_visible: bool = false
var _ai_preparation_state: StringName = AI_IDLE
var _ai_cue_target_direction := Vector2.RIGHT
var _ai_cue_target_power: float = 0.0
var _ai_aim_preview_alpha: float = 0.0
var _ai_aim_preview_distance: float = 0.0
var _ai_ball_in_hand_visual_active: bool = false
var _ai_ball_in_hand_visual_start := Vector2.ZERO
var _ai_ball_in_hand_visual_target := Vector2.ZERO
var _ai_ball_in_hand_visual_progress: float = 0.0
var _ai_visual_sequence: int = 0
var _rack_shot_number: int = 0
var _rail_after_contact: bool = false
var _rail_balls: Dictionary = {}
var _mission_tracker := MISSION_MATCH_TRACKER.new()
var lan_mode: bool = false
var lan_authoritative: bool = false
var local_player: int = 0
var _network_sync_accumulator: float = 0.0
var _network_status: String = ""
var _network_result_emitted: bool = false
var _network_position_targets: Dictionary = {}
var _network_rotation_targets: Dictionary = {}
var _network_orientation_targets: Dictionary = {}
var _network_visual_rotation_targets: Dictionary = {}
var _network_visual_axis_targets: Dictionary = {}
var _network_snapshot_age: float = 0.0
var _network_pending_pocket_events: Array[Dictionary] = []
var _network_cue_pose_last_msec: int = 0
var _network_cue_placement_last_msec: int = 0
var _remote_cue_visible: bool = false
var _remote_cue_angle: float = 0.0
var _remote_cue_pull: float = 0.0
var _remote_cue_spin := Vector2.ZERO
var _remote_cosmetic_cue_visual: Dictionary = {}
var _last_emitted_cosmetic_cue_id: String = ""
var _cosmetic_effect_pool := COSMETIC_EFFECT_POOL.new(20)
var physics_debug_enabled: bool = false
var _ai_analysis_token: int = 0
var _ai_debug_visualizer: AIDebugVisualizer
var _ai_has_ball_in_hand: bool = false
var opening_player: int = 0
var _worker_lifecycle: Node
var _lag_active := false
var _lag_player := 0
var _lag_far_rails := 0
var _lag_invalid := false
var _lag_distances: Array[float] = [-1.0, -1.0]
var _lag_positions: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _lag_finished: Array[bool] = [false, false]
var _lag_winner: int = -1
var _lag_result_visible := false
var _skip_opening_reveal_once := false
var _opening_method := "SORTEIO"
var _opening_player_override: int = -1
var _starter_rng := RandomNumberGenerator.new()
var _opening_placement_active: bool = false
var _opening_draw_visible: bool = false
var _opening_draw_result_revealed: bool = false
var _opening_draw_phase: float = 0.0
var _network_opening_resync_accumulator: float = 0.0
var _match_started_msec: int = 0
var _cached_pockets: Array[Vector2] = [Vector2.ZERO, Vector2(500.0, 0.0), Vector2(1000.0, 0.0), Vector2(0.0, 500.0), Vector2(500.0, 500.0), Vector2(1000.0, 500.0)]
var _cached_cushion_segments: Array[PackedVector2Array] = []
var _audio_service: Node
var _last_mode_summary: String = "__invalid__"
var _mode_stats_accumulator: float = 0.0
var _turn_clock_active: bool = false
var _turn_clock_display_second: int = -1
var _turn_clock_revision: int = 0
var _turn_clock_rng := RandomNumberGenerator.new()

func _ready() -> void:
	_worker_lifecycle = get_node("/root/AIWorkerLifecycle")
	_setup_lucky_ball_mode()
	_rack_preparation = RACK_PREPARATION_ANIMATION.new()
	_rack_preparation.name = "RackPreparationAnimation"
	_rack_preparation.completed.connect(_on_rack_preparation_completed)
	_rack_preparation.balls_arrived.connect(_on_rack_preparation_balls_arrived)
	add_child(_rack_preparation)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	set_process(true)
	set_process_input(true)
	_starter_rng.randomize()
	_rack_rng.randomize()
	_audio_service = get_tree().root.get_node_or_null("AudioService")
	ai.configure_quality(ai_quality)
	ai.configure(ai_difficulty, ai_personality)
	if OS.is_debug_build():
		physics_debug_enabled = bool(ProjectSettings.get_setting("debug/physics_visualizer", false))
		_ai_debug_visualizer = AIDebugVisualizer.new()
		_ai_debug_visualizer.enabled = bool(ProjectSettings.get_setting("debug/ai_visualizer", false))
		add_child(_ai_debug_visualizer)
	_setup_equipped_cue_sprite()
	_setup_rival_cue_sprite()
	turn_changed.connect(_schedule_turn_clock)
	new_match()
	_refresh_layout()
	_setup_ball_sphere_sprites()
	_sync_ball_sphere_sprites(true)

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
	_setup_equipped_cue_sprite(true)
	legendary_trajectory = String(cue_data.get("rarity", "")) == "LENDÁRIO"
	ai_difficulty = region_data.difficulty

func _assign_cue_attributes(cue_data: Dictionary) -> void:
	cue_content_id = String(cue_data.get("id", "aurora"))
	cue_texture_path = String(cue_data.get("texture_path", ""))
	cue_power_preview_width_ratio = maxf(0.0, float(cue_data.get("power_preview_width_ratio", 0.0)))
	cue_visual_cross_center_ratio = float(cue_data.get("visual_cross_center_ratio", 0.0))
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

func _cue_shot_speed(normalized_power: float, boost_multiplier: float = 1.0, opening_break: bool = false) -> float:
	var effects := cue_attribute_effects()
	if _lag_active:
		effects = {"minimum_speed_multiplier":lerpf(1.12, 0.72, _cue_stat_quality(1.0, CUE_CONTROL_STAT_RANGE)), "maximum_speed_multiplier":lerpf(0.88, 1.08, _cue_stat_quality(1.0, CUE_POWER_STAT_RANGE))}
	var shaped_power := pow(clampf(normalized_power, 0.0, 1.0), profile.power_curve_exponent)
	var minimum_speed := profile.minimum_strike_speed * float(effects.minimum_speed_multiplier)
	var maximum_speed := profile.maximum_speed * float(effects.maximum_speed_multiplier) * boost_multiplier
	# O taco inicial continua menos potente nas tacadas normais, mas sua saída
	# máxima precisa alcançar a velocidade de competição. Isso evita uma falta
	# inevitável por equipamento sem transformar uma saída fraca em saída legal.
	if opening_break:
		maximum_speed = maxf(maximum_speed, profile.maximum_speed * boost_multiplier)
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
	_setup_lucky_ball_mode()
	game_mode = mode
	practice_mode = mode == &"practice"

func configure_challenge(value: Dictionary) -> void:
	challenge_config = value.duplicate(true)
	game_mode = &"challenge"
	practice_mode = false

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

func configure_graphics_quality(value: StringName) -> void:
	graphics_quality = value if value in [&"auto", &"low", &"medium", &"high"] else &"auto"
	_resolved_graphics_quality = (&"low" if OS.has_feature("android") else &"medium") if graphics_quality == &"auto" else graphics_quality
	queue_redraw()

func configure_rival(opponent_name: String, difficulty: StringName, personality_descriptor: Variant = &"strategic", rival_cue_data: Dictionary = {}) -> void:
	rival_name = opponent_name
	ai_personality = personality_descriptor
	_configure_rival_cue(rival_cue_data)
	ai.configure(difficulty, personality_descriptor)
	ai_difficulty = ai.profile.id
	var level: int = int({&"beginner":0, &"easy":1, &"normal":2, &"hard":3, &"professional":4, &"master":5}.get(ai_difficulty, 2))
	rival_skill = [0.34, 0.44, 0.56, 0.70, 0.84, 0.985][level]
	match game_mode:
		&"nine_ball", &"ten_ball", &"odd_even": rival_target = 1
		&"mode_61": rival_target = mode_61_winning_score
		&"time_attack": rival_target = 1500
		&"precision": rival_target = 4
		&"trick_shot": rival_target = 3
		&"arcade": rival_target = 1500
		&"lucky_ball": rival_target = 0
	_duel_rng.seed = hash("%s:%s" % [opponent_name, game_mode])

func _configure_rival_cue(cue_data: Dictionary) -> void:
	if cue_data.is_empty():
		# Chamadas de teste ou integrações antigas ainda recebem uma identidade
		# estável, independente do equipamento atual do jogador.
		rival_cue_design_index = 1 + posmod(hash(rival_name), 64)
		var hue := float(posmod(hash(rival_name + ":cue"), 360)) / 360.0
		rival_cue_color = Color.from_hsv(hue, 0.62, 0.72)
		rival_cue_accent = Color.from_hsv(fposmod(hue + 0.12, 1.0), 0.48, 1.0)
		rival_cue_content_id = "rival_%02d" % rival_cue_design_index
		rival_cue_name = "%s • taco pessoal" % rival_name
	else:
		rival_cue_content_id = String(cue_data.get("id", "cue_01"))
		rival_cue_name = String(cue_data.get("name", "Taco do rival"))
		rival_cue_design_index = clampi(int(cue_data.get("sprite_index", 1)), 0, 64)
		rival_cue_color = Color(String(cue_data.get("color", "#174f99")))
		rival_cue_accent = Color(String(cue_data.get("accent", "#78e8ff")))
	# O equipamento do NPC é visual. A dificuldade da IA continua sendo a única
	# fonte de precisão e força, evitando bônus escondidos de tacos raros.
	_setup_rival_cue_sprite(true)
	queue_redraw()

func new_match() -> void:
	_setup_lucky_ball_mode()
	if _rack_preparation != null:
		_rack_preparation.cancel()
	_ai_analysis_token += 1
	_turn_clock_revision += 1
	_stop_turn_clock(false)
	_turn_clock_rng.seed = hash("%s:%s:%d" % [rival_name, game_mode, Time.get_ticks_usec()])
	_lag_active = false
	_lag_result_visible = false
	_lag_winner = -1
	_lag_positions = [Vector2.ZERO, Vector2.ZERO]
	_lag_finished = [false, false]
	if not _skip_opening_reveal_once:
		_opening_method = "SORTEIO"
	_reset_ai_cue_visual()
	_reset_ai_ball_in_hand_visual()
	_last_mode_summary = "__invalid__"
	_mode_stats_accumulator = 0.0
	_ai_has_ball_in_hand = false
	_play_audio(&"stop_cue")
	balls.clear()
	challenge_obstacles.clear()
	for sprite: Sprite2D in _ball_sphere_sprites:
		sprite.visible = false
	rules.reset()
	nine_rules.reset()
	ten_rules.reset()
	odd_even_rules.reset()
	point_rules.target_score = mode_61_winning_score
	point_rules.continue_turn_after_pot = mode_61_continue_turn_after_pot
	point_rules.foul_point_penalty = mode_61_foul_point_penalty
	point_rules.show_remaining_points = mode_61_show_remaining_points
	point_rules.reset()
	lucky_ball_mode.reset(0)
	_match_started_msec = Time.get_ticks_msec()
	_rack_shot_number = 0
	_rail_after_contact = false
	_rail_balls.clear()
	_mission_tracker.reset()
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
	challenge_elapsed = 0.0
	challenge_scratches = 0
	challenge_max_combo = 0
	challenge_spin_used = false
	challenge_bank_used = false
	challenge_failure_reason = ""
	challenge_shot.configure(challenge_config)
	rival_score = 0
	rival_combo = 0
	rival_turns = 0
	_special_rival_active = false
	_special_rival_physical_shot = false
	_special_rival_final_turn = false
	_placing_touch = -1
	ball_in_hand = false
	_powerup_trajectory_shots = 0
	_powerup_control_shots = 0
	_network_sync_accumulator = 0.0
	_network_result_emitted = false
	_network_position_targets.clear()
	_network_rotation_targets.clear()
	_network_orientation_targets.clear()
	_network_visual_rotation_targets.clear()
	_network_visual_axis_targets.clear()
	_network_snapshot_age = 0.0
	_network_pending_pocket_events.clear()
	_pocket_effects.clear()
	_ball_return_events.clear()
	_network_cue_pose_last_msec = 0
	_network_cue_placement_last_msec = 0
	_remote_cue_visible = false
	_remote_cue_angle = 0.0
	_remote_cue_pull = 0.0
	_remote_cue_spin = Vector2.ZERO
	_opening_placement_active = true
	_opening_draw_visible = false
	_opening_draw_result_revealed = false
	_opening_draw_phase = 0.0
	ball_in_hand_changed.emit(false)
	mode_time_remaining = float(challenge_config.get("time_limit", 0)) if game_mode == &"challenge" else (75.0 if game_mode == &"time_attack" else 0.0)
	mode_shots_left = int(challenge_config.get("shot_limit", 0)) if game_mode == &"challenge" else {&"precision": 6, &"trick_shot": 3, &"arcade": 12}.get(game_mode, 0)
	# A saída começa com bola na mão atrás da linha de cabeça.
	if game_mode == &"challenge":
		_rack_challenge()
	else:
		balls.append(BallState.new(0, Vector2(230, 250)))
	if game_mode == &"challenge":
		opening_player = 0
		rules.current_player = 0
		_opening_placement_active = false
		controls_locked = false
		_network_status = String(challenge_config.get("objective", "Conclua o desafio."))
		status_changed.emit(_network_status)
		turn_changed.emit(0, &"group_open")
		_emit_mode_stats()
		queue_redraw()
		return
	elif game_mode == &"nine_ball":
		_rack_nine_ball()
	elif game_mode == &"ten_ball":
		_rack_ten_ball()
	elif game_mode == &"precision":
		_rack_positions([1, 2, 3, 4, 5, 6], [Vector2(790, 70), Vector2(790, 430), Vector2(520, 70), Vector2(520, 430), Vector2(845, 250), Vector2(610, 250)])
	elif game_mode == &"trick_shot":
		_rack_positions([3, 7, 11], [Vector2(865, 75), Vector2(505, 250), Vector2(865, 425)])
		challenge_shot.configure({"target_numbers":[3, 7, 11], "modifiers":[]})
	elif game_mode == &"lucky_ball":
		_rack_lucky_ball()
	else:
		_rack_standard()
	rules.reference_break_rules = not lan_mode
	if is_inside_tree() and not lan_mode and not practice_mode and _opening_player_override < 0 and _uses_physical_opening():
		_begin_lag()
		return
	_start_rack_preparation_if_enabled()
	opening_player = _draw_opening_player()
	rules.current_player = opening_player
	nine_rules.current_player = opening_player
	ten_rules.current_player = opening_player
	odd_even_rules.current_player = opening_player
	point_rules.current_player = opening_player
	lucky_ball_mode.reset(opening_player)
	controls_locked = true
	_network_status = ("DISPUTA DE SAÍDA • RESULTADO" if _opening_method == "DISPUTA" else "SORTEANDO QUEM COMEÇA…")
	status_changed.emit(_network_status)
	turn_changed.emit(opening_player, rules.group_label(opening_player))
	if is_inside_tree() and practice_mode:
		_opening_method = "TREINO"
		_opening_draw_visible = false
		_activate_opening_turn(_ai_analysis_token)
	elif is_inside_tree() and _skip_opening_reveal_once:
		_skip_opening_reveal_once = false
		_opening_draw_visible = false
		_activate_opening_turn(_ai_analysis_token)
	elif is_inside_tree():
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

func _begin_lag() -> void:
	_lag_active = true
	_lag_player = 0
	_lag_distances = [-1.0, -1.0]
	_lag_positions = [Vector2.ZERO, Vector2.ZERO]
	_lag_finished = [false, false]
	_lag_winner = -1
	_lag_result_visible = false
	_opening_method = "DISPUTA"
	_setup_lag_ball()

func _uses_physical_opening() -> bool:
	return game_mode in [
		&"eight_ball", &"nine_ball", &"ten_ball", &"odd_even", &"mode_61",
		&"time_attack", &"precision", &"trick_shot", &"arcade", &"lucky_ball",
	]

func _setup_lag_ball() -> void:
	balls.clear()
	for sprite: Sprite2D in _ball_sphere_sprites:
		sprite.visible = false
	balls.append(BallState.new(0, Vector2(230.0, 165.0 if _lag_player == 0 else 335.0)))
	_lag_far_rails = 0
	_lag_invalid = false
	_pocketed_this_shot.clear()
	_opening_placement_active = false
	ball_in_hand = false
	controls_locked = _lag_player != 0
	rules.current_player = 0
	aim_angle = 0.0
	selected_spin = Vector2.ZERO
	shot_power = 0.55
	_network_status = "DISPUTA DE SAÍDA • toque uma vez a tabela direita e volte perto da esquerda, sem tocar outras tabelas."
	status_changed.emit(_network_status if _lag_player == 0 else "DISPUTA DE SAÍDA • vez de %s" % rival_name)
	motion_changed.emit(false)
	_start_turn_clock(_lag_player)
	queue_redraw()

func _finish_lag_shot() -> void:
	var cue := _ball_by_number(0)
	var valid := cue != null and not cue.pocketed and not _lag_invalid and _lag_far_rails == 1
	_lag_distances[_lag_player] = cue.position.x if valid else -1.0
	if cue != null:
		_lag_positions[_lag_player] = Vector2(
			clampf(cue.position.x, BALL_RADIUS, TABLE_SIZE.x - BALL_RADIUS),
			clampf(cue.position.y, BALL_RADIUS, TABLE_SIZE.y - BALL_RADIUS)
		)
	_lag_finished[_lag_player] = true
	controls_locked = true
	motion_changed.emit(false)
	if _lag_player == 0:
		_lag_player = 1
		_run_lag_rival.call_deferred(_ai_analysis_token)
		return
	var first_distance: float = _lag_distances[0]
	var second_distance: float = _lag_distances[1]
	if (first_distance < 0.0 and second_distance < 0.0) or (first_distance >= 0.0 and second_distance >= 0.0 and absf(first_distance - second_distance) <= 1.0):
		_lag_result_visible = true
		status_changed.emit("DISPUTA EMPATADA OU INVÁLIDA • tente novamente. Toque somente a tabela direita uma vez.")
		_restart_lag_after_result.call_deferred(_ai_analysis_token)
		queue_redraw()
		return
	var winner_player := 0 if first_distance >= 0.0 and (second_distance < 0.0 or first_distance < second_distance) else 1
	_lag_winner = winner_player
	_lag_result_visible = true
	opening_player = winner_player
	var result_name := "VOCÊ" if winner_player == 0 else rival_name.to_upper()
	status_changed.emit("DISPUTA DE SAÍDA • %s VENCEU E FARÁ A PRIMEIRA TACADA" % result_name)
	_show_lag_result_then_start.call_deferred(winner_player, _ai_analysis_token)
	queue_redraw()

func _restart_lag_after_result(expected_token: int) -> void:
	if not await _wait_lag_result(1.45, expected_token):
		return
	_lag_player = 0
	_lag_distances = [-1.0, -1.0]
	_lag_positions = [Vector2.ZERO, Vector2.ZERO]
	_lag_finished = [false, false]
	_lag_result_visible = false
	_setup_lag_ball()
	status_changed.emit("NOVA DISPUTA • toque somente a tabela direita e volte perto da esquerda.")

func _show_lag_result_then_start(winner_player: int, expected_token: int) -> void:
	if not await _wait_lag_result(2.0, expected_token):
		return
	_lag_active = false
	_lag_result_visible = false
	var previous_override := _opening_player_override
	_opening_player_override = winner_player
	_skip_opening_reveal_once = true
	new_match()
	_opening_player_override = previous_override

func _wait_lag_result(duration: float, expected_token: int) -> bool:
	var elapsed := 0.0
	while elapsed < duration:
		await get_tree().process_frame
		if not is_inside_tree() or expected_token != _ai_analysis_token or not _lag_active:
			return false
		if not paused:
			elapsed += minf(get_process_delta_time(), 0.05)
	return true

func _run_lag_rival(expected_token: int) -> void:
	await get_tree().create_timer(0.65).timeout
	if not is_inside_tree() or expected_token != _ai_analysis_token or not _lag_active:
		return
	while paused:
		await get_tree().process_frame
		if expected_token != _ai_analysis_token or not _lag_active:
			return
	_setup_lag_ball()
	# A single normal physical shot: no search or duplicate simulation on the main thread.
	_execute_shot(0.0, _starter_rng.randf_range(0.38, 0.46), Vector2.ZERO)

func _rerack_reference_break(reason: String) -> void:
	balls.clear()
	balls.append(BallState.new(0, Vector2(230, 250)))
	_rack_standard()
	_start_rack_preparation_if_enabled()
	_rack_shot_number = 0
	_opening_placement_active = true
	opening_player = rules.current_player
	_opening_method = "NOVA SAÍDA"
	for number: int in _pocketed_this_shot:
		if rules.current_player != local_player and number > 0:
			_total_player_pocketed = maxi(0, _total_player_pocketed - 1)
		ball_respotted.emit(number)
	_pocketed_this_shot.clear()
	_rail_balls.clear()
	_rail_after_contact = false
	_first_hit = -1
	motion_changed.emit(false)
	_activate_opening_turn(_ai_analysis_token)
	_network_status = reason + " O adversário faz a nova saída atrás da linha."
	status_changed.emit(_network_status)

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
	_network_status = ("DISPUTA DE SAÍDA • RESULTADO" if _opening_method == "DISPUTA" else "SORTEANDO QUEM COMEÇA…")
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
	_network_status = "%s • %s COMEÇA" % [_opening_method, _opening_starter_name()]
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
	_network_status = "%s • %s COMEÇA • posicione a branca atrás da linha" % [_opening_method, _opening_starter_name()]
	if lan_mode:
		_begin_ball_in_hand(false)
		controls_locked = not _is_local_turn()
	elif opening_player == 0:
		_begin_ball_in_hand(false)
		controls_locked = game_mode == &"lucky_ball"
	else:
		_ai_has_ball_in_hand = true
		controls_locked = true
		if is_inside_tree() and game_mode != &"lucky_ball":
			_begin_opening_ai_turn.call_deferred(expected_token)
	status_changed.emit(_network_status)
	turn_changed.emit(opening_player, rules.group_label(opening_player))
	ball_in_hand_changed.emit(ball_in_hand)
	_emit_network_state_now()
	queue_redraw()
	if game_mode == &"lucky_ball":
		_start_lucky_turn.call_deferred(opening_player)

func _can_use_ai_worker_thread() -> bool:
	# Em alguns drivers Android, a IA em Thread pode encerrar o processo ao
	# acessar Resources do GDScript. No Android ela roda no fluxo principal.
	return not OS.has_feature("android")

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
	while _rack_preparation_active():
		await get_tree().process_frame
		if not is_inside_tree() or expected_token != _ai_analysis_token:
			return
	if not is_inside_tree() or expected_token != _ai_analysis_token or opening_player != 1 or rules.is_finished or _mode_finished:
		return
	if _is_special_mode():
		_start_special_rival_turn(false)
	else:
		_start_ai_turn()

func _rack_standard() -> void:
	# 8 no centro; uma lisa e uma listrada nos dois cantos inferiores (WPA 4.2).
	var rack_numbers: Array[int] = RACK_VARIATION.standard_numbers(_rack_rng)
	_rack_triangle(rack_numbers, 5)

func _rack_nine_ball() -> void:
	var rack_numbers: Array[int] = RACK_VARIATION.nine_ball_numbers(_rack_rng)
	var row_sizes: Array[int] = [1, 2, 3, 2, 1]
	var positions: Array[Vector2] = []
	for row in range(row_sizes.size()):
		var row_size := row_sizes[row]
		for column in range(row_size):
			var x := 675.0 + row * RACK_ROW_STEP_X
			var y := TABLE_SIZE.y * 0.5 + (column - (row_size - 1) * 0.5) * RACK_ROW_STEP_Y
			positions.append(Vector2(x, y))
	_rack_positions(rack_numbers, RACK_VARIATION.tight_positions(positions, _rack_rng))

func _rack_ten_ball() -> void:
	# Triângulo WPA: bola 1 no ápice e bola 10 no centro.
	var rack_numbers: Array[int] = RACK_VARIATION.ten_ball_numbers(_rack_rng)
	_rack_triangle(rack_numbers, 4)

func _rack_triangle(numbers: Array[int], row_count: int) -> void:
	var positions: Array[Vector2] = []
	for row in range(row_count):
		for column in range(row + 1):
			var x := 675.0 + row * RACK_ROW_STEP_X
			var y := TABLE_SIZE.y * 0.5 + (column - row * 0.5) * RACK_ROW_STEP_Y
			positions.append(Vector2(x, y))
	_rack_positions(numbers, RACK_VARIATION.tight_positions(positions, _rack_rng))

func _rack_positions(numbers: Array, positions: Array) -> void:
	for index in range(mini(numbers.size(), positions.size())):
		balls.append(BallState.new(int(numbers[index]), positions[index]))

func _rack_lucky_ball() -> void:
	# Mesa aberta: todo alvo sorteado precisa ter uma rota plausível já no primeiro
	# turno; um triângulo fechado tornaria a maioria dos sorteios inalcançável.
	var numbers: Array[int] = RACK_VARIATION.lucky_ball_numbers(_rack_rng)
	var positions: Array[Vector2] = [
		Vector2(470, 86), Vector2(620, 82), Vector2(790, 92), Vector2(905, 145),
		Vector2(520, 182), Vector2(690, 176), Vector2(835, 220),
		Vector2(560, 278), Vector2(725, 270), Vector2(900, 300),
		Vector2(465, 395), Vector2(630, 414), Vector2(790, 402), Vector2(910, 420),
		Vector2(650, 330),
	]
	_rack_positions(numbers, RACK_VARIATION.lucky_positions(positions, _rack_rng, TABLE_SIZE, BALL_RADIUS))

func set_rack_variation_seed(seed_value: int) -> void:
	_rack_rng.seed = seed_value

func _start_rack_preparation_if_enabled() -> void:
	if _rack_preparation == null or not bool(_setting(&"rack_preparation_animation", true)):
		return
	if game_mode not in [&"practice", &"eight_ball", &"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"arcade"]:
		return
	var entries: Array[Dictionary] = []
	for ball: BallState in balls:
		if ball.number > 0 and not ball.pocketed:
			entries.append({"number":ball.number, "position":ball.position, "orientation":ball.orientation})
	var shape := &"diamond" if game_mode == &"nine_ball" else &"triangle"
	_rack_preparation.play(entries, shape, _pocket_positions(), BALL_RADIUS)

func _on_rack_preparation_balls_arrived() -> void:
	_play_audio(&"play_ball_collision", 0.12)

func _on_rack_preparation_completed() -> void:
	_sync_ball_sphere_sprites(true)
	queue_redraw()
	_schedule_turn_clock(_get_current_player(), _turn_group_label(_get_current_player()))

func _refresh_layout() -> void:
	var viewport_size := get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	var play_area := _play_area if _play_area.size.x > 1.0 and _play_area.size.y > 1.0 else Rect2(Vector2(20, 75), Vector2(viewport_size.x - 40.0, viewport_size.y - 155.0))
	# Reserva bordas e caçapas sem alterar o espaço lógico da mesa.
	# A moldura precisa de folga, mas 80 px de cada eixo diminuía demais a mesa
	# em celulares paisagem. 68 preserva caçapas/cantos e amplia tudo de forma
	# uniforme, inclusive bolas e áreas de contato visual.
	var visual_margin := TABLE_VISUAL_MARGIN
	_render_scale = minf(play_area.size.x / (TABLE_SIZE.x + visual_margin.x), play_area.size.y / (TABLE_SIZE.y + visual_margin.y))
	_render_scale = maxf(_render_scale, 0.05)
	var visual_size := (TABLE_SIZE + visual_margin) * _render_scale
	var visual_origin := play_area.position + (play_area.size - visual_size) * 0.5
	_table_origin = visual_origin + visual_margin * 0.5 * _render_scale
	if _rack_preparation != null:
		_rack_preparation.configure_layout(_table_origin, _render_scale, table_accent)
	if _ai_debug_visualizer != null:
		_ai_debug_visualizer.position = _table_origin
		_ai_debug_visualizer.scale = Vector2.ONE * _render_scale
	queue_redraw()

func set_play_area(area: Rect2) -> void:
	if _play_area.is_equal_approx(area):
		return
	_play_area = area
	_refresh_layout()

func set_power_control_area(area: Rect2) -> void:
	if _power_control_area.is_equal_approx(area):
		return
	_power_control_area = area
	queue_redraw()

func set_ball_return_geometry(area: Rect2) -> void:
	if _ball_return_rect.is_equal_approx(area):
		return
	_ball_return_rect = area
	queue_redraw()

func adjust_aim(delta_radians: float) -> void:
	if controls_locked or paused or ball_in_hand or _rack_preparation_active() or not _is_local_turn() or rules.is_finished or _mode_finished:
		return
	aim_angle = wrapf(aim_angle + delta_radians, -PI, PI)
	_emit_network_cue_pose(PoolStateCodec.CuePhase.AIM)
	queue_redraw()

func _rack_challenge() -> void:
	var layout: Dictionary = challenge_config.get("layout", {})
	var cue_value: Array = layout.get("cue", [230.0, 250.0])
	balls.append(BallState.new(0, Vector2(float(cue_value[0]), float(cue_value[1]))))
	for ball_value: Variant in layout.get("balls", []):
		if not ball_value is Dictionary:
			continue
		var ball: Dictionary = ball_value
		var position_value: Array = ball.get("position", [650.0, 250.0])
		balls.append(BallState.new(int(ball.get("number", 1)), Vector2(float(position_value[0]), float(position_value[1]))))
	for obstacle_value: Variant in layout.get("obstacles", []):
		if not obstacle_value is Dictionary:
			continue
		var obstacle: Dictionary = obstacle_value
		var obstacle_position: Array = obstacle.get("position", [500.0, 250.0])
		challenge_obstacles.append(StaticObstacle.new(
			String(obstacle.get("id", "bumper_%d" % (challenge_obstacles.size() + 1))),
			Vector2(float(obstacle_position[0]), float(obstacle_position[1])),
			clampf(float(obstacle.get("radius", 18.0)), 16.0, 26.0)
		))

func configure_cosmetics(loadout: Dictionary, effect_quality: StringName) -> void:
	# Esta camada só copia parâmetros de apresentação. Massa, raio, atrito,
	# precisão e multiplicadores do equipamento permanecem intocados.
	cosmetic_loadout = loadout.duplicate(true)
	cosmetic_effect_quality = effect_quality if effect_quality in [&"off", &"low", &"medium", &"high", &"ultra"] else &"low"
	var ids: Dictionary = loadout.get("ids", {})
	cosmetic_cue_content_id = String(ids.get("cue", "cue_equipment"))
	var cue_item: Dictionary = loadout.get("cue", {})
	var cue_visual: Dictionary = cue_item.get("visual", {})
	if bool(cue_visual.get("use_equipment", false)):
		# Os tacos atuais já são a coleção visual oficial; não há uma skin
		# paralela. O ID enviado na pose é o mesmo ID do taco selecionado.
		cosmetic_cue_content_id = cue_content_id
	else:
		cue_design_index = clampi(int(cue_visual.get("cue_index", cue_design_index)), 0, 64)
		cue_color = Color(String(cue_visual.get("color", cue_color.to_html())))
		cue_accent = Color(String(cue_visual.get("accent", cue_accent.to_html())))
		_setup_equipped_cue_sprite(true)
	var table_visual: Dictionary = Dictionary(loadout.get("table", {})).get("visual", {})
	table_cosmetic_style = String(table_visual.get("style", "original"))
	if not bool(table_visual.get("use_region", false)):
		rail_color = Color(String(table_visual.get("rail", rail_color.to_html())))
		table_accent = Color(String(table_visual.get("accent", table_accent.to_html())))
	var cloth_visual: Dictionary = Dictionary(loadout.get("cloth", {})).get("visual", {})
	cloth_cosmetic_style = String(cloth_visual.get("style", "original"))
	if not bool(cloth_visual.get("use_region", false)):
		felt_color = Color(String(cloth_visual.get("felt", felt_color.to_html())))
	ball_cosmetic_visual = Dictionary(Dictionary(loadout.get("balls", {})).get("visual", {})).duplicate(true)
	trajectory_cosmetic_visual = Dictionary(Dictionary(loadout.get("trajectory", {})).get("visual", {})).duplicate(true)
	shot_cosmetic_visual = Dictionary(Dictionary(loadout.get("shot_effect", {})).get("visual", {})).duplicate(true)
	ball_effect_cosmetic_visual = Dictionary(Dictionary(loadout.get("ball_effect", {})).get("visual", {})).duplicate(true)
	pocket_cosmetic_visual = Dictionary(Dictionary(loadout.get("pocket_effect", {})).get("visual", {})).duplicate(true)
	_apply_ball_cosmetic_materials()
	queue_redraw()

func set_power(value: float) -> void:
	shot_power = clampf(value, 0.08, 1.0)
	_emit_network_cue_pose(PoolStateCodec.CuePhase.POWER)
	queue_redraw()

func set_spin(value: Vector2) -> void:
	selected_spin = value.limit_length(1.0)
	_emit_network_cue_pose(PoolStateCodec.CuePhase.AIM, true)
	queue_redraw()

func activate_powerup(powerup_id: String) -> bool:
	if game_mode == &"challenge" or _lag_active:
		return false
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
	if controls_locked or paused or ball_in_hand or _rack_preparation_active() or not _is_local_turn() or rules.is_finished or _mode_finished:
		return false
	# A disputa de saída usa apenas a branca e acontece antes de existir um alvo.
	# A validação da roleta só pode bloquear tacadas da partida propriamente dita.
	if game_mode == &"lucky_ball" and not _lag_active and not lucky_ball_mode.can_shoot():
		return false
	if lan_mode and not lan_authoritative:
		controls_locked = true
		lan_shot_requested.emit(aim_angle, shot_power, selected_spin, cue_content_id)
		status_changed.emit("Tacada enviada ao anfitrião…")
		return true
	return _execute_shot(aim_angle, shot_power, selected_spin)

func perform_remote_shot(angle: float, power: float, spin: Vector2, remote_cue_data: Dictionary = {}) -> bool:
	if not lan_mode or not lan_authoritative or _get_current_player() != 1 or _shot_active or paused or ball_in_hand or rules.is_finished:
		return false
	var local_cue_attributes := {
		"id": cue_content_id,
		"texture_path": cue_texture_path,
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

func perform_remote_cue_pose(angle: float, power: float, spin: Vector2, phase: int, remote_cosmetic_cue_id: String = "") -> void:
	if not lan_mode or _shot_active or _is_local_turn():
		return
	if not is_finite(angle) or not is_finite(power) or not is_finite(spin.x) or not is_finite(spin.y):
		return
	_remote_cue_angle = wrapf(angle, -PI, PI)
	_remote_cue_pull = clampf(power, 0.0, 1.0) if phase == PoolStateCodec.CuePhase.POWER else 0.0
	_remote_cue_spin = spin.limit_length(1.0)
	if not remote_cosmetic_cue_id.is_empty():
		var remote_item := CosmeticData.item(remote_cosmetic_cue_id)
		if String(remote_item.get("category", "")) == "cue":
			_remote_cosmetic_cue_visual = Dictionary(remote_item.get("visual", {})).duplicate(true)
		else:
			var existing_cue := GameContent.cue(remote_cosmetic_cue_id)
			if String(existing_cue.id) == remote_cosmetic_cue_id:
				var remote_texture_path := String(existing_cue.get("texture_path", ""))
				_remote_cosmetic_cue_visual = {
					"cue_index":int(existing_cue.sprite_index),
					"texture_path":remote_texture_path,
					"color":String(existing_cue.color),
					"accent":String(existing_cue.accent),
				}
				_setup_remote_cue_sprite(int(existing_cue.sprite_index), remote_texture_path)
	_remote_cue_visible = phase != PoolStateCodec.CuePhase.END and phase != PoolStateCodec.CuePhase.STRIKE
	queue_redraw()

func perform_authoritative_shot_event(_angle: float, power: float, _spin: Vector2, _cue_id: String) -> void:
	if not lan_mode or lan_authoritative:
		return
	_remote_cue_visible = false
	if _pointer_control_active():
		_reset_pointer_control_state()
	controls_locked = true
	_play_audio(&"play_cue", clampf(power, 0.0, 1.0))
	queue_redraw()

func _emit_network_cue_pose(phase: int, force: bool = false) -> void:
	if not lan_mode or controls_locked or paused or ball_in_hand or not _is_local_turn() or _shot_active:
		return
	var now := Time.get_ticks_msec()
	if not force and now - _network_cue_pose_last_msec < 80:
		return
	_network_cue_pose_last_msec = now
	var visual_power := 0.0
	if phase == PoolStateCodec.CuePhase.POWER:
		visual_power = cue_pull if _pull_touch != -1 else shot_power
	elif phase == PoolStateCodec.CuePhase.STRIKE:
		visual_power = shot_power
	var cosmetic_id := cosmetic_cue_content_id if phase == PoolStateCodec.CuePhase.PREPARE or cosmetic_cue_content_id != _last_emitted_cosmetic_cue_id else ""
	if not cosmetic_id.is_empty():
		_last_emitted_cosmetic_cue_id = cosmetic_id
	network_cue_pose_requested.emit(aim_angle, visual_power, selected_spin, phase, cosmetic_id)

func _execute_shot(angle: float, power: float, spin: Vector2) -> bool:
	if not is_finite(angle) or not is_finite(power) or not is_finite(spin.x) or not is_finite(spin.y):
		return false
	aim_angle = angle
	shot_power = clampf(power, 0.08, 1.0)
	selected_spin = spin.limit_length(1.0)
	_mission_tracker.begin_shot(shot_power, selected_spin)
	var cue := _ball_by_number(0)
	if cue == null or cue.pocketed:
		return false
	if game_mode == &"lucky_ball" and not _lag_active and not lucky_ball_mode.mark_shot_started():
		return false
	_remote_cue_visible = false
	if lan_mode:
		if lan_authoritative:
			network_authoritative_shot_started.emit(aim_angle, shot_power, selected_spin, cue_content_id)
		else:
			_emit_network_cue_pose(PoolStateCodec.CuePhase.STRIKE, true)
	_opening_placement_active = false
	controls_locked = true
	_stop_turn_clock()
	_shot_active = true
	_first_hit = -1
	_pocketed_this_shot.clear()
	_rail_after_contact = false
	_rail_balls.clear()
	_required_ball_at_shot_start = _lowest_active_object_ball()
	_still_time = 0.0
	var boosted := _powerup_control_shots > 0
	var boost_multiplier: float = 1.10 if boosted else 1.0
	var strike_spin := Vector2.ZERO if _lag_active else _cue_strike_spin(selected_spin, boosted)
	if game_mode in [&"challenge", &"trick_shot"]:
		var active_targets: Array[int] = []
		for target_value: Variant in challenge_shot.targets:
			var target_ball := _ball_by_number(int(target_value))
			if target_ball != null and not target_ball.pocketed:
				active_targets.append(int(target_value))
		challenge_shot.begin(active_targets, strike_spin)
	var opening_break := not _lag_active and _rack_shot_number == 0 and game_mode in [&"eight_ball", &"nine_ball", &"ten_ball", &"odd_even", &"mode_61"]
	_spawn_cosmetic_effect(shot_cosmetic_visual, cue.position, Vector2.RIGHT.rotated(aim_angle), 0.34, SHOT_COSMETIC_VISUAL_SIZE)
	_prepare_ball_shot(cue, Vector2.RIGHT.rotated(aim_angle), _cue_shot_speed(shot_power, boost_multiplier, opening_break), strike_spin)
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
		return
	if _opening_draw_visible:
		_opening_draw_phase += delta
		if lan_mode and not lan_authoritative and _opening_draw_phase >= 2.8:
			_network_opening_resync_accumulator += delta
			if _network_opening_resync_accumulator >= 1.0:
				_network_opening_resync_accumulator = 0.0
				network_resync_requested.emit()
	else:
		_network_opening_resync_accumulator = 0.0
	_process_turn_clock(delta)
	if lan_mode and not lan_authoritative:
		var has_network_motion := not _network_position_targets.is_empty()
		if has_network_motion:
			_network_snapshot_age += delta
			var interpolation_alpha := 1.0 - exp(-delta * 20.0)
			for ball in balls:
				if not _network_position_targets.has(ball.number) or ball.pocketed or (ball.number == 0 and ball_in_hand and _placing_touch != -1):
					continue
				var position_target := Vector2(_network_position_targets[ball.number])
				if _network_snapshot_age <= NETWORK_EXTRAPOLATION_LIMIT:
					position_target += ball.velocity * delta
					_network_position_targets[ball.number] = position_target
				ball.position = ball.position.lerp(position_target, interpolation_alpha)
				ball.rotation = lerp_angle(ball.rotation, float(_network_rotation_targets.get(ball.number, ball.rotation)), interpolation_alpha)
				if _network_orientation_targets.has(ball.number):
					ball.orientation = ball.orientation.slerp(Quaternion(_network_orientation_targets[ball.number]), interpolation_alpha).normalized()
					ball.previous_orientation = ball.orientation
				if _network_visual_rotation_targets.has(ball.number):
					ball.visual_rotation_angle = lerp_angle(ball.visual_rotation_angle, float(_network_visual_rotation_targets[ball.number]), interpolation_alpha)
					ball.previous_visual_rotation_angle = ball.visual_rotation_angle
				if _network_visual_axis_targets.has(ball.number):
					ball.visual_roll_axis_angle = lerp_angle(ball.visual_roll_axis_angle, float(_network_visual_axis_targets[ball.number]), interpolation_alpha)
		var has_visual_activity := (
			has_network_motion
			or not _impact_effects.is_empty()
			or not _pocket_effects.is_empty()
			or not _network_pending_pocket_events.is_empty()
			or not _ball_return_events.is_empty()
			or _cosmetic_effect_pool.has_active()
			or _opening_draw_visible
			or _rack_preparation_active()
		)
		if has_visual_activity:
			_update_visual_effects(delta)
			_sync_ball_sphere_sprites()
			queue_redraw()
		return
	if game_mode == &"challenge" and not _mode_finished:
		challenge_elapsed += delta
		if float(challenge_config.get("time_limit", 0)) > 0.0:
			mode_time_remaining = maxf(0.0, mode_time_remaining - delta)
			_mode_stats_accumulator += delta
			if _mode_stats_accumulator >= 0.1:
				_mode_stats_accumulator = 0.0
				_emit_mode_stats()
			if mode_time_remaining <= 0.0:
				challenge_failure_reason = "O tempo acabou."
				_finish_special_mode(false)
				return
	elif game_mode == &"time_attack" and not _mode_finished and not _special_rival_active:
		mode_time_remaining = maxf(0.0, mode_time_remaining - delta)
		_mode_stats_accumulator += delta
		if _mode_stats_accumulator >= 0.1:
			_mode_stats_accumulator = 0.0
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
	_update_visual_effects(delta)
	_sync_ball_sphere_sprites()
	# O estado parado já é enviado por eventos de tacada, turno e bola na mão.
	# Manter 15 Hz só durante a física evita rádio, CPU e tráfego do EOS sendo
	# usados enquanto os jogadores estão apenas mirando.
	if lan_mode and lan_authoritative and _shot_active:
		_network_sync_accumulator += delta
		if _network_sync_accumulator >= NETWORK_SNAPSHOT_INTERVAL:
			_network_sync_accumulator = 0.0
			network_state_ready.emit(get_network_state())
	# Redesenhar a mesa inteira a cada frame parado custa bateria e causa
	# pequenos engasgos em aparelhos Android de entrada. A mira estática já é
	# redesenhada pelos eventos de toque; aqui só mantemos frames contínuos para
	# movimento e efeitos que realmente animam.
	# A troca de bola-na-mão para mira pode ocorrer entre dois redraws. Força um
	# frame apenas enquanto o taco ainda não foi apresentado, sem voltar a
	# renderizar a mesa inteira continuamente quando ela está parada.
	var needs_initial_aim_draw := not controls_locked and _is_local_turn() and not ball_in_hand and (_cue_sprite == null or not _cue_sprite.visible)
	if _shot_active or not _impact_effects.is_empty() or not _pocket_effects.is_empty() or _cosmetic_effect_pool.has_active() or _opening_draw_visible or _lag_result_visible or _rack_preparation_active() or ball_in_hand or _ai_cue_visible or needs_initial_aim_draw:
		queue_redraw()

func _turn_clock_supported() -> bool:
	return not practice_mode and game_mode != &"challenge"

func get_turn_clock_snapshot() -> Dictionary:
	return {
		"active": _turn_clock_active,
		"seconds": ceili(turn_time_remaining) if _turn_clock_active else -1,
		"limit": turn_time_limit,
		"player": turn_clock_player,
	}

func _schedule_turn_clock(player: int, _group_key: StringName) -> void:
	_turn_clock_revision += 1
	_arm_scheduled_turn_clock.call_deferred(player, _turn_clock_revision)

func _arm_scheduled_turn_clock(player: int, revision: int) -> void:
	if revision != _turn_clock_revision:
		return
	# No online, somente o anfitrião avança e encerra o relógio. O convidado
	# reproduz os segundos presentes no snapshot autoritativo.
	if lan_mode and not lan_authoritative:
		return
	if not _turn_clock_supported() or _shot_active or _opening_draw_visible or _lag_active or _rack_preparation_active() or _mode_finished or (game_mode == &"lucky_ball" and not lucky_ball_mode.can_shoot()):
		_stop_turn_clock()
		return
	_start_turn_clock(player)

func _start_turn_clock(player: int, forced_limit: int = 0) -> void:
	if lan_mode and not lan_authoritative:
		return
	if not _turn_clock_supported():
		_stop_turn_clock()
		return
	turn_clock_player = clampi(player, 0, 1)
	turn_time_limit = clampi(forced_limit, TURN_TIME_MIN_SECONDS, TURN_TIME_MAX_SECONDS) if forced_limit > 0 else _turn_clock_rng.randi_range(TURN_TIME_MIN_SECONDS, TURN_TIME_MAX_SECONDS)
	turn_time_remaining = float(turn_time_limit)
	_turn_clock_active = true
	_turn_clock_display_second = turn_time_limit
	turn_clock_changed.emit(_turn_clock_display_second, turn_time_limit, turn_clock_player)
	_emit_network_state_now()

func _stop_turn_clock(emit_update: bool = true) -> void:
	var was_active := _turn_clock_active
	_turn_clock_active = false
	turn_time_remaining = 0.0
	_turn_clock_display_second = -1
	if emit_update and was_active:
		turn_clock_changed.emit(-1, turn_time_limit, turn_clock_player)
	if was_active and emit_update:
		_emit_network_state_now()

func _process_turn_clock(delta: float) -> void:
	if lan_mode and not lan_authoritative:
		return
	if not _turn_clock_active or paused or _shot_active or _opening_draw_visible or _lag_result_visible or _mode_finished:
		return
	if _active_rules_finished():
		_stop_turn_clock()
		return
	turn_time_remaining = maxf(0.0, turn_time_remaining - delta)
	var displayed_second := ceili(turn_time_remaining)
	if displayed_second != _turn_clock_display_second:
		_turn_clock_display_second = displayed_second
		turn_clock_changed.emit(displayed_second, turn_time_limit, turn_clock_player)
		_emit_network_state_now()
	if turn_time_remaining <= 0.0:
		_expire_turn_clock()

func _active_rules_finished() -> bool:
	match game_mode:
		&"nine_ball": return nine_rules.is_finished
		&"ten_ball": return ten_rules.is_finished
		&"odd_even": return odd_even_rules.is_finished
		&"mode_61": return point_rules.is_finished
		&"lucky_ball": return lucky_ball_mode.is_finished
	return rules.is_finished

func _expire_turn_clock() -> void:
	var expired_player := turn_clock_player
	_stop_turn_clock(false)
	_turn_clock_revision += 1
	turn_clock_changed.emit(0, turn_time_limit, expired_player)
	turn_clock_expired.emit(expired_player)
	_ai_analysis_token += 1
	_reset_ai_cue_visual()
	_reset_ai_ball_in_hand_visual()
	_ai_has_ball_in_hand = false
	if ball_in_hand:
		_set_ball_in_hand(false)
	if _lag_active:
		_lag_invalid = true
		status_changed.emit("TEMPO ESGOTADO NA DISPUTA DE SAÍDA")
		_finish_lag_shot()
		return
	if game_mode == &"lucky_ball":
		var lucky_next_player := lucky_ball_mode.expire_turn(expired_player)
		_special_rival_active = false
		_special_rival_physical_shot = false
		motion_changed.emit(false)
		status_changed.emit("TEMPO ESGOTADO • NOVO SORTEIO")
		_start_lucky_turn.call_deferred(lucky_next_player)
		return
	var next_player := 1 - expired_player
	_set_current_player_after_timeout(next_player)
	_special_rival_active = false
	_special_rival_physical_shot = false
	motion_changed.emit(false)
	if lan_mode:
		controls_locked = next_player != local_player
		_network_status = "TEMPO ESGOTADO • SUA VEZ" if next_player == local_player else "TEMPO ESGOTADO • VEZ DO ADVERSÁRIO"
		turn_changed.emit(next_player, _turn_group_label(next_player))
		status_changed.emit(_network_status)
		_emit_mode_stats()
		_emit_network_state_now()
		queue_redraw()
		return
	if next_player == 1:
		controls_locked = true
		status_changed.emit("TEMPO ESGOTADO • VEZ DE %s" % rival_name.to_upper())
		if _is_special_mode():
			_start_special_rival_turn(false)
		else:
			turn_changed.emit(1, rules.group_label(1))
			_start_ai_turn.call_deferred()
	else:
		controls_locked = false
		turn_changed.emit(0, _turn_group_label(0))
		status_changed.emit("TEMPO DO RIVAL ESGOTADO • SUA VEZ")
	_emit_mode_stats()
	queue_redraw()

func _set_current_player_after_timeout(player: int) -> void:
	match game_mode:
		&"nine_ball": nine_rules.current_player = player
		&"ten_ball": ten_rules.current_player = player
		&"odd_even": odd_even_rules.current_player = player
		&"mode_61": point_rules.current_player = player
		&"lucky_ball": lucky_ball_mode.current_player = player
		_: rules.current_player = player

func _turn_group_label(player: int) -> StringName:
	if game_mode == &"eight_ball":
		return rules.group_label(player)
	if game_mode == &"odd_even":
		return odd_even_rules.group_label(player)
	return &"group_open"

func _update_visual_effects(delta: float) -> void:
	# Processar primeiro os trajetos já ativos impede que um evento de rede
	# recém-enfileirado consuma todo o tempo no mesmo frame.
	for return_index in range(_ball_return_events.size() - 1, -1, -1):
		var return_event: Dictionary = _ball_return_events[return_index]
		return_event.time = float(return_event.time) + delta
		if float(return_event.time) >= float(return_event.duration):
			ball_pocketed.emit(int(return_event.number), int(return_event.pocket_index))
			_ball_return_events.remove_at(return_index)
	for event_index in range(_network_pending_pocket_events.size() - 1, -1, -1):
		var pending_event: Dictionary = _network_pending_pocket_events[event_index]
		pending_event.time = float(pending_event.time) + delta
		if float(pending_event.time) >= float(pending_event.delay):
			_queue_ball_return(int(pending_event.number), int(pending_event.pocket_index))
			_network_pending_pocket_events.remove_at(event_index)
	for i in range(_pocket_effects.size() - 1, -1, -1):
		_pocket_effects[i].time = float(_pocket_effects[i].time) + delta
		if float(_pocket_effects[i].time) >= 0.42:
			_pocket_effects.remove_at(i)
	for i in range(_impact_effects.size() - 1, -1, -1):
		_impact_effects[i].time = float(_impact_effects[i].time) + delta
		if float(_impact_effects[i].time) >= 0.16:
			_impact_effects.remove_at(i)
	_cosmetic_effect_pool.advance(delta)

func _queue_ball_return(number: int, pocket_index: int) -> void:
	for return_event: Dictionary in _ball_return_events:
		if int(return_event.number) == number:
			return
	var route_duration := 1.05 if pocket_index in [0, 1, 2] else 0.62
	_ball_return_events.append({
		"number":number,
		"pocket_index":pocket_index,
		"time":0.0,
		"duration":route_duration,
	})
	queue_redraw()

func _cosmetic_effect_density() -> int:
	match cosmetic_effect_quality:
		&"low": return 1
		&"medium": return 4
		&"high": return 7
		&"ultra": return 10
		_: return 0

func _spawn_cosmetic_effect(visual: Dictionary, effect_position: Vector2, direction: Vector2, duration: float, size: float) -> void:
	var density := _cosmetic_effect_density()
	var effect_id := String(visual.get("effect", "none"))
	if density <= 0 or effect_id == "none":
		return
	_cosmetic_effect_pool.spawn(effect_id, effect_position, direction, Color(String(visual.get("color", "#ffffff"))), duration, size, density)

func _add_impact_effect(impact_position: Vector2, color: Color, size: float) -> void:
	# Em uma saída, dezenas de contatos podem ocorrer no mesmo frame. Limitar os
	# anéis visuais impede que a fila de desenho derrube os FPS; a física e os
	# sons de todas as colisões continuam intactos.
	var effect_limit := 6 if _resolved_graphics_quality == &"low" else (24 if _resolved_graphics_quality == &"high" else MAX_IMPACT_EFFECTS)
	if _impact_effects.size() >= effect_limit:
		return
	_impact_effects.append({"position":impact_position, "color":color, "time":0.0, "size":size})

func _step_simulation(delta: float) -> void:
	var maximum_velocity := 0.0
	for ball in balls:
		if not ball.pocketed:
			ball.previous_position = ball.position
			ball.previous_orientation = ball.orientation
			ball.previous_visual_rotation_angle = ball.visual_rotation_angle
			maximum_velocity = maxf(maximum_velocity, ball.velocity.length())
	var substeps := clampi(ceili(maximum_velocity * delta / (BALL_RADIUS * 0.55)), 1, profile.maximum_substeps)
	var sub_delta := delta / float(substeps)
	for _substep in range(substeps):
		for ball in balls:
			if ball.pocketed or _is_ball_sleeping(ball):
				continue
			# A fase visual segue exatamente o arco percorrido antes do atrito deste
			# subpasso. Isso evita que a bola pareça deslizar durante a transição da
			# física entre impacto, escorregamento e rolamento puro.
			var visual_travel_distance := ball.velocity.length() * sub_delta
			ball.distance_travelled += visual_travel_distance
			ball.position += ball.velocity * sub_delta
			_apply_motion_decay(ball, sub_delta)
			_integrate_ball_orientation(ball, sub_delta, visual_travel_distance)
			_check_pocket_or_cushion(ball, sub_delta)
			if game_mode == &"challenge" and not ball.pocketed:
				for obstacle: StaticObstacle in challenge_obstacles:
					_resolve_static_obstacle_collision(ball, obstacle)
		for first_index in range(balls.size()):
			for second_index in range(first_index + 1, balls.size()):
				var first_ball := balls[first_index]
				var second_ball := balls[second_index]
				if _is_ball_sleeping(first_ball) and _is_ball_sleeping(second_ball):
					continue
				_resolve_ball_collision(first_ball, second_ball)

func _is_ball_sleeping(ball: BallState) -> bool:
	return ball.motion_state == &"SLEEPING" and ball.velocity == Vector2.ZERO

func _apply_motion_decay(ball: BallState, delta: float) -> void:
	# A disputa precisa mostrar a ida completa até a tabela oposta, mas não deve
	# prender o jogador esperando a volta por dezenas de segundos. Acelerar só o
	# atrito depois do primeiro contato preserva a direção, a colisão e a física
	# usada em todas as tacadas da partida.
	var decay_delta := delta * LAG_RETURN_DECAY_MULTIPLIER if _lag_active and _lag_far_rails > 0 else delta
	MOTION_KERNEL.apply_motion_decay(ball, decay_delta, BALL_RADIUS, profile)

func _prepare_ball_shot(ball: BallState, direction: Vector2, speed: float, english: Vector2) -> void:
	MOTION_KERNEL.prepare_ball_shot(ball, direction, speed, english, BALL_RADIUS, profile)

func _integrate_ball_orientation(ball: BallState, delta: float, visual_travel_distance: float = 0.0) -> void:
	MOTION_KERNEL.integrate_orientation(ball, delta, visual_travel_distance, BALL_RADIUS)

func _check_pocket_or_cushion(ball: BallState, delta: float = FIXED_STEP) -> void:
	var pocket_positions := _pocket_positions()
	for pocket_index in range(pocket_positions.size()):
		var pocket := pocket_positions[pocket_index]
		var capture_radius: float = _pocket_capture_radius(pocket)
		var assist_radius: float = capture_radius * profile.pocket_assist_radius
		var pocket_delta: Vector2 = pocket - ball.position
		var pocket_distance_squared: float = pocket_delta.length_squared()
		# A raiz só é necessária dentro da área de assistência. Fora dela, a
		# comparação ao quadrado preserva exatamente o mesmo resultado.
		if pocket_distance_squared > assist_radius * assist_radius:
			continue
		var pocket_distance: float = sqrt(pocket_distance_squared)
		if pocket_distance < assist_radius and pocket_distance > capture_radius and pocket_distance > 0.001:
			var inward: Vector2 = pocket_delta / pocket_distance
			var capture_strength: float = 1.0 - pocket_distance / assist_radius
			var escaping_speed: float = -ball.velocity.dot(inward)
			if escaping_speed < ball.velocity.length() * 0.62:
				ball.velocity += inward * capture_strength * profile.pocket_funnel_acceleration * delta
		if pocket_distance <= capture_radius:
			if game_mode in [&"challenge", &"trick_shot"] and _shot_active:
				challenge_shot.pocket(ball.number, pocket_index)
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
			if game_mode != &"lucky_ball":
				_mission_tracker.record_pocket(local_player_scored and not _special_rival_physical_shot, ball.number)
			_haptic(14)
			_play_audio(&"play_pocket", clampf(pocket_speed / 720.0, 0.2, 1.0))
			_pocket_effects.append({
				"position": pocket,
				"color": COLORS[ball.number],
				"time": 0.0,
				"number": ball.number,
				"frame": BallSpriteSheet.frame_for_angle(ball.visual_rotation_angle),
				"sprite_rotation": 0.0,
			})
			_spawn_cosmetic_effect(pocket_cosmetic_visual, pocket, ball.velocity.normalized(), 0.48, POCKET_COSMETIC_VISUAL_SIZE)
			_queue_ball_return(ball.number, pocket_index)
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
		if ball.number == 0 and _first_hit == -1:
			_mission_tracker.record_cue_cushion_before_contact()
		elif ball.number != 0:
			_mission_tracker.record_numbered_cushion_contact()
		if _lag_active:
			if ball.position.x > TABLE_SIZE.x - 45.0:
				_lag_far_rails += 1
			else:
				_lag_invalid = true
		if game_mode in [&"challenge", &"trick_shot"] and _shot_active:
			challenge_shot.cushion(ball.number)
		if ball.number != 0:
			_rail_balls[ball.number] = true
		if _first_hit != -1:
			_rail_after_contact = true
		_play_audio(&"play_cushion", clampf(speed_before_cushion / 850.0, 0.08, 1.0))
		_add_impact_effect(ball.position, table_accent, clampf(speed_before_cushion / 140.0, 2.0, 8.0))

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
	if game_mode in [&"challenge", &"trick_shot"] and _shot_active:
		challenge_shot.contact(a.number, b.number)
	var impact_speed: float = -relative_speed
	var restitution: float = lerpf(0.82, profile.ball_restitution, clampf(impact_speed / 320.0, 0.0, 1.0))
	var impulse: float = -(1.0 + restitution) * relative_speed * 0.5
	a.velocity -= normal * impulse
	b.velocity += normal * impulse
	a.motion_state = &"MOVING"
	b.motion_state = &"MOVING"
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
	_add_impact_effect(a.position.lerp(b.position, 0.5), Color.WHITE, lerpf(2.0, 7.0, collision_strength))
	if impact_speed >= 170.0 and (a.number == 0 or b.number == 0):
		_spawn_cosmetic_effect(ball_effect_cosmetic_visual, a.position.lerp(b.position, 0.5), normal, 0.26, lerpf(BALL_COSMETIC_VISUAL_MIN_SIZE, BALL_COSMETIC_VISUAL_MAX_SIZE, collision_strength))
	if _shot_active and _first_hit == -1:
		if a.number == 0 and b.number != 0:
			_first_hit = b.number
		elif b.number == 0 and a.number != 0:
			_first_hit = a.number

func _resolve_static_obstacle_collision(ball: BallState, obstacle: StaticObstacle) -> bool:
	if ball.pocketed:
		return false
	var offset: Vector2 = ball.position - obstacle.position
	var minimum_distance: float = BALL_RADIUS + obstacle.radius
	var distance_squared: float = offset.length_squared()
	if distance_squared >= minimum_distance * minimum_distance:
		return false
	var normal: Vector2
	if distance_squared > 0.0001:
		normal = offset / sqrt(distance_squared)
	elif ball.velocity.length_squared() > 0.0001:
		normal = -ball.velocity.normalized()
	else:
		normal = Vector2.RIGHT
	ball.position = obstacle.position + normal * minimum_distance
	var inward_speed: float = ball.velocity.dot(normal)
	if inward_speed >= 0.0:
		return true
	var impact_speed: float = -inward_speed
	var restitution: float = lerpf(0.72, 0.84, clampf(impact_speed / 480.0, 0.0, 1.0))
	ball.velocity -= normal * (1.0 + restitution) * inward_speed
	ball.velocity -= normal.orthogonal() * ball.velocity.dot(normal.orthogonal()) * 0.035
	ball.spin.x *= 0.88
	ball.motion_state = &"MOVING"
	if _shot_active:
		challenge_shot.obstacle_contact(obstacle.obstacle_id)
	_play_audio(&"play_cushion", clampf(impact_speed / 760.0, 0.08, 1.0))
	_add_impact_effect(ball.position - normal * BALL_RADIUS, Color("#ffb65c"), clampf(impact_speed / 130.0, 2.0, 8.0))
	return true

func _finish_shot() -> void:
	_shot_active = false
	_reset_ai_cue_visual()
	if _lag_active:
		_finish_lag_shot()
		return
	if game_mode == &"lucky_ball":
		lucky_ball_mode.begin_resolution()
	if _special_rival_physical_shot:
		_finish_special_rival_shot()
		return
	var scratch := _pocketed_this_shot.has(0)
	if lan_mode and game_mode == &"mode_61":
		_finish_point_race_network_shot(scratch)
		return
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
	var shooter := _get_current_player()
	var is_break := _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome := rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, balls, _rail_after_contact, is_break, _rail_balls.size())
	if shooter == local_player:
		_record_mission_player_shot(outcome, scratch, is_break)
	if shooter == 1:
		ai.metrics.record_outcome(bool(outcome.foul), scratch, _pocketed_this_shot.any(func(number: int) -> bool: return number != 0))
	_rack_shot_number += 1
	if bool(outcome.get("rerack", false)):
		_rerack_reference_break("Bola 8 encaçapada na saída: mesa reorganizada." if _pocketed_this_shot.has(8) else "Saída inválida: encaçape uma bola ou leve quatro bolas às tabelas.")
		return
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
	_network_status = String(outcome.reason if outcome.foul else (&"status_your_turn" if _is_local_turn() else &"status_ai_thinking"))
	if lan_mode:
		controls_locked = not _is_local_turn()
		if outcome.foul:
			_begin_ball_in_hand(false)
		turn_changed.emit(_get_current_player(), rules.group_label(_get_current_player()) if game_mode == &"eight_ball" else &"group_open")
		status_changed.emit(_network_status)
		motion_changed.emit(false)
		_emit_network_state_now()
		return
	if _get_current_player() == 0:
		controls_locked = false
		if outcome.foul:
			_begin_ball_in_hand(false)
	else:
		controls_locked = true
		_set_ball_in_hand(false)
		if outcome.foul:
			# Após qualquer falta, a IA recebe bola na mão e escolhe a partir de
			# uma posição livre em vez de ser obrigada a jogar de onde ficou.
			if not opening_no_contact:
				_respot_cue()
			_ai_has_ball_in_hand = true
	turn_changed.emit(_get_current_player(), rules.group_label(_get_current_player()) if game_mode == &"eight_ball" else &"group_open")
	status_changed.emit(_network_status)
	motion_changed.emit(false)
	if _get_current_player() != 0:
		_start_ai_turn()

func _finish_special_shot(scratch: bool) -> void:
	var pocketed_objects := 0
	for ball_number in _pocketed_this_shot:
		if ball_number != 0:
			pocketed_objects += 1
	if game_mode == &"nine_ball":
		_finish_nine_ball_player_shot(scratch)
		return
	if game_mode == &"ten_ball":
		_finish_ten_ball_player_shot(scratch)
		return
	if game_mode == &"odd_even":
		_finish_odd_even_player_shot(scratch)
		return
	if game_mode == &"mode_61":
		_finish_point_race_player_shot(scratch)
		return
	if game_mode == &"lucky_ball":
		_finish_lucky_ball_shot(0, scratch)
		return
	if game_mode == &"challenge":
		_finish_challenge_shot(scratch)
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
	if game_mode == &"trick_shot" and not (challenge_shot.bank_pot or challenge_shot.spin_pot):
		valid_pocketed = 0
		for number: int in _pocketed_this_shot:
			if number > 0:
				_respot_object_ball(number)
	var tracked_pocketed: Array[int] = []
	if valid_pocketed > 0:
		for number: int in _pocketed_this_shot:
			if number > 0:
				tracked_pocketed.append(number)
	_record_mission_player_shot({"legal": not scratch and not opening_no_contact}, scratch, _rack_shot_number == 1, tracked_pocketed, true)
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

func _finish_challenge_shot(scratch: bool) -> void:
	_rack_shot_number += 1
	mode_shots_left = maxi(0, mode_shots_left - 1)
	challenge_failure_reason = challenge_shot.finish(scratch)
	_record_mission_player_shot({"legal": challenge_failure_reason.is_empty()}, scratch, _rack_shot_number == 1)
	if scratch and not challenge_shot.targets.has(0):
		challenge_scratches += 1
	if not challenge_failure_reason.is_empty():
		_finish_special_mode(false)
		return
	var pocketed_targets := challenge_shot.pocketed_targets.size()
	if pocketed_targets > 0 and float(challenge_config.get("time_bonus_per_pot", 0.0)) > 0.0:
		mode_time_remaining += float(pocketed_targets) * float(challenge_config.get("time_bonus_per_pot", 0.0))
	mode_combo = mode_combo + 1 if pocketed_targets > 0 else 0
	challenge_max_combo = maxi(challenge_max_combo, mode_combo)
	challenge_bank_used = challenge_bank_used or challenge_shot.bank_pot
	challenge_spin_used = challenge_spin_used or challenge_shot.spin_pot
	var modifiers: Array = challenge_config.get("modifiers", [])
	if _object_balls_remaining() == 0:
		var cue: BallState = _ball_by_number(0)
		var cue_position := cue.position if cue != null else Vector2(-9999.0, -9999.0)
		challenge_failure_reason = CHALLENGE_METRICS.completion_failure(challenge_config, cue_position)
		if challenge_failure_reason.is_empty() and modifiers.has("bank_required") and not challenge_bank_used:
			challenge_failure_reason = "Faltou encaçapar um alvo usando uma tabela."
		elif challenge_failure_reason.is_empty() and modifiers.has("spin_required") and not challenge_spin_used:
			challenge_failure_reason = "Faltou encaçapar um alvo numa tacada com efeito."
		_finish_special_mode(challenge_failure_reason.is_empty())
		return
	if mode_shots_left <= 0:
		challenge_failure_reason = "Acabaram as tacadas; faltam %d alvos." % _object_balls_remaining()
		_finish_special_mode(false)
		return
	controls_locked = false
	status_changed.emit(String(challenge_config.get("objective", "Continue o desafio.")))
	motion_changed.emit(false)
	_emit_mode_stats()

func _finish_point_race_player_shot(scratch: bool) -> void:
	var is_break: bool = _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome: Dictionary = point_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, _rail_after_contact, is_break, _rail_balls.size(), _active_object_numbers())
	_record_mission_player_shot(outcome, scratch, is_break)
	_rack_shot_number += 1
	_apply_point_race_penalty_ball(int(outcome.get("penalty_ball_removed", -1)))
	_sync_point_race_scores()
	var table_draw := point_rules.finish_draw_if_table_empty(_object_balls_remaining())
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
	_emit_point_race_update(scoring_player, gained, scored_balls, "EMPATE • 60 × 60" if table_draw else String(outcome.milestone))
	_emit_mode_stats()
	motion_changed.emit(false)
	if point_rules.is_finished:
		_finish_special_mode(point_rules.winner == 0)
		return
	if _object_balls_remaining() == 0:
		_rerack_point_race_tiebreak()
	if bool(outcome.continue_turn):
		controls_locked = false
		turn_changed.emit(0, &"group_open")
		status_changed.emit("+%d pontos • continue jogando" % gained)
		return
	controls_locked = true
	turn_changed.emit(1, &"group_open")
	status_changed.emit("FALTA • bola na mão para %s" % rival_name if foul else "%s vai jogar." % rival_name)
	_start_special_rival_turn(false)

func _finish_point_race_network_shot(scratch: bool) -> void:
	# Somente o anfitrião executa física e regra. O convidado recebe este mesmo
	# placar no snapshot, assim não existem duas avaliações concorrentes.
	if not lan_authoritative:
		return
	var shooter := point_rules.current_player
	var is_break := _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome := point_rules.evaluate_shot(
		_first_hit,
		_pocketed_this_shot,
		scratch,
		_rail_after_contact,
		is_break,
		_rail_balls.size(),
		_active_object_numbers(),
	)
	_rack_shot_number += 1
	_apply_point_race_penalty_ball(int(outcome.get("penalty_ball_removed", -1)))
	_sync_point_race_scores()
	var table_draw := point_rules.finish_draw_if_table_empty(_object_balls_remaining())
	var foul := bool(outcome.get("foul", false))
	var gained := int(outcome.get("points_gained", 0))
	var scoring_player := int(outcome.get("scoring_player", shooter))
	var scored_balls: Array[int] = []
	for value: Variant in Array(outcome.get("scored_balls", [])):
		scored_balls.append(int(value))
	if foul:
		_play_audio(&"play_foul")
		if opening_no_contact:
			_restore_cue_after_opening_miss()
		else:
			_respot_cue()
	_emit_point_race_update(scoring_player, gained, scored_balls, "EMPATE • 60 × 60" if table_draw else String(outcome.get("milestone", "")))
	_emit_mode_stats()
	motion_changed.emit(false)
	if point_rules.is_finished:
		_mode_finished = true
		controls_locked = true
		_stop_turn_clock(false)
		_network_status = "EMPATE • 60 × 60" if point_rules.winner < 0 else ("VITÓRIA • MODO 61" if point_rules.winner == local_player else "DERROTA • MODO 61")
		status_changed.emit(_network_status)
		match_finished.emit(point_rules.winner == local_player, point_rules.pocketed_counts[local_player])
		_emit_network_state_now()
		return
	if _object_balls_remaining() == 0:
		_rerack_point_race_tiebreak()
	controls_locked = not _is_local_turn()
	if foul:
		_begin_ball_in_hand(false)
	var continues := bool(outcome.get("continue_turn", false))
	_network_status = (
		"+%d PONTOS • CONTINUE" % gained
		if continues
		else ("FALTA • BOLA NA MÃO" if foul else ("SUA VEZ" if _is_local_turn() else "VEZ DO ADVERSÁRIO"))
	)
	turn_changed.emit(point_rules.current_player, &"group_open")
	status_changed.emit(_network_status)
	_emit_network_state_now()
	queue_redraw()

func _finish_nine_ball_player_shot(scratch: bool) -> void:
	var is_break := _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome := nine_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, _rail_after_contact, _required_ball_at_shot_start, is_break, _rail_balls.size())
	_record_mission_player_shot(outcome, scratch, is_break)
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
		controls_locked = false
		turn_changed.emit(0, &"group_open")
		status_changed.emit("Tacada legal • continue na menor bola da mesa.")
		return
	controls_locked = true
	turn_changed.emit(1, &"group_open")
	status_changed.emit("FALTA • bola na mão para %s" % rival_name if outcome.foul else "%s vai jogar." % rival_name)
	_start_special_rival_turn(false)

func _finish_ten_ball_player_shot(scratch: bool) -> void:
	var is_break := _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome := ten_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, _rail_after_contact, _required_ball_at_shot_start, is_break, _rail_balls.size())
	_record_mission_player_shot(outcome, scratch, is_break)
	_rack_shot_number += 1
	if bool(outcome.spot_ten):
		_respot_object_ball(10)
	if outcome.foul:
		_play_audio(&"play_foul")
		if opening_no_contact:
			_restore_cue_after_opening_miss()
		else:
			_respot_cue()
		_set_ball_in_hand(false)
		_ai_has_ball_in_hand = true
	if ten_rules.is_finished:
		mode_score = 1 if ten_rules.winner == 0 else 0
		_finish_special_mode(ten_rules.winner == 0)
		return
	_emit_mode_stats()
	motion_changed.emit(false)
	if outcome.continue_turn:
		controls_locked = false
		turn_changed.emit(0, &"group_open")
		status_changed.emit("Tacada legal • continue na menor bola da mesa.")
		return
	controls_locked = true
	turn_changed.emit(1, &"group_open")
	status_changed.emit("FALTA • bola na mão para %s" % rival_name if outcome.foul else "%s vai jogar." % rival_name)
	_start_special_rival_turn(false)

func _finish_odd_even_player_shot(scratch: bool) -> void:
	var is_break := _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var previous_groups := odd_even_rules.groups.duplicate()
	var outcome := odd_even_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, balls, _rail_after_contact, is_break, _rail_balls.size())
	_record_mission_player_shot(outcome, scratch, is_break)
	_rack_shot_number += 1
	for penalty_number: int in Array(outcome.get("penalty_balls_removed", [])):
		_apply_point_race_penalty_ball(penalty_number)
	_emit_odd_even_group_changes(previous_groups)
	if outcome.foul:
		_play_audio(&"play_foul")
		if opening_no_contact:
			_restore_cue_after_opening_miss()
		else:
			_respot_cue()
		_set_ball_in_hand(false)
		_ai_has_ball_in_hand = false
	if odd_even_rules.is_finished:
		mode_score = 1 if odd_even_rules.winner == 0 else 0
		_finish_special_mode(odd_even_rules.winner == 0)
		return
	_emit_mode_stats()
	motion_changed.emit(false)
	if outcome.continue_turn:
		controls_locked = false
		turn_changed.emit(0, odd_even_rules.group_label(0))
		status_changed.emit("Bola do seu grupo • continue jogando.")
		return
	controls_locked = true
	turn_changed.emit(1, odd_even_rules.group_label(1))
	status_changed.emit("FALTA • castigo aplicado" if outcome.foul else "%s vai jogar." % rival_name)
	_start_special_rival_turn(false)

func _emit_odd_even_group_changes(previous_groups: Array) -> void:
	for player in range(2):
		if int(previous_groups[player]) == ODD_EVEN_RULES.Group.OPEN and odd_even_rules.groups[player] != ODD_EVEN_RULES.Group.OPEN:
			group_assigned.emit(player, odd_even_rules.group_label(player))

func _start_special_rival_turn(final_turn: bool = false) -> void:
	if not is_inside_tree() or _mode_finished or _special_rival_active:
		return
	if game_mode in [&"time_attack", &"precision", &"trick_shot", &"arcade"]:
		rules.current_player = 1
	_special_rival_active = true
	_ai_analysis_token += 1
	var analysis_token := _ai_analysis_token
	controls_locked = true
	motion_changed.emit(false)
	turn_changed.emit(1, &"group_open")
	_set_ai_preparation_state(AI_THINKING)
	# Um frame permite que o HUD mostre a análise; o tempo seguinte é trabalho
	# real do planejador, não uma espera artificial.
	await get_tree().process_frame
	while paused:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or _mode_finished or analysis_token != _ai_analysis_token:
		return
	var legal_numbers: Array[int] = []
	if game_mode in [&"nine_ball", &"ten_ball"]:
		var lowest := _lowest_active_object_ball()
		if lowest >= 0:
			legal_numbers.append(lowest)
	elif game_mode == &"odd_even":
		legal_numbers = odd_even_rules.legal_targets(balls)
	elif game_mode == &"mode_61":
		legal_numbers = point_rules.legal_targets(balls)
	elif game_mode == &"lucky_ball":
		legal_numbers = LUCKY_BALL_AI_ADAPTER.legal_targets(lucky_ball_mode.target_ball, _active_object_numbers())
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
			_bih_wrapper.ai = ai.clone_for_thread()
			if _can_use_ai_worker_thread():
				var _bih_thread := Thread.new()
				_bih_thread.start(_bih_wrapper.execute.bind(_bih_balls_clone, legal_numbers.duplicate(), BALL_RADIUS, _ai_context().duplicate(true)))
				_worker_lifecycle.track(_bih_thread)
				while _bih_thread.is_alive():
					if not is_inside_tree() or analysis_token != _ai_analysis_token:
						return
					await get_tree().process_frame
				_worker_lifecycle.finish(_bih_thread)
			else:
				await get_tree().process_frame
				if not is_inside_tree() or analysis_token != _ai_analysis_token:
					return
				_bih_wrapper.result = await _bih_wrapper.ai.choose_ball_in_hand_position_incremental(_bih_balls_clone, legal_numbers.duplicate(), BALL_RADIUS, _ai_context().duplicate(true), get_tree())
			if is_inside_tree():
				ai = _bih_wrapper.ai
				var safe_target := _safe_ai_ball_in_hand_target(_bih_wrapper.result, cue_for_hand)
				var placement_completed := await _animate_ai_ball_in_hand_placement(cue_for_hand, safe_target, analysis_token)
				if not placement_completed:
					return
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
	if game_mode == &"lucky_ball":
		context_clone = LUCKY_BALL_AI_ADAPTER.augment_context(context_clone, lucky_ball_mode.target_ball)
	var wrapper := AITaskWrapper.new()
	wrapper.ai = ai.clone_for_thread()
	if _can_use_ai_worker_thread():
		var ai_thread := Thread.new()
		ai_thread.start(wrapper.execute.bind(balls_clone, legal_numbers_clone, BALL_RADIUS, context_clone))
		_worker_lifecycle.track(ai_thread)
		while ai_thread.is_alive():
			if not is_inside_tree() or analysis_token != _ai_analysis_token:
				return
			if paused:
				await get_tree().process_frame
				continue
			await get_tree().process_frame
		_worker_lifecycle.finish(ai_thread)
	else:
		await get_tree().process_frame
		if not is_inside_tree() or analysis_token != _ai_analysis_token:
			return
		wrapper.result = await wrapper.ai.choose_shot_incremental(balls_clone, legal_numbers_clone, BALL_RADIUS, context_clone, get_tree())
	if not is_inside_tree() or _mode_finished or analysis_token != _ai_analysis_token:
		return
	ai = wrapper.ai
	var rival_shot: Dictionary = wrapper.result
	_update_ai_debug()
	var rival_direction: Vector2 = rival_shot.direction
	var rival_power := float(rival_shot.power)
	var visual_completed := await _animate_ai_cue(rival_direction, rival_power, ai_difficulty, _ai_shot_visual_complexity(rival_shot))
	if not is_inside_tree() or _mode_finished or analysis_token != _ai_analysis_token:
		_reset_ai_cue_visual()
		return
	if not visual_completed:
		return
	var cue := _ball_by_number(0)
	if cue == null:
		_special_rival_active = false
		_reset_ai_cue_visual()
		return
	_opening_placement_active = false
	if game_mode == &"lucky_ball" and not lucky_ball_mode.mark_shot_started():
		_special_rival_active = false
		_reset_ai_cue_visual()
		return
	_special_rival_final_turn = final_turn
	_special_rival_physical_shot = true
	_stop_turn_clock()
	_shot_active = true
	_first_hit = -1
	_pocketed_this_shot.clear()
	_rail_after_contact = false
	_rail_balls.clear()
	_required_ball_at_shot_start = _lowest_active_object_ball()
	_still_time = 0.0
	# Execute exactly the force that the planner validated. A hidden multiplier here
	# made Mode 61 shots weaker than their simulated trajectory.
	_spawn_cosmetic_effect(shot_cosmetic_visual, cue.position, rival_direction, 0.34, SHOT_COSMETIC_VISUAL_SIZE)
	if game_mode == &"trick_shot":
		challenge_shot.begin(_active_object_numbers(), Vector2(rival_shot.spin))
	_prepare_ball_shot(cue, rival_direction, profile.shot_speed(rival_power), Vector2(rival_shot.spin))
	_play_audio(&"play_cue", rival_power)
	_complete_ai_cue_visual()
	status_changed.emit("%s TACOU • acompanhe a jogada" % rival_name.to_upper())
	motion_changed.emit(true)

func _finish_special_rival_shot() -> void:
	_special_rival_physical_shot = false
	var scratch := _pocketed_this_shot.has(0)
	if game_mode == &"nine_ball":
		_finish_nine_ball_rival_shot(scratch)
		return
	if game_mode == &"ten_ball":
		_finish_ten_ball_rival_shot(scratch)
		return
	if game_mode == &"odd_even":
		_finish_odd_even_rival_shot(scratch)
		return
	if game_mode == &"mode_61":
		_finish_point_race_rival_shot(scratch)
		return
	if game_mode == &"lucky_ball":
		_finish_lucky_ball_shot(1, scratch)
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
	if game_mode == &"trick_shot" and not (challenge_shot.bank_pot or challenge_shot.spin_pot):
		pocketed_objects = 0
		for number: int in _pocketed_this_shot:
			if number > 0:
				_respot_object_ball(number)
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
	rules.current_player = 0
	controls_locked = false
	turn_changed.emit(0, &"group_open")
	status_changed.emit("BOLA NA MÃO • arraste a branca e solte" if ball_in_hand else "Sua vez • você %d × %s %d" % [mode_score, rival_name, rival_score])
	queue_redraw()

func _finish_point_race_rival_shot(scratch: bool) -> void:
	var is_break: bool = _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome: Dictionary = point_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, _rail_after_contact, is_break, _rail_balls.size(), _active_object_numbers())
	_rack_shot_number += 1
	_apply_point_race_penalty_ball(int(outcome.get("penalty_ball_removed", -1)))
	_sync_point_race_scores()
	var table_draw := point_rules.finish_draw_if_table_empty(_object_balls_remaining())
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
	_emit_point_race_update(scoring_player, gained, scored_balls, "EMPATE • 60 × 60" if table_draw else String(outcome.milestone))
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
	controls_locked = false
	turn_changed.emit(0, &"group_open")
	status_changed.emit("BOLA NA MÃO • arraste a branca e solte" if foul else "Sua vez • alcance 61 pontos.")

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
	controls_locked = false
	turn_changed.emit(0, &"group_open")
	status_changed.emit("BOLA NA MÃO • arraste a branca e solte" if outcome.foul else "Sua vez • acerte primeiro a menor bola.")

func _finish_ten_ball_rival_shot(scratch: bool) -> void:
	rival_turns += 1
	var is_break := _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var outcome := ten_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, _rail_after_contact, _required_ball_at_shot_start, is_break, _rail_balls.size())
	_rack_shot_number += 1
	if bool(outcome.spot_ten):
		_respot_object_ball(10)
	_special_rival_active = false
	motion_changed.emit(false)
	if outcome.foul:
		_play_audio(&"play_foul")
		if opening_no_contact:
			_restore_cue_after_opening_miss()
			_begin_ball_in_hand(false)
		else:
			_begin_ball_in_hand()
	if ten_rules.is_finished:
		rival_score = 1 if ten_rules.winner == 1 else 0
		_finish_special_mode(ten_rules.winner == 0)
		return
	_emit_mode_stats()
	if outcome.continue_turn:
		status_changed.emit("%s encaçapou legalmente e continua." % rival_name)
		_start_special_rival_turn.call_deferred(false)
		return
	controls_locked = false
	turn_changed.emit(0, &"group_open")
	status_changed.emit("BOLA NA MÃO • arraste a branca e solte" if outcome.foul else "Sua vez • acerte primeiro a menor bola.")

func _finish_odd_even_rival_shot(scratch: bool) -> void:
	rival_turns += 1
	var is_break := _rack_shot_number == 0
	var opening_no_contact := is_break and _first_hit < 0
	var previous_groups := odd_even_rules.groups.duplicate()
	var outcome := odd_even_rules.evaluate_shot(_first_hit, _pocketed_this_shot, scratch, balls, _rail_after_contact, is_break, _rail_balls.size())
	_rack_shot_number += 1
	for penalty_number: int in Array(outcome.get("penalty_balls_removed", [])):
		_apply_point_race_penalty_ball(penalty_number)
	_emit_odd_even_group_changes(previous_groups)
	_special_rival_active = false
	motion_changed.emit(false)
	if outcome.foul:
		_play_audio(&"play_foul")
		if opening_no_contact:
			_restore_cue_after_opening_miss()
		else:
			_respot_cue()
		_set_ball_in_hand(false)
	if odd_even_rules.is_finished:
		rival_score = 1 if odd_even_rules.winner == 1 else 0
		_finish_special_mode(odd_even_rules.winner == 0)
		return
	_emit_mode_stats()
	if outcome.continue_turn:
		status_changed.emit("%s encaçapou uma bola do grupo e continua." % rival_name)
		_start_special_rival_turn.call_deferred(false)
		return
	controls_locked = false
	turn_changed.emit(0, odd_even_rules.group_label(0))
	status_changed.emit("FALTA DO RIVAL • castigo aplicado" if outcome.foul else "Sua vez • limpe seu grupo e depois a bola 1.")

func _start_lucky_turn(player: int) -> void:
	if game_mode != &"lucky_ball" or _mode_finished or lucky_ball_mode.is_finished:
		return
	var remaining := _active_object_numbers()
	if remaining.is_empty():
		return
	controls_locked = true
	_stop_turn_clock()
	_reset_pointer_control_state()
	lucky_ball_mode.current_player = clampi(player, 0, 1)
	turn_changed.emit(lucky_ball_mode.current_player, &"group_open")
	status_changed.emit("ROLETA • SORTEANDO O ALVO")
	lucky_ball_mode.begin_turn(remaining, lucky_ball_mode.current_player)

func _on_lucky_aiming_ready(player: int, target_ball: int) -> void:
	if game_mode != &"lucky_ball" or _mode_finished or lucky_ball_mode.target_ball != target_ball:
		return
	status_changed.emit("ALVO • BOLA %d" % target_ball)
	if player == 0:
		controls_locked = false
		_start_turn_clock(0)
		motion_changed.emit(false)
		queue_redraw()
		return
	controls_locked = true
	_start_special_rival_turn.call_deferred(false)

func _finish_lucky_ball_shot(shooter: int, scratch: bool) -> void:
	_rack_shot_number += 1
	var outcome := lucky_ball_mode.resolve_shot(_pocketed_this_shot, scratch, _first_hit)
	if outcome.is_empty():
		return
	var respotted: Array[int] = []
	for value: Variant in Array(outcome.get("respot", [])):
		var number := int(value)
		if _respot_lucky_ball(number):
			respotted.append(number)
			if shooter == 0:
				_total_player_pocketed = maxi(0, _total_player_pocketed - 1)
	var correct := bool(outcome.get("correct", false))
	if correct:
		_mission_tracker.record_pocket(shooter == 0, int(outcome.get("target_ball", -1)))
	if shooter == 0:
		var tracked: Array[int] = []
		if correct:
			for number: int in _pocketed_this_shot:
				if number > 0 and not respotted.has(number):
					tracked.append(number)
		_record_mission_player_shot({"legal":bool(outcome.get("legal", false))}, scratch, _rack_shot_number == 1, tracked, true)
	else:
		ai.metrics.record_outcome(not bool(outcome.get("legal", false)), scratch, correct)
		rival_turns += 1

	if scratch:
		_play_audio(&"play_foul")
		if shooter == 0:
			_respot_cue()
			_set_ball_in_hand(false)
			_ai_has_ball_in_hand = true
		else:
			_begin_ball_in_hand()
	_special_rival_active = false
	_special_rival_physical_shot = false
	motion_changed.emit(false)
	_emit_mode_stats()
	if bool(outcome.get("match_finished", false)):
		_finish_special_mode(int(outcome.get("winner", -1)) == 0)
		return
	if bool(outcome.get("tiebreak_started", false)):
		_respot_lucky_ball(8)
		status_changed.emit("DESEMPATE • A BOLA 8 VOLTOU À MESA")
	var next_player := int(outcome.get("next_player", lucky_ball_mode.current_player))
	_start_lucky_turn.call_deferred(next_player)

func _respot_lucky_ball(number: int) -> bool:
	var ball := _ball_by_number(number)
	if ball == null:
		return false
	_cancel_ball_return_event(number)
	ball.pocketed = false
	_reset_ball_motion(ball)
	var preferred := Vector2(675.0, 250.0)
	var found := false
	for candidate: Vector2 in LUCKY_BALL_RESPOT.candidates(TABLE_SIZE, preferred):
		ball.position = candidate
		if _cue_placement_is_valid(candidate, ball):
			found = true
			break
	if not found:
		ball.pocketed = true
		return false
	ball.previous_position = ball.position
	ball_respotted.emit(number)
	_sync_ball_sphere_sprites(true)
	queue_redraw()
	return true

func _cancel_ball_return_event(number: int) -> void:
	for event_index in range(_network_pending_pocket_events.size() - 1, -1, -1):
		if int(_network_pending_pocket_events[event_index].number) == number:
			_network_pending_pocket_events.remove_at(event_index)
	for return_index in range(_ball_return_events.size() - 1, -1, -1):
		if int(_ball_return_events[return_index].number) == number:
			_ball_return_events.remove_at(return_index)

func _on_lucky_match_finished(_winner: int) -> void:
	# A tela de resultado só abre depois que a resolução devolve bolas inválidas.
	pass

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
	_start_rack_preparation_if_enabled()
	for number in range(1, 16):
		ball_respotted.emit(number)
	status_changed.emit("MESA LIMPA SEM VENCEDOR • novo rack, placar mantido")

func get_point_race_result() -> Dictionary:
	var elapsed := float(maxi(Time.get_ticks_msec() - _match_started_msec, 0)) / 1000.0
	return point_rules.result_snapshot(elapsed)

func get_mission_match_snapshot(player_won: bool) -> Dictionary:
	var elapsed := float(maxi(Time.get_ticks_msec() - _match_started_msec, 0)) / 1000.0
	return _mission_tracker.snapshot(player_won, elapsed)

func _record_mission_player_shot(outcome: Dictionary, scratch: bool, is_break: bool, pocketed_override: Array[int] = [], use_override: bool = false) -> void:
	var cue := _ball_by_number(0)
	var cue_position := cue.position if cue != null else TABLE_SIZE * 0.5
	var pocketed: Array[int] = pocketed_override if use_override else _pocketed_this_shot
	_mission_tracker.record_local_shot(outcome, pocketed, _rail_balls, scratch, is_break, cue_position, TABLE_SIZE)

func _get_current_player() -> int:
	if game_mode == &"lucky_ball":
		return lucky_ball_mode.current_player
	if game_mode == &"mode_61":
		return point_rules.current_player
	if game_mode == &"nine_ball":
		return nine_rules.current_player
	if game_mode == &"ten_ball":
		return ten_rules.current_player
	if game_mode == &"odd_even":
		return odd_even_rules.current_player
	return rules.current_player

func _is_local_turn() -> bool:
	return _get_current_player() == local_player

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
			"visual_rotation_angle": ball.visual_rotation_angle,
			"visual_roll_axis_angle": ball.visual_roll_axis_angle,
			"motion_state": ball.motion_state,
			"rotation": ball.rotation,
			"pocketed": ball.pocketed,
		})
	var network_winner := point_rules.winner if game_mode == &"mode_61" else rules.winner
	var network_finished := point_rules.is_finished if game_mode == &"mode_61" else rules.is_finished
	return {
		"game_mode": game_mode,
		"balls": ball_states,
		"current_player": _get_current_player(),
		"groups": rules.groups.duplicate(),
		"winner": network_winner,
		"finished": network_finished,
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
		"turn_clock_active": _turn_clock_active,
		"turn_clock_seconds": ceili(turn_time_remaining) if _turn_clock_active else -1,
		"turn_clock_limit": turn_time_limit,
		"turn_clock_player": turn_clock_player,
		"status": _network_status,
		"pocketed_count": _total_player_pocketed,
		"point_scores": point_rules.scores.duplicate(),
		"point_target": point_rules.target_score,
		"point_largest_runs": point_rules.largest_runs.duplicate(),
		"point_pocketed_counts": point_rules.pocketed_counts.duplicate(),
		"point_shot_counts": point_rules.shot_counts.duplicate(),
	}

func apply_network_state(state: Dictionary) -> void:
	if not lan_mode or lan_authoritative:
		return
	var incoming_mode := StringName(state.get("game_mode", game_mode))
	if incoming_mode != game_mode:
		return
	var moving := bool(state.get("shot_active", false))
	if moving:
		_remote_cue_visible = false
		_network_snapshot_age = 0.0
	var incoming_balls: Array = state.get("balls", [])
	for ball_data_value in incoming_balls:
		var ball_data: Dictionary = ball_data_value
		var ball := _ball_by_number(int(ball_data.get("number", -1)))
		if ball == null:
			continue
		var was_pocketed := ball.pocketed
		var incoming_pocketed := bool(ball_data.get("pocketed", false))
		var incoming_position := Vector2(ball_data.get("position", ball.position))
		var incoming_velocity := Vector2(ball_data.get("velocity", Vector2.ZERO))
		var preserve_dragged_cue := ball.number == 0 and ball_in_hand and _placing_touch != -1
		if not preserve_dragged_cue:
			if moving and was_pocketed == incoming_pocketed:
				_network_position_targets[ball.number] = incoming_position + incoming_velocity * NETWORK_POSITION_LEAD_SECONDS
				_network_rotation_targets[ball.number] = float(ball_data.get("rotation", ball.rotation))
				_network_orientation_targets[ball.number] = Quaternion(ball_data.get("orientation", ball.orientation))
				_network_visual_rotation_targets[ball.number] = float(ball_data.get("visual_rotation_angle", ball.visual_rotation_angle))
				_network_visual_axis_targets[ball.number] = float(ball_data.get("visual_roll_axis_angle", ball.visual_roll_axis_angle))
			else:
				ball.position = incoming_position
				ball.previous_position = incoming_position
		ball.velocity = incoming_velocity
		ball.spin = Vector2(ball_data.get("spin", Vector2.ZERO))
		ball.angular_velocity = Vector3(ball_data.get("angular_velocity", Vector3.ZERO))
		ball.motion_state = StringName(ball_data.get("motion_state", &"stopped"))
		if not moving:
			ball.rotation = float(ball_data.get("rotation", ball.rotation))
			ball.orientation = Quaternion(ball_data.get("orientation", ball.orientation)).normalized()
			ball.previous_orientation = ball.orientation
			ball.visual_rotation_angle = float(ball_data.get("visual_rotation_angle", ball.visual_rotation_angle))
			ball.previous_visual_rotation_angle = ball.visual_rotation_angle
			ball.visual_roll_axis_angle = float(ball_data.get("visual_roll_axis_angle", ball.visual_roll_axis_angle))
		ball.pocketed = incoming_pocketed
		if not was_pocketed and ball.pocketed:
			_begin_network_pocket_transition(ball, incoming_position)
		elif was_pocketed and not ball.pocketed:
			_cancel_network_pocket_event(ball.number)
			ball_respotted.emit(ball.number)
	var previous_local_group := rules.groups[local_player]
	var incoming_groups: Array = state.get("groups", [EightBallRules.Group.OPEN, EightBallRules.Group.OPEN])
	if incoming_groups.size() >= 2:
		rules.groups = [int(incoming_groups[0]), int(incoming_groups[1])]
	if previous_local_group == EightBallRules.Group.OPEN and rules.groups[local_player] != EightBallRules.Group.OPEN:
		group_assigned.emit(local_player, rules.group_label(local_player))
	var synced_player := clampi(int(state.get("current_player", 0)), 0, 1)
	rules.current_player = synced_player
	nine_rules.current_player = synced_player
	point_rules.current_player = synced_player
	var incoming_winner := int(state.get("winner", -1))
	var incoming_finished := bool(state.get("finished", false))
	if game_mode == &"mode_61":
		var incoming_scores: Array = state.get("point_scores", [0, 0])
		var incoming_runs: Array = state.get("point_largest_runs", [0, 0])
		var incoming_pocketed_counts: Array = state.get("point_pocketed_counts", [0, 0])
		var incoming_shot_counts: Array = state.get("point_shot_counts", [0, 0])
		point_rules.scores = [_network_array_int(incoming_scores, 0), _network_array_int(incoming_scores, 1)]
		point_rules.target_score = maxi(1, int(state.get("point_target", 61)))
		point_rules.largest_runs = [_network_array_int(incoming_runs, 0), _network_array_int(incoming_runs, 1)]
		point_rules.pocketed_counts = [_network_array_int(incoming_pocketed_counts, 0), _network_array_int(incoming_pocketed_counts, 1)]
		point_rules.shot_counts = [_network_array_int(incoming_shot_counts, 0), _network_array_int(incoming_shot_counts, 1)]
		point_rules.winner = incoming_winner
		point_rules.is_finished = incoming_finished
		_mode_finished = incoming_finished
		_sync_point_race_scores()
		_emit_point_race_update(-1, 0, [], "")
	else:
		rules.winner = incoming_winner
		rules.is_finished = incoming_finished
	_rack_shot_number = int(state.get("rack_shot_number", 0))
	opening_player = clampi(int(state.get("opening_player", opening_player)), 0, 1)
	_opening_placement_active = bool(state.get("opening_placement_active", _rack_shot_number == 0))
	_opening_draw_visible = bool(state.get("opening_draw_visible", false))
	_opening_draw_result_revealed = bool(state.get("opening_draw_result_revealed", false))
	_opening_draw_phase = float(state.get("opening_draw_phase", _opening_draw_phase))
	if not _opening_draw_visible:
		_network_opening_resync_accumulator = 0.0
	# O anfitrião não conhece a mira do convidado até a tacada ser enviada.
	# Aplicar seus snapshots antigos durante o turno local fazia o taco alternar
	# entre dois ângulos a cada 50 ms. A mira local fica soberana até a tacada.
	var preserve_local_cue_control := not moving and _is_local_turn()
	if not preserve_local_cue_control:
		aim_angle = float(state.get("aim_angle", aim_angle))
		cue_pull = float(state.get("cue_pull", 0.0))
	if not moving:
		_network_snapshot_age = 0.0
		_network_position_targets.clear()
		_network_rotation_targets.clear()
		_network_orientation_targets.clear()
		_network_visual_rotation_targets.clear()
		_network_visual_axis_targets.clear()
	var incoming_ball_in_hand := bool(state.get("ball_in_hand", false))
	if ball_in_hand != incoming_ball_in_hand:
		ball_in_hand = incoming_ball_in_hand
		ball_in_hand_changed.emit(ball_in_hand)
	_apply_network_turn_clock(state)
	controls_locked = moving or incoming_finished or _opening_draw_visible or not _is_local_turn()
	if controls_locked and _pointer_control_active():
		_reset_pointer_control_state()
	if _is_local_turn() or incoming_finished:
		_remote_cue_visible = false
	turn_changed.emit(_get_current_player(), rules.group_label(_get_current_player()) if game_mode == &"eight_ball" else &"group_open")
	motion_changed.emit(moving)
	var synced_status := String(state.get("status", ""))
	if moving:
		synced_status = String(&"status_balls_moving")
	elif synced_status in ["status_your_turn", "status_ai_thinking", "turn_changed", "continue_turn"]:
		synced_status = String(&"status_your_turn") if _is_local_turn() else "Vez do adversário…"
	if not synced_status.is_empty():
		status_changed.emit(synced_status)
	if incoming_finished and not _network_result_emitted:
		_network_result_emitted = true
		var local_pocketed := point_rules.pocketed_counts[local_player] if game_mode == &"mode_61" else int(state.get("pocketed_count", 0))
		match_finished.emit(incoming_winner == local_player, local_pocketed)
	queue_redraw()

func _network_array_int(values: Array, index: int) -> int:
	return int(values[index]) if index >= 0 and index < values.size() else 0

func _apply_network_turn_clock(state: Dictionary) -> void:
	var incoming_active := bool(state.get("turn_clock_active", false))
	var incoming_limit := clampi(int(state.get("turn_clock_limit", TURN_TIME_MIN_SECONDS)), TURN_TIME_MIN_SECONDS, TURN_TIME_MAX_SECONDS)
	var incoming_player := clampi(int(state.get("turn_clock_player", _get_current_player())), 0, 1)
	var incoming_second := clampi(int(state.get("turn_clock_seconds", -1)), 0, incoming_limit) if incoming_active else -1
	var changed := (
		_turn_clock_active != incoming_active
		or turn_time_limit != incoming_limit
		or turn_clock_player != incoming_player
		or _turn_clock_display_second != incoming_second
	)
	_turn_clock_active = incoming_active
	turn_time_limit = incoming_limit
	turn_clock_player = incoming_player
	turn_time_remaining = float(incoming_second) if incoming_active else 0.0
	_turn_clock_display_second = incoming_second
	if changed:
		turn_clock_changed.emit(incoming_second, incoming_limit, incoming_player)

func _begin_network_pocket_transition(ball: BallState, captured_position: Vector2) -> void:
	_network_position_targets.erase(ball.number)
	_network_rotation_targets.erase(ball.number)
	_network_orientation_targets.erase(ball.number)
	_network_visual_rotation_targets.erase(ball.number)
	_network_visual_axis_targets.erase(ball.number)
	var pocket_index := _nearest_pocket_index(captured_position)
	var pocket := _pocket_positions()[pocket_index]
	_pocket_effects.append({
		"position": pocket,
		"color": COLORS[ball.number],
		"time": 0.0,
		"number": ball.number,
		"frame": BallSpriteSheet.frame_for_angle(ball.visual_rotation_angle),
		"sprite_rotation": 0.0,
	})
	_spawn_cosmetic_effect(pocket_cosmetic_visual, pocket, Vector2.ZERO, 0.48, 7.0)
	_play_audio(&"play_pocket", 0.45)
	_network_pending_pocket_events.append({
		"number": ball.number,
		"pocket_index": pocket_index,
		"time": 0.0,
		"delay": NETWORK_POCKET_DRAWER_DELAY + float(_network_pending_pocket_events.size()) * 0.06,
	})

func _cancel_network_pocket_event(number: int) -> void:
	for event_index in range(_network_pending_pocket_events.size() - 1, -1, -1):
		if int(_network_pending_pocket_events[event_index].number) == number:
			_network_pending_pocket_events.remove_at(event_index)
	for return_index in range(_ball_return_events.size() - 1, -1, -1):
		if int(_ball_return_events[return_index].number) == number:
			_ball_return_events.remove_at(return_index)
	for effect_index in range(_pocket_effects.size() - 1, -1, -1):
		if int(_pocket_effects[effect_index].number) == number:
			_pocket_effects.remove_at(effect_index)

func _nearest_pocket_index(ball_position: Vector2) -> int:
	var pocket_positions := _pocket_positions()
	var nearest_index := 0
	var nearest_distance_squared := ball_position.distance_squared_to(pocket_positions[0])
	for pocket_index in range(1, pocket_positions.size()):
		var distance_squared := ball_position.distance_squared_to(pocket_positions[pocket_index])
		if distance_squared < nearest_distance_squared:
			nearest_index = pocket_index
			nearest_distance_squared = distance_squared
	return nearest_index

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
	_stop_turn_clock()
	_shot_active = false
	controls_locked = true
	if game_mode == &"mode_61" and point_rules.is_finished and point_rules.winner < 0:
		status_changed.emit("EMPATE • 60 × 60 • MESA ENCERRADA")
	elif game_mode == &"lucky_ball":
		status_changed.emit("VITÓRIA • BOLA DA SORTE" if success else "DERROTA • BOLA DA SORTE")
	else:
		status_changed.emit("DESAFIO CONCLUÍDO" if success else (challenge_failure_reason if not challenge_failure_reason.is_empty() else "DESAFIO ENCERRADO"))
	match_finished.emit(success, _total_player_pocketed)

func _is_special_mode() -> bool:
	return game_mode in [&"nine_ball", &"ten_ball", &"odd_even", &"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade", &"lucky_ball", &"challenge"]

func _object_balls_remaining() -> int:
	if game_mode == &"challenge":
		var target_count := 0
		for target_number_value: Variant in challenge_config.get("target_numbers", []):
			var target: BallState = _ball_by_number(int(target_number_value))
			if target != null and not target.pocketed:
				target_count += 1
		return target_count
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
	# Penalidades do modo 61 não atravessam uma caçapa física. A canaleta usa
	# a saída central como fallback sem inventar uma origem na mesa.
	ball_pocketed.emit(number, -1)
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
		&"ten_ball": return "Bola 10: acerte primeiro a menor bola; a 10 só vence quando for a última."
		&"odd_even": return "Par ou Ímpar: limpe seu grupo e depois encaçape a bola 1, o castigo."
		&"mode_61": return "Modo 61: cada bola vale seu número; branca transfere pontos ao rival; primeiro a 61 vence."
		&"time_attack": return "Time Attack: supere o rival em 75 segundos do seu relógio."
		&"precision": return "Precisão: seja o primeiro a 4 alvos; você tem 6 tacadas."
		&"trick_shot": return "Trick Shot: marque 3 alvos antes do rival em 3 tentativas."
		&"arcade": return "Arcade: corrida até 1.500 pontos com multiplicador de combo."
		&"lucky_ball": return "Bola da Sorte: o alvo sorteado pontua. Toque nele primeiro para uma carambola válida; outras bolas voltam à mesa e você continua."
		&"challenge": return String(challenge_config.get("objective", "Conclua o desafio procedural."))
		_: return &"status_your_turn"

func _emit_mode_stats() -> void:
	if not _is_special_mode():
		if not _last_mode_summary.is_empty():
			_last_mode_summary = ""
			mode_stats_changed.emit("")
		return
	var summary := get_mode_summary()
	if summary == _last_mode_summary:
		return
	_last_mode_summary = summary
	mode_stats_changed.emit(summary)

func get_mode_summary() -> String:
	if game_mode == &"challenge":
		var remaining: int = _object_balls_remaining()
		var time_text := "   •   TEMPO %02d" % ceili(mode_time_remaining) if int(challenge_config.get("time_limit", 0)) > 0 else ""
		var obstacle_count: int = challenge_obstacles.size()
		return "ALVOS %d   •   OBSTÁCULOS %d   •   TACADAS %d%s" % [remaining, obstacle_count, mode_shots_left, time_text]
	if game_mode == &"nine_ball":
		return "PRÓXIMA %d   •   FALTAS VOCÊ %d/3 × %s %d/3" % [maxi(_lowest_active_object_ball(), 0), nine_rules.consecutive_fouls[0], rival_name.to_upper(), nine_rules.consecutive_fouls[1]]
	if game_mode == &"ten_ball":
		return "PRÓXIMA %d   •   FALTAS VOCÊ %d/3 × %s %d/3" % [maxi(_lowest_active_object_ball(), 0), ten_rules.consecutive_fouls[0], rival_name.to_upper(), ten_rules.consecutive_fouls[1]]
	if game_mode == &"odd_even":
		return "VOCÊ %s   •   %s %s   •   BOLA 1 É O CASTIGO" % [String(odd_even_rules.group_label(0)).trim_prefix("group_").to_upper(), rival_name.to_upper(), String(odd_even_rules.group_label(1)).trim_prefix("group_").to_upper()]
	if game_mode == &"mode_61":
		return "VOCÊ %d / %d   •   %s %d / %d" % [mode_score, point_rules.target_score, rival_name.to_upper(), rival_score, point_rules.target_score]
	if game_mode == &"lucky_ball":
		var target_text := "SORTEANDO" if lucky_ball_mode.target_ball < 1 else "ALVO %d" % lucky_ball_mode.target_ball
		return "%s   •   VOCÊ %d × %s %d" % [target_text, lucky_ball_mode.scores[0], rival_name.to_upper(), lucky_ball_mode.scores[1]]
	var summary := ""
	match game_mode:
		&"time_attack": summary = "TEMPO %02d" % ceili(mode_time_remaining)
		&"precision": summary = "TACADAS %d" % mode_shots_left
		&"trick_shot": summary = "TENTATIVAS %d" % mode_shots_left
		&"arcade": summary = "TACADAS %d   •   COMBO x%d" % [mode_shots_left, mode_combo]
	if _is_special_mode():
		summary += "   •   VOCÊ %d × %s %d   •   META %d" % [mode_score, rival_name.to_upper(), rival_score, rival_target]
	return summary

func get_lucky_ball_snapshot() -> Dictionary:
	if lucky_ball_mode == null:
		return {"state":&"WAITING_TURN", "turn":0, "target":-1, "scores":[0, 0], "winner":-1, "finished":false, "tiebreak":false, "remaining":0}
	return lucky_ball_mode.snapshot()

func get_challenge_result(success: bool) -> Dictionary:
	var cue: BallState = _ball_by_number(0)
	var cue_position := cue.position if cue != null else Vector2(-9999.0, -9999.0)
	var zone_distance := -1.0
	var target_zone: Dictionary = challenge_config.get("target_zone", {})
	if not target_zone.is_empty():
		var center_value: Array = target_zone.get("center", [500.0, 250.0])
		zone_distance = cue_position.distance_to(Vector2(float(center_value[0]), float(center_value[1])))
	var bonus_zone_distance := -1.0
	var bonus_zone: Dictionary = challenge_config.get("bonus_zone", {})
	if not bonus_zone.is_empty():
		var bonus_center_value: Array = bonus_zone.get("center", [500.0, 250.0])
		bonus_zone_distance = cue_position.distance_to(Vector2(float(bonus_center_value[0]), float(bonus_center_value[1])))
	return {
		"success":success,
		"shots_taken":_rack_shot_number,
		"elapsed":challenge_elapsed,
		"scratch_count":challenge_scratches,
		"max_combo":challenge_max_combo,
		"spin_used":challenge_spin_used,
		"bank_used":challenge_bank_used,
		"cue_position":[cue_position.x, cue_position.y],
		"zone_distance":zone_distance,
		"bonus_zone_distance":bonus_zone_distance,
		"time_remaining":mode_time_remaining,
		"failure_reason":challenge_failure_reason,
		"pocketed":_total_player_pocketed,
	}

func _animate_ai_ball_in_hand_placement(cue: BallState, target: Vector2, analysis_token: int) -> bool:
	if cue == null or not is_inside_tree():
		return false
	var start := cue.position
	_ai_ball_in_hand_visual_start = start
	_ai_ball_in_hand_visual_target = target
	_ai_ball_in_hand_visual_progress = 0.0
	_ai_ball_in_hand_visual_active = true
	_reset_ball_motion(cue)
	var distance := start.distance_to(target)
	# Mais lento e com entrada/saída suave; a bola em movimento é o único visual.
	var duration := clampf(0.88 + distance / 650.0, 0.88, 1.55)
	var elapsed := 0.0
	while elapsed < duration:
		await get_tree().process_frame
		if not is_inside_tree() or _mode_finished or analysis_token != _ai_analysis_token:
			_reset_ai_ball_in_hand_visual()
			return false
		if paused:
			continue
		elapsed += get_process_delta_time()
		var linear_progress := clampf(elapsed / duration, 0.0, 1.0)
		var eased_progress := linear_progress * linear_progress * linear_progress * (linear_progress * (linear_progress * 6.0 - 15.0) + 10.0)
		_ai_ball_in_hand_visual_progress = eased_progress
		cue.position = start.lerp(target, eased_progress)
		cue.previous_position = cue.position
		queue_redraw()
	cue.position = target
	cue.previous_position = target
	_ai_ball_in_hand_visual_progress = 1.0
	queue_redraw()
	# Breve assentamento natural, sem marcador de destino.
	var confirmation_elapsed := 0.0
	while confirmation_elapsed < 0.20:
		await get_tree().process_frame
		if not is_inside_tree() or _mode_finished or analysis_token != _ai_analysis_token:
			_reset_ai_ball_in_hand_visual()
			return false
		if not paused:
			confirmation_elapsed += get_process_delta_time()
	_reset_ai_ball_in_hand_visual()
	return true

func _reset_ai_ball_in_hand_visual() -> void:
	_ai_ball_in_hand_visual_active = false
	_ai_ball_in_hand_visual_progress = 0.0
	queue_redraw()

func _start_ai_turn() -> void:
	if not is_inside_tree():
		return
	var active_ai: PoolAIController = ai
	_ai_analysis_token += 1
	var analysis_token := _ai_analysis_token
	_set_ai_preparation_state(AI_THINKING)
	# O planejador já fornece o tempo de análise perceptível. Este frame serve
	# apenas para apresentar o estado antes de iniciar o trabalho assíncrono.
	await get_tree().process_frame
	while paused:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or rules.is_finished or _get_current_player() != 1 or analysis_token != _ai_analysis_token:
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
			_bih_wrapper2.ai = active_ai.clone_for_thread()
			if _can_use_ai_worker_thread():
				var _bih_thread2 := Thread.new()
				_bih_thread2.start(_bih_wrapper2.execute.bind(_bih_balls_clone2, rules.legal_targets(balls).duplicate(), BALL_RADIUS, _ai_context().duplicate(true)))
				_worker_lifecycle.track(_bih_thread2)
				while _bih_thread2.is_alive():
					if not is_inside_tree() or analysis_token != _ai_analysis_token:
						return
					await get_tree().process_frame
				_worker_lifecycle.finish(_bih_thread2)
			else:
				await get_tree().process_frame
				if not is_inside_tree() or analysis_token != _ai_analysis_token:
					return
				_bih_wrapper2.result = await _bih_wrapper2.ai.choose_ball_in_hand_position_incremental(_bih_balls_clone2, rules.legal_targets(balls).duplicate(), BALL_RADIUS, _ai_context().duplicate(true), get_tree())
			if is_inside_tree():
				active_ai = _bih_wrapper2.ai
				ai = active_ai
				var safe_target := _safe_ai_ball_in_hand_target(_bih_wrapper2.result, cue_for_hand)
				var placement_completed := await _animate_ai_ball_in_hand_placement(cue_for_hand, safe_target, analysis_token)
				if not placement_completed:
					return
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
	var legal_numbers_clone := rules.legal_targets(balls).duplicate()
	var context_clone := _ai_context().duplicate(true)
	var wrapper := AITaskWrapper.new()
	wrapper.ai = active_ai.clone_for_thread()
	if _can_use_ai_worker_thread():
		var ai_thread := Thread.new()
		ai_thread.start(wrapper.execute.bind(balls_clone, legal_numbers_clone, BALL_RADIUS, context_clone))
		_worker_lifecycle.track(ai_thread)
		while ai_thread.is_alive():
			if not is_inside_tree() or analysis_token != _ai_analysis_token:
				return
			if paused:
				await get_tree().process_frame
				continue
			await get_tree().process_frame
		_worker_lifecycle.finish(ai_thread)
	else:
		await get_tree().process_frame
		if not is_inside_tree() or analysis_token != _ai_analysis_token:
			return
		wrapper.result = await wrapper.ai.choose_shot_incremental(balls_clone, legal_numbers_clone, BALL_RADIUS, context_clone, get_tree())
	if not is_inside_tree() or analysis_token != _ai_analysis_token or rules.is_finished or _get_current_player() != 1:
		return
	active_ai = wrapper.ai
	ai = active_ai
	var shot: Dictionary = wrapper.result
	_update_ai_debug()
	var shot_direction: Vector2 = shot.direction
	var shot_spin: Vector2 = shot.spin
	aim_angle = shot_direction.angle()
	shot_power = shot.power
	selected_spin = shot_spin
	var visual_completed := await _animate_ai_cue(shot_direction, shot_power, ai_difficulty, _ai_shot_visual_complexity(shot))
	if not is_inside_tree() or analysis_token != _ai_analysis_token or rules.is_finished or _get_current_player() != 1:
		_reset_ai_cue_visual()
		return
	if not visual_completed:
		return
	var cue := _ball_by_number(0)
	if cue == null:
		_reset_ai_cue_visual()
		return
	_opening_placement_active = false
	_stop_turn_clock()
	_shot_active = true
	_first_hit = -1
	_pocketed_this_shot.clear()
	_rail_after_contact = false
	_rail_balls.clear()
	_required_ball_at_shot_start = _lowest_active_object_ball()
	_still_time = 0.0
	_spawn_cosmetic_effect(shot_cosmetic_visual, cue.position, shot_direction, 0.34, SHOT_COSMETIC_VISUAL_SIZE)
	_prepare_ball_shot(cue, shot_direction, profile.shot_speed(float(shot.power)), shot_spin)
	_play_audio(&"play_cue", shot_power)
	_complete_ai_cue_visual()
	status_changed.emit(&"status_balls_moving")
	motion_changed.emit(true)

func _ai_context() -> Dictionary:
	var placement_bounds := _ball_in_hand_bounds()
	var active_groups: Array = odd_even_rules.groups.duplicate() if game_mode == &"odd_even" else (rules.groups.duplicate() if game_mode == &"eight_ball" else [])
	var context := {
		"mode": game_mode,
		"current_player": _get_current_player(),
		"groups": active_groups,
		"is_break": _rack_shot_number == 0 and game_mode in [&"eight_ball", &"nine_ball", &"ten_ball", &"odd_even", &"mode_61"],
		"point_scores": point_rules.scores.duplicate() if game_mode == &"mode_61" else [0, 0],
		"target_score": point_rules.target_score,
		"opening_placement": _opening_placement_active,
		"ball_in_hand_bounds": placement_bounds,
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
	if game_mode == &"lucky_ball":
		return LUCKY_BALL_AI_ADAPTER.augment_context(context, lucky_ball_mode.target_ball)
	return context

func _update_ai_debug() -> void:
	if _ai_debug_visualizer != null and _ai_debug_visualizer.enabled:
		_ai_debug_visualizer.update_snapshot(ai.debug_snapshot())

func _ai_shot_visual_complexity(shot: Dictionary) -> float:
	var complexity := clampf(float(shot.get("complexity", 0.4)), 0.0, 1.0)
	var shot_type := StringName(shot.get("type", "direct"))
	if shot_type in [&"bank", &"kick", &"combination"]:
		complexity += 0.14
	elif shot_type == &"safety":
		complexity += 0.06
	return clampf(complexity, 0.0, 1.0)

func _ai_preparation_motion_profile(difficulty: StringName, power: float, complexity: float = 0.4) -> Dictionary:
	var tier := int({&"beginner":0, &"easy":1, &"normal":2, &"hard":3, &"professional":4, &"master":5}.get(difficulty, 2))
	var mastery := float(tier) / 5.0
	var visual_complexity := clampf(complexity, 0.0, 1.0)
	return {
		# Iniciantes fazem uma correção maior e simples; níveis altos fazem mais
		# microajustes, porém cada um é menor e mais preciso.
		"adjustments": [1, 1, 2, 2, 3, 3][tier],
		"initial_offset_rad": deg_to_rad(lerpf(7.2, 2.4, mastery) + visual_complexity * 0.8),
		"correction_rad": deg_to_rad(lerpf(1.75, 0.42, mastery) * lerpf(0.9, 1.18, visual_complexity)),
		"approach_duration": lerpf(0.10, 0.075, mastery),
		"aim_duration": lerpf(0.27, 0.18, mastery) + visual_complexity * 0.045,
		"adjustment_duration": lerpf(0.12, 0.065, mastery),
		"pull_duration": 0.19 + clampf(power, 0.0, 1.0) * 0.11,
		"strike_duration": 0.065,
		"pull_target": clampf(0.14 + clampf(power, 0.0, 1.0) * 0.80, 0.18, 0.94),
		"preview_alpha": lerpf(0.20, 0.28, mastery),
	}

func _set_ai_preparation_state(state: StringName, announce: bool = true) -> void:
	if _ai_preparation_state == state:
		return
	_ai_preparation_state = state
	ai_preparation_state_changed.emit(state)
	if not announce:
		return
	match state:
		AI_THINKING: status_changed.emit("%s: analisando a mesa..." % rival_name)
		AI_PREPARING: status_changed.emit("%s: posicionando o taco..." % rival_name)
		AI_AIMING: status_changed.emit("%s: alinhando a tacada..." % rival_name)
		AI_ADJUSTING: status_changed.emit("%s: fazendo ajustes finos..." % rival_name)
		AI_PULLING: status_changed.emit("%s: preparando a força..." % rival_name)
		AI_SHOOTING: status_changed.emit("%s: tacando..." % rival_name)

func _tween_ai_cue_visual(target_angle: float, target_pull: float, target_alpha: float, duration: float, transition: Tween.TransitionType = Tween.TRANS_SINE, tween_ease: Tween.EaseType = Tween.EASE_IN_OUT) -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "aim_angle", target_angle, duration).set_trans(transition).set_ease(tween_ease)
	tween.tween_property(self, "cue_pull", target_pull, duration).set_trans(transition).set_ease(tween_ease)
	tween.tween_property(self, "_ai_aim_preview_alpha", target_alpha, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished

func _animate_ai_cue(direction: Vector2, power: float, difficulty: StringName = &"normal", complexity: float = 0.4) -> bool:
	var target_direction := direction.normalized()
	if target_direction.length_squared() < 0.5:
		target_direction = Vector2.RIGHT
	_ai_visual_sequence += 1
	var sequence := _ai_visual_sequence
	while paused:
		if not is_inside_tree() or sequence != _ai_visual_sequence:
			return false
		await get_tree().process_frame
	var motion := _ai_preparation_motion_profile(difficulty, power, complexity)
	var target_angle := target_direction.angle()
	var side := -1.0 if sin(target_angle * 2.17 + float(_rack_shot_number) * 1.31) < 0.0 else 1.0
	_ai_cue_target_direction = target_direction
	_ai_cue_target_power = clampf(power, 0.0, 1.0)
	_ai_cue_visible = true
	_ai_aim_preview_alpha = 0.0
	var cue := _ball_by_number(0)
	if cue != null:
		var predicted := _predict_first_hit(cue.position, target_direction)
		_ai_aim_preview_distance = clampf(cue.position.distance_to(Vector2(predicted.position)), 54.0, 410.0)
	else:
		_ai_aim_preview_distance = 180.0
	aim_angle = target_angle + float(motion.initial_offset_rad) * side
	cue_pull = 0.055
	_set_ai_preparation_state(AI_PREPARING)
	queue_redraw()
	await _tween_ai_cue_visual(aim_angle - float(motion.initial_offset_rad) * side * 0.16, 0.025, float(motion.preview_alpha) * 0.35, float(motion.approach_duration))
	if sequence != _ai_visual_sequence:
		return false

	_set_ai_preparation_state(AI_AIMING)
	await _tween_ai_cue_visual(target_angle + float(motion.correction_rad) * side, 0.045, float(motion.preview_alpha), float(motion.aim_duration))
	if sequence != _ai_visual_sequence:
		return false

	_set_ai_preparation_state(AI_ADJUSTING)
	var adjustment_count := int(motion.adjustments)
	for adjustment_index in range(adjustment_count):
		var remaining_ratio := float(adjustment_count - adjustment_index - 1) / float(maxi(adjustment_count, 1))
		var adjustment_angle := target_angle
		if adjustment_index < adjustment_count - 1:
			adjustment_angle += float(motion.correction_rad) * remaining_ratio * (-side if adjustment_index % 2 == 0 else side)
		await _tween_ai_cue_visual(adjustment_angle, 0.025, float(motion.preview_alpha), float(motion.adjustment_duration))
		if sequence != _ai_visual_sequence:
			return false

	# O recuo é derivado diretamente da potência já escolhida pelo planejador.
	# A última mira termina exatamente no vetor que será entregue à física.
	_set_ai_preparation_state(AI_PULLING)
	await _tween_ai_cue_visual(target_angle, float(motion.pull_target), float(motion.preview_alpha), float(motion.pull_duration), Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
	if sequence != _ai_visual_sequence:
		return false

	# Se o jogador abriu as configurações, conserva o taco recuado. O movimento
	# de impacto só começa quando a partida volta, preservando a sincronia.
	while paused:
		if not is_inside_tree() or sequence != _ai_visual_sequence:
			return false
		await get_tree().process_frame
	_set_ai_preparation_state(AI_SHOOTING)
	await _tween_ai_cue_visual(target_angle, 0.0, 0.0, float(motion.strike_duration), Tween.TRANS_EXPO, Tween.EASE_IN)
	return sequence == _ai_visual_sequence

func _complete_ai_cue_visual() -> void:
	_ai_cue_visible = false
	cue_pull = 0.0
	_ai_aim_preview_alpha = 0.0
	_set_ai_preparation_state(AI_WAITING, false)
	queue_redraw()

func _reset_ai_cue_visual() -> void:
	_ai_visual_sequence += 1
	_ai_cue_visible = false
	cue_pull = 0.0
	_ai_cue_target_power = 0.0
	_ai_aim_preview_alpha = 0.0
	_ai_aim_preview_distance = 0.0
	_set_ai_preparation_state(AI_IDLE, false)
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
	ball.motion_state = &"SLEEPING"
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
	_sync_ball_sphere_sprites(true)
	queue_redraw()

func _setup_lucky_ball_mode() -> void:
	if lucky_ball_mode != null:
		return
	lucky_ball_mode = LUCKY_BALL_GAME_MODE.new() as LuckyBallGameMode
	lucky_ball_mode.name = "LuckyBallGameMode"
	add_child(lucky_ball_mode)
	lucky_ball_mode.roulette_started.connect(_on_lucky_roulette_started)
	lucky_ball_mode.roulette_step.connect(_on_lucky_roulette_step)
	lucky_ball_mode.target_selected.connect(_on_lucky_target_selected)
	lucky_ball_mode.score_changed.connect(_on_lucky_score_changed)
	lucky_ball_mode.state_changed.connect(_on_lucky_state_changed)
	lucky_ball_mode.feedback_requested.connect(_on_lucky_feedback)
	lucky_ball_mode.aiming_ready.connect(_on_lucky_aiming_ready)
	lucky_ball_mode.match_finished.connect(_on_lucky_match_finished)
	lucky_ball_mode.audio_hook_requested.connect(_on_lucky_audio_hook)

func _on_lucky_roulette_started(candidates: Array[int], duration: float, final_ball: bool) -> void:
	lucky_ball_roulette_started.emit(candidates, duration, final_ball)

func _on_lucky_roulette_step(ball_number: int) -> void:
	lucky_ball_roulette_step.emit(ball_number)

func _on_lucky_target_selected(ball_number: int) -> void:
	lucky_ball_target_selected.emit(ball_number)
	queue_redraw()

func _on_lucky_score_changed(scores: Array[int], scoring_player: int, points: int) -> void:
	mode_score = int(scores[0])
	rival_score = int(scores[1])
	lucky_ball_score_changed.emit(scores, scoring_player, points)
	_emit_mode_stats()

func _on_lucky_state_changed(next_state: StringName) -> void:
	lucky_ball_state_changed.emit(next_state)
	queue_redraw()

func _on_lucky_feedback(kind: StringName, ball_number: int, message: String) -> void:
	lucky_ball_feedback.emit(kind, ball_number, message)
	status_changed.emit(message)

func _on_lucky_audio_hook(_event_name: StringName) -> void:
	# Hook intencional: os IDs específicos serão ligados quando os assets de som
	# existirem. Não inventamos caminhos nem reproduzimos efeitos substitutos.
	pass

func _move_cue_ball(screen_position: Vector2) -> void:
	var cue := _ball_by_number(0)
	if cue == null:
		return
	var candidate := (screen_position - _table_origin) / _render_scale
	var bounds := _ball_in_hand_bounds()
	candidate.x = clampf(candidate.x, bounds.position.x, bounds.end.x)
	candidate.y = clampf(candidate.y, bounds.position.y, bounds.end.y)
	if _cue_placement_is_valid(candidate, cue):
		cue.position = candidate
		cue.previous_position = cue.position
		_emit_network_cue_placement(false)
	queue_redraw()

func _emit_network_cue_placement(committed: bool) -> void:
	if not lan_mode or not _is_local_turn():
		return
	var cue := _ball_by_number(0)
	if cue == null:
		return
	var now := Time.get_ticks_msec()
	if not committed and _network_cue_placement_last_msec > 0 and now - _network_cue_placement_last_msec < NETWORK_CUE_PLACEMENT_PREVIEW_INTERVAL_MSEC:
		return
	_network_cue_placement_last_msec = now
	lan_cue_placement_requested.emit(cue.position, committed)

func _finish_ball_in_hand_placement() -> void:
	var cue := _ball_by_number(0)
	if cue == null or not _cue_placement_is_valid(cue.position, cue):
		status_changed.emit("BOLA NA MÃO • escolha uma área livre da mesa")
		_haptic(12)
		queue_redraw()
		return
	if lan_mode:
		_emit_network_cue_placement(true)
	if lan_mode and not lan_authoritative:
		_set_ball_in_hand(false)
		controls_locked = true
		status_changed.emit("Posição enviada ao anfitrião…")
		return
	_set_ball_in_hand(false)
	status_changed.emit(&"status_your_turn")
	_emit_network_state_now()

func perform_remote_cue_placement(requested_position: Vector2, committed: bool = true) -> bool:
	if not lan_mode or _get_current_player() == local_player or not ball_in_hand:
		return false
	if not is_finite(requested_position.x) or not is_finite(requested_position.y):
		return false
	var cue := _ball_by_number(0)
	if cue == null:
		return false
	var previous := cue.position
	var bounds := _ball_in_hand_bounds()
	var candidate := Vector2(
		clampf(requested_position.x, bounds.position.x, bounds.end.x),
		clampf(requested_position.y, bounds.position.y, bounds.end.y)
	)
	if not _cue_placement_is_valid(candidate, cue):
		cue.position = previous
		return false
	cue.position = candidate
	cue.previous_position = candidate
	_sync_ball_sphere_sprites(true)
	if not committed:
		queue_redraw()
		return true
	_set_ball_in_hand(false)
	controls_locked = true
	_network_status = String(&"status_ai_thinking")
	if lan_authoritative:
		_emit_network_state_now()
	return true

func _position_overlaps_ball(candidate: BallState) -> bool:
	for ball in balls:
		if ball != candidate and not ball.pocketed and ball.position.distance_to(candidate.position) < BALL_RADIUS * 2.1:
			return true
	return false

func _ball_in_hand_bounds() -> Rect2:
	# A borda jogável começa depois da borracha, não na borda matemática da
	# mesa. Isso impede que a branca nasça dentro do colisor da tabela/mandíbula.
	var inset := CUSHION_DEPTH + BALL_RADIUS + JAW_FACE_THICKNESS + BALL_IN_HAND_CLEARANCE
	var maximum_x := OPENING_PLACEMENT_MAX_X if _opening_placement_active else TABLE_SIZE.x - inset
	return Rect2(Vector2(inset, inset), Vector2(maxf(1.0, maximum_x - inset), TABLE_SIZE.y - inset * 2.0))

func _cue_placement_is_valid(candidate_position: Vector2, cue: BallState = null) -> bool:
	var bounds := _ball_in_hand_bounds()
	if candidate_position.x < bounds.position.x or candidate_position.x > bounds.end.x or candidate_position.y < bounds.position.y or candidate_position.y > bounds.end.y:
		return false
	for ball in balls:
		if ball != cue and not ball.pocketed and candidate_position.distance_to(ball.position) < BALL_RADIUS * 2.1:
			return false
	for obstacle: StaticObstacle in challenge_obstacles:
		if candidate_position.distance_to(obstacle.position) < BALL_RADIUS + obstacle.radius + BALL_IN_HAND_CLEARANCE:
			return false
	var collision_radius := BALL_RADIUS + JAW_FACE_THICKNESS + BALL_IN_HAND_CLEARANCE
	for segment in _cushion_collision_segments():
		var start: Vector2 = segment[0]
		var finish: Vector2 = segment[1]
		var edge := finish - start
		var length_squared := edge.length_squared()
		if length_squared <= 0.001:
			continue
		var along := clampf((candidate_position - start).dot(edge) / length_squared, 0.0, 1.0)
		if candidate_position.distance_to(start + edge * along) < collision_radius:
			return false
	for pocket in _pocket_positions():
		if candidate_position.distance_to(pocket) <= _pocket_capture_radius(pocket) + BALL_IN_HAND_CLEARANCE:
			return false
	return true

func _safe_ai_ball_in_hand_target(requested_position: Vector2, cue: BallState) -> Vector2:
	var bounds := _ball_in_hand_bounds()
	var candidate := Vector2(
		clampf(requested_position.x, bounds.position.x, bounds.end.x),
		clampf(requested_position.y, bounds.position.y, bounds.end.y)
	)
	if _cue_placement_is_valid(candidate, cue):
		return candidate
	if _cue_placement_is_valid(cue.position, cue):
		return cue.position
	var step := BALL_RADIUS * 2.5
	var y := bounds.position.y
	while y <= bounds.end.y:
		var x := bounds.position.x
		while x <= bounds.end.x:
			candidate = Vector2(x, y)
			if _cue_placement_is_valid(candidate, cue):
				return candidate
			x += step
		y += step
	return bounds.get_center()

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
	return _cached_pockets if not _cached_pockets.is_empty() else TABLE_GEOMETRY.pocket_positions()

func get_pocket_screen_positions() -> PackedVector2Array:
	var result := PackedVector2Array()
	for pocket: Vector2 in _pocket_positions():
		result.append(_table_to_screen(pocket))
	return result

func _pocket_capture_radius(pocket: Vector2) -> float:
	return TABLE_GEOMETRY.pocket_capture_radius(pocket)

static func _pocket_corner_opening_for_test() -> float:
	return TABLE_GEOMETRY.pocket_corner_opening()

func _pocket_jaw_segments() -> Array[PackedVector2Array]:
	return TABLE_GEOMETRY.pocket_jaw_segments()

func _cushion_collision_segments() -> Array[PackedVector2Array]:
	if not _cached_cushion_segments.is_empty():
		return _cached_cushion_segments
	_cached_cushion_segments = TABLE_GEOMETRY.cushion_collision_segments()
	return _cached_cushion_segments

func _resolve_cushion_collision(ball: BallState) -> bool:
	# Colisor-cápsula: cobre a face inclinada e suas duas pontas. A normal vem
	# do ponto real de contato, então impactos vindos do centro da mesa, da
	# lateral ou da entrada da caçapa não atravessam a borracha azul.
	var collision_radius := BALL_RADIUS + JAW_FACE_THICKNESS
	# Todos os segmentos estão junto às quatro bordas e chegam no máximo até
	# CUSHION_DEPTH. Rejeitar o retângulo interno evita testar 18 cápsulas para
	# cada bola, em cada subpasso, sem alterar nenhuma região de colisão.
	var inner_limit := CUSHION_DEPTH + collision_radius
	if ball.position.x > inner_limit and ball.position.x < TABLE_SIZE.x - inner_limit and ball.position.y > inner_limit and ball.position.y < TABLE_SIZE.y - inner_limit:
		return false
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
	ball.motion_state = &"MOVING"
	return true

func _input(event: InputEvent) -> void:
	if controls_locked or paused or _rack_preparation_active() or not _is_local_turn():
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
			_emit_network_cue_pose(PoolStateCodec.CuePhase.PREPARE, true)
			if _is_touching_side_cue_handle(touch.position):
				_begin_side_power_control(touch.index, touch.position)
			elif cue != null and not (edge_cue and _edge_handle_overlaps_cue_ball()) and touch.position.distance_to(_table_to_screen(cue.position)) <= 44.0:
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
			_finish_power_control()
		elif not touch.pressed and touch.index == _drag_touch:
			_drag_touch = -1
	elif event is InputEventScreenDrag and ball_in_hand and (event as InputEventScreenDrag).index == _placing_touch:
		_move_cue_ball((event as InputEventScreenDrag).position)
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _pull_touch:
		var pull_drag := event as InputEventScreenDrag
		if _pull_from_side_control:
			_update_side_power_control(pull_drag.position)
		else:
			var back_direction := -Vector2.RIGHT.rotated(aim_angle)
			var signed_pull := (pull_drag.position - _pull_start).dot(back_direction)
			if _pull_inverted:
				# Perto da borda, aceita tanto puxar para fora quanto deslizar para dentro.
				signed_pull = absf(signed_pull)
			cue_pull = clampf(signed_pull / 240.0, 0.0, 1.0)
			pull_changed.emit(cue_pull)
			_emit_network_cue_pose(PoolStateCodec.CuePhase.POWER)
			queue_redraw()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _drag_touch:
		var drag := event as InputEventScreenDrag
		var relative := drag.relative if not drag.relative.is_zero_approx() else drag.position - _last_drag
		_apply_relative_aim_drag(relative)
		_last_drag = drag.position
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
			_emit_network_cue_pose(PoolStateCodec.CuePhase.PREPARE, true)
			if _is_touching_side_cue_handle(mouse_button.position):
				_begin_side_power_control(999, mouse_button.position)
			elif cue != null and not (edge_cue and _edge_handle_overlaps_cue_ball()) and mouse_button.position.distance_to(_table_to_screen(cue.position)) <= 44.0:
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
			_finish_power_control()
		elif not mouse_button.pressed and _drag_touch == 999:
			_drag_touch = -1
	elif event is InputEventMouseMotion and ball_in_hand and _placing_touch == 999:
		_move_cue_ball((event as InputEventMouseMotion).position)
	elif event is InputEventMouseMotion and _pull_touch == 999:
		var mouse_pull := event as InputEventMouseMotion
		if _pull_from_side_control:
			_update_side_power_control(mouse_pull.position)
		else:
			var mouse_back_direction := -Vector2.RIGHT.rotated(aim_angle)
			cue_pull = clampf(cue_pull + mouse_pull.relative.dot(mouse_back_direction) / 240.0, 0.0, 1.0)
			pull_changed.emit(cue_pull)
			_emit_network_cue_pose(PoolStateCodec.CuePhase.POWER)
			queue_redraw()
	elif event is InputEventMouseMotion and _drag_touch == 999:
		var mouse_aim := event as InputEventMouseMotion
		var mouse_relative := mouse_aim.relative if not mouse_aim.relative.is_zero_approx() else mouse_aim.position - _last_drag
		_apply_relative_aim_drag(mouse_relative)
		_last_drag = mouse_aim.position

func _apply_relative_aim_drag(screen_delta: Vector2) -> void:
	var horizontal := screen_delta.x
	if is_zero_approx(horizontal):
		return
	var sensitivity := float(_setting(&"sensitivity", 1.0)) * _player_aim_input_scale()
	var control_scheme := String(_setting(&"control_scheme", "simplified"))
	# Pequenos deslocamentos recebem uma zona fina linear; gestos maiores
	# convergem suavemente para a velocidade normal, sem aceleração brusca. O
	# esquema avançado amplia essa faixa fina sem alterar a resposta dos gestos
	# largos nem a precisão física da tacada.
	var fine_floor := 0.36 if control_scheme == "advanced" else 0.58
	var fine_factor := lerpf(fine_floor, 1.0, clampf((absf(horizontal) - 2.0) / 30.0, 0.0, 1.0))
	aim_angle = wrapf(aim_angle + horizontal * 0.0041 * sensitivity * fine_factor, -PI, PI)
	_emit_network_cue_pose(PoolStateCodec.CuePhase.AIM)
	queue_redraw()

func _begin_side_power_control(pointer_id: int, screen_position: Vector2) -> void:
	_pull_touch = pointer_id
	_pull_start = screen_position
	_pull_inverted = false
	_pull_from_side_control = true
	_power_control_pressed = true
	_emit_network_cue_pose(PoolStateCodec.CuePhase.PREPARE, true)
	_update_side_power_control(screen_position)

func _update_side_power_control(screen_position: Vector2) -> void:
	var track := _side_power_track_rect()
	if track.size.y <= 1.0:
		return
	cue_pull = clampf((screen_position.y - track.position.y) / track.size.y, 0.0, 1.0)
	pull_changed.emit(cue_pull)
	_emit_network_cue_pose(PoolStateCodec.CuePhase.POWER)
	queue_redraw()

func _finish_power_control() -> void:
	var released_power := cue_pull
	var release_mouse_capture := _pull_touch == 999 and not _pull_from_side_control
	_pull_touch = -1
	_pull_inverted = false
	_pull_from_side_control = false
	_power_control_pressed = false
	if release_mouse_capture:
		_release_mouse_capture()
	cue_pull = 0.0
	pull_changed.emit(0.0)
	if released_power >= 0.035:
		shot_power = clampf(released_power, 0.08, 1.0)
		shoot()
	else:
		_emit_network_cue_pose(PoolStateCodec.CuePhase.END, true)
		queue_redraw()

func _release_mouse_capture() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.warp_mouse(_mouse_restore_position)

func cancel_pointer_control() -> void:
	var release_mouse_capture := _reset_pointer_control_state()
	_emit_network_cue_pose(PoolStateCodec.CuePhase.END, true)
	if release_mouse_capture:
		_release_mouse_capture()
	queue_redraw()

func _pointer_control_active() -> bool:
	return _pull_touch != -1 or _drag_touch != -1 or _placing_touch != -1 or _power_control_pressed or cue_pull > 0.0

func _reset_pointer_control_state() -> bool:
	var release_mouse_capture := _pull_touch == 999 and not _pull_from_side_control
	_pull_touch = -1
	_drag_touch = -1
	_placing_touch = -1
	_pull_inverted = false
	_pull_from_side_control = false
	_power_control_pressed = false
	cue_pull = 0.0
	pull_changed.emit(0.0)
	return release_mouse_capture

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

func _side_cue_handle_rect() -> Rect2:
	if _power_control_area.size.x > 1.0 and _power_control_area.size.y > 1.0:
		# A gaveta e o controle de força ocupam a mesma linha do HUD. Usar toda
		# a altura do slot mantém a hitbox invisível e o percurso do taco alinhados
		# à gaveta, sem alterar o cálculo da força ou sua área de toque.
		var responsive_width := 62.0 if _power_control_area.size.x <= 86.0 else 76.0
		var responsive_height := _power_control_area.size.y
		return Rect2(
			_power_control_area.get_center() - Vector2(responsive_width, responsive_height) * 0.5,
			Vector2(responsive_width, responsive_height)
		)
	var table_rect := Rect2(_table_origin, TABLE_SIZE * _render_scale)
	var viewport_size := get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	var width := maxf(56.0, 58.0 * _render_scale)
	var height := clampf(table_rect.size.y * 0.72, 216.0, 400.0)
	var x := maxf(10.0, table_rect.position.x - width - 15.0 * _render_scale)
	var y := clampf(table_rect.get_center().y - height * 0.5, 10.0, viewport_size.y - height - 10.0)
	return Rect2(Vector2(x, y), Vector2(width, height))

func _is_touching_side_cue_handle(screen_position: Vector2) -> bool:
	var panel := _side_cue_handle_rect()
	# Visual estreito como a referência, mas hitbox confortável e inteiramente
	# contida na coluna reservada do controle.
	var touch_area := Rect2(panel.position - Vector2(12.0, 18.0), panel.size + Vector2(24.0, 36.0))
	return touch_area.has_point(screen_position)

func _side_power_track_rect() -> Rect2:
	var panel := _side_cue_handle_rect()
	return Rect2(panel.get_center().x - 4.0, panel.position.y + 44.0, 8.0, maxf(1.0, panel.size.y - 76.0))

func _cue_uses_edge_handle() -> bool:
	return _ball_by_number(0) != null

func _edge_handle_overlaps_cue_ball() -> bool:
	var cue := _ball_by_number(0)
	if cue == null:
		return false
	var direction := Vector2.RIGHT.rotated(aim_angle)
	var cue_points := _cue_screen_segment(cue, direction)
	var handle_pos := Vector2(cue_points.handle)
	if _cue_uses_edge_handle():
		handle_pos = _side_cue_handle_rect().get_center()
	return handle_pos.distance_to(_table_to_screen(cue.position)) <= 42.0 * _render_scale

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
	var band_count := 6 if _resolved_graphics_quality == &"low" else 12
	for band_index in range(band_count):
		var progress := float(band_index) / float(band_count - 1)
		var band_height := table_rect.size.y / float(band_count) + 1.0
		var band := Rect2(table_rect.position + Vector2(0, band_index * table_rect.size.y / float(band_count)), Vector2(table_rect.size.x, band_height))
		var band_color := felt_color.lightened(0.13 * (1.0 - progress)).darkened(0.055 * progress)
		draw_rect(band, band_color, true, -1.0, true)
	draw_rect(table_rect.grow(-4.0 * render_scale), felt_color.lightened(0.16), false, 1.15 * render_scale, true)
	_draw_table_style_details(table_rect, render_scale)
	if _resolved_graphics_quality == &"high" and cloth_cosmetic_style in ["neon", "carbon", "cosmic"]:
		for detail_index in range(6):
			var detail_x := table_rect.position.x + table_rect.size.x * (float(detail_index) + 0.5) / 6.0
			draw_circle(Vector2(detail_x, table_rect.get_center().y), 1.2 * render_scale, Color(table_accent, 0.19), true, -1.0, true)

func _draw_table_style_details(table_rect: Rect2, render_scale: float) -> void:
	var outer := table_rect.grow(27.0 * render_scale)
	var top_y := table_rect.position.y - 23.0 * render_scale
	var bottom_y := table_rect.end.y + 23.0 * render_scale
	match table_cosmetic_style:
		"modern":
			# Insertos segmentados e cantos metálicos deixam o chassi moderno
			# visualmente angular, sem alterar a geometria física da mesa.
			for segment_index in range(4):
				var segment_start := table_rect.position.x + table_rect.size.x * (float(segment_index) + 0.12) / 4.0
				var segment_end := table_rect.position.x + table_rect.size.x * (float(segment_index) + 0.88) / 4.0
				draw_line(Vector2(segment_start, top_y), Vector2(segment_end, top_y), Color(table_accent, 0.84), 3.0 * render_scale, true)
				draw_line(Vector2(segment_start, bottom_y), Vector2(segment_end, bottom_y), Color(table_accent, 0.54), 2.0 * render_scale, true)
			for corner in [outer.position, Vector2(outer.end.x, outer.position.y), Vector2(outer.position.x, outer.end.y), outer.end]:
				draw_circle(corner, 8.5 * render_scale, rail_color.lightened(0.28), true, -1.0, true)
				draw_circle(corner, 4.5 * render_scale, table_accent.darkened(0.18), true, -1.0, true)
		"luxury":
			# Dupla marchetaria dourada e diamantes remetem a madeira nobre.
			draw_rect(table_rect.grow(25.0 * render_scale), Color(table_accent, 0.78), false, 2.3 * render_scale, true)
			draw_rect(table_rect.grow(19.0 * render_scale), Color(table_accent.lightened(0.22), 0.48), false, 1.15 * render_scale, true)
			for marker_index in range(1, 5):
				var marker_x := table_rect.position.x + table_rect.size.x * float(marker_index) / 5.0
				var diamond_size := 4.2 * render_scale
				for marker_y in [top_y, bottom_y]:
					draw_colored_polygon(PackedVector2Array([Vector2(marker_x, marker_y - diamond_size), Vector2(marker_x + diamond_size, marker_y), Vector2(marker_x, marker_y + diamond_size), Vector2(marker_x - diamond_size, marker_y)]), Color(table_accent, 0.92))
		"neon":
			# O contorno é parte do chassi real e permanece legível em LOW;
			# o segundo halo só aparece acima de LOW.
			draw_rect(outer, Color(table_accent, 0.88), false, 3.4 * render_scale, true)
			if _resolved_graphics_quality != &"low":
				draw_rect(table_rect.grow(31.0 * render_scale), Color(table_accent, 0.22), false, 6.5 * render_scale, true)
			for segment_index in range(3):
				var glow_start := table_rect.position.x + table_rect.size.x * (float(segment_index) + 0.18) / 3.0
				var glow_end := table_rect.position.x + table_rect.size.x * (float(segment_index) + 0.82) / 3.0
				draw_line(Vector2(glow_start, top_y), Vector2(glow_end, top_y), table_accent.lightened(0.20), 2.4 * render_scale, true)
				draw_line(Vector2(glow_start, bottom_y), Vector2(glow_end, bottom_y), Color(table_accent, 0.72), 2.4 * render_scale, true)
		"gold":
			# Moldura cerimonial com duas faixas e medalhões sólidos.
			draw_rect(outer, Color(table_accent, 0.95), false, 3.5 * render_scale, true)
			draw_rect(table_rect.grow(20.0 * render_scale), Color("#8f6415"), false, 2.0 * render_scale, true)
			for marker_index in range(1, 4):
				var medallion_x := table_rect.position.x + table_rect.size.x * float(marker_index) / 4.0
				for medallion_y in [top_y, bottom_y]:
					draw_circle(Vector2(medallion_x, medallion_y), 7.0 * render_scale, Color("#5b3b0b"), true, -1.0, true)
					draw_circle(Vector2(medallion_x, medallion_y), 4.5 * render_scale, table_accent.lightened(0.18), true, -1.0, true)
		"cosmic":
			# Pontos estelares determinísticos preservam custo previsível no Android.
			draw_rect(outer, Color(table_accent, 0.82), false, 2.8 * render_scale, true)
			if _resolved_graphics_quality != &"low":
				draw_rect(table_rect.grow(31.0 * render_scale), Color(table_accent, 0.16), false, 5.5 * render_scale, true)
			var star_count := 8 if _resolved_graphics_quality == &"low" else 16
			for star_index in range(star_count):
				var star_progress := (float(star_index) + 0.5) / float(star_count)
				var star_x := lerpf(table_rect.position.x + 18.0 * render_scale, table_rect.end.x - 18.0 * render_scale, star_progress)
				var star_y := top_y if star_index % 2 == 0 else bottom_y
				var star_radius := (1.4 + float(star_index % 3) * 0.65) * render_scale
				draw_circle(Vector2(star_x, star_y), star_radius, table_accent.lightened(0.28), true, -1.0, true)
		_:
			pass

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
		# O lábio vinho separa visualmente o aro decorativo do poço preto. Assim,
		# uma bola que apenas sobrepõe o aro numa entrada de lado não parece já
		# estar dentro da área física de captura.
		draw_circle(pocket_center, collar_radius - 5.0 * render_scale, rail_color.darkened(0.52), true, -1.0, true)
		draw_circle(pocket_center + Vector2(0, 2.5) * render_scale, capture_radius * 0.98 * render_scale, Color("#010207"), true, -1.0, true)
		draw_arc(pocket_center, collar_radius - 2.5 * render_scale, PI * 1.03, PI * 1.97, 32, rail_color.lightened(0.34), 2.2 * render_scale, true)
		draw_arc(pocket_center, capture_radius * 1.02 * render_scale, PI * 1.02, PI * 1.98, 30, Color("#596273"), 1.7 * render_scale, true)

func _draw_ball_shadow(ball: BallState) -> void:
	var preparation_scale: float = _rack_preparation.visual_scale(ball.number) if _rack_preparation_active() else 1.0
	if preparation_scale <= 0.0:
		return
	var center: Vector2 = _table_to_screen(_visual_ball_position(ball))
	var radius: float = BALL_RADIUS * _render_scale * preparation_scale
	var emission := float(ball_cosmetic_visual.get("emission", 0.0))
	if emission > 0.0 and cosmetic_effect_quality in [&"medium", &"high", &"ultra"]:
		var tint := Color(String(ball_cosmetic_visual.get("tint", "#ffffff")))
		draw_circle(center, radius * 1.38, Color(tint, emission * 0.18), true, -1.0, true)
	draw_circle(center + Vector2(2.5, 3.8) * _render_scale, radius * 1.13, Color(0, 0, 0, 0.17), true, -1.0, false)
	if _resolved_graphics_quality != &"low":
		draw_circle(center + Vector2(1.5, 2.4) * _render_scale, radius * 1.02, Color(0, 0, 0, 0.29), true, -1.0, false)

func _draw_ball_return_back_layer(table_scale: float) -> void:
	if _ball_return_rect.size.x <= 1.0 or _ball_return_rect.size.y <= 1.0:
		return
	var pocket_positions := _pocket_positions()
	var channel_y := _ball_return_rect.position.y + minf(35.0, _ball_return_rect.size.y - 20.0)
	# Estes tubos são desenhados antes do chassi da mesa. A moldura cobre o
	# trecho superior, portanto a conexão existe e fica realmente atrás dela.
	for route_index in range(3):
		var pocket_center := _table_to_screen(pocket_positions[route_index + 3])
		var tube_end := Vector2(pocket_center.x, channel_y)
		var tube_points := PackedVector2Array([
			pocket_center,
			Vector2(pocket_center.x, lerpf(pocket_center.y, channel_y, 0.62)),
			tube_end,
		])
		draw_polyline(tube_points, Color(0, 0, 0, 0.66), 38.0, true)
		draw_polyline(tube_points, rail_color.darkened(0.30), 32.0, true)
		draw_polyline(tube_points, felt_color.darkened(0.80), 21.0, true)
		draw_polyline(tube_points, Color(table_accent.lerp(Color.WHITE, 0.16), 0.52), 1.8, true)
	for return_event: Dictionary in _ball_return_events:
		var normalized_progress := clampf(float(return_event.time) / maxf(float(return_event.duration), 0.001), 0.0, 1.0)
		var state := _ball_return_visual_state(int(return_event.pocket_index), normalized_progress)
		var travel_distance := float(state.distance)
		var visual_angle := travel_distance / maxf(BALL_RADIUS * table_scale, 1.0)
		var frame := BallSpriteSheet.frame_for_angle(visual_angle)
		_draw_ball_atlas(Vector2(state.center), BALL_RADIUS * 2.0 * table_scale, int(return_event.number), frame)

func _ball_return_visual_state(pocket_index: int, progress: float) -> Dictionary:
	var safe_pocket_index := clampi(pocket_index, 0, 5)
	var route_index := posmod(safe_pocket_index, 3)
	var pocket_positions := _pocket_positions()
	var start := _table_to_screen(pocket_positions[safe_pocket_index])
	var lower_pocket := _table_to_screen(pocket_positions[route_index + 3])
	var channel_y := _ball_return_rect.position.y + minf(35.0, _ball_return_rect.size.y - 20.0)
	var finish := Vector2(lower_pocket.x, channel_y - (22.0 if route_index == 1 else 0.0))
	var clamped_progress := clampf(progress, 0.0, 1.0)
	var center: Vector2
	var distance: float
	if safe_pocket_index < 3:
		var internal_end := 0.72
		if clamped_progress < internal_end:
			var internal_progress := clamped_progress / internal_end
			var internal_ease := internal_progress * internal_progress * (3.0 - 2.0 * internal_progress)
			center = start.lerp(lower_pocket, internal_ease)
			distance = start.distance_to(center)
		else:
			var exit_progress := (clamped_progress - internal_end) / (1.0 - internal_end)
			var exit_ease := exit_progress * exit_progress * (3.0 - 2.0 * exit_progress)
			center = lower_pocket.lerp(finish, exit_ease)
			distance = start.distance_to(lower_pocket) + lower_pocket.distance_to(center)
	else:
		var exit_ease := clamped_progress * clamped_progress * (3.0 - 2.0 * clamped_progress)
		center = start.lerp(finish, exit_ease)
		distance = start.distance_to(center)
	return {"center":center, "distance":distance}

func _draw() -> void:
	var table_rect := Rect2(_table_origin, TABLE_SIZE * _render_scale)
	var table_scale := _render_scale
	_draw_ball_return_back_layer(table_scale)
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
	if game_mode == &"challenge":
		for obstacle: StaticObstacle in challenge_obstacles:
			_draw_challenge_obstacle(obstacle, table_scale)
	for ball in balls:
		if not ball.pocketed and not (ball.number == 0 and _cue_ball_uses_hand_visual()):
			_draw_ball_shadow(ball)
	if game_mode == &"lucky_ball":
		_draw_lucky_ball_target()
	if _lag_active:
		_draw_lag_visual(table_rect, table_scale)
	if game_mode == &"challenge":
		var target_zone: Dictionary = challenge_config.get("target_zone", {})
		if not target_zone.is_empty():
			var zone_center_value: Array = target_zone.get("center", [500.0, 250.0])
			var zone_center := _table_to_screen(Vector2(float(zone_center_value[0]), float(zone_center_value[1])))
			var zone_radius: float = float(target_zone.get("radius", 90.0)) * table_scale
			var zone_color := Color(String(target_zone.get("color", "#58e39b")))
			draw_circle(zone_center, zone_radius, Color(zone_color, 0.12), true, -1.0, true)
			draw_arc(zone_center, zone_radius, 0.0, TAU, 48, Color(zone_color, 0.88), maxf(2.0, 3.0 * table_scale), true)
			draw_circle(zone_center, 4.0 * table_scale, zone_color, true, -1.0, true)
		var bonus_zone: Dictionary = challenge_config.get("bonus_zone", {})
		if not bonus_zone.is_empty():
			var bonus_center_value: Array = bonus_zone.get("center", [500.0, 250.0])
			var bonus_center := _table_to_screen(Vector2(float(bonus_center_value[0]), float(bonus_center_value[1])))
			var bonus_radius: float = float(bonus_zone.get("radius", 105.0)) * table_scale
			var bonus_color := Color(String(bonus_zone.get("color", "#f6c85f")))
			draw_circle(bonus_center, bonus_radius, Color(bonus_color, 0.07), true, -1.0, true)
			draw_arc(bonus_center, bonus_radius, 0.0, TAU, 40, Color(bonus_color, 0.72), maxf(1.5, 2.0 * table_scale), true)
		var marked_pocket: int = int(challenge_config.get("required_pocket", -1))
		if marked_pocket >= 0 and marked_pocket < 6:
			draw_arc(_table_to_screen(_pocket_positions()[marked_pocket]), POCKET_RADIUS * 1.5 * table_scale, 0, TAU, 24, Color("#58e39b"), maxf(3.0, 3.0 * table_scale), true)
	if physics_debug_enabled:
		_draw_physics_debug()
	for effect in _impact_effects:
		var impact_progress := float(effect.time) / 0.16
		var impact_center := _table_to_screen(effect.position)
		var impact_points := 10 if _resolved_graphics_quality == &"low" else 18
		draw_arc(impact_center, float(effect.size) * table_scale * (1.0 + impact_progress), 0, TAU, impact_points, Color(effect.color, (1.0 - impact_progress) * 0.48), maxf(1.0, 2.0 * table_scale), _resolved_graphics_quality != &"low")
	for effect in _pocket_effects:
		var pocket_progress := float(effect.time) / 0.42
		var effect_center := _table_to_screen(effect.position)
		var effect_radius := BALL_RADIUS * table_scale * lerpf(1.0, 0.18, pocket_progress)
		_draw_ball_atlas(
			effect_center + Vector2(0, pocket_progress * 8.0),
			effect_radius * 2.0,
			int(effect.number),
			int(effect.get("frame", 0)),
			float(effect.get("sprite_rotation", 0.0)),
			Color(1, 1, 1, 1.0 - pocket_progress)
		)
		draw_arc(effect_center, _pocket_capture_radius(Vector2(effect.position)) * table_scale * (0.72 + pocket_progress * 0.6), 0, TAU, 24, Color(table_accent, (1.0 - pocket_progress) * 0.7), 2.0 * table_scale, true)
	_draw_cosmetic_effects(table_scale)
	if _cue_sprite != null:
		_cue_sprite.visible = false
	if _power_cue_sprite != null:
		_power_cue_sprite.visible = false
	if _remote_cue_sprite != null:
		_remote_cue_sprite.visible = false
	if _rival_cue_sprite != null:
		_rival_cue_sprite.visible = false
	if ball_in_hand and not controls_locked and not _rack_preparation_active():
		_draw_ball_in_hand()
	elif not controls_locked and not _rack_preparation_active() and _is_local_turn():
		_draw_aim()
		_draw_side_cue_handle()
	elif _remote_cue_visible and not ball_in_hand:
		var remote_cue := _ball_by_number(0)
		if remote_cue != null and not remote_cue.pocketed:
			var saved_pull := cue_pull
			cue_pull = _remote_cue_pull
			_draw_remote_cosmetic_cue(remote_cue, Vector2.RIGHT.rotated(_remote_cue_angle))
			cue_pull = saved_pull
	elif _ai_cue_visible:
		var ai_cue := _ball_by_number(0)
		if ai_cue != null and not ai_cue.pocketed:
			_draw_ai_aim_preview(ai_cue)
			_draw_rival_cue(ai_cue, Vector2.RIGHT.rotated(aim_angle))
	if _opening_draw_visible:
		_draw_opening_draw()

func _draw_cosmetic_effects(table_scale: float) -> void:
	var low_detail := cosmetic_effect_quality == &"low"
	var primary_arc_points := 10 if low_detail else 18
	var secondary_arc_points := 8 if low_detail else 16
	var antialiased := not low_detail
	for effect in _cosmetic_effect_pool.entries():
		if not bool(effect.active):
			continue
		var duration := maxf(0.08, float(effect.duration))
		var progress := clampf(float(effect.time) / duration, 0.0, 1.0)
		var center := _table_to_screen(Vector2(effect.position))
		var direction := Vector2(effect.direction)
		var color := Color(effect.color)
		var effect_kind := String(effect.kind)
		var alpha := 1.0 - progress
		var radius := float(effect.size) * table_scale * lerpf(1.2, 5.2, progress)
		match effect_kind:
			"fire":
				draw_circle(center, radius * 0.58, Color(color, alpha * 0.15), true, -1.0, antialiased)
				draw_arc(center, radius, 0, TAU, primary_arc_points, Color(color.lightened(0.24), alpha * 0.88), maxf(1.4, 2.8 * table_scale), antialiased)
				draw_arc(center, radius * 0.68, 0, TAU, secondary_arc_points, Color(Color("#ffcf64"), alpha * 0.72), maxf(1.0, 1.8 * table_scale), antialiased)
				for flame_index in range(3):
					var flame_angle := -0.92 + float(flame_index) * 0.92 + progress * 0.34
					var flame_axis := direction.rotated(flame_angle)
					var flame_start := center + flame_axis * radius * 0.46
					var flame_tip := center + flame_axis * radius * (1.15 + float(flame_index % 2) * 0.18)
					draw_line(flame_start, flame_tip, Color(color, alpha * 0.90), maxf(2.0, radius * 0.18), antialiased)
					draw_circle(flame_tip, maxf(1.5, radius * 0.11), Color(Color("#ffe39a"), alpha * 0.94), true, -1.0, antialiased)
			"energy":
				draw_arc(center, radius, -0.20, PI * 0.72, secondary_arc_points, Color(color.lightened(0.28), alpha * 0.96), maxf(1.5, 3.0 * table_scale), antialiased)
				draw_arc(center, radius, PI * 0.92, PI * 1.84, secondary_arc_points, Color(color, alpha * 0.78), maxf(1.0, 2.0 * table_scale), antialiased)
				draw_circle(center, radius * 0.32, Color(color, alpha * 0.18), true, -1.0, antialiased)
				var bolt_axis := direction.normalized()
				var bolt_side := bolt_axis.rotated(PI * 0.5)
				var bolt_points := PackedVector2Array([
					center - bolt_axis * radius,
					center - bolt_axis * radius * 0.35 + bolt_side * radius * 0.22,
					center + bolt_axis * radius * 0.12 - bolt_side * radius * 0.18,
					center + bolt_axis * radius,
				])
				draw_polyline(bolt_points, Color(color.lightened(0.42), alpha * 0.96), maxf(1.8, radius * 0.14), antialiased)
			"neon":
				draw_arc(center, radius * 1.08, 0, TAU, primary_arc_points, Color(color, alpha * 0.28), maxf(2.0, 4.5 * table_scale), antialiased)
				draw_arc(center, radius, 0, TAU, primary_arc_points, Color(color.lightened(0.35), alpha * 0.94), maxf(1.2, 2.2 * table_scale), antialiased)
			"ice":
				draw_arc(center, radius * 0.82, 0, TAU, secondary_arc_points, Color(color, alpha * 0.56), maxf(1.0, 1.7 * table_scale), antialiased)
			"cosmic":
				draw_circle(center, radius * 0.74, Color(color, alpha * 0.12), true, -1.0, antialiased)
				draw_arc(center, radius, progress * PI, progress * PI + PI * 1.45, primary_arc_points, Color(color.lightened(0.20), alpha * 0.84), maxf(1.2, 2.3 * table_scale), antialiased)
			"stars":
				draw_arc(center, radius * 0.76, 0, TAU, secondary_arc_points, Color(color, alpha * 0.44), maxf(1.0, 1.6 * table_scale), antialiased)
			_:
				draw_arc(center, radius, 0, TAU, secondary_arc_points, Color(color, alpha * 0.72), maxf(1.0, 2.0 * table_scale), antialiased)
		var density := int(effect.density)
		for particle_index in range(density):
			var angle := float(particle_index) * TAU / float(density) + float(effect.time) * (2.0 if effect_kind == "cosmic" else 0.8)
			var spread := direction.rotated(angle) * radius * (0.7 + float(particle_index % 3) * 0.16)
			var particle_position := center + spread
			match effect_kind:
				"fire":
					var spark_start := center.lerp(particle_position, 0.34)
					draw_line(spark_start, particle_position, Color(color, alpha * 0.82), maxf(1.2, 2.0 * table_scale), antialiased)
					draw_circle(particle_position, maxf(1.2, (2.5 - progress) * table_scale), Color(Color("#ffe39a"), alpha * 0.90), true, -1.0, antialiased)
				"energy":
					var electric_mid := center.lerp(particle_position, 0.54) + direction.rotated(angle + PI * 0.5) * radius * 0.12
					draw_polyline(PackedVector2Array([center.lerp(particle_position, 0.24), electric_mid, particle_position]), Color(color.lightened(0.32), alpha * 0.92), maxf(1.2, 2.0 * table_scale), antialiased)
				"ice":
					var shard_size := maxf(2.2, radius * 0.18)
					var shard_axis := direction.rotated(angle)
					draw_line(particle_position - shard_axis * shard_size, particle_position + shard_axis * shard_size, Color(color.lightened(0.30), alpha * 0.88), maxf(1.0, 1.8 * table_scale), antialiased)
					draw_line(particle_position, particle_position + shard_axis.rotated(PI * 0.5) * shard_size * 0.62, Color(Color.WHITE, alpha * 0.70), maxf(1.0, 1.2 * table_scale), antialiased)
				"cosmic", "stars":
					var star_size := maxf(2.0, radius * 0.16)
					draw_line(particle_position - Vector2(star_size, 0), particle_position + Vector2(star_size, 0), Color(color.lightened(0.38), alpha * 0.94), maxf(1.0, 1.5 * table_scale), antialiased)
					draw_line(particle_position - Vector2(0, star_size), particle_position + Vector2(0, star_size), Color(color.lightened(0.18), alpha * 0.86), maxf(1.0, 1.5 * table_scale), antialiased)
				_:
					draw_circle(particle_position, maxf(1.0, (1.8 - progress) * table_scale), Color(color, alpha * 0.74), true, -1.0, antialiased)


func _draw_opening_draw() -> void:
	# This transient card is shown only while controls are locked, before play.
	# Keeping it inside the stable table canvas restores the draw animation without
	# allowing it to influence the table layout.
	var table_rect := Rect2(_table_origin, TABLE_SIZE * _render_scale)
	# Reserve the horizontal lane between the cue ball and the rack. Ball visuals
	# are child Sprite2Ds, so keeping the card out of their bounds also preserves
	# the intended canvas order without adding another overlay Node.
	var ball_margin := BALL_RADIUS * _render_scale + 18.0
	var panel_left := table_rect.position.x + 24.0
	var panel_right := table_rect.end.x - 24.0
	for ball in balls:
		if ball.pocketed:
			continue
		var ball_x := _table_to_screen(_visual_ball_position(ball)).x
		if ball.number == 0:
			panel_left = maxf(panel_left, ball_x + ball_margin)
		else:
			panel_right = minf(panel_right, ball_x - ball_margin)
	var available_width := maxf(panel_right - panel_left, 1.0)
	var panel_width := minf(340.0, available_width)
	var panel_center_x := (panel_left + panel_right) * 0.5
	if panel_width < 220.0:
		panel_width = minf(280.0, table_rect.size.x * 0.42)
		panel_center_x = table_rect.get_center().x
	var panel_size := Vector2(panel_width, minf(128.0, table_rect.size.y * 0.44))
	panel_size.y = maxf(panel_size.y, 96.0)
	var panel := Rect2(Vector2(panel_center_x, table_rect.get_center().y) - panel_size * 0.5, panel_size)
	var pulse := 0.5 + sin(_opening_draw_phase * 5.2) * 0.5
	draw_rect(panel.grow(5.0), Color(0.02, 0.03, 0.08, 0.38), true)
	draw_rect(panel, Color(0.055, 0.06, 0.13, 0.96), true)
	draw_rect(panel, Color(table_accent, 0.62 + pulse * 0.22), false, 2.0, true)
	var font := ThemeDB.fallback_font
	var title := ("%s COMEÇA" % _opening_starter_name()) if _opening_draw_result_revealed else ("DISPUTA DE SAÍDA • RESULTADO" if _opening_method == "DISPUTA" else "SORTEANDO QUEM COMEÇA…")
	var title_size := maxi(14, roundi(18.0 * minf(_render_scale, 1.0)))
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

func _draw_lag_visual(table_rect: Rect2, table_scale: float) -> void:
	var font := ThemeDB.fallback_font
	var cue := _ball_by_number(0)
	for participant in range(2):
		var has_position: bool = _lag_finished[participant] or participant == _lag_player
		if not has_position:
			continue
		var table_position: Vector2 = _lag_positions[participant] if _lag_finished[participant] else Vector2(230.0, 165.0 if participant == 0 else 335.0)
		var current_ball: bool = participant == _lag_player and cue != null
		if current_ball:
			table_position = _visual_ball_position(cue)
		var center := _table_to_screen(table_position)
		var participant_color := Color("#55e7ee") if participant == 0 else Color("#e4b85a")
		var won: bool = _lag_result_visible and _lag_winner == participant
		var lost: bool = _lag_result_visible and _lag_winner >= 0 and not won
		var ring_color := Color("#62ef9b") if won else (Color("#7f8294") if lost else participant_color)
		if not current_ball or cue.pocketed:
			draw_circle(center + Vector2(2.0, 3.0) * table_scale, BALL_RADIUS * 1.12 * table_scale, Color(0, 0, 0, 0.26), true, -1.0, true)
			_draw_ball_atlas(center, BALL_RADIUS * 2.0 * table_scale, 0, 0)
		var ring_radius := BALL_RADIUS * (1.85 if won else 1.55) * table_scale
		draw_circle(center, ring_radius, Color(ring_color, 0.10 if not won else 0.20), true, -1.0, true)
		draw_arc(center, ring_radius, 0.0, TAU, 24, ring_color, maxf(2.0, (3.2 if won else 2.2) * table_scale), true)
		var participant_name := "VOCÊ" if participant == 0 else rival_name.to_upper()
		var detail := participant_name
		if _lag_finished[participant]:
			detail += " • %s" % ("%.0f px" % _lag_distances[participant] if _lag_distances[participant] >= 0.0 else "INVÁLIDA")
		if won:
			detail += " • VENCEU"
		var label_size := maxi(10, roundi(12.0 * minf(table_scale, 1.0)))
		var label_width := font.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
		var label_x := clampf(center.x - label_width * 0.5, table_rect.position.x + 5.0, table_rect.end.x - label_width - 5.0)
		var label_y := center.y - BALL_RADIUS * 2.1 * table_scale
		draw_string(font, Vector2(label_x, label_y), detail, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, ring_color)
	if _lag_result_visible:
		var result_text := "EMPATE • NOVA DISPUTA" if _lag_winner < 0 else ("VOCÊ GANHOU A PRIMEIRA TACADA" if _lag_winner == 0 else "%s GANHOU A PRIMEIRA TACADA" % rival_name.to_upper())
		var result_size := maxi(12, roundi(16.0 * minf(table_scale, 1.0)))
		var result_width := font.get_string_size(result_text, HORIZONTAL_ALIGNMENT_LEFT, -1, result_size).x
		var result_center := Vector2(table_rect.get_center().x, table_rect.position.y + 34.0 * table_scale)
		var result_panel := Rect2(result_center - Vector2(result_width * 0.5 + 14.0, 22.0), Vector2(result_width + 28.0, 34.0))
		draw_rect(result_panel, Color(0.025, 0.035, 0.09, 0.92), true)
		draw_rect(result_panel, Color("#62ef9b") if _lag_winner >= 0 else Color("#ffb65c"), false, 2.0, true)
		draw_string(font, Vector2(result_center.x - result_width * 0.5, result_center.y + 5.0), result_text, HORIZONTAL_ALIGNMENT_LEFT, -1, result_size, Color.WHITE)

func _draw_opening_text(font: Font, text: String, baseline_y: float, font_size: int, color: Color, panel: Rect2) -> void:
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, Vector2(panel.get_center().x - text_size.x * 0.5, baseline_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw_ball_in_hand() -> void:
	var cue := _ball_by_number(0)
	if cue == null:
		return
	var center := _table_to_screen(cue.position)
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.04
	draw_circle(center, BALL_RADIUS * 1.75 * _render_scale * pulse, Color(0.2, 0.92, 0.88, 0.13), true, -1.0, true)
	var glove_scale := (BALL_RADIUS * 2.04 * _render_scale) / BALL_IN_HAND_GLOVE_BALL_DIAMETER
	var glove_size := Vector2(BALL_IN_HAND_GLOVE_TEXTURE.get_size()) * glove_scale
	var glove_position := center - BALL_IN_HAND_GLOVE_BALL_CENTER * glove_scale
	draw_texture_rect(BALL_IN_HAND_GLOVE_TEXTURE, Rect2(glove_position, glove_size), false)
	# A arte da mão perde contraste quando reduzida para a escala real da mesa.
	# Reapresenta a esfera exatamente no mesmo centro, sem sombra ou segundo Node,
	# para a branca continuar legível sem voltar ao efeito de duplicação.
	var cue_frame := BallSpriteSheet.frame_for_angle(_visual_ball_rotation_angle(cue))
	_draw_ball_atlas(center, BALL_RADIUS * 2.0 * _render_scale, 0, cue_frame)

func _cue_ball_uses_hand_visual() -> bool:
	return ball_in_hand and not controls_locked

func _draw_challenge_obstacle(obstacle: StaticObstacle, table_scale: float) -> void:
	var center: Vector2 = _table_to_screen(obstacle.position)
	var radius: float = obstacle.radius * table_scale
	var protected: bool = challenge_shot.modifiers.has("protected_obstacles") or challenge_shot.modifiers.has("no_obstacle_contact")
	var rim_color := Color("#ff6172") if protected else Color("#ffb65c")
	var shadow_points := PackedVector2Array()
	var body_points := PackedVector2Array()
	for point_index in range(8):
		var point_angle := TAU * float(point_index) / 8.0 + PI * 0.125
		var direction := Vector2.RIGHT.rotated(point_angle)
		shadow_points.append(center + Vector2(0.0, 3.0 * table_scale) + direction * radius * 1.14)
		body_points.append(center + direction * radius * 1.10)
	draw_colored_polygon(shadow_points, Color(0.0, 0.0, 0.0, 0.42))
	draw_colored_polygon(body_points, Color("#252a35"))
	for edge_index in range(body_points.size()):
		draw_line(body_points[edge_index], body_points[(edge_index + 1) % body_points.size()], rim_color, maxf(2.0, 2.8 * table_scale), true)
	draw_circle(center, radius * 0.70, Color("#11151d"), true, -1.0, true)
	draw_circle(center - Vector2(radius * 0.18, radius * 0.18), radius * 0.16, Color(1.0, 1.0, 1.0, 0.18), true, -1.0, true)
	draw_circle(center, radius * 0.20, rim_color.darkened(0.28), true, -1.0, true)

func _draw_ball(ball: BallState) -> void:
	var preparation_scale: float = _rack_preparation.visual_scale(ball.number) if _rack_preparation_active() else 1.0
	if preparation_scale <= 0.0:
		return
	var center := _table_to_screen(_visual_ball_position(ball))
	var visual_angle := _visual_ball_rotation_angle(ball)
	var frame: int = BallSpriteSheet.frame_for_angle(visual_angle)
	_draw_ball_atlas(center, BALL_RADIUS * 2.0 * _render_scale * preparation_scale, ball.number, frame)

func _setup_ball_sphere_sprites() -> void:
	if not _ball_sphere_sprites.is_empty():
		return
	_ball_sphere_last_orientations.resize(16)
	for number in range(16):
		var sprite := Sprite2D.new()
		sprite.visible = false
		sprite.name = "BallSphere%02d" % number
		sprite.texture = BALL_SURFACE_ATLAS
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sprite.z_index = 1
		var sphere_material := ShaderMaterial.new()
		sphere_material.shader = BALL_SPHERE_SHADER
		sphere_material.set_shader_parameter(&"ball_index", float(number))
		sprite.material = sphere_material
		add_child(sprite)
		_ball_sphere_sprites.append(sprite)
		_ball_sphere_last_orientations[number] = Quaternion(2.0, 0.0, 0.0, 0.0)
	if _cue_sprite != null:
		_cue_sprite.z_index = 3
	if _power_cue_sprite != null:
		_power_cue_sprite.z_index = 3
	_apply_ball_cosmetic_materials()

func _apply_ball_cosmetic_materials() -> void:
	var tint := Color(String(ball_cosmetic_visual.get("tint", "#ffffff")))
	var tint_strength := clampf(float(ball_cosmetic_visual.get("tint_strength", 0.0)), 0.0, 0.28)
	var metallic := clampf(float(ball_cosmetic_visual.get("metallic", 0.0)), 0.0, 1.0)
	var emission := clampf(float(ball_cosmetic_visual.get("emission", 0.0)), 0.0, 0.45)
	var skin_index := 0.0
	match String(ball_cosmetic_visual.get("skin", "classic")):
		"metal": skin_index = 1.0
		"neon": skin_index = 2.0
		"fire": skin_index = 3.0
		"ice": skin_index = 4.0
		"cosmic": skin_index = 5.0
	if cosmetic_effect_quality in [&"off", &"low"]:
		emission = 0.0
	for sprite in _ball_sphere_sprites:
		var sphere_material := sprite.material as ShaderMaterial
		if sphere_material == null:
			continue
		sphere_material.set_shader_parameter(&"cosmetic_tint", Color(tint, tint_strength))
		sphere_material.set_shader_parameter(&"cosmetic_metallic", metallic)
		sphere_material.set_shader_parameter(&"cosmetic_emission", emission)
		sphere_material.set_shader_parameter(&"cosmetic_skin", skin_index)

func _sync_ball_sphere_sprites(force: bool = false) -> void:
	if _ball_sphere_sprites.size() != 16:
		return
	var diameter := BALL_RADIUS * 2.0 * _render_scale
	var preparation_active := _rack_preparation_active()
	var scale_changed := force or not is_equal_approx(diameter, _ball_sphere_last_diameter) or (_ball_sphere_preparation_was_active and not preparation_active)
	if scale_changed:
		var atlas_size := Vector2(BALL_SURFACE_ATLAS.get_size())
		_ball_sphere_base_scale = Vector2(diameter / atlas_size.x, diameter / atlas_size.y)
		for sprite in _ball_sphere_sprites:
			sprite.scale = _ball_sphere_base_scale
		_ball_sphere_last_diameter = diameter
	_ball_sphere_preparation_was_active = preparation_active
	for ball in balls:
		if ball.number < 0 or ball.number >= _ball_sphere_sprites.size():
			continue
		var sprite := _ball_sphere_sprites[ball.number]
		var hidden_by_hand_visual := ball.number == 0 and _cue_ball_uses_hand_visual()
		var preparation_scale: float = _rack_preparation.visual_scale(ball.number) if preparation_active else 1.0
		sprite.visible = not ball.pocketed and not hidden_by_hand_visual and preparation_scale > 0.0
		if not sprite.visible:
			continue
		if preparation_active:
			sprite.scale = _ball_sphere_base_scale * preparation_scale
		sprite.position = _table_to_screen(_visual_ball_position(ball))
		var orientation := _visual_ball_orientation(ball)
		if force or not orientation.is_equal_approx(_ball_sphere_last_orientations[ball.number]):
			var sphere_material := sprite.material as ShaderMaterial
			sphere_material.set_shader_parameter(&"ball_orientation", Vector4(orientation.x, orientation.y, orientation.z, orientation.w))
			_ball_sphere_last_orientations[ball.number] = orientation

func _visual_ball_orientation(ball: BallState) -> Quaternion:
	if ball.number > 0 and _rack_preparation_active():
		return _rack_preparation.visual_orientation(ball.number, ball.orientation)
	if not _shot_active or (lan_mode and not lan_authoritative):
		return ball.orientation
	var interpolation := clampf(_accumulator / FIXED_STEP, 0.0, 1.0)
	return ball.previous_orientation.slerp(ball.orientation, interpolation).normalized()

func _draw_ball_atlas(center: Vector2, diameter: float, number: int, frame: int, sprite_rotation: float = 0.0, draw_modulate: Color = Color.WHITE) -> void:
	var target_rect := Rect2(Vector2.ONE * diameter * -0.5, Vector2.ONE * diameter)
	draw_set_transform(center, sprite_rotation, Vector2.ONE)
	draw_texture_rect_region(BALL_SPRITE_ATLAS, target_rect, BallSpriteSheet.frame_region(number, frame), draw_modulate, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _visual_ball_position(ball: BallState) -> Vector2:
	if ball.number > 0 and _rack_preparation_active():
		return _rack_preparation.visual_position(ball.number, ball.position)
	if not _shot_active or (lan_mode and not lan_authoritative):
		return ball.position
	var interpolation: float = clampf(_accumulator / FIXED_STEP, 0.0, 1.0)
	return ball.previous_position.lerp(ball.position, interpolation)

func _visual_ball_rotation_angle(ball: BallState) -> float:
	if not _shot_active or (lan_mode and not lan_authoritative):
		return ball.visual_rotation_angle
	var interpolation: float = clampf(_accumulator / FIXED_STEP, 0.0, 1.0)
	return lerp_angle(ball.previous_visual_rotation_angle, ball.visual_rotation_angle, interpolation)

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

func _draw_lucky_ball_target() -> void:
	if lucky_ball_mode == null or lucky_ball_mode.target_ball < 1 or lucky_ball_mode.state not in [LuckyBallGameMode.State.SHOWING_TARGET, LuckyBallGameMode.State.AIMING, LuckyBallGameMode.State.SHOT_IN_PROGRESS]:
		return
	var target := _ball_by_number(lucky_ball_mode.target_ball)
	if target == null or target.pocketed:
		return
	var center := _table_to_screen(_visual_ball_position(target))
	var radius := BALL_RADIUS * _render_scale
	var accent := Color("#f4ce5e")
	draw_circle(center, radius * 1.72, Color(accent, 0.11), true, -1.0, true)
	draw_arc(center, radius * 1.55, -PI * 0.78, PI * 0.78, 28, Color(accent, 0.88), maxf(1.8, 2.3 * _render_scale), true)
	var arrow_tip := center + Vector2(0, -radius * 1.45)
	var arrow_base := arrow_tip + Vector2(0, -maxf(7.0, radius * 0.7))
	draw_colored_polygon(PackedVector2Array([arrow_tip, arrow_base + Vector2(-5, 0), arrow_base + Vector2(5, 0)]), accent)

func _draw_aim() -> void:
	var cue := _ball_by_number(0)
	if cue == null or cue.pocketed:
		return
	var direction := Vector2.RIGHT.rotated(aim_angle)
	_draw_cue(cue, direction)
	if game_mode == &"challenge" and Array(challenge_config.get("modifiers", [])).has("no_guide"):
		return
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
	var target_state := _aim_target_state(int(hit.number))
	var hit_obstacle: bool = bool(hit.get("obstacle", false))
	var aim_color := Color("#ffb65c") if hit_obstacle else _aim_target_color(target_state)
	# Linha contínua inspirada na referência, mais espessa para permanecer
	# legível no celular sem cobrir o ponto de contato.
	var trajectory_strength := clampf(float(trajectory_cosmetic_visual.get("strength", 0.0)), 0.0, 0.5)
	if trajectory_strength > 0.0 and cosmetic_effect_quality != &"off":
		var glow_color := Color(String(trajectory_cosmetic_visual.get("glow", "#ffffff")))
		draw_line(start, finish, Color(glow_color, trajectory_strength), maxf(7.0, 9.0 * _render_scale), true)
	draw_line(start, finish, Color(0, 0, 0, 0.30), maxf(5.0, 6.0 * _render_scale), true)
	draw_line(start, finish, aim_color.lerp(Color.WHITE, 0.52), maxf(3.0, 3.6 * _render_scale), true)
	if _aim_hits_ball(hit):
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
			var object_route_color := aim_color if target_state in [EightBallRules.TARGET_OPPONENT, EightBallRules.TARGET_NOT_AVAILABLE, EightBallRules.TARGET_FINAL] else Color("#f4c85a")
			draw_line(object_start, object_finish, Color(0, 0, 0, 0.26), maxf(4.4, 5.2 * _render_scale), true)
			draw_line(object_start, object_finish, object_route_color.lerp(Color.WHITE, 0.34), maxf(2.6, 3.1 * _render_scale), true)
		var normal: Vector2 = Vector2(route.get("normal", Vector2.ZERO))
		var deflection := direction - normal * direction.dot(normal)
		if deflection.length_squared() > 0.025:
			var aim_quality := float(cue_attribute_effects().aim_quality)
			var exit_limit := lerpf(80.0, 180.0, aim_quality)
			var white_exit := Vector2(hit.position) + deflection.normalized() * minf(exit_limit, 70.0 + shot_power * 110.0)
			draw_line(finish, _table_to_screen(white_exit), Color(0.72, 0.97, 1.0, 0.74), 1.3, true)
	elif aim_assist_enabled and not hit_obstacle:
		var cue_route := _predict_cue_cushion_route(cue.position, direction)
		if not cue_route.is_empty():
			var route_finish := _table_to_screen(Vector2(cue_route.finish))
			var route_color := Color("#ff8e91") if bool(cue_route.pocket) else Color(0.55, 0.94, 1.0, 0.72)
			draw_line(finish, route_finish, route_color.lerp(Color.WHITE, 0.28), maxf(1.1, 1.4 * _render_scale), true)

func _aim_hits_ball(hit: Dictionary) -> bool:
	return int(hit.get("number", -1)) >= 0

func _aim_target_state(ball_number: int) -> StringName:
	if ball_number <= 0:
		return EightBallRules.TARGET_SPECIAL
	match game_mode:
		&"eight_ball":
			return rules.target_state(ball_number, balls, rules.current_player)
		&"nine_ball":
			return nine_rules.target_state(ball_number, _lowest_active_object_ball())
		&"ten_ball":
			return ten_rules.target_state(ball_number, _lowest_active_object_ball())
		&"odd_even":
			return odd_even_rules.target_state(ball_number, balls, odd_even_rules.current_player)
		&"lucky_ball":
			return EightBallRules.TARGET_VALID if ball_number == lucky_ball_mode.target_ball else EightBallRules.TARGET_OPPONENT
		&"mode_61", &"time_attack", &"precision", &"trick_shot", &"arcade", &"challenge", &"practice":
			if game_mode == &"challenge" and not Array(challenge_config.get("target_numbers", [])).has(ball_number):
				return EightBallRules.TARGET_OPPONENT
			return EightBallRules.TARGET_VALID
	return EightBallRules.TARGET_SPECIAL

func _aim_target_color(target_state: StringName) -> Color:
	match target_state:
		EightBallRules.TARGET_OPPONENT: return Color("#ff6678")
		EightBallRules.TARGET_NOT_AVAILABLE: return Color("#ff9b59")
		EightBallRules.TARGET_FINAL: return Color("#f5ca59")
		_: return Color("#76e9f5")

func _draw_side_cue_handle() -> void:
	var panel := _side_cue_handle_rect()
	var center_x := panel.get_center().x
	var cue_length := _side_cue_visual_length(panel)
	var travel := maxf(24.0, panel.size.y - cue_length - 72.0)
	var cue_top := panel.position.y + 38.0 + travel * cue_pull
	var cue_bottom := cue_top + cue_length
	# Somente o taco real fica visível. O painel e o trilho continuam existindo
	# como uma hitbox ampla e invisível para preservar o controle no Android.
	_update_power_cue_sprite(cue_top, cue_bottom, center_x)

func _side_cue_visual_length(panel: Rect2) -> float:
	var desired_length := clampf(panel.size.y * 0.72, 156.0, 440.0)
	if cue_power_preview_width_ratio <= 0.0:
		return desired_length
	var available_width := maxf(28.0, panel.size.x - 6.0)
	return minf(desired_length, available_width / cue_power_preview_width_ratio)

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
	# A área de toque continua ampla, mas o indicador só aparece quando a borda
	# realmente corta o taco. Sem o disco escuro, coronhas decoradas não parecem
	# ter uma sombra circular presa ao asset.
	if bool(cue_points.get("clipped", false)) and _power_control_area.size.x <= 1.0 and _cue_uses_edge_handle() and not _ai_cue_visible:
		draw_arc(edge_handle, 13.0, 0, TAU, 24, Color(cue_accent, 0.82), 2.0, true)
		draw_circle(edge_handle, 2.5, Color(1, 1, 1, 0.86), true, -1.0, true)
	if _cue_sprite != null:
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

func _draw_remote_cosmetic_cue(cue: BallState, direction: Vector2) -> void:
	if _remote_cosmetic_cue_visual.is_empty() or bool(_remote_cosmetic_cue_visual.get("use_equipment", false)):
		_draw_cue(cue, direction)
		return
	if _cue_sprite != null:
		_cue_sprite.visible = false
	var cue_points := _cue_screen_segment(cue, direction, cue_pull * 115.0)
	var tip := Vector2(cue_points.tip)
	var cue_end := Vector2(cue_points.end)
	if _remote_cue_sprite != null and _remote_cue_sprite.texture != null and tip.distance_to(cue_end) >= 34.0:
		_remote_cue_sprite.visible = true
		_remote_cue_sprite.position = cue_end.lerp(tip, 0.5)
		_remote_cue_sprite.rotation = direction.angle()
		var texture_width := maxf(1.0, _remote_cue_sprite.texture.get_width())
		var remote_scale := cue_end.distance_to(tip) / texture_width
		_remote_cue_sprite.scale = Vector2(remote_scale, remote_scale)
		return
	var remote_color := Color(String(_remote_cosmetic_cue_visual.get("color", "#b67b3d")))
	var remote_accent := Color(String(_remote_cosmetic_cue_visual.get("accent", "#54e4ef")))
	draw_line(cue_end, tip, Color(0, 0, 0, 0.38), 13.0 * _render_scale, true)
	draw_line(cue_end, tip, remote_color, 9.0 * _render_scale, true)
	draw_line(cue_end, cue_end.lerp(tip, 0.25), remote_accent, 7.0 * _render_scale, true)
	draw_line(tip - direction * 9.0 * _render_scale, tip, Color("#d8f5f4"), 6.0 * _render_scale, true)

func _draw_rival_cue(cue: BallState, direction: Vector2) -> void:
	var cue_points := _cue_screen_segment(cue, direction, cue_pull * 115.0)
	var tip := Vector2(cue_points.tip)
	var cue_end := Vector2(cue_points.end)
	if tip.distance_to(cue_end) < 34.0:
		if _rival_cue_sprite != null:
			_rival_cue_sprite.visible = false
		var handle := Vector2(cue_points.handle)
		draw_circle(handle, 22.0, Color(0.03, 0.05, 0.11, 0.94), true, -1.0, true)
		draw_arc(handle, 21.0, 0, TAU, 30, rival_cue_accent, 3.0, true)
		draw_line(handle - direction * 12.0, handle + direction * 8.0, rival_cue_color, 8.0, true)
		return
	_update_rival_cue_sprite(tip, cue_end, direction)
	# Uma pequena assinatura colorida identifica o taco do NPC mesmo se o
	# jogador tiver equipado por coincidência o mesmo modelo do catálogo.
	var identity_band := cue_end.lerp(tip, 0.23)
	draw_line(identity_band - direction * 3.0, identity_band + direction * 3.0, rival_cue_accent, 4.0 * _render_scale, true)
	if cue_pull > 0.02:
		var meter_center := _table_to_screen(cue.position) - direction.orthogonal() * 46.0
		draw_arc(meter_center, 25.0, -PI * 0.5, -PI * 0.5 + TAU * cue_pull, 32, rival_cue_accent, 6.0)

func _draw_ai_aim_preview(cue: BallState) -> void:
	if _ai_aim_preview_alpha <= 0.01 or _ai_aim_preview_distance <= 0.0:
		return
	var direction := Vector2.RIGHT.rotated(aim_angle)
	var start := _table_to_screen(cue.position + direction * (BALL_RADIUS + 5.0))
	var finish := _table_to_screen(cue.position + direction * _ai_aim_preview_distance)
	var length := start.distance_to(finish)
	if length <= 2.0:
		return
	var segment_count := mini(8, maxi(2, ceili(length / 42.0)))
	var preview_color := Color(table_accent, _ai_aim_preview_alpha)
	for segment_index in range(segment_count):
		var from_ratio := float(segment_index) / float(segment_count)
		var to_ratio := minf(from_ratio + 0.58 / float(segment_count), 1.0)
		draw_line(start.lerp(finish, from_ratio), start.lerp(finish, to_ratio), preview_color, maxf(1.0, 1.35 * _render_scale), true)

func _cue_screen_segment(cue: BallState, direction: Vector2, pull_distance: float = 0.0) -> Dictionary:
	var tip := _table_to_screen(cue.position - direction * (BALL_RADIUS + 10.0 + pull_distance))
	var back := -direction
	var viewport_size := get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	var margin := 24.0
	var visible_bounds := Rect2(Vector2(margin, margin), viewport_size - Vector2.ONE * margin * 2.0)
	if _play_area.size.x > 1.0 and _play_area.size.y > 1.0:
		visible_bounds = visible_bounds.intersection(_play_area)
	var full_length := 325.0 * _render_scale
	var available := full_length
	if absf(back.x) > 0.0001:
		var horizontal_limit := ((visible_bounds.end.x - tip.x) / back.x) if back.x > 0.0 else ((visible_bounds.position.x - tip.x) / back.x)
		available = minf(available, maxf(horizontal_limit, 0.0))
	if absf(back.y) > 0.0001:
		var vertical_limit := ((visible_bounds.end.y - tip.y) / back.y) if back.y > 0.0 else ((visible_bounds.position.y - tip.y) / back.y)
		available = minf(available, maxf(vertical_limit, 0.0))
	var end := tip + back * available
	var handle := Vector2(clampf(end.x, visible_bounds.position.x, visible_bounds.end.x), clampf(end.y, visible_bounds.position.y, visible_bounds.end.y))
	return {"tip":tip, "end":end, "handle":handle, "clipped":available < full_length - 0.5}

func _predict_first_hit(origin: Vector2, direction: Vector2) -> Dictionary:
	# A primeira linha sempre chega à almofada. Isso permite calcular o rebote
	# da branca mesmo quando a mira aponta para uma quina sem bola no caminho.
	var best_distance := _distance_to_playfield_edge(origin, direction)
	var hit_number := -1
	var hit_obstacle := false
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
			hit_obstacle = false
	for obstacle: StaticObstacle in challenge_obstacles:
		var obstacle_distance: float = _ray_circle_entry_distance(origin, direction, obstacle.position, obstacle.radius + BALL_RADIUS)
		if obstacle_distance > 0.0 and obstacle_distance < best_distance:
			best_distance = obstacle_distance
			hit_number = -1
			hit_obstacle = true
	var endpoint := origin + direction * best_distance
	return {"position": endpoint, "number": hit_number, "obstacle":hit_obstacle}

func _ray_circle_entry_distance(origin: Vector2, direction: Vector2, center: Vector2, radius: float) -> float:
	var relative: Vector2 = center - origin
	var along: float = relative.dot(direction)
	if along <= 0.0:
		return -1.0
	var perpendicular_squared: float = relative.length_squared() - along * along
	var radius_squared: float = radius * radius
	if perpendicular_squared > radius_squared:
		return -1.0
	return along - sqrt(maxf(0.0, radius_squared - perpendicular_squared))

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
	for obstacle: StaticObstacle in challenge_obstacles:
		var obstacle_distance: float = _ray_circle_entry_distance(route_origin, reflected, obstacle.position, obstacle.radius + BALL_RADIUS)
		if obstacle_distance > 0.0:
			shown_distance = minf(shown_distance, obstacle_distance)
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
	for obstacle: StaticObstacle in challenge_obstacles:
		var obstacle_distance: float = _ray_circle_entry_distance(target.position, normal, obstacle.position, obstacle.radius + BALL_RADIUS)
		if obstacle_distance > 0.0:
			travel = minf(travel, obstacle_distance)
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

func _setup_equipped_cue_sprite(force_refresh: bool = false) -> void:
	if _cue_sprite != null and not force_refresh:
		return
	var cue_texture := _cue_texture(cue_design_index, cue_texture_path)
	if _cue_sprite == null:
		_cue_sprite = Sprite2D.new()
		_cue_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var shader := Shader.new()
		shader.code = "shader_type canvas_item; void fragment(){ vec4 c=texture(TEXTURE,UV); float hi=max(c.r,max(c.g,c.b)); float dark_alpha=smoothstep(0.010,0.045,hi); float navy_relation=min(c.b-c.r*1.18,c.b-c.g*1.02); float navy=smoothstep(0.002,0.035,navy_relation)*(1.0-smoothstep(0.19,0.27,hi)); float edge_alpha=dark_alpha*(1.0-navy); COLOR=vec4(c.rgb,c.a*edge_alpha); }"
		var cue_material := ShaderMaterial.new()
		cue_material.shader = shader
		_cue_sprite.material = cue_material
		add_child(_cue_sprite)
	if _power_cue_sprite == null:
		_power_cue_sprite = Sprite2D.new()
		_power_cue_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_power_cue_sprite.material = _cue_sprite.material
		add_child(_power_cue_sprite)
	_cue_sprite.texture = cue_texture
	_cue_sprite.visible = false
	_power_cue_sprite.texture = cue_texture
	_power_cue_sprite.visible = false

func _setup_remote_cue_sprite(design_index: int, texture_path: String = "") -> void:
	var safe_index := clampi(design_index, 0, 64)
	var cue_texture := _cue_texture(safe_index, texture_path)
	if _remote_cue_sprite == null:
		_remote_cue_sprite = Sprite2D.new()
		_remote_cue_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_remote_cue_sprite.material = _cue_sprite.material if _cue_sprite != null else null
		_remote_cue_sprite.z_index = 3
		add_child(_remote_cue_sprite)
	_remote_cue_sprite.texture = cue_texture
	_remote_cue_sprite.visible = false

func _cue_texture(design_index: int, texture_path: String = "") -> Texture2D:
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		var personal_texture := ResourceLoader.load(texture_path) as Texture2D
		if personal_texture != null:
			return personal_texture
	var safe_index := clampi(design_index, 0, 64)
	var atlas := AtlasTexture.new()
	var source: Texture2D = CUE_ATLAS if safe_index < 35 else CUE_ATLAS_PRO_2
	var local_index := safe_index if safe_index < 35 else safe_index - 35
	var rows := 7 if safe_index < 35 else 6
	var cell := Vector2(source.get_width() / 5.0, source.get_height() / float(rows))
	atlas.atlas = source
	# Recorte e filter_clip impedem que as linhas divisórias do atlas vazem
	# para a mesa quando o taco é rotacionado e redimensionado.
	atlas.region = Rect2(Vector2(local_index % 5, floori(float(local_index) / 5.0)) * cell + Vector2(7, 7), cell - Vector2(14, 14))
	atlas.filter_clip = true
	return atlas

func _setup_rival_cue_sprite(force_refresh: bool = false) -> void:
	if _rival_cue_sprite != null and not force_refresh:
		return
	if not is_inside_tree():
		return
	var atlas := AtlasTexture.new()
	var source: Texture2D = CUE_ATLAS if rival_cue_design_index < 35 else CUE_ATLAS_PRO_2
	var local_index := rival_cue_design_index if rival_cue_design_index < 35 else rival_cue_design_index - 35
	var rows := 7 if rival_cue_design_index < 35 else 6
	var cell := Vector2(source.get_width() / 5.0, source.get_height() / float(rows))
	atlas.atlas = source
	atlas.region = Rect2(Vector2(local_index % 5, floori(float(local_index) / 5.0)) * cell + Vector2(7, 7), cell - Vector2(14, 14))
	atlas.filter_clip = true
	if _rival_cue_sprite == null:
		_rival_cue_sprite = Sprite2D.new()
		_rival_cue_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_rival_cue_sprite.material = _cue_sprite.material if _cue_sprite != null else null
		_rival_cue_sprite.z_index = 3
		add_child(_rival_cue_sprite)
	_rival_cue_sprite.texture = atlas
	_rival_cue_sprite.visible = false

func _update_equipped_cue_sprite(tip: Vector2, end: Vector2, direction: Vector2) -> void:
	if _cue_sprite == null:
		_setup_equipped_cue_sprite()
	if _cue_sprite == null:
		return
	_cue_sprite.visible = true
	_cue_sprite.position = _centered_cue_sprite_position(end.lerp(tip, 0.5), direction, end.distance_to(tip))
	_cue_sprite.rotation = direction.angle()
	var texture_width := maxf(1.0, _cue_sprite.texture.get_width())
	var cue_scale := end.distance_to(tip) / texture_width
	_cue_sprite.scale = Vector2(cue_scale, cue_scale)

func _update_rival_cue_sprite(tip: Vector2, cue_end: Vector2, direction: Vector2) -> void:
	if _rival_cue_sprite == null:
		_setup_rival_cue_sprite()
	if _rival_cue_sprite == null or _rival_cue_sprite.texture == null:
		return
	_rival_cue_sprite.visible = true
	_rival_cue_sprite.position = cue_end.lerp(tip, 0.5)
	_rival_cue_sprite.rotation = direction.angle()
	var texture_width := maxf(1.0, _rival_cue_sprite.texture.get_width())
	var cue_scale := cue_end.distance_to(tip) / texture_width
	_rival_cue_sprite.scale = Vector2(cue_scale, cue_scale)

func _update_power_cue_sprite(cue_top: float, cue_bottom: float, center_x: float) -> void:
	if _power_cue_sprite == null:
		_setup_equipped_cue_sprite()
	if _power_cue_sprite == null or _power_cue_sprite.texture == null:
		return
	_power_cue_sprite.visible = true
	var cue_length := cue_bottom - cue_top
	var rest_position := _centered_cue_sprite_position(Vector2(center_x, (cue_top + cue_bottom) * 0.5), Vector2.UP, cue_length)
	# A ponteira fica no topo do puxador, como no taco horizontal da mesa.
	_power_cue_sprite.rotation = -PI * 0.5
	var texture_width := maxf(1.0, _power_cue_sprite.texture.get_width())
	var cue_scale := cue_length / texture_width
	_power_cue_sprite.scale = Vector2(cue_scale, cue_scale)
	if _should_animate_power_cue_hint():
		_start_power_cue_hint(rest_position)
	else:
		_stop_power_cue_hint(rest_position)

func _should_animate_power_cue_hint() -> bool:
	return (
		cue_pull <= 0.005
		and not _power_control_pressed
		and not _shot_active
		and not controls_locked
		and not paused
		and not ball_in_hand
		and not _opening_draw_visible
		and not _lag_active
		and _is_local_turn()
	)

func _start_power_cue_hint(rest_position: Vector2) -> void:
	if _power_cue_hint_tween != null and _power_cue_hint_tween.is_valid() and _power_cue_hint_origin.is_equal_approx(rest_position):
		return
	_stop_power_cue_hint(rest_position)
	_power_cue_hint_origin = rest_position
	_power_cue_hint_tween = create_tween().set_loops()
	_power_cue_hint_tween.tween_interval(0.9)
	_power_cue_hint_tween.tween_property(_power_cue_sprite, "position", rest_position + Vector2(0.0, 13.0), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_power_cue_hint_tween.tween_property(_power_cue_sprite, "position", rest_position, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_power_cue_hint_tween.tween_interval(0.85)

func _stop_power_cue_hint(rest_position: Vector2) -> void:
	if _power_cue_hint_tween != null and _power_cue_hint_tween.is_valid():
		_power_cue_hint_tween.kill()
	_power_cue_hint_tween = null
	_power_cue_hint_origin = Vector2(INF, INF)
	if _power_cue_sprite != null:
		_power_cue_sprite.position = rest_position

func _centered_cue_sprite_position(center: Vector2, direction: Vector2, cue_length: float) -> Vector2:
	return center + direction.orthogonal() * cue_length * cue_visual_cross_center_ratio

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

func _rack_preparation_active() -> bool:
	return _rack_preparation != null and _rack_preparation.is_active()

func _play_audio(method: StringName, intensity: float = 1.0) -> void:
	if _audio_service == null or not is_instance_valid(_audio_service):
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null:
			return
		_audio_service = tree.root.get_node_or_null("AudioService")
	if _audio_service != null and _audio_service.has_method(method):
		_audio_service.call(method, intensity)
