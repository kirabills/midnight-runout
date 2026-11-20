class_name TrophyRoomScreen
extends VBoxContainer

const TROPHY_CATALOG := preload("res://data/trophy_catalog.gd")
const DISPLAY_OBJECT := preload("res://ui/trophy_display_object.gd")
const MOBILE_UI_POLICY := preload("res://ui/core/mobile_ui_policy.gd")
const PREMIUM_ICONS := preload("res://ui/core/app_icon_library.gd")

var app: Control

func build(owner_app: Control) -> void:
	app = owner_app
	name = "TrophyRoomContent"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var context := collection_context()
	var entries := TROPHY_CATALOG.evaluated(context)
	var summary_data := TROPHY_CATALOG.summary(context)
	(get_node("SummarySlot") as Control).add_child(_room_intro(summary_data))
	(get_node("MedalsSlot") as Control).add_child(_collection_section("PAREDE DE MEDALHAS", "Marcos permanentes da sua jornada no circuito.", entries, &"medal"))
	(get_node("TrophiesSlot") as Control).add_child(_collection_section("VITRINE DE TROFÉUS", "Títulos máximos da Liga, torneios e progressão.", entries, &"trophy"))
	MOBILE_UI_POLICY.enforce_touch_targets(self)

static func collection_context() -> Dictionary:
	var progression: Dictionary = ProgressionManager.snapshot()
	var wins := maxi(0, int(SaveService.data.get("wins", 0)))
	var losses := maxi(0, int(SaveService.data.get("losses", 0)))
	var activity_counts: Dictionary = progression.get("activity_counts", {})
	var modes_played := 0
	for activity_value: Variant in activity_counts.values():
		if int(activity_value) > 0:
			modes_played += 1
	var completed_achievements := 0
	for definition: Dictionary in MissionManager.entries("achievements"):
		if MissionManager.progress(definition) >= int(definition.get("target", 1)):
			completed_achievements += 1
	return {
		"wins":wins,
		"matches":wins + losses,
		"level":int(progression.get("level", 1)),
		"modes_played":modes_played,
		"achievements":completed_achievements,
		"story_wins":Array(SaveService.data.get("defeated_npcs", [])).size(),
		"tournament_titles":int(progression.get("tournament_titles", 0)),
		"league_titles":int(progression.get("league_titles", 0)),
	}

static func collection_summary() -> Dictionary:
	return TROPHY_CATALOG.summary(collection_context())

func _room_intro(summary_data: Dictionary) -> PanelContainer:
	var panel: PanelContainer = app._panel()
	panel.name = "TrophyRoomSummary"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title_box)
	var gallery_heading := HBoxContainer.new()
	gallery_heading.add_theme_constant_override("separation", 8)
	title_box.add_child(gallery_heading)
	var gallery_icon := TextureRect.new()
	gallery_icon.texture = PREMIUM_ICONS.texture(&"trophy")
	gallery_icon.custom_minimum_size = Vector2(24, 24)
	gallery_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gallery_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gallery_icon.modulate = app.COLOR_GOLD
	gallery_heading.add_child(gallery_icon)
	gallery_heading.add_child(app._label("GALERIA MIDNIGHT", 22, app.COLOR_GOLD))
	var description: Label = app._label("Cada objeto desta sala corresponde a um feito salvo no seu perfil.", 13, app.COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_box.add_child(description)
	var counter := VBoxContainer.new()
	row.add_child(counter)
	counter.add_child(app._label("%d / %d" % [int(summary_data.unlocked), int(summary_data.total)], 30, app.COLOR_CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	counter.add_child(app._label("OBJETOS EXPOSTOS", 10, app.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return panel

func _collection_section(title_text: String, subtitle: String, entries: Array[Dictionary], kind: StringName) -> PanelContainer:
	var panel: PanelContainer = app._panel()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var section_heading := HBoxContainer.new()
	section_heading.add_theme_constant_override("separation", 8)
	box.add_child(section_heading)
	var section_icon := TextureRect.new()
	section_icon.texture = PREMIUM_ICONS.texture(&"trophy" if kind == &"trophy" else &"badge-info")
	section_icon.custom_minimum_size = Vector2(22, 22)
	section_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	section_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	section_icon.modulate = app.COLOR_GOLD if kind == &"trophy" else app.COLOR_CYAN
	section_heading.add_child(section_icon)
	section_heading.add_child(app._label(title_text, 18, app.COLOR_CYAN))
	box.add_child(app._label(subtitle, 12, app.COLOR_MUTED))
	var grid := GridContainer.new()
	grid.name = "TrophyGrid" if kind == &"trophy" else "MedalGrid"
	grid.columns = 2 if app._is_compact_layout() else app._responsive_menu_columns()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for entry: Dictionary in entries:
		if StringName(entry.kind) == kind:
			grid.add_child(_object_card(entry))
	var shelf := ColorRect.new()
	shelf.color = Color("#5b3341") if kind == &"trophy" else Color("#302849")
	shelf.custom_minimum_size.y = 6
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(shelf)
	return panel

func _object_card(entry: Dictionary) -> PanelContainer:
	var panel: PanelContainer = app._panel()
	panel.name = "AchievementObject_%s" % String(entry.id)
	panel.custom_minimum_size = Vector2(190, 250)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.tooltip_text = "%s — %s" % [String(entry.name), String(entry.description)]
	panel.set_meta("achievement_id", String(entry.id))
	panel.set_meta("unlocked", bool(entry.unlocked))
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var display := DISPLAY_OBJECT.new()
	display.name = "TrophyDisplayObject"
	display.setup(entry)
	display.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(display)
	box.add_child(app._label(String(entry.name).to_upper(), 14, app.COLOR_TEXT if bool(entry.unlocked) else app.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(app._label(String(entry.tier), 10, Color(String(entry.accent)) if bool(entry.unlocked) else app.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var description: Label = app._label(String(entry.description), 11, app.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y = 34
	box.add_child(description)
	var progress_bar: ProgressBar = app._xp_progress_bar(int(entry.current), int(entry.target), 7)
	box.add_child(progress_bar)
	var status_text := "CONQUISTADO"
	if not bool(entry.unlocked):
		status_text = "%d / %d" % [mini(int(entry.current), int(entry.target)), int(entry.target)]
	elif bool(entry.get("repeatable", false)) and int(entry.current) > 1:
		status_text = "CONQUISTADO • ×%d" % int(entry.current)
	box.add_child(app._label(status_text, 11, app.COLOR_CYAN if bool(entry.unlocked) else app.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return panel
