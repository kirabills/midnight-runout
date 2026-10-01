class_name Mode61HUD
extends PanelContainer

const CYAN := Color("#36d8e8")
const GOLD := Color("#d7a84a")
const TEXT := Color("#f0f2f8")
const MUTED := Color("#a9a8bf")

var target_score: int = 61
var _player_name: String = "JOGADOR"
var _rival_name: String = "IA"
var _player_card: PanelContainer
var _rival_card: PanelContainer
var _player_name_label: Label
var _rival_name_label: Label
var _player_score_label: Label
var _rival_score_label: Label
var _player_progress: ProgressBar
var _rival_progress: ProgressBar
var _feedback_label: Label
var _player_gain: Label
var _rival_gain: Label
var _score_tween: Tween
var _feedback_tween: Tween

func _ready() -> void:
	if get_child_count() == 0:
		_build_ui()

func configure(player_name: String, rival_name: String, goal: int = 61) -> void:
	_player_name = player_name
	_rival_name = rival_name
	target_score = maxi(goal, 1)
	if get_child_count() == 0:
		_build_ui()
	_player_name_label.text = _player_name
	_rival_name_label.text = _rival_name
	_player_progress.max_value = target_score
	_rival_progress.max_value = target_score

func update_scores(scores: Array[int], current_player: int, scoring_player: int = -1, shot_gain: int = 0, shot_balls: Array[int] = [], message: String = "", animate: bool = true) -> void:
	if get_child_count() == 0:
		_build_ui()
	var player_score: int = scores[0] if not scores.is_empty() else 0
	var rival_score: int = scores[1] if scores.size() > 1 else 0
	_player_score_label.text = str(player_score)
	_rival_score_label.text = str(rival_score)
	if animate and is_inside_tree():
		if _score_tween != null and _score_tween.is_valid():
			_score_tween.kill()
		_score_tween = create_tween().set_parallel(true)
		_score_tween.tween_property(_player_progress, "value", float(player_score), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_score_tween.tween_property(_rival_progress, "value", float(rival_score), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_player_progress.value = player_score
		_rival_progress.value = rival_score
	_apply_turn_highlight(current_player, animate)
	if shot_gain > 0:
		_show_gain(_player_gain if scoring_player == 0 else _rival_gain, shot_gain)
		var balls_text := _balls_text(shot_balls)
		var feedback := ("BOLAS %s  •  +%d PONTOS" % [balls_text, shot_gain]) if not balls_text.is_empty() else "+%d PONTOS" % shot_gain
		_show_feedback("%s  •  %s" % [feedback, message] if not message.is_empty() else feedback)
	elif not message.is_empty():
		_show_feedback(message)

func set_status(message: String) -> void:
	if get_child_count() == 0:
		_build_ui()
	if not message.is_empty():
		_feedback_label.text = message

func set_rival_name(rival_name: String) -> void:
	_rival_name = rival_name.strip_edges()
	if _rival_name.is_empty():
		_rival_name = "ADVERSÁRIO"
	if _rival_name_label != null:
		_rival_name_label.text = _rival_name

func score_texts_for_test() -> PackedStringArray:
	return PackedStringArray([_player_score_label.text, _rival_score_label.text])

func _build_ui() -> void:
	custom_minimum_size = Vector2(610, 72)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", _panel_style(Color("#10152de8"), Color("#343a66"), 1))
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 2)
	add_child(root)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	root.add_child(row)
	_player_card = _score_card(true)
	row.add_child(_player_card)
	var goal_box := VBoxContainer.new()
	goal_box.custom_minimum_size.x = 72
	goal_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(goal_box)
	goal_box.add_child(_label("META", 10, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	goal_box.add_child(_label(str(target_score), 23, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	_rival_card = _score_card(false)
	row.add_child(_rival_card)
	_feedback_label = _label("CADA BOLA VALE SEU NÚMERO", 11, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_feedback_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	root.add_child(_feedback_label)

func _score_card(is_player: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(Color("#171b35"), Color("#2c3659"), 1))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	card.add_child(box)
	var name_label := _label(_player_name if is_player else _rival_name, 11, CYAN if is_player else GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(name_label)
	var score_holder := Control.new()
	score_holder.custom_minimum_size.y = 31
	box.add_child(score_holder)
	var score_label := _label("0", 25, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	score_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_holder.add_child(score_label)
	var gain_label := _label("", 16, CYAN if is_player else GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	gain_label.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	gain_label.position = Vector2(-51, -4)
	gain_label.size = Vector2(48, 28)
	gain_label.visible = false
	score_holder.add_child(gain_label)
	var progress := ProgressBar.new()
	progress.custom_minimum_size.y = 7
	progress.max_value = target_score
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background", _panel_style(Color("#090d20"), Color.TRANSPARENT, 0, 4))
	progress.add_theme_stylebox_override("fill", _panel_style(CYAN if is_player else GOLD, Color.TRANSPARENT, 0, 4))
	box.add_child(progress)
	if is_player:
		_player_name_label = name_label
		_player_score_label = score_label
		_player_gain = gain_label
		_player_progress = progress
	else:
		_rival_name_label = name_label
		_rival_score_label = score_label
		_rival_gain = gain_label
		_rival_progress = progress
	return card

func _apply_turn_highlight(current_player: int, animate: bool) -> void:
	var player_color := Color.WHITE if current_player == 0 else Color(0.64, 0.66, 0.76, 0.66)
	var rival_color := Color.WHITE if current_player == 1 else Color(0.64, 0.66, 0.76, 0.66)
	_player_name_label.text = ("▶ " if current_player == 0 else "") + _player_name
	_rival_name_label.text = ("▶ " if current_player == 1 else "") + _rival_name
	if animate and is_inside_tree():
		var tween := create_tween().set_parallel(true)
		tween.tween_property(_player_card, "modulate", player_color, 0.22)
		tween.tween_property(_rival_card, "modulate", rival_color, 0.22)
	else:
		_player_card.modulate = player_color
		_rival_card.modulate = rival_color

func _show_gain(label: Label, gained: int) -> void:
	label.text = "+%d" % gained
	label.visible = true
	label.modulate = Color.WHITE
	label.position.y = -1.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", -12.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.72).set_delay(0.18)
	tween.chain().tween_callback(func() -> void: label.visible = false)

func _show_feedback(message: String) -> void:
	_feedback_label.text = message
	_feedback_label.modulate = Color.WHITE
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()
	_feedback_tween = create_tween()
	_feedback_tween.tween_interval(2.2)
	_feedback_tween.tween_property(_feedback_label, "modulate", MUTED, 0.35)

func _balls_text(numbers: Array[int]) -> String:
	var parts := PackedStringArray()
	for number: int in numbers:
		parts.append(str(number))
	return " + ".join(parts)

func _label(text: String, font_size: int, color: Color, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _panel_style(fill: Color, border: Color, border_width: int, radius: int = 8) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style
