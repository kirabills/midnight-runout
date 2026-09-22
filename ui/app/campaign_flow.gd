class_name CampaignFlow
extends RefCounted
## Ciclo de entrada e continuidade da campanha narrativa.

const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const STORY_STATE := preload("res://data/story_state.gd")
const APP_ICON_LIBRARY := preload("res://ui/core/app_icon_library.gd")
const COLOR_PANEL_LIGHT := Color("#102a2a")
const COLOR_CYAN := Color("#19dc7b")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")
const NPC_RESOURCE_PATHS: Array[String] = [
	"res://assets/characters/npc_atlas_a.png",
	"res://assets/characters/npc_atlas_b.png",
	"res://assets/characters/npc_atlas_c.png",
	"res://assets/characters/npc_atlas_d.png",
]

var _app_root: Control
var _dialogue_region: Dictionary = {}
var _dialogue_npc: Dictionary = {}
var _dialogue_lines: Array = []
var _dialogue_index: int = 0
var _dialogue_speaker_label: Label
var _dialogue_body_label: Label
var _dialogue_progress_label: Label
var _dialogue_next_button: Button
var _dialogue_portrait: TextureRect
var _dialogue_tween: Tween

func _init(app_root: Control) -> void:
	_app_root = app_root

func start_region_match(region_data: Dictionary, practice: bool) -> void:
	if not bool(_app_root.call("_is_story_region_unlocked", region_data)):
		return
	var entry := 0 if practice else int(region_data.entry)
	if entry > 0 and not SaveService.spend_coins(entry):
		_app_root.call("show_not_enough_coins")
		return
	_app_root.set("current_region", region_data)
	var npc: Dictionary = (
		GameContent.npcs_for_region(String(region_data.id))[0]
		if practice
		else _app_root.call("_pick_random_npc", region_data)
	)
	_app_root.set("current_npc", npc)
	SaveService.data.selected_region = String(region_data.id)
	SaveService.save_now()
	_app_root.set("story_match_active", false)
	_app_root.set("current_mode", &"practice" if practice else &"quick_match")
	_app_root.set("_selected_difficulty_active", not practice)
	_app_root.call("show_match")

func start_npc_match(region_data: Dictionary, npc_data: Dictionary) -> void:
	if not bool(_app_root.call("_is_story_region_unlocked", region_data)):
		return
	var editor_unlock: bool = _app_root.get("_editor_story_unlock_all")
	if not editor_unlock and not GameContent.is_npc_unlocked(npc_data, SaveService.data.defeated_npcs):
		return
	if not editor_unlock and int(region_data.entry) > 0 and not SaveService.spend_coins(int(region_data.entry)):
		_app_root.call("show_not_enough_coins")
		return
	var selected_npc := npc_data.duplicate(true)
	var story_mode := StoryContent.random_story_mode()
	selected_npc.match_mode = story_mode
	selected_npc.mode_label = StoryContent.mode_label(story_mode)
	_app_root.set("current_region", region_data)
	_app_root.set("current_npc", selected_npc)
	_app_root.set("story_match_active", true)
	_app_root.set("current_mode", story_mode)
	_app_root.set("_selected_difficulty_active", false)
	if not editor_unlock:
		SaveService.data.selected_region = String(region_data.id)
		SaveService.save_now()
	_app_root.call("show_match")

func continue_after_match() -> void:
	_app_root.call("_close_modal")
	if not String(SaveService.story_state().get("ending", "")).is_empty():
		_app_root.call("show_story_ending")
		return
	var current_region: Dictionary = _app_root.get("current_region")
	if GameContent.is_region_completed(current_region, SaveService.data.defeated_npcs):
		var following_region := GameContent.next_region(current_region)
		if not following_region.is_empty():
			_app_root.set("current_region", following_region)
			SaveService.data.selected_region = String(following_region.id)
			SaveService.save_now()
			_app_root.call("show_region_story", following_region)
			return
	_app_root.call("show_region_story", current_region)

func start_new() -> void:
	if not SaveService.reset_story_campaign():
		return
	_app_root.call("_close_modal")
	var first_region: Dictionary = GameContent.REGIONS[0]
	_app_root.set("current_region", first_region)
	_app_root.set("current_npc", GameContent.npcs_for_region(String(first_region.id))[0])
	_app_root.call("show_regions")
func show_story_entry() -> void:
	_app_root.set("screen", &"story_entry")
	_clear_screen()
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 14)
	(_app_root.get("safe_root") as Control).add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var back := _button("‹  MENU", show_main_menu, false, 130)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back)
	var heading := _label("HISTÓRIA • A ÚLTIMA TACADA", 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	var introduction := _label("Continue a investigação atual ou carregue outro save. Moedas, tacos e ajustes continuam compartilhados; cada slot guarda sua própria história.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	introduction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(introduction)

	var summaries := SaveService.story_slot_summaries()
	var active_index := SaveService.active_story_slot_index()
	var active_summary: Dictionary = summaries[active_index]
	var active_region := GameContent.region(String(active_summary.region_id))
	var continue_text := "CONTINUAR HISTÓRIA  →\nSLOT %d • %s • %d/60 VITÓRIAS" % [active_index + 1, String(active_region.name).to_upper(), int(active_summary.defeated)]
	if not String(active_summary.ending).is_empty():
		continue_text = "REVER A ÚLTIMA TACADA  →\nSLOT %d • CAMPANHA CONCLUÍDA" % (active_index + 1)
	var continue_button := _button(continue_text, _continue_active_story_slot, true)
	continue_button.custom_minimum_size.y = 86
	root_box.add_child(continue_button)
	root_box.add_child(_label("CARREGAR SAVE", 22, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.call(&"set_scrollbars_hidden", false)
	root_box.add_child(scroll)
	var slots_grid := GridContainer.new()
	slots_grid.columns = _responsive_menu_columns()
	slots_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots_grid.add_theme_constant_override("h_separation", 14)
	slots_grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(slots_grid)
	for summary_value in summaries:
		var summary: Dictionary = summary_value
		var card := _panel()
		card.custom_minimum_size.y = 250
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slots_grid.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 10)
		card.add_child(box)
		box.add_child(_label("SLOT %d%s" % [int(summary.index) + 1, " • ATIVO" if bool(summary.active) else ""], 22, COLOR_CYAN if bool(summary.active) else COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		if bool(summary.occupied):
			var region_data := GameContent.region(String(summary.region_id))
			box.add_child(_label(String(region_data.name).to_upper(), 16, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(_label("%d/60 VITÓRIAS • CAPÍTULO %d/6" % [int(summary.defeated), maxi(1, int(summary.chapter))], 15, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			var ending_id := String(summary.ending)
			var state_text := "INVESTIGAÇÃO EM ANDAMENTO" if ending_id.is_empty() else "FINAL • %s" % String(STORY_STATE.ending_definition(ending_id).get("title", ending_id)).to_upper()
			box.add_child(_label(state_text, 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(_button("CONTINUAR ESTE SAVE" if bool(summary.active) else "CARREGAR SAVE", Callable(self, "_load_story_slot").bind(int(summary.index)), bool(summary.active)))
		else:
			box.add_child(_label("ESPAÇO VAZIO", 17, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(_label("Comece uma nova investigação sem apagar os outros slots.", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(_button("INICIAR NOVO SAVE", Callable(self, "_create_story_slot").bind(int(summary.index)), true))

func _continue_active_story_slot() -> void:
	if not String(SaveService.story_state().get("ending", "")).is_empty():
		show_story_ending()
		return
	show_regions()

func _load_story_slot(index: int) -> void:
	if SaveService.load_story_slot(index):
		var region_data := GameContent.region(String(SaveService.data.selected_region))
		_app_root.set("current_region", region_data)
		_app_root.set("current_npc", GameContent.npcs_for_region(String(region_data.id))[0])
		_continue_active_story_slot()

func _create_story_slot(index: int) -> void:
	if SaveService.create_story_slot(index):
		var region_data: Dictionary = GameContent.REGIONS[0]
		_app_root.set("current_region", region_data)
		_app_root.set("current_npc", GameContent.npcs_for_region(String(region_data.id))[0])
		show_regions()

func show_regions() -> void:
	await LoadingManager.preload_resources(NPC_RESOURCE_PATHS, &"story")
	_app_root.set("screen", &"regions")
	_clear_screen()
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 14)
	(_app_root.get("safe_root") as Control).add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var story_back := _button("‹  SAVES", show_story_entry, false, 130)
	story_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(story_back)
	var heading := _label("HISTÓRIA • A ÚLTIMA TACADA", 28, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	var story_state := SaveService.story_state()
	root_box.add_child(_label("INVESTIGAÇÃO  •  %d/60 PISTAS  •  CAPÍTULO %d/6" % [story_state.clues_found.size(), maxi(1, int(story_state.chapter))], 13, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.call(&"set_scrollbars_hidden", false)
	root_box.add_child(scroll)
	var cards := GridContainer.new()
	cards.columns = _responsive_menu_columns()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("h_separation", 14)
	cards.add_theme_constant_override("v_separation", 14)
	scroll.add_child(cards)
	for region_data in GameContent.REGIONS:
		var unlocked := _is_story_region_unlocked(region_data)
		var progress := GameContent.region_progress(region_data, SaveService.data.defeated_npcs)
		var card := _panel()
		card.custom_minimum_size.y = 520
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 7)
		card.add_child(box)
		box.add_child(_portrait(int(region_data.portrait), Vector2(225, 190)))
		box.add_child(_label(String(region_data.name).to_upper(), 20, Color(String(region_data.accent)), HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(region_data.room), 16, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label("10 RIVAIS • %d/10 VENCIDOS" % progress, 17, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(region_data.difficulty_label), 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var quote_text := String(region_data.story) if unlocked else "Complete o capítulo anterior para revelar este trecho da investigação."
		var quote := _label(quote_text, 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quote.custom_minimum_size.y = 125
		box.add_child(quote)
		if unlocked:
			var access_text := "SESSÃO DE TESTE • SEM SALVAR" if _editor_unlock_active() else "SEM TAXA DE ENTRADA • BÔNUS FINAL %d" % int(region_data.completion_bonus)
			box.add_child(_label(access_text, 14, COLOR_CYAN if _editor_unlock_active() else COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			box.add_child(_button("ENTRAR NO CAPÍTULO", Callable(self, "show_region_story").bind(region_data), true))
		else:
			var previous_region: Dictionary = GameContent.REGIONS[maxi(GameContent.region_index(region_data) - 1, 0)]
			box.add_child(_label("CONCLUA OS 10 RIVAIS DE %s" % String(previous_region.name).to_upper(), 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			var locked_button := _button("CAPÍTULO BLOQUEADO", func() -> void: return)
			locked_button.disabled = true
			box.add_child(locked_button)

func show_region_story(region_data: Dictionary) -> void:
	if not _is_story_region_unlocked(region_data):
		show_regions()
		return
	_app_root.set("screen", &"story")
	_app_root.set("current_region", region_data)
	if not _editor_unlock_active():
		SaveService.data.selected_region = String(region_data.id)
		SaveService.save_now()
	_clear_screen()
	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 12)
	(_app_root.get("safe_root") as Control).add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	top.add_child(_button("‹  REGIÕES", show_regions, false, 150))
	var heading := _label("%s • %s" % [String(region_data.name).to_upper(), String(region_data.story_title)], 26, Color(String(region_data.accent)), HORIZONTAL_ALIGNMENT_CENTER)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(_currency_chip())
	var story := _label(String(region_data.story), 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size.y = 80
	root_box.add_child(story)
	var progress_text := "SESSÃO ADMINISTRATIVA • TODOS OS RIVAIS DISPONÍVEIS • PROGRESSO NÃO SERÁ SALVO" if _editor_unlock_active() else "PROGRESSO DO DISTRITO  •  %d/10 RIVAIS VENCIDOS  •  VENÇA TODOS PARA AVANÇAR" % GameContent.region_progress(region_data, SaveService.data.defeated_npcs)
	root_box.add_child(_label(progress_text, 13, COLOR_CYAN if _editor_unlock_active() else COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.call(&"set_scrollbars_hidden", false)
	root_box.add_child(scroll)
	var roster := GridContainer.new()
	roster.columns = _responsive_menu_columns()
	roster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster.add_theme_constant_override("h_separation", 12)
	roster.add_theme_constant_override("v_separation", 12)
	scroll.add_child(roster)
	var region_npcs := GameContent.npcs_for_region(String(region_data.id))
	for npc_data in region_npcs:
		var previous_defeated: bool = _editor_unlock_active() or GameContent.is_npc_unlocked(npc_data, SaveService.data.defeated_npcs)
		var defeated: bool = SaveService.data.defeated_npcs.has(String(npc_data.id))
		var card := _panel()
		card.custom_minimum_size.y = 460
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		roster.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 7)
		card.add_child(box)
		box.add_child(_portrait(int(npc_data.portrait), Vector2(190, 165)))
		box.add_child(_label("RIVAL %d • MODALIDADE SORTEADA AO JOGAR" % int(npc_data.rank), 12, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(npc_data.match_context), 10, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(npc_data.name), 20, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(_label(String(npc_data.role).to_upper(), 11, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
		var dialogue := _label("“%s”" % String(npc_data.intro), 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dialogue.custom_minimum_size.y = 95
		box.add_child(dialogue)
		var displayed_reward := EconomyBalance.rematch_reward(int(npc_data.reward)) if defeated else int(npc_data.reward)
		box.add_child(_label("Prêmio %d moedas%s" % [displayed_reward, " • revanche" if defeated else ""], 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		if defeated:
			box.add_child(_button("REVANCHE", Callable(self, "_show_npc_dialogue").bind(region_data, npc_data), false))
		elif previous_defeated:
			box.add_child(_button("OUVIR E ENFRENTAR", Callable(self, "_show_npc_dialogue").bind(region_data, npc_data), true))
		else:
			var locked := _button("VENÇA O RIVAL ANTERIOR", func() -> void: return)
			locked.disabled = true
			box.add_child(locked)

func _show_npc_dialogue(region_data: Dictionary, npc_data: Dictionary) -> void:
	if _app_root.get("modal") != null:
		return
	_dialogue_region = region_data
	_dialogue_npc = npc_data
	_dialogue_lines = StoryContent.conversation_for(npc_data, SaveService.story_state())
	_dialogue_index = 0
	var dialog_panel := _modal_panel(Vector2(920, 500))
	var dialogue_scroll: ScrollContainer = TOUCH_SCROLL.new()
	dialogue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialogue_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	dialogue_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_scroll.call(&"set_scrollbars_hidden", false)
	dialog_panel.add_child(dialogue_scroll)
	var stack_dialogue := _app_root.get_viewport_rect().size.x < 720.0
	var layout: BoxContainer
	if stack_dialogue:
		layout = VBoxContainer.new()
	else:
		layout = HBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 26)
	dialogue_scroll.add_child(layout)
	var identity := VBoxContainer.new()
	identity.custom_minimum_size.x = 0 if stack_dialogue else 245
	identity.add_theme_constant_override("separation", 9)
	layout.add_child(identity)
	_dialogue_portrait = _portrait(int(npc_data.portrait), Vector2(170, 155) if stack_dialogue else Vector2(225, 280))
	identity.add_child(_dialogue_portrait)
	identity.add_child(_label(String(npc_data.name), 26, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	identity.add_child(_label(String(npc_data.role).to_upper(), 12, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	var dialogue_reward := EconomyBalance.rematch_reward(int(npc_data.reward)) if SaveService.data.defeated_npcs.has(String(npc_data.id)) else int(npc_data.reward)
	identity.add_child(_label("RIVAL %d • PRÊMIO %d" % [int(npc_data.rank), dialogue_reward], 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var conversation := VBoxContainer.new()
	conversation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conversation.add_theme_constant_override("separation", 14)
	layout.add_child(conversation)
	conversation.add_child(_label("CAPÍTULO  •  %s" % String(region_data.story_title), 14, Color(String(region_data.accent))))
	conversation.add_child(_label("CONVERSA PRÉ-PARTIDA  •  %s" % String(region_data.room).to_upper(), 24, COLOR_TEXT))
	var bubble := PanelContainer.new()
	bubble.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bubble_style := StyleBoxFlat.new()
	bubble_style.bg_color = Color(COLOR_PANEL_LIGHT, 0.84)
	bubble_style.border_color = Color(String(region_data.accent), 0.58)
	bubble_style.set_border_width_all(1)
	bubble_style.set_corner_radius_all(18)
	bubble_style.content_margin_left = 24
	bubble_style.content_margin_right = 24
	bubble_style.content_margin_top = 22
	bubble_style.content_margin_bottom = 22
	bubble.add_theme_stylebox_override("panel", bubble_style)
	conversation.add_child(bubble)
	var speech_box := VBoxContainer.new()
	speech_box.add_theme_constant_override("separation", 13)
	bubble.add_child(speech_box)
	_dialogue_speaker_label = _label("", 14, COLOR_GOLD)
	speech_box.add_child(_dialogue_speaker_label)
	_dialogue_body_label = _label("", 20, COLOR_TEXT)
	_dialogue_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	speech_box.add_child(_dialogue_body_label)
	_dialogue_progress_label = _label("", 16, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	speech_box.add_child(_dialogue_progress_label)
	var actions: Container
	if stack_dialogue:
		actions = VBoxContainer.new()
	else:
		actions = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	conversation.add_child(actions)
	actions.add_child(_button("AGORA NÃO", _close_modal, false))
	actions.add_child(_button("PULAR DIÁLOGO", _skip_npc_dialogue, false, 170))
	_dialogue_next_button = _button("CONTINUAR  ›", _advance_npc_dialogue, true, 220)
	actions.add_child(_dialogue_next_button)
	_render_npc_dialogue_page()

func _render_npc_dialogue_page() -> void:
	var line: Dictionary = _dialogue_lines[_dialogue_index]
	var is_player := String(line.speaker) == "VOCÊ"
	_dialogue_speaker_label.text = "VOCÊ" if is_player else String(_dialogue_npc.name).to_upper()
	_dialogue_speaker_label.modulate = COLOR_CYAN if is_player else COLOR_GOLD
	_dialogue_body_label.text = "“%s”" % String(line.text)
	_dialogue_body_label.visible_characters = 0
	_dialogue_portrait.modulate = Color(0.58, 0.66, 0.82, 0.72) if is_player else Color.WHITE
	var dots := ""
	for index in range(_dialogue_lines.size()):
		dots += "●  " if index == _dialogue_index else ("•  " if index < _dialogue_index else "○  ")
	_dialogue_progress_label.text = dots.strip_edges()
	var next_action_text := "ACEITAR DESAFIO" if _dialogue_index == _dialogue_lines.size() - 1 else "CONTINUAR  ›"
	_dialogue_next_button.text = APP_ICON_LIBRARY.clean_button_label(next_action_text)
	_dialogue_next_button.icon = APP_ICON_LIBRARY.texture(APP_ICON_LIBRARY.icon_id_for_text(next_action_text))
	if _dialogue_tween != null and _dialogue_tween.is_valid():
		_dialogue_tween.kill()
	_dialogue_tween = _app_root.create_tween()
	_dialogue_tween.tween_property(_dialogue_body_label, "visible_characters", _dialogue_body_label.text.length(), clampf(_dialogue_body_label.text.length() * 0.018, 0.45, 1.5))

func _advance_npc_dialogue() -> void:
	if _dialogue_body_label.visible_characters >= 0 and _dialogue_body_label.visible_characters < _dialogue_body_label.text.length():
		_dialogue_body_label.visible_characters = -1
		if _dialogue_tween != null and _dialogue_tween.is_valid():
			_dialogue_tween.kill()
		return
	_dialogue_index += 1
	if _dialogue_index >= _dialogue_lines.size():
		var region_data := _dialogue_region
		var npc_data := _dialogue_npc
		_finish_npc_dialogue(region_data, npc_data)
		return
	_render_npc_dialogue_page()

func _skip_npc_dialogue() -> void:
	var region_data := _dialogue_region
	var npc_data := _dialogue_npc
	_finish_npc_dialogue(region_data, npc_data)

func _finish_npc_dialogue(region_data: Dictionary, npc_data: Dictionary) -> void:
	_close_modal()
	var choice: Dictionary = npc_data.get("choice", {})
	var choice_already_made: bool = not STORY_STATE.choice_for(SaveService.story_state(), String(npc_data.id)).is_empty()
	if not _editor_unlock_active() and not choice.is_empty() and not choice_already_made:
		_show_story_choice(region_data, npc_data, choice)
		return
	start_npc_match(region_data, npc_data)

func _show_story_choice(region_data: Dictionary, npc_data: Dictionary, choice: Dictionary) -> void:
	var viewport_size := _app_root.get_viewport_rect().size
	var choice_size := Vector2(
		minf(760.0, maxf(320.0, viewport_size.x - 40.0)),
		minf(540.0, maxf(300.0, viewport_size.y - 32.0))
	)
	var choice_panel := _modal_panel(choice_size)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	choice_panel.add_child(box)
	box.add_child(_label("ESCOLHA", 14, Color(String(region_data.accent)), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label(String(choice.get("prompt", "O que você decide?")), 25, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var warning := _label("A consequência pode aparecer muito depois. Nenhuma opção é marcada como certa ou errada.", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(warning)
	var options_scroll: ScrollContainer = TOUCH_SCROLL.new()
	options_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	options_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	options_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(options_scroll)
	var options_box := GridContainer.new()
	options_box.columns = 2 if _responsive_menu_columns() == 2 else 3
	options_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_theme_constant_override("h_separation", 9)
	options_box.add_theme_constant_override("v_separation", 9)
	options_scroll.add_child(options_box)
	for option_value in choice.get("options", []):
		var option: Dictionary = option_value
		var option_button := _button(String(option.get("text", "Decidir")), Callable(self, "_select_story_choice").bind(region_data, npc_data, option), false)
		option_button.custom_minimum_size.y = 58
		option_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		options_box.add_child(option_button)
	box.add_child(_button("VOLTAR À CONVERSA", func() -> void: _close_modal(); _show_npc_dialogue(region_data, npc_data), false))

func _select_story_choice(region_data: Dictionary, npc_data: Dictionary, option: Dictionary) -> void:
	if not SaveService.apply_story_choice(String(npc_data.id), option):
		return
	_close_modal()
	start_npc_match(region_data, npc_data)

func cancel_dialogue() -> void:
	if _dialogue_tween != null and _dialogue_tween.is_valid():
		_dialogue_tween.kill()
	_dialogue_tween = null

func show_main_menu() -> void:
	_app_root.call("show_main_menu")

func show_story_ending() -> void:
	_app_root.set("screen", &"story_ending")
	_app_root.set("story_match_active", false)
	_clear_screen()
	var story_state := SaveService.story_state()
	var ending_id := String(story_state.get("ending", "champion"))
	if ending_id.is_empty():
		show_regions()
		return
	var ending: Dictionary = STORY_STATE.ending_definition(ending_id)
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(_app_root.get("safe_root") as Control).add_child(scroll)
	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 16)
	scroll.add_child(outer)
	outer.add_child(_label("A ÚLTIMA TACADA", 16, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	outer.add_child(_label(String(ending.title), 40, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var reunion := _panel()
	reunion.custom_minimum_size.y = 245
	outer.add_child(reunion)
	var reunion_box := VBoxContainer.new()
	reunion_box.add_theme_constant_override("separation", 12)
	reunion.add_child(reunion_box)
	reunion_box.add_child(_label("REENCONTRO", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	reunion_box.add_child(_label("MIGUEL:  “Você cresceu.”", 20, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	reunion_box.add_child(_label("VOCÊ:  “Você sabia que eu estava procurando?”", 18, COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	reunion_box.add_child(_label("MIGUEL:  “Sabia que um dia você viria. Não sabia o que faria quando me encontrasse.”", 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var ending_body := _label(String(ending.body), 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	ending_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ending_body.custom_minimum_size.y = 105
	outer.add_child(ending_body)
	outer.add_child(_label("PISTAS %d/60  •  FINAIS DESCOBERTOS %d" % [story_state.clues_found.size(), story_state.endings_seen.size()], 14, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	outer.add_child(actions)
	actions.add_child(_button("REVER DISTRITOS", show_regions, false, 190))
	actions.add_child(_button("NOVA INVESTIGAÇÃO", confirm_new_story_campaign, true, 220))
	actions.add_child(_button("MENU PRINCIPAL", show_main_menu, false, 190))

func confirm_new_story_campaign() -> void:
	var dialog := _modal_panel(Vector2(600, 300))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	dialog.add_child(box)
	box.add_child(_label("NOVA INVESTIGAÇÃO", 28, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var explanation := _label("Reinicia apenas a campanha e as escolhas. Tacos, moedas, estatísticas e finais já descobertos serão preservados.", 16, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(explanation)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(actions)
	actions.add_child(_button("CANCELAR", _close_modal, false))
	actions.add_child(_button("RECOMEÇAR", start_new, true))

func _clear_screen() -> void:
	_app_root.call("_clear_screen")

func _close_modal() -> void:
	_app_root.call("_close_modal")

func _panel() -> PanelContainer:
	return _app_root.call("_panel") as PanelContainer

func _currency_chip() -> PanelContainer:
	return _app_root.call("_currency_chip") as PanelContainer

func _portrait(index: int, size: Vector2) -> TextureRect:
	return _app_root.call("_portrait", index, size) as TextureRect

func _modal_panel(size: Vector2) -> PanelContainer:
	return _app_root.call("_modal_panel", size) as PanelContainer

func _responsive_menu_columns() -> int:
	return int(_app_root.call("_responsive_menu_columns"))

func _is_story_region_unlocked(region_data: Dictionary) -> bool:
	return bool(_app_root.call("_is_story_region_unlocked", region_data))

func _editor_unlock_active() -> bool:
	return bool(_app_root.get("_editor_story_unlock_all"))

func _label(
	text_value: String,
	font_size: int,
	color: Color,
	alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
) -> Label:
	return _app_root.call("_label", text_value, font_size, color, alignment) as Label

func _button(text_value: String, action: Callable, primary: bool = false, width: float = 0.0) -> Button:
	return _app_root.call("_button", text_value, action, primary, width) as Button
