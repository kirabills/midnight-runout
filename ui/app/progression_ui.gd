class_name ProgressionUI
extends RefCounted

const COLOR_CYAN := Color("#19dc7b")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_TEXT := Color("#f3f6f4")

var _app_root: Control


func _init(app_root: Control) -> void:
	_app_root = app_root


func append_result(parent: VBoxContainer, result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		return
	refresh_level_hud()
	var card := _app_root.call("_panel") as PanelContainer
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var xp_amount: int = int(result.get("xp_awarded", 0))
	var xp_label := _app_root.call("_label", "+0 XP", 24, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER) as Label
	box.add_child(xp_label)
	var new_level: int = int(result.get("new_level", 1))
	var old_level: int = int(result.get("old_level", 1))
	var old_required: int = PlayerProgressionConfig.xp_for_next_level(old_level)
	var bar := _app_root.call("_xp_progress_bar", int(result.get("old_current_xp", 0)), old_required, 12) as ProgressBar
	box.add_child(bar)
	var level_status := _app_root.call(
		"_label",
		"NÍVEL %d  •  %s" % [old_level, "MÁXIMO" if old_required <= 0 else "%d / %d XP" % [int(result.get("old_current_xp", 0)), old_required]],
		12,
		COLOR_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER,
	) as Label
	box.add_child(level_status)
	var levels: Array = result.get("levels_gained", [])
	var level_up_label: Label = null
	if not levels.is_empty():
		level_up_label = _app_root.call("_label", "LEVEL UP!  •  NÍVEL %d" % new_level, 22, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER) as Label
		level_up_label.visible = false
		box.add_child(level_up_label)
	var rewards: Array = result.get("rewards", [])
	for reward_value: Variant in rewards:
		if reward_value is Dictionary:
			box.add_child(_app_root.call("_label", "◆  NOVA RECOMPENSA  •  %s" % String(Dictionary(reward_value).get("label", "Recompensa")), 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER) as Label)
	var navigator: RefCounted = _app_root.get("_app_navigator") as RefCounted
	var duration: float = 0.14 if navigator.call("transition_quality") == &"low" else 0.28
	xp_label.modulate = Color(1, 1, 1, 0)
	var reveal := _app_root.create_tween().set_parallel()
	reveal.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	reveal.tween_property(xp_label, "modulate", Color.WHITE, duration)
	reveal.tween_method(_set_xp_counter_text.bind(xp_label), 0.0, float(xp_amount), duration)
	_animate_xp_bar_sequence.call_deferred(bar, level_status, level_up_label, result.duplicate(true))


func refresh_level_hud() -> void:
	var level_hud_label := _app_root.get("level_hud_label") as Label
	var level_hud_bar := _app_root.get("level_hud_bar") as ProgressBar
	if level_hud_label == null or level_hud_bar == null or not is_instance_valid(level_hud_label) or not is_instance_valid(level_hud_bar):
		return
	var progression: Dictionary = ProgressionManager.snapshot()
	level_hud_label.text = "LV. %d" % int(progression.get("level", 1))
	var required: int = int(progression.get("xp_required", 0))
	level_hud_bar.max_value = float(required) if required > 0 else 100.0
	level_hud_bar.value = float(progression.get("current_xp", 0)) if required > 0 else 100.0


func _set_xp_counter_text(value: float, label_value: Variant) -> void:
	if is_instance_valid(label_value) and label_value is Label:
		var target_label: Label = label_value
		target_label.text = "+%d XP" % roundi(value)


func _animate_xp_bar_sequence(bar: ProgressBar, level_status: Label, level_up_label: Label, result: Dictionary) -> void:
	if bar == null or not is_instance_valid(bar):
		return
	var navigator: RefCounted = _app_root.get("_app_navigator") as RefCounted
	var duration: float = 0.16 if navigator.call("transition_quality") == &"low" else 0.30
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
		var fill_tween := _app_root.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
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
			var level_reveal := _app_root.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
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
	var final_tween := _app_root.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	final_tween.tween_property(bar, "value", float(final_value), duration)
	await final_tween.finished
	if is_instance_valid(level_status):
		level_status.text = "NÍVEL %d  •  %d / %d XP" % [new_level, final_value, final_required]
