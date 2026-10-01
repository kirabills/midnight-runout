class_name EventChallengeCard
extends PanelContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")

func setup(definition: EventDefinition, challenge: EventChallenge, progress: Dictionary, accent: Color) -> void:
	name = "EventChallenge_%s" % challenge.challenge_id
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 170
	var style_template := SHELL.panel(accent)
	var style := style_template.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style_template.free()
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var values: Dictionary = progress.get("challenge_progress", {})
	var amount := clampi(int(values.get(challenge.challenge_id, 0)), 0, challenge.target)
	var completed := amount >= challenge.target
	box.add_child(SHELL.label(("✓  " if completed else "○  ") + challenge.title.to_upper(), 16, SHELL.COLOR_GREEN if completed else SHELL.COLOR_TEXT))
	var description_label := SHELL.label(challenge.description, 12, SHELL.COLOR_MUTED)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description_label.custom_minimum_size.y = 22
	box.add_child(description_label)
	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 9)
	box.add_child(progress_row)
	progress_row.add_child(SHELL.progress_bar(float(amount) / float(challenge.target), accent, 9))
	var amount_label := SHELL.label("%d / %d" % [amount, challenge.target], 12, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	amount_label.custom_minimum_size.x = 72
	progress_row.add_child(amount_label)
	var reward := definition.reward_by_id(challenge.reward_id)
	if reward == null:
		return
	var claimed := Array(progress.get("claimed_rewards", [])).has(reward.reward_id)
	var available := EventManager.is_reward_available(definition.event_id, reward.reward_id)
	var action := SHELL.button(
		"RECEBIDA" if claimed else ("RESGATAR  •  %s" % reward.label if available else reward.label),
		Callable(EventManager, "claim_reward").bind(definition.event_id, reward.reward_id),
		available,
	)
	action.custom_minimum_size.y = 48
	action.disabled = claimed or not available
	box.add_child(action)
