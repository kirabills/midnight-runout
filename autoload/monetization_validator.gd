class_name MonetizationValidator
extends Node

signal purchase_verified(product_id: String, purchase_token: String, verified: bool, coins: int, message: String)
signal reward_verified(event_id: String, verified: bool, coins: int, message: String)

const DEFAULT_TIMEOUT_SECONDS := 12.0

var _endpoint := ""
var _public_client_key := ""
var _package_name := ""
var _http: HTTPRequest
var _queue: Array[Dictionary] = []
var _active: Dictionary = {}

func _ready() -> void:
	_endpoint = String(ProjectSettings.get_setting("monetization/validation_endpoint", "")).strip_edges().trim_suffix("/")
	_public_client_key = String(ProjectSettings.get_setting("monetization/public_client_key", "")).strip_edges()
	_package_name = String(ProjectSettings.get_setting("monetization/android_package_name", "")).strip_edges()
	_http = HTTPRequest.new()
	_http.timeout = float(ProjectSettings.get_setting("monetization/validation_timeout_seconds", DEFAULT_TIMEOUT_SECONDS))
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)

func is_configured() -> bool:
	return not _endpoint.is_empty() and not _package_name.is_empty()

func verify_purchase(product_id: String, purchase_token: String, profile_id: String) -> void:
	if not is_configured() or product_id.is_empty() or purchase_token.is_empty():
		purchase_verified.emit(product_id, purchase_token, false, 0, "Servidor de validação não configurado.")
		return
	_enqueue({
		"kind": &"purchase",
		"path": "/verify-google-play-purchase",
		"product_id": product_id,
		"purchase_token": purchase_token,
		"payload": {
			"package_name": _package_name,
			"product_id": product_id,
			"purchase_token": purchase_token,
			"profile_id": profile_id,
		},
	})

func verify_reward(event_id: String, profile_id: String) -> void:
	if not is_configured() or event_id.is_empty():
		reward_verified.emit(event_id, false, 0, "Servidor de validação não configurado.")
		return
	_enqueue({
		"kind": &"reward",
		"path": "/verify-rewarded-ad",
		"event_id": event_id,
		"payload": {"event_id": event_id, "profile_id": profile_id},
	})

func _enqueue(request_data: Dictionary) -> void:
	_queue.append(request_data)
	_dispatch_next()

func _dispatch_next() -> void:
	if not _active.is_empty() or _queue.is_empty() or _http == null:
		return
	_active = _queue.pop_front()
	var headers := PackedStringArray(["Content-Type: application/json", "Accept: application/json"])
	if not _public_client_key.is_empty():
		# A chave anon/publicável do Supabase pode ficar no cliente; credenciais
		# privilegiadas continuam exclusivas das Edge Functions.
		headers.append("Authorization: Bearer %s" % _public_client_key)
		headers.append("apikey: %s" % _public_client_key)
		headers.append("X-Public-Client-Key: %s" % _public_client_key)
	var request_error := _http.request(
		_endpoint + String(_active.path),
		headers,
		HTTPClient.METHOD_POST,
		JSON.stringify(_active.payload)
	)
	if request_error != OK:
		_finish_active(false, {}, "Não foi possível contatar o servidor de validação.")

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var response: Dictionary = {}
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Dictionary:
		response = parsed
	var transport_ok := result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300
	var message := String(response.get("message", "Validação recusada pelo servidor."))
	_finish_active(transport_ok and bool(response.get("verified", false)), response, message)

func _finish_active(verified: bool, response: Dictionary, message: String) -> void:
	if _active.is_empty():
		return
	var completed := _active
	_active = {}
	if StringName(completed.kind) == &"purchase":
		var expected_product := String(completed.product_id)
		var response_product := String(response.get("product_id", expected_product))
		var exact_match := verified and response_product == expected_product
		purchase_verified.emit(
			expected_product,
			String(completed.purchase_token),
			exact_match,
			int(response.get("coins", 0)) if exact_match else 0,
			message
		)
	else:
		reward_verified.emit(
			String(completed.event_id),
			verified,
			int(response.get("coins", 0)) if verified else 0,
			message
		)
	_dispatch_next()
