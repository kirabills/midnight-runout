extends Node

signal status_changed(message: String, is_error: bool)
signal ready_changed(is_ready: bool)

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

enum ServiceState { OFFLINE, INITIALIZING, AUTHENTICATING, READY, ERROR }

var state: ServiceState = ServiceState.OFFLINE
var last_error: String = ""
var _setup_started := false
var _platform_created := false
var _local_credentials := ConfigFile.new()
var _local_credentials_loaded := false

func is_ready() -> bool:
	return state == ServiceState.READY and not HAuth.product_user_id.is_empty()

func is_configured() -> bool:
	return not _credential(PRODUCT_ID_SETTING, "EOS_PRODUCT_ID").is_empty() \
		and not _credential(SANDBOX_ID_SETTING, "EOS_SANDBOX_ID").is_empty() \
		and not _credential(DEPLOYMENT_ID_SETTING, "EOS_DEPLOYMENT_ID").is_empty() \
		and not _credential(CLIENT_ID_SETTING, "EOS_CLIENT_ID").is_empty() \
		and not _credential(CLIENT_SECRET_SETTING, "EOS_CLIENT_SECRET").is_empty()

func configuration_error() -> String:
	if is_configured():
		return ""
	return "EOS ainda não foi configurado. Execute tools/provision_eos_credentials.ps1 antes de iniciar ou exportar o jogo."

func ensure_ready() -> bool:
	if is_ready():
		return true
	if _setup_started:
		while _setup_started:
			await get_tree().process_frame
		return is_ready()
	if not is_configured():
		_fail(configuration_error())
		return false

	_setup_started = true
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
	var setup_ok := await HPlatform.setup_eos_async(credentials)
	if not setup_ok:
		_setup_started = false
		_fail("Não foi possível inicializar o Epic Online Services.")
		return false
	_platform_created = true

	state = ServiceState.AUTHENTICATING
	status_changed.emit("Autenticando jogador no EOS…", false)
	if not await _login_device_id():
		_setup_started = false
		_fail("Não foi possível autenticar este aparelho no EOS.")
		return false

	_setup_started = false
	state = ServiceState.READY
	last_error = ""
	status_changed.emit("EOS conectado.", false)
	ready_changed.emit(true)
	return true

func _login_device_id() -> bool:
	if not HAuth.product_user_id.is_empty():
		return true
	var create_options := EOS.Connect.CreateDeviceIdOptions.new()
	create_options.device_model = "%s %s" % [OS.get_name(), OS.get_model_name()]
	EOS.Connect.ConnectInterface.create_device_id(create_options)
	var create_result: Dictionary = await IEOS.connect_interface_create_device_id_callback
	var result_code: int = int(create_result.get("result_code", EOS.Result.UnexpectedError))
	if not EOS.is_success(result_code) and result_code != EOS.Result.DuplicateNotAllowed:
		return false

	var login_options := EOS.Connect.LoginOptions.new()
	login_options.credentials = EOS.Connect.Credentials.new()
	login_options.credentials.type = EOS.ExternalCredentialType.DeviceidAccessToken
	login_options.credentials.token = null
	login_options.user_login_info = EOS.Connect.UserLoginInfo.new()
	login_options.user_login_info.display_name = _device_display_name()
	return await HAuth.login_game_services_async(login_options)

func _device_display_name() -> String:
	var stable_id := OS.get_unique_id()
	if stable_id.is_empty():
		stable_id = "%s:%s" % [OS.get_model_name(), OS.get_name()]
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

func _load_local_credentials() -> void:
	if _local_credentials_loaded:
		return
	_local_credentials_loaded = true
	_local_credentials.load(LOCAL_CREDENTIALS_PATH)

func shutdown() -> void:
	if not _platform_created:
		return
	EOS.Platform.PlatformInterface.release()
	EOS.Platform.PlatformInterface.shutdown()
	_platform_created = false
	_setup_started = false
	state = ServiceState.OFFLINE

func _exit_tree() -> void:
	shutdown()

func _fail(message: String) -> void:
	state = ServiceState.ERROR
	last_error = message
	status_changed.emit(message, true)
	ready_changed.emit(false)
