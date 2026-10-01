class_name EventDefinition
extends Resource
## Configuração completa de um evento, independente da origem dos dados.

const SUPPORTED_TYPES: Array[StringName] = [
	&"seasonal", &"challenge", &"tournament", &"community", &"bonus", &"special_mode",
]

@export var event_id: String = ""
@export_range(1, 1000000, 1) var version: int = 1
@export var name: String = ""
@export_multiline var description: String = ""
@export_file var banner: String = ""
@export_file var icon: String = ""
@export var start_time: int = 0
@export var end_time: int = 0
@export var enabled: bool = true
@export var priority: int = 0
@export var event_type: StringName = &"seasonal"
@export var theme: Dictionary = {}
@export var rules: Dictionary = {}
@export var challenges: Array[EventChallenge] = []
@export var rewards: Array[EventReward] = []
@export var modifiers: Dictionary = {}
@export var metadata: Dictionary = {}

static func from_dictionary(source: Dictionary) -> EventDefinition:
	var result := EventDefinition.new()
	result.event_id = String(source.get("event_id", "")).strip_edges()
	result.version = maxi(1, int(source.get("version", 1)))
	result.name = String(source.get("name", result.event_id))
	result.description = String(source.get("description", ""))
	result.banner = String(source.get("banner", ""))
	result.icon = String(source.get("icon", ""))
	result.start_time = _parse_timestamp(source.get("start_time", 0))
	result.end_time = _parse_timestamp(source.get("end_time", 0))
	result.enabled = bool(source.get("enabled", true))
	result.priority = int(source.get("priority", 0))
	result.event_type = StringName(String(source.get("event_type", "seasonal")).to_snake_case())
	result.theme = Dictionary(source.get("theme", {})).duplicate(true)
	result.rules = Dictionary(source.get("rules", {})).duplicate(true)
	result.modifiers = Dictionary(source.get("modifiers", {})).duplicate(true)
	result.metadata = Dictionary(source.get("metadata", {})).duplicate(true)
	for challenge_value: Variant in Array(source.get("challenges", [])):
		if challenge_value is Dictionary:
			result.challenges.append(EventChallenge.from_dictionary(Dictionary(challenge_value), result.event_id))
	for reward_value: Variant in Array(source.get("rewards", [])):
		if reward_value is Dictionary:
			result.rewards.append(EventReward.from_dictionary(Dictionary(reward_value)))
	return result

static func _parse_timestamp(value: Variant) -> int:
	if value is int or value is float:
		return int(value)
	var text := String(value).strip_edges()
	if text.is_empty():
		return 0
	return int(Time.get_unix_time_from_datetime_string(text))

func validation_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	var schedule: Dictionary = rules.get("schedule", {})
	var schedule_type := String(schedule.get("type", "fixed"))
	if event_id.is_empty():
		errors.append("event_id ausente")
	if name.is_empty():
		errors.append("name ausente em %s" % event_id)
	if start_time <= 0 or (end_time > 0 and end_time <= start_time):
		errors.append("intervalo inválido em %s" % event_id)
	if schedule_type == "weekly":
		var weekday := int(schedule.get("weekday", -1))
		var start_minute := int(schedule.get("start_minute", -1))
		var end_minute := int(schedule.get("end_minute", -1))
		if weekday < 0 or weekday > 6:
			errors.append("dia semanal inválido em %s" % event_id)
		if start_minute < 0 or end_minute > 1440 or end_minute <= start_minute:
			errors.append("janela semanal inválida em %s" % event_id)
	var challenge_ids: Dictionary = {}
	for challenge: EventChallenge in challenges:
		if not challenge.is_valid():
			errors.append("desafio inválido em %s" % event_id)
		elif challenge_ids.has(challenge.challenge_id):
			errors.append("challenge_id duplicado: %s" % challenge.challenge_id)
		challenge_ids[challenge.challenge_id] = true
	var reward_ids: Dictionary = {}
	for reward: EventReward in rewards:
		if not reward.is_valid():
			errors.append("recompensa inválida em %s" % event_id)
		elif reward_ids.has(reward.reward_id):
			errors.append("reward_id duplicado: %s" % reward.reward_id)
		reward_ids[reward.reward_id] = true
	return errors

func challenge_by_id(challenge_id: String) -> EventChallenge:
	for challenge: EventChallenge in challenges:
		if challenge.challenge_id == challenge_id:
			return challenge
	return null

func reward_by_id(reward_id: String) -> EventReward:
	for reward: EventReward in rewards:
		if reward.reward_id == reward_id:
			return reward
	return null
