extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const COLOR_CYAN := Color("#20c9f4")

const CATEGORY_LABELS := {
	"daily":"HOJE",
	"weekly":"SEMANA",
	"monthly":"MÊS",
	"achievements":"CONQUISTAS",
}
const CATEGORY_DESCRIPTIONS := {
	"daily":"Renova diariamente às 00h UTC",
	"weekly":"Renova segunda-feira às 00h UTC",
	"monthly":"Renova no primeiro dia do mês às 00h UTC",
	"achievements":"Progresso permanente",
}
const DIFFICULTY_LABELS := {
	"easy":"ACESSÍVEL",
	"medium":"TÉCNICA",
	"hard":"AVANÇADA",
	"master":"MAESTRIA",
}
const COMPACT_WIDTH := 900.0

var category := "daily"
var content: VBoxContainer
var status_label: Label
var balance_label: Label
var tab_buttons: Dictionary = {}

var _refresh_queued := false
var _build_revision := 0
var _achievement_limit := 20
var _last_compact := false
var _achievement_scores: Dictionary = {}

func setup(_owner_app: Control) -> void:
	name = "MissionScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	_last_compact = _is_compact()
	_build_heading()
	_build_tabs()
	status_label = SHELL.label("", 13, SHELL.COLOR_GREEN)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.visible = false
	add_child(status_label)
	content = VBoxContainer.new()
	content.name = "MissionContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	add_child(content)
	MissionManager.changed.connect(_queue_refresh)
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_redraw()

func _build_heading() -> void:
	var heading_row := HBoxContainer.new()
	heading_row.add_theme_constant_override("separation", 12)
	add_child(heading_row)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 1)
	heading_row.add_child(copy)
	var heading := SHELL.label("CENTRAL DE MISSÕES", 27, SHELL.COLOR_GOLD)
	heading.custom_minimum_size.y = 34
	copy.add_child(heading)
	var subtitle := SHELL.label("Jogue do seu jeito, desenvolva sua técnica e acompanhe somente objetivos válidos.", 13, SHELL.COLOR_MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size.y = 22
	copy.add_child(subtitle)
	balance_label = SHELL.label("", 14, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	balance_label.custom_minimum_size.x = 150
	heading_row.add_child(balance_label)

func _build_tabs() -> void:
	var tabs := GridContainer.new()
	tabs.name = "MissionTabs"
	tabs.columns = 2 if _is_compact() else 4
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override("h_separation", 7)
	tabs.add_theme_constant_override("v_separation", 7)
	add_child(tabs)
	for key: String in CATEGORY_LABELS:
		var count := MissionManager.entries(key).size()
		var button := SHELL.button("%s  %d" % [String(CATEGORY_LABELS[key]), count], _select.bind(key), false)
		button.name = key
		button.toggle_mode = true
		button.custom_minimum_size.y = maxf(50.0, MOBILE_UI.MINIMUM_TOUCH_TARGET)
		tab_buttons[key] = button
		tabs.add_child(button)

func _select(key: String) -> void:
	category = key
	if category == "achievements":
		_achievement_limit = 20
	status_label.text = ""
	status_label.visible = false
	var parent_scroll := _containing_scroll()
	if parent_scroll != null:
		parent_scroll.scroll_vertical = 0
	_update_header()
	_queue_refresh()

func _queue_refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	_redraw.call_deferred()

func _redraw(preserve_scroll: bool = true) -> void:
	_refresh_queued = false
	_build_revision += 1
	var revision := _build_revision
	var parent_scroll := _containing_scroll()
	var previous_scroll := parent_scroll.scroll_vertical if preserve_scroll and parent_scroll != null else 0
	MissionManager.refresh()
	_update_header()

	var definitions := MissionManager.entries(category)
	if category == "achievements":
		_prepare_achievement_scores(definitions)
		definitions.sort_custom(_achievement_priority)
		definitions = definitions.slice(0, mini(_achievement_limit, definitions.size()))

	var next_content := VBoxContainer.new()
	next_content.name = "MissionContent"
	next_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_content.add_theme_constant_override("separation", 10)
	next_content.add_child(_category_summary(definitions))
	await get_tree().process_frame
	if revision != _build_revision:
		next_content.free()
		return

	if definitions.is_empty():
		next_content.add_child(SHELL.label("Nenhum objetivo disponível neste período.", 15, SHELL.COLOR_MUTED))
	else:
		var recommended_index := _recommended_index(definitions)
		var layout: Container
		if _is_compact():
			var compact_layout_column := VBoxContainer.new()
			compact_layout_column.add_theme_constant_override("separation", 10)
			layout = compact_layout_column
		else:
			var wide_layout_row := HBoxContainer.new()
			wide_layout_row.add_theme_constant_override("separation", 10)
			layout = wide_layout_row
		next_content.add_child(layout)

		var focus := _build_focus_card(definitions[recommended_index])
		focus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		focus.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		focus.size_flags_stretch_ratio = 1.18
		layout.add_child(focus)

		var remaining := VBoxContainer.new()
		remaining.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		remaining.size_flags_stretch_ratio = 0.82
		remaining.add_theme_constant_override("separation", 7)
		layout.add_child(remaining)
		remaining.add_child(_remaining_heading(definitions.size() - 1))

		var batch_count := 0
		var batch_limit := 2 if category == "achievements" else 4
		for index: int in range(definitions.size()):
			if index == recommended_index:
				continue
			if batch_count >= batch_limit:
				batch_count = 0
				await get_tree().process_frame
				if revision != _build_revision:
					next_content.free()
					return
			batch_count += 1
			remaining.add_child(_build_compact_card(definitions[index]))

	if category == "achievements" and _achievement_limit < MissionManager.entries(category).size():
		var more_button := SHELL.button("MOSTRAR MAIS CONQUISTAS", _show_more_achievements, false)
		more_button.custom_minimum_size.y = maxf(52.0, MOBILE_UI.MINIMUM_TOUCH_TARGET)
		next_content.add_child(more_button)

	next_content.add_child(_automatic_progress_note())
	var old_content := content
	var content_index := old_content.get_index()
	remove_child(old_content)
	add_child(next_content)
	move_child(next_content, content_index)
	content = next_content
	old_content.queue_free()
	next_content.modulate.a = 0.76
	create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(next_content, "modulate:a", 1.0, 0.12)
	if preserve_scroll and parent_scroll != null:
		await get_tree().process_frame
		if revision == _build_revision and is_instance_valid(parent_scroll):
			parent_scroll.scroll_vertical = previous_scroll

func _update_header() -> void:
	balance_label.text = "%s MOEDAS" % SHELL.format_number(int(SaveService.data.coins))
	for key: String in tab_buttons:
		var button := tab_buttons[key] as Button
		var active := key == category
		button.set_pressed_no_signal(active)
		_apply_tab_style(button, active)

func _apply_tab_style(button: Button, active: bool) -> void:
	var normal := button.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	normal.bg_color = SHELL.COLOR_SURFACE_LIGHT if active else Color("#101c24")
	normal.border_color = SHELL.COLOR_GREEN if active else SHELL.COLOR_LINE
	normal.set_border_width_all(2 if active else 1)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_color_override("font_color", SHELL.COLOR_TEXT if active else SHELL.COLOR_MUTED)

func _category_summary(definitions: Array[Dictionary]) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 1)
	row.add_child(copy)
	var category_title := SHELL.label(String(CATEGORY_LABELS[category]), 18, SHELL.COLOR_TEXT)
	category_title.custom_minimum_size.y = 26
	copy.add_child(category_title)
	var description := SHELL.label(String(CATEGORY_DESCRIPTIONS[category]), 11, SHELL.COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y = 18
	copy.add_child(description)
	var claimable := 0
	for definition: Dictionary in definitions:
		if _is_claimable(definition):
			claimable += 1
	var state_text := "%d PRONTA%s PARA RESGATE" % [claimable, "" if claimable == 1 else "S"] if claimable > 0 else "%d OBJETIVOS ATIVOS" % definitions.size()
	var state_color := SHELL.COLOR_GREEN if claimable > 0 else SHELL.COLOR_MUTED
	var state_label := SHELL.label(state_text, 11, state_color, HORIZONTAL_ALIGNMENT_RIGHT)
	state_label.custom_minimum_size.y = 22
	row.add_child(state_label)
	return row

func _remaining_heading(amount: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var title := "OUTRAS MISSÕES" if category != "achievements" else "OUTRAS CONQUISTAS"
	var label := SHELL.label(title, 12, SHELL.COLOR_MUTED)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(SHELL.label(str(maxi(amount, 0)), 12, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_RIGHT))
	return row

func _build_focus_card(definition: Dictionary) -> PanelContainer:
	var complete := _is_complete(definition)
	var claimed := MissionManager.is_claimed(definition)
	var concealed := _is_concealed(definition)
	var panel := SHELL.panel(SHELL.COLOR_GREEN if complete else SHELL.COLOR_GOLD, true)
	panel.name = "RecommendedMissionCard"
	panel.custom_minimum_size.y = 230
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 9)
	box.add_child(title_row)
	var title_copy := VBoxContainer.new()
	title_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_copy.add_theme_constant_override("separation", 1)
	title_row.add_child(title_copy)
	title_copy.add_child(SHELL.label("RECOMENDADA PARA A PRÓXIMA PARTIDA", 10, SHELL.COLOR_MUTED))
	var title := SHELL.label(_displayed_title(definition, concealed), 24, SHELL.COLOR_GOLD if not complete else SHELL.COLOR_GREEN)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.y = 38
	title_copy.add_child(title)
	title_row.add_child(SHELL.label(_difficulty_label(definition), 10, COLOR_CYAN, HORIZONTAL_ALIGNMENT_RIGHT))

	var description := SHELL.label(_displayed_description(definition, concealed), 14, SHELL.COLOR_TEXT)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	description.custom_minimum_size.y = 48
	box.add_child(description)
	box.add_child(_progress_block(definition, concealed, 9.0))

	var footer: Container
	if _is_compact():
		var compact_footer_column := VBoxContainer.new()
		compact_footer_column.add_theme_constant_override("separation", 7)
		footer = compact_footer_column
	else:
		var wide_footer_row := HBoxContainer.new()
		wide_footer_row.add_theme_constant_override("separation", 10)
		footer = wide_footer_row
	box.add_child(footer)
	var guidance := VBoxContainer.new()
	guidance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guidance.add_theme_constant_override("separation", 1)
	footer.add_child(guidance)
	guidance.add_child(SHELL.label("COMO CONTA", 10, COLOR_CYAN))
	var guidance_text := "Conclua uma atividade válida; o progresso é confirmado no resultado." if not concealed else "Realize um feito especial para revelar esta conquista."
	var guidance_label := SHELL.label(guidance_text, 11, SHELL.COLOR_MUTED)
	guidance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guidance_label.custom_minimum_size.y = 34
	guidance.add_child(guidance_label)

	if complete and not claimed:
		var claim_action := SHELL.button("RESGATAR %s" % MissionManager.reward_label(definition).to_upper(), _claim.bind(String(definition.id), _period_for(definition)), true, 180)
		claim_action.name = "Claim_%s" % String(definition.id)
		claim_action.size_flags_horizontal = Control.SIZE_SHRINK_END if not _is_compact() else Control.SIZE_EXPAND_FILL
		footer.add_child(claim_action)
	else:
		var reward_box := VBoxContainer.new()
		reward_box.custom_minimum_size.x = 180
		reward_box.alignment = BoxContainer.ALIGNMENT_CENTER
		footer.add_child(reward_box)
		reward_box.add_child(SHELL.label("RECOMPENSA", 9, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
		reward_box.add_child(SHELL.label("RECEBIDA" if claimed else MissionManager.reward_label(definition).to_upper(), 15, SHELL.COLOR_GREEN if claimed else SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_RIGHT))
	return panel

func _build_compact_card(definition: Dictionary) -> PanelContainer:
	var complete := _is_complete(definition)
	var claimed := MissionManager.is_claimed(definition)
	var concealed := _is_concealed(definition)
	var panel := SHELL.panel(SHELL.COLOR_GREEN if complete else SHELL.COLOR_LINE, complete)
	panel.name = String(definition.id)
	var compact_style := panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	compact_style.content_margin_top = 8
	compact_style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", compact_style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	box.add_child(heading)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 1)
	heading.add_child(copy)
	var title := SHELL.label(_displayed_title(definition, concealed), 16, SHELL.COLOR_GREEN if complete else SHELL.COLOR_TEXT)
	title.custom_minimum_size.y = 22
	copy.add_child(title)
	var description := SHELL.label(_displayed_description(definition, concealed), 11, SHELL.COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	description.custom_minimum_size.y = 32
	copy.add_child(description)

	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 106
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_child(side)
	if complete and not claimed:
		var claim := SHELL.button("RESGATAR", _claim.bind(String(definition.id), _period_for(definition)), true, 106)
		claim.name = "Claim_%s" % String(definition.id)
		claim.custom_minimum_size.y = maxf(48.0, MOBILE_UI.MINIMUM_TOUCH_TARGET)
		side.add_child(claim)
	else:
		side.add_child(SHELL.label("RECEBIDA" if claimed else _difficulty_label(definition), 10, SHELL.COLOR_GREEN if claimed else COLOR_CYAN, HORIZONTAL_ALIGNMENT_RIGHT))
		side.add_child(SHELL.label("" if concealed else MissionManager.reward_label(definition).to_upper(), 10, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_RIGHT))
	box.add_child(_progress_block(definition, concealed, 7.0))
	return panel

func _progress_block(definition: Dictionary, concealed: bool, height: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var amount := MissionManager.progress(definition)
	var target := maxi(1, int(definition.target))
	var progress_row := HBoxContainer.new()
	box.add_child(progress_row)
	var label := SHELL.label("PROGRESSO", 10, SHELL.COLOR_MUTED)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_row.add_child(label)
	var progress_text := "OCULTA" if concealed else "%d / %d" % [amount, target]
	progress_row.add_child(SHELL.label(progress_text, 11, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_RIGHT))
	var ratio := 0.0 if concealed else clampf(float(amount) / float(target), 0.0, 1.0)
	box.add_child(SHELL.progress_bar(ratio, SHELL.COLOR_GREEN if amount >= target else COLOR_CYAN, height))
	return box

func _automatic_progress_note() -> PanelContainer:
	var panel := SHELL.panel(SHELL.COLOR_LINE)
	var label := SHELL.label("As missões avançam automaticamente. Você não precisa ativá-las antes de jogar.", 11, SHELL.COLOR_MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(label)
	return panel

func _recommended_index(definitions: Array[Dictionary]) -> int:
	var best_index := 0
	var best_score := -1000000.0
	for index: int in range(definitions.size()):
		var definition := definitions[index]
		var amount := MissionManager.progress(definition)
		var target := maxi(1, int(definition.target))
		var complete := amount >= target
		var claimed := MissionManager.is_claimed(definition)
		var concealed := bool(definition.get("secret", false)) and not complete
		var score := float(amount) / float(target) * 1000.0
		if complete and not claimed:
			score += 10000.0
		elif amount > 0:
			score += 5000.0
		else:
			score += float({"easy":300, "medium":200, "hard":100, "master":0}.get(String(definition.difficulty), 100))
		if claimed:
			score -= 10000.0
		if concealed:
			score -= 2000.0
		if score > best_score:
			best_score = score
			best_index = index
	return best_index

func _claim(id: String, period: String) -> void:
	var result := MissionManager.claim(id, period)
	status_label.text = String(result.message)
	status_label.add_theme_color_override("font_color", SHELL.COLOR_GREEN if bool(result.get("ok", false)) else SHELL.COLOR_DANGER)
	status_label.visible = true
	_queue_refresh()

func _show_more_achievements() -> void:
	_achievement_limit += 20
	_redraw()

func _achievement_priority(a: Dictionary, b: Dictionary) -> bool:
	var a_score := float(_achievement_scores.get(String(a.id), 0.0))
	var b_score := float(_achievement_scores.get(String(b.id), 0.0))
	if not is_equal_approx(a_score, b_score):
		return a_score > b_score
	return String(a.title) < String(b.title)

func _prepare_achievement_scores(definitions: Array[Dictionary]) -> void:
	_achievement_scores.clear()
	for definition: Dictionary in definitions:
		var amount := MissionManager.progress(definition)
		var target := maxi(1, int(definition.target))
		var complete := amount >= target
		var claimed := MissionManager.is_claimed(definition)
		var concealed := bool(definition.get("secret", false)) and not complete
		var score := float(amount) / float(target) * 1000.0
		if complete:
			score += 100000.0
		if claimed:
			score -= 10000.0
		if concealed:
			score -= 500.0
		_achievement_scores[String(definition.id)] = score

func _on_viewport_size_changed() -> void:
	var compact := _is_compact()
	if compact == _last_compact:
		return
	_last_compact = compact
	_rebuild_tabs()
	_queue_refresh()

func _rebuild_tabs() -> void:
	var existing_tabs := get_node_or_null("MissionTabs")
	if existing_tabs != null:
		remove_child(existing_tabs)
		existing_tabs.queue_free()
	tab_buttons.clear()
	_build_tabs()
	var tabs := get_node("MissionTabs")
	move_child(tabs, 1)

func _is_compact() -> bool:
	return get_viewport_rect().size.x < COMPACT_WIDTH

func _is_complete(definition: Dictionary) -> bool:
	return MissionManager.progress(definition) >= int(definition.target)

func _is_claimable(definition: Dictionary) -> bool:
	return _is_complete(definition) and not MissionManager.is_claimed(definition)

func _is_concealed(definition: Dictionary) -> bool:
	return bool(definition.get("secret", false)) and not _is_complete(definition)

func _displayed_title(definition: Dictionary, concealed: bool) -> String:
	return "CONQUISTA SECRETA" if concealed else String(definition.title)

func _displayed_description(definition: Dictionary, concealed: bool) -> String:
	return "Realize um feito especial para revelar esta conquista." if concealed else String(definition.description)

func _difficulty_label(definition: Dictionary) -> String:
	return String(DIFFICULTY_LABELS.get(String(definition.difficulty), "TÉCNICA"))

func _period_for(definition: Dictionary) -> String:
	var bucket: Dictionary = MissionManager.state.get(String(definition.category), {})
	return String(bucket.get("period", ""))

func _containing_scroll() -> ScrollContainer:
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			return ancestor as ScrollContainer
		ancestor = ancestor.get_parent()
	return null
