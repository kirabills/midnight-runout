class_name OnlinePingIndicator
extends PanelContainer
## Indicador de latência orientado por eventos para partidas online.

const COLOR_GOOD := Color("#43e08d")
const COLOR_OK := Color("#ffd166")
const COLOR_POOR := Color("#ff667a")
const COLOR_WAITING := Color("#aab7b4")

var _value_label: Label
var _multiplayer_service: Node

func _ready() -> void:
	name = "OnlinePingIndicator"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_END
	custom_minimum_size = Vector2(92.0, 22.0)
	tooltip_text = "Latência da conexão com o adversário"

	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.025, 0.055, 0.07, 0.78)
	background.border_color = Color(0.25, 0.48, 0.5, 0.45)
	background.set_border_width_all(1)
	background.set_corner_radius_all(8)
	background.content_margin_left = 7.0
	background.content_margin_right = 7.0
	background.content_margin_top = 2.0
	background.content_margin_bottom = 2.0
	add_theme_stylebox_override("panel", background)

	_value_label = Label.new()
	_value_label.name = "OnlinePingValue"
	_value_label.text = "PING -- ms"
	_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_value_label.add_theme_font_size_override("font_size", 11)
	_value_label.add_theme_color_override("font_color", COLOR_WAITING)
	add_child(_value_label)

	_multiplayer_service = get_node_or_null("/root/MultiplayerManager")
	var latency_callable := Callable(self, "_on_latency_updated")
	if _multiplayer_service != null and not _multiplayer_service.is_connected("latency_updated", latency_callable):
		_multiplayer_service.connect("latency_updated", latency_callable)
	var current_latency := int(_multiplayer_service.get("latency_milliseconds")) if _multiplayer_service != null else -1
	if current_latency >= 0:
		_on_latency_updated(current_latency)

func _exit_tree() -> void:
	var latency_callable := Callable(self, "_on_latency_updated")
	if _multiplayer_service != null and _multiplayer_service.is_connected("latency_updated", latency_callable):
		_multiplayer_service.disconnect("latency_updated", latency_callable)

func _on_latency_updated(milliseconds: int) -> void:
	if _value_label == null:
		return
	var safe_milliseconds := maxi(0, milliseconds)
	_value_label.text = "PING %d ms" % safe_milliseconds
	_value_label.add_theme_color_override("font_color", _latency_color(safe_milliseconds))
	tooltip_text = "%s • %s" % [_quality_label(safe_milliseconds), _value_label.text]

func displayed_latency_for_test() -> String:
	return _value_label.text if _value_label != null else ""

func quality_for_test(milliseconds: int) -> String:
	return _quality_label(maxi(0, milliseconds))

func _latency_color(milliseconds: int) -> Color:
	if milliseconds <= 80:
		return COLOR_GOOD
	if milliseconds <= 150:
		return COLOR_OK
	return COLOR_POOR

func _quality_label(milliseconds: int) -> String:
	if milliseconds <= 80:
		return "CONEXÃO BOA"
	if milliseconds <= 150:
		return "CONEXÃO ESTÁVEL"
	return "CONEXÃO LENTA"
