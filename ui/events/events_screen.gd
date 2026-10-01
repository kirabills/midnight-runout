class_name EventsScreen
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const EVENT_CARD_SCRIPT := preload("res://ui/events/event_card.gd")

var _content: VBoxContainer
var _refresh_queued := false

func setup() -> void:
	name = "EventsScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	var intro := SHELL.label("Eventos usam o mesmo progresso no modo offline e já possuem fronteiras para sincronização futura.", 13, SHELL.COLOR_MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(intro)
	_content = VBoxContainer.new()
	_content.name = "EventsContent"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	add_child(_content)
	EventManager.events_changed.connect(_queue_refresh)
	_redraw()

func _exit_tree() -> void:
	if EventManager.events_changed.is_connected(_queue_refresh):
		EventManager.events_changed.disconnect(_queue_refresh)

func _queue_refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	_redraw.call_deferred()

func _redraw() -> void:
	_refresh_queued = false
	EventManager.refresh_events()
	for child: Node in _content.get_children():
		child.queue_free()
	var definitions := EventManager.get_all_events()
	if definitions.is_empty():
		_content.add_child(SHELL.label("Nenhum evento configurado.", 18, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		return
	for definition: EventDefinition in definitions:
		var card := EVENT_CARD_SCRIPT.new() as PanelContainer
		_content.add_child(card)
		card.call("setup", definition, EventManager.state_for(definition.event_id), EventManager.get_event_progress(definition.event_id))
