class_name PremiumMatchResultPanel
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")

func build(host: Control, result_data: Dictionary, replay_action: Callable, continue_action: Callable) -> void:
	name = "PremiumMatchResultPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 6)
	var won := bool(result_data.get("won", false))
	add_child(SHELL.label("RESULTADO DA PARTIDA", 29, SHELL.COLOR_GOLD if won else SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var context_line := SHELL.label(String(result_data.get("note", "BOA PARTIDA  •  CADA MESA CONTA")), 11, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	context_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context_line.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var note_font_size := MOBILE_UI.font_size(11, SaveService.data.settings)
	var note_width := maxf(240.0, minf(1010.0, host.get_viewport_rect().size.x - 76.0))
	var estimated_lines := maxi(1, ceili(float(context_line.text.length() * note_font_size) * 0.64 / note_width))
	context_line.custom_minimum_size.y = maxf(24.0, float(estimated_lines * (note_font_size + 6)))
	add_child(context_line)
	var score_card := SHELL.panel(SHELL.COLOR_GOLD if won else SHELL.COLOR_DANGER, true)
	score_card.custom_minimum_size.y = 150
	add_child(score_card)
	var score_row := HBoxContainer.new()
	score_row.alignment = BoxContainer.ALIGNMENT_CENTER
	score_row.add_theme_constant_override("separation", 18)
	score_card.add_child(score_row)
	var profile: Dictionary = SaveService.player_profile()
	score_row.add_child(_player_identity(host, int(profile.get("avatar", 0)), String(profile.get("name", "Jogador")), "VOCÊ"))
	var score_box := VBoxContainer.new()
	score_box.custom_minimum_size.x = 330
	score_box.alignment = BoxContainer.ALIGNMENT_CENTER
	score_row.add_child(score_box)
	score_box.add_child(SHELL.label(String(result_data.get("headline", "VITÓRIA" if won else "DERROTA")), 34, SHELL.COLOR_GOLD if won else SHELL.COLOR_DANGER, HORIZONTAL_ALIGNMENT_CENTER))
	var score: Array = result_data.get("score", [1 if won else 0, 0 if won else 1])
	score_box.add_child(SHELL.label("%d   ×   %d" % [int(score[0]), int(score[1])], 42, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	score_box.add_child(SHELL.label(String(result_data.get("mode", "PARTIDA")).to_upper(), 11, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	score_row.add_child(_player_identity(host, int(result_data.get("opponent_avatar", 0)), String(result_data.get("opponent", "Adversário")), "RIVAL"))
	var rewards := SHELL.panel(SHELL.COLOR_GOLD, true)
	add_child(rewards)
	var reward_box := VBoxContainer.new()
	reward_box.add_theme_constant_override("separation", 5)
	rewards.add_child(reward_box)
	reward_box.add_child(SHELL.label("RECOMPENSAS", 14, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var reward_row := HBoxContainer.new()
	reward_row.add_theme_constant_override("separation", 8)
	reward_box.add_child(reward_row)
	reward_row.add_child(SHELL.metric("MOEDAS", "+%s" % SHELL.format_number(int(result_data.get("coins", 0))), "●"))
	reward_row.add_child(SHELL.metric("EXPERIÊNCIA", "+%s XP" % SHELL.format_number(int(result_data.get("xp", 0))), "◆"))
	var progression: Dictionary = ProgressionManager.snapshot()
	reward_row.add_child(SHELL.metric("NÍVEL", str(int(progression.get("level", 1))), "♛"))
	var league_text := "NÃO INICIADA"
	if CareerManager.has_career():
		league_text = "#%d" % int(Dictionary(CareerManager.state.get("ranking", {})).get("position", 0))
	reward_row.add_child(SHELL.metric("RANKING", league_text, "🏆"))
	var statistics := SHELL.panel(SHELL.COLOR_GREEN)
	add_child(statistics)
	var stats_box := VBoxContainer.new()
	statistics.add_child(stats_box)
	stats_box.add_child(SHELL.label("ESTATÍSTICAS DA PARTIDA", 13, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 8)
	stats_box.add_child(stats_row)
	var default_stats: Array[Dictionary] = [
		{"label":"BOLAS ENCAÇAPADAS", "value":str(int(result_data.get("pocketed", 0))), "icon":"●"},
		{"label":"RESULTADO", "value":"VENCEU" if won else "PERDEU", "icon":"✓" if won else "×"},
		{"label":"SEQUÊNCIA ATUAL", "value":str(int(progression.get("win_streak", 0))), "icon":"◆"},
	]
	var shown_stats: Array = result_data.get("stats", default_stats)
	for stat_value: Variant in shown_stats:
		var stat: Dictionary = stat_value
		stats_row.add_child(SHELL.metric(String(stat.get("label", "DADO")), String(stat.get("value", "—")), String(stat.get("icon", "◆"))))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	add_child(actions)
	if bool(result_data.get("show_replay", true)):
		var replay := SHELL.button(String(result_data.get("replay_label", "JOGAR NOVAMENTE")), replay_action, false)
		replay.custom_minimum_size.y = 64
		actions.add_child(replay)
	var continue_button := SHELL.button(String(result_data.get("continue_label", "CONTINUAR")), continue_action, true)
	continue_button.custom_minimum_size.y = 64
	actions.add_child(continue_button)
	var extra_actions: Array = result_data.get("extra_actions", [])
	if not extra_actions.is_empty():
		var secondary_row := HBoxContainer.new()
		secondary_row.add_theme_constant_override("separation", 8)
		add_child(secondary_row)
		for action_value: Variant in extra_actions:
			var action_data: Dictionary = action_value
			var extra_button := SHELL.button(String(action_data.get("label", "AÇÃO")), action_data.get("action", Callable()), false)
			extra_button.custom_minimum_size.y = 52
			secondary_row.add_child(extra_button)
	MOBILE_UI.enforce_touch_targets(self)

func _player_identity(host: Control, avatar_index: int, player_name: String, role: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 210
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var portrait_value: Variant = host.call("_portrait", avatar_index, Vector2(72, 72))
	var portrait := portrait_value as TextureRect
	if portrait != null:
		box.add_child(portrait)
	box.add_child(SHELL.label(player_name.to_upper(), 18, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.label(role, 10, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return box
