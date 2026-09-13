class_name RouletteScreen
extends VBoxContainer

const UI_FACTORY := preload("res://ui/core/app_ui_factory.gd")
const UI_POLICY := preload("res://ui/core/mobile_ui_policy.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")

const COLOR_PANEL := Color("#12152b")
const COLOR_CYAN := Color("#36d8e8")
const COLOR_GOLD := Color("#d7a84a")
const COLOR_TEXT := Color("#f0f2f8")
const COLOR_MUTED := Color("#a9a8bf")

var save_data: SaveDataService
var daily_limits: DailyLimitService
var reward_service: RewardService
var ad_service: MockRewardedAdService
var roulette: RouletteService

var back_button: Button
var spins_value: Label
var spins_progress: ProgressBar
var spins_progress_label: Label
var ads_progress: ProgressBar
var ads_progress_label: Label
var hint_label: Label
var status_label: Label
var ad_button: Button
var spin_action_button: Button
var coins_label: Label
var wheel: WheelControl
var result_modal: Control
var result_panel: PanelContainer
var result_name: Label
var result_rarity: Label
var collect_button: Button
var toast: Label
var celebration: CelebrationOverlay
var _result_entry_tween: Tween
var _toast_tween: Tween

func build(back_action: Callable, compact: bool) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	_build_header(back_action)
	_build_body(compact)
	_build_overlays()
	_setup_services()
	UI_POLICY.enforce_touch_targets(self)

func _setup_services() -> void:
	save_data = SaveDataService.new()
	save_data.load_state()
	daily_limits = DailyLimitService.new(save_data)
	reward_service = RewardService.new(save_data)
	ad_service = MockRewardedAdService.new(self)
	roulette = RouletteService.new(save_data, daily_limits, reward_service, ad_service)
	ad_button.pressed.connect(roulette.request_rewarded_ad)
	spin_action_button.pressed.connect(roulette.request_spin)
	collect_button.pressed.connect(_on_collect_pressed)
	wheel.animation_completed.connect(roulette.finish_spin_animation)
	wheel.segment_passed.connect(_on_wheel_segment_passed)
	roulette.data_changed.connect(_refresh)
	roulette.ad_state_changed.connect(_on_ad_state_changed)
	roulette.ad_reward_granted.connect(_on_ad_reward_granted)
	roulette.spin_started.connect(_on_spin_started)
	roulette.spin_finished.connect(_on_spin_finished)
	roulette.reward_collected.connect(_on_reward_collected)
	roulette.operation_rejected.connect(_show_toast)
	daily_limits.ensure_current_day()
	_refresh()
	_restore_pending_spin()

func _build_header(back_action: Callable) -> void:
	var top := HBoxContainer.new()
	top.custom_minimum_size.y = 58
	top.add_theme_constant_override("separation", 12)
	add_child(top)
	back_button = _button("‹  VOLTAR", back_action, false, 135)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back_button)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_box)
	title_box.add_child(_label("ROLETA PREMIADA", 30, COLOR_TEXT))
	title_box.add_child(_label("Clube exclusivo • recompensas diárias", 13, COLOR_MUTED))
	coins_label = _label("◉  0 MOEDAS", 18, COLOR_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	coins_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(coins_label)

func _build_body(compact: bool) -> void:
	var scroll: ScrollContainer = TOUCH_SCROLL.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 1 if compact else 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	grid.add_child(_build_status_card())
	grid.add_child(_build_wheel_card(compact))
	grid.add_child(_build_prizes_card())

func _build_status_card() -> PanelContainer:
	var panel := _panel()
	panel.custom_minimum_size.x = 285
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(_label("SALDO ATUAL", 12, COLOR_MUTED))
	spins_value = _label("0", 50, COLOR_CYAN)
	box.add_child(spins_value)
	box.add_child(_label("GIROS DISPONÍVEIS", 13, COLOR_TEXT))
	box.add_child(HSeparator.new())
	box.add_child(_label("PROGRESSO DIÁRIO", 12, COLOR_MUTED))
	spins_progress_label = _label("Giros obtidos hoje: 0 / 48", 13, COLOR_TEXT)
	box.add_child(spins_progress_label)
	spins_progress = _progress(RouletteConfig.DAILY_SPIN_LIMIT)
	box.add_child(spins_progress)
	ads_progress_label = _label("Anúncios assistidos hoje: 0 / 16", 13, COLOR_TEXT)
	box.add_child(ads_progress_label)
	ads_progress = _progress(RouletteConfig.DAILY_AD_LIMIT)
	box.add_child(ads_progress)
	hint_label = _label("Assista a um anúncio para receber +3 giros", 13, COLOR_GOLD)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.custom_minimum_size.y = 38
	box.add_child(hint_label)
	ad_button = _button("SIMULAR ANÚNCIO — +3 GIROS", Callable(), false, 260)
	ad_button.tooltip_text = "Modo de desenvolvimento: simula um anúncio recompensado completo."
	box.add_child(ad_button)
	spin_action_button = _button("GIRAR ROLETA", Callable(), true, 260)
	box.add_child(spin_action_button)
	status_label = _label("Pronto para jogar", 12, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status_label)
	return panel

func _build_wheel_card(compact: bool) -> PanelContainer:
	var panel := _panel()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var center := CenterContainer.new()
	panel.add_child(center)
	var wheel_size := 330.0 if compact else 410.0
	var square := Control.new()
	square.custom_minimum_size = Vector2(wheel_size + 10.0, wheel_size + 10.0)
	center.add_child(square)
	wheel = WheelControl.new()
	wheel.position = Vector2(5, 5)
	square.add_child(wheel)
	wheel.custom_minimum_size = Vector2.ZERO
	wheel.size = Vector2(wheel_size, wheel_size)
	var pointer := PointerControl.new()
	pointer.position = Vector2(wheel_size * 0.5 - 38.0, -3)
	pointer.size = Vector2(76, 66)
	square.add_child(pointer)
	return panel

func _build_prizes_card() -> PanelContainer:
	var panel := _panel()
	panel.custom_minimum_size.x = 270
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(_label("PRÊMIOS DA MESA", 14, COLOR_TEXT))
	box.add_child(_label("Sorteio ponderado e transacional", 11, COLOR_MUTED))
	for reward in RouletteConfig.REWARDS:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 35
		var icon := _label(str(reward.icon), 19, reward.color.lightened(0.2))
		icon.custom_minimum_size.x = 27
		row.add_child(icon)
		var names := VBoxContainer.new()
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.add_theme_constant_override("separation", -3)
		names.add_child(_label(str(reward.name), 12, COLOR_TEXT))
		names.add_child(_label(str(reward.rarity), 10, reward.color.lightened(0.25)))
		row.add_child(names)
		box.add_child(row)
	return panel

func _build_overlays() -> void:
	var celebration_layer := CanvasLayer.new()
	celebration_layer.layer = 30
	add_child(celebration_layer)
	celebration = CelebrationOverlay.new()
	celebration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	celebration_layer.add_child(celebration)
	var result_layer := CanvasLayer.new()
	result_layer.layer = 31
	add_child(result_layer)
	result_modal = Control.new()
	result_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_modal.visible = false
	result_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	result_layer.add_child(result_modal)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.01, 0.06, 0.84)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_modal.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_modal.add_child(center)
	result_panel = _panel()
	result_panel.custom_minimum_size = Vector2(430, 315)
	center.add_child(result_panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 13)
	result_panel.add_child(box)
	box.add_child(_centered_label("★", 44, COLOR_GOLD))
	box.add_child(_centered_label("PARABÉNS!", 28, COLOR_TEXT))
	box.add_child(_centered_label("Você ganhou:", 14, COLOR_MUTED))
	result_name = _centered_label("", 24, COLOR_CYAN)
	box.add_child(result_name)
	result_rarity = _centered_label("", 12, COLOR_GOLD)
	box.add_child(result_rarity)
	collect_button = _button("COLETAR", Callable(), true, 250)
	box.add_child(collect_button)
	var toast_layer := CanvasLayer.new()
	toast_layer.layer = 32
	add_child(toast_layer)
	toast = _centered_label("", 13, COLOR_TEXT)
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.position = Vector2(-190, 18)
	toast.size = Vector2(380, 48)
	var toast_style := StyleBoxFlat.new()
	toast_style.bg_color = Color("#102b3df2")
	toast_style.border_color = COLOR_CYAN
	toast_style.set_border_width_all(1)
	toast_style.set_corner_radius_all(12)
	toast.add_theme_stylebox_override("normal", toast_style)
	toast.visible = false
	toast_layer.add_child(toast)

func _refresh() -> void:
	var snapshot := roulette.get_snapshot()
	spins_value.text = str(snapshot.available_spins)
	spins_progress.value = snapshot.daily_spins_earned
	spins_progress_label.text = "Giros obtidos hoje: %d / %d" % [snapshot.daily_spins_earned, RouletteConfig.DAILY_SPIN_LIMIT]
	ads_progress.value = snapshot.daily_ads_watched
	ads_progress_label.text = "Anúncios assistidos hoje: %d / %d" % [snapshot.daily_ads_watched, RouletteConfig.DAILY_AD_LIMIT]
	coins_label.text = "◉  %s MOEDAS" % _format_number(snapshot.coins)
	var has_pending: bool = not snapshot.pending_spin.is_empty()
	ad_button.disabled = bool(snapshot.at_limit) or bool(snapshot.is_busy) or has_pending
	spin_action_button.disabled = int(snapshot.available_spins) <= 0 or bool(snapshot.is_busy) or has_pending
	back_button.disabled = bool(snapshot.is_busy)
	if snapshot.at_limit:
		hint_label.text = "Limite diário atingido. Novos giros no próximo reset."
		hint_label.add_theme_color_override("font_color", Color("#ef8f70"))
	else:
		hint_label.text = "Assista a um anúncio para receber +3 giros" if int(snapshot.available_spins) == 0 else "Seus giros ficam acumulados até você usar."
		hint_label.add_theme_color_override("font_color", COLOR_GOLD)

func _restore_pending_spin() -> void:
	var pending: Dictionary = save_data.state.pending_spin
	if pending.is_empty():
		return
	var reward := roulette.pending_reward()
	if not reward.is_empty():
		_show_result(reward)
		status_label.text = "Prêmio recuperado com segurança."

func _on_spin_started(_spin_id: String, _reward: Dictionary, reward_index: int) -> void:
	status_label.text = "A roleta está girando..."
	wheel.spin_to_index(reward_index)
	_refresh()

func _on_wheel_segment_passed(speed_factor: float) -> void:
	AudioService.play_roulette_tick(speed_factor)

func _on_spin_finished(_spin_id: String, reward: Dictionary) -> void:
	status_label.text = "Resultado confirmado!"
	celebration.burst()
	_show_result(reward)

func _show_result(reward: Dictionary) -> void:
	result_name.text = "%s  %s" % [reward.icon, _reward_display_name(reward)]
	result_rarity.text = str(reward.rarity).to_upper()
	result_modal.modulate.a = 0.0
	result_panel.scale = Vector2(0.92, 0.92)
	result_modal.visible = true
	_animate_result_popup.call_deferred()

func _animate_result_popup() -> void:
	if not is_instance_valid(result_modal) or not is_instance_valid(result_panel) or not result_modal.visible:
		return
	if _result_entry_tween != null and _result_entry_tween.is_valid():
		_result_entry_tween.kill()
	var low_quality := String(SaveService.data.settings.get("graphics", "auto")) == "low" or OS.has_feature("mobile")
	var duration := 0.13 if low_quality else 0.2
	result_modal.modulate.a = 0.0
	result_panel.pivot_offset = result_panel.size * 0.5
	result_panel.scale = Vector2(0.96, 0.96) if low_quality else Vector2(0.92, 0.92)
	_result_entry_tween = create_tween().set_parallel(true)
	_result_entry_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_result_entry_tween.tween_property(result_modal, "modulate:a", 1.0, duration * 0.7)
	_result_entry_tween.tween_property(result_panel, "scale", Vector2.ONE, duration)

func _on_collect_pressed() -> void:
	collect_button.disabled = true
	if roulette.collect_pending_reward():
		result_modal.visible = false
	collect_button.disabled = false

func _on_reward_collected(reward: Dictionary) -> void:
	status_label.text = "Prêmio adicionado à sua conta."
	var detail := str(reward.get("delivery_detail", ""))
	_show_toast(detail if not detail.is_empty() else "%s coletado com sucesso!" % reward.name)

func _on_ad_state_changed(state: RewardedAdService.AdState, message: String) -> void:
	status_label.text = "Pronto para jogar" if state == RewardedAdService.AdState.IDLE else message
	_refresh()

func _on_ad_reward_granted(spins: int) -> void:
	_show_toast("Anúncio concluído: +%d giros!" % spins)

func _show_toast(message: String) -> void:
	toast.text = message
	toast.visible = true
	toast.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast, "modulate:a", 1.0, 0.14)
	_toast_tween.tween_interval(2.06)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.3)
	_toast_tween.tween_callback(func() -> void: toast.visible = false)

func _panel() -> PanelContainer:
	return UI_FACTORY.panel(COLOR_PANEL, bool(SaveService.data.settings.get("high_contrast", false)))

func _label(text_value: String, base_size: int, color: Color, text_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return UI_FACTORY.label(text_value, UI_POLICY.font_size(base_size, SaveService.data.settings), UI_POLICY.text_color(color, COLOR_MUTED, SaveService.data.settings), text_alignment)

func _centered_label(text_value: String, base_size: int, color: Color) -> Label:
	return _label(text_value, base_size, color, HORIZONTAL_ALIGNMENT_CENTER)

func _button(text_value: String, action: Callable, primary: bool, minimum_width: float) -> Button:
	var callback := func() -> void:
		AudioService.play_ui()
		if action.is_valid():
			action.call()
	var button := UI_FACTORY.button(text_value, callback, primary, minimum_width, COLOR_TEXT, COLOR_CYAN, COLOR_GOLD)
	button.add_theme_font_size_override("font_size", UI_POLICY.font_size(16, SaveService.data.settings))
	return button

func _progress(maximum: int) -> ProgressBar:
	var progress := ProgressBar.new()
	progress.max_value = maximum
	progress.show_percentage = false
	progress.custom_minimum_size.y = 9
	return progress

func _format_number(value: int) -> String:
	var raw := str(value)
	var output := ""
	var count := 0
	for index in range(raw.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			output = "." + output
		output = raw[index] + output
		count += 1
	return output

func _reward_display_name(reward: Dictionary) -> String:
	var content_id := str(reward.get("content_id", ""))
	if content_id.is_empty():
		return str(reward.name)
	for powerup: Dictionary in GameContent.POWERUPS:
		if str(powerup.id) == content_id:
			return "%s • %s" % [reward.name, powerup.name]
	return str(reward.name)

func run_smoke_test() -> bool:
	# Perfil isolado por SaveDataService; valida o fluxo visual completo sem tocar
	# no saldo de roleta usado pelo jogador.
	save_data.state = save_data._default_state()
	SaveService.data = SaveService.defaults()
	CosmeticManager.persistence_enabled = false
	CosmeticManager.state = CosmeticManager.normalize(CosmeticData.defaults())
	SaveService.data.cosmetics = CosmeticManager.state
	daily_limits.ensure_current_day()
	var initial_coins := int(SaveService.data.coins)
	var currency_reward := RouletteConfig.reward_by_id("coins_25")
	if not reward_service.grant_once("delivery_currency", currency_reward) or int(SaveService.data.coins) != initial_coins + 25:
		push_error("ROULETTE_SMOKE: moedas não foram entregues")
		return false
	if reward_service.grant_once("delivery_currency", currency_reward) or int(SaveService.data.coins) != initial_coins + 25:
		push_error("ROULETTE_SMOKE: moedas foram duplicadas")
		return false
	var cosmetic_reward := RouletteConfig.reward_by_id("cosmetic_neon_effect")
	if not reward_service.grant_once("delivery_cosmetic", cosmetic_reward) or not CosmeticManager.is_owned("shot_neon"):
		push_error("ROULETTE_SMOKE: cosmético não foi entregue")
		return false
	var coins_before_duplicate := int(SaveService.data.coins)
	var duplicate_reward := RouletteConfig.reward_by_id("cosmetic_neon_effect")
	if not reward_service.grant_once("delivery_cosmetic_duplicate", duplicate_reward) or int(SaveService.data.coins) != coins_before_duplicate + EconomyBalance.ROULETTE_DUPLICATE_COSMETIC_COINS:
		push_error("ROULETTE_SMOKE: compensação do cosmético repetido falhou")
		return false
	var untouched_powerup := SaveService.powerup_count("ball_in_hand")
	var loot_reward := RouletteConfig.reward_by_id("special_box")
	loot_reward["content_id"] = "precision_line"
	if not reward_service.grant_once("delivery_loot", loot_reward) or SaveService.powerup_count("precision_line") != 1 or SaveService.powerup_count("ball_in_hand") != untouched_powerup:
		push_error("ROULETTE_SMOKE: caixa especial não entregou exatamente um power-up")
		return false
	var coins_before_jackpot := int(SaveService.data.coins)
	if not reward_service.grant_once("delivery_jackpot", RouletteConfig.reward_by_id("jackpot")) or int(SaveService.data.coins) != coins_before_jackpot + EconomyBalance.ROULETTE_JACKPOT:
		push_error("ROULETTE_SMOKE: jackpot não foi entregue")
		return false
	if not roulette.request_rewarded_ad():
		push_error("ROULETTE_SMOKE: anúncio simulado não iniciou")
		return false
	await roulette.ad_reward_granted
	var after_ad := roulette.get_snapshot()
	if int(after_ad.available_spins) != 3 or int(after_ad.daily_ads_watched) != 1 or int(after_ad.daily_spins_earned) != 3:
		push_error("ROULETTE_SMOKE: anúncio não concedeu exatamente três giros")
		return false
	await get_tree().process_frame
	if not roulette.request_spin():
		push_error("ROULETTE_SMOKE: giro não iniciou")
		return false
	await roulette.spin_finished
	if not result_modal.visible or save_data.state.pending_spin.is_empty():
		push_error("ROULETTE_SMOKE: resultado visual ou transação pendente ausente")
		return false
	var spin_id := String(save_data.state.pending_spin.get("id", ""))
	if not roulette.collect_pending_reward():
		push_error("ROULETTE_SMOKE: prêmio não foi coletado")
		return false
	if roulette.collect_pending_reward():
		push_error("ROULETTE_SMOKE: prêmio duplicado foi aceito")
		return false
	var final_snapshot := roulette.get_snapshot()
	if int(final_snapshot.available_spins) != 2 or not save_data.state.pending_spin.is_empty() or not save_data.state.awarded_spin_ids.has(spin_id):
		push_error("ROULETTE_SMOKE: saldo ou idempotência final inválidos")
		return false
	print("ROULETTE_SMOKE: anúncio, giro, animação, coleta e idempotência passaram")
	return true
