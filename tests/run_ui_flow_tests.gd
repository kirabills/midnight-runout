extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred(&"_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var main_scene: PackedScene = load("res://ui/main.tscn")
	var app: Control = main_scene.instantiate()
	root.add_child(app)
	var startup_deadline := Time.get_ticks_msec() + 5000
	while app.get("screen") != &"menu" and Time.get_ticks_msec() < startup_deadline:
		await process_frame
	_expect(app.get("screen") == &"menu", "The application must finish startup before UI flow validation")
	app.call(&"show_settings")
	await process_frame
	var modal: Control = app.get("modal")
	_expect(modal != null, "Opening settings must create a modal")
	if modal != null:
		var scroll := _find_first(modal, ScrollContainer) as ScrollContainer
		_expect(scroll != null and scroll.name == "SettingsContentScroll" and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "Only the settings content panel must scroll while the header, tabs and footer remain fixed")
		var audio_tab := modal.find_child("SettingsTabAudio", true, false) as Button
		_expect(audio_tab != null, "Settings must expose the Audio side tab")
		if audio_tab != null:
			audio_tab.pressed.emit()
			await process_frame
		var music_toggle := modal.find_child("MusicEnabledToggle", true, false) as CheckButton
		var music_slider := modal.find_child("MusicVolumeSlider", true, false) as HSlider
		_expect(music_toggle != null, "Settings must expose a background music on/off option")
		_expect(music_slider != null and music_slider.min_value == 0.0 and music_slider.max_value == 100.0, "Settings must expose an adjustable music volume")
		if music_slider != null:
			music_slider.value = 15.0
			await process_frame
			var slider_rect := music_slider.get_global_rect()
			_expect(bool(scroll.call("_is_over_interactive_range", slider_rect.get_center())), "Touch scrolling must yield gestures that start over an interactive slider")
			var slider_start := Vector2(slider_rect.size.x * 0.2, slider_rect.size.y * 0.5)
			var slider_end := Vector2(slider_rect.size.x * 0.8, slider_rect.size.y * 0.5)
			var touch_down := InputEventScreenTouch.new()
			touch_down.index = 7
			touch_down.position = slider_start
			touch_down.pressed = true
			music_slider.call("_gui_input", touch_down)
			var slider_drag := InputEventScreenDrag.new()
			slider_drag.index = 7
			slider_drag.position = slider_end
			slider_drag.relative = slider_end - slider_start
			music_slider.call("_gui_input", slider_drag)
			var touch_up := InputEventScreenTouch.new()
			touch_up.index = 7
			touch_up.position = slider_end
			touch_up.pressed = false
			music_slider.call("_gui_input", touch_up)
			await process_frame
			_expect(music_slider.value > 50.0, "Dragging the volume slider on Android must adjust its value instead of scrolling the content")
		var close_button := modal.find_child("SettingsCloseButton", true, false) as Button
		_expect(close_button != null, "Settings must expose the fixed close button")
		if close_button != null:
			close_button.pressed.emit()
			await process_frame
			_expect(modal.find_child("SettingsConfirmation", true, false) != null, "Closing with unsaved changes must ask whether to discard them")
			var cancel_discard := _find_button(modal, "CANCELAR")
			if cancel_discard != null:
				cancel_discard.pressed.emit()
				await process_frame
		var interface_tab := modal.find_child("SettingsTabInterface", true, false) as Button
		_expect(interface_tab != null, "Settings must expose the Interface side tab")
		if interface_tab != null:
			interface_tab.pressed.emit()
			await process_frame
		var rack_animation_toggle := modal.find_child("RackPreparationAnimationToggle", true, false) as CheckButton
		_expect(rack_animation_toggle != null and rack_animation_toggle.button_pressed, "Settings must expose the enabled-by-default rack preparation animation toggle")
		var about_tab := modal.find_child("SettingsTabAbout", true, false) as Button
		_expect(about_tab != null, "Settings must expose the About side tab")
		if about_tab != null:
			about_tab.pressed.emit()
			await process_frame
		var save_button := modal.find_child("SettingsSaveButton", true, false) as Button
		_expect(save_button != null, "The settings flow must expose a save-and-close action")
		_expect(_find_button(modal, "CRÉDITOS") != null, "Credits must remain accessible from settings")
		_expect(_find_button(modal, "SAIR DO JOGO") != null, "Exit must remain accessible from settings")
		if audio_tab != null:
			audio_tab.pressed.emit()
			await process_frame
			var restored_slider := modal.find_child("MusicVolumeSlider", true, false) as HSlider
			_expect(restored_slider != null and restored_slider.value > 50.0, "Unsaved settings must survive side-tab changes until the user saves or discards")
		if save_button != null:
			save_button.pressed.emit()
			await process_frame
			_expect(app.get("modal") == null, "Saving settings must close the modal")
	var fitted_dialog := app.call(&"_modal_panel", Vector2(560, 610)) as PanelContainer
	var fitted_scroll := ScrollContainer.new()
	fitted_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fitted_dialog.add_child(fitted_scroll)
	var fitted_content := VBoxContainer.new()
	fitted_content.custom_minimum_size.y = 260.0
	fitted_scroll.add_child(fitted_content)
	await process_frame
	await process_frame
	await process_frame
	_expect(fitted_dialog.size.y < 400.0, "Short dialogs must shrink instead of leaving a large empty bottom margin")
	_expect(is_equal_approx(fitted_dialog.anchor_top, 0.5) and is_equal_approx(fitted_dialog.anchor_bottom, 0.5) and absf(fitted_dialog.offset_top + fitted_dialog.size.y * 0.5) < 1.0, "Dialogs must remain anchored and vertically centered")
	_expect(fitted_content.alignment == BoxContainer.ALIGNMENT_CENTER and fitted_content.size_flags_vertical == Control.SIZE_EXPAND_FILL, "Scrollable dialog content must remain centered when it is shorter than the viewport")
	app.call(&"_close_modal")
	app.call(&"show_main_menu")
	await process_frame
	await process_frame
	var main_menu_grid := app.find_child("MainMenuGrid", true, false) as GridContainer
	_expect(main_menu_grid != null, "The main menu grid must exist")
	if main_menu_grid != null:
		var main_menu_root := main_menu_grid.get_parent() as VBoxContainer
		_expect(main_menu_root != null and main_menu_root.alignment == BoxContainer.ALIGNMENT_BEGIN and main_menu_root.size_flags_vertical == Control.SIZE_EXPAND_FILL, "The main menu must distribute actions from the top to the bottom safe edges")
		_expect(main_menu_grid.size_flags_vertical == Control.SIZE_EXPAND_FILL, "The main menu grid must absorb unused vertical space")
		for menu_node: Node in main_menu_grid.get_children():
			var menu_button := menu_node as Button
			_expect(menu_button != null and menu_button.icon != null, "Every main menu destination must use a meaningful vector icon")
			if menu_button != null:
				_expect(not menu_button.text.contains("›") and not menu_button.text.contains("→"), "Menu labels must not use text arrows as substitute icons")
	var home_navigation := app.find_child("MainMenuNavigation", true, false) as GridContainer
	_expect(home_navigation != null and home_navigation.columns == 7, "The main menu must expose the seven primary destinations without hiding missions or roulette")
	if home_navigation != null:
		_expect(_find_button(home_navigation, "COMPETIR") != null and _find_button(home_navigation, "LOJA") != null, "Competition and shop must be reachable from the fixed bottom navigation")
		_expect(_find_button(home_navigation, "MISSÕES") != null and _find_button(home_navigation, "ROLETA") != null, "Missions and roulette must be direct bottom-navigation destinations")
		_expect(_find_button(home_navigation, "CLUBE") == null and _find_button(home_navigation, "CARREIRA") == null, "Club and career destinations must not return to the redesigned navigation")
	var main_story_button := app.find_child("MainStoryButton", true, false) as Button
	_expect(main_story_button != null and main_story_button.icon != null, "The main story must be visible and directly reachable from the home menu")
	if main_story_button != null:
		main_story_button.pressed.emit()
		await process_frame
		await process_frame
		_expect(app.get("screen") == &"story_entry", "The main story button must open the existing story save flow")
		var legacy_currency := app.find_child("LegacyCurrencyAmountLabel", true, false) as Label
		_expect(legacy_currency != null, "Legacy campaign screens must expose their live currency display")
		if legacy_currency != null:
			var legacy_save_service: Node = root.get_node("SaveService")
			var legacy_profile_manager: Node = root.get_node("PlayerProfileManager")
			var legacy_state: Dictionary = Dictionary(legacy_save_service.get("data")).duplicate(true)
			legacy_state["coins"] = 654322
			legacy_profile_manager.emit_signal("runtime_profile_applied", legacy_state)
			await process_frame
			_expect(legacy_currency.text == "654322", "Legacy campaign currency must refresh immediately after a cloud profile is applied")
		app.call(&"show_main_menu")
		await process_frame
		await process_frame
	var unowned_cue_id := ""
	var save_service := root.get_node_or_null("SaveService")
	var save_data: Dictionary = save_service.get("data") if save_service != null else {}
	var header_currency := app.find_child("HeaderCurrencyButton", true, false) as Button
	_expect(header_currency != null, "The premium header must expose its live currency display")
	if header_currency != null:
		var header_profile_manager := root.get_node("PlayerProfileManager")
		var header_state := save_data.duplicate(true)
		header_state["coins"] = 654321
		header_profile_manager.emit_signal("runtime_profile_applied", header_state)
		await process_frame
		_expect(header_currency.text == "654.321   +", "The premium header must refresh immediately after a cloud profile is applied")
	for cue_data: Dictionary in GameContent.cues():
		if not Array(save_data.get("unlocked_cues", [])).has(String(cue_data.id)):
			unowned_cue_id = String(cue_data.id)
			break
	if not unowned_cue_id.is_empty():
		app.call(&"show_shop", unowned_cue_id, "cues")
		for _shop_wait_frame in range(4):
			await process_frame
		var shop_product_grid := app.find_child("ShopProductGrid", true, false) as GridContainer
		var shop_count_label := app.find_child("ShopCatalogCountLabel", true, false) as Label
		var shop_next_button := app.find_child("ShopNextPageButton", true, false) as Button
		_expect(shop_product_grid != null and shop_product_grid.get_child_count() > 5, "The shop must show more than the previous five-item catalog limit")
		_expect(shop_count_label != null and shop_count_label.text.contains("DE %d ITENS" % GameContent.cues().size()), "The cue shop must expose the complete real catalog count")
		_expect(shop_next_button != null and not shop_next_button.disabled, "Large shop categories must expose pagination without allocating the full catalog at once")
		var coins_before_confirmation := int(save_data.get("coins", 0))
		var purchase_button := _find_button(app, "COMPRAR")
		_expect(purchase_button != null, "An unowned shop item must expose its purchase action")
		if purchase_button != null:
			purchase_button.pressed.emit()
			await process_frame
			var purchase_modal: Control = app.get("modal")
			_expect(purchase_modal != null and _find_button(purchase_modal, "CANCELAR") != null, "Purchases must open an explicit confirmation before changing the economy")
			_expect(int(save_data.get("coins", 0)) == coins_before_confirmation, "Opening purchase confirmation must not spend coins")
			app.call(&"_close_modal")
	var rose_cue := GameContent.cue("personal_rose_wings")
	var rose_price := int(rose_cue.get("price", 0))
	save_data.coins = rose_price
	app.call(&"show_shop", "personal_rose_wings", "cues")
	for _rose_shop_wait_frame in range(4):
		await process_frame
	var rose_purchase_button := _find_button(app, "COMPRAR")
	_expect(rose_price > 0 and rose_purchase_button != null, "Asas de Rosa must be a purchasable cue in the public shop")
	if rose_purchase_button != null:
		rose_purchase_button.pressed.emit()
		await process_frame
		var rose_purchase_modal: Control = app.get("modal")
		var rose_confirm_button := _find_button(rose_purchase_modal, "COMPRAR") if rose_purchase_modal != null else null
		_expect(rose_confirm_button != null, "Asas de Rosa purchase must require explicit confirmation")
		if rose_confirm_button != null:
			rose_confirm_button.pressed.emit()
			await process_frame
			await process_frame
			_expect(Array(save_data.get("unlocked_cues", [])).has("personal_rose_wings"), "Buying Asas de Rosa must unlock it only in the purchasing save")
			_expect(int(save_data.get("coins", -1)) == 0, "Buying Asas de Rosa must charge its catalog price")
	var cosmetic_shop_total := 0
	for cosmetic_data: Dictionary in CosmeticData.ITEMS:
		if String(cosmetic_data.get("category", "")) in ["cloth", "shot_effect", "ball_effect", "pocket_effect", "trajectory"]:
			cosmetic_shop_total += 1
	var category_totals := {
		"featured": mini(9, GameContent.cues().size()),
		"cues": GameContent.cues().size(),
		"cosmetics": cosmetic_shop_total,
		"table": CosmeticData.items_for("table").size(),
		"balls": CosmeticData.items_for("balls").size(),
		"others": GameContent.POWERUPS.size(),
	}
	for shop_category: String in category_totals:
		app.call(&"show_shop", "", shop_category)
		for _category_wait_frame in range(4):
			await process_frame
		var category_grid := app.find_child("ShopProductGrid", true, false) as GridContainer
		var category_count := app.find_child("ShopCatalogCountLabel", true, false) as Label
		var expected_total := int(category_totals[shop_category])
		_expect(category_grid != null and category_grid.get_child_count() == mini(15, expected_total), "Shop category %s must expose its first complete catalog page" % shop_category)
		_expect(category_count != null and category_count.text.contains("DE %d ITENS" % expected_total), "Shop category %s must report its complete catalog size" % shop_category)
		var category_navigation := app.find_child("MainMenuNavigation", true, false) as GridContainer
		var category_viewport_size := app.get_viewport_rect().size
		_expect(category_navigation != null and category_navigation.get_global_rect().end.y <= category_viewport_size.y + 0.5, "Shop navigation must never be cut off in category %s" % shop_category)
	app.call(&"show_profile_editor")
	await process_frame
	await process_frame
	var player_name_input := app.find_child("PlayerNameInput", true, false) as LineEdit
	_expect(player_name_input != null, "The player profile must expose its name input")
	if player_name_input != null:
		_expect(player_name_input.virtual_keyboard_enabled and bool(player_name_input.get_meta("android_keyboard_configured", false)), "Every player name input must explicitly configure the Android virtual keyboard")
		app.call(&"_request_android_text_keyboard", player_name_input)
		await process_frame
		_expect(player_name_input.has_focus(), "Touching the player name input must give it focus before opening the Android keyboard")
	app.call(&"show_progression")
	await process_frame
	await process_frame
	var trophy_room_button := app.find_child("TrophyRoomButton", true, false) as Button
	_expect(trophy_room_button != null and trophy_room_button.icon != null, "Progression must expose the medal and trophy room with a semantic icon")
	if trophy_room_button != null:
		trophy_room_button.pressed.emit()
		await process_frame
		await process_frame
		var trophy_grid := app.find_child("TrophyGrid", true, false) as GridContainer
		var medal_grid := app.find_child("MedalGrid", true, false) as GridContainer
		var trophy_scroll := _find_first(app, ScrollContainer) as ScrollContainer
		_expect(app.get("screen") == &"trophy_room", "The trophy room must open directly from progression")
		_expect(trophy_grid != null and trophy_grid.get_child_count() == 6, "The trophy showcase must contain all six persistent trophy objects")
		_expect(medal_grid != null and medal_grid.get_child_count() == 10, "The medal wall must contain all ten persistent medal objects")
		_expect(trophy_scroll != null and trophy_scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "The trophy room must remain vertically scrollable on Android")
	app.call(&"show_lan_lobby")
	await process_frame
	await process_frame
	var mode_selection_screen := app.find_child("OnlineModeSelectionScreen", true, false)
	var premature_room_screen := app.find_child("OnlineRoomSetupScreen", true, false)
	_expect(mode_selection_screen != null and premature_room_screen == null and _find_first(app, LineEdit) == null, "Online flow must choose the game mode before exposing room creation or code entry")
	var mode_61_online_button := app.find_child("OnlineMode61Button", true, false) as Button
	_expect(mode_61_online_button != null and mode_61_online_button.custom_minimum_size.y >= 56.0, "Online lobby must expose Mode 61 with an Android-safe touch target")
	var mode_61_card := app.find_child("OnlineMode61Card", true, false) as OnlineModeCard
	var mode_summary := app.find_child("OnlineModeSelectionSummary", true, false) as Label
	_expect(mode_61_card != null and mode_summary != null, "Online mode selection must use distinct, information-rich rule cards")
	if mode_61_online_button != null:
		var multiplayer_service := root.get_node("MultiplayerManager")
		mode_61_online_button.pressed.emit()
		_expect(mode_61_online_button.button_pressed and mode_summary.text.contains("MODO 61"), "Online selection must visibly confirm Mode 61")
		var continue_button := app.find_child("OnlineModeContinueButton", true, false) as Button
		_expect(continue_button != null and continue_button.text.contains("MODO 61"), "Mode selection must require an explicit continue action before room setup")
		if continue_button != null:
			continue_button.pressed.emit()
			await process_frame
			await process_frame
		_expect(multiplayer_service.get("selected_mode") == &"mode_61", "Confirmed Online Mode 61 selection must reach the multiplayer service")
		var room_setup_screen := app.find_child("OnlineRoomSetupScreen", true, false)
		var mode_banner := app.find_child("OnlineSelectedModeBanner", true, false)
		var create_tab := app.find_child("OnlineCreateTab", true, false) as Button
		var join_tab := app.find_child("OnlineJoinTab", true, false) as Button
		_expect(room_setup_screen != null and mode_banner != null and mode_selection_screen != room_setup_screen, "Room setup must be a separate second screen with the selected mode visible")
		_expect(create_tab != null and join_tab != null and app.find_child("OnlineCreateRoomButton", true, false) != null and app.find_child("OnlineRoomCodeInput", true, false) == null, "Private lobby must show only the active create-room workflow")
		if join_tab != null:
			join_tab.pressed.emit()
			await process_frame
			await process_frame
		var room_code_input := app.find_child("OnlineRoomCodeInput", true, false) as LineEdit
		_expect(room_code_input != null and room_code_input.virtual_keyboard_enabled and bool(room_code_input.get_meta("android_keyboard_configured", false)), "The online room-code input must use the same Android keyboard contract")
		_expect(app.find_child("OnlineCreateRoomButton", true, false) == null, "Joining by code must not compete visually with the create-room action")
		multiplayer_service.set("active", true)
		multiplayer_service.set("is_host", true)
		multiplayer_service.set("local_player", 0)
		app.call(&"_on_lan_match_started", 0)
		await process_frame
		await process_frame
		var online_61_game := app.get("game") as PoolSimulation
		var online_61_hud := app.get("mode_61_hud") as Mode61HUD
		var online_opponent_name := app.find_child("OnlineOpponentName", true, false) as Label
		var quick_chat_button := app.find_child("OnlineQuickChatButton", true, false) as Button
		_expect(app.get("current_mode") == &"mode_61" and online_61_game != null and online_61_game.game_mode == &"mode_61" and online_61_game.lan_mode, "Online lobby must start the authoritative Mode 61 simulation instead of falling back to Bola 8")
		_expect(online_61_hud != null and is_instance_valid(online_61_hud), "Online Mode 61 must build its score HUD")
		_expect(online_opponent_name != null and online_opponent_name.visible, "Online Mode 61 must keep the opponent profile visible")
		_expect(quick_chat_button != null and quick_chat_button.custom_minimum_size.y >= 52.0, "Online match must expose Android-safe quick phrases and emojis")
		if quick_chat_button != null:
			quick_chat_button.pressed.emit()
			await process_frame
			await process_frame
			var phrase_grid := app.find_child("OnlineQuickPhraseGrid", true, false) as GridContainer
			var emoji_grid := app.find_child("OnlineEmojiGrid", true, false) as GridContainer
			_expect(phrase_grid != null and phrase_grid.get_child_count() == OnlineSocialCatalog.PHRASES.size(), "Quick chat must show every curated phrase without a free-text field")
			_expect(emoji_grid != null and emoji_grid.get_child_count() == OnlineSocialCatalog.EMOJIS.size(), "Quick chat must show every curated emoji")
			_expect(_find_first(app.get("modal") as Node, LineEdit) == null, "Online quick chat must not expose free text")
			app.call(&"_close_modal")
			await process_frame
		multiplayer_service.call("_handle_profile_packet", PoolStateCodec.decode(PoolStateCodec.encode_profile("Rival Real", 12, 27)))
		await process_frame
		_expect(online_opponent_name != null and online_opponent_name.text == "Rival Real", "Online Mode 61 must apply the remote player's real profile")
		multiplayer_service.call("_handle_quick_chat_packet", PoolStateCodec.decode(PoolStateCodec.encode_quick_chat(1, 38)))
		await process_frame
		var quick_chat_toast_label := app.find_child("OnlineQuickChatToastLabel", true, false) as Label
		_expect(quick_chat_toast_label != null and quick_chat_toast_label.text.contains("RIVAL REAL"), "Incoming quick chat must identify the synchronized opponent profile instead of a generic rival")
		app.call(&"_show_premium_match_result", false, 4, 0, {}, {
			"score":[48, 61],
			"show_replay":true,
			"replay_label":"PEDIR REVANCHE",
			"replay_action":Callable(multiplayer_service, "request_rematch"),
			"online_rematch":true,
		})
		await process_frame
		await process_frame
		var result_opponent_name := app.find_child("ResultOpponentName", true, false) as Label
		var result_opponent_role := app.find_child("ResultOpponentRole", true, false) as Label
		var result_opponent_portrait := app.find_child("ResultOpponentPortrait", true, false) as TextureRect
		var result_player_portrait := app.find_child("ResultPlayerPortrait", true, false) as TextureRect
		var rematch_button := app.find_child("OnlineRematchButton", true, false) as Button
		var rematch_status := app.find_child("OnlineRematchStatus", true, false) as Label
		_expect(result_opponent_name != null and result_opponent_name.text == "RIVAL REAL", "Online result must keep the synchronized opponent name instead of the generic guest label")
		_expect(result_opponent_role != null and result_opponent_role.text.contains("NV. 27"), "Online result must keep the opponent level")
		_expect(result_opponent_portrait != null and result_player_portrait != null and result_opponent_portrait.texture != result_player_portrait.texture, "Online result must render the synchronized opponent avatar instead of duplicating the local portrait")
		_expect(rematch_button != null and rematch_button.custom_minimum_size.y >= 52.0 and rematch_status != null, "Online result must expose a visible Android-safe rematch handshake")
		multiplayer_service.call("_handle_rematch_packet", PoolStateCodec.decode(PoolStateCodec.encode_rematch(1, PoolStateCodec.RematchAction.REQUEST)))
		await process_frame
		var rematch_popup := app.find_child("OnlineRematchPopup", true, false) as Control
		var rematch_popup_message := app.find_child("OnlineRematchPopupMessage", true, false) as Label
		var rematch_popup_accept := app.find_child("OnlineRematchPopupAcceptButton", true, false) as Button
		_expect(rematch_button != null and rematch_button.text == "ACEITAR REVANCHE" and rematch_status.text.contains("RIVAL REAL"), "A rematch request must keep an accept action associated with the real opponent")
		_expect(rematch_popup != null and rematch_popup_message != null and rematch_popup_message.text.contains("Rival Real"), "A remote rematch request must open a popup naming the synchronized opponent")
		_expect(rematch_popup_accept != null and rematch_popup_accept.custom_minimum_size.y >= 52.0, "The rematch popup accept action must preserve an Android-safe touch target")
		app.call(&"_close_modal")
		await process_frame
		var authoritative_mode_61_state := online_61_game.get_network_state()
		authoritative_mode_61_state["opening_draw_visible"] = false
		authoritative_mode_61_state["opening_draw_result_revealed"] = true
		authoritative_mode_61_state["ball_in_hand"] = true
		multiplayer_service.call("_reset_protocol_state")
		multiplayer_service.set("active", false)
		multiplayer_service.call("select_mode", &"eight_ball")
		multiplayer_service.set("active", true)
		multiplayer_service.set("is_host", false)
		multiplayer_service.set("local_player", 1)
		app.call(&"_on_lan_match_started", 1)
		await process_frame
		await process_frame
		var fallback_game := app.get("game") as PoolSimulation
		_expect(fallback_game != null and fallback_game.game_mode == &"eight_ball", "Regression setup must reproduce the lobby metadata fallback to Bola 8")
		multiplayer_service.set("_state_receiver_ready", true)
		multiplayer_service.call("_handle_state_packet", PoolStateCodec.decode(PoolStateCodec.encode_state(authoritative_mode_61_state, 1)))
		await process_frame
		await process_frame
		var reconciled_game := app.get("game") as PoolSimulation
		_expect(
			reconciled_game != null
			and reconciled_game.game_mode == &"mode_61"
			and app.get("current_mode") == &"mode_61"
			and multiplayer_service.get("selected_mode") == &"mode_61"
			and not reconciled_game._opening_draw_visible,
			"The authoritative Mode 61 snapshot must rebuild a client that entered with the Bola 8 fallback and release the opening overlay",
		)
		multiplayer_service.call("_reset_protocol_state")
		multiplayer_service.set("active", false)
		multiplayer_service.call("select_mode", &"eight_ball")
	app.call(&"show_modes")
	await process_frame
	await process_frame
	var modes_scroll := _find_first(app, ScrollContainer) as ScrollContainer
	_expect(modes_scroll != null, "Special modes must expose a scroll container")
	if modes_scroll != null:
		var maximum_scroll: int = roundi(modes_scroll.get_v_scroll_bar().max_value - modes_scroll.get_v_scroll_bar().page)
		_expect(maximum_scroll > 0, "Special modes content must overflow inside the scrollable area")
		var scroll_rect: Rect2 = modes_scroll.get_global_rect()
		var start: Vector2 = scroll_rect.position + Vector2(scroll_rect.size.x * 0.5, minf(110.0, scroll_rect.size.y * 0.3))
		var touch_down := InputEventScreenTouch.new()
		touch_down.index = 0
		touch_down.position = start
		touch_down.pressed = true
		root.get_viewport().push_input(touch_down, true)
		for step in range(3):
			var drag := InputEventScreenDrag.new()
			drag.index = 0
			drag.relative = Vector2(0, -48)
			drag.position = start + Vector2(0, -48 * (step + 1))
			root.get_viewport().push_input(drag, true)
			await process_frame
		var touch_up := InputEventScreenTouch.new()
		touch_up.index = 0
		touch_up.position = start + Vector2(0, -144)
		touch_up.pressed = false
		root.get_viewport().push_input(touch_up, true)
		await process_frame
		_expect(modes_scroll.scroll_vertical > 0, "A vertical Android drag must scroll the special modes list")
		modes_scroll.scroll_vertical = 0
		var wheel := InputEventMouseButton.new()
		wheel.position = start
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		root.get_viewport().push_input(wheel, true)
		await process_frame
		_expect(modes_scroll.scroll_vertical > 0, "The mouse wheel must scroll the special modes list on PC")
		modes_scroll.scroll_vertical = 0
		var mouse_down := InputEventMouseButton.new()
		mouse_down.position = start
		mouse_down.button_index = MOUSE_BUTTON_LEFT
		mouse_down.pressed = true
		root.get_viewport().push_input(mouse_down, true)
		var mouse_drag := InputEventMouseMotion.new()
		mouse_drag.position = start + Vector2(0, -120)
		mouse_drag.relative = Vector2(0, -120)
		root.get_viewport().push_input(mouse_drag, true)
		await process_frame
		var mouse_up := InputEventMouseButton.new()
		mouse_up.position = mouse_drag.position
		mouse_up.button_index = MOUSE_BUTTON_LEFT
		mouse_up.pressed = false
		root.get_viewport().push_input(mouse_up, true)
		await process_frame
		_expect(modes_scroll.scroll_vertical > 0, "Click-dragging anywhere below the header must scroll the special modes list on PC")
	app.call(&"show_regions")
	for wait_frame in range(8):
		await process_frame
	var regions_scroll := _find_first(app, ScrollContainer) as ScrollContainer
	_expect(regions_scroll != null, "Story chapter selection must expose a scroll container")
	if regions_scroll != null:
		var regions_maximum_scroll: int = roundi(regions_scroll.get_v_scroll_bar().max_value - regions_scroll.get_v_scroll_bar().page)
		_expect(regions_maximum_scroll > 0, "Story chapters must overflow inside their scrollable area")
		var regions_wheel := InputEventMouseButton.new()
		regions_wheel.position = regions_scroll.get_global_rect().get_center()
		regions_wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		regions_wheel.pressed = true
		root.get_viewport().push_input(regions_wheel, true)
		await process_frame
		_expect(regions_scroll.scroll_vertical > 0, "The story chapter menu must scroll with the mouse wheel")
	root.size = Vector2i(800, 480)
	root.content_scale_size = Vector2i(800, 480)
	await process_frame
	app.call(&"show_region_story", GameContent.REGIONS[0])
	for wait_frame in range(8):
		await process_frame
	var rivals_scroll := _find_first(app, ScrollContainer) as ScrollContainer
	_expect(rivals_scroll != null, "Story rival selection must expose a scroll container")
	if rivals_scroll != null:
		_expect(rivals_scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "Story rival cards must remain vertically scrollable whenever their content exceeds the screen")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	await process_frame
	app.call(&"show_coin_store")
	await process_frame
	await process_frame
	_expect(app.get("screen") == &"coin_store", "The coin store must open without script warnings")
	var currency_label := app.find_child("CurrencyAmountLabel", true, false) as Label
	_expect(currency_label != null, "The coin store must expose its live currency label")
	if currency_label != null:
		var coin_save_service: Node = root.get_node("SaveService")
		var coin_profile_manager: Node = root.get_node("PlayerProfileManager")
		var synchronized_state: Dictionary = Dictionary(coin_save_service.get("data")).duplicate(true)
		var synchronized_coins := int(synchronized_state.get("coins", 0)) + 321
		synchronized_state["coins"] = synchronized_coins
		coin_profile_manager.emit_signal("runtime_profile_applied", synchronized_state)
		await process_frame
		_expect(currency_label.text == str(synchronized_coins), "The open coin store must refresh immediately after a cloud profile is applied")
	var original_window_size := root.size
	var original_content_size := root.content_scale_size
	for viewport_size: Vector2i in [Vector2i(800, 600), Vector2i(1280, 720)]:
		root.size = viewport_size
		root.content_scale_size = viewport_size
		await process_frame
		app.call(&"show_customization", "table")
		await process_frame
		await process_frame
		_expect(app.get("screen") == &"customization", "Customization must open in compact and wide layouts")
	root.size = original_window_size
	root.content_scale_size = original_content_size
	app.set("current_mode", &"quick_match")
	app.call(&"show_match")
	await process_frame
	await process_frame
	var match_game: PoolSimulation = app.get("game")
	var left_arrow: Button = app.get("aim_left_button")
	var right_arrow: Button = app.get("aim_right_button")
	var player_ring: Control = app.get("player_turn_ring")
	var rival_ring: Control = app.get("rival_turn_ring")
	var clock_label: Label = app.get("match_clock_label")
	var pull_label: Label = app.get("pull_label")
	var drawer: PocketedBallDrawer = app.get("ball_drawer")
	var power_slot: Control = app.get("match_power_slot")
	var table_slot: Control = app.get("match_table_slot")
	_expect(match_game != null and left_arrow != null and right_arrow != null, "A real match must create both aim arrows")
	_expect(player_ring != null and rival_ring != null, "A competitive match must show its shot clock rings on the avatars")
	_expect(clock_label == null and pull_label == null, "The match HUD must not show a textual clock or pull/debug instructions")
	if drawer != null and power_slot != null and table_slot != null:
		var drawer_rect := drawer.get_global_rect()
		var power_rect := power_slot.get_global_rect()
		var table_rect := table_slot.get_global_rect()
		_expect(power_rect.position.x < table_rect.position.x, "The pull cue should remain outside the table and its lower return")
		_expect(absf(drawer_rect.position.x - table_rect.position.x) <= 2.0 and absf(drawer_rect.size.x - table_rect.size.x) <= 2.0, "The lower return must align across the table width")
		_expect(absf(drawer_rect.position.y - table_rect.end.y) <= 2.0, "The three return connectors must meet the bottom edge of the table area")
	if match_game != null and player_ring != null:
		app.call(&"_close_modal")
		match_game.paused = false
		match_game.turn_clock_changed.emit(5, 24, 0)
		await process_frame
		_expect(app.get("match_clock_seconds") == 5, "The shot clock HUD must sync remaining seconds")
		_expect(clock_label == null, "The shot clock must use only the avatar ring without duplicating remaining seconds as text")
		app.set("current_mode", &"lan_versus")
		match_game.local_player = 1
		app.call(&"_on_turn_clock_changed", 18, 24, 1)
		_expect(app.get("match_clock_seconds") == 18 and app.get("match_clock_player") == 1, "The online guest must synchronize its own graphical turn clock")
		app.call(&"_on_turn_clock_changed", 17, 24, 0)
		_expect(app.get("match_clock_seconds") == 17 and app.get("match_clock_player") == 0, "The online guest must synchronize the host's graphical turn clock")
		app.set("current_mode", &"quick_match")
		match_game.local_player = 0
		match_game._lag_active = false
		match_game._opening_draw_visible = false
		match_game._shot_active = false
		match_game.rules.current_player = 0
		match_game._start_turn_clock(0, 20)
		match_game._process_turn_clock(20.1)
		_expect(match_game.rules.current_player == 1 and match_game.controls_locked, "A real match timeout must immediately pass control from the player to the rival")
		_expect(app.get("match_clock_seconds") == 0, "The HUD must visibly reach zero when a shot expires")
		match_game._ai_analysis_token += 1
	if match_game != null and left_arrow != null and right_arrow != null:
		app.call(&"_close_modal")
		match_game.paused = false
		match_game._opening_draw_visible = false
		match_game._opening_placement_active = false
		match_game.ball_in_hand = false
		match_game.rules.current_player = 0
		match_game.controls_locked = false
		match_game.status_changed.emit(&"status_your_turn")
		await process_frame
		_expect(not left_arrow.disabled and not right_arrow.disabled, "Both aim arrows must be enabled whenever it is the local player's turn")
		match_game.controls_locked = true
		match_game.status_changed.emit(&"status_ai_thinking")
		await process_frame
		_expect(left_arrow.disabled and right_arrow.disabled, "Both aim arrows must remain disabled while the rival controls the table")
		match_game.controls_locked = false
		match_game.turn_changed.emit(0, &"group_open")
		await process_frame
		_expect(not left_arrow.disabled and not right_arrow.disabled, "A turn-change event must immediately restore both aim arrows")
	if failures.is_empty():
		print("Midnight Runout UI flow: PASS (Android keyboard, aim arrows, shot clock, semantic icons, responsive menus and scrolling)")
	else:
		for failure: String in failures:
			push_error(failure)
	var audio_service: Node = root.get_node("AudioService")
	audio_service.stop_all()
	audio_service.stop_tick()
	for child: Node in audio_service.get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stream = null
	app.free()
	await process_frame
	await create_timer(0.25).timeout
	quit(0 if failures.is_empty() else 1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _find_first(node: Node, target_type: Variant) -> Node:
	for child: Node in node.get_children():
		if is_instance_of(child, target_type):
			return child
		var nested := _find_first(child, target_type)
		if nested != null:
			return nested
	return null

func _find_button(node: Node, expected_text: String) -> Button:
	for child: Node in node.get_children():
		if child is Button and (child as Button).text == expected_text:
			return child as Button
		var nested := _find_button(child, expected_text)
		if nested != null:
			return nested
	return null
