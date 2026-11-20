class_name AppNavigator
extends RefCounted
## Ciclo visual compartilhado da aplicação.
##
## Centraliza a composição da camada de tela, transições e restauração de
## scroll sem conhecer os fluxos de campanha, partida ou comércio.

const MOBILE_UI_POLICY := preload("res://ui/core/mobile_ui_policy.gd")

var session: AppSession
var _app_root: Control
var _last_native_back_msec := -1000
var _transition_overlay: ColorRect
var _transition_tween: Tween
var _modal_entry_tween: Tween

func _init(value: AppSession) -> void:
	session = value

func configure(app_root: Control) -> void:
	_app_root = app_root

func on_viewport_size_changed() -> void:
	var window := _app_root.get_window()
	if window != null and not is_equal_approx(window.content_scale_factor, 1.0):
		window.content_scale_factor = 1.0
	apply_safe_margins()
	var safe_root := _app_root.get("safe_root") as MarginContainer
	if safe_root != null and is_instance_valid(safe_root):
		safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _app_root.get("modal") != null:
		schedule_modal_layout()
	if session.screen == &"match":
		var revision := int(_app_root.get("match_layout_revision")) + 1
		_app_root.set("match_layout_revision", revision)
		_settle_match_layout.call_deferred(revision)

func clear_screen(backdrop: Texture2D) -> void:
	var safe_root := _app_root.get("safe_root") as MarginContainer
	capture_scroll_positions(safe_root)
	cancel_transition()
	cancel_modal_animation()
	for child: Node in _app_root.get_children():
		_app_root.remove_child(child)
		child.queue_free()
	for property_name: StringName in [
		&"game", &"modal", &"status_label", &"turn_label", &"group_label",
		&"pull_label", &"mode_stats_label", &"group_notice",
		&"player_turn_ring", &"rival_turn_ring",
		&"match_clock_label", &"spin_button", &"powerup_button", &"aim_left_button",
		&"aim_right_button", &"match_table_slot", &"match_power_slot", &"aim_hold_timer",
		&"ball_drawer", &"mode_61_hud", &"level_hud_label", &"level_hud_bar",
		&"lan_status_label", &"lan_address_input", &"lan_room_code_label", &"profile_name_input",
		&"profile_avatar_preview", &"profile_editor_screen",
	]:
		_app_root.set(property_name, null)
	var ring_tween := _app_root.get("ring_tween") as Tween
	if ring_tween != null and ring_tween.is_valid():
		ring_tween.kill()
	_app_root.set("ring_tween", null)
	_app_root.set("match_play_area", Rect2())
	_app_root.set("match_layout_revision", 0)
	_app_root.set("match_controls_on_side", false)
	_app_root.set("aim_hold_direction", 0)
	_app_root.set("aim_hold_ticks", 0)
	var avatar_buttons: Dictionary = _app_root.get("profile_avatar_buttons")
	avatar_buttons.clear()
	safe_root = build_screen_shell(backdrop)
	_app_root.set("safe_root", safe_root)
	apply_safe_margins()
	begin_transition(safe_root, session.screen, transition_quality())

func refresh_match_layout_after_transition() -> void:
	var revision := int(_app_root.get("match_layout_revision")) + 1
	_app_root.set("match_layout_revision", revision)
	_settle_match_layout.call_deferred(revision)

func transition_quality() -> StringName:
	var configured := StringName(SaveService.data.settings.get("graphics", "auto"))
	if configured == &"auto":
		return &"low" if OS.has_feature("mobile") else &"medium"
	return configured if configured in [&"low", &"medium", &"high"] else &"medium"

func apply_safe_margins() -> void:
	var safe_root := _app_root.get("safe_root") as MarginContainer
	if safe_root == null:
		return
	var viewport_size := _app_root.get_viewport_rect().size
	var base_margin := clampf(minf(viewport_size.x, viewport_size.y) * 0.035, 18.0, 38.0)
	var safe_margins := _display_safe_margins(viewport_size)
	safe_root.add_theme_constant_override("margin_left", int(maxf(base_margin, safe_margins.x)))
	safe_root.add_theme_constant_override("margin_top", int(maxf(base_margin, safe_margins.y)))
	safe_root.add_theme_constant_override("margin_right", int(maxf(base_margin, safe_margins.z)))
	safe_root.add_theme_constant_override("margin_bottom", int(maxf(base_margin, safe_margins.w)))

func is_compact_layout() -> bool:
	return MOBILE_UI_POLICY.is_compact(_app_root.get_viewport_rect().size)

func responsive_menu_columns() -> int:
	return MOBILE_UI_POLICY.menu_columns(Vector2i(_app_root.get_viewport_rect().size))

func attach_match_layer(match_layer: Node) -> void:
	_app_root.add_child(match_layer)
	var safe_root := _app_root.get("safe_root") as MarginContainer
	if safe_root != null and is_instance_valid(safe_root):
		# A mesa pertence logo abaixo do HUD, independentemente de quantas
		# camadas decorativas o shell venha a ganhar.
		_app_root.move_child(match_layer, safe_root.get_index())

func handle_native_back() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_native_back_msec < 100:
		return
	_last_native_back_msec = now
	var event := InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	handle_cancel_input(event)

func handle_cancel_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") and not event.is_action_pressed(&"pause"):
		return
	_app_root.get_viewport().set_input_as_handled()
	if CareerManager.commit_in_progress:
		return
	var modal := _app_root.get("modal") as Control
	var game := _app_root.get("game") as Node
	if modal != null:
		var settings := modal.find_child("SettingsScreen", true, false)
		if settings != null:
			settings.call("request_close")
			return
		if session.screen == &"match" and game != null:
			_app_root.call("_resume_match")
		else:
			_app_root.call("_close_modal")
	elif session.screen == &"match":
		_app_root.call("show_pause")
	elif session.screen in [&"customization", &"shop", &"powerup_shop", &"quick_match_setup"]:
		_app_root.call("show_main_menu")
	elif session.screen in [&"profile_editor", &"trophy_room"]:
		_app_root.call("show_progression")
	elif session.screen in [&"regions", &"modes", &"lan_lobby", &"progression", &"missions", &"roulette", &"inventory", &"competition_hub", &"rewards_hub"]:
		if session.screen == &"lan_lobby":
			MultiplayerManager.disconnect_session()
		_app_root.call("show_main_menu")
	elif session.screen == &"story":
		_app_root.call("show_regions")
	elif session.screen == &"menu":
		_app_root.call("show_quit_confirmation")

func _settle_match_layout(revision: int) -> void:
	if _app_root == null or not is_instance_valid(_app_root):
		return
	var scene_tree := _app_root.get_tree()
	if scene_tree == null:
		return
	await scene_tree.create_timer(0.12).timeout
	if _app_root == null or not is_instance_valid(_app_root):
		return
	if revision == int(_app_root.get("match_layout_revision")) and session.screen == &"match":
		_app_root.call("_sync_match_play_area", true)

func _display_safe_margins(viewport_size: Vector2) -> Vector4:
	var window_size := Vector2(DisplayServer.window_get_size())
	var safe_area := Rect2(DisplayServer.get_display_safe_area())
	return MOBILE_UI_POLICY.display_safe_margins(viewport_size, window_size, safe_area, DisplayServer.get_name() == "headless")

func capture_scroll_positions(safe_root: MarginContainer) -> void:
	if session.rendered_screen == &"" or safe_root == null or not is_instance_valid(safe_root):
		return
	var positions: Array[Vector2i] = []
	for node: Node in safe_root.find_children("*", "ScrollContainer", true, false):
		var scroll := node as ScrollContainer
		positions.append(Vector2i(scroll.scroll_horizontal, scroll.scroll_vertical))
	session.scroll_positions[session.rendered_screen] = positions

func cancel_transition() -> void:
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()
	_transition_tween = null
	if _transition_overlay != null and is_instance_valid(_transition_overlay):
		_transition_overlay.queue_free()
	_transition_overlay = null

func cancel_modal_animation() -> void:
	session.modal_layout_revision += 1
	if _modal_entry_tween != null and _modal_entry_tween.is_valid():
		_modal_entry_tween.kill()
	_modal_entry_tween = null

func modal_panel(panel_size: Vector2) -> PanelContainer:
	var modal := Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.z_index = 100
	_app_root.add_child(modal)
	_app_root.set("modal", modal)

	var shade := ColorRect.new()
	shade.name = "ModalShade"
	shade.color = Color(0, 0, 0, 0.72)
	shade.modulate.a = 0.0
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(shade)

	var viewport_size := _app_root.get_viewport_rect().size
	var fitted_size := Vector2(
		minf(panel_size.x, viewport_size.x - 32.0),
		minf(panel_size.y, viewport_size.y - 32.0),
	)
	var panel := _app_root.call("_panel") as PanelContainer
	panel.name = "ModalPanel"
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.95, 0.95)
	panel.set_meta("requested_size", panel_size)
	panel.child_entered_tree.connect(_configure_modal_content_root)
	_set_centered_modal_size(panel, fitted_size)
	modal.add_child(panel)
	schedule_modal_layout()
	return panel

func schedule_modal_layout() -> void:
	session.modal_layout_revision += 1
	_fit_open_modal.call_deferred(session.modal_layout_revision)

func close_modal() -> void:
	session.modal_layout_revision += 1
	var modal := _app_root.get("modal") as Control
	if modal == null:
		return
	cancel_modal_animation()
	_app_root.set("modal", null)
	var close_duration := 0.08 if _transition_quality() == &"low" else 0.12
	var close_tween := _app_root.create_tween()
	close_tween.tween_property(modal, "modulate:a", 0.0, close_duration)
	close_tween.tween_callback(modal.queue_free)

func _configure_modal_content_root(node: Node) -> void:
	if node is VBoxContainer:
		_center_vertical_menu(node as VBoxContainer)
	elif node is ScrollContainer:
		var scroll := node as ScrollContainer
		if not scroll.child_entered_tree.is_connected(_configure_modal_scroll_content):
			scroll.child_entered_tree.connect(_configure_modal_scroll_content)
		for child: Node in scroll.get_children():
			_configure_modal_scroll_content(child)

func _configure_modal_scroll_content(node: Node) -> void:
	if node is VBoxContainer:
		_center_vertical_menu(node as VBoxContainer)

func _configure_screen_content_root(node: Node) -> void:
	if session.screen == &"match":
		return
	if node is VBoxContainer:
		_center_vertical_menu(node as VBoxContainer)
	elif node is ScrollContainer:
		var scroll := node as ScrollContainer
		if not scroll.child_entered_tree.is_connected(_configure_screen_scroll_content):
			scroll.child_entered_tree.connect(_configure_screen_scroll_content)
		for child: Node in scroll.get_children():
			_configure_screen_scroll_content(child)
	request_scroll_restore(_app_root.get("safe_root") as MarginContainer)

func _configure_screen_scroll_content(node: Node) -> void:
	if node is VBoxContainer:
		_center_vertical_menu(node as VBoxContainer)

func _center_vertical_menu(box: VBoxContainer) -> void:
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL

func _fit_open_modal(revision: int) -> void:
	if _app_root == null or not is_instance_valid(_app_root):
		return
	var scene_tree := _app_root.get_tree()
	if scene_tree == null:
		return
	await scene_tree.process_frame
	if _app_root == null or not is_instance_valid(_app_root):
		return
	var modal := _app_root.get("modal") as Control
	if revision != session.modal_layout_revision or modal == null or not is_instance_valid(modal):
		return
	var panel := modal.get_node_or_null("ModalPanel") as PanelContainer
	if panel == null:
		return
	var requested_size: Vector2 = panel.get_meta("requested_size", panel.size)
	var viewport_size: Vector2 = _app_root.get_viewport_rect().size
	var maximum_size := Vector2(
		minf(requested_size.x, maxf(1.0, viewport_size.x - 32.0)),
		minf(requested_size.y, maxf(1.0, viewport_size.y - 32.0)),
	)
	_set_centered_modal_size(panel, maximum_size)
	await scene_tree.process_frame
	if _app_root == null or not is_instance_valid(_app_root):
		return
	if revision != session.modal_layout_revision or not is_instance_valid(panel):
		return
	var content_minimum_height := _modal_content_minimum_height(panel)
	var panel_style: StyleBox = panel.get_theme_stylebox("panel")
	var vertical_padding: float = panel_style.get_minimum_size().y if panel_style != null else 32.0
	# A folga cobre variações tardias de fonte/autowrap sem voltar aos painéis
	# superdimensionados. Em telas baixas, o limite acima mantém a rolagem ativa.
	var fitted_height := minf(
		maximum_size.y,
		maxf(180.0, content_minimum_height + vertical_padding + 48.0),
	)
	_set_centered_modal_size(panel, Vector2(maximum_size.x, fitted_height))
	_animate_modal_entry(panel, revision)

func _animate_modal_entry(panel: PanelContainer, revision: int) -> void:
	var modal := _app_root.get("modal") as Control
	if revision != session.modal_layout_revision or modal == null or not is_instance_valid(panel):
		return
	if _modal_entry_tween != null and _modal_entry_tween.is_valid():
		_modal_entry_tween.kill()
	var shade := modal.get_node_or_null("ModalShade") as ColorRect
	var quality := _transition_quality()
	var duration := 0.12 if quality == &"low" else (0.17 if quality == &"medium" else 0.2)
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.97, 0.97) if quality == &"low" else Vector2(0.94, 0.94)
	panel.modulate.a = 0.0
	_modal_entry_tween = _app_root.create_tween().set_parallel(true)
	_modal_entry_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_modal_entry_tween.tween_property(panel, "scale", Vector2.ONE, duration)
	_modal_entry_tween.tween_property(panel, "modulate:a", 1.0, duration * 0.72)
	if shade != null:
		_modal_entry_tween.tween_property(shade, "modulate:a", 1.0, duration)

func _set_centered_modal_size(panel: PanelContainer, panel_size: Vector2) -> void:
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -panel_size.x * 0.5
	panel.offset_top = -panel_size.y * 0.5
	panel.offset_right = panel_size.x * 0.5
	panel.offset_bottom = panel_size.y * 0.5

func _modal_content_minimum_height(panel: PanelContainer) -> float:
	if panel.get_child_count() == 0:
		return 0.0
	var content := panel.get_child(0) as Control
	if content == null:
		return 0.0
	if content is ScrollContainer and content.get_child_count() > 0:
		var scroll_content := content.get_child(0) as Control
		if scroll_content != null:
			return scroll_content.get_combined_minimum_size().y
	return content.get_combined_minimum_size().y

func _transition_quality() -> StringName:
	return transition_quality()

func build_screen_shell(backdrop: Texture2D) -> MarginContainer:
	var background := TextureRect.new()
	background.texture = backdrop
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_app_root.add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.018, 0.018, 0.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_app_root.add_child(shade)

	var glow_left := ColorRect.new()
	glow_left.color = Color(0.18, 0.11, 0.02, 0.16)
	glow_left.position = Vector2.ZERO
	glow_left.size = Vector2(260, 10000)
	glow_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_app_root.add_child(glow_left)

	var glow_right := ColorRect.new()
	glow_right.color = Color(0.0, 0.34, 0.18, 0.13)
	glow_right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	glow_right.offset_left = -190.0
	glow_right.offset_right = 0.0
	glow_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_app_root.add_child(glow_right)

	var safe_root := MarginContainer.new()
	safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_root.clip_contents = true
	# A simulação possui sprites filhos com z local positivo. Reservar uma camada
	# explícita para o HUD impede que bolas ou tacos atravessem qualquer controle.
	safe_root.z_index = 10
	safe_root.child_entered_tree.connect(_configure_screen_content_root)
	_app_root.add_child(safe_root)
	return safe_root

func begin_transition(safe_root: MarginContainer, screen_id: StringName, quality: StringName) -> void:
	session.screen = screen_id
	session.rendered_screen = screen_id
	session.transition_revision += 1
	session.scroll_restore_revision += 1

	_transition_overlay = ColorRect.new()
	_transition_overlay.name = "ScreenTransitionOverlay"
	_transition_overlay.color = Color(0.015, 0.018, 0.055, 0.88)
	_transition_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_transition_overlay.z_index = 100
	_transition_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_app_root.add_child(_transition_overlay)
	_animate_screen_in.call_deferred(safe_root, session.transition_revision, quality)

func request_scroll_restore(safe_root: MarginContainer) -> void:
	if safe_root == null or not is_instance_valid(safe_root):
		return
	_restore_scroll_positions.call_deferred(
		session.rendered_screen,
		session.scroll_restore_revision,
	)

func _restore_scroll_positions(
	target_screen: StringName,
	revision: int,
) -> void:
	if _app_root == null or not is_instance_valid(_app_root):
		return
	var scene_tree := _app_root.get_tree()
	if scene_tree == null:
		return
	var restore_callback := _restore_scroll_positions_after_frame.bind(
		target_screen,
		revision,
		2,
	)
	if not scene_tree.process_frame.is_connected(restore_callback):
		scene_tree.process_frame.connect(restore_callback, CONNECT_ONE_SHOT)

func _restore_scroll_positions_after_frame(
	target_screen: StringName,
	revision: int,
	frames_left: int,
) -> void:
	if _app_root == null or not is_instance_valid(_app_root):
		return
	if frames_left > 1:
		var scene_tree := _app_root.get_tree()
		if scene_tree != null:
			var restore_callback := _restore_scroll_positions_after_frame.bind(
				target_screen,
				revision,
				frames_left - 1,
			)
			if not scene_tree.process_frame.is_connected(restore_callback):
				scene_tree.process_frame.connect(restore_callback, CONNECT_ONE_SHOT)
		return
	var safe_root := _app_root.get("safe_root") as MarginContainer
	if (
		revision != session.scroll_restore_revision
		or target_screen != session.screen
		or safe_root == null
		or not is_instance_valid(safe_root)
	):
		return
	var positions: Array = session.scroll_positions.get(target_screen, [])
	if positions.is_empty():
		return
	var scroll_nodes: Array[Node] = safe_root.find_children("*", "ScrollContainer", true, false)
	for index: int in mini(positions.size(), scroll_nodes.size()):
		var scroll := scroll_nodes[index] as ScrollContainer
		var saved_position: Vector2i = positions[index]
		scroll.scroll_horizontal = saved_position.x
		scroll.scroll_vertical = saved_position.y

func _animate_screen_in(
	safe_root: MarginContainer,
	revision: int,
	quality: StringName,
) -> void:
	if (
		revision != session.transition_revision
		or safe_root == null
		or not is_instance_valid(safe_root)
	):
		return
	var transition_overlay := _transition_overlay
	if transition_overlay == null or not is_instance_valid(transition_overlay):
		return
	var duration: float = 0.16 if quality == &"low" else (0.22 if quality == &"medium" else 0.26)
	# A mesa é desenhada fora de safe_root. Mover o HUD durante a entrada criava
	# por alguns frames duas coordenadas diferentes para a mesma área de jogo.
	var travel: float = 0.0 if session.screen == &"match" else (6.0 if quality == &"low" else (11.0 if quality == &"medium" else 15.0))
	safe_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
	safe_root.position.y = travel
	_transition_tween = _app_root.create_tween().set_parallel(true)
	_transition_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(safe_root, "modulate", Color.WHITE, duration)
	_transition_tween.tween_property(safe_root, "position:y", 0.0, duration)
	_transition_tween.tween_property(transition_overlay, "modulate:a", 0.0, duration * 0.86)
	_transition_tween.chain().tween_callback(
		_finish_screen_transition.bind(safe_root, revision, transition_overlay)
	)

func _finish_screen_transition(
	safe_root: MarginContainer,
	revision: int,
	transition_overlay: ColorRect,
) -> void:
	if revision != session.transition_revision:
		return
	# Wrapped labels can briefly request a tall minimum before containers settle.
	safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if session.screen == &"match":
		refresh_match_layout_after_transition()
	if transition_overlay != null and is_instance_valid(transition_overlay):
		transition_overlay.queue_free()
	if _transition_overlay == transition_overlay:
		_transition_overlay = null
	_transition_tween = null
