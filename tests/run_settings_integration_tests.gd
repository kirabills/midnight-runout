extends SceneTree

const UI_TRANSLATIONS := preload("res://ui/core/ui_translations.gd")
const SETTINGS_POLICY := preload("res://systems/player_profile/profile_settings_policy.gd")

var _failures: Array[String] = []
var _metrics: Dictionary = {}

class FakeCloud extends Node:
	var stored: Dictionary = {}
	func is_available() -> bool:
		return true
	func download_profile() -> Dictionary:
		return {"ok":true, "exists":not stored.is_empty(), "profile":stored.duplicate(true)}
	func upload_profile(profile: Dictionary) -> Dictionary:
		if not bool(PlayerProfile.validate(profile).ok):
			return {"ok":false, "error":"invalid_profile"}
		stored = profile.duplicate(true)
		return {"ok":true}

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)

func _button(node: Node, text_value: String) -> Button:
	for candidate: Node in node.find_children("*", "Button", true, false):
		if String(candidate.get("text")) == text_value:
			return candidate as Button
	return null

func _label(node: Node, text_value: String) -> Label:
	for candidate: Node in node.find_children("*", "Label", true, false):
		if String(candidate.get("text")) == text_value:
			return candidate as Label
	return null

func _settings(app: Control) -> Control:
	app.call("show_settings")
	return app.find_child("SettingsScreen", true, false) as Control

func _next_native_back(app: Control) -> void:
	var navigator: RefCounted = app.get("_app_navigator")
	while Time.get_ticks_msec() - int(navigator.get("_last_native_back_msec")) < 150:
		await process_frame
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)

func _capture(app: Control, name_value: String) -> void:
	await create_timer(0.15).timeout
	if DisplayServer.get_name() != "headless":
		_expect(app.get_viewport().get_texture().get_image().save_png("res://.tooling/settings-fixed-" + name_value + ".png") == OK, "Screenshot must be saved")

func _test_cloud_policy() -> void:
	var service := root.get_node("SaveService")
	var data: Dictionary = service.call("defaults")
	data.settings.graphics = "high"
	data.settings.cloud_settings_enabled = false
	var local := PlayerProfile.create_default("local-installation", "ANDROID", data)
	var cloud := local.duplicate(true)
	cloud.game_state.settings.graphics = "low"
	cloud.game_state.settings.sensitivity = 1.2
	cloud.game_state.coins = 1234
	cloud.economy.coins = 1234
	cloud = PlayerProfile.refresh_from_game_state(cloud, cloud.game_state, false)
	var opted_out := SETTINGS_POLICY.adopt(cloud, local)
	_expect(opted_out.game_state.settings.graphics == "high", "Cloud opt-out must preserve local graphics")
	_expect(opted_out.economy.coins == 1234, "Cloud opt-out must still download progress")
	_expect(not opted_out.game_state.settings.cloud_settings_enabled, "Cloud must not enable consent remotely")
	var initial_payload := SETTINGS_POLICY.upload(local, {})
	_expect(initial_payload.settings.is_empty() and not initial_payload.game_state.has("settings"), "Initial opt-out upload must exclude preferences")
	_expect(bool(PlayerProfile.validate(initial_payload).ok), "Opt-out payload must satisfy the EOS profile schema")
	var preserved_payload := SETTINGS_POLICY.upload(local, cloud)
	_expect(preserved_payload.game_state.settings.graphics == "low", "Opt-out upload must preserve another device's cloud preferences")
	_expect(not preserved_payload.game_state.settings.has("cloud_settings_enabled"), "Device consent must never be shared")
	local.game_state.settings.cloud_settings_enabled = true
	var opted_in := SETTINGS_POLICY.adopt(cloud, local)
	_expect(opted_in.game_state.settings.graphics == "low" and opted_in.game_state.settings.cloud_settings_enabled, "Opt-in must adopt preferences and retain local consent")
	var shared := SETTINGS_POLICY.upload(local, cloud)
	_expect(shared.game_state.settings.graphics == "high", "Opt-in must upload local preferences")
	var store := LocalProfileSaveService.new("user://settings-sync-tests-%d" % Time.get_ticks_usec())
	var queue := ProfileTransactionQueue.new(store)
	var fake_cloud := FakeCloud.new()
	root.add_child(fake_cloud)
	fake_cloud.stored = cloud
	var sync := ProfileSyncManager.new()
	root.add_child(sync)
	sync.configure(store, fake_cloud, queue)
	local.game_state.settings.cloud_settings_enabled = false
	_expect(store.save_profile(local), "Isolated cloud fixture must save")
	var adoption: Dictionary = sync.force_adopt(cloud, "SETTINGS_TEST")
	_expect(adoption.profile.game_state.settings.graphics == "high" and adoption.profile.economy.coins == 1234, "Sync manager must apply opt-out during forced cloud adoption")
	var upload_result: Dictionary = await sync.force_upload(local, "SETTINGS_TEST")
	_expect(upload_result.status == "SETTINGS_TEST" and fake_cloud.stored.game_state.settings.graphics == "low", "Sync manager must preserve remote preferences during opt-out upload")
	fake_cloud.stored = {}
	var initial_sync: Dictionary = await sync.sync_profile(local)
	_expect(initial_sync.status == "UPLOADED_INITIAL" and fake_cloud.stored.settings.is_empty(), "Initial synchronization must upload progress without opted-out preferences")
	var unchanged: Dictionary = await sync.sync_profile(initial_sync.profile)
	_expect(unchanged.status == "IN_SYNC", "Omitted cloud preferences must not cause repeated uploads or conflicts")
	var remote := fake_cloud.stored.duplicate(true)
	remote.metadata.revision = int(remote.metadata.revision) + 1
	remote.game_state.coins = 9876
	remote = PlayerProfile.refresh_from_game_state(remote, remote.game_state, false)
	fake_cloud.stored = remote
	var downloaded: Dictionary = await sync.sync_profile(initial_sync.profile)
	_expect(downloaded.status == "DOWNLOADED" and downloaded.profile.economy.coins == 9876, "Normal synchronization must download newer progress when preferences are opted out")
	_expect(downloaded.profile.game_state.settings.graphics == "high" and not downloaded.profile.game_state.settings.cloud_settings_enabled, "Missing remote preferences must preserve local settings and consent")
	var opted_in_local: Dictionary = downloaded.profile.duplicate(true)
	opted_in_local.game_state.settings.cloud_settings_enabled = true
	remote.game_state.settings = local.game_state.settings.duplicate(true)
	remote.game_state.settings.graphics = "low"
	remote.metadata.revision = int(remote.metadata.revision) + 1
	fake_cloud.stored = PlayerProfile.refresh_from_game_state(remote, remote.game_state, false)
	var opted_in_sync: Dictionary = await sync.sync_profile(opted_in_local)
	_expect(opted_in_sync.status == "DOWNLOADED" and opted_in_sync.profile.game_state.settings.graphics == "low" and opted_in_sync.profile.game_state.settings.cloud_settings_enabled, "Normal opted-in synchronization must adopt cloud preferences while retaining local consent")
	sync.queue_free()
	fake_cloud.queue_free()
	store.reset_test_storage()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	Engine.max_fps = 60
	var save := root.get_node("SaveService")
	_expect(save.get("_storage_scope") == "tests", "Integration must use isolated save storage")
	await _test_cloud_policy()
	var data: Dictionary = save.get("data")
	data.tutorial_complete = true
	data.settings.graphics = "high"
	data.settings.rack_preparation_animation = false
	var audio := root.get_node("AudioService")
	audio.call("apply_audio_settings", data.settings)
	_expect(change_scene_to_file("res://ui/main.tscn") == OK, "Main scene must initialize")
	var deadline := Time.get_ticks_msec() + 10000
	await create_timer(0.5).timeout
	var app := current_scene as Control
	while app.get("screen") != &"menu" and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(app.get("screen") == &"menu", "Cold startup must reach the menu")
	var settings := _settings(app)
	await create_timer(0.2).timeout
	settings.call("show_tab", &"audio")
	var slider := settings.find_child("MusicVolumeSlider", true, false) as Slider
	var original_volume := float(audio.get("_configured_music_volume"))
	slider.value = 15.0
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_expect(app.get("modal") != null and settings.find_child("SettingsConfirmation", true, false) != null, "Android Back must ask before discarding settings")
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_expect(settings.find_child("SettingsConfirmation", true, false) != null, "Duplicate native Back notifications must not dismiss the confirmation")
	await _next_native_back(app)
	await create_timer(0.15).timeout
	_expect(settings.find_child("SettingsConfirmation", true, false) == null, "Second Back must dismiss only the confirmation")
	await _next_native_back(app)
	var discard := _button(settings, "DESCARTAR")
	_expect(discard != null, "Discard action must exist")
	if discard != null:
		discard.pressed.emit()
	await create_timer(0.2).timeout
	_expect(app.get("modal") == null and is_equal_approx(float(audio.get("_configured_music_volume")), original_volume), "Discard after Android Back must restore saved audio")
	settings = _settings(app)
	await create_timer(0.2).timeout
	var level_label: Label
	for candidate: Node in app.find_children("*", "Label", true, false):
		if String(candidate.get("text")).begins_with("Nível "):
			level_label = candidate as Label
			break
	var initial_font := level_label.get_theme_font_size("font_size")
	settings.call("_on_option_pressed", &"text_scale", 1.15)
	settings.call("_on_switch_toggled", true, &"high_contrast")
	settings.call("_save_and_close")
	await create_timer(0.2).timeout
	_expect(level_label.get_theme_font_size("font_size") > initial_font, "Text scale must update the existing menu without navigation")
	var shell := load("res://ui/premium/premium_shell.gd") as Script
	var panel := shell.call("panel") as PanelContainer
	var high_style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	_expect(high_style.border_width_left >= 2 and high_style.border_color.a == 1.0, "High contrast must strengthen premium panel borders")
	var previous_settings: Dictionary = data.settings.duplicate(true)
	var ordinary_settings := previous_settings.duplicate(true)
	ordinary_settings.high_contrast = false
	MobileUIPolicy.refresh_tree(panel, previous_settings, ordinary_settings)
	var ordinary_style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	var original_style := panel.get_meta("ui_original_panel_style") as StyleBoxFlat
	_expect(ordinary_style.border_color == original_style.border_color and ordinary_style.border_width_left == original_style.border_width_left, "Disabling high contrast must restore the original panel style")
	panel.free()
	for text_scale: float in [0.9, 1.0, 1.15]:
		settings = _settings(app)
		await create_timer(0.2).timeout
		settings.call("_on_option_pressed", &"text_scale", text_scale)
		settings.call("_save_and_close")
		await create_timer(0.2).timeout
		var play_button := app.find_child("MainPlayButton", true, false) as Button
		_expect(play_button.get_theme_font_size("font_size") == MobileUIPolicy.font_size(42, data.settings), "Changing text scale must preserve the play button's large base font")
		settings = _settings(app)
		await create_timer(0.2).timeout
		settings.call("show_tab", &"interface")
		await _capture(app, "text-scale-" + str(text_scale))
		settings.call("_discard_and_close")
		await create_timer(0.2).timeout
	var manager := root.get_node("PlayerProfileManager")
	var eos := root.get_node("EOSManager")
	var auth := root.get_node("HAuth")
	var metadata: Dictionary = manager.get("local_save").load_metadata()
	metadata.auth_mode = "GOOGLE"
	metadata.auth_product_user_id = "settings-test-puid"
	manager.get("local_save").save_metadata(metadata)
	auth.set("product_user_id", "settings-test-puid")
	eos.set("state", 3)
	manager.set("_google_session_active", true)
	settings = _settings(app)
	await create_timer(0.2).timeout
	var cloud_toggle := settings.find_child("CloudSettingsEnabledToggle", true, false) as CheckButton
	_expect(not cloud_toggle.disabled, "Google-connected identity must enable the cloud settings switch")
	settings.call("_discard_and_close")
	await create_timer(0.2).timeout
	eos.set("state", 0)
	auth.set("product_user_id", "")
	manager.set("_google_session_active", false)
	metadata.auth_mode = "GUEST"
	metadata.auth_product_user_id = ""
	manager.get("local_save").save_metadata(metadata)
	for locale: String in ["en", "es", "pt_BR"]:
		settings = _settings(app)
		await create_timer(0.2).timeout
		settings.call("_on_option_pressed", &"language", locale)
		settings.call("_save_and_close")
		await create_timer(0.2).timeout
		var expected_play := "PLAY" if locale == "en" else ("JUGAR" if locale == "es" else "JOGAR")
		var play := app.find_child("MainPlayButton", true, false) as Button
		_expect(play.text == expected_play, "Home play button must follow " + locale)
		if locale == "en":
			_expect(UI_TRANSLATIONS.text("RODADA 02") == "ROUND 02", "Formatted translation must preserve padded round numbers")
		settings = _settings(app)
		await create_timer(0.2).timeout
		for tab: String in ["general", "controls", "graphics", "audio", "interface", "about"]:
			settings.call("show_tab", StringName(tab))
			await _capture(app, locale + "-" + tab)
		var version_copy := UI_TRANSLATIONS.text("Versão 0.2.1\nSinuca original para Android e PC, construída com Godot Engine.")
		_expect(_label(settings, version_copy) != null, "About must show application version in " + locale)
		settings.call("_discard_and_close")
		await create_timer(0.2).timeout
	_expect(UI_TRANSLATIONS.text("Nível 3   •   25 / 90 XP").begins_with("Nível 3"), "Formatted translation must preserve numbers")
	settings = _settings(app)
	await create_timer(0.2).timeout
	settings.call("_on_switch_toggled", false, &"high_contrast")
	settings.call("_save_and_close")
	await create_timer(0.2).timeout
	settings = _settings(app)
	await create_timer(0.2).timeout
	settings.call("show_tab", &"interface")
	await _capture(app, "contrast-off")
	settings.call("_on_switch_toggled", true, &"high_contrast")
	settings.call("_save_and_close")
	await create_timer(0.2).timeout
	app.set("current_mode", &"practice")
	app.call("show_match")
	await create_timer(0.3).timeout
	var game := app.get("game") as Node
	if bool(game.get("ball_in_hand")):
		game.call("_finish_ball_in_hand_placement")
	for quality: String in ["low", "medium", "high", "auto"]:
		settings = _settings(app)
		await create_timer(0.2).timeout
		var hud := app.get("turn_label") as Label
		settings.call("_on_option_pressed", &"graphics", quality)
		settings.call("_on_option_pressed", &"text_scale", 0.9 if quality == "low" else 1.15)
		var cue_position: Vector2 = game.call("_ball_by_number", 0).position
		settings.call("_save_and_close")
		await create_timer(0.3).timeout
		_expect(game.get("_resolved_graphics_quality") == StringName("medium" if quality == "auto" else quality), "Graphics must apply to the current match: " + quality)
		_expect(game.call("_ball_by_number", 0).position == cue_position, "Applying preferences must preserve ball positions")
		_expect(hud.get_theme_font_size("font_size") == MobileUIPolicy.font_size(20, data.settings), "Current HUD font must match saved text scale")
		_expect(not bool(game.get("paused")), "Saving must resume the match")
		await _capture(app, "match-" + quality)
	for locale: String in ["en", "es", "pt_BR"]:
		settings = _settings(app)
		await create_timer(0.2).timeout
		settings.call("_on_option_pressed", &"language", locale)
		settings.call("_save_and_close")
		await create_timer(0.2).timeout
		_expect(app.get("game") == game and not bool(game.get("paused")), "Changing language must preserve the current match")
		var group_label := app.get("group_label") as Label
		var expected_group := "Open table" if locale == "en" else ("Mesa abierta" if locale == "es" else "Mesa aberta")
		_expect(group_label.text == expected_group, "Existing match HUD must follow " + locale)
		await _capture(app, "match-language-" + locale)
	for action: String in ["credits", "quit"]:
		settings = _settings(app)
		await create_timer(0.2).timeout
		settings.call("_request_credits" if action == "credits" else "_request_quit")
		await create_timer(0.2).timeout
		var dismissal := _button(app.get("modal"), String(TranslationServer.translate("close" if action == "credits" else "cancel")))
		_expect(dismissal != null, "Global dialog must have a dismiss action")
		if dismissal != null:
			dismissal.pressed.emit()
		await create_timer(0.2).timeout
		_expect(app.get("modal") == null and not bool(game.get("paused")), "Closing " + action + " must resume gameplay")
	var app_shell: RefCounted = app.get("_app_shell")
	var events := root.get_node("EventManager")
	data.settings.notifications_enabled = false
	events.emit_signal("event_started", "event_halloween_2026")
	_expect(app_shell.get("_mission_completed_titles").is_empty(), "Disabled notifications must suppress event notices")
	data.settings.notifications_enabled = true
	events.emit_signal("event_started", "event_halloween_2026")
	_expect(not app_shell.get("_mission_completed_titles").is_empty(), "Enabled notifications must receive actual event signals")
	await create_timer(0.2).timeout
	game.call("set_power", 0.2)
	_expect(game.call("shoot"), "A real shot must remain available after settings flows")
	var frame_times: Array[float] = []
	var last_frame := Time.get_ticks_usec()
	var frame_deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < frame_deadline:
		await process_frame
		var now := Time.get_ticks_usec()
		frame_times.append(float(now - last_frame) / 1000.0)
		last_frame = now
	frame_times.sort()
	_metrics = {"platform":OS.get_name(), "frame_count":frame_times.size(), "median_ms":frame_times[int(frame_times.size() * 0.5)], "p95_ms":frame_times[int(frame_times.size() * 0.95)], "maximum_ms":frame_times.back(), "memory_bytes":Performance.get_monitor(Performance.MEMORY_STATIC)}
	print("SETTINGS_RUNTIME_METRICS ", JSON.stringify(_metrics))
	app.call("show_main_menu")
	await create_timer(0.2).timeout
	if _failures.is_empty():
		print("SETTINGS_INTEGRATION_TESTS_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)
