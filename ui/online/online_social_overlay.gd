class_name OnlineSocialOverlay
extends Control

const CATALOG := preload("res://network/online_social_catalog.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const COLOR_TEXT := Color("#f3f6f4")
const COLOR_MUTED := Color("#aab7b4")
const COLOR_GOLD := Color("#e5b94f")

var _app_root: Control
var _toast: PanelContainer
var _toast_label: Label
var _toast_timer: Timer

func build(app_root: Control, controls_host: BoxContainer, controls_on_side: bool, compact: bool) -> void:
	_app_root = app_root
	name = "OnlineSocialOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 25
	_build_toast()

	var button_width := (98 if compact else 110) if controls_on_side else (68 if compact else 104)
	var chat_button := _app_root.call("_button", "💬" if compact or controls_on_side else "💬  CHAT", _show_picker, false, button_width) as Button
	chat_button.name = "OnlineQuickChatButton"
	chat_button.custom_minimum_size.y = 68.0 if compact else 76.0
	chat_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if controls_on_side else Control.SIZE_SHRINK_END
	chat_button.tooltip_text = "Enviar frase pronta ou emoji"
	chat_button.accessibility_name = "Frases rápidas e emojis"
	controls_host.add_child(chat_button)

	if not MultiplayerManager.quick_chat_received.is_connected(_on_quick_chat_received):
		MultiplayerManager.quick_chat_received.connect(_on_quick_chat_received)

func _exit_tree() -> void:
	if MultiplayerManager.quick_chat_received.is_connected(_on_quick_chat_received):
		MultiplayerManager.quick_chat_received.disconnect(_on_quick_chat_received)

func _build_toast() -> void:
	_toast = _app_root.call("_panel") as PanelContainer
	_toast.name = "OnlineQuickChatToast"
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-170.0, 14.0)
	_toast.custom_minimum_size = Vector2(340.0, 64.0)
	add_child(_toast)
	_toast_label = _app_root.call("_label", "", 18, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER) as Label
	_toast_label.name = "OnlineQuickChatToastLabel"
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_child(_toast_label)
	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.wait_time = 2.4
	_toast_timer.timeout.connect(_hide_toast)
	add_child(_toast_timer)

func _show_picker() -> void:
	if _app_root == null or _app_root.get("modal") != null or not MultiplayerManager.active:
		return
	var dialog := _app_root.call("_modal_panel", Vector2(620, 560)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	box.add_child(_app_root.call("_label", "MENSAGEM RÁPIDA", 26, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_label", "Escolha uma frase ou emoji. Sem texto livre durante a partida.", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))

	var phrase_grid := GridContainer.new()
	phrase_grid.name = "OnlineQuickPhraseGrid"
	phrase_grid.columns = 2
	phrase_grid.add_theme_constant_override("h_separation", 10)
	phrase_grid.add_theme_constant_override("v_separation", 8)
	box.add_child(phrase_grid)
	for value: Dictionary in CATALOG.PHRASES:
		var phrase_button := _app_root.call("_button", String(value.text), _send.bind(int(value.id)), false, 250.0) as Button
		phrase_button.name = "OnlineQuickPhrase%d" % int(value.id)
		phrase_grid.add_child(phrase_button)

	var emoji_grid := GridContainer.new()
	emoji_grid.name = "OnlineEmojiGrid"
	emoji_grid.columns = 6 if _app_root.get_viewport_rect().size.x >= 720.0 else 4
	emoji_grid.add_theme_constant_override("h_separation", 8)
	box.add_child(emoji_grid)
	for value: Dictionary in CATALOG.EMOJIS:
		var emoji_button := _app_root.call("_button", String(value.text), _send.bind(int(value.id)), false, 72.0) as Button
		emoji_button.name = "OnlineEmoji%d" % int(value.id)
		emoji_button.add_theme_font_size_override("font_size", 28)
		emoji_grid.add_child(emoji_button)

	box.add_child(_app_root.call("_button", "FECHAR", Callable(_app_root, "_close_modal"), false))
	MOBILE_UI.enforce_touch_targets(box)

func _send(message_id: int) -> void:
	if MultiplayerManager.send_quick_chat(message_id):
		_show_toast("VOCÊ", message_id)
	_app_root.call("_close_modal")

func _on_quick_chat_received(message_id: int) -> void:
	_show_toast(_remote_player_name(), message_id)

func _remote_player_name() -> String:
	var profile_name := String(MultiplayerManager.remote_profile.get("name", "Adversário")).strip_edges()
	return ("Adversário" if profile_name.is_empty() else profile_name).to_upper()

func _show_toast(sender: String, message_id: int) -> void:
	var message := CATALOG.text(message_id)
	if message.is_empty() or _toast == null or not is_instance_valid(_toast):
		return
	_toast_label.text = "%s  •  %s" % [sender, message]
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_timer.start()

func _hide_toast() -> void:
	if _toast != null and is_instance_valid(_toast):
		_toast.visible = false
