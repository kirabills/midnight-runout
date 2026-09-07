extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred(&"_run")

func _run() -> void:
	var npcs: Array[Dictionary] = GameContent.npcs()
	var cues: Array[Dictionary] = GameContent.cues()
	var cue_ids: Dictionary = {}
	for cue_data: Dictionary in cues:
		cue_ids[String(cue_data.id)] = true
	var rival_cue_ids: Dictionary = {}
	for npc_data: Dictionary in npcs:
		var cue_id := String(npc_data.get("cue_id", ""))
		_expect(cue_ids.has(cue_id), "NPC %s must reference an existing cue" % String(npc_data.id))
		_expect(not rival_cue_ids.has(cue_id), "NPC cues must be unique: %s" % cue_id)
		rival_cue_ids[cue_id] = true
	_expect(rival_cue_ids.size() == npcs.size(), "Every NPC must keep one stable personal cue")

	var simulation := PoolSimulation.new()
	var player_cue := GameContent.cue("aurora")
	var first_npc := GameContent.npc("n00")
	var first_rival_cue := GameContent.cue(String(first_npc.cue_id))
	simulation.configure_content(player_cue, GameContent.REGIONS[0])
	var player_physics_before := [simulation.cue_power_multiplier, simulation.cue_spin_multiplier, simulation.cue_aim_multiplier, simulation.cue_control_multiplier]
	simulation.configure_rival(String(first_npc.name), &"beginner", first_npc.personality, first_rival_cue)
	_expect(simulation.cue_content_id == "aurora", "Configuring the rival must not replace the player's equipped cue")
	_expect(simulation.rival_cue_content_id == String(first_rival_cue.id), "The simulation must retain the NPC's personal cue ID")
	_expect(simulation.rival_cue_design_index != simulation.cue_design_index, "The first NPC must visibly differ from the starter player cue")
	_expect(player_physics_before == [simulation.cue_power_multiplier, simulation.cue_spin_multiplier, simulation.cue_aim_multiplier, simulation.cue_control_multiplier], "NPC equipment must not modify the player's cue attributes")

	var rival_id_before := simulation.rival_cue_content_id
	var rival_design_before := simulation.rival_cue_design_index
	simulation.configure_content(GameContent.cue("cue_64"), GameContent.REGIONS[0])
	_expect(simulation.rival_cue_content_id == rival_id_before and simulation.rival_cue_design_index == rival_design_before, "Changing the player's cue must never mirror onto the NPC")
	root.add_child(simulation)
	await process_frame
	_expect(simulation._rival_cue_sprite != null and simulation._rival_cue_sprite.texture != null, "The match must allocate one reusable rival-cue sprite")
	simulation.queue_free()
	await process_frame

	if failures.is_empty():
		print("RIVAL CUES: PASS • 60 NPCs únicos, visual independente e sem bônus de física")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
