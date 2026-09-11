class_name ChallengeMapGenerator
extends RefCounted

const SECTOR_PLANNER := preload("res://challenge/challenge_sector_planner.gd")

const LAYER_COUNTS: Array[int] = [3, 3, 3, 2, 2, 2, 1]

static func generate(run_seed: int, sector: int, recent_signatures: Array = []) -> Dictionary:
	var sector_plan: Dictionary = SECTOR_PLANNER.plan(run_seed, sector)
	var nodes: Array[Dictionary] = []
	var layer_ids: Array[Array] = []
	var generation_history: Array = recent_signatures.duplicate()
	for layer in range(LAYER_COUNTS.size()):
		var count: int = LAYER_COUNTS[layer]
		var ids: Array = []
		for column in range(count):
			var node_id := "s%d_l%d_n%d" % [sector, layer, column]
			var kind := "challenge"
			if layer == 4:
				kind = "recovery" if column == 0 else "elite"
			elif layer == 5 and column == 1:
				kind = "elite"
			elif layer == 6:
				kind = "boss"
			var node_seed: int = absi(hash("%d:%d:%d:%d" % [run_seed, sector, layer, column]))
			var node_plan: Dictionary = SECTOR_PLANNER.node_plan(sector_plan, layer, column, count, kind)
			var challenge: Dictionary = {}
			if kind != "recovery":
				challenge = ProceduralChallengeGenerator.generate(node_seed, sector, layer, kind, generation_history, node_plan)
				generation_history.append(String(challenge.get("signature", "")))
				if generation_history.size() > ChallengeSaveData.RECENT_SIGNATURE_LIMIT:
					generation_history.pop_front()
			var vertical_ratio: float = 0.5 if count == 1 else float(column) / float(count - 1)
			nodes.append({
				"id":node_id, "sector":sector, "layer":layer, "column":column, "kind":kind,
				"position":[80.0 + layer * 150.0, 90.0 + vertical_ratio * 360.0],
				"challenge":challenge, "plan":node_plan,
			})
			ids.append(node_id)
		layer_ids.append(ids)
	var edges: Array[Array] = []
	for layer in range(layer_ids.size() - 1):
		var current: Array = layer_ids[layer]
		var next: Array = layer_ids[layer + 1]
		for source_index in range(current.size()):
			var mapped: int = roundi(float(source_index) * float(next.size() - 1) / float(maxi(1, current.size() - 1)))
			edges.append([current[source_index], next[mapped]])
			if next.size() > 1:
				var alternate: int = clampi(mapped + (1 if source_index % 2 == 0 else -1), 0, next.size() - 1)
				if alternate != mapped:
					edges.append([current[source_index], next[alternate]])
		for target_index in range(next.size()):
			var target_id: String = String(next[target_index])
			var has_incoming := false
			for edge: Array in edges:
				if String(edge[1]) == target_id:
					has_incoming = true
					break
			if not has_incoming:
				var source: String = String(current[mini(target_index, current.size() - 1)])
				edges.append([source, target_id])
	var theme: Dictionary = sector_plan.get("theme", ChallengeContent.sector_theme(run_seed, sector))
	return {"version":4, "seed":run_seed, "sector":sector, "theme":theme, "sector_plan":sector_plan, "nodes":nodes, "edges":edges}

static func validate(map_data: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var nodes: Array = map_data.get("nodes", [])
	var edges: Array = map_data.get("edges", [])
	var ids: Dictionary = {}
	for node_value: Variant in nodes:
		if not node_value is Dictionary:
			errors.append("invalid_node")
			continue
		var node: Dictionary = node_value
		var node_id: String = String(node.get("id", ""))
		if node_id.is_empty() or ids.has(node_id):
			errors.append("duplicate_node")
		ids[node_id] = true
		if String(node.get("kind", "")) != "recovery":
			var validation: Dictionary = ChallengeValidator.validate(node.get("challenge", {}))
			if not bool(validation.get("valid", false)):
				errors.append("invalid_challenge:%s" % node_id)
	for edge_value: Variant in edges:
		if not edge_value is Array or edge_value.size() != 2 or not ids.has(String(edge_value[0])) or not ids.has(String(edge_value[1])):
			errors.append("invalid_edge")
	var layer_zero := 0
	var bosses := 0
	for node_value: Variant in nodes:
		if node_value is Dictionary:
			layer_zero += 1 if int(Dictionary(node_value).get("layer", -1)) == 0 else 0
			bosses += 1 if String(Dictionary(node_value).get("kind", "")) == "boss" else 0
	if layer_zero != LAYER_COUNTS[0] or bosses != 1:
		errors.append("invalid_structure")
	return {"valid":errors.is_empty(), "errors":errors}
