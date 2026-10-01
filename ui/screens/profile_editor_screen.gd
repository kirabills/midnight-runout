class_name ProfileEditorScreen
extends VBoxContainer
## Editor de perfil reutilizável. Mantém o teclado Android centralizado no AppRoot.

const AVATAR_CHOICES: Array[int] = [0, 3, 7, 11, 15, 19, 23, 27, 30, 34, 38, 42, 45, 49, 53, 57]
const MOBILE_UI_POLICY := preload("res://ui/core/mobile_ui_policy.gd")

var _app: Control
var _name_input: LineEdit
var _avatar_preview: TextureRect
var _avatar_selection: int
var _avatar_buttons: Dictionary = {}

func build(app: Control) -> void:
	_app = app
	var profile: Dictionary = SaveService.player_profile()
	_avatar_selection = int(profile.get("avatar", 0))
	var compact := bool(_app.call("_is_compact_layout"))

	var identity_panel := _app.call("_panel") as PanelContainer
	add_child(identity_panel)
	var identity_row := HBoxContainer.new()
	identity_row.add_theme_constant_override("separation", 16)
	identity_panel.add_child(identity_row)
	_avatar_preview = _app.call("_portrait", _avatar_selection, Vector2(82, 82) if compact else Vector2(104, 104)) as TextureRect
	identity_row.add_child(_avatar_preview)
	var name_box := VBoxContainer.new()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.add_theme_constant_override("separation", 6)
	identity_row.add_child(name_box)
	name_box.add_child(_app.call("_label", "NOME DO JOGADOR", 13, Color("#19dc7b")))
	_name_input = _app.call("_android_text_input") as LineEdit
	_name_input.name = "PlayerNameInput"
	_name_input.text = String(profile.get("name", "Jogador"))
	_name_input.placeholder_text = "Digite seu nome"
	_name_input.max_length = SaveService.PLAYER_NAME_MAX_LENGTH
	_name_input.custom_minimum_size = Vector2(0, 54)
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_input.accessibility_name = "Nome do jogador"
	name_box.add_child(_name_input)
	name_box.add_child(_app.call("_label", "Até %d caracteres" % SaveService.PLAYER_NAME_MAX_LENGTH, 11, Color("#aab7b4")))

	var avatars_panel := _app.call("_panel") as PanelContainer
	add_child(avatars_panel)
	var avatars_box := VBoxContainer.new()
	avatars_box.add_theme_constant_override("separation", 10)
	avatars_panel.add_child(avatars_box)
	avatars_box.add_child(_app.call("_label", "ESCOLHA SEU AVATAR", 14, Color("#19dc7b")))
	var grid := GridContainer.new()
	grid.columns = 4 if compact else 8
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	avatars_box.add_child(grid)
	for avatar_index: int in AVATAR_CHOICES:
		var avatar_button := Button.new()
		avatar_button.name = "Avatar%d" % avatar_index
		avatar_button.icon = _app.call("_portrait_texture", avatar_index)
		avatar_button.expand_icon = true
		avatar_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		avatar_button.custom_minimum_size = Vector2(68, 68) if compact else Vector2(82, 82)
		avatar_button.tooltip_text = "Avatar %d" % (AVATAR_CHOICES.find(avatar_index) + 1)
		avatar_button.accessibility_name = avatar_button.tooltip_text
		avatar_button.toggle_mode = true
		avatar_button.pressed.connect(select_avatar.bind(avatar_index))
		_avatar_buttons[avatar_index] = avatar_button
		grid.add_child(avatar_button)
	select_avatar(_avatar_selection)
	add_child(_app.call("_button", "SALVAR PERFIL", Callable(self, "save_profile"), true))
	_sync_app_aliases()
	MOBILE_UI_POLICY.enforce_touch_targets(self)

func select_avatar(avatar_index: int) -> void:
	_avatar_selection = clampi(avatar_index, 0, SaveService.PLAYER_AVATAR_COUNT - 1)
	if _avatar_preview != null and is_instance_valid(_avatar_preview):
		_avatar_preview.texture = _app.call("_portrait_texture", _avatar_selection)
	for key: Variant in _avatar_buttons:
		var avatar_button: Button = _avatar_buttons[key]
		avatar_button.set_pressed_no_signal(int(key) == _avatar_selection)
		avatar_button.modulate = Color.WHITE if int(key) == _avatar_selection else Color(0.62, 0.66, 0.76, 0.82)
	_sync_app_aliases()

func save_profile() -> void:
	if _name_input == null or not is_instance_valid(_name_input):
		return
	SaveService.update_player_profile(_name_input.text, _avatar_selection, false)
	var profile: Dictionary = SaveService.player_profile()
	CareerManager.update_player_name(String(profile.get("name", "Jogador")), false)
	SaveService.save_now()
	_app.call("show_progression")

func _sync_app_aliases() -> void:
	_app.set("profile_name_input", _name_input)
	_app.set("profile_avatar_preview", _avatar_preview)
	_app.set("profile_avatar_selection", _avatar_selection)
	_app.set("profile_avatar_buttons", _avatar_buttons)
