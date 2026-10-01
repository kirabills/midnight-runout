class_name AppShell
extends RefCounted
## Apresentação das rotas globais que não pertencem a um modo específico.

const HOME_SCREEN := preload("res://ui/premium/home_screen.tscn")
const COMPETITION_SCREEN := preload("res://ui/premium/competition_screen.tscn")
const PROFILE_SCREEN := preload("res://ui/premium/profile_screen.tscn")
const TROPHY_ROOM_SCREEN := preload("res://ui/screens/trophy_room_screen.tscn")
const PROFILE_EDITOR_SCREEN := preload("res://ui/screens/profile_editor_screen.tscn")
const MISSION_SCREEN := preload("res://ui/mission_screen.tscn")
const EVENTS_SCREEN := preload("res://ui/events/events_screen.tscn")
const PREMIUM_SHELL := preload("res://ui/premium/premium_shell.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")

const GAME_TITLE := "MIDNIGHT RUNOUT"
const COLOR_CYAN := Color("#19dc7b")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")

var _app_root: Control
var _mission_completed_titles: Array[String] = []

func _init(app_root: Control) -> void:
	_app_root = app_root

func show_splash() -> void:
	_app_root.set("screen", &"splash")
	_app_root.call("_clear_screen")
	var safe_root := _app_root.get("safe_root") as Control
	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center.position = Vector2(-240, -245)
	center.size = Vector2(480, 490)
	center.add_theme_constant_override("separation", 10)
	safe_root.add_child(center)
	var icon := TextureRect.new()
	icon.texture = _app_root.get("ICON") as Texture2D
	icon.custom_minimum_size = Vector2(300, 300)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	center.add_child(icon)
	center.add_child(_label(GAME_TITLE, 40, COLOR_TEXT))
	center.add_child(_label(_app_root.tr(&"tagline"), 18, COLOR_CYAN))

func show_main_menu() -> void:
	_app_root.set("screen", &"menu")
	_app_root.set("tournament_match_active", false)
	_app_root.set("challenge_match_active", false)
	_app_root.set("challenge_training_active", false)
	_app_root.set("_selected_difficulty_active", false)
	_app_root.call("_clear_screen")
	var current_cue := GameContent.cue(String(SaveService.data.selected_cue))
	var current_region := GameContent.region(String(SaveService.data.selected_region))
	if not bool(_app_root.call("_is_story_region_unlocked", current_region)):
		current_region = GameContent.furthest_unlocked_region(SaveService.data.defeated_npcs)
		SaveService.data.selected_region = String(current_region.id)
	var region_npcs: Array = GameContent.npcs_for_region(String(current_region.id))
	_app_root.set("current_cue", current_cue)
	_app_root.set("current_region", current_region)
	_app_root.set("current_npc", region_npcs[0])
	var safe_root := _app_root.get("safe_root") as Control
	var home := HOME_SCREEN.instantiate() as VBoxContainer
	safe_root.add_child(home)
	home.build(_app_root)

func show_play_mode_selection() -> void:
	if _app_root.get("modal") != null:
		return
	var dialog := _app_root.call("_modal_panel", Vector2(900, 590)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	dialog.add_child(box)
	box.add_child(_label("ESCOLHA COMO JOGAR", 30, COLOR_GOLD))
	box.add_child(_label("Somente modos disponíveis no jogo", 13, COLOR_MUTED))
	var grid := GridContainer.new()
	grid.name = "PlayModeSelectionGrid"
	grid.columns = 3 if _app_root.get_viewport_rect().size.x >= 900.0 else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	box.add_child(grid)
	var actions: Array = [
		["HISTÓRIA PRINCIPAL\nA Última Tacada", func() -> void: _close_and_call("show_story_entry"), false],
		["PARTIDA RÁPIDA\nDuelo contra IA", func() -> void: _close_and_call("show_quick_match_setup"), true],
		["1x1 ONLINE\nMatchmaking e salas", func() -> void: _close_and_call("show_lan_lobby"), false],
		["MODOS ESPECIAIS\nOito regras competitivas", func() -> void: _close_and_call("show_modes"), false],
		["TORNEIOS\nGrupos, mata-mata e final", func() -> void: _close_and_call("show_tournament"), false],
		["LIGAS\nTemporada individual", func() -> void:
			_app_root.call("_close_modal")
			_app_root.call("show_competition_hub", &"leagues"), false],
		["TREINO LIVRE\nMira, força, efeito e controle", func() -> void:
			_app_root.call("_close_modal")
			_app_root.call("_start_region_match", _app_root.get("current_region"), true), false],
	]
	for action_data: Array in actions:
		var action: Callable = action_data[1]
		var action_button := _button(String(action_data[0]), action, bool(action_data[2]))
		action_button.custom_minimum_size.y = 105
		action_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(action_button)
	box.add_child(_button("FECHAR", Callable(_app_root, "_close_modal")))

func show_competition_hub(section: StringName = &"leagues") -> void:
	_app_root.set("screen", &"competition_hub")
	_app_root.call("_clear_screen")
	var safe_root := _app_root.get("safe_root") as Control
	var competition := COMPETITION_SCREEN.instantiate() as VBoxContainer
	safe_root.add_child(competition)
	competition.build(_app_root, section)

func show_rewards_hub() -> void:
	_app_root.set("screen", &"rewards_hub")
	_app_root.call("_clear_screen")
	var root := _app_root.call("_career_screen_root", "RECOMPENSAS", Callable(_app_root, "show_main_menu"), false) as VBoxContainer
	root.add_child(_label("Objetivos e bônus que aguardam resgate.", 15, COLOR_MUTED))
	_add_hub_actions(root, [
		["EVENTOS TEMPORÁRIOS\nDesafios, moedas e recompensas exclusivas", Callable(_app_root, "show_events"), true],
		["MISSÕES E CONQUISTAS\nObjetivos ativos e recompensas", Callable(_app_root, "show_missions"), true],
		["ROLETA PREMIADA\nAnúncios e prêmios diários", Callable(_app_root, "show_roulette"), true],
	])

func show_events() -> void:
	_app_root.set("screen", &"events")
	_app_root.call("_clear_screen")
	var root := _app_root.call("_career_screen_root", "EVENTOS", Callable(_app_root, "show_main_menu"), false) as VBoxContainer
	var events_screen := EVENTS_SCREEN.instantiate() as VBoxContainer
	root.add_child(events_screen)
	events_screen.call("setup")

func show_progression() -> void:
	_app_root.set("screen", &"progression")
	_app_root.call("_clear_screen")
	var safe_root := _app_root.get("safe_root") as Control
	var profile := PROFILE_SCREEN.instantiate() as VBoxContainer
	safe_root.add_child(profile)
	profile.build(_app_root)

func show_trophy_room() -> void:
	_app_root.set("screen", &"trophy_room")
	_app_root.call("_clear_screen")
	var root := _app_root.call("_career_screen_root", "SALA DE MEDALHAS E TROFÉUS", Callable(_app_root, "show_progression"), false) as VBoxContainer
	var room := TROPHY_ROOM_SCREEN.instantiate() as VBoxContainer
	root.add_child(room)
	room.build(_app_root)

func show_profile_editor() -> void:
	_app_root.set("screen", &"profile_editor")
	_app_root.call("_clear_screen")
	var root := _app_root.call("_career_screen_root", "EDITAR PERFIL", Callable(_app_root, "show_progression"), false) as VBoxContainer
	var editor := PROFILE_EDITOR_SCREEN.instantiate() as ProfileEditorScreen
	_app_root.set("profile_editor_screen", editor)
	root.add_child(editor)
	editor.build(_app_root)

func select_profile_avatar(avatar_index: int) -> void:
	var editor := _app_root.get("profile_editor_screen") as ProfileEditorScreen
	if editor != null and is_instance_valid(editor):
		editor.select_avatar(avatar_index)

func save_player_profile() -> void:
	var editor := _app_root.get("profile_editor_screen") as ProfileEditorScreen
	if editor != null and is_instance_valid(editor):
		editor.save_profile()

func show_quick_match_setup() -> void:
	_app_root.set("screen", &"quick_match_setup")
	_app_root.call("_clear_screen")
	var compact_layout := bool(_app_root.call("_is_compact_layout"))
	var root_box := _app_root.call("_career_screen_root", "PARTIDA RÁPIDA", Callable(_app_root, "show_main_menu")) as VBoxContainer
	root_box.add_child(_label("Defina o nível do rival para este duelo. A dificuldade altera decisões e execução, nunca as regras ou a física.", 14, COLOR_MUTED))
	root_box.add_child(_app_root.call("_difficulty_selector_panel", "NÍVEL DO RIVAL", "Escolha o desafio antes de entrar na mesa."))
	var duel_panel := _app_root.call("_panel") as PanelContainer
	if compact_layout:
		duel_panel.custom_minimum_size.y = 90
	else:
		duel_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(duel_panel)
	var duel_box := VBoxContainer.new()
	duel_box.alignment = BoxContainer.ALIGNMENT_CENTER
	duel_box.add_theme_constant_override("separation", 10)
	duel_panel.add_child(duel_box)
	var current_npc: Dictionary = _app_root.get("current_npc")
	var current_region: Dictionary = _app_root.get("current_region")
	duel_box.add_child(_label("%s  ×  %s" % [_app_root.tr(&"player_you").to_upper(), String(current_npc.name).to_upper()], 24, COLOR_GOLD))
	duel_box.add_child(_label("%s  •  %s" % [String(current_region.room), String(current_region.name)], 15, COLOR_CYAN))
	duel_box.add_child(_label("Bola 8 • partida sem taxa • recompensa baseada no resultado", 13, COLOR_MUTED))
	root_box.add_child(_button("ENTRAR NA MESA  →", Callable(self, "start_quick_match"), true))

func start_quick_match() -> void:
	_app_root.set("_selected_difficulty_active", true)
	_app_root.call("_start_region_match", _app_root.get("current_region"), false)

func show_credits() -> void:
	var dialog := _app_root.call("_modal_panel", Vector2(560, 390)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_label(_app_root.tr(&"credits"), 30, COLOR_TEXT))
	var body := _label(_app_root.tr(&"credits_body"), 18, COLOR_MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	box.add_child(_button(_app_root.tr(&"close"), _dismiss_global_dialog, true))

func show_quit_confirmation() -> void:
	var dialog := _app_root.call("_modal_panel", Vector2(450, 260)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	dialog.add_child(box)
	box.add_child(_label(_app_root.tr(&"quit_confirm"), 24, COLOR_TEXT))
	var actions := HBoxContainer.new()
	box.add_child(actions)
	actions.add_child(_button(_app_root.tr(&"cancel"), _dismiss_global_dialog))
	actions.add_child(_button(_app_root.tr(&"quit"), func() -> void:
		SaveService.save_now()
		_app_root.get_tree().quit(), true))

func _dismiss_global_dialog() -> void:
	if _app_root.get("screen") == &"match" and _app_root.get("game") != null:
		_app_root.call("_resume_match")
	else:
		_app_root.call("_close_modal")

func show_missions() -> void:
	_app_root.set("screen", &"missions")
	_app_root.call("_clear_screen")
	var safe_root := _app_root.get("safe_root") as Control
	var missions_shell := VBoxContainer.new()
	missions_shell.name = "PremiumMissionsScreen"
	missions_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	missions_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	missions_shell.alignment = BoxContainer.ALIGNMENT_BEGIN
	missions_shell.add_theme_constant_override("separation", 7)
	safe_root.add_child(missions_shell)
	missions_shell.add_child(PREMIUM_SHELL.header(_app_root, bool(_app_root.call("_is_compact_layout"))))
	var missions_scroll: ScrollContainer = TOUCH_SCROLL.new()
	missions_scroll.name = "MissionsScroll"
	missions_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	missions_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	missions_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	missions_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	missions_scroll.follow_focus = true
	missions_shell.add_child(missions_scroll)
	var mission_screen := MISSION_SCREEN.instantiate() as VBoxContainer
	missions_scroll.add_child(mission_screen)
	mission_screen.setup(_app_root)
	missions_shell.add_child(PREMIUM_SHELL.bottom_navigation(_app_root, &"missions"))

func on_mission_completed(title: String, achievement: bool) -> void:
	_queue_notice(("Conquista: " if achievement else "Missão: ") + title)

func on_event_started(event_id: String) -> void:
	var definition := EventManager.get_event(event_id)
	if definition != null:
		_queue_notice("Evento disponível: %s" % definition.name)

func on_event_reward_available(event_id: String, _reward_id: String) -> void:
	var definition := EventManager.get_event(event_id)
	if definition != null:
		_queue_notice("Recompensa disponível: %s" % definition.name)

func _queue_notice(message: String) -> void:
	if not bool(SaveService.data.settings.get("notifications_enabled", true)):
		return
	if _mission_completed_titles.has(message):
		return
	_mission_completed_titles.append(message)
	if _mission_completed_titles.size() == 1:
		_show_mission_notice.call_deferred()

func _show_mission_notice() -> void:
	if not bool(SaveService.data.settings.get("notifications_enabled", true)):
		_mission_completed_titles.clear()
		return
	if _mission_completed_titles.is_empty():
		return
	var notice := _app_root.call("_panel") as PanelContainer
	notice.add_to_group("game_notifications")
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.z_index = 110
	_app_root.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice.position = Vector2(maxf(16.0, (_app_root.size.x - 520.0) * 0.5), 16.0)
	notice.size.x = minf(520.0, _app_root.size.x - 32.0)
	var message := _mission_completed_titles[0] if _mission_completed_titles.size() == 1 else "%d objetivos concluídos!" % _mission_completed_titles.size()
	var text_label := _app_root.call("_label", message + "\nConfira missões e eventos para resgatar suas recompensas", 20, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER) as Label
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.add_child(text_label)
	_mission_completed_titles.clear()
	_app_root.get_tree().create_timer(4.0).timeout.connect(notice.queue_free)

func _add_hub_actions(parent: VBoxContainer, actions: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 2 if _app_root.get_viewport_rect().size.x < 1000.0 or actions.size() == 4 else mini(3, actions.size())
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	parent.add_child(grid)
	for action_data: Array in actions:
		var action: Callable = action_data[1]
		var button := _button(String(action_data[0]), action, bool(action_data[2]))
		button.custom_minimum_size.y = 120
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(button)

func _close_and_call(method: StringName) -> void:
	_app_root.call("_close_modal")
	_app_root.call(method)

func _label(text_value: String, font_size: int, color: Color) -> Label:
	return _app_root.call("_label", text_value, font_size, color, HORIZONTAL_ALIGNMENT_CENTER) as Label

func _button(text_value: String, action: Callable, primary: bool = false) -> Button:
	return _app_root.call("_button", text_value, action, primary) as Button
