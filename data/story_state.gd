class_name StoryState
extends RefCounted

const VERSION := 1
const RELATION_KEYS: Array[String] = ["trust", "respect", "fear", "hostility"]

const ENDINGS := {
	"champion": {
		"title": "O CAMPEÃO",
		"body": "Você entrega as provas, enfrenta a última partida e devolve a Miguel o direito de ser lembrado por inteiro — com coragem e com culpa. O circuito reabre, mas você escolhe jogar com o próprio nome.",
	},
	"truth": {
		"title": "A VERDADE",
		"body": "A cidade conhece a fraude e também os erros de Miguel. Você deixa a mesa sem herdar a carreira do seu pai. Pela primeira vez, partir não é o mesmo que fugir.",
	},
	"silence": {
		"title": "O SILÊNCIO",
		"body": "Você revela o mecanismo da fraude, mas preserva nomes de pessoas coagidas. Nem toda verdade chega aos jornais; algumas sobrevivem nas pessoas que finalmente podem voltar para casa.",
	},
	"new_owner": {
		"title": "O NOVO DONO",
		"body": "Com provas, dívidas e lealdades nas mãos, você toma o controle do circuito. As mesas continuam abertas. Ninguém consegue dizer se o sistema acabou ou apenas aprendeu um nome novo.",
	},
	"traitor": {
		"title": "O TRAIDOR",
		"body": "Você troca parte da verdade por proteção, influência e dinheiro. A conspiração perde um chefe e ganha um herdeiro. Miguel entende antes de todos — e não tenta impedir você.",
	},
	"sacrifice": {
		"title": "O SACRIFÍCIO",
		"body": "Para tornar as provas públicas, você assume uma culpa que não era só sua e perde o futuro no circuito. Outros contam sua história. As testemunhas vivem para contradizer a versão oficial.",
	},
	"last_shot": {
		"title": "A ÚLTIMA TACADA",
		"body": "Você reúne cada fragmento, protege quem precisava de silêncio e recusa o poder de editar o passado. Pai e filho refazem a tacada que iniciou tudo — não para mudar o placar, mas para registrar a verdade sem dono.",
	},
}

static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"chapter": 0,
		"clues_found": [],
		"important_items": [],
		"important_choices": {},
		"relationships": {},
		"flags": {},
		"miguel_truth_known": false,
		"ending": "",
		"endings_seen": [],
	}

static func normalize(candidate: Variant) -> Dictionary:
	var result := defaults()
	if candidate is not Dictionary:
		return result
	var source := candidate as Dictionary
	for key in result:
		if source.has(key):
			result[key] = source[key]
	result.version = VERSION
	result.chapter = clampi(int(result.chapter), 0, 6)
	for array_key in ["clues_found", "important_items", "endings_seen"]:
		if result[array_key] is not Array:
			result[array_key] = []
	for dictionary_key in ["important_choices", "relationships", "flags"]:
		if result[dictionary_key] is not Dictionary:
			result[dictionary_key] = {}
	return result

static func apply_choice(state: Dictionary, npc_id: String, option: Dictionary) -> void:
	state.important_choices[npc_id] = String(option.get("id", ""))
	var effects: Dictionary = option.get("effects", {})
	for flag_name in effects.get("flags", []):
		state.flags[String(flag_name)] = true
	for flag_name in effects.get("clear_flags", []):
		state.flags.erase(String(flag_name))
	for item_name in effects.get("items", []):
		_append_unique(state.important_items, String(item_name))
	for clue_name in effects.get("clues", []):
		_append_unique(state.clues_found, String(clue_name))
	var relationship_effects: Dictionary = effects.get("relationships", {})
	for target_id in relationship_effects:
		var changes: Dictionary = relationship_effects[target_id]
		for relation_key in changes:
			change_relationship(state, String(target_id), String(relation_key), int(changes[relation_key]))

static func record_victory(state: Dictionary, npc_data: Dictionary, region_index: int) -> void:
	var npc_id := String(npc_data.get("id", ""))
	_append_unique(state.clues_found, String(npc_data.get("clue_id", "clue_%s" % npc_id)))
	change_relationship(state, npc_id, "respect", 1)
	state.flags["met_%s" % npc_id] = true
	state.chapter = maxi(int(state.chapter), clampi(region_index + 1, 0, 6))
	if npc_id == "n59":
		state.miguel_truth_known = true

static func change_relationship(state: Dictionary, npc_id: String, axis: String, amount: int) -> void:
	if not RELATION_KEYS.has(axis):
		return
	if not state.relationships.has(npc_id) or state.relationships[npc_id] is not Dictionary:
		state.relationships[npc_id] = {}
	var relation: Dictionary = state.relationships[npc_id]
	relation[axis] = clampi(int(relation.get(axis, 0)) + amount, -5, 5)

static func relationship(state: Dictionary, npc_id: String, axis: String) -> int:
	return int(state.get("relationships", {}).get(npc_id, {}).get(axis, 0))

static func has_flag(state: Dictionary, flag_name: String) -> bool:
	return bool(state.get("flags", {}).get(flag_name, false))

static func choice_for(state: Dictionary, npc_id: String) -> String:
	return String(state.get("important_choices", {}).get(npc_id, ""))

static func resolve_ending(state: Dictionary) -> String:
	var ending := "champion"
	var final_choice := choice_for(state, "n59")
	var secret_ready: bool = state.clues_found.size() >= 56 \
		and has_flag(state, "kept_miguel_letter") \
		and has_flag(state, "infiltrated_underworld") \
		and has_flag(state, "protected_witnesses") \
		and has_flag(state, "preserved_testimonies") \
		and has_flag(state, "faced_miguel_honestly")
	if secret_ready and final_choice == "listen_before_deciding":
		ending = "last_shot"
	elif final_choice == "take_control":
		ending = "traitor" if has_flag(state, "accepted_conspiracy_deal") else "new_owner"
	elif final_choice == "protect_people":
		ending = "silence"
	elif final_choice == "leave_the_circuit":
		ending = "truth"
	elif has_flag(state, "sacrificed_reputation"):
		ending = "sacrifice"
	state.ending = ending
	_append_unique(state.endings_seen, ending)
	return ending

static func ending_definition(ending_id: String) -> Dictionary:
	return ENDINGS.get(ending_id, ENDINGS.champion)

static func reset_campaign(state: Dictionary) -> Dictionary:
	var fresh := defaults()
	fresh.endings_seen = state.get("endings_seen", []).duplicate()
	return fresh

static func _append_unique(values: Array, value: String) -> void:
	if not value.is_empty() and not values.has(value):
		values.append(value)
