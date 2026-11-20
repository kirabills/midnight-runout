class_name MatchHud
extends RefCounted
## Componentes reutilizáveis do HUD da partida.

const PORTRAIT_SHADER_CODE := "shader_type canvas_item;\nvarying vec2 local_pos;\nvoid vertex() {\n\tlocal_pos = VERTEX;\n}\nvoid fragment() {\n\tvec2 center = vec2(26.0, 26.0);\n\tfloat d = length(local_pos - center);\n\tvec4 tex = texture(TEXTURE, UV);\n\ttex.a *= 1.0 - smoothstep(23.0, 24.0, d);\n\tCOLOR = tex;\n}"
const MATCH_RESULT_SCENE := preload("res://ui/premium/match_result_panel.tscn")
const LUCKY_BALL_HUD := preload("res://ui/lucky_ball/lucky_ball_hud.gd")
const ONLINE_SOCIAL_OVERLAY := preload("res://ui/online/online_social_overlay.gd")
const ONLINE_PING_INDICATOR := preload("res://ui/online/online_ping_indicator.gd")
const COLOR_CYAN := Color("#19dc7b")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")

static var _portrait_shader: Shader

var _app_root: Control
var _online_opponent_name_label: Label
var _online_opponent_subtitle_label: Label
var _online_opponent_portrait: TextureRect

func _init(app_root: Control) -> void:
	_app_root = app_root

func create_turn_portrait(
	portrait: TextureRect,
	is_visible: bool,
	is_player: bool,
) -> Dictionary:
	var circle_material := ShaderMaterial.new()
	circle_material.shader = _shared_portrait_shader()
	portrait.material = circle_material

	var container := Control.new()
	container.custom_minimum_size = Vector2(52, 52)
	container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	container.visible = is_visible
	container.add_child(portrait)

	var turn_ring := Control.new()
	turn_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	turn_ring.draw.connect(
		Callable(_app_root, "_draw_avatar_ring").bind(turn_ring, is_player)
	)
	container.add_child(turn_ring)
	return {
		"container": container,
		"ring": turn_ring,
	}

func build_match(game: PoolSimulation) -> void:
	var safe_root := _app_root.get("safe_root") as Control
	var current_mode: StringName = _app_root.get("current_mode")
	var simulation_mode: StringName = game.game_mode
	var online_match := game.lan_mode
	var current_npc: Dictionary = _app_root.get("current_npc")
	var current_region: Dictionary = _app_root.get("current_region")
	var compact := bool(_app_root.call("_is_compact_layout"))
	var viewport_size := _app_root.get_viewport_rect().size
	var controls_on_side := viewport_size.x >= viewport_size.y * 1.45
	_app_root.set("match_controls_on_side", controls_on_side)

	var overlay := VBoxContainer.new()
	overlay.clip_contents = true
	overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	overlay.add_theme_constant_override("separation", 8)
	safe_root.add_child(overlay)

	var aim_hold_timer := Timer.new()
	aim_hold_timer.one_shot = true
	aim_hold_timer.timeout.connect(Callable(_app_root, "_on_aim_hold_timeout"))
	overlay.add_child(aim_hold_timer)
	_app_root.set("aim_hold_timer", aim_hold_timer)

	var top := HBoxContainer.new()
	top.clip_contents = true
	top.custom_minimum_size.y = 68 if simulation_mode == &"mode_61" else (52 if compact else 60)
	top.add_theme_constant_override("separation", 8 if compact else 15)
	overlay.add_child(top)

	var player_profile: Dictionary = SaveService.data.get("player_profile", {})
	var player_portrait := _app_root.call("_portrait", int(player_profile.get("avatar", 0)), Vector2(52, 52)) as TextureRect
	var player_avatar := create_turn_portrait(player_portrait, not compact, true)
	top.add_child(player_avatar.container as Control)
	_app_root.set("player_turn_ring", player_avatar.ring as Control)

	var player_panel := _app_root.call("_panel") as PanelContainer
	player_panel.custom_minimum_size.x = 148 if compact else 220
	top.add_child(player_panel)
	var player_stack := VBoxContainer.new()
	player_stack.add_theme_constant_override("separation", 2)
	player_panel.add_child(player_stack)
	var player_box := HBoxContainer.new()
	player_box.add_theme_constant_override("separation", 10)
	player_stack.add_child(player_box)
	var turn_label := _app_root.call("_label", _app_root.tr(&"player_you"), 20, COLOR_CYAN) as Label
	player_box.add_child(turn_label)
	_app_root.set("turn_label", turn_label)
	var group_label := _app_root.call("_label", _app_root.tr(&"group_open"), 16, COLOR_MUTED) as Label
	group_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	group_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	player_box.add_child(group_label)
	_app_root.set("group_label", group_label)

	var hud_progression: Dictionary = ProgressionManager.snapshot()
	var level_row := HBoxContainer.new()
	level_row.add_theme_constant_override("separation", 6)
	player_stack.add_child(level_row)
	var level_hud_label := _app_root.call("_label", "LV. %d" % int(hud_progression.get("level", 1)), 10, COLOR_GOLD) as Label
	level_row.add_child(level_hud_label)
	_app_root.set("level_hud_label", level_hud_label)
	var level_hud_bar := _app_root.call(
		"_xp_progress_bar",
		int(hud_progression.get("current_xp", 0)),
		int(hud_progression.get("xp_required", 0)),
		6,
	) as ProgressBar
	level_row.add_child(level_hud_bar)
	_app_root.set("level_hud_bar", level_hud_bar)

	var remote_profile: Dictionary = MultiplayerManager.remote_profile if online_match else {}
	var remote_avatar := int(remote_profile.get("avatar", current_npc.get("portrait", 0)))
	var rival_portrait := _app_root.call("_portrait", remote_avatar, Vector2(52, 52)) as TextureRect
	rival_portrait.name = "OnlineOpponentPortrait" if online_match else "OpponentPortrait"
	var rival_avatar := create_turn_portrait(rival_portrait, not compact, false)
	_app_root.set("rival_turn_ring", rival_avatar.ring as Control)
	var rival_info := VBoxContainer.new()
	rival_info.custom_minimum_size.x = 118 if compact else 170
	var opponent_fallback := ("CONVIDADO" if MultiplayerManager.is_host else "ANFITRIÃO") if online_match else String(current_npc.name)
	var opponent_name := String(remote_profile.get("name", opponent_fallback)).strip_edges()
	if opponent_name.is_empty():
		opponent_name = opponent_fallback
	var opponent_name_label := _app_root.call("_label", opponent_name, 17, COLOR_GOLD) as Label
	opponent_name_label.name = "OnlineOpponentName" if online_match else "OpponentName"
	opponent_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	opponent_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rival_info.add_child(opponent_name_label)
	var active_difficulty_label := String(_app_root.call("_match_difficulty_label", game.ai_difficulty)).to_upper()
	var opponent_subtitle := _opponent_subtitle(current_npc, current_region, active_difficulty_label, remote_profile)
	var opponent_subtitle_label := _app_root.call("_label", opponent_subtitle, 12, COLOR_MUTED) as Label
	opponent_subtitle_label.name = "OnlineOpponentSubtitle" if online_match else "OpponentSubtitle"
	opponent_subtitle_label.visible = not compact
	opponent_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rival_info.add_child(opponent_subtitle_label)
	if online_match:
		var ping_indicator := ONLINE_PING_INDICATOR.new() as OnlinePingIndicator
		rival_info.add_child(ping_indicator)
	_online_opponent_name_label = opponent_name_label if online_match else null
	_online_opponent_subtitle_label = opponent_subtitle_label if online_match else null
	_online_opponent_portrait = rival_portrait if online_match else null

	var match_center := VBoxContainer.new()
	match_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match_center.alignment = BoxContainer.ALIGNMENT_CENTER
	match_center.add_theme_constant_override("separation", 0)
	if bool(_app_root.get("career_match_active")):
		var session: Dictionary = CareerManager.state.get("pending_match", {})
		var league_score := _app_root.call("_label", "LIGA • %d × %d • FRAME %d" % [int(session.get("player_frames", 0)), int(session.get("opponent_frames", 0)), int(session.get("frame_index", 1))], 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER) as Label
		league_score.name = "LeagueSeriesScore"
		match_center.add_child(league_score)

	if compact:
		overlay.add_child(match_center)
	else:
		top.add_child(match_center)
	top.add_child(rival_info)
	top.add_child(rival_avatar.container as Control)

	var status_label := _app_root.call("_label", _app_root.tr(&"status_your_turn"), 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER) as Label
	status_label.autowrap_mode = TextServer.AUTOWRAP_OFF if controls_on_side else TextServer.AUTOWRAP_WORD_SMART
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label.visible = simulation_mode != &"mode_61"
	match_center.add_child(status_label)
	_app_root.set("status_label", status_label)
	# O tempo permanece no anel dos avatares; não duplicamos o relógio em texto.
	_app_root.set("match_clock_label", null)
	var mode_stats_label := _app_root.call("_label", game.get_mode_summary(), 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER) as Label
	mode_stats_label.autowrap_mode = TextServer.AUTOWRAP_OFF if controls_on_side else TextServer.AUTOWRAP_WORD_SMART
	mode_stats_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mode_stats_label.visible = bool(_app_root.call("_is_special_mode")) and simulation_mode not in [&"mode_61", &"lucky_ball"]
	match_center.add_child(mode_stats_label)
	_app_root.set("mode_stats_label", mode_stats_label)

	if simulation_mode == &"mode_61":
		player_panel.visible = false
		var mode_61_hud := Mode61HUD.new()
		var local_name := String(player_profile.get("name", "JOGADOR")).strip_edges().to_upper()
		mode_61_hud.configure(local_name, opponent_name.to_upper(), game.point_rules.target_score)
		match_center.add_child(mode_61_hud)
		_app_root.set("mode_61_hud", mode_61_hud)
	elif simulation_mode == &"lucky_ball":
		var lucky_hud := LUCKY_BALL_HUD.new() as LuckyBallHUD
		lucky_hud.name = "LuckyBallHUD"
		match_center.add_child(lucky_hud)
		lucky_hud.configure(game, opponent_name)

	var clock_snapshot := game.get_turn_clock_snapshot()
	_app_root.call("_on_turn_clock_changed", int(clock_snapshot.seconds), int(clock_snapshot.limit), int(clock_snapshot.player))
	var pause_button := _app_root.call("_button", "Ⅱ", Callable(_app_root, "show_pause"), false, 68) as Button
	pause_button.custom_minimum_size.y = 66
	pause_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	top.add_child(pause_button)

	var play_row := HBoxContainer.new()
	play_row.clip_contents = true
	play_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	play_row.add_theme_constant_override("separation", 8)
	overlay.add_child(play_row)
	var match_power_slot := Control.new()
	match_power_slot.name = "PowerCueArea"
	match_power_slot.custom_minimum_size = Vector2(86 if compact else 98, 236)
	match_power_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	match_power_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_row.add_child(match_power_slot)
	_app_root.set("match_power_slot", match_power_slot)
	var table_return_stack := VBoxContainer.new()
	table_return_stack.name = "TableAndBallReturn"
	table_return_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_return_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table_return_stack.add_theme_constant_override("separation", 0)
	play_row.add_child(table_return_stack)
	var match_table_slot := Control.new()
	match_table_slot.name = "TablePlayArea"
	match_table_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match_table_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	match_table_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_return_stack.add_child(match_table_slot)
	_app_root.set("match_table_slot", match_table_slot)
	var ball_drawer := PocketedBallDrawer.new()
	ball_drawer.custom_minimum_size = Vector2(180, 56 if compact else 62)
	ball_drawer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ball_drawer.configure_palette(game.rail_color, game.table_accent, game.felt_color)
	table_return_stack.add_child(ball_drawer)
	game.ball_pocketed.connect(ball_drawer.add_ball)
	game.ball_respotted.connect(ball_drawer.remove_ball)
	_app_root.set("ball_drawer", ball_drawer)
	_app_root.call_deferred("_sync_match_play_area")

	var controls_host: BoxContainer
	# O movimento periódico do próprio taco ensina o gesto de puxar sem texto.
	_app_root.set("pull_label", null)
	if controls_on_side:
		var side_controls := VBoxContainer.new()
		side_controls.name = "MatchControls"
		side_controls.custom_minimum_size.x = 98 if compact else 110
		side_controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
		side_controls.alignment = BoxContainer.ALIGNMENT_CENTER
		side_controls.add_theme_constant_override("separation", 8)
		play_row.add_child(side_controls)
		controls_host = side_controls
	else:
		var bottom_panel := _app_root.call("_panel") as PanelContainer
		overlay.add_child(bottom_panel)
		var bottom_stack := VBoxContainer.new()
		bottom_panel.add_child(bottom_stack)
		var bottom := HBoxContainer.new()
		bottom.add_theme_constant_override("separation", 8 if compact else 14)
		bottom.alignment = BoxContainer.ALIGNMENT_CENTER
		controls_host = bottom
		bottom_stack.add_child(bottom)

	var aim_controls: BoxContainer
	if controls_on_side:
		aim_controls = VBoxContainer.new()
	else:
		aim_controls = HBoxContainer.new()
	aim_controls.add_theme_constant_override("separation", 7)
	if controls_on_side:
		aim_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_host.add_child(aim_controls)
	var side_button_width := (98 if compact else 110) if controls_on_side else 0
	var match_control_height := 68.0 if compact else 76.0
	var aim_left_button := _aim_button("◀", -1, side_button_width if controls_on_side else 68, match_control_height, "Ajustar a linha de direção para a esquerda", "Mira para a esquerda")
	aim_controls.add_child(aim_left_button)
	_app_root.set("aim_left_button", aim_left_button)
	var aim_right_button := _aim_button("▶", 1, side_button_width if controls_on_side else 68, match_control_height, "Ajustar a linha de direção para a direita", "Mira para a direita")
	aim_controls.add_child(aim_right_button)
	_app_root.set("aim_right_button", aim_right_button)
	var powerup_button := _app_root.call(
		"_button",
		"⚡" if compact or controls_on_side else "⚡  %d" % powerup_total(),
		Callable(_app_root, "show_match_powerups"),
		false,
		side_button_width if controls_on_side else (68 if compact else 104),
	) as Button
	powerup_button.custom_minimum_size.y = match_control_height
	powerup_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if controls_on_side else Control.SIZE_SHRINK_END
	powerup_button.tooltip_text = "Abrir inventário de power-ups"
	powerup_button.visible = not online_match and current_mode not in [&"lan_versus", &"challenge"] and not bool(_app_root.get("career_match_active")) and not (bool(_app_root.get("story_match_active")) and bool(_app_root.get("_editor_story_unlock_all")))
	controls_host.add_child(powerup_button)
	_app_root.set("powerup_button", powerup_button)
	var spin_button := _app_root.call(
		"_button",
		"●",
		Callable(_app_root, "show_spin_selector"),
		false,
		side_button_width if controls_on_side else 72,
	) as Button
	spin_button.custom_minimum_size.y = match_control_height
	spin_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if controls_on_side else Control.SIZE_SHRINK_END
	spin_button.add_theme_font_size_override("font_size", 36)
	spin_button.set_meta("ui_fixed_font", true)
	spin_button.add_theme_color_override("font_color", Color.WHITE)
	spin_button.tooltip_text = "Escolher topspin, backspin ou efeito lateral"
	spin_button.accessibility_name = "Efeito da bola branca"
	controls_host.add_child(spin_button)
	_app_root.set("spin_button", spin_button)
	if online_match:
		var social_overlay := ONLINE_SOCIAL_OVERLAY.new() as OnlineSocialOverlay
		match_table_slot.add_child(social_overlay)
		social_overlay.build(_app_root, controls_host, controls_on_side, compact)

func _opponent_subtitle(
	current_npc: Dictionary,
	current_region: Dictionary,
	active_difficulty_label: String,
	remote_profile: Dictionary = {},
) -> String:
	if bool(_app_root.get("career_match_active")):
		return "LIGA • PARTIDA OFICIAL"
	if bool(_app_root.get("tournament_match_active")):
		return "TORNEIO • %s • IA %s" % [TournamentManager.stage_label(String(TournamentManager.state.get("current_stage", "groups"))), active_difficulty_label]
	if MultiplayerManager.active:
		return "MULTIJOGADOR ONLINE • NV. %d" % maxi(1, int(remote_profile.get("level", 1)))
	if bool(_app_root.get("story_match_active")):
		return "%s • %s • IA %s" % [String(current_npc.match_context), String(current_npc.mode_label).to_upper(), active_difficulty_label]
	if bool(_app_root.call("_is_special_mode")):
		return "%s • IA %s" % [String(_app_root.call("_current_mode_name")), active_difficulty_label]
	if bool(_app_root.get("_selected_difficulty_active")):
		return "PARTIDA RÁPIDA • IA %s" % active_difficulty_label
	return String(current_region.difficulty_label)

func on_remote_profile_received(profile: Dictionary) -> void:
	var player_name := String(profile.get("name", "Jogador")).strip_edges()
	if player_name.is_empty():
		player_name = "Jogador"
	if _online_opponent_name_label != null and is_instance_valid(_online_opponent_name_label):
		_online_opponent_name_label.text = player_name
	if _online_opponent_subtitle_label != null and is_instance_valid(_online_opponent_subtitle_label):
		_online_opponent_subtitle_label.text = "MULTIJOGADOR ONLINE • NV. %d" % maxi(1, int(profile.get("level", 1)))
	if _online_opponent_portrait != null and is_instance_valid(_online_opponent_portrait):
		_online_opponent_portrait.texture = _app_root.call("_portrait_texture", clampi(int(profile.get("avatar", 0)), 0, 255)) as Texture2D
	var mode_61_hud := _valid_app_node(&"mode_61_hud") as Mode61HUD
	if mode_61_hud != null:
		mode_61_hud.set_rival_name(player_name.to_upper())

func _aim_button(
	text: String,
	direction: int,
	width: float,
	height: float,
	tooltip: String,
	accessibility_name: String,
) -> Button:
	var button := _app_root.call("_button", text, Callable(_app_root, "_adjust_player_aim").bind(direction), false, width) as Button
	button.custom_minimum_size.y = height
	button.add_theme_font_size_override("font_size", 25)
	button.set_meta("ui_fixed_font", true)
	button.tooltip_text = tooltip
	button.accessibility_name = accessibility_name
	button.button_down.connect(Callable(_app_root, "_start_aim_hold").bind(direction))
	button.button_up.connect(Callable(_app_root, "_stop_aim_hold"))
	return button

func show_match_result(
	player_won: bool,
	pocketed_count: int,
	earned_coins: int,
	xp_result: Dictionary,
	options: Dictionary = {},
) -> void:
	var dialog := _app_root.call("_modal_panel", Vector2(1060, 688)) as PanelContainer
	var scroll_script := _app_root.get("TouchScrollContainerScene") as Script
	var result_scroll := scroll_script.new() as ScrollContainer
	result_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	result_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	result_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialog.add_child(result_scroll)
	var result_panel := MATCH_RESULT_SCENE.instantiate() as VBoxContainer
	result_scroll.add_child(result_panel)
	var current_mode: StringName = _app_root.get("current_mode")
	var current_npc: Dictionary = _app_root.get("current_npc")
	var online_match := MultiplayerManager.active
	var remote_profile: Dictionary = MultiplayerManager.remote_profile.duplicate(true) if online_match else {}
	var opponent_name := String(remote_profile.get("name", "Convidado" if online_match else current_npc.get("name", "Adversário"))).strip_edges()
	if opponent_name.is_empty():
		opponent_name = "Convidado" if online_match else "Adversário"
	var result_data := {
		"won": player_won,
		"opponent": opponent_name,
		"opponent_avatar": clampi(int(remote_profile.get("avatar", 0)), 0, 255) if online_match else int(current_npc.get("portrait", 0)),
		"opponent_role": "RIVAL • NV. %d" % maxi(1, int(remote_profile.get("level", 1))) if online_match else "RIVAL",
		"mode": ("Modo 61 online" if current_mode == &"mode_61" else "Bola 8 online") if online_match else _app_root.call("_current_mode_name"),
		"coins": earned_coins,
		"xp": int(xp_result.get("xp_awarded", 0)),
		"pocketed": pocketed_count,
		"mission_progress":Array(xp_result.get("mission_progress", [])).duplicate(true),
	}
	result_data.merge(options, true)
	var replay_action := Callable(_app_root, "_restart_match")
	var continue_action := Callable(_app_root, "_return_to_menu")
	if options.get("replay_action") is Callable:
		replay_action = options["replay_action"]
	if options.get("continue_action") is Callable:
		continue_action = options["continue_action"]
	result_panel.build(_app_root, result_data, replay_action, continue_action)

func powerup_total() -> int:
	var total := 0
	for powerup: Dictionary in GameContent.POWERUPS:
		total += SaveService.powerup_count(String(powerup.id))
	return total

func reset_mode_61(game: PoolSimulation) -> void:
	var mode_61_hud := _valid_app_node(&"mode_61_hud") as Mode61HUD
	if mode_61_hud == null:
		return
	var localized := _localized_point_race_state(game, game.point_rules.scores, game.point_rules.current_player, -1)
	mode_61_hud.update_scores(
		localized.scores,
		int(localized.current_player),
		-1,
		0,
		[],
		"PRIMEIRO A 61 VENCE",
		false,
	)

func show_powerups() -> void:
	var game: Node = _app_root.get("game")
	var modal: Control = _app_root.get("modal")
	if game == null or modal != null:
		return
	var dialog := _app_root.call("_modal_panel", Vector2(760, 500)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_app_root.call("_label", "POWER-UPS DA PARTIDA", 27, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_label", "Escolha um consumível. Ele será removido do estoque somente ao ativar.", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var powerup_grid := GridContainer.new()
	powerup_grid.columns = int(_app_root.call("_responsive_menu_columns"))
	powerup_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	powerup_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	powerup_grid.add_theme_constant_override("h_separation", 10)
	powerup_grid.add_theme_constant_override("v_separation", 10)
	box.add_child(powerup_grid)
	for powerup: Dictionary in GameContent.POWERUPS:
		var card := _app_root.call("_panel") as PanelContainer
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		powerup_grid.add_child(card)
		var item_box := VBoxContainer.new()
		item_box.alignment = BoxContainer.ALIGNMENT_CENTER
		item_box.add_theme_constant_override("separation", 8)
		card.add_child(item_box)
		item_box.add_child(_app_root.call("_label", String(powerup.icon), 34, Color(String(powerup.color)), HORIZONTAL_ALIGNMENT_CENTER))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_box.add_child(info)
		info.add_child(_app_root.call("_label", String(powerup.name), 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		var description := _app_root.call(
			"_label",
			"%s  •  ESTOQUE: %d" % [String(powerup.description), SaveService.powerup_count(String(powerup.id))],
			12,
			COLOR_MUTED,
			HORIZONTAL_ALIGNMENT_CENTER,
		) as Label
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(description)
		var use_button := _app_root.call(
			"_button",
			"USAR",
			Callable(self, "use_powerup").bind(String(powerup.id)),
			true,
			105,
		) as Button
		use_button.disabled = SaveService.powerup_count(String(powerup.id)) <= 0
		item_box.add_child(use_button)
	box.add_child(_app_root.call("_button", "FECHAR", Callable(_app_root, "_close_modal"), false))

func use_powerup(powerup_id: String) -> void:
	var game: Node = _app_root.get("game")
	if game == null or SaveService.powerup_count(powerup_id) <= 0:
		return
	if bool(game.call("activate_powerup", powerup_id)) and SaveService.consume_powerup(powerup_id):
		_app_root.call("_close_modal")
		var powerup_button: Button = _app_root.get("powerup_button")
		if powerup_button != null and is_instance_valid(powerup_button):
			powerup_button.text = "⚡  %d" % powerup_total()

func on_status_changed(key: String) -> void:
	var game := _valid_app_node(&"game") as PoolSimulation
	var current_mode: StringName = game.game_mode if game != null else _app_root.get("current_mode")
	var mode_61_hud := _valid_app_node(&"mode_61_hud") as Mode61HUD
	var status_label := _valid_app_node(&"status_label") as Label
	if current_mode == &"mode_61" and mode_61_hud != null:
		mode_61_hud.set_status(_app_root.tr(key))
	if status_label != null:
		var translated := _app_root.tr(key)
		if status_label.text != translated:
			status_label.text = translated
	sync_input_state()
	Callable(self, "sync_input_state").call_deferred()

func on_turn_changed(player: int, group_key: StringName) -> void:
	var turn_label := _app_root.get("turn_label") as Label
	if turn_label == null:
		Callable(self, "sync_input_state").call_deferred()
		return
	var game := _app_root.get("game") as PoolSimulation
	var current_mode: StringName = _app_root.get("current_mode")
	var local_turn := player == (game.local_player if game != null and game.lan_mode else 0)
	turn_label.text = _app_root.tr(&"player_you") if local_turn else _app_root.tr(&"player_rival")
	turn_label.modulate = COLOR_CYAN if local_turn else COLOR_GOLD
	var mode_61_hud := _app_root.get("mode_61_hud") as Mode61HUD
	if current_mode == &"mode_61" and mode_61_hud != null and game != null:
		var localized := _localized_point_race_state(game, game.point_rules.scores, game.point_rules.current_player, -1)
		mode_61_hud.update_scores(localized.scores, int(localized.current_player), -1, 0, [], "", true)
	var local_group: StringName = game.rules.group_label(game.local_player) if game != null and game.lan_mode else group_key
	var group_label := _app_root.get("group_label") as Label
	if group_label != null:
		group_label.text = _app_root.tr(local_group)
	sync_input_state()
	Callable(self, "sync_input_state").call_deferred()

func on_turn_clock_changed(seconds_remaining: int, time_limit: int, player: int) -> void:
	_app_root.set("match_clock_seconds", seconds_remaining)
	_app_root.set("match_clock_limit", time_limit)
	var previous_player := int(_app_root.get("match_clock_player"))
	var ring_tween := _app_root.get("ring_tween") as Tween
	if previous_player != player:
		_app_root.set("match_clock_player", player)
		_app_root.set("ring_progress", float(seconds_remaining) / float(time_limit) if time_limit > 0 else 0.0)
		if ring_tween != null and ring_tween.is_valid():
			ring_tween.kill()
	if seconds_remaining < 0:
		AudioService.stop_tick()
		_app_root.set("ring_progress", 0.0)
		if ring_tween != null and ring_tween.is_valid():
			ring_tween.kill()
	else:
		if ring_tween != null and ring_tween.is_valid():
			ring_tween.kill()
		ring_tween = _app_root.create_tween()
		_app_root.set("ring_tween", ring_tween)
		var target_progress := float(seconds_remaining - 1) / float(time_limit) if seconds_remaining > 0 and time_limit > 0 else 0.0
		ring_tween.tween_method(
			Callable(self, "update_ring_progress"),
			float(seconds_remaining) / float(time_limit) if time_limit > 0 else 0.0,
			target_progress,
			1.0,
		)
		if seconds_remaining <= 5 and seconds_remaining > 0:
			AudioService.start_tick(seconds_remaining)
		else:
			AudioService.stop_tick()

func update_ring_progress(value: float) -> void:
	_app_root.set("ring_progress", value)
	var player_turn_ring := _app_root.get("player_turn_ring") as Control
	var rival_turn_ring := _app_root.get("rival_turn_ring") as Control
	if player_turn_ring != null and is_instance_valid(player_turn_ring):
		player_turn_ring.queue_redraw()
	if rival_turn_ring != null and is_instance_valid(rival_turn_ring):
		rival_turn_ring.queue_redraw()

func draw_avatar_ring(ring: Control, is_player_ring: bool) -> void:
	var current_mode: StringName = _app_root.get("current_mode")
	if current_mode in [&"practice", &"challenge"]:
		return
	var match_clock_seconds := int(_app_root.get("match_clock_seconds"))
	if match_clock_seconds < 0:
		return
	var game := _app_root.get("game") as PoolSimulation
	var local_player_index := game.local_player if game != null and game.lan_mode else 0
	if is_player_ring != (int(_app_root.get("match_clock_player")) == local_player_index):
		return
	var center := ring.size / 2.0
	var radius := minf(ring.size.x, ring.size.y) / 2.0 - 1.0
	ring.draw_arc(center, radius, 0, TAU, 32, Color(0, 0, 0, 0.4), 3.0, true)
	var ring_progress := float(_app_root.get("ring_progress"))
	if ring_progress > 0.0:
		var end_angle := -PI / 2.0 + TAU * ring_progress
		var color := Color("#ff6f76") if match_clock_seconds <= 5 else (COLOR_GOLD if match_clock_seconds <= 10 else COLOR_CYAN)
		ring.draw_arc(center, radius, -PI / 2.0, end_angle, 32, color, 3.0, true)

func on_group_assigned(player: int, group_key: StringName) -> void:
	var game := _app_root.get("game") as PoolSimulation
	var local_index := game.local_player if game != null and game.lan_mode else 0
	if player != local_index:
		return
	var group_name: String = {
		&"group_solids": "LISAS",
		&"group_stripes": "LISTRADAS",
		&"group_even": "PARES",
		&"group_odd": "ÍMPARES",
	}.get(group_key, "ABERTO")
	var status_label := _app_root.get("status_label") as Label
	if status_label != null:
		status_label.text = "SEU GRUPO: %s • ATÉ O FIM DA PARTIDA" % group_name
	show_group_notice(group_name)

func show_group_notice(group_name: String) -> void:
	var previous_notice := _app_root.get("group_notice") as Control
	if previous_notice != null and is_instance_valid(previous_notice):
		previous_notice.queue_free()
	var notice := Control.new()
	_app_root.set("group_notice", notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.z_index = 100
	_app_root.add_child(notice)
	var panel := _app_root.call("_panel") as PanelContainer
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.position = Vector2(-235, 86)
	panel.size = Vector2(470, 112)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(_app_root.call("_label", "GRUPO DEFINIDO", 14, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_label", "VOCÊ JOGA COM AS %s" % group_name, 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_label", "Esse grupo permanece até o fim da partida.", 13, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	panel.modulate = Color(1, 1, 1, 0)
	panel.position.y -= 18.0
	var tween := _app_root.create_tween()
	tween.tween_property(panel, "modulate", Color.WHITE, 0.2)
	tween.parallel().tween_property(panel, "position:y", 86.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(2.8)
	tween.tween_property(panel, "modulate", Color(1, 1, 1, 0), 0.35)
	tween.tween_callback(notice.queue_free)

func on_motion_changed(moving: bool) -> void:
	if moving:
		stop_aim_hold()
	sync_input_state(moving)

func sync_input_state(moving_override: Variant = null) -> void:
	var game := _app_root.get("game") as PoolSimulation
	var moving := game != null and game._shot_active if moving_override == null else bool(moving_override)
	var local_turn := game != null and game._is_local_turn()
	var input_locked := game == null or moving or game.controls_locked or game.paused or game.ball_in_hand or not local_turn
	update_pull_instruction(moving)
	for property_name: StringName in [&"spin_button", &"aim_left_button", &"aim_right_button"]:
		var button := _app_root.get(property_name) as Button
		if button != null and is_instance_valid(button):
			button.disabled = input_locked

func update_pull_instruction(moving: bool) -> void:
	var pull_label := _app_root.get("pull_label") as Label
	if pull_label == null or not is_instance_valid(pull_label):
		return
	var game := _app_root.get("game") as PoolSimulation
	if game != null and game._lag_active:
		if game._lag_result_visible:
			pull_label.text = "RESULTADO DA DISPUTA • A PARTIDA COMEÇA EM INSTANTES"
			pull_label.modulate = COLOR_GOLD
		elif moving:
			pull_label.text = "BOLA DA DISPUTA EM MOVIMENTO…"
			pull_label.modulate = COLOR_MUTED
		elif game._lag_player == 1:
			pull_label.text = "VEZ DO RIVAL • COMPARE AS POSIÇÕES FINAIS"
			pull_label.modulate = COLOR_GOLD
		else:
			pull_label.text = "AJUSTE A FORÇA • TOQUE A TABELA DIREITA E VOLTE"
			pull_label.modulate = COLOR_TEXT
		return
	if game != null and game.ball_in_hand and game._is_local_turn():
		pull_label.text = "BOLA NA MÃO • ARRASTE A BRANCA E SOLTE"
		pull_label.modulate = COLOR_CYAN
		return
	var waiting := game == null or game.controls_locked or game.paused or not game._is_local_turn()
	pull_label.text = "BOLAS EM MOVIMENTO…" if moving else ("AGUARDE A VEZ DO RIVAL…" if waiting else "PUXE O TACO E SOLTE PARA TACAR")
	pull_label.modulate = COLOR_MUTED if moving or waiting else COLOR_TEXT

func on_ball_in_hand_changed(active: bool) -> void:
	if active:
		stop_aim_hold()
	sync_input_state()
	Callable(self, "sync_input_state").call_deferred()

func on_pull_changed(value: float) -> void:
	var pull_label := _app_root.get("pull_label") as Label
	if pull_label != null and value > 0.01:
		pull_label.text = "FORÇA  %d%%  •  SOLTE PARA TACAR" % roundi(value * 100.0)

func on_mode_stats_changed(summary: String) -> void:
	var mode_stats_label := _valid_app_node(&"mode_stats_label") as Label
	if mode_stats_label != null and mode_stats_label.text != summary:
		mode_stats_label.text = summary

func on_point_race_changed(
	scores: Array[int],
	current_player: int,
	scoring_player: int,
	shot_gain: int,
	shot_balls: Array[int],
	message: String,
) -> void:
	var mode_61_hud := _valid_app_node(&"mode_61_hud") as Mode61HUD
	if mode_61_hud != null:
		var game := _valid_app_node(&"game") as PoolSimulation
		var localized := _localized_point_race_state(game, scores, current_player, scoring_player)
		mode_61_hud.update_scores(localized.scores, int(localized.current_player), int(localized.scoring_player), shot_gain, shot_balls, message, true)

func _valid_app_node(property_name: StringName) -> Node:
	var value: Variant = _app_root.get(property_name)
	if value == null or not is_instance_valid(value):
		return null
	return value as Node

func _localized_point_race_state(game: PoolSimulation, scores: Array[int], current_player: int, scoring_player: int) -> Dictionary:
	if game == null or not game.lan_mode or game.local_player == 0:
		return {"scores":scores.duplicate(), "current_player":current_player, "scoring_player":scoring_player}
	var local_scores: Array[int] = [scores[1] if scores.size() > 1 else 0, scores[0] if not scores.is_empty() else 0]
	return {
		"scores":local_scores,
		"current_player":1 - current_player,
		"scoring_player":-1 if scoring_player < 0 else 1 - scoring_player,
	}

func adjust_player_aim(direction: int) -> void:
	var game := _app_root.get("game") as PoolSimulation
	if game != null:
		game.adjust_aim(game.player_aim_step() * float(direction))

func start_aim_hold(direction: int) -> void:
	var aim_hold_timer := _app_root.get("aim_hold_timer") as Timer
	if aim_hold_timer == null or not is_instance_valid(aim_hold_timer):
		return
	_app_root.set("aim_hold_direction", signi(direction))
	_app_root.set("aim_hold_ticks", 0)
	aim_hold_timer.start(0.28)

func stop_aim_hold() -> void:
	_app_root.set("aim_hold_direction", 0)
	_app_root.set("aim_hold_ticks", 0)
	var aim_hold_timer := _app_root.get("aim_hold_timer") as Timer
	if aim_hold_timer != null and is_instance_valid(aim_hold_timer):
		aim_hold_timer.stop()

func on_aim_hold_timeout() -> void:
	var direction := int(_app_root.get("aim_hold_direction"))
	var game := _app_root.get("game") as PoolSimulation
	if direction == 0 or game == null or not is_instance_valid(game):
		stop_aim_hold()
		return
	if game.controls_locked or game.paused or game.ball_in_hand:
		stop_aim_hold()
		return
	var ticks := int(_app_root.get("aim_hold_ticks")) + 1
	_app_root.set("aim_hold_ticks", ticks)
	var acceleration := lerpf(1.15, 3.2, clampf(float(ticks) / 28.0, 0.0, 1.0))
	game.adjust_aim(game.player_aim_step() * float(direction) * acceleration)
	var aim_hold_timer := _app_root.get("aim_hold_timer") as Timer
	if aim_hold_timer != null:
		aim_hold_timer.start(lerpf(0.050, 0.030, clampf(float(ticks) / 28.0, 0.0, 1.0)))

func sync_match_play_area(force: bool = false) -> void:
	var screen: StringName = _app_root.get("screen")
	var game := _app_root.get("game") as PoolSimulation
	var match_table_slot := _app_root.get("match_table_slot") as Control
	if screen != &"match" or game == null or match_table_slot == null or not is_instance_valid(match_table_slot):
		return
	var area := match_table_slot.get_global_rect()
	# A canaleta agora possui a própria faixa abaixo do slot. Toda a altura deste
	# retângulo pode voltar para a mesa, preservando a escala em Android 20:9.
	var previous_area: Rect2 = _app_root.get("match_play_area")
	if area.size.x > 1.0 and area.size.y > 1.0 and (force or not previous_area.is_equal_approx(area)):
		_app_root.set("match_play_area", area)
		game.set_play_area(area)
	var ball_drawer := _app_root.get("ball_drawer") as PocketedBallDrawer
	if ball_drawer != null and is_instance_valid(ball_drawer):
		ball_drawer.configure_pocket_screen_positions(game.get_pocket_screen_positions())
		game.set_ball_return_geometry(ball_drawer.get_global_rect())
	var match_power_slot := _app_root.get("match_power_slot") as Control
	if match_power_slot != null and is_instance_valid(match_power_slot):
		var power_area := match_power_slot.get_global_rect()
		if power_area.size.x > 1.0 and power_area.size.y > 1.0:
			game.set_power_control_area(power_area)

func show_controls_tutorial() -> void:
	var game := _app_root.get("game") as PoolSimulation
	var modal := _app_root.get("modal") as Control
	if modal != null or game == null:
		return
	game.paused = true
	var tutorial := _app_root.call("_modal_panel", Vector2(640, 430)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	tutorial.add_child(box)
	box.add_child(_app_root.call("_label", "CONTROLE DIRETO DO TACO", 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_label", "MOUSE NO PC  •  TOUCH NO CELULAR", 13, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var steps := [
		["01", "MIRAR", "Arraste em qualquer área livre da mesa para girar a linha de mira."],
		["02", "CARREGAR", "Clique ou toque no taco atrás da bola branca e puxe para trás."],
		["03", "TACAR", "Solte o mouse ou o dedo. A distância puxada define a força."],
	]
	for step_data: Array in steps:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		box.add_child(row)
		row.add_child(_app_root.call("_label", String(step_data[0]), 23, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var step_copy := _app_root.call(
			"_label",
			"%s\n%s" % [String(step_data[1]), String(step_data[2])],
			14,
			COLOR_TEXT,
		) as Label
		step_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		step_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(step_copy)
	box.add_child(_app_root.call(
		"_button",
		"ENTENDI • COMEÇAR",
		Callable(self, "_finish_controls_tutorial"),
		true,
	))

func _finish_controls_tutorial() -> void:
	SaveService.data.tutorial_complete = true
	SaveService.save_now()
	_app_root.call("_close_modal")
	var game := _app_root.get("game") as PoolSimulation
	if game != null:
		game.paused = false

func show_mode_61_tutorial() -> void:
	var game := _app_root.get("game") as PoolSimulation
	var modal := _app_root.get("modal") as Control
	if modal != null or game == null:
		return
	game.paused = true
	var tutorial := _app_root.call("_modal_panel", Vector2(520, 360)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	tutorial.add_child(box)
	box.add_child(_app_root.call("_label", "MODO 61", 32, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call(
		"_label",
		"Cada bola vale seu número.\n\nEncaçape bolas para somar pontos.\n\nPrimeiro a chegar a 61 vence.",
		18,
		COLOR_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER,
	))
	box.add_child(_app_root.call(
		"_button",
		"ENTENDI",
		Callable(self, "_finish_mode_61_tutorial"),
		true,
	))

func _finish_mode_61_tutorial() -> void:
	SaveService.data.mode_61_tutorial_complete = true
	SaveService.save_now()
	_app_root.call("_close_modal")
	var game := _app_root.get("game") as PoolSimulation
	if game != null:
		game.paused = false

func show_spin_selector() -> void:
	var game := _app_root.get("game") as PoolSimulation
	var modal := _app_root.get("modal") as Control
	if modal != null or game == null or game.controls_locked or game.paused or game.ball_in_hand:
		return
	var dialog := _app_root.call("_modal_panel", Vector2(520, 420)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_app_root.call("_label", "ONDE O TACO ATINGE A BRANCA?", 24, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_label", "Arraste o ponto: alto = topspin • baixo = backspin", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var spin_pad := SpinPad.new()
	spin_pad.set_value(game.selected_spin)
	spin_pad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(spin_pad)
	var actions := HBoxContainer.new()
	box.add_child(actions)
	actions.add_child(_app_root.call(
		"_button",
		_app_root.tr(&"center"),
		func() -> void: spin_pad.set_value(Vector2.ZERO),
	))
	actions.add_child(_app_root.call(
		"_button",
		_app_root.tr(&"confirm"),
		func() -> void:
			game.set_spin(spin_pad.value)
			_app_root.call("_close_modal"),
		true,
	))

func show_pause() -> void:
	if CareerManager.commit_in_progress:
		return
	var screen: StringName = _app_root.get("screen")
	var modal := _app_root.get("modal") as Control
	var game := _app_root.get("game") as PoolSimulation
	if screen != &"match" or modal != null or game == null:
		return
	var career_match_active := bool(_app_root.get("career_match_active"))
	var challenge_training_active := bool(_app_root.get("challenge_training_active"))
	var challenge_match_active := bool(_app_root.get("challenge_match_active"))
	game.cancel_pointer_control()
	game.paused = not game.lan_mode
	var dialog := _app_root.call("_modal_panel", Vector2(420, 390)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_app_root.call("_label", _app_root.tr(&"paused"), 32, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_button", _app_root.tr(&"resume"), Callable(_app_root, "_resume_match"), true))
	if career_match_active:
		box.add_child(_app_root.call("_button", "ABANDONAR PARTIDA", Callable(_app_root, "_leave_career_match"), false))
	elif challenge_training_active:
		box.add_child(_app_root.call("_button", "OBJETIVO E DICA", Callable(_app_root, "_show_challenge_hint")))
		box.add_child(_app_root.call(
			"_button",
			"REPETIR TREINO",
			func() -> void: _app_root.call("_start_challenge_training", _app_root.get("challenge_training_config")),
		))
		box.add_child(_app_root.call(
			"_button",
			"VOLTAR AO MAPA",
			func() -> void:
				_app_root.call("_close_modal")
				_app_root.call("show_challenge_map"),
		))
	elif challenge_match_active:
		box.add_child(_app_root.call("_button", "OBJETIVO E DICA", Callable(_app_root, "_show_challenge_hint")))
		box.add_child(_app_root.call("_button", "ABANDONAR RUN", Callable(_app_root, "_abandon_challenge_run"), false))
	elif not game.lan_mode:
		box.add_child(_app_root.call("_button", _app_root.tr(&"restart"), Callable(_app_root, "_restart_match")))
		box.add_child(_app_root.call(
			"_button",
			_app_root.tr(&"settings"),
			func() -> void:
				_app_root.call("_close_modal")
				_app_root.call("show_settings"),
		))
	if not career_match_active and not challenge_match_active:
		box.add_child(_app_root.call("_button", _app_root.tr(&"main_menu"), Callable(_app_root, "_return_to_menu")))

static func _shared_portrait_shader() -> Shader:
	if _portrait_shader == null:
		_portrait_shader = Shader.new()
		_portrait_shader.code = PORTRAIT_SHADER_CODE
	return _portrait_shader
