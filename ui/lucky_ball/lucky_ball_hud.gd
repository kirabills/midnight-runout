class_name LuckyBallHUD
extends VBoxContainer
## HUD permanente de alvo/pontos e apresentação da roleta.

const BALL_ATLAS := preload("res://assets/balls/pool_ball_64f_atlas.png")
const ROULETTE := preload("res://ui/lucky_ball/lucky_ball_roulette.gd")
const COLOR_CYAN := Color("#19dc7b")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")

var _game: PoolSimulation
var _rival_name := "IA"
var _target_row: HBoxContainer
var _target_ball: TextureRect
var _target_text: Label
var _score_label: Label
var _feedback_label: Label
var _roulette: LuckyBallRoulette
var _feedback_token := 0

func configure(game: PoolSimulation, rival_name: String) -> void:
	_game = game
	_rival_name = rival_name
	_build()
	game.lucky_ball_roulette_started.connect(_on_roulette_started)
	game.lucky_ball_roulette_step.connect(_on_roulette_step)
	game.lucky_ball_target_selected.connect(_on_target_selected)
	game.lucky_ball_score_changed.connect(_on_score_changed)
	game.lucky_ball_state_changed.connect(_on_state_changed)
	game.lucky_ball_feedback.connect(_on_feedback)
	var snapshot := game.get_lucky_ball_snapshot()
	_on_score_changed(Array(snapshot.get("scores", [0, 0])), -1, 0)
	var target := int(snapshot.get("target", -1))
	if target > 0:
		_on_target_selected(target)
	_on_state_changed(StringName(snapshot.get("state", &"WAITING_TURN")))

func _build() -> void:
	custom_minimum_size = Vector2(330, 42)
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 0)
	_target_row = HBoxContainer.new()
	_target_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_target_row.add_theme_constant_override("separation", 7)
	add_child(_target_row)
	var target_caption := Label.new()
	target_caption.text = "ALVO"
	target_caption.add_theme_font_size_override("font_size", 11)
	target_caption.add_theme_color_override("font_color", COLOR_MUTED)
	_target_row.add_child(target_caption)
	_target_ball = TextureRect.new()
	_target_ball.custom_minimum_size = Vector2(31, 31)
	_target_ball.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_target_ball.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_target_row.add_child(_target_ball)
	_target_text = Label.new()
	_target_text.text = "AGUARDE"
	_target_text.custom_minimum_size.x = 62
	_target_text.add_theme_font_size_override("font_size", 13)
	_target_text.add_theme_color_override("font_color", COLOR_TEXT)
	_target_row.add_child(_target_text)
	_score_label = Label.new()
	_score_label.add_theme_font_size_override("font_size", 12)
	_score_label.add_theme_color_override("font_color", COLOR_GOLD)
	_target_row.add_child(_score_label)
	_roulette = ROULETTE.new() as LuckyBallRoulette
	add_child(_roulette)
	_feedback_label = Label.new()
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_size_override("font_size", 11)
	_feedback_label.add_theme_color_override("font_color", COLOR_GOLD)
	_feedback_label.visible = false
	add_child(_feedback_label)

func _on_roulette_started(candidates: Array[int], duration: float, final_ball: bool) -> void:
	_target_row.visible = false
	_roulette.start(candidates, duration, final_ball)

func _on_roulette_step(ball_number: int) -> void:
	_roulette.show_step(ball_number)

func _on_target_selected(ball_number: int) -> void:
	_set_ball_texture(_target_ball, ball_number)
	_target_text.text = "BOLA %d" % ball_number
	_roulette.confirm(ball_number)

func _on_score_changed(scores: Array[int], _scoring_player: int, _points: int) -> void:
	var player_score := int(scores[0]) if scores.size() > 0 else 0
	var rival_score := int(scores[1]) if scores.size() > 1 else 0
	_score_label.text = "VOCÊ %d  ×  %s %d" % [player_score, _rival_name.to_upper(), rival_score]

func _on_state_changed(state: StringName) -> void:
	if state == &"AIMING" or state == &"SHOT_IN_PROGRESS":
		_roulette.hide_roulette()
		_target_row.visible = true
	elif state in [&"RESOLVING_SHOT", &"TURN_END", &"MATCH_END"]:
		_target_row.visible = state == &"RESOLVING_SHOT"
	else:
		_roulette.hide_roulette()
		_target_row.visible = false

func _on_feedback(_kind: StringName, _ball_number: int, message: String) -> void:
	_feedback_token += 1
	var token := _feedback_token
	_feedback_label.text = message
	_feedback_label.visible = true
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.9).timeout
	if token == _feedback_token and is_instance_valid(_feedback_label):
		_feedback_label.visible = false

func _set_ball_texture(view: TextureRect, ball_number: int) -> void:
	var texture := AtlasTexture.new()
	texture.atlas = BALL_ATLAS
	texture.region = BallSpriteSheet.frame_region(clampi(ball_number, 0, 15), 0)
	view.texture = texture
