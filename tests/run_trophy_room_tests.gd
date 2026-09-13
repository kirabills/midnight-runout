extends SceneTree

const TROPHY_CATALOG := preload("res://data/trophy_catalog.gd")
const DISPLAY_OBJECT := preload("res://ui/trophy_display_object.gd")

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
		if StringName(entry.kind) == &"medal":
			medal_count += 1
		else:
			trophy_count += 1
	_expect(identifiers.size() == locked_entries.size(), "Every medal and trophy needs a stable unique identifier")
	_expect(medal_count == 10 and trophy_count == 6, "The collection must contain ten medals and six trophies")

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
	if failures.is_empty():
		print("TROPHY ROOM: PASS • 10 medalhas, 6 troféus, desbloqueios e objetos estáticos")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
