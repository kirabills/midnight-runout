class_name MissionEligibility
extends RefCounted
## Política pura de acesso às missões. Não consulta a SceneTree e só é avaliada
## na criação de uma rotação ou no recebimento de um evento confirmado.

const SUPPORTED_ACTIVITIES: Array[String] = [
	"quick_match",
	"story_match",
	"league_match",
	"tournament_match",
	"nine_ball",
	"ten_ball",
	"odd_even",
	"mode_61",
	"time_attack",
	"precision",
	"trick_shot",
	"arcade",
	"lucky_ball",
	"challenge",
]

static func available_activities(activity_override: Variant = null) -> Array[String]:
	# Todos estes caminhos são jogáveis desde o início na implementação atual.
	# O parâmetro existe para testes de perfis e para futuros bloqueios reais, sem
	# acoplar MissionManager à UI ou ao app.gd.
	if not activity_override is Array:
		return SUPPORTED_ACTIVITIES.duplicate()
	var result: Array[String] = []
	for value: Variant in activity_override:
		var activity := String(value)
		if SUPPORTED_ACTIVITIES.has(activity) and not result.has(activity):
			result.append(activity)
	return result

static func is_supported_activity(activity: String) -> bool:
	return SUPPORTED_ACTIVITIES.has(activity)

static func is_definition_eligible(definition: Dictionary, activities: Array[String]) -> bool:
	var requirements: Dictionary = definition.get("requirements", {})
	if requirements.has("activity_in") and not _has_any_available(Array(requirements.activity_in), activities):
		return false
	if requirements.has("game_mode_in") and not _has_any_available(Array(requirements.game_mode_in), activities):
		return false
	if requirements.has("collect"):
		for value: Variant in Array(requirements.collect):
			if not activities.has(String(value)):
				return false
	return true

static func is_universal(definition: Dictionary) -> bool:
	var requirements: Dictionary = definition.get("requirements", {})
	return not requirements.has("activity_in") and not requirements.has("game_mode_in") and not requirements.has("collect")

static func filter_definitions(definitions: Array[Dictionary], activities: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for definition: Dictionary in definitions:
		if is_definition_eligible(definition, activities):
			result.append(definition)
	return result

static func signature(activities: Array[String]) -> String:
	var normalized := activities.duplicate()
	normalized.sort()
	return "activities:" + ",".join(normalized)

static func _has_any_available(required: Array, activities: Array[String]) -> bool:
	for value: Variant in required:
		if activities.has(String(value)):
			return true
	return false
