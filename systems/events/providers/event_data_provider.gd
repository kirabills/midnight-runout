class_name EventDataProvider
extends RefCounted
## Contrato de origem de configuração. Implementações online ficam atrás desta API.

signal events_updated(events: Array[EventDefinition])

func load_events() -> Array[EventDefinition]:
	return []

func source_name() -> String:
	return "abstract"

func request_refresh() -> void:
	events_updated.emit(load_events())
