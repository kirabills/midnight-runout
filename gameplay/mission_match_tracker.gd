class_name MissionMatchTracker
extends RefCounted

const DEFAULT_METRICS := {
	"shots": 0, "legal_shots": 0, "fouls": 0, "scratches": 0,
	"scoring_shots": 0, "dry_shots": 0, "multi_ball_shots": 0,
	"max_balls_shot": 0, "max_run": 0, "bank_pots": 0, "kick_pots": 0,
	"spin_pots": 0, "power_pots": 0, "soft_pots": 0,
	"center_control_shots": 0, "break_pots": 0, "legal_breaks": 0,
	"rail_contacts": 0, "player_balls": 0, "opponent_balls": 0, "max_deficit": 0,
}

var metrics: Dictionary = DEFAULT_METRICS.duplicate(true)
var _shot_power: float = 0.0
var _shot_spin: float = 0.0
var _cue_cushion_before_contact: bool = false
var _shot_rail_contacts: int = 0
var _current_run: int = 0

func reset() -> void:
	metrics = DEFAULT_METRICS.duplicate(true)
	_shot_power = 0.0
	_shot_spin = 0.0
	_cue_cushion_before_contact = false
	_shot_rail_contacts = 0
	_current_run = 0

func begin_shot(power: float, spin: Vector2) -> void:
	_shot_power = clampf(power, 0.0, 1.0)
	_shot_spin = clampf(spin.length(), 0.0, 1.0)
	_cue_cushion_before_contact = false
	_shot_rail_contacts = 0

func record_cue_cushion_before_contact() -> void:
	_cue_cushion_before_contact = true

func record_numbered_cushion_contact() -> void:
	_shot_rail_contacts += 1

func record_pocket(is_local_player: bool, ball_number: int) -> void:
	if ball_number <= 0:
		return
	var key := "player_balls" if is_local_player else "opponent_balls"
	metrics[key] = int(metrics[key]) + 1
	metrics.max_deficit = maxi(int(metrics.max_deficit), int(metrics.opponent_balls) - int(metrics.player_balls))

func record_local_shot(outcome: Dictionary, pocketed: Array[int], rail_balls: Dictionary, scratch: bool, is_break: bool, cue_position: Vector2, table_size: Vector2) -> void:
	var legal := bool(outcome.get("legal", not scratch)) and not scratch
	var potted_objects: Array[int] = []
	for number: int in pocketed:
		if number > 0:
			potted_objects.append(number)
	var potted_count := potted_objects.size()
	metrics.shots = int(metrics.shots) + 1
	metrics.legal_shots = int(metrics.legal_shots) + (1 if legal else 0)
	metrics.fouls = int(metrics.fouls) + (0 if legal else 1)
	metrics.scratches = int(metrics.scratches) + (1 if scratch else 0)
	metrics.rail_contacts = int(metrics.rail_contacts) + _shot_rail_contacts
	if legal and potted_count > 0:
		metrics.scoring_shots = int(metrics.scoring_shots) + 1
		_current_run += 1
		metrics.max_run = maxi(int(metrics.max_run), _current_run)
		metrics.max_balls_shot = maxi(int(metrics.max_balls_shot), potted_count)
		if potted_count >= 2:
			metrics.multi_ball_shots = int(metrics.multi_ball_shots) + 1
		var bank_count := 0
		for number: int in potted_objects:
			if rail_balls.has(number):
				bank_count += 1
		metrics.bank_pots = int(metrics.bank_pots) + bank_count
		if _cue_cushion_before_contact:
			metrics.kick_pots = int(metrics.kick_pots) + potted_count
		if _shot_spin >= 0.35:
			metrics.spin_pots = int(metrics.spin_pots) + potted_count
		if _shot_power >= 0.78:
			metrics.power_pots = int(metrics.power_pots) + potted_count
		if _shot_power <= 0.35:
			metrics.soft_pots = int(metrics.soft_pots) + potted_count
		var control_margin := Vector2(105.0, 80.0)
		var control_rect := Rect2(control_margin, table_size - control_margin * 2.0)
		if control_rect.has_point(cue_position):
			metrics.center_control_shots = int(metrics.center_control_shots) + 1
	else:
		_current_run = 0
		if legal:
			metrics.dry_shots = int(metrics.dry_shots) + 1
	if is_break:
		metrics.break_pots = int(metrics.break_pots) + (potted_count if legal else 0)
		if legal:
			metrics.legal_breaks = int(metrics.legal_breaks) + 1

func snapshot(player_won: bool, duration_seconds: float) -> Dictionary:
	var result := metrics.duplicate(true)
	result.won = player_won
	result.duration_seconds = maxf(duration_seconds, 0.0)
	result.clean_match = int(metrics.fouls) == 0
	result.scratch_free = int(metrics.scratches) == 0
	result.comeback_win = player_won and int(metrics.max_deficit) >= 2
	return result
