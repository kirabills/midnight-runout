class_name EventReward
extends Resource
## Recompensa orientada a dados. Bundles contêm outras recompensas em `items`.

@export var reward_id: String = ""
@export var reward_type: StringName = &""
@export_range(0, 100000000, 1) var amount: int = 0
@export var item_id: String = ""
@export var label: String = ""
@export var items: Array[Dictionary] = []
@export var metadata: Dictionary = {}

static func from_dictionary(source: Dictionary) -> EventReward:
	var result := EventReward.new()
	result.reward_id = String(source.get("reward_id", "")).strip_edges()
	result.reward_type = StringName(String(source.get("reward_type", "")).to_snake_case())
	result.amount = maxi(0, int(source.get("amount", 0)))
	result.item_id = String(source.get("item_id", "")).strip_edges()
	result.label = String(source.get("label", result.reward_id))
	for item_value: Variant in Array(source.get("items", [])):
		if item_value is Dictionary:
			result.items.append(Dictionary(item_value).duplicate(true))
	result.metadata = Dictionary(source.get("metadata", {})).duplicate(true)
	return result

func is_valid() -> bool:
	if reward_id.is_empty() or reward_type.is_empty():
		return false
	if reward_type == &"bundle":
		return not items.is_empty()
	return amount > 0 or not item_id.is_empty()

func to_dictionary() -> Dictionary:
	return {
		"reward_id":reward_id,
		"reward_type":String(reward_type),
		"amount":amount,
		"item_id":item_id,
		"label":label,
		"items":items.duplicate(true),
		"metadata":metadata.duplicate(true),
	}
