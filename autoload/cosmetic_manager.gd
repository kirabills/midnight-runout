extends Node

signal cosmetics_changed

const STATE_VERSION := 1

var state: Dictionary = {}
var persistence_enabled := true

func _ready() -> void:
	_connect_profile_reload()
	var saved: Variant = SaveService.data.get("cosmetics", {})
	var original: Dictionary = Dictionary(saved).duplicate(true) if saved is Dictionary else {}
	state = normalize(saved if saved is Dictionary else {})
	SaveService.data["cosmetics"] = state
	refresh_unlocks(false)
	if persistence_enabled and original != state:
		SaveService.save_now()

func _connect_profile_reload() -> void:
	if not is_inside_tree():
		return
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	var callback := Callable(self, "_reload_from_profile")
	if profile_manager != null and not profile_manager.is_connected(&"runtime_profile_applied", callback):
		profile_manager.connect(&"runtime_profile_applied", callback)

func _reload_from_profile(_game_state: Dictionary) -> void:
	var saved: Variant = SaveService.data.get("cosmetics", {})
	state = normalize(saved if saved is Dictionary else {})
	SaveService.data["cosmetics"] = state
	refresh_unlocks(false)
	cosmetics_changed.emit()

func normalize(value: Dictionary) -> Dictionary:
	var result := CosmeticData.defaults()
	if value.get("owned") is Array:
		result.owned = _valid_owned(Array(value.owned))
	for default_id in CosmeticData.DEFAULT_OWNED:
		if not result.owned.has(default_id):
			result.owned.append(default_id)
	if value.get("equipped") is Dictionary:
		for slot in CosmeticData.DEFAULT_EQUIPPED:
			var item_id := String(Dictionary(value.equipped).get(slot, result.equipped[slot]))
			if result.owned.has(item_id) and CosmeticData.category_for_item(item_id) == String(slot):
				result.equipped[slot] = item_id
	result.effects_enabled = bool(value.get("effects_enabled", true))
	var quality := String(value.get("quality", "auto"))
	result.quality = quality if quality in ["auto", "low", "medium", "high", "ultra"] else "auto"
	result.completed_sets = Array(value.get("completed_sets", [])).duplicate()
	result.version = STATE_VERSION
	_update_completed_sets(result)
	return result

func is_owned(item_id: String) -> bool:
	return state.get("owned", []).has(item_id)

func is_equipped(item_id: String) -> bool:
	var category := CosmeticData.category_for_item(item_id)
	return not category.is_empty() and String(Dictionary(state.get("equipped", {})).get(category, "")) == item_id

func can_unlock(item_data: Dictionary) -> bool:
	var requirement: Dictionary = item_data.get("unlock", {})
	var requirement_type := String(requirement.get("type", ""))
	match requirement_type:
		"", "default": return requirement_type == "default"
		"xp": return int(Dictionary(SaveService.data.get("progression", {})).get("total_xp", SaveService.data.get("xp", 0))) >= int(requirement.get("value", 0))
		"wins": return int(SaveService.data.get("wins", 0)) >= int(requirement.get("value", 0))
		"balls": return int(SaveService.data.get("balls_pocketed", 0)) >= int(requirement.get("value", 0))
		"career_rank": return int(Dictionary(Dictionary(SaveService.data.get("career", {})).get("ranking", {})).get("position", 999)) <= int(requirement.get("value", 1))
		_: return false

func refresh_unlocks(persist: bool = true) -> Array[String]:
	var unlocked: Array[String] = []
	for item_data in CosmeticData.ITEMS:
		var item_id := String(item_data.id)
		if is_owned(item_id):
			continue
		var requirement_type := String(Dictionary(item_data.get("unlock", {})).get("type", ""))
		if not requirement_type.is_empty() and can_unlock(item_data):
			state.owned.append(item_id)
			unlocked.append(item_id)
	_update_completed_sets(state)
	if persist and not unlocked.is_empty():
		_persist_changed()
	return unlocked

func purchase(item_id: String) -> Dictionary:
	var item_data := CosmeticData.item(item_id)
	if item_data.is_empty():
		return {"ok":false, "reason":"Cosmético inválido"}
	if is_owned(item_id):
		return {"ok":true, "already_owned":true}
	var requirement: Dictionary = item_data.get("unlock", {})
	if not String(requirement.get("type", "")).is_empty():
		return {"ok":false, "reason":String(requirement.get("label", "Requisito não concluído"))}
	var price := maxi(0, int(item_data.get("price", 0)))
	if String(item_data.get("currency", "coins")) != "coins":
		return {"ok":false, "reason":"Disponível somente por conquista"}
	if int(SaveService.data.get("coins", 0)) < price:
		return {"ok":false, "reason":"Moedas insuficientes"}
	if persistence_enabled:
		if not SaveService.spend_coins(price, false):
			return {"ok":false, "reason":"Não foi possível registrar o gasto"}
	else:
		SaveService.data.coins = int(SaveService.data.coins) - price
	state.owned.append(item_id)
	if persistence_enabled:
		SaveService.record_inventory_change(item_id, 1, true, "SHOP", false)
	_update_completed_sets(state)
	_persist_changed()
	return {"ok":true, "price":price, "item":item_data}

func grant(item_id: String, persist: bool = true) -> bool:
	if item_id.is_empty() or CosmeticData.item(item_id).is_empty():
		return false
	if not is_owned(item_id):
		state.owned.append(item_id)
		_update_completed_sets(state)
		if persist:
			_persist_changed()
	return true

func equip(item_id: String) -> bool:
	if not is_owned(item_id):
		return false
	var category := CosmeticData.category_for_item(item_id)
	if not CosmeticData.DEFAULT_EQUIPPED.has(category):
		return false
	state.equipped[category] = item_id
	_persist_changed()
	return true

func set_effects_enabled(enabled: bool) -> void:
	if bool(state.get("effects_enabled", true)) == enabled:
		return
	state.effects_enabled = enabled
	_persist_changed()

func set_quality(value: String) -> void:
	if value not in ["auto", "low", "medium", "high", "ultra"] or String(state.get("quality", "auto")) == value:
		return
	state.quality = value
	_persist_changed()

func effect_quality(graphics_quality: StringName = &"auto") -> StringName:
	if not bool(state.get("effects_enabled", true)):
		return &"off"
	var selected := StringName(state.get("quality", "auto"))
	return resolve_effect_quality(selected, graphics_quality, OS.has_feature("android"))

static func resolve_effect_quality(selected: StringName, graphics_quality: StringName, android_device: bool) -> StringName:
	var safe_selected := selected if selected in [&"auto", &"low", &"medium", &"high", &"ultra"] else &"auto"
	var safe_graphics := graphics_quality if graphics_quality in [&"auto", &"low", &"medium", &"high"] else &"auto"
	if not android_device:
		return (&"medium" if safe_graphics == &"auto" else safe_graphics) if safe_selected == &"auto" else safe_selected
	var android_cap: StringName = &"low"
	if safe_graphics == &"medium":
		android_cap = &"medium"
	elif safe_graphics == &"high":
		android_cap = &"high"
	var resolved := android_cap if safe_selected == &"auto" else safe_selected
	return android_cap if _effect_quality_rank(resolved) > _effect_quality_rank(android_cap) else resolved

static func _effect_quality_rank(value: StringName) -> int:
	match value:
		&"low": return 1
		&"medium": return 2
		&"high": return 3
		&"ultra": return 4
		_: return 0

func match_loadout() -> Dictionary:
	var loadout := {"ids":Dictionary(state.get("equipped", {})).duplicate(true)}
	for slot in CosmeticData.DEFAULT_EQUIPPED:
		var item_id := String(Dictionary(state.get("equipped", {})).get(slot, CosmeticData.DEFAULT_EQUIPPED[slot]))
		loadout[slot] = CosmeticData.item(item_id).duplicate(true)
	return loadout

func set_progress(set_id: String) -> Dictionary:
	for set_data in CosmeticData.SETS:
		if String(set_data.id) != set_id:
			continue
		var owned_count := 0
		for item_id in set_data.items:
			owned_count += 1 if is_owned(String(item_id)) else 0
		var cue_id := String(set_data.get("cue_id", ""))
		if not cue_id.is_empty() and Array(SaveService.data.get("unlocked_cues", [])).has(cue_id):
			owned_count += 1
		var total := Array(set_data.items).size() + (1 if not cue_id.is_empty() else 0)
		return {"owned":owned_count, "total":total, "complete":owned_count == total, "name":String(set_data.name), "cue_id":cue_id}
	return {}

func _valid_owned(values: Array) -> Array[String]:
	var result: Array[String] = []
	for value in values:
		var item_id := String(value)
		if not item_id.is_empty() and not CosmeticData.item(item_id).is_empty() and not result.has(item_id):
			result.append(item_id)
	return result

func _update_completed_sets(target: Dictionary) -> void:
	var completed: Array = []
	var owned: Array = target.get("owned", [])
	for set_data in CosmeticData.SETS:
		var complete := true
		var cue_id := String(set_data.get("cue_id", ""))
		if not cue_id.is_empty() and not Array(SaveService.data.get("unlocked_cues", [])).has(cue_id):
			complete = false
		for item_id in set_data.items:
			if not owned.has(String(item_id)):
				complete = false
				break
		if complete:
			completed.append(String(set_data.id))
	target.completed_sets = completed

func _persist_changed() -> void:
	_persist()
	cosmetics_changed.emit()

func _persist() -> void:
	if not persistence_enabled:
		return
	SaveService.data.cosmetics = state
	SaveService.save_now()
