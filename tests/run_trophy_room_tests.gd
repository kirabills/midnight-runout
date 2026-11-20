extends SceneTree

const TROPHY_CATALOG := preload("res://data/trophy_catalog.gd")
const DISPLAY_OBJECT := preload("res://ui/trophy_display_object.gd")
const APP_ICONS := preload("res://ui/core/app_icon_library.gd")

var failures: Array[String] = []

func _init() -> void:
	call_deferred(&"_run")

func _run() -> void:
	var empty_context := {
		"wins":0, "matches":0, "level":1, "modes_played":0,
		"achievements":0, "story_wins":0, "tournament_titles":0, "league_titles":0,
	}
	var locked_entries := TROPHY_CATALOG.evaluated(empty_context)
	_expect(locked_entries.size() == 16, "The room must expose the complete collection")
	_expect(int(TROPHY_CATALOG.summary(empty_context).unlocked) == 0, "A new profile must start with locked display objects")
	var identifiers := {}
	var medal_count := 0
	var trophy_count := 0
	for entry: Dictionary in locked_entries:
		identifiers[String(entry.id)] = true
		var icon_id := String(entry.get("icon", ""))
		_expect(not icon_id.is_empty(), "Every medal and trophy needs its own meaning-bearing icon")
		_expect(ResourceLoader.exists("res://assets/ui/icons/%s.svg" % icon_id), "Collection icon %s must resolve to a professional SVG" % icon_id)
		if StringName(entry.kind) == &"medal":
			medal_count += 1
		else:
			trophy_count += 1
	_expect(identifiers.size() == locked_entries.size(), "Every medal and trophy needs a stable unique identifier")
	_expect(medal_count == 10 and trophy_count == 6, "The collection must contain ten medals and six trophies")
	var medal_icons: Dictionary = {}
	for entry: Dictionary in locked_entries:
		if StringName(entry.kind) == &"medal":
			medal_icons[String(entry.icon)] = true
	_expect(medal_icons.size() == medal_count, "Each medal must use a distinct icon for its specific achievement")

	var champion_context := empty_context.duplicate(true)
	champion_context["wins"] = 100
	champion_context["matches"] = 120
	champion_context["level"] = 100
	champion_context["modes_played"] = 8
	champion_context["achievements"] = 50
	champion_context["story_wins"] = 60
	champion_context["tournament_titles"] = 4
	champion_context["league_titles"] = 3
	var champion_entries := TROPHY_CATALOG.evaluated(champion_context)
	_expect(int(TROPHY_CATALOG.summary(champion_context).unlocked) == 16, "A completed profile must fill the entire trophy room")
	for entry: Dictionary in champion_entries:
		_expect(bool(entry.unlocked) and is_equal_approx(float(entry.progress), 1.0), "Completed collection objects must be unlocked with full progress")

	var display := DISPLAY_OBJECT.new()
	root.add_child(display)
	display.setup(champion_entries[0])
	_expect(display.custom_minimum_size.x >= 96.0 and display.custom_minimum_size.y >= 96.0, "A medal object must remain readable on a phone")
	_expect(not display.is_processing(), "Static trophy objects must not consume Android frame time")
	display.queue_free()
	await process_frame
	change_scene_to_file("res://ui/main.tscn")
	await create_timer(1.5).timeout
	var app := current_scene as Control
	var startup_deadline := Time.get_ticks_msec() + 12000
	while app != null and app.get("screen") != &"menu" and Time.get_ticks_msec() < startup_deadline:
		await process_frame
	_expect(app != null and app.get("screen") == &"menu", "Main scene must reach its real menu before opening the medal gallery")
	if app != null:
		Dictionary(root.get_node("SaveService").get("data"))["tutorial_complete"] = true
		root.content_scale_size = Vector2i.ZERO
		root.size = Vector2i(1280, 720)
		app.call("show_trophy_room")
		await create_timer(0.35).timeout
		var medal_grid := app.find_child("MedalGrid", true, false) as GridContainer
		var trophy_grid := app.find_child("TrophyGrid", true, false) as GridContainer
		_expect(medal_grid != null and medal_grid.get_child_count() == medal_count, "Real medal wall must render every individual medal object")
		_expect(trophy_grid != null and trophy_grid.get_child_count() == trophy_count, "Real trophy case must render every title object")
		if medal_grid != null:
			for card: Node in medal_grid.get_children():
				var display_object := card.find_child("TrophyDisplayObject", true, false) as TrophyDisplayObject
				_expect(display_object != null, "Every medal card must contain its custom renderer")
				if display_object != null:
					var icon_texture := APP_ICONS.texture(display_object.icon_id)
					_expect(icon_texture != null, "Every rendered medal must show its assigned SVG emblem")
		await _capture("trophy-room-professional-icons-1280")
		var trophy_scroll := app.find_child("TrophyRoomContent", true, false).get_parent().get_parent() as ScrollContainer
		if trophy_scroll.get_v_scroll_bar().max_value > 0.0:
			trophy_scroll.scroll_vertical = roundi(trophy_scroll.get_v_scroll_bar().max_value * 0.55)
			await _capture("trophy-room-medal-wall-bottom-1280")
		if trophy_grid != null:
			trophy_scroll.ensure_control_visible(trophy_grid)
			await _capture("trophy-room-trophy-case-1280")
		root.size = Vector2i(640, 360)
		app.call("show_trophy_room")
		await create_timer(0.35).timeout
		_expect(app.find_child("MedalGrid", true, false) != null, "Compact Android-sized gallery must keep the medal wall available")
		await _capture("trophy-room-professional-icons-640")
		var compact_trophy_grid := app.find_child("TrophyGrid", true, false) as GridContainer
		if compact_trophy_grid != null:
			var compact_room := app.find_child("TrophyRoomContent", true, false)
			var compact_scroll := compact_room.get_parent().get_parent() as ScrollContainer
			if compact_scroll.get_v_scroll_bar().max_value > 0.0:
				compact_scroll.scroll_vertical = roundi(compact_scroll.get_v_scroll_bar().max_value * 0.55)
				await _capture("trophy-room-medal-wall-bottom-640")
			compact_scroll.ensure_control_visible(compact_trophy_grid)
			await _capture("trophy-room-trophy-case-640")
	if failures.is_empty():
		print("TROPHY ROOM: PASS • 10 ícones exclusivos, 6 troféus, galeria real e layout compacto")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _capture(label_text: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.tooling/%s.png" % label_text)
