extends Node

signal purchase_completed(product_id: String, coins: int)
signal purchase_failed(message: String)
signal purchase_pending(message: String)
signal reward_started
signal reward_completed(coins: int)
signal store_updated

const REWARDED_COINS := 300
const BILLING_CLIENT_SCRIPT := preload("res://addons/GodotGooglePlayBilling/BillingClient.gd")
const MONETIZATION_VALIDATOR_SCRIPT := preload("res://autoload/monetization_validator.gd")
const PRODUCTS := [
	{"id":"coins_5000", "coins":5000, "label":"5.000 MOEDAS"},
	{"id":"coins_15000", "coins":15000, "label":"15.000 MOEDAS"},
	{"id":"coins_50000", "coins":50000, "label":"50.000 MOEDAS"},
	{"id":"coins_150000", "coins":150000, "label":"150.000 MOEDAS"},
]

var _reward_busy := false
var _billing_client: Object
var _billing_ready := false
var _purchase_in_progress := false
var _reconnect_scheduled := false
var _reconnect_attempt := 0
var _pending_consumptions: Dictionary = {}
var _verification_pending: Dictionary = {}
var _product_details: Dictionary = {}
var _billing_status := "Conectando à Google Play..."
var _admob_node: Node
var _rewarded_ad_id := ""
var _validator: MonetizationValidator

func _ready() -> void:
	_validator = MONETIZATION_VALIDATOR_SCRIPT.new()
	add_child(_validator)
	_validator.purchase_verified.connect(_on_purchase_verified)
	_validator.reward_verified.connect(_on_reward_verified)
	_initialize_billing()
	_find_admob_node()

func billing_available() -> bool:
	return OS.has_feature("android") and Engine.has_singleton("GodotGooglePlayBilling")

func purchase_enabled(product_id: String = "") -> bool:
	if not billing_available() or not _billing_ready or _purchase_in_progress or _validator == null or not _validator.is_configured():
		return false
	return product_id.is_empty() or _product_details.has(product_id)

func rewarded_available() -> bool:
	return OS.has_feature("android") \
		and bool(ProjectSettings.get_setting("monetization/reward_ssv_enabled", false)) \
		and _validator != null and _validator.is_configured() and _find_admob_node() != null

func store_status() -> String:
	if not OS.has_feature("android"):
		return "COMPRAS DISPONÍVEIS SOMENTE NO ANDROID PELA GOOGLE PLAY"
	if _validator == null or not _validator.is_configured():
		return "LOJA BLOQUEADA: CONFIGURE A VALIDAÇÃO AUTORITATIVA DO SERVIDOR"
	return _billing_status

func product_price(product_id: String) -> String:
	if _product_details.has(product_id):
		var localized := _find_detail_string(_product_details[product_id], PackedStringArray(["formatted_price", "formattedPrice"]))
		if not localized.is_empty():
			return localized
	return "CARREGANDO PREÇO..." if billing_available() else "GOOGLE PLAY"

func purchase(product_id: String) -> void:
	var product := product_for_id(product_id)
	if product.is_empty():
		purchase_failed.emit("Produto desconhecido.")
		return
	if not billing_available() or _billing_client == null:
		purchase_failed.emit("As compras reais estão disponíveis somente na versão Android instalada pela Google Play.")
		return
	if not purchase_enabled(product_id):
		purchase_failed.emit("A Google Play ainda está carregando este produto.")
		return
	var option_id := _find_detail_string(_product_details.get(product_id, {}), PackedStringArray(["purchase_option_id", "purchaseOptionId"]))
	var result: Variant = _billing_client.call("purchase", product_id, option_id)
	if result is Dictionary and int(result.get("response_code", -1)) != 0:
		purchase_failed.emit(String(result.get("debug_message", "Não foi possível abrir a compra.")))
		return
	_purchase_in_progress = true
	store_updated.emit()

func restore_purchases() -> void:
	if not billing_available() or _billing_client == null or not _billing_ready:
		purchase_failed.emit("A Google Play ainda não está pronta para restaurar compras pendentes.")
		return
	_billing_status = "Verificando compras pendentes..."
	store_updated.emit()
	_billing_client.call("query_purchases", 0)

func _grant_validated_purchase(product_id: String, purchase_token: String, verified_coins: int) -> bool:
	var product := product_for_id(product_id)
	if product.is_empty() or purchase_token.is_empty() or verified_coins != int(product.coins):
		return false
	if SaveService.has_processed_purchase_token(purchase_token):
		return true
	if SaveService.grant_google_play_coins(verified_coins, purchase_token):
		purchase_completed.emit(product_id, verified_coins)
		return true
	return false

func show_rewarded_ad() -> void:
	if _reward_busy:
		return
	if not bool(ProjectSettings.get_setting("monetization/reward_ssv_enabled", false)):
		purchase_failed.emit("Anúncios premiados permanecem bloqueados até a verificação SSV do AdMob estar ativa.")
		return
	var admob := _find_admob_node()
	if admob == null:
		purchase_failed.emit("Anúncio premiado indisponível: configure o plugin e a unidade AdMob.")
		return
	_reward_busy = true
	reward_started.emit()
	_connect_admob_signals(admob)
	if not _rewarded_ad_id.is_empty() and admob.has_method("show_rewarded_ad"):
		admob.call("show_rewarded_ad", _rewarded_ad_id)
		return
	if ClassDB.can_instantiate("LoadAdRequest") and admob.has_method("load_rewarded_ad"):
		var request: Object = ClassDB.instantiate("LoadAdRequest")
		admob.call("load_rewarded_ad", request)
		return
	_reward_busy = false
	purchase_failed.emit("O plugin AdMob não expôs load_rewarded_ad.")

func complete_rewarded_ad(ad_event_id: String) -> void:
	_complete_reward(ad_event_id)

func _complete_reward(transaction_id: String) -> void:
	_reward_busy = false
	if _validator == null or not _validator.is_configured():
		purchase_failed.emit("Recompensa não entregue: validação autoritativa indisponível.")
		return
	_validator.verify_reward(transaction_id, SaveService.billing_profile_id())

func product_for_id(product_id: String) -> Dictionary:
	for product in PRODUCTS:
		if String(product.id) == product_id:
			return product
	return {}

func _initialize_billing() -> void:
	if _billing_client != null:
		return
	if not billing_available():
		_billing_status = "Google Play Billing não foi carregado neste APK." if OS.has_feature("android") else "Compras disponíveis somente no Android."
		return
	# BillingClient é uma classe GDScript do addon, não uma classe nativa do
	# ClassDB. Instanciar o script diretamente evita o erro no APK Android.
	_billing_client = BILLING_CLIENT_SCRIPT.new()
	if _billing_client == null:
		_billing_status = "Não foi possível iniciar o Google Play Billing."
		return
	add_child(_billing_client as Node)
	_connect_if_present(_billing_client, "connected", _on_billing_connected)
	_connect_if_present(_billing_client, "disconnected", _on_billing_disconnected)
	_connect_if_present(_billing_client, "connect_error", _on_billing_error)
	_connect_if_present(_billing_client, "query_product_details_response", _on_product_details)
	_connect_if_present(_billing_client, "query_purchases_response", _on_query_purchases)
	_connect_if_present(_billing_client, "on_purchase_updated", _on_purchase_updated)
	_connect_if_present(_billing_client, "consume_purchase_response", _on_consume_response)
	var billing_profile_id := SaveService.billing_profile_id()
	if not billing_profile_id.is_empty() and _billing_client.has_method("set_obfuscated_profile_id"):
		_billing_client.call("set_obfuscated_profile_id", billing_profile_id)
	_billing_client.call("start_connection")

func _on_billing_connected() -> void:
	_reconnect_attempt = 0
	_reconnect_scheduled = false
	_billing_status = "Consultando produtos na Google Play..."
	store_updated.emit()
	var ids := PackedStringArray()
	for product in PRODUCTS:
		ids.append(String(product.id))
	_billing_client.call("query_product_details", ids, 0)
	_billing_client.call("query_purchases", 0)

func _on_billing_disconnected() -> void:
	_billing_ready = false
	_billing_status = "Conexão com a Google Play interrompida. Reconectando..."
	store_updated.emit()
	_schedule_reconnect()

func _on_billing_error(_response_code: int, debug_message: String) -> void:
	_billing_ready = false
	_billing_status = "Google Play indisponível: %s" % debug_message
	store_updated.emit()
	purchase_failed.emit("Google Play Billing: %s" % debug_message)

func _on_product_details(response: Dictionary) -> void:
	_product_details.clear()
	if int(response.get("response_code", -1)) == 0:
		for detail_data in Array(response.get("product_details", [])):
			if detail_data is Dictionary:
				var detail: Dictionary = detail_data
				var product_id := _find_detail_string(detail, PackedStringArray(["product_id", "productId"]))
				if not product_id.is_empty():
					_product_details[product_id] = detail
	_billing_ready = int(response.get("response_code", -1)) == 0 and not _product_details.is_empty()
	if _billing_ready:
		_billing_status = "%d pacotes disponíveis na Google Play" % _product_details.size() if _validator != null and _validator.is_configured() else "Produtos carregados, mas o servidor de validação não está configurado."
	else:
		_billing_status = "Produtos não encontrados. Ative os quatro IDs na Play Console."
		if int(response.get("response_code", -1)) != 0:
			purchase_failed.emit(String(response.get("debug_message", "Falha ao consultar produtos.")))
	store_updated.emit()

func _on_query_purchases(response: Dictionary) -> void:
	_purchase_in_progress = false
	if int(response.get("response_code", -1)) == 0:
		_process_purchases(Array(response.get("purchases", [])))
		_billing_status = "%d pacotes disponíveis na Google Play" % _product_details.size()
	else:
		purchase_failed.emit(String(response.get("debug_message", "Não foi possível verificar compras pendentes.")))
	store_updated.emit()

func _on_purchase_updated(response: Dictionary) -> void:
	_purchase_in_progress = false
	if int(response.get("response_code", -1)) != 0:
		var response_code := int(response.get("response_code", -1))
		purchase_failed.emit("Compra cancelada." if response_code == 1 else String(response.get("debug_message", "Compra recusada pela Google Play.")))
		store_updated.emit()
		return
	_process_purchases(Array(response.get("purchases", [])))
	store_updated.emit()

func _process_purchases(purchases: Array) -> void:
	for purchase_data in purchases:
		if not purchase_data is Dictionary:
			continue
		var purchase_record: Dictionary = purchase_data
		var state := int(purchase_record.get("purchase_state", 0))
		if state == 2:
			purchase_pending.emit("Pagamento pendente. As moedas serão entregues quando a Google Play confirmar a compra.")
			continue
		if state != 1:
			continue
		var ids := PackedStringArray(purchase_record.get("product_ids", PackedStringArray()))
		var token := String(purchase_record.get("purchase_token", ""))
		for product_id in ids:
			if not product_for_id(product_id).is_empty() and not token.is_empty():
				if SaveService.has_processed_purchase_token(token):
					_pending_consumptions[token] = product_id
					_billing_client.call("consume_purchase", token)
				elif not _verification_pending.has(token):
					if _validator == null or not _validator.is_configured():
						purchase_failed.emit("Compra confirmada pela Play, aguardando configuração do servidor de validação.")
					else:
						_verification_pending[token] = product_id
						purchase_pending.emit("Pagamento confirmado. Validando a compra com o servidor...")
						_validator.verify_purchase(product_id, token, SaveService.billing_profile_id())
				break

func _on_purchase_verified(product_id: String, purchase_token: String, verified: bool, coins: int, message: String) -> void:
	_verification_pending.erase(purchase_token)
	if not verified or not _grant_validated_purchase(product_id, purchase_token, coins):
		purchase_failed.emit(message if not message.is_empty() else "O servidor recusou a compra.")
		return
	_pending_consumptions[purchase_token] = product_id
	if _billing_client != null:
		_billing_client.call("consume_purchase", purchase_token)

func _on_reward_verified(event_id: String, verified: bool, coins: int, message: String) -> void:
	if not verified or coins != REWARDED_COINS:
		purchase_failed.emit(message if not message.is_empty() else "O servidor recusou a recompensa.")
		return
	if SaveService.grant_coins(coins, "rewarded_ad", "ad:%s" % event_id):
		reward_completed.emit(coins)

func _on_consume_response(response: Dictionary) -> void:
	var token := String(response.get("token", response.get("purchase_token", "")))
	if int(response.get("response_code", -1)) == 0 and _pending_consumptions.has(token):
		_pending_consumptions.erase(token)
	else:
		purchase_failed.emit(String(response.get("debug_message", "Não foi possível consumir a compra.")))

func _schedule_reconnect() -> void:
	if _reconnect_scheduled or not OS.has_feature("android") or not is_inside_tree():
		return
	_reconnect_scheduled = true
	_reconnect_attempt += 1
	var delay_seconds := minf(pow(2.0, minf(float(_reconnect_attempt), 4.0)), 16.0)
	await get_tree().create_timer(delay_seconds).timeout
	_reconnect_scheduled = false
	if _billing_client != null and not _billing_ready:
		_billing_client.call("start_connection")

func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_RESUMED or not OS.has_feature("android"):
		return
	if _billing_client == null:
		_initialize_billing()
	elif _billing_ready:
		_billing_client.call("query_purchases", 0)
	else:
		_schedule_reconnect()

func _find_admob_node() -> Node:
	if _admob_node != null and is_instance_valid(_admob_node):
		return _admob_node
	if not is_inside_tree():
		return null
	_admob_node = get_tree().root.get_node_or_null("Admob")
	if _admob_node != null:
		_connect_admob_signals(_admob_node)
	return _admob_node

func _connect_admob_signals(admob: Node) -> void:
	_connect_if_present(admob, "rewarded_ad_loaded", _on_rewarded_loaded)
	_connect_if_present(admob, "rewarded_ad_failed_to_load", _on_rewarded_failed)
	_connect_if_present(admob, "rewarded_ad_user_earned_reward", _on_rewarded_earned)
	_connect_if_present(admob, "rewarded_ad_failed_to_show_full_screen_content", _on_rewarded_failed)

func _on_rewarded_loaded(ad_info: Variant, _response_info: Variant = null) -> void:
	_rewarded_ad_id = _value_from(ad_info, "ad_id")
	if _admob_node != null and not _rewarded_ad_id.is_empty():
		_admob_node.call("show_rewarded_ad", _rewarded_ad_id)

func _on_rewarded_earned(ad_info: Variant, _reward_data: Variant) -> void:
	var event_id := _value_from(ad_info, "ad_id")
	if event_id.is_empty():
		event_id = "%s:%s" % [Time.get_unix_time_from_system(), Time.get_ticks_msec()]
	complete_rewarded_ad(event_id)
	_rewarded_ad_id = ""

func _on_rewarded_failed(_ad_info: Variant, error_data: Variant = null) -> void:
	_reward_busy = false
	purchase_failed.emit("Anúncio indisponível: %s" % _value_from(error_data, "message"))

func _connect_if_present(object: Object, signal_name: StringName, callable: Callable) -> void:
	if object.has_signal(signal_name) and not object.is_connected(signal_name, callable):
		object.connect(signal_name, callable)

func _value_from(value: Variant, key: String) -> String:
	if value is Dictionary:
		return String(value.get(key, ""))
	if value is Object:
		var property_value: Variant = value.get(key)
		return "" if property_value == null else String(property_value)
	return ""

func _find_detail_string(value: Variant, keys: PackedStringArray) -> String:
	if value is Dictionary:
		var dictionary: Dictionary = value
		for key in keys:
			if dictionary.has(key) and not String(dictionary[key]).is_empty():
				return String(dictionary[key])
		for nested_value in dictionary.values():
			var nested := _find_detail_string(nested_value, keys)
			if not nested.is_empty():
				return nested
	elif value is Array:
		for nested_value in value:
			var nested := _find_detail_string(nested_value, keys)
			if not nested.is_empty():
				return nested
	return ""
