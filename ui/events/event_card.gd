class_name EventCard
extends PanelContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const CHALLENGE_CARD_SCRIPT := preload("res://ui/events/challenge_card.gd")
const REWARD_CARD_SCRIPT := preload("res://ui/events/reward_card.gd")

func setup(definition: EventDefinition, state: StringName, progress: Dictionary) -> void:
	name = "EventCard_%s" % definition.event_id
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var accent := Color(String(definition.theme.get("accent", "#ff8a38")))
	var secondary := Color(String(definition.theme.get("secondary", "#9b5de5")))
	var background := Color(String(definition.theme.get("background", "#160d24")))
	var style_template := SHELL.panel(accent, true, 18)
	var style := style_template.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style_template.free()
	style.bg_color = background
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	_build_header(box, definition, state, progress, accent, secondary)
	if state == EventManager.STATE_DISABLED:
		return
	if definition.challenges.is_empty() and definition.rewards.is_empty():
		box.add_child(SHELL.section_title("BÔNUS DO EVENTO", String(definition.metadata.get("schedule_label", "Ativação automática"))))
		for modifier_id_value: Variant in definition.modifiers:
			var modifier_id := String(modifier_id_value)
			var modifier_value: Variant = definition.modifiers[modifier_id_value]
			var modifier_label := String(Dictionary(definition.metadata.get("modifier_labels", {})).get(modifier_id, modifier_id.replace("_", " ").to_upper()))
			box.add_child(SHELL.label("%s  •  %sx" % [modifier_label, str(modifier_value)], 18, accent, HORIZONTAL_ALIGNMENT_CENTER))
		return
	box.add_child(SHELL.section_title("DESAFIOS", "%d objetivos configurados" % definition.challenges.size()))
	var challenge_grid := GridContainer.new()
	challenge_grid.name = "EventChallengeGrid"
	challenge_grid.columns = 1 if get_viewport_rect().size.x < 900.0 else 2
	challenge_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	challenge_grid.add_theme_constant_override("h_separation", 9)
	challenge_grid.add_theme_constant_override("v_separation", 9)
	box.add_child(challenge_grid)
	for challenge: EventChallenge in definition.challenges:
		var card := CHALLENGE_CARD_SCRIPT.new() as PanelContainer
		challenge_grid.add_child(card)
		card.call("setup", definition, challenge, progress, accent)
	box.add_child(SHELL.section_title("RECOMPENSAS", "Resgates protegidos por operação única"))
	var reward_grid := GridContainer.new()
	reward_grid.name = "EventRewardGrid"
	reward_grid.columns = 1 if get_viewport_rect().size.x < 700.0 else mini(3, maxi(1, definition.rewards.size()))
	reward_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_grid.add_theme_constant_override("h_separation", 9)
	reward_grid.add_theme_constant_override("v_separation", 9)
	box.add_child(reward_grid)
	var claimed: Array = progress.get("claimed_rewards", [])
	for reward: EventReward in definition.rewards:
		var reward_card := REWARD_CARD_SCRIPT.new() as PanelContainer
		reward_grid.add_child(reward_card)
		reward_card.call("setup", reward, claimed.has(reward.reward_id), secondary)

func _build_header(box: VBoxContainer, definition: EventDefinition, state: StringName, progress: Dictionary, accent: Color, secondary: Color) -> void:
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 12)
	box.add_child(heading)
	var symbol := SHELL.label(String(definition.theme.get("symbol", "◆")), 38, accent, HORIZONTAL_ALIGNMENT_CENTER)
	symbol.custom_minimum_size.x = 54
	heading.add_child(symbol)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.custom_minimum_size.y = 66
	heading.add_child(copy)
	copy.add_child(SHELL.label(definition.name.to_upper(), 27, SHELL.COLOR_TEXT))
	var description_label := SHELL.label(definition.description, 12, SHELL.COLOR_MUTED)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description_label.custom_minimum_size.y = 24
	copy.add_child(description_label)
	var status_copy := _state_copy(definition, state)
	var status_label := SHELL.label(status_copy, 12, accent, HORIZONTAL_ALIGNMENT_RIGHT)
	status_label.custom_minimum_size = Vector2(150, 48)
	heading.add_child(status_label)
	var totals := _progress_totals(definition, progress)
	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 10)
	box.add_child(progress_row)
	progress_row.add_child(SHELL.progress_bar(float(totals.current) / float(maxi(1, int(totals.target))), secondary, 11))
	var percentage_label := SHELL.label("%d%%" % roundi(float(totals.current) * 100.0 / float(maxi(1, int(totals.target)))), 13, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	percentage_label.custom_minimum_size.x = 58
	progress_row.add_child(percentage_label)
	var currency_definition: Dictionary = definition.metadata.get("currency", {})
	if not currency_definition.is_empty():
		var currency_id := String(currency_definition.get("currency_id", ""))
		var balance := int(Dictionary(progress.get("event_currency", {})).get(currency_id, 0))
		box.add_child(SHELL.label("%s  %d  •  %s" % [String(currency_definition.get("symbol", "◆")), balance, String(currency_definition.get("name", "Moeda do evento"))], 13, accent))

func _state_copy(definition: EventDefinition, state: StringName) -> String:
	var timestamp := EventManager.current_unix_time()
	var schedule: Dictionary = EventManager.get_schedule_snapshot(definition.event_id)
	match state:
		EventManager.STATE_ACTIVE: return "TERMINA EM\n%s" % _duration(int(schedule.get("next_end", definition.end_time)) - timestamp)
		EventManager.STATE_UPCOMING: return "COMEÇA EM\n%s" % _duration(int(schedule.get("next_start", definition.start_time)) - timestamp)
		EventManager.STATE_ENDED: return "ENCERRADO"
		_: return "DESATIVADO"

func _duration(seconds_value: int) -> String:
	var seconds := maxi(0, seconds_value)
	var days := floori(float(seconds) / 86400.0)
	var hours := floori(float(seconds % 86400) / 3600.0)
	if days > 0:
		return "%dd %02dh" % [days, hours]
	return "%02dh %02dmin" % [hours, floori(float(seconds % 3600) / 60.0)]

func _progress_totals(definition: EventDefinition, progress: Dictionary) -> Dictionary:
	var current := 0
	var target := 0
	var values: Dictionary = progress.get("challenge_progress", {})
	for challenge: EventChallenge in definition.challenges:
		current += clampi(int(values.get(challenge.challenge_id, 0)), 0, challenge.target)
		target += challenge.target
	return {"current":current, "target":target}
