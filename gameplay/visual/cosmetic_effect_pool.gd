class_name CosmeticEffectPool
extends RefCounted

var _entries: Array[Dictionary] = []
var _cursor := 0
var _active_count := 0

func _init(capacity: int = 20) -> void:
	for _index in range(clampi(capacity, 4, 32)):
		_entries.append({"active":false, "kind":"", "position":Vector2.ZERO, "direction":Vector2.RIGHT, "color":Color.WHITE, "time":0.0, "duration":0.35, "size":1.0, "density":4})

func spawn(kind: String, position: Vector2, direction: Vector2, color: Color, duration: float, size: float, density: int) -> void:
	if kind == "none" or _entries.is_empty():
		return
	var entry: Dictionary = _entries[_cursor]
	_cursor = (_cursor + 1) % _entries.size()
	if not bool(entry.active):
		_active_count += 1
	entry.active = true
	entry.kind = kind
	entry.position = position
	entry.direction = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	entry.color = color
	entry.time = 0.0
	entry.duration = maxf(0.08, duration)
	entry.size = maxf(0.5, size)
	entry.density = clampi(density, 1, 12)

func advance(delta: float) -> bool:
	if _active_count == 0:
		return false
	for entry in _entries:
		if not bool(entry.active):
			continue
		entry.time = float(entry.time) + delta
		if float(entry.time) >= float(entry.duration):
			entry.active = false
			_active_count = maxi(0, _active_count - 1)
	return _active_count > 0

func has_active() -> bool:
	return _active_count > 0

func active_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in _entries:
		if bool(entry.active):
			result.append(entry)
	return result

func entries() -> Array[Dictionary]:
	# Retorna a capacidade fixa para o renderer filtrar sem criar um Array novo
	# em cada frame animado.
	return _entries

func clear() -> void:
	for entry in _entries:
		entry.active = false
	_active_count = 0
