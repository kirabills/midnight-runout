class_name LocalEventProgressProvider
extends "res://systems/events/providers/event_progress_provider.gd"
## Persistência offline no save transacional já usado pelo jogo.

func load_root() -> Dictionary:
	var value: Variant = SaveService.data.get("events", {})
	return value if value is Dictionary else {}

func store_root(root: Dictionary, persist: bool = true) -> bool:
	SaveService.data["events"] = root
	return SaveService.save_now() if persist else true

func source_name() -> String:
	return "local_save"
