class_name EventChallenge
extends Resource
## Definição imutável de um objetivo pertencente a um evento.

@export var challenge_id: String = ""
@export var event_id: String = ""
@export var title: String = ""
@export_multiline var description: String = ""
@export var type: StringName = &""
@export_range(1, 1000000, 1) var target: int = 1
@export var reward_id: String = ""
@export var metadata: Dictionary = {}

static func from_dictionary(source: Dictionary, owner_event_id: String) -> EventChallenge:
	var result := EventChallenge.new()
	result.challenge_id = String(source.get("challenge_id", "")).strip_edges()
	result.event_id = owner_event_id
	result.title = String(source.get("title", result.challenge_id))
	result.description = String(source.get("description", ""))
	result.type = StringName(String(source.get("type", "")).to_snake_case())
	result.target = maxi(1, int(source.get("target", 1)))
	result.reward_id = String(source.get("reward_id", "")).strip_edges()
	result.metadata = Dictionary(source.get("metadata", {})).duplicate(true)
	return result

func is_valid() -> bool:
	return not challenge_id.is_empty() and not event_id.is_empty() and not type.is_empty() and target > 0

func to_dictionary() -> Dictionary:
	return {
		"challenge_id":challenge_id,
		"event_id":event_id,
		"title":title,
		"description":description,
		"type":String(type),
		"target":target,
		"reward_id":reward_id,
		"metadata":metadata.duplicate(true),
	}
