extends Node

signal state_changed(snapshot: Dictionary)
signal run_started(snapshot: Dictionary)
signal run_ended(snapshot: Dictionary)
signal challenge_selected(challenge: Dictionary)
signal challenge_completed(result: Dictionary)

var state: Dictionary = {}
var persistence_enabled := true

func _ready() -> void:
	_connect_profile_reload()
	state = ChallengeSaveData.normalize(SaveService.data.get("challenge_mode", {}))
	_sync(false)

func _connect_profile_reload() -> void:
	if not is_inside_tree():
		return
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	var callback := Callable(self, "_reload_from_profile")
	if profile_manager != null and not profile_manager.is_connected(&"runtime_profile_applied", callback):
		profile_manager.connect(&"runtime_profile_applied", callback)

func _reload_from_profile(_game_state: Dictionary) -> void:
	state = ChallengeSaveData.normalize(SaveService.data.get("challenge_mode", {}))
	_sync(false)
	state_changed.emit(snapshot())

func reset_for_tests() -> void:
	state = ChallengeSaveData.defaults()
	_sync(false)

func snapshot() -> Dictionary:
	return state.duplicate(true)

func has_active_run() -> bool:
	return bool(Dictionary(state.get("run", {})).get("active", false))

func start_run(seed_value: int = 0, start_sector: int = 1) -> Dictionary:
	var meta: Dictionary = state.get("meta", {})
	meta["run_counter"] = int(meta.get("run_counter", 0)) + 1
	var actual_seed: int = seed_value
	if actual_seed == 0:
		actual_seed = absi(hash("%d:%d:%d" % [Time.get_unix_time_from_system(), Time.get_ticks_msec(), int(meta.run_counter)]))
	var sector: int = maxi(1, start_sector)
	var map_data: Dictionary = ChallengeMapGenerator.generate(actual_seed, sector, meta.get("recent_signatures", []))
	state["run"] = {
		"active":true,
		"id":"run:%d:%d" % [actual_seed, int(meta.run_counter)],
		"seed":actual_seed,
		"sector":sector,
		"floor":0,
		"score":0,
		"stars":0,
		"breath":ChallengeSaveData.MAX_BREATH,
		"max_breath":ChallengeSaveData.MAX_BREATH,
		"failed_attempts":0,
		"completed":[],
		"current_node":"",
		"map":map_data,
	}
	state["meta"] = meta
	_sync()
	run_started.emit(snapshot())
	state_changed.emit(snapshot())
	return current_run()

func resume_or_start() -> Dictionary:
	return current_run() if has_active_run() else start_checkpoint_run()

func start_checkpoint_run(seed_value: int = 0) -> Dictionary:
	var checkpoint: int = maxi(1, int(Dictionary(state.get("meta", {})).get("checkpoint_sector", 1)))
	return start_run(seed_value, checkpoint)

func current_run() -> Dictionary:
	return Dictionary(state.get("run", {})).duplicate(true)

func current_challenge() -> Dictionary:
	var run: Dictionary = state.get("run", {})
	return _challenge_for_node(String(run.get("current_node", "")))

func available_node_ids() -> Array[String]:
	var run: Dictionary = state.get("run", {})
	var map_data: Dictionary = run.get("map", {})
	var completed: Array = run.get("completed", [])
	var result: Array[String] = []
	var frontier_layer := 0
	for completed_id_value: Variant in completed:
		var completed_node: Dictionary = _node(String(completed_id_value))
		if not completed_node.is_empty():
			frontier_layer = maxi(frontier_layer, int(completed_node.get("layer", -1)) + 1)
	for node_value: Variant in map_data.get("nodes", []):
		if not node_value is Dictionary:
			continue
		var node: Dictionary = node_value
		var node_id: String = String(node.get("id", ""))
		if completed.has(node_id):
			continue
		if int(node.get("layer", -1)) != frontier_layer:
			continue
		if int(node.get("layer", -1)) == 0:
			result.append(node_id)
			continue
		for edge_value: Variant in map_data.get("edges", []):
			if edge_value is Array and edge_value.size() == 2 and String(edge_value[1]) == node_id and completed.has(String(edge_value[0])):
				result.append(node_id)
				break
	return result

func node_state(node_id: String) -> String:
	var run: Dictionary = state.get("run", {})
	if Array(run.get("completed", [])).has(node_id):
		return "completed"
	if available_node_ids().has(node_id):
		return "available"
	var target: Dictionary = _node(node_id)
	for completed_id_value: Variant in Array(run.get("completed", [])):
		var completed_node: Dictionary = _node(String(completed_id_value))
		if not target.is_empty() and not completed_node.is_empty() and int(target.get("layer", 0)) <= int(completed_node.get("layer", -1)):
			return "skipped"
	return "locked"

func select_node(node_id: String) -> Dictionary:
	if not has_active_run() or not available_node_ids().has(node_id):
		return {}
	var node: Dictionary = _node(node_id)
	if node.is_empty():
		return {}
	if String(node.get("kind", "")) == "recovery":
		return collect_recovery_node(node_id)
	if String(node.get("kind", "")) == "reward":
		return collect_reward_node(node_id)
	var run: Dictionary = state.run
	run["current_node"] = node_id
	state["run"] = run
	_sync()
	var challenge: Dictionary = Dictionary(node.get("challenge", {})).duplicate(true)
	challenge["node_id"] = node_id
	challenge_selected.emit(challenge)
	return challenge

func collect_reward_node(node_id: String) -> Dictionary:
	if not available_node_ids().has(node_id):
		return {"ok":false, "reason":"node_unavailable"}
	var run: Dictionary = state.run
	var amount: int = 20 + int(run.get("sector", 1)) * 5
	var transaction_id := "%s:%s:reward" % [String(run.id), node_id]
	_complete_node(node_id)
	_sync(false)
	SaveService.grant_coins(amount, "challenge_reward", transaction_id)
	_sync()
	var result := {"ok":true, "reward_node":true, "coins":amount, "node_id":node_id}
	challenge_completed.emit(result)
	state_changed.emit(snapshot())
	return result

func collect_recovery_node(node_id: String) -> Dictionary:
	if not available_node_ids().has(node_id):
		return {"ok":false, "reason":"node_unavailable"}
	var run: Dictionary = state.run
	var previous_breath: int = int(run.get("breath", ChallengeSaveData.MAX_BREATH))
	var maximum: int = int(run.get("max_breath", ChallengeSaveData.MAX_BREATH))
	run["breath"] = mini(maximum, previous_breath + 1)
	state["run"] = run
	_complete_node(node_id)
	_sync()
	var result := {
		"ok":true,
		"recovery_node":true,
		"restored":int(run.get("breath", previous_breath)) - previous_breath,
		"breath":int(run.get("breath", previous_breath)),
		"node_id":node_id,
	}
	challenge_completed.emit(result)
	state_changed.emit(snapshot())
	return result

func complete_current(performance: Dictionary) -> Dictionary:
	var run: Dictionary = state.get("run", {})
	var node_id: String = String(run.get("current_node", ""))
	var challenge: Dictionary = current_challenge()
	if node_id.is_empty() or challenge.is_empty():
		return {"ok":false, "reason":"missing_challenge"}
	var scoring: Dictionary = ChallengeScore.evaluate(challenge, performance)
	var success: bool = bool(performance.get("success", false))
	var result: Dictionary = {
		"ok":true, "success":success, "node_id":node_id,
		"stars":int(scoring.stars), "score":int(scoring.score),
		"mastery":float(scoring.get("mastery", 0.0)),
		"feedback":String(scoring.get("feedback", "")),
		"coins":0, "xp":0, "sector_advanced":false, "run_ended":false,
	}
	_record_attempt(challenge, performance, success)
	if success:
		var reward: Dictionary = challenge.get("reward", {})
		var stars: int = int(scoring.stars)
		var coins: int = roundi(int(reward.get("coins", 0)) * (0.8 + stars * 0.2))
		var xp: int = roundi(int(reward.get("xp", 0)) * (0.85 + stars * 0.15))
		var event_id := "%s:%s" % [String(run.id), node_id]
		_complete_node(node_id)
		run = state.run
		run["score"] = int(run.get("score", 0)) + int(scoring.score)
		run["stars"] = int(run.get("stars", 0)) + stars
		run["floor"] = int(run.get("floor", 0)) + 1
		state["run"] = run
		_record_success(challenge, result)
		result["coins"] = coins
		result["xp"] = xp
		if String(challenge.get("kind", "")) == "boss":
			run = state.run
			run["score"] = int(run.get("score", 0)) + int(run.get("breath", 0)) * 50
			state["run"] = run
			var milestone_items: Dictionary = {1:"trajectory_neon", 3:"pocket_stars", 5:"table_neon", 8:"trajectory_gold"}
			var completed_sector: int = int(challenge.get("sector", 1))
			if milestone_items.has(completed_sector):
				var item_id: String = String(milestone_items[completed_sector])
				if CosmeticManager.grant(item_id, false):
					result["cosmetic"] = item_id
			_advance_sector()
			result["sector_advanced"] = true
		_sync(false)
		SaveService.grant_coins(coins, "challenge_mode", "challenge-coins:%s" % event_id)
		ProgressionManager.award_bonus_xp("Desafio infinito", xp, "challenge-xp:%s" % event_id)
	else:
		run = state.run
		var breath: int = maxi(0, int(run.get("breath", ChallengeSaveData.MAX_BREATH)) - 1)
		run["breath"] = breath
		run["failed_attempts"] = int(run.get("failed_attempts", 0)) + 1
		state["run"] = run
		result["breath"] = breath
		result["retry_available"] = breath > 0
		if breath <= 0:
			_end_run()
			result["run_ended"] = true
	_sync()
	challenge_completed.emit(result.duplicate(true))
	state_changed.emit(snapshot())
	return result

func abandon_run() -> void:
	if not has_active_run():
		return
	_end_run()
	_sync()
	state_changed.emit(snapshot())

func regenerate_current_sector() -> Dictionary:
	if not has_active_run():
		return {}
	var run: Dictionary = state.run
	run["seed"] = int(run.seed) + 1
	run["completed"] = []
	run["current_node"] = ""
	run["map"] = ChallengeMapGenerator.generate(int(run.seed), int(run.sector), Dictionary(state.meta).get("recent_signatures", []))
	state["run"] = run
	_sync()
	state_changed.emit(snapshot())
	return run.map

func debug_generate_batch(count: int, base_seed: int = 9137) -> Dictionary:
	var requested: int = clampi(count, 1, 10000)
	var started_at: int = Time.get_ticks_usec()
	var invalid := 0
	var fallbacks := 0
	var signatures: Dictionary = {}
	var semantic_keys: Dictionary = {}
	var families: Dictionary = {}
	var routes: Dictionary = {}
	for index in range(requested):
		var sector: int = 1 + floori(float(index) / 32.0)
		var layer: int = posmod(index, 7)
		var kind := "boss" if layer == 6 else ("elite" if layer == 4 else "challenge")
		var challenge: Dictionary = ProceduralChallengeGenerator.generate(base_seed + index * 31, sector, layer, kind)
		var validation: Dictionary = ChallengeValidator.validate(challenge)
		if not bool(validation.get("valid", false)):
			invalid += 1
		fallbacks += 1 if int(challenge.get("generation_attempt", 0)) >= ProceduralChallengeGenerator.MAX_GENERATION_ATTEMPTS else 0
		signatures[String(challenge.get("signature", ""))] = true
		semantic_keys[String(challenge.get("semantic_key", ""))] = true
		var family_id: String = String(challenge.get("family_id", "unknown"))
		families[family_id] = int(families.get(family_id, 0)) + 1
		var route_id: String = String(challenge.get("route_id", "unknown"))
		routes[route_id] = int(routes.get(route_id, 0)) + 1
	var elapsed_ms: float = float(Time.get_ticks_usec() - started_at) / 1000.0
	return {
		"requested":requested,
		"invalid":invalid,
		"fallbacks":fallbacks,
		"unique_signatures":signatures.size(),
		"unique_semantic_keys":semantic_keys.size(),
		"families":families,
		"routes":routes,
		"elapsed_ms":snappedf(elapsed_ms, 0.01),
		"average_ms":snappedf(elapsed_ms / float(requested), 0.001),
	}

func _node(node_id: String) -> Dictionary:
	for node_value: Variant in Dictionary(state.get("run", {})).get("map", {}).get("nodes", []):
		if node_value is Dictionary and String(Dictionary(node_value).get("id", "")) == node_id:
			return Dictionary(node_value).duplicate(true)
	return {}

func _challenge_for_node(node_id: String) -> Dictionary:
	var node: Dictionary = _node(node_id)
	if node.is_empty():
		return {}
	var challenge: Dictionary = Dictionary(node.get("challenge", {})).duplicate(true)
	challenge["node_id"] = node_id
	return challenge

func _complete_node(node_id: String) -> void:
	var run: Dictionary = state.run
	var completed: Array = run.get("completed", [])
	if not completed.has(node_id):
		completed.append(node_id)
	run["completed"] = completed
	run["current_node"] = ""
	state["run"] = run

func _record_success(challenge: Dictionary, result: Dictionary) -> void:
	var meta: Dictionary = state.meta
	var run: Dictionary = state.run
	meta["best_floor"] = maxi(int(meta.get("best_floor", 0)), int(run.get("floor", 0)))
	meta["best_score"] = maxi(int(meta.get("best_score", 0)), int(run.get("score", 0)))
	meta["best_sector"] = maxi(int(meta.get("best_sector", 0)), int(run.get("sector", 1)))
	meta["total_challenges"] = int(meta.get("total_challenges", 0)) + 1
	meta["perfect_challenges"] = int(meta.get("perfect_challenges", 0)) + (1 if int(result.get("stars", 0)) == 3 else 0)
	meta["total_stars"] = int(meta.get("total_stars", 0)) + int(result.get("stars", 0))
	var signatures: Array = meta.get("recent_signatures", [])
	signatures.append(String(challenge.get("signature", "")))
	if signatures.size() > ChallengeSaveData.RECENT_SIGNATURE_LIMIT:
		signatures.pop_front()
	meta["recent_signatures"] = signatures
	var records: Array = meta.get("records", [])
	records.push_front({
		"seed":int(challenge.get("seed", 0)),
		"type":String(challenge.get("type", "")),
		"family_id":String(challenge.get("family_id", challenge.get("type", ""))),
		"route_id":String(challenge.get("route_id", "control")),
		"signature":String(challenge.get("signature", "")),
		"stars":int(result.get("stars", 0)),
		"score":int(result.get("score", 0)),
		"timestamp":int(Time.get_unix_time_from_system()),
	})
	if records.size() > ChallengeSaveData.RECORD_LIMIT:
		records.resize(ChallengeSaveData.RECORD_LIMIT)
	meta["records"] = records
	state["meta"] = meta

func _record_attempt(challenge: Dictionary, performance: Dictionary, success: bool) -> void:
	var meta: Dictionary = state.meta
	var family_id: String = String(challenge.get("family_id", challenge.get("type", "precision")))
	var family_stats: Dictionary = meta.get("family_stats", {})
	var family: Dictionary = Dictionary(family_stats.get(family_id, {})).duplicate(true)
	family["attempts"] = int(family.get("attempts", 0)) + 1
	family["successes"] = int(family.get("successes", 0)) + (1 if success else 0)
	family["failures"] = int(family.get("failures", 0)) + (0 if success else 1)
	family["elapsed"] = snappedf(float(family.get("elapsed", 0.0)) + maxf(0.0, float(performance.get("elapsed", 0.0))), 0.01)
	family_stats[family_id] = family
	meta["family_stats"] = family_stats
	var route_id: String = String(challenge.get("route_id", "control"))
	var route_stats: Dictionary = meta.get("route_stats", {})
	var route: Dictionary = Dictionary(route_stats.get(route_id, {})).duplicate(true)
	route["attempts"] = int(route.get("attempts", 0)) + 1
	route["successes"] = int(route.get("successes", 0)) + (1 if success else 0)
	route_stats[route_id] = route
	meta["route_stats"] = route_stats
	if not success:
		meta["last_failure_reason"] = String(performance.get("failure_reason", "Objetivo não concluído.")).left(180)
	state["meta"] = meta

func _advance_sector() -> void:
	var run: Dictionary = state.run
	run["sector"] = int(run.get("sector", 1)) + 1
	run["completed"] = []
	run["current_node"] = ""
	run["map"] = ChallengeMapGenerator.generate(int(run.seed), int(run.sector), Dictionary(state.meta).get("recent_signatures", []))
	state["run"] = run
	var meta: Dictionary = state.meta
	meta["checkpoint_sector"] = maxi(int(meta.get("checkpoint_sector", 1)), int(run.sector))
	state["meta"] = meta

func _end_run() -> void:
	var finished: Dictionary = current_run()
	var run: Dictionary = state.run
	run["active"] = false
	run["current_node"] = ""
	state["run"] = run
	run_ended.emit(finished)

func _sync(persist: bool = true) -> void:
	state = ChallengeSaveData.normalize(state)
	SaveService.data["challenge_mode"] = state
	if persist and persistence_enabled:
		SaveService.save_now()
