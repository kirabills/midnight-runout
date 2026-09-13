class_name PremiumMatchResultPanel
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")

func build(host: Control, result_data: Dictionary, replay_action: Callable, continue_action: Callable) -> void:
	name = "PremiumMatchResultPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	var won := bool(result_data.get("won", false))
	add_child(SHELL.label("RESULTADO DA PARTIDA", 29, SHELL.COLOR_GOLD if won else SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	add_child(SHELL.label("BOA PARTIDA  •  CADA MESA CONTA", 11, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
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
	score_box.add_child(SHELL.label("VITÓRIA" if won else "DERROTA", 34, SHELL.COLOR_GOLD if won else SHELL.COLOR_DANGER, HORIZONTAL_ALIGNMENT_CENTER))
	score_box.add_child(SHELL.label("%d   ×   %d" % [1 if won else 0, 0 if won else 1], 42, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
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
	stats_row.add_child(SHELL.metric("BOLAS ENCAÇAPADAS", str(int(result_data.get("pocketed", 0))), "●"))
	stats_row.add_child(SHELL.metric("RESULTADO", "VENCEU" if won else "PERDEU", "✓" if won else "×"))
	stats_row.add_child(SHELL.metric("SEQUÊNCIA ATUAL", str(int(progression.get("win_streak", 0))), "◆"))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	add_child(actions)
	var replay := SHELL.button("JOGAR NOVAMENTE", replay_action, false)
	replay.custom_minimum_size.y = 64
	actions.add_child(replay)
	var continue_button := SHELL.button("CONTINUAR", continue_action, true)
	continue_button.custom_minimum_size.y = 64
	actions.add_child(continue_button)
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
