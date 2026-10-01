class_name LocalEventDataProvider
extends EventDataProvider
## Carrega o mesmo modelo usado por providers remotos a partir de JSON empacotado.

var config_path: String
var errors: Array[String] = []

func _init(path: String = "res://systems/events/data/events.json") -> void:
	config_path = path

func load_events() -> Array[EventDefinition]:
	errors.clear()
	var result: Array[EventDefinition] = []
	if not FileAccess.file_exists(config_path):
		errors.append("Arquivo não encontrado: %s" % config_path)
		return result
	var file := FileAccess.open(config_path, FileAccess.READ)
	if file == null:
		errors.append("Não foi possível abrir: %s" % config_path)
		return result
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	var raw_events: Array = []
	if parsed is Dictionary and Dictionary(parsed).get("events", null) is Array:
		raw_events = Dictionary(parsed).get("events", [])
	elif parsed is Array:
		raw_events = parsed
	else:
		errors.append("Raiz JSON deve ser um objeto com 'events' ou um array")
		return result
	for value: Variant in raw_events:
		if value is not Dictionary:
			errors.append("Entrada de evento ignorada: não é objeto")
			continue
		var definition := EventDefinition.from_dictionary(Dictionary(value))
		var validation := definition.validation_errors()
		if not validation.is_empty():
			for validation_error: String in validation:
				errors.append(validation_error)
			continue
		result.append(definition)
	return result

func source_name() -> String:
	return "local_json:%s" % config_path
