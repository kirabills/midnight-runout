class_name FirstRunAuthScreen
extends Control
## Primeira escolha de identidade do jogador.
##
## A tela mantém a entrada convidada totalmente local e só abre o portal da
## Epic após uma ação explícita. Nenhum trabalho de rede é feito por frame.

signal completed

const SHELL := preload("res://ui/premium/premium_shell.gd")

var _card: PanelContainer
var _scroll_center: CenterContainer
var _status_label: Label
var _connect_button: Button
var _google_button: Button
var _guest_button: Button
var _busy := false

func _ready() -> void:
	name = "FirstRunAuthScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build()
	resized.connect(_fit_card)
	_fit_card.call_deferred()

func _build() -> void:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_scroll_center = CenterContainer.new()
	_scroll_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_scroll_center)

	_card = SHELL.panel(SHELL.COLOR_GREEN, true, 18)
	_card.name = "FirstRunAuthCard"
	_scroll_center.add_child(_card)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	_card.add_child(content)

	var brand := HBoxContainer.new()
	brand.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_theme_constant_override("separation", 14)
	content.add_child(brand)

	var icon := TextureRect.new()
	icon.texture = load("res://assets/icons/midnight_runout_icon.png") as Texture2D
	icon.custom_minimum_size = Vector2(82, 82)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(icon)

	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_child(identity)
	identity.add_child(SHELL.label("MIDNIGHT RUNOUT", 26, SHELL.COLOR_TEXT))
	identity.add_child(SHELL.label("SUA PRIMEIRA TACADA COMEÇA AQUI", 11, SHELL.COLOR_GOLD))

	var title := SHELL.label("COMO VOCÊ QUER ENTRAR?", 24, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "FirstRunAuthTitle"
	content.add_child(title)

	var introduction := SHELL.label(
		"Conecte sua conta para usar a mesma identidade em outros aparelhos, ou comece agora como convidado.",
		14,
		SHELL.COLOR_MUTED,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	introduction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	introduction.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	introduction.custom_minimum_size.y = 42
	content.add_child(introduction)

	var account_note := _option_note(
		"CONTA CONECTADA",
		"Use a mesma conta Epic em todas as plataformas. No Android, o Google recupera esse save quando já está vinculado à mesma identidade EOS.",
		SHELL.COLOR_GREEN
	)
	content.add_child(account_note)

	_connect_button = SHELL.button("CONECTAR CONTA EPIC", _connect_epic_account, true)
	_connect_button.name = "FirstRunConnectEpicButton"
	_connect_button.accessibility_description = "Abre o portal seguro da Epic para conectar sua conta."
	content.add_child(_connect_button)

	_google_button = SHELL.button("CONTINUAR COM GOOGLE", _connect_google_account, true)
	_google_button.name = "FirstRunConnectGoogleButton"
	_google_button.accessibility_description = "Abre o seletor seguro de contas Google no Android."
	_google_button.visible = OS.has_feature("android") or _is_google_visual_test()
	_google_button.disabled = not PlayerProfileManager.is_google_sign_in_available()
	content.add_child(_google_button)

	_guest_button = SHELL.button("ENTRAR COMO CONVIDADO", _continue_as_guest)
	_guest_button.name = "FirstRunGuestButton"
	_guest_button.accessibility_description = "Entra imediatamente e mantém o progresso salvo neste aparelho."
	content.add_child(_guest_button)

	var guest_note := SHELL.label(
		"Como convidado, seu progresso fica neste aparelho. Você pode conectar uma conta depois em Perfil.",
		12,
		SHELL.COLOR_MUTED,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	guest_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guest_note.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	guest_note.custom_minimum_size.y = 36
	content.add_child(guest_note)

	_status_label = SHELL.label(_initial_status(), 12, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	_status_label.name = "FirstRunAuthStatus"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_status_label.custom_minimum_size.y = 34
	content.add_child(_status_label)

func _option_note(title_text: String, body_text: String, accent: Color) -> PanelContainer:
	var panel := SHELL.panel(accent)
	var copy := VBoxContainer.new()
	copy.add_theme_constant_override("separation", 1)
	panel.add_child(copy)
	copy.add_child(SHELL.label(title_text, 13, accent, HORIZONTAL_ALIGNMENT_CENTER))
	var body := SHELL.label(body_text, 11, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	body.custom_minimum_size.y = 32
	copy.add_child(body)
	return panel

func _initial_status() -> String:
	if not HAuth.epic_account_id.is_empty():
		return "Conta Epic encontrada. Toque em conectar para continuar com ela."
	if not EOSManager.is_configured():
		return "O modo convidado já está disponível. A conexão Epic exige configurar o EOS."
	if OS.has_feature("android") and not PlayerProfileManager.is_google_sign_in_available():
		return "%s Você ainda pode usar Epic ou convidado." % PlayerProfileManager.google_sign_in_status()
	return "Escolha uma opção para continuar."

func _connect_epic_account() -> void:
	if _busy:
		return
	_set_busy(true, "Abrindo o portal seguro da Epic…")
	var authenticated := await PlayerProfileManager.sign_in_with_epic_account()
	if not is_inside_tree():
		return
	if authenticated:
		_status_label.text = "Conta Epic conectada. Entrando…"
		completed.emit()
		return
	var error_message := EOSManager.last_error
	if error_message.is_empty():
		error_message = "Não foi possível salvar a escolha neste aparelho."
	_set_busy(false, "%s Você pode tentar novamente ou entrar como convidado." % error_message)

func _connect_google_account() -> void:
	if _busy or not PlayerProfileManager.is_google_sign_in_available():
		return
	_set_busy(true, "Abrindo o seletor seguro de contas Google…")
	var authenticated := await PlayerProfileManager.sign_in_with_google_account()
	if not is_inside_tree():
		return
	if authenticated:
		_status_label.text = "Conta Google conectada. Entrando…"
		completed.emit()
		return
	var error_message := EOSManager.last_error
	if error_message.is_empty():
		error_message = "O login Google nao foi concluido."
	_set_busy(false, "%s Seu save local foi preservado." % error_message)

func _continue_as_guest() -> void:
	if _busy:
		return
	_set_busy(true, "Preparando seu perfil de convidado…")
	if PlayerProfileManager.continue_as_guest():
		completed.emit()
		return
	_set_busy(false, "Não foi possível salvar a escolha neste aparelho. Tente novamente.")

func _set_busy(value: bool, message: String) -> void:
	_busy = value
	_connect_button.disabled = value
	_google_button.disabled = value or not PlayerProfileManager.is_google_sign_in_available()
	_guest_button.disabled = value
	_status_label.text = message

func _fit_card() -> void:
	if _card == null:
		return
	var available_width := maxf(300.0, size.x - 24.0)
	_card.custom_minimum_size.x = minf(720.0, available_width)
	if _scroll_center != null:
		_scroll_center.custom_minimum_size = Vector2(size.x, maxf(size.y, _card.get_combined_minimum_size().y + 24.0))

func _is_google_visual_test() -> bool:
	for argument_value: Variant in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if String(argument_value).contains("visual-test-first-run-auth-google"):
			return true
	return false
