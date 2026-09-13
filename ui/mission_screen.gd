extends VBoxContainer

var app: Control
var category := "daily"
var content: VBoxContainer
var status_label: Label
var balance_label: Label
var _refresh_queued := false
var tab_buttons: Dictionary = {}
var _build_revision := 0
var _achievement_limit := 20

func setup(owner_app: Control) -> void:
	app = owner_app
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	var heading: Label = app._label("MISSÕES E CONQUISTAS", 28, app.COLOR_TEXT)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(heading)
	var subtitle: Label = app._label("Jogue, evolua e receba recompensas. O progresso é registrado ao concluir atividades.", 16, app.COLOR_MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(subtitle)
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	add_child(tabs)
	var labels := {"daily": "Diário", "weekly": "Semanal", "monthly": "Mensal", "achievements": "Conquistas"}
	for key: String in labels:
		var button: Button = app._button(labels[key], _select.bind(key), false, 150)
		button.name = key
		button.toggle_mode = true
		tab_buttons[key] = button
		button.custom_minimum_size.y = 56
		tabs.add_child(button)
	balance_label = app._label("", 19, app.COLOR_GOLD)
	add_child(balance_label)
	status_label = app._label("", 17, app.COLOR_CYAN)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(status_label)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	add_child(content)
	MissionManager.changed.connect(_queue_refresh)
	_redraw()

func _select(key: String) -> void:
	category = key
	if category == "achievements":
		_achievement_limit = 20
	status_label.text = ""
	_redraw(false)

func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_redraw.call_deferred()

func _redraw(preserve_scroll: bool = true) -> void:
	_refresh_queued = false
	_build_revision += 1
	var revision := _build_revision
	var parent_scroll := _containing_scroll()
	var previous_scroll := parent_scroll.scroll_vertical if preserve_scroll and parent_scroll != null else 0
	MissionManager.refresh()
	for key: String in tab_buttons:
		tab_buttons[key].set_pressed_no_signal(key == category)
	balance_label.text = "SALDO · %d MOEDAS" % int(SaveService.data.coins)
	# Constrói a próxima lista fora da árvore. A lista atual mantém sua altura e
	# posição durante todo o trabalho, evitando o salto visível para o topo.
	var next_content := VBoxContainer.new()
	next_content.add_theme_constant_override("separation", 12)
	var labels := {"daily": "DIÁRIO · Renova às 00h UTC", "weekly": "SEMANAL · Renova segunda às 00h UTC", "monthly": "MENSAL · Renova no dia 1 às 00h UTC", "achievements": "CONQUISTAS · Permanentes"}
	var category_label: Label = app._label(labels[category], 20, app.COLOR_CYAN)
	category_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next_content.add_child(category_label)
	await get_tree().process_frame
	if revision != _build_revision:
		next_content.free()
		return
	var batch_count := 0
	var definitions := MissionManager.entries(category)
	if category == "achievements":
		definitions.sort_custom(_achievement_priority)
		definitions = definitions.slice(0, mini(_achievement_limit, definitions.size()))
	for definition: Dictionary in definitions:
		if batch_count == 1:
			batch_count = 0
			await get_tree().process_frame
			if revision != _build_revision:
				next_content.free()
				return
		batch_count += 1
		var panel: PanelContainer = app._panel()
		next_content.add_child(panel)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 8)
		panel.add_child(box)
		var amount: int = MissionManager.progress(definition)
		var claimed: bool = MissionManager.is_claimed(definition)
		var complete: bool = amount >= int(definition.target)
		var concealed := bool(definition.get("secret", false)) and not complete
		var displayed_title := "CONQUISTA SECRETA" if concealed else String(definition.title)
		var title: Label = app._label(displayed_title, 23, app.COLOR_CYAN if complete else app.COLOR_TEXT)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(title)
		var displayed_description := "Realize um feito especial para revelar esta conquista." if concealed else String(definition.description)
		var description: Label = app._label(displayed_description, 17, app.COLOR_MUTED)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(description)
		var bar := ProgressBar.new()
		bar.custom_minimum_size.y = 14
		bar.show_percentage = false
		bar.max_value = int(definition.target)
		bar.value = amount
		var fill := StyleBoxFlat.new()
		fill.bg_color = app.COLOR_CYAN if complete else app.COLOR_GOLD
		fill.set_corner_radius_all(6)
		bar.add_theme_stylebox_override("fill", fill)
		box.add_child(bar)
		var difficulty_labels := {"easy":"ACESSÍVEL", "medium":"TÉCNICA", "hard":"AVANÇADA", "master":"MAESTRIA"}
		var progress_text := "OCULTA" if concealed else "%d / %d" % [amount, int(definition.target)]
		var reward_text := "RECOMPENSA OCULTA" if concealed else MissionManager.reward_label(definition).to_upper()
		var details: Label = app._label("%s   ·   %s   ·   %s" % [progress_text, String(difficulty_labels.get(String(definition.difficulty), "TÉCNICA")), reward_text], 16, app.COLOR_TEXT)
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(details)
		var button_text := "RECEBIDA" if claimed else ("RESGATAR" if complete else "EM PROGRESSO")
		var period: String = MissionManager.state[category].period
		var button: Button = app._button(button_text, _claim.bind(String(definition.id), period), complete and not claimed)
		button.name = String(definition.id)
		button.custom_minimum_size.y = 56
		button.disabled = claimed or not complete
		box.add_child(button)
	if category == "achievements" and _achievement_limit < MissionManager.entries(category).size():
		var more_button: Button = app._button("MOSTRAR MAIS CONQUISTAS", _show_more_achievements, false)
		more_button.custom_minimum_size.y = 56
		next_content.add_child(more_button)
	var old_content := content
	var content_index := old_content.get_index()
	remove_child(old_content)
	add_child(next_content)
	move_child(next_content, content_index)
	content = next_content
	old_content.queue_free()
	next_content.modulate.a = 0.72
	create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(next_content, "modulate:a", 1.0, 0.12)
	if preserve_scroll and parent_scroll != null:
		await get_tree().process_frame
		if revision == _build_revision and is_instance_valid(parent_scroll):
			parent_scroll.scroll_vertical = previous_scroll

func _claim(id: String, period: String) -> void:
	var result: Dictionary = MissionManager.claim(id, period)
	status_label.text = String(result.message)
	_queue_refresh()

func _show_more_achievements() -> void:
	_achievement_limit += 20
	_redraw()

func _achievement_priority(a: Dictionary, b: Dictionary) -> bool:
	var a_complete := MissionManager.progress(a) >= int(a.target)
	var b_complete := MissionManager.progress(b) >= int(b.target)
	if a_complete != b_complete:
		return a_complete
	var a_secret := bool(a.get("secret", false))
	var b_secret := bool(b.get("secret", false))
	if a_secret != b_secret:
		return not a_secret
	return String(a.title) < String(b.title)

func _containing_scroll() -> ScrollContainer:
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			return ancestor as ScrollContainer
		ancestor = ancestor.get_parent()
	return null





