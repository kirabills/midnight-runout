extends Node

signal status_changed(message: String, is_error: bool)
signal ready_changed(is_ready: bool)
signal stopping
signal setup_finished

const PRODUCT_NAME_SETTING := "eos/product_name"
const PRODUCT_VERSION_SETTING := "eos/product_version"
const PRODUCT_ID_SETTING := "eos/product_id"
const SANDBOX_ID_SETTING := "eos/sandbox_id"
const DEPLOYMENT_ID_SETTING := "eos/deployment_id"
const CLIENT_ID_SETTING := "eos/client_id"
const CLIENT_SECRET_SETTING := "eos/client_secret"
const ENCRYPTION_KEY_SETTING := "eos/encryption_key"
const NETWORK_TIMEOUT_SETTING := "eos/network_timeout_seconds"
const LOCAL_CREDENTIALS_PATH := "res://eos_credentials.local.cfg"
const PERSISTENT_AUTH_MARKER_PATH := "user://profile/eos_persistent_auth.marker"

enum ServiceState { OFFLINE, INITIALIZING, AUTHENTICATING, READY, ERROR }

var state: ServiceState = ServiceState.OFFLINE
var last_error: String = ""
var _setup_started := false
var _platform_created := false
var _shutting_down := false
var _device_product_user_id := ""
var _native_release_pending := false
var _authentication_timed_out := false
var _last_auth_result_code: int = EOS.Result.Success
var _local_credentials := ConfigFile.new()
var _local_credentials_loaded := false

func _ready() -> void:
	EOSGRuntime.set_process(false)
	HAuth.callback_waiter = _await_eos

func is_ready() -> bool:
	return not _shutting_down and not _authentication_timed_out and _platform_created and state == ServiceState.READY and not HAuth.product_user_id.is_empty() and EOS.Connect.ConnectInterface.get_login_status(HAuth.product_user_id) == EOS.LoginStatus.LoggedIn

func is_authentication_retryable() -> bool:
	return not _shutting_down and not _authentication_timed_out and _last_auth_result_code in [EOS.Result.Success, EOS.Result.DuplicateNotAllowed, EOS.Result.NoConnection, EOS.Result.NetworkDisconnected, EOS.Result.ServiceFailure, EOS.Result.TooManyRequests, EOS.Result.ApplicationSuspended, EOS.Result.OperationWillRetry]

func is_configured() -> bool:
	return not _credential(PRODUCT_ID_SETTING, "EOS_PRODUCT_ID").is_empty() \
		and not _credential(SANDBOX_ID_SETTING, "EOS_SANDBOX_ID").is_empty() \
		and not _credential(DEPLOYMENT_ID_SETTING, "EOS_DEPLOYMENT_ID").is_empty() \
		and not _credential(CLIENT_ID_SETTING, "EOS_CLIENT_ID").is_empty() \
		and not _credential(CLIENT_SECRET_SETTING, "EOS_CLIENT_SECRET").is_empty()

func is_cloud_storage_configured() -> bool:
	# EOS PlayerDataStorage encrypts files and rejects writes when this key is
	# absent. The key is never exposed to callers.
	return is_configured() and _is_valid_encryption_key(_credential(ENCRYPTION_KEY_SETTING, "EOS_ENCRYPTION_KEY"))

func configuration_error() -> String:
	if is_configured():
		return ""
	return "EOS ainda não foi configurado. Execute tools/provision_eos_credentials.ps1 antes de iniciar ou exportar o jogo."

func ensure_ready(allow_persistent_account_auth: bool = true) -> bool:
	if _shutting_down or _authentication_timed_out:
		return false
	if is_ready():
		return true
	if _setup_started:
		await setup_finished
		return is_ready()
	if not is_configured():
		_fail(configuration_error())
		return false

	_setup_started = true
	if not _platform_created:
		state = ServiceState.INITIALIZING
		status_changed.emit("Inicializando Epic Online Services…", false)
		var credentials := HCredentials.new()
		credentials.product_name = String(ProjectSettings.get_setting(PRODUCT_NAME_SETTING, "Midnight Runout"))
		credentials.product_version = String(ProjectSettings.get_setting(PRODUCT_VERSION_SETTING, "1.0.0"))
		credentials.product_id = _credential(PRODUCT_ID_SETTING, "EOS_PRODUCT_ID")
		credentials.sandbox_id = _credential(SANDBOX_ID_SETTING, "EOS_SANDBOX_ID")
		credentials.deployment_id = _credential(DEPLOYMENT_ID_SETTING, "EOS_DEPLOYMENT_ID")
		credentials.client_id = _credential(CLIENT_ID_SETTING, "EOS_CLIENT_ID")
		credentials.client_secret = _credential(CLIENT_SECRET_SETTING, "EOS_CLIENT_SECRET")
		credentials.encryption_key = _credential(ENCRYPTION_KEY_SETTING, "EOS_ENCRYPTION_KEY")

		# The SDK still ticks every frame, but its work is capped tightly for entry-level
		# Android devices. Network work itself remains event-driven.
		HPlatform.tick_budget_in_milliseconds = 1
		HPlatform.task_network_timeout_seconds = float(ProjectSettings.get_setting(NETWORK_TIMEOUT_SETTING, 12.0))
		var setup_ok: bool = await HPlatform.setup_eos_async(credentials)
		if _shutting_down:
			_setup_started = false
			return false
		if not setup_ok:
			_setup_started = false
			_fail("Não foi possível inicializar o Epic Online Services.")
			return false
		_platform_created = true
		EOSGRuntime.set_process(true)

	state = ServiceState.AUTHENTICATING
	status_changed.emit("Autenticando jogador no EOS…", false)
	if not await _login_preferred(allow_persistent_account_auth):
		_setup_started = false
		setup_finished.emit()
		if _shutting_down:
			return false
		_fail("Não foi possível autenticar este aparelho no EOS.")
		return false

	_setup_started = false
	if _shutting_down:
		return false
	state = ServiceState.READY
	last_error = ""
	setup_finished.emit()
	status_changed.emit("EOS conectado.", false)
	ready_changed.emit(true)
	return true

func _login_preferred(allow_persistent_account_auth: bool = true) -> bool:
	if _shutting_down:
		return false
	if not HAuth.product_user_id.is_empty() and EOS.Connect.ConnectInterface.get_login_status(HAuth.product_user_id) == EOS.LoginStatus.LoggedIn:
		return true
	# A saved account must stay offline when its login fails. Falling back to a
	# different Device ID here would redirect its progress to the guest identity.
	if allow_persistent_account_auth and has_persisted_epic_choice():
		return await HAuth.login_persistent_auth_async()
	if _shutting_down:
		return false
	return await _login_device_id()

func has_persisted_epic_choice() -> bool:
	if FileAccess.file_exists(PERSISTENT_AUTH_MARKER_PATH):
		return true
	# Older installations saved the account choice without the marker file.
	# Try the SDK's persistent credential rather than changing to a Device ID.
	var metadata := AtomicSaveFile.read("user://profile/save_metadata.json")
	return String(metadata.get("auth_mode", "")) == "EPIC" and bool(metadata.get("auth_choice_completed", false))

func sign_in_with_account_portal() -> bool:
	if _shutting_down or _authentication_timed_out:
		return false
	if not _platform_created and not await ensure_ready():
		return false
	if not HAuth.epic_account_id.is_empty() and not HAuth.product_user_id.is_empty():
		return true
	if not HAuth.product_user_id.is_empty() or not HAuth.epic_account_id.is_empty():
		await HAuth.logout_async()
	state = ServiceState.AUTHENTICATING
	status_changed.emit("Abrindo autenticação da conta Epic…", false)
	var account_login_ok: bool = await HAuth.login_account_portal_async()
	if _shutting_down:
		return false
	if not account_login_ok:
		_fail("A autenticação da conta Epic não foi concluída.")
		return false
	var marker := FileAccess.open(PERSISTENT_AUTH_MARKER_PATH, FileAccess.WRITE)
	if marker != null:
		marker.store_string("persistent-auth-enabled")
		marker.close()
	state = ServiceState.READY
	last_error = ""
	status_changed.emit("Conta Epic conectada.", false)
	ready_changed.emit(true)
	return true

func sign_in_with_google_id_token(id_token: String, display_name: String = "", expected_product_user_id: String = "") -> bool:
	if _shutting_down or _authentication_timed_out:
		return false
	if id_token.strip_edges().is_empty():
		set_identity_error("O Google nao forneceu uma credencial valida.")
		return false
	if not _platform_created and not await ensure_ready(false):
		return false
	var fallback_product_user_id: String = HAuth.product_user_id
	state = ServiceState.AUTHENTICATING
	status_changed.emit("Conectando conta Google ao perfil EOS…", false)
	var login_options := EOS.Connect.LoginOptions.new()
	login_options.credentials = EOS.Connect.Credentials.new()
	login_options.credentials.type = EOS.ExternalCredentialType.GoogleIdToken
	login_options.credentials.token = id_token
	login_options.user_login_info = EOS.Connect.UserLoginInfo.new()
	login_options.user_login_info.display_name = display_name.strip_edges().left(80)
	EOS.Connect.ConnectInterface.login(login_options)
	var login_result: Dictionary = await _await_eos(IEOS.connect_interface_login_callback)
	id_token = ""
	var result_code := int(login_result.get("result_code", EOS.Result.UnexpectedError))
	var product_user_id := ""
	if EOS.is_success(result_code):
		product_user_id = String(login_result.get("local_user_id", ""))
	elif result_code == EOS.Result.InvalidUser:
		var continuance_token: Variant = login_result.get("continuance_token")
		if continuance_token == null:
			return _google_login_failed("O EOS nao retornou o vinculo da conta Google.", fallback_product_user_id)
		if not fallback_product_user_id.is_empty():
			var link_options := EOS.Connect.LinkAccountOptions.new()
			link_options.local_user_id = fallback_product_user_id
			link_options.continuance_token = continuance_token
			EOS.Connect.ConnectInterface.link_account(link_options)
			var link_result: Dictionary = await _await_eos(IEOS.connect_interface_link_account_callback)
			if not EOS.is_success(link_result):
				return _google_login_failed(_google_result_message(int(link_result.get("result_code", EOS.Result.UnexpectedError))), fallback_product_user_id)
			product_user_id = String(link_result.get("local_user_id", fallback_product_user_id))
		else:
			var create_options := EOS.Connect.CreateUserOptions.new()
			create_options.continuance_token = continuance_token
			EOS.Connect.ConnectInterface.create_user(create_options)
			var create_result: Dictionary = await _await_eos(IEOS.connect_interface_create_user_callback)
			if not EOS.is_success(create_result):
				return _google_login_failed(_google_result_message(int(create_result.get("result_code", EOS.Result.UnexpectedError))), fallback_product_user_id)
			product_user_id = String(create_result.get("local_user_id", ""))
	else:
		return _google_login_failed(_google_result_message(result_code), fallback_product_user_id)
	if product_user_id.is_empty():
		return _google_login_failed("O EOS nao identificou o jogador conectado.", fallback_product_user_id)
	if not google_identity_matches_expected(expected_product_user_id, product_user_id):
		return _google_login_failed("A conta Google disponivel nao corresponde ao perfil salvo neste aparelho.", fallback_product_user_id)
	if not HAuth.epic_account_id.is_empty() and should_transfer_device_id_account(fallback_product_user_id, product_user_id):
		EOSGRuntime.local_product_user_id = fallback_product_user_id
		return _google_login_failed(
			"Esta conta Google esta vinculada a outro perfil EOS. Entre com a conta Epic que contem o save antes de conectar o Google.",
			fallback_product_user_id
		)
	# The current session may be Epic. Its PUID is not necessarily the PUID of
	# this installation's Device ID, even when Epic and Google share an account.
	var device_product_user_id := await _authenticate_device_identity()
	if device_product_user_id.is_empty():
		return _google_login_failed("Nao foi possivel guardar o login Google neste aparelho.", fallback_product_user_id)
	if should_transfer_device_id_account(device_product_user_id, product_user_id):
		var transfer_result: Dictionary = await _transfer_device_id_account(product_user_id, device_product_user_id)
		if not bool(transfer_result.get("ok", false)):
			return _google_login_failed(
				"A conta Google foi autenticada, mas este aparelho nao conseguiu guardar o login automaticamente (%s)." % String(transfer_result.get("result_name", "erro desconhecido")),
				fallback_product_user_id
			)
		product_user_id = String(transfer_result.get("product_user_id", product_user_id))
	_device_product_user_id = product_user_id
	HAuth.product_user_id = product_user_id
	EOSGRuntime.local_product_user_id = product_user_id
	HAuth.display_name = display_name.strip_edges().left(80)
	HAuth.external_account_info = {}
	_remove_persistent_auth_marker()
	state = ServiceState.READY
	last_error = ""
	status_changed.emit("Conta Google conectada.", false)
	ready_changed.emit(true)
	return true

func should_transfer_device_id_account(device_product_user_id: String, external_product_user_id: String) -> bool:
	return not device_product_user_id.is_empty() \
		and not external_product_user_id.is_empty() \
		and device_product_user_id != external_product_user_id

func google_identity_matches_expected(expected_product_user_id: String, authenticated_product_user_id: String) -> bool:
	return expected_product_user_id.is_empty() or expected_product_user_id == authenticated_product_user_id

func _transfer_device_id_account(primary_product_user_id: String, device_product_user_id: String) -> Dictionary:
	var options := EOS.Connect.TransferDeviceIdAccountOptions.new()
	options.primary_local_user_id = primary_product_user_id
	options.local_device_user_id = device_product_user_id
	options.product_user_id_to_preserve = primary_product_user_id
	EOS.Connect.ConnectInterface.transfer_device_id_account(options)
	var response: Dictionary = await _await_eos(IEOS.connect_interface_transfer_device_id_account_callback)
	var result_code := int(response.get("result_code", EOS.Result.UnexpectedError))
	var preserved_product_user_id := String(response.get("local_user_id", primary_product_user_id))
	return {
		"ok": EOS.is_success(result_code) and preserved_product_user_id == primary_product_user_id,
		"product_user_id": preserved_product_user_id,
		"result_code": result_code,
		"result_name": EOS.result_str(result_code),
	}

func set_identity_error(message: String) -> void:
	last_error = message.strip_edges().left(240)
	status_changed.emit(last_error, true)

func _google_login_failed(message: String, fallback_product_user_id: String) -> bool:
	if _shutting_down:
		return false
	# Raw Connect callbacks also update EOSGRuntime. A rejected account must
	# restore both IDs before any later cloud request can run.
	HAuth.product_user_id = fallback_product_user_id
	EOSGRuntime.local_product_user_id = fallback_product_user_id
	last_error = message
	state = ServiceState.READY if not fallback_product_user_id.is_empty() else ServiceState.ERROR
	status_changed.emit(message, true)
	ready_changed.emit(state == ServiceState.READY)
	return false

func _google_result_message(result_code: int) -> String:
	var result_name := EOS.result_str(result_code)
	if result_code == EOS.Result.ConnectLinkAccountFailed:
		return "Esta conta Google ja esta vinculada a outro perfil EOS."
	return "O EOS recusou o login Google (%s)." % result_name

func _login_device_id() -> bool:
	if _shutting_down or _authentication_timed_out:
		return false
	if not HAuth.product_user_id.is_empty() and EOS.Connect.ConnectInterface.get_login_status(HAuth.product_user_id) == EOS.LoginStatus.LoggedIn:
		return true
	var device_product_user_id := await _authenticate_device_identity()
	if device_product_user_id.is_empty():
		return false
	HAuth.product_user_id = device_product_user_id
	EOSGRuntime.local_product_user_id = device_product_user_id
	HAuth.display_name = _device_display_name()
	# Keep only the token-free Device ID options for the EOS expiration callback.
	HAuth.set("_last_connect_login_opts", _device_login_options())
	HAuth.logged_in_connect.emit()
	HAuth.logged_in.emit()
	return true

func _authenticate_device_identity() -> String:
	if not _device_product_user_id.is_empty() and EOS.Connect.ConnectInterface.get_login_status(_device_product_user_id) == EOS.LoginStatus.LoggedIn:
		return _device_product_user_id
	var create_options := EOS.Connect.CreateDeviceIdOptions.new()
	create_options.device_model = "%s %s" % [OS.get_name(), OS.get_model_name()]
	EOS.Connect.ConnectInterface.create_device_id(create_options)
	var create_result: Dictionary = await _await_eos(IEOS.connect_interface_create_device_id_callback)
	if _shutting_down:
		return ""
	var result_code: int = int(create_result.get("result_code", EOS.Result.UnexpectedError))
	if not EOS.is_success(result_code) and result_code != EOS.Result.DuplicateNotAllowed:
		return ""
	EOS.Connect.ConnectInterface.login(_device_login_options())
	var login_result: Dictionary = await _await_eos(IEOS.connect_interface_login_callback)
	if _shutting_down:
		return ""
	result_code = int(login_result.get("result_code", EOS.Result.UnexpectedError))
	if result_code == EOS.Result.InvalidUser:
		var create_user_options := EOS.Connect.CreateUserOptions.new()
		create_user_options.continuance_token = login_result.get("continuance_token")
		if create_user_options.continuance_token == null:
			return ""
		EOS.Connect.ConnectInterface.create_user(create_user_options)
		login_result = await _await_eos(IEOS.connect_interface_create_user_callback)
		result_code = int(login_result.get("result_code", EOS.Result.UnexpectedError))
	if _shutting_down or not EOS.is_success(result_code):
		return ""
	_device_product_user_id = String(login_result.get("local_user_id", ""))
	return _device_product_user_id

func _device_login_options() -> EOS.Connect.LoginOptions:
	var login_options := EOS.Connect.LoginOptions.new()
	login_options.credentials = EOS.Connect.Credentials.new()
	login_options.credentials.type = EOS.ExternalCredentialType.DeviceidAccessToken
	login_options.credentials.token = null
	login_options.user_login_info = EOS.Connect.UserLoginInfo.new()
	login_options.user_login_info.display_name = _device_display_name()
	return login_options

func _device_display_name() -> String:
	var stable_id := "local-installation"
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	if profile_manager != null:
		stable_id = String(profile_manager.get("installation_id"))
	return "Jogador%04d" % (absi(hash(stable_id)) % 10000)

func _credential(setting_name: String, environment_name: String) -> String:
	var environment_value := OS.get_environment(environment_name).strip_edges()
	if not environment_value.is_empty():
		return environment_value
	var configured := String(ProjectSettings.get_setting(setting_name, "")).strip_edges()
	if not configured.is_empty():
		return configured
	_load_local_credentials()
	var key := setting_name.trim_prefix("eos/")
	return String(_local_credentials.get_value("eos", key, "")).strip_edges()

func _is_valid_encryption_key(value: String) -> bool:
	if value.length() != 64:
		return false
	for character: String in value:
		if character not in "0123456789abcdefABCDEF":
			return false
	return true

func _remove_persistent_auth_marker() -> void:
	if FileAccess.file_exists(PERSISTENT_AUTH_MARKER_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PERSISTENT_AUTH_MARKER_PATH))

func _load_local_credentials() -> void:
	if _local_credentials_loaded:
		return
	_local_credentials_loaded = true
	_local_credentials.load(LOCAL_CREDENTIALS_PATH)

func shutdown() -> void:
	if _shutting_down:
		return
	_shutting_down = true
	HAuth.prepare_shutdown()
	_stop_packet_mediator()
	stopping.emit()
	setup_finished.emit()
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	if profile_manager != null:
		var cloud_service: Variant = profile_manager.get("cloud_save")
		if is_instance_valid(cloud_service):
			cloud_service.stop()
	HAuth.set("_last_connect_login_opts", null)
	if not _platform_created:
		return
	# The native wrapper retains its platform handle after release. Stop ticks
	# before releasing it so a deferred SceneTree shutdown cannot tick freed EOS.
	EOSGRuntime.set_process(false)
	_platform_created = false
	_setup_started = false
	state = ServiceState.OFFLINE
	_native_release_pending = true
	# Awaited EOS signals resume inside IEOS.tick(). Releasing the platform there
	# invalidates the SDK stack still delivering that callback. Leave it first.
	_release_native_platform.call_deferred()

func _stop_packet_mediator() -> void:
	# A late successful Connect callback delivered by platform release can
	# initialize EOSG 2.3.0's mediator after its P2P interface became null. After
	# initialization it disconnects login itself but keeps processing frames.
	var count := _disconnect_packet_mediator(IEOS.connect_interface_login_callback, "_on_connect_interface_login")
	if get_tree() != null:
		count += _disconnect_packet_mediator(get_tree().process_frame, "_on_process_frame")
	if count > 0:
		print("[CLOUD_SAVE] EOS_P2P_MEDIATOR_STOPPED")

func _disconnect_packet_mediator(source: Signal, method_name: String) -> int:
	var count := 0
	for connection: Dictionary in source.get_connections():
		var callback: Callable = connection.callable
		var target := callback.get_object()
		if is_instance_valid(target) and target.get_class() == "EOSGPacketPeerMediator" and callback.get_method() == method_name:
			source.disconnect(callback)
			count += 1
	return count

func _release_native_platform() -> void:
	if not _native_release_pending:
		return
	_native_release_pending = false
	EOS.Platform.PlatformInterface.release()
	EOS.Platform.PlatformInterface.shutdown()

func _exit_tree() -> void:
	shutdown()
	_release_native_platform()

func _fail(message: String) -> void:
	state = ServiceState.ERROR
	last_error = message
	setup_finished.emit()
	status_changed.emit(message, true)
	ready_changed.emit(false)

func _notification(notification_code: int) -> void:
	if not _platform_created or _shutting_down:
		return
	if notification_code == NOTIFICATION_APPLICATION_PAUSED:
		EOS.Platform.PlatformInterface.set_application_status(EOS.Platform.ApplicationStatus.BackgroundConstrained)
		print("[CLOUD_SAVE] EOS_BACKGROUND")
	elif notification_code == NOTIFICATION_APPLICATION_RESUMED:
		EOS.Platform.PlatformInterface.set_application_status(EOS.Platform.ApplicationStatus.Foreground)
		print("[CLOUD_SAVE] EOS_FOREGROUND")

func _await_eos(source: Signal) -> Dictionary:
	if _shutting_down:
		return {"result_code":EOS.Result.Canceled}
	var waiter := EOSSaveRequestWaiter.new()
	waiter.pending_result_codes = [EOS.Result.OperationWillRetry]
	waiter.timeout_code = EOS.Result.TimedOut
	waiter.stopped_code = EOS.Result.Canceled
	source.connect(waiter.receive)
	stopping.connect(waiter.stopped)
	var timer := get_tree().create_timer(45.0, true, false, true)
	timer.timeout.connect(waiter.timeout)
	var response: Dictionary = await waiter.finished
	source.disconnect(waiter.receive)
	stopping.disconnect(waiter.stopped)
	if timer.timeout.is_connected(waiter.timeout):
		timer.timeout.disconnect(waiter.timeout)
	if String(response.get("error", "")) == "callback_timeout":
		# Connect callbacks cannot be canceled in EOSG. Never start another login
		# that could consume the previous attempt's late, untagged callback.
		_authentication_timed_out = true
		HAuth.prepare_shutdown()
	_last_auth_result_code = int(response.get("result_code", EOS.Result.UnexpectedError))
	print("[CLOUD_SAVE] AUTH_RESULT code=%d" % _last_auth_result_code)
	return response
