class_name GoogleIdentityProvider
extends Node
## Ponte fina entre a UI do jogo e o plugin Android de identidade Google.
##
## O token existe apenas durante a autenticação e nunca e persistido ou
## registrado em log. Em plataformas sem o plugin, o provedor falha de forma
## explicita e o perfil local continua disponivel.

signal _request_finished(result: Dictionary)

const PLUGIN_NAME := "GoogleIdentity"
const WEB_CLIENT_ID_SETTING := "google/auth/web_client_id"
const LOCAL_CREDENTIALS_PATH := "res://google_credentials.local.cfg"
const REQUEST_TIMEOUT_SECONDS := 60.0

var _plugin: Object
var _request_active := false
var _local_credentials := ConfigFile.new()
var _local_credentials_loaded := false

func _ready() -> void:
	_bind_plugin()

func is_supported_platform() -> bool:
	return OS.has_feature("android")

func is_configured() -> bool:
	return not _web_client_id().is_empty()

func is_available() -> bool:
	return is_supported_platform() and is_configured() and _plugin != null

func configuration_error() -> String:
	if not is_supported_platform():
		return "O login Google esta disponivel no Android."
	if not is_configured():
		return "O login Google ainda precisa do OAuth Web Client ID."
	if _plugin == null:
		return "O plugin Android de login Google nao foi carregado."
	return ""

func sign_in(interactive: bool = true) -> Dictionary:
	# Credential Manager can show a sheet even with auto-select and immediately
	# available credentials. Startup restoration uses EOS Device ID only.
	if not interactive:
		return {"ok":false, "error":"INTERACTION_REQUIRED", "message":"Use o botao de login Google para reconectar esta conta."}
	if _request_active:
		return {"ok":false, "error":"BUSY", "message":"Uma autenticacao Google ja esta em andamento."}
	if not is_available():
		return {"ok":false, "error":"UNAVAILABLE", "message":configuration_error()}
	_request_active = true
	get_tree().create_timer(REQUEST_TIMEOUT_SECONDS).timeout.connect(_on_request_timeout, CONNECT_ONE_SHOT)
	_plugin.call("signIn", _web_client_id())
	var result: Dictionary = await _request_finished
	return result

func _bind_plugin() -> void:
	if not is_supported_platform() or not Engine.has_singleton(PLUGIN_NAME):
		return
	_plugin = Engine.get_singleton(PLUGIN_NAME)
	_plugin.connect("sign_in_succeeded", _on_sign_in_succeeded)
	_plugin.connect("sign_in_failed", _on_sign_in_failed)
	_plugin.connect("sign_in_canceled", _on_sign_in_canceled)

func _on_sign_in_succeeded(id_token: String, display_name: String) -> void:
	if not _request_active:
		return
	_complete({
		"ok":true,
		"id_token":id_token,
		"display_name":display_name.strip_edges().left(80),
	})

func _on_sign_in_failed(error_code: String, message: String) -> void:
	if not _request_active:
		return
	_complete({
		"ok":false,
		"error":error_code.left(64),
		"message":message.strip_edges().left(240),
	})

func _on_sign_in_canceled() -> void:
	if _request_active:
		_complete({"ok":false, "error":"CANCELED", "message":"Login Google cancelado."})

func _on_request_timeout() -> void:
	if _request_active:
		_complete({"ok":false, "error":"TIMEOUT", "message":"O Google nao respondeu a tempo."})

func _complete(result: Dictionary) -> void:
	_request_active = false
	_request_finished.emit(result)

func _web_client_id() -> String:
	var environment_value := OS.get_environment("GOOGLE_WEB_CLIENT_ID").strip_edges()
	if not environment_value.is_empty():
		return environment_value
	var configured := String(ProjectSettings.get_setting(WEB_CLIENT_ID_SETTING, "")).strip_edges()
	if not configured.is_empty():
		return configured
	_load_local_credentials()
	return String(_local_credentials.get_value("google", "web_client_id", "")).strip_edges()

func _load_local_credentials() -> void:
	if _local_credentials_loaded:
		return
	_local_credentials_loaded = true
	_local_credentials.load(LOCAL_CREDENTIALS_PATH)
