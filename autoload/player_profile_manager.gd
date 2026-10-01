extends Node

signal profile_loaded(profile: Dictionary)
signal profile_changed(profile: Dictionary)
signal sync_state_changed(state: String, details: Dictionary)
signal sync_conflict(conflict: Dictionary)
signal runtime_profile_applied(game_state: Dictionary)
signal identity_state_changed

const AUTOSAVE_SECONDS := 20.0
const RETRY_SECONDS := 30.0
const AUTH_CHOICE_COMPLETED_KEY := "auth_choice_completed"
const AUTH_MODE_KEY := "auth_mode"
const AUTH_MODE_GUEST := "GUEST"
const AUTH_MODE_EPIC := "EPIC"
const AUTH_MODE_GOOGLE := "GOOGLE"
const AUTH_PRODUCT_USER_ID_KEY := "auth_product_user_id"
const GOOGLE_IDENTITY_PROVIDER := preload("res://systems/auth/google_identity_provider.gd")
const CLOUD_APPLY_STATUSES: Array[String] = ["DOWNLOADED", "DOWNLOADED_INITIAL", "DOWNLOADED_ACCOUNT", "DOWNLOADED_NEWER", "MERGED"]

var current_profile: Dictionary = {}
var profile_dirty := false
var local_save: LocalProfileSaveService
var platform_service := ProfilePlatformService.new()
var transaction_queue: ProfileTransactionQueue
var cloud_save: EOSCloudSaveService
var sync_manager: ProfileSyncManager
var google_identity_provider: Node
var installation_id := ""
var _applying_profile := false
var _sync_requested := false
var _sync_in_progress := false
var _autosave_timer: Timer
var _retry_timer: Timer
var _google_session_active := false
var _authentication_in_progress := false
var _last_sync_result: Dictionary = {}

func _ready() -> void:
	google_identity_provider = GOOGLE_IDENTITY_PROVIDER.new()
	google_identity_provider.name = "GoogleIdentityProvider"
	add_child(google_identity_provider)
	var storage_directory := _storage_directory()
	local_save = LocalProfileSaveService.new(storage_directory)
	if storage_directory == "user://profile-tests" and not local_save.reset_test_storage():
		push_error("Nao foi possivel limpar o perfil isolado dos testes.")
	installation_id = platform_service.load_or_create_installation_id(local_save)
	current_profile = local_save.load_profile()
	if current_profile.is_empty():
		current_profile = local_save.create_default_profile(installation_id, platform_service.platform_name(), SaveService.data)
		local_save.save_profile(current_profile)
	else:
		current_profile = PlayerProfile.normalize(current_profile, installation_id, platform_service.platform_name(), SaveService.data)
		_apply_profile_game_state(current_profile)
	transaction_queue = ProfileTransactionQueue.new(local_save)
	var replay_result := transaction_queue.replay_pending(current_profile)
	if not Array(replay_result.replayed).is_empty():
		current_profile = replay_result.profile
		current_profile.metadata.installation_id = installation_id
		current_profile.metadata.device_id = installation_id
		current_profile.metadata.platform = platform_service.platform_name()
		local_save.save_profile(current_profile)
		_apply_profile_game_state(current_profile)
	cloud_save = EOSCloudSaveService.new()
	cloud_save.name = "EOSCloudSaveService"
	add_child(cloud_save)
	sync_manager = ProfileSyncManager.new()
	sync_manager.name = "ProfileSyncManager"
	add_child(sync_manager)
	sync_manager.configure(local_save, cloud_save, transaction_queue)
	sync_manager.conflict_detected.connect(_on_conflict_detected)
	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = AUTOSAVE_SECONDS
	_autosave_timer.autostart = true
	_autosave_timer.timeout.connect(_on_autosave_timeout)
	add_child(_autosave_timer)
	_retry_timer = Timer.new()
	_retry_timer.wait_time = RETRY_SECONDS
	_retry_timer.autostart = true
	_retry_timer.timeout.connect(_on_retry_timeout)
	add_child(_retry_timer)
	profile_loaded.emit(snapshot())
	_start_online_services.call_deferred()

func snapshot() -> Dictionary:
	return current_profile.duplicate(true)

func capture_game_state(game_state: Dictionary) -> bool:
	if _applying_profile or current_profile.is_empty():
		return true
	var stored_game_state: Variant = current_profile.get("game_state")
	if stored_game_state is Dictionary and PlayerProfile.game_states_equal(stored_game_state, game_state):
		return true
	current_profile = PlayerProfile.refresh_from_game_state(current_profile, game_state, true)
	current_profile.metadata.installation_id = installation_id
	current_profile.metadata.device_id = installation_id
	current_profile.metadata.platform = platform_service.platform_name()
	profile_dirty = true
	var saved := save_local()
	if saved:
		profile_changed.emit(snapshot())
		request_sync()
	return saved

func save_local() -> bool:
	if current_profile.is_empty():
		return false
	var saved := local_save.save_profile(current_profile)
	if saved:
		profile_dirty = false
	return saved

func mark_dirty() -> void:
	profile_dirty = true

func record_transaction(operation: String, item_id: String, amount: int, source: String, payload: Dictionary = {}, transaction_id: String = "") -> Dictionary:
	if current_profile.is_empty() or transaction_queue == null:
		return {}
	var transaction := transaction_queue.enqueue(
		operation, item_id, amount, source,
		String(current_profile.identity.get("player_id", installation_id)), installation_id, payload, transaction_id
	)
	if transaction.is_empty():
		return {}
	var applied: Array = current_profile.metadata.get("applied_transaction_ids", [])
	applied.append(String(transaction.transaction_id))
	if applied.size() > 512:
		applied = applied.slice(applied.size() - 512)
	current_profile.metadata.applied_transaction_ids = applied
	profile_dirty = true
	return transaction

func request_sync() -> void:
	_sync_requested = true

func requires_first_run_auth() -> bool:
	if local_save == null or local_save.base_dir != "user://profile":
		return false
	return not bool(local_save.load_metadata().get(AUTH_CHOICE_COMPLETED_KEY, false))

func auth_mode() -> String:
	if local_save == null:
		return ""
	return String(local_save.load_metadata().get(AUTH_MODE_KEY, ""))

func continue_as_guest() -> bool:
	_google_session_active = false
	var saved := _save_auth_choice(AUTH_MODE_GUEST)
	identity_state_changed.emit()
	return saved

func is_google_sign_in_available() -> bool:
	return google_identity_provider != null and google_identity_provider.is_available() and EOSManager.is_configured()

func google_sign_in_status() -> String:
	if google_identity_provider == null:
		return "O login Google ainda nao foi inicializado."
	if not EOSManager.is_configured():
		return EOSManager.configuration_error()
	return google_identity_provider.configuration_error()

func is_google_account_connected() -> bool:
	return _google_session_active and auth_mode() == AUTH_MODE_GOOGLE and EOSManager.is_ready() \
		and saved_account_product_user_id() == HAuth.product_user_id

func saved_account_product_user_id() -> String:
	if local_save == null:
		return ""
	# The account choice belongs to this installation, independently of profiles
	# downloaded from another platform or temporarily authenticated guests.
	return String(local_save.load_metadata().get(AUTH_PRODUCT_USER_ID_KEY,
		current_profile.get("identity", {}).get("eos_product_user_id", "")))

func is_authenticating() -> bool:
	return _authentication_in_progress

func can_synchronize_identity() -> bool:
	return not _authentication_in_progress \
		and (auth_mode() != AUTH_MODE_GOOGLE or is_google_account_connected())

func synchronize_now(prefer_existing_cloud: bool = false) -> Dictionary:
	if not can_synchronize_identity():
		return {"status":"OFFLINE", "error":"account_identity_not_restored", "profile":snapshot()}
	if _sync_in_progress or current_profile.is_empty():
		return {"status":"BUSY", "profile":snapshot()}
	_sync_in_progress = true
	_sync_requested = false
	sync_state_changed.emit("SYNCING", {})
	var result: Dictionary = await sync_manager.sync_profile(current_profile, prefer_existing_cloud)
	var status_value := String(result.get("status", "ERROR"))
	if result.get("profile") is Dictionary:
		var synced_profile: Dictionary = result.profile
		if synced_profile != current_profile:
			current_profile = synced_profile.duplicate(true)
			if _status_applies_cloud_profile(status_value):
				_apply_profile_game_state(current_profile)
		var rebound_profile := _restore_authenticated_identity(current_profile)
		if rebound_profile != current_profile:
			current_profile = rebound_profile
			if not local_save.save_profile(current_profile):
				status_value = "ERROR"
				result["status"] = status_value
				result["error"] = "authenticated_identity_save_failed"
		result["profile"] = snapshot()
	_last_sync_result = result.duplicate(true)
	_sync_in_progress = false
	sync_state_changed.emit(status_value, result.duplicate(true))
	return result

func last_sync_status() -> String:
	return String(_last_sync_result.get("status", ""))

func sign_in_with_epic_account() -> bool:
	if _authentication_in_progress:
		return false
	_authentication_in_progress = true
	identity_state_changed.emit()
	while _sync_in_progress:
		await sync_state_changed
	var previous_product_user_id := String(current_profile.get("identity", {}).get("eos_product_user_id", ""))
	var authenticated := await EOSManager.sign_in_with_account_portal()
	_authentication_in_progress = false
	if not authenticated:
		identity_state_changed.emit()
		return false
	_google_session_active = false
	_bind_authenticated_identity(AUTH_MODE_EPIC)
	if not _save_auth_choice(AUTH_MODE_EPIC):
		identity_state_changed.emit()
		return false
	identity_state_changed.emit()
	await synchronize_now(_account_identity_changed(previous_product_user_id))
	return true

func sign_in_with_google_account() -> bool:
	# Repeated taps or revisiting the profile must reuse the current session.
	if is_google_account_connected():
		return true
	if _authentication_in_progress:
		return false
	_authentication_in_progress = true
	identity_state_changed.emit()
	while _sync_in_progress:
		await sync_state_changed
	var previous_product_user_id := String(current_profile.get("identity", {}).get("eos_product_user_id", ""))
	var authenticated := await _authenticate_with_google(true)
	_authentication_in_progress = false
	if not authenticated:
		identity_state_changed.emit()
		return false
	if not _save_auth_choice(AUTH_MODE_GOOGLE):
		identity_state_changed.emit()
		return false
	identity_state_changed.emit()
	await synchronize_now(_account_identity_changed(previous_product_user_id))
	return true

func resolve_conflict_with_local() -> Dictionary:
	var result: Dictionary = await sync_manager.force_upload(current_profile, "RESOLVED_LOCAL")
	if result.get("profile") is Dictionary:
		current_profile = Dictionary(result.profile).duplicate(true)
	return result

func resolve_conflict_with_cloud() -> Dictionary:
	var download: Dictionary = await cloud_save.download_profile()
	if not bool(download.get("ok", false)) or not bool(download.get("exists", false)):
		return {"status":"ERROR", "profile":snapshot()}
	var result := sync_manager.force_adopt(download.profile, "RESOLVED_CLOUD")
	if result.get("profile") is Dictionary:
		current_profile = Dictionary(result.profile).duplicate(true)
		_apply_profile_game_state(current_profile)
	return result

func _start_online_services() -> void:
	if _storage_directory() != "user://profile":
		sync_state_changed.emit("OFFLINE", {"reason":"test_storage_scope"})
		return
	var persisted_google_login := auth_mode() == AUTH_MODE_GOOGLE
	# Never invoke Credential Manager on startup: even its auto-select flow can
	# display UI. A mismatched installation stays offline with its account saved.
	if await EOSManager.ensure_ready(not persisted_google_login):
		if persisted_google_login and not _restore_persisted_google_identity():
			identity_state_changed.emit()
			sync_state_changed.emit("OFFLINE", {"reason":"google_reauthentication_required"})
			return
		_bind_authenticated_identity(AUTH_MODE_GOOGLE if _google_session_active else auth_mode())
		identity_state_changed.emit()
		await _synchronize_on_startup()
	else:
		sync_state_changed.emit("OFFLINE", {"error":EOSManager.last_error})
		request_sync()

func _synchronize_on_startup(prefer_existing_cloud: bool = false) -> Dictionary:
	var result := await synchronize_now(prefer_existing_cloud)
	if String(result.get("status", "ERROR")) in ["ERROR", "OFFLINE", "BUSY"]:
		request_sync()
	return result

func _authenticate_with_google(interactive: bool) -> bool:
	if google_identity_provider == null:
		return false
	var identity_result: Dictionary = await google_identity_provider.sign_in(interactive)
	if not bool(identity_result.get("ok", false)):
		if interactive:
			EOSManager.set_identity_error(String(identity_result.get("message", "Login Google nao concluido.")))
		return false
	var id_token := String(identity_result.get("id_token", ""))
	identity_result["id_token"] = ""
	var display_name := String(identity_result.get("display_name", ""))
	var expected_product_user_id := "" if interactive else saved_account_product_user_id()
	var authenticated := await EOSManager.sign_in_with_google_id_token(id_token, display_name, expected_product_user_id)
	id_token = ""
	if not authenticated:
		return false
	_google_session_active = true
	_bind_authenticated_identity(AUTH_MODE_GOOGLE)
	return true

func can_reuse_persisted_google_identity(stored_product_user_id: String, active_product_user_id: String) -> bool:
	return auth_mode() == AUTH_MODE_GOOGLE \
		and not stored_product_user_id.is_empty() \
		and stored_product_user_id == active_product_user_id

func _restore_persisted_google_identity() -> bool:
	var stored_product_user_id := saved_account_product_user_id()
	_google_session_active = can_reuse_persisted_google_identity(stored_product_user_id, HAuth.product_user_id)
	if _google_session_active:
		HAuth.display_name = String(current_profile.get("identity", {}).get("display_name", HAuth.display_name))
	return _google_session_active

func _bind_authenticated_identity(provider: String = "") -> void:
	if not EOSManager.is_ready():
		return
	var resolved_provider := provider if provider in [AUTH_MODE_GUEST, AUTH_MODE_EPIC, AUTH_MODE_GOOGLE] else AUTH_MODE_GUEST
	var previous_player_id := String(current_profile.identity.get("eos_product_user_id", ""))
	current_profile = PlayerProfile.bind_eos_identity(current_profile, HAuth.product_user_id, HAuth.display_name, resolved_provider)
	# A refreshed account nickname is identity metadata, not gameplay progress.
	# Incrementing the save revision for it made every relaunch look like an
	# offline economy edit and blocked newer Android purchases on the PC.
	if int(current_profile.metadata.get("revision", 0)) > 0 and previous_player_id != HAuth.product_user_id:
		current_profile.metadata.revision = int(current_profile.metadata.revision) + 1
		current_profile.metadata.last_modified = int(Time.get_unix_time_from_system())
		current_profile.metadata.installation_id = installation_id
		current_profile.metadata.device_id = installation_id
		current_profile.metadata.platform = platform_service.platform_name()
	local_save.save_profile(current_profile)

func _account_identity_changed(previous_product_user_id: String) -> bool:
	return previous_product_user_id.is_empty() or previous_product_user_id != HAuth.product_user_id

func _status_applies_cloud_profile(status_value: String) -> bool:
	return status_value in CLOUD_APPLY_STATUSES

func _restore_authenticated_identity(profile: Dictionary) -> Dictionary:
	if not can_synchronize_identity():
		return profile
	var provider := auth_mode()
	if not EOSManager.is_ready() or provider not in [AUTH_MODE_EPIC, AUTH_MODE_GOOGLE] or HAuth.product_user_id.is_empty():
		return profile
	return PlayerProfile.bind_eos_identity(profile, HAuth.product_user_id, HAuth.display_name, provider)

func _save_auth_choice(mode: String) -> bool:
	if local_save == null or mode not in [AUTH_MODE_GUEST, AUTH_MODE_EPIC, AUTH_MODE_GOOGLE]:
		return false
	var metadata := local_save.load_metadata()
	metadata[AUTH_CHOICE_COMPLETED_KEY] = true
	metadata[AUTH_MODE_KEY] = mode
	metadata[AUTH_PRODUCT_USER_ID_KEY] = HAuth.product_user_id if mode != AUTH_MODE_GUEST else ""
	metadata["auth_choice_updated_at"] = int(Time.get_unix_time_from_system())
	return local_save.save_metadata(metadata)

func _apply_profile_game_state(profile: Dictionary) -> void:
	if not profile.get("game_state") is Dictionary or Dictionary(profile.game_state).is_empty():
		return
	_applying_profile = true
	SaveService.data = Dictionary(profile.game_state).duplicate(true)
	_applying_profile = false
	runtime_profile_applied.emit(SaveService.data.duplicate(true))

func _on_autosave_timeout() -> void:
	if profile_dirty:
		save_local()

func _on_retry_timeout() -> void:
	if _sync_in_progress or _authentication_in_progress:
		return
	if _sync_requested or not transaction_queue.pending().is_empty():
		if not EOSManager.is_ready():
			await EOSManager.ensure_ready(auth_mode() != AUTH_MODE_GOOGLE)
		if auth_mode() == AUTH_MODE_GOOGLE:
			_restore_persisted_google_identity()
			identity_state_changed.emit()
		if not can_synchronize_identity():
			return
		if EOSManager.is_ready():
			await synchronize_now()

func _on_conflict_detected(conflict: Dictionary) -> void:
	sync_conflict.emit(conflict)

func _notification(notification_code: int) -> void:
	if notification_code in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if profile_dirty:
			save_local()
	elif notification_code in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		request_sync()

func _storage_directory() -> String:
	for argument_value: Variant in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		var argument := String(argument_value).replace("\\", "/").trim_prefix("--")
		if argument.trim_prefix("res://").trim_prefix("./").begins_with("tests/"):
			return "user://profile-tests"
		if argument.begins_with("visual-test-") or argument.begins_with("watch-") or argument.ends_with("-smoke"):
			return "user://profile-automation"
	return "user://profile"
