extends SceneTree

const STORY_STATE := preload("res://data/story_state.gd")

var failures: Array[String] = []

func _init() -> void:
	_test_roster_and_network()
	_test_mandatory_victory_progression()
	_test_choice_persistence()
	_test_all_endings()
	if failures.is_empty():
		print("A Última Tacada tests: PASS • 60 NPCs • 6 distritos • 7 finais")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _test_roster_and_network() -> void:
	var npcs := GameContent.npcs()
	_expect(npcs.size() == 60, "A campanha deve manter exatamente 60 NPCs")
	_expect(GameContent.REGIONS.size() == 6, "A campanha deve manter exatamente 6 distritos")
	var ids: Dictionary = {}
	var names: Dictionary = {}
	for npc_data in npcs:
		var npc_id := String(npc_data.id)
		ids[npc_id] = true
		names[String(npc_data.name)] = true
		_expect(not String(npc_data.name).is_empty(), "%s precisa de nome" % npc_id)
		_expect(not String(npc_data.role).is_empty(), "%s precisa de função narrativa" % npc_id)
		_expect(String(npc_data.presentation) in ["masculina", "feminina"], "%s precisa de apresentação auditada" % npc_id)
		_expect(not String(npc_data.clue_id).is_empty(), "%s precisa de pista própria" % npc_id)
		_expect(npc_data.relations is Array and not npc_data.relations.is_empty(), "%s precisa integrar a rede narrativa" % npc_id)
		_expect(not String(npc_data.intro).contains("Noa"), "%s ainda menciona a identidade narrativa anterior" % npc_id)
		_expect(not String(npc_data.win).contains("Noa"), "%s ainda revela a identidade narrativa anterior" % npc_id)
	_expect(ids.size() == 60, "Os IDs n00...n59 devem ser únicos")
	_expect(names.size() == 60, "Os 60 nomes apresentados devem ser distintos")
	for npc_data in npcs:
		for related_id in npc_data.relations:
			_expect(ids.has(String(related_id)), "%s aponta para relação inexistente %s" % [npc_data.id, related_id])
	for region_data in GameContent.REGIONS:
		_expect(GameContent.npcs_for_region(String(region_data.id)).size() == 10, "%s deve conter 10 NPCs" % region_data.id)

func _test_mandatory_victory_progression() -> void:
	var defeated: Array = []
	var state := STORY_STATE.defaults()
	for region_index in range(GameContent.REGIONS.size()):
		var region_data: Dictionary = GameContent.REGIONS[region_index]
		_expect(GameContent.is_region_unlocked(region_data, defeated), "O distrito %s deveria abrir após o anterior" % region_data.id)
		var roster := GameContent.npcs_for_region(String(region_data.id))
		for npc_index in range(roster.size()):
			var npc_data: Dictionary = roster[npc_index]
			_expect(GameContent.is_npc_unlocked(npc_data, defeated), "%s deveria liberar após a vitória anterior" % npc_data.id)
			if npc_index + 1 < roster.size():
				_expect(not GameContent.is_npc_unlocked(roster[npc_index + 1], defeated), "%s não pode liberar antes da vitória em %s" % [roster[npc_index + 1].id, npc_data.id])
			defeated.append(String(npc_data.id))
			STORY_STATE.record_victory(state, npc_data, region_index)
		_expect(GameContent.is_region_completed(region_data, defeated), "O distrito %s deve exigir as dez vitórias" % region_data.id)
		if region_index + 1 < GameContent.REGIONS.size():
			_expect(GameContent.is_region_unlocked(GameContent.REGIONS[region_index + 1], defeated), "A décima vitória deve liberar o próximo distrito")
	_expect(defeated.size() == 60 and state.clues_found.size() == 60, "Uma rota completa deve registrar 60 vitórias e 60 pistas")
	_expect(int(state.chapter) == 6 and bool(state.miguel_truth_known), "A rota completa deve alcançar Miguel sem softlock")

func _test_choice_persistence() -> void:
	var state := STORY_STATE.defaults()
	var choice := StoryContent.choice_for_npc("n09")
	var option: Dictionary = choice.options[2]
	STORY_STATE.apply_choice(state, "n09", option)
	var encoded := JSON.stringify(state)
	var restored := STORY_STATE.normalize(JSON.parse_string(encoded))
	_expect(STORY_STATE.choice_for(restored, "n09") == "infiltrate", "A escolha clandestina deve sobreviver a save/load")
	_expect(STORY_STATE.has_flag(restored, "infiltrated_underworld"), "Consequências devem sobreviver a save/load")
	_expect(restored.important_items.has("ficha_clandestina"), "Itens narrativos devem sobreviver a save/load")
	_expect(STORY_STATE.relationship(restored, "n39", "respect") == 2, "Relações devem sobreviver a save/load")

func _test_all_endings() -> void:
	var resolved: Dictionary = {}
	resolved[_ending_with("publish_truth")] = true
	resolved[_ending_with("leave_the_circuit")] = true
	resolved[_ending_with("protect_people")] = true
	resolved[_ending_with("take_control")] = true
	var traitor := STORY_STATE.defaults()
	traitor.important_choices["n59"] = "take_control"
	traitor.flags.accepted_conspiracy_deal = true
	resolved[STORY_STATE.resolve_ending(traitor)] = true
	var sacrifice := STORY_STATE.defaults()
	sacrifice.important_choices["n59"] = "publish_truth"
	sacrifice.flags.sacrificed_reputation = true
	resolved[STORY_STATE.resolve_ending(sacrifice)] = true
	var secret := STORY_STATE.defaults()
	for index in range(56):
		secret.clues_found.append("secret_clue_%02d" % index)
	for flag_name in ["kept_miguel_letter", "infiltrated_underworld", "protected_witnesses", "preserved_testimonies", "faced_miguel_honestly"]:
		secret.flags[flag_name] = true
	secret.important_choices["n59"] = "listen_before_deciding"
	resolved[STORY_STATE.resolve_ending(secret)] = true
	for ending_id in STORY_STATE.ENDINGS:
		_expect(resolved.has(String(ending_id)), "O final %s precisa ser alcançável" % ending_id)
	_expect(resolved.size() == 7, "A campanha deve oferecer sete finais principais distintos")

func _ending_with(final_choice: String) -> String:
	var state := STORY_STATE.defaults()
	state.important_choices["n59"] = final_choice
	return STORY_STATE.resolve_ending(state)
