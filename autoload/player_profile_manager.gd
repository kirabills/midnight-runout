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
var cloud_dirty := true
var _retry_attempt := 0
var _backgrounded := false
var _closing := false
var _local_commit_in_progress := false
const RETRY_DELAYS: Array[float] = [2.0, 5.0, 10.0, 30.0, 60.0]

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
	# Reload listeners may save during normalization. Capture the confirmed base
	# first, before those writes can rotate the previous profile backup.
	var confirmed_context := local_save.load_confirmed_profile()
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
	sync_manager.configure(local_save, cloud_save, transaction_queue, confirmed_context)
	sync_manager.current_profile_provider = _sync_snapshot
	sync_manager.conflict_detected.connect(_on_conflict_detected)
	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = AUTOSAVE_SECONDS
	_autosave_timer.autostart = true
	_autosave_timer.timeout.connect(_on_autosave_timeout)
	add_child(_autosave_timer)
	_retry_timer = Timer.new()
	_retry_timer.wait_time = RETRY_SECONDS
	_retry_timer.one_shot = true
	_retry_timer.timeout.connect(_on_retry_timeout)
	add_child(_retry_timer)
	profile_loaded.emit(snapshot())
	_start_online_services.call_deferred()

func snapshot() -> Dictionary:
	return current_profile.duplicate(true)

func _sync_snapshot() -> Dictionary:
	# Gameplay may be inside a batched operation using persist=false. Capture it
	# before applying a remote response rather than overlooking unsaved edits.
	if not _applying_profile:
		capture_game_state(SaveService.data)
	return snapshot()

func capture_game_state(game_state: Dictionary, persist: bool = true) -> bool:
	if _applying_profile or current_profile.is_empty():
		return true
	var stored_game_state: Variant = current_profile.get("game_state")
	if stored_game_state is Dictionary and PlayerProfile.game_states_equal(stored_game_state, game_state):
		return save_local() if profile_dirty and persist else true
	current_profile = PlayerProfile.refresh_from_game_state(current_profile, game_state, true)
	current_profile.metadata.installation_id = installation_id
	current_profile.metadata.device_id = installation_id
	current_profile.metadata.platform = platform_service.platform_name()
	profile_dirty = true
	cloud_dirty = true
	if not persist:
		return true
	var saved := save_local()
	if saved:
		profile_changed.emit(snapshot())
		request_sync()
	return saved

func save_local() -> bool:
	if _local_commit_in_progress:
		return false
	if current_profile.is_empty():
		return false
	var saved := local_save.save_profile(current_profile)
	if saved:
		profile_dirty = false
	else:
		print("[LOCAL_SAVE] PROFILE_COMMIT_FAILED revision=%d" % int(current_profile.metadata.revision))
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
	current_profile.metadata.applied_transaction_ids = PlayerProfile.retain_transaction_ids(applied, transaction_queue.pending_ids())
	profile_dirty = true
	return transaction

func request_sync() -> void:
	if _local_commit_in_progress:
		_sync_requested = true
		return
	if _closing or not is_inside_tree():
		return
	_sync_requested = true
	cloud_dirty = true
	if _retry_timer != null and _retry_timer.is_stopped() and not _backgrounded and not _closing and last_sync_status() != "SYNC_CONFLICT" and _storage_directory() == "user://profile" and EOSManager.is_configured():
		_retry_timer.start(RETRY_DELAYS[mini(_retry_attempt, RETRY_DELAYS.size() - 1)])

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
		and (auth_mode() != AUTH_MODE_GOOGLE or is_google_account_connected()) \
		and (auth_mode() != AUTH_MODE_EPIC or can_reuse_persisted_epic_identity(saved_account_product_user_id(), HAuth.product_user_id))

func synchronize_now(prefer_existing_cloud: bool = false) -> Dictionary:
	if _closing or _backgrounded:
		return {"status":"OFFLINE", "profile":snapshot()}
	if not can_synchronize_identity():
		return {"status":"OFFLINE", "error":"account_identity_not_restored", "profile":snapshot()}
	if _local_commit_in_progress or _sync_in_progress or current_profile.is_empty():
		return {"status":"BUSY", "profile":snapshot()}
	_sync_in_progress = true
	_sync_requested = false
	sync_state_changed.emit("SYNCING", {})
	var result: Dictionary = await sync_manager.sync_profile(snapshot(), prefer_existing_cloud)
	var status_value := String(result.get("status", "ERROR"))
	if result.get("profile") is Dictionary and (bool(result.get("local_committed", false)) or status_value not in ["ERROR", "OFFLINE", "BUSY", "SYNC_CONFLICT", "LOCAL_CHANGED"]):
		var synced_profile: Dictionary = result.profile
		if synced_profile != current_profile:
			current_profile = synced_profile.duplicate(true)
			if _status_applies_cloud_profile(status_value) or bool(result.get("apply_game_state", false)):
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
	cloud_dirty = bool(result.get("cloud_dirty", status_value in ["ERROR", "OFFLINE", "BUSY", "SYNC_CONFLICT", "LOCAL_CHANGED"]))
	if status_value in ["ERROR", "OFFLINE"] and bool(result.get("retryable", true)):
		_retry_attempt = mini(_retry_attempt + 1, RETRY_DELAYS.size() - 1)
		request_sync()
	elif cloud_dirty and status_value != "SYNC_CONFLICT" and bool(result.get("retryable", true)):
		_retry_attempt = 0
		request_sync()
	else:
		_retry_attempt = 0
		_sync_requested = false
		_retry_timer.stop()
	sync_state_changed.emit(status_value, result.duplicate(true))
	return result

func last_sync_status() -> String:
	return String(_last_sync_result.get("status", ""))

func last_sync_result() -> Dictionary:
	return _last_sync_result.duplicate(true)

func sign_in_with_epic_account() -> bool:
	if _local_commit_in_progress or _authentication_in_progress:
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
	if _local_commit_in_progress or _authentication_in_progress:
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
	if _local_commit_in_progress or _sync_in_progress or _authentication_in_progress or _closing:
		return {"status":"BUSY", "profile":snapshot()}
	_sync_in_progress = true
	var result: Dictionary = await sync_manager.force_upload(snapshot(), "RESOLVED_LOCAL")
	if result.get("profile") is Dictionary and (String(result.get("status", "")) == "RESOLVED_LOCAL" or bool(result.get("local_committed", false))):
		current_profile = Dictionary(result.profile).duplicate(true)
	_sync_in_progress = false
	_finish_resolution(result)
	return result

func resolve_conflict_with_cloud() -> Dictionary:
	if _local_commit_in_progress or _sync_in_progress or _authentication_in_progress or _closing:
		return {"status":"BUSY", "profile":snapshot()}
	_sync_in_progress = true
	var result := await sync_manager.resolve_with_cloud(snapshot())
	if result.get("profile") is Dictionary and (String(result.get("status", "")) == "RESOLVED_CLOUD" or bool(result.get("local_committed", false))):
		current_profile = Dictionary(result.profile).duplicate(true)
		_apply_profile_game_state(current_profile)
	_sync_in_progress = false
	_finish_resolution(result)
	return result

func _finish_resolution(result: Dictionary) -> void:
	_last_sync_result = result.duplicate(true)
	cloud_dirty = bool(result.get("cloud_dirty", String(result.get("status", "")) in ["ERROR", "BUSY", "LOCAL_CHANGED"]))
	sync_state_changed.emit(String(result.get("status", "ERROR")), result)
	if cloud_dirty and bool(result.get("retryable", true)):
		request_sync()

func _start_online_services() -> void:
	if _storage_directory() != "user://profile":
		sync_state_changed.emit("OFFLINE", {"reason":"test_storage_scope"})
		return
	var persisted_google_login := auth_mode() == AUTH_MODE_GOOGLE
	# Never invoke Credential Manager on startup: even its auto-select flow can
	# display UI. A mismatched installation stays offline with its account saved.
	if await EOSManager.ensure_ready(not persisted_google_login):
		if _closing or not is_inside_tree():
			return
		if persisted_google_login and not _restore_persisted_google_identity():
			identity_state_changed.emit()
			sync_state_changed.emit("OFFLINE", {"reason":"google_reauthentication_required"})
			return
		if auth_mode() == AUTH_MODE_EPIC and not can_reuse_persisted_epic_identity(saved_account_product_user_id(), HAuth.product_user_id):
			identity_state_changed.emit()
			sync_state_changed.emit("OFFLINE", {"reason":"epic_reauthentication_required"})
			return
		while _local_commit_in_progress:
			await get_tree().process_frame
		if _closing:
			return
		_bind_authenticated_identity(AUTH_MODE_GOOGLE if _google_session_active else auth_mode())
		identity_state_changed.emit()
		await _synchronize_on_startup()
	else:
		sync_state_changed.emit("OFFLINE", {"error":EOSManager.last_error})
		if EOSManager.is_authentication_retryable():
			request_sync()

func _synchronize_on_startup(prefer_existing_cloud: bool = false) -> Dictionary:
	var result := await synchronize_now(prefer_existing_cloud)
	if String(result.get("status", "ERROR")) in ["ERROR", "OFFLINE", "BUSY"] and bool(result.get("retryable", true)):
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

func can_reuse_persisted_epic_identity(stored_product_user_id: String, active_product_user_id: String) -> bool:
	return auth_mode() == AUTH_MODE_EPIC \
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
	if _local_commit_in_progress:
		return
	if profile_dirty:
		# A caller can roll gameplay back after a failed save. Capture the active
		# data again rather than later committing the failed attempt's snapshot.
		capture_game_state(SaveService.data)

func _on_retry_timeout() -> void:
	if _sync_in_progress or _authentication_in_progress or _backgrounded or _closing:
		_sync_requested = not _closing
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
		else:
			if EOSManager.is_authentication_retryable():
				_retry_attempt = mini(_retry_attempt + 1, RETRY_DELAYS.size() - 1)
				request_sync()

func _on_conflict_detected(conflict: Dictionary) -> void:
	sync_conflict.emit(conflict)

func _notification(notification_code: int) -> void:
	if notification_code == NOTIFICATION_APPLICATION_PAUSED:
		_backgrounded = true
		if _retry_timer != null:
			_retry_timer.stop()
	elif notification_code == NOTIFICATION_APPLICATION_RESUMED:
		_backgrounded = false
		_retry_attempt = 0
	elif notification_code == NOTIFICATION_WM_CLOSE_REQUEST:
		_closing = true
		if _retry_timer != null:
			_retry_timer.stop()
	if notification_code in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if profile_dirty:
			save_local()
	elif notification_code in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		request_sync()

func _exit_tree() -> void:
	_closing = true
	if is_instance_valid(_retry_timer):
		_retry_timer.stop()
	if is_instance_valid(_autosave_timer):
		_autosave_timer.stop()

func _storage_directory() -> String:
	for argument_value: Variant in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		var argument := String(argument_value).replace("\\", "/").trim_prefix("--")
		if argument.trim_prefix("res://").trim_prefix("./").begins_with("tests/"):
			return "user://profile-tests"
		if argument.begins_with("visual-test-") or argument.begins_with("watch-") or argument.ends_with("-smoke"):
			return "user://profile-automation"
	return "user://profile"
