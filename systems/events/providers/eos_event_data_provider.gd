class_name EOSEventDataProvider
extends EventDataProvider
## Fronteira futura: um adapter EOS/backend entrega payloads já autenticados aqui.
## Não importa nem chama o SDK EOS, preservando testes e funcionamento offline.

var _cached_events: Array[EventDefinition] = []
var remote_revision: String = ""

func load_events() -> Array[EventDefinition]:
	return _cached_events.duplicate()

func ingest_remote_payload(raw_events: Array, revision: String) -> bool:
	var parsed: Array[EventDefinition] = []
	var event_ids: Dictionary = {}
	for value: Variant in raw_events:
		if value is not Dictionary:
			return false
		var definition := EventDefinition.from_dictionary(Dictionary(value))
		if not definition.validation_errors().is_empty() or event_ids.has(definition.event_id):
			return false
		event_ids[definition.event_id] = true
		parsed.append(definition)
	_cached_events = parsed
	remote_revision = revision
	events_updated.emit(load_events())
	return true

func source_name() -> String:
	return "eos_adapter_cache"
