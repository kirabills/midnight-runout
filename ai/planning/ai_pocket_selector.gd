class_name AIPocketSelector
extends RefCounted

func select_pockets(cue_position: Vector2, target_position: Vector2, table: Dictionary, limit: int = 6) -> Array[int]:
	var scored: Array[Dictionary] = []
	var pockets: Array = table.get("pockets", [])
	for index in range(pockets.size()):
		var pocket := Vector2(pockets[index])
		var target_direction := target_position.direction_to(pocket)
		var radius := float(table.get("radius", 12.0))
		var ghost := target_position - target_direction * radius * 2.0
		var cue_distance := cue_position.distance_to(ghost)
		var object_distance := target_position.distance_to(pocket)
		var cut := rad_to_deg(acos(clampf(cue_position.direction_to(ghost).dot(target_direction), -1.0, 1.0)))
		var entry_quality := pocket_entry_quality(target_direction, pocket, Vector2(table.get("table_size", Vector2(1000, 500))))
		# Corte cresce de forma não linear e uma entrada rasa na caçapa central
		# custa muito mais que alguns pixels de distância economizados.
		var cut_cost := pow(cut / 75.0, 2.0) * 1050.0
		var entry_cost := pow(1.0 - entry_quality, 2.0) * 1250.0
		var distance_cost := cue_distance * 0.38 + object_distance * 0.72
		scored.append({"index": index, "score": distance_cost + cut_cost + entry_cost})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.score) < float(b.score))
	var result: Array[int] = []
	for item in scored.slice(0, mini(limit, scored.size())):
		result.append(int(item.index))
	return result

static func pocket_entry_quality(object_direction: Vector2, pocket: Vector2, table_size: Vector2) -> float:
	var direction := object_direction.normalized()
	var is_middle := absf(pocket.x - table_size.x * 0.5) <= 1.0
	if is_middle:
		# Caçapa central exige aproximação transversal à tabela; trajetórias quase
		# paralelas à tabela batem nas quinas da boca.
		return pow(clampf(absf(direction.y), 0.0, 1.0), 0.7)
	var outward := (pocket - table_size * 0.5).normalized()
	return pow(clampf(direction.dot(outward), 0.0, 1.0), 0.55)
