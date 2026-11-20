class_name PremiumMatchResultPanel
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")

var _rematch_button: Button
var _rematch_status: Label
var _rematch_action: Callable
var _result_host: Control
var _rematch_popup: Control
var _compact := false

func build(host: Control, result_data: Dictionary, replay_action: Callable, continue_action: Callable) -> void:
	_result_host = host
	_compact = MOBILE_UI.is_compact(host.get_viewport_rect().size)
	name = "PremiumMatchResultPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 6)
	var won := bool(result_data.get("won", false))
	var is_draw := bool(result_data.get("draw", false))
	add_child(SHELL.label("RESULTADO DA PARTIDA", 29, SHELL.COLOR_GOLD if won or is_draw else SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var context_line := SHELL.label(String(result_data.get("note", "BOA PARTIDA  •  CADA MESA CONTA")), 11, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	context_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context_line.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var note_font_size := MOBILE_UI.font_size(11, SaveService.data.settings)
	var note_width := maxf(240.0, minf(1010.0, host.get_viewport_rect().size.x - 76.0))
	var estimated_lines := maxi(1, ceili(float(context_line.text.length() * note_font_size) * 0.64 / note_width))
	context_line.custom_minimum_size.y = maxf(24.0, float(estimated_lines * (note_font_size + 6)))
	add_child(context_line)
	var score_card := SHELL.panel(SHELL.COLOR_GOLD if won or is_draw else SHELL.COLOR_DANGER, true)
	score_card.custom_minimum_size.y = 150
	add_child(score_card)
	var score_row := HBoxContainer.new()
	score_row.alignment = BoxContainer.ALIGNMENT_CENTER
	score_row.add_theme_constant_override("separation", 8 if _compact else 18)
	score_card.add_child(score_row)
	var profile: Dictionary = SaveService.player_profile()
	score_row.add_child(_player_identity(host, int(profile.get("avatar", 0)), String(profile.get("name", "Jogador")), "VOCÊ"))
	var score_box := VBoxContainer.new()
	score_box.custom_minimum_size.x = 200 if _compact else 330
	score_box.alignment = BoxContainer.ALIGNMENT_CENTER
	score_row.add_child(score_box)
	score_box.add_child(SHELL.label(String(result_data.get("headline", "EMPATE" if is_draw else ("VITÓRIA" if won else "DERROTA"))), 26 if _compact else 34, SHELL.COLOR_GOLD if won or is_draw else SHELL.COLOR_DANGER, HORIZONTAL_ALIGNMENT_CENTER))
	var score: Array = result_data.get("score", [1 if won else 0, 0 if won else 1])
	score_box.add_child(SHELL.label("%d   ×   %d" % [int(score[0]), int(score[1])], 42, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	score_box.add_child(SHELL.label(String(result_data.get("mode", "PARTIDA")).to_upper(), 11, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	score_row.add_child(_player_identity(host, int(result_data.get("opponent_avatar", 0)), String(result_data.get("opponent", "Adversário")), String(result_data.get("opponent_role", "RIVAL"))))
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
		{"label":"RESULTADO", "value":"EMPATE" if is_draw else ("VENCEU" if won else "PERDEU"), "icon":"=" if is_draw else ("✓" if won else "×")},
		{"label":"SEQUÊNCIA ATUAL", "value":str(int(progression.get("win_streak", 0))), "icon":"◆"},
	]
	var shown_stats: Array = result_data.get("stats", default_stats)
	for stat_value: Variant in shown_stats:
		var stat: Dictionary = stat_value
		stats_row.add_child(SHELL.metric(String(stat.get("label", "DADO")), String(stat.get("value", "—")), String(stat.get("icon", "◆"))))
	var mission_progress: Array[Dictionary] = []
	for change_value: Variant in Array(result_data.get("mission_progress", [])):
		if change_value is Dictionary:
			mission_progress.append(Dictionary(change_value).duplicate(true))
	if not mission_progress.is_empty():
		_append_mission_progress(mission_progress)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	add_child(actions)
	if bool(result_data.get("show_replay", true)):
		var replay := SHELL.button(String(result_data.get("replay_label", "JOGAR NOVAMENTE")), replay_action, false)
		replay.custom_minimum_size.y = 64
		actions.add_child(replay)
		if bool(result_data.get("online_rematch", false)):
			_rematch_button = replay
			_rematch_action = replay_action
			_rematch_button.name = "OnlineRematchButton"
	var continue_button := SHELL.button(String(result_data.get("continue_label", "CONTINUAR")), continue_action, true)
	continue_button.custom_minimum_size.y = 64
	actions.add_child(continue_button)
	if bool(result_data.get("online_rematch", false)):
		_rematch_status = SHELL.label("REVANCHE DISPONÍVEL ENQUANTO O RIVAL ESTIVER NA SALA", 11, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		_rematch_status.name = "OnlineRematchStatus"
		add_child(_rematch_status)
		if not MultiplayerManager.rematch_state_changed.is_connected(_on_rematch_state_changed):
			MultiplayerManager.rematch_state_changed.connect(_on_rematch_state_changed)
		var snapshot: Dictionary = MultiplayerManager.rematch_snapshot()
		_on_rematch_state_changed(bool(snapshot.get("local_requested", false)), bool(snapshot.get("remote_requested", false)))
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

func _exit_tree() -> void:
	if MultiplayerManager.rematch_state_changed.is_connected(_on_rematch_state_changed):
		MultiplayerManager.rematch_state_changed.disconnect(_on_rematch_state_changed)
	_close_rematch_popup()

func _on_rematch_state_changed(local_requested: bool, remote_requested: bool) -> void:
	if _rematch_button == null or not is_instance_valid(_rematch_button):
		return
	if local_requested:
		_rematch_button.text = "AGUARDANDO RIVAL…"
		_rematch_button.disabled = true
		_rematch_status.text = "PEDIDO ENVIADO • AGUARDANDO O OUTRO JOGADOR"
	elif remote_requested:
		_rematch_button.text = "ACEITAR REVANCHE"
		_rematch_button.disabled = false
		var opponent_display_name := _remote_player_name()
		_rematch_status.text = "%s QUER OUTRA PARTIDA" % opponent_display_name.to_upper()
		_show_rematch_popup(opponent_display_name)
	else:
		_rematch_button.text = "PEDIR REVANCHE"
		_rematch_button.disabled = false
		_rematch_status.text = "REVANCHE DISPONÍVEL ENQUANTO O RIVAL ESTIVER NA SALA"

func _show_rematch_popup(opponent_display_name: String) -> void:
	if _result_host == null or not is_instance_valid(_result_host) or (_rematch_popup != null and is_instance_valid(_rematch_popup)):
		return
	_rematch_popup = Control.new()
	_rematch_popup.name = "OnlineRematchPopup"
	_rematch_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rematch_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	_rematch_popup.z_index = 250
	_result_host.add_child(_rematch_popup)

	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rematch_popup.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rematch_popup.add_child(center)
	var prompt_panel := SHELL.panel(SHELL.COLOR_GOLD, true)
	prompt_panel.custom_minimum_size = Vector2(540, 280)
	center.add_child(prompt_panel)
	var prompt_box := VBoxContainer.new()
	prompt_box.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_box.add_theme_constant_override("separation", 16)
	prompt_panel.add_child(prompt_box)
	prompt_box.add_child(SHELL.label("PEDIDO DE REVANCHE", 27, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var prompt_message := SHELL.label("%s quer jogar outra partida." % opponent_display_name, 17, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	prompt_message.name = "OnlineRematchPopupMessage"
	prompt_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_message.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	prompt_message.custom_minimum_size.y = 34.0
	prompt_box.add_child(prompt_message)
	prompt_box.add_child(SHELL.label("A sala e o modo atual serão mantidos.", 12, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var prompt_actions := HBoxContainer.new()
	prompt_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_actions.add_theme_constant_override("separation", 12)
	prompt_box.add_child(prompt_actions)
	var dismiss_button := SHELL.button("AGORA NÃO", _close_rematch_popup, false)
	dismiss_button.custom_minimum_size.y = 64
	prompt_actions.add_child(dismiss_button)
	var accept_button := SHELL.button("ACEITAR REVANCHE", _accept_rematch_popup, true)
	accept_button.name = "OnlineRematchPopupAcceptButton"
	accept_button.custom_minimum_size.y = 64
	prompt_actions.add_child(accept_button)
	MOBILE_UI.enforce_touch_targets(_rematch_popup)

func _accept_rematch_popup() -> void:
	if _rematch_action.is_valid():
		_rematch_action.call()
	_close_rematch_popup()

func _close_rematch_popup() -> void:
	if _rematch_popup != null and is_instance_valid(_rematch_popup):
		_rematch_popup.queue_free()
	_rematch_popup = null

func _remote_player_name() -> String:
	var profile_name := String(MultiplayerManager.remote_profile.get("name", "Adversário")).strip_edges()
	return "Adversário" if profile_name.is_empty() else profile_name

func _append_mission_progress(changes: Array[Dictionary]) -> void:
	changes.sort_custom(_mission_change_priority)
	var panel := SHELL.panel(SHELL.COLOR_GREEN)
	panel.name = "MissionProgressSummary"
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(SHELL.label("PROGRESSO DAS MISSÕES", 13, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var visible_limit := 1 if get_viewport_rect().size.y <= 760.0 else 3
	var shown_count := mini(visible_limit, changes.size())
	for index: int in range(shown_count):
		box.add_child(_mission_progress_row(changes[index]))
	if changes.size() > shown_count:
		box.add_child(SHELL.label(
			"+%d outro%s objetivo%s avançado%s" % [
				changes.size() - shown_count,
				"" if changes.size() - shown_count == 1 else "s",
				"" if changes.size() - shown_count == 1 else "s",
				"" if changes.size() - shown_count == 1 else "s",
			],
			10,
			SHELL.COLOR_MUTED,
			HORIZONTAL_ALIGNMENT_CENTER,
		))

func _mission_progress_row(change: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 1)
	row.add_child(copy)
	var completed := bool(change.get("completed", false))
	var title_label := SHELL.label(
		String(change.get("title", "Objetivo")),
		14,
		SHELL.COLOR_GREEN if completed else SHELL.COLOR_TEXT,
	)
	title_label.custom_minimum_size.y = 22
	copy.add_child(title_label)
	var category_labels := {
		"daily":"MISSÃO DIÁRIA",
		"weekly":"MISSÃO SEMANAL",
		"monthly":"MISSÃO MENSAL",
		"achievements":"CONQUISTA",
	}
	var detail := String(category_labels.get(String(change.get("category", "")), "MISSÃO"))
	var reward := String(change.get("reward", ""))
	if completed and not reward.is_empty():
		detail += " • %s DISPONÍVEL" % reward.to_upper()
	var detail_label := SHELL.label(detail, 9, SHELL.COLOR_MUTED)
	detail_label.custom_minimum_size.y = 18
	copy.add_child(detail_label)
	var before := int(change.get("before", 0))
	var after := int(change.get("after", 0))
	var target := maxi(1, int(change.get("target", 1)))
	var progress_text := "CONCLUÍDA" if completed else "%d → %d / %d" % [before, after, target]
	var progress_label := SHELL.label(
		progress_text,
		13,
		SHELL.COLOR_GREEN if completed else SHELL.COLOR_GOLD,
		HORIZONTAL_ALIGNMENT_RIGHT,
	)
	progress_label.custom_minimum_size = Vector2(150, 22)
	row.add_child(progress_label)
	return row

func _mission_change_priority(a: Dictionary, b: Dictionary) -> bool:
	var a_completed := bool(a.get("completed", false))
	var b_completed := bool(b.get("completed", false))
	if a_completed != b_completed:
		return a_completed
	var a_ratio := float(a.get("after", 0)) / float(maxi(1, int(a.get("target", 1))))
	var b_ratio := float(b.get("after", 0)) / float(maxi(1, int(b.get("target", 1))))
	if not is_equal_approx(a_ratio, b_ratio):
		return a_ratio > b_ratio
	return String(a.get("title", "")) < String(b.get("title", ""))

func _player_identity(host: Control, avatar_index: int, player_name: String, role: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	var is_rival := role.begins_with("RIVAL")
	box.name = "ResultOpponentIdentity" if is_rival else "ResultPlayerIdentity"
	box.custom_minimum_size.x = 130 if _compact else 210
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var portrait_value: Variant = host.call("_portrait", avatar_index, Vector2(72, 72))
	var portrait := portrait_value as TextureRect
	if portrait != null:
		portrait.name = "ResultOpponentPortrait" if is_rival else "ResultPlayerPortrait"
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(portrait)
	var name_label := SHELL.label(player_name.to_upper(), 18, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	name_label.name = "ResultOpponentName" if is_rival else "ResultPlayerName"
	if _compact:
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	box.add_child(name_label)
	var role_label := SHELL.label(role, 10, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	role_label.name = "ResultOpponentRole" if is_rival else "ResultPlayerRole"
	box.add_child(role_label)
	return box
