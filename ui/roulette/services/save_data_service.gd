class_name SaveDataService
extends RefCounted

signal save_failed(message: String)
signal integrity_failed

const SCHEMA_VERSION := 1
const DEFAULT_PATH := "user://roulette_save.dat"
# Ofuscacao local + arquivo criptografado dificultam edicao casual. Em producao,
# saldo e validacao de recibos devem ser autoritativos no servidor.
const SAVE_PASSWORD := "pool-roulette-v1::7B92F01C-AE"
const MAC_KEY := "roulette-integrity::F6A812C72D9E"

var save_path: String
var state: Dictionary

func _init(custom_path: String = DEFAULT_PATH) -> void:
	save_path = _scoped_default_path() if custom_path == DEFAULT_PATH else custom_path
	state = _default_state()

func _scoped_default_path() -> String:
	var launch_args: Array = OS.get_cmdline_args() + OS.get_cmdline_user_args()
	for argument_value: Variant in launch_args:
		var argument := String(argument_value).replace("\\", "/").trim_prefix("--")
		if argument.begins_with("res://tests/"):
			return "user://roulette_tests.dat"
		if argument.begins_with("visual-test-") or argument.begins_with("watch-") or argument.ends_with("-smoke"):
			return "user://roulette_automation.dat"
	return DEFAULT_PATH

func _default_state() -> Dictionary:
	return {
		"schema": SCHEMA_VERSION,
		"available_spins": 0,
		"daily_spins_earned": 0,
		"daily_ads_watched": 0,
		"last_daily_date": "",
		"last_seen_unix": 0,
		"processed_ad_ids": [],
		"awarded_spin_ids": [],
		"spin_history": [],
		"pending_spin": {},
		"wallet": {"coins": 0},
		"inventory": {},
		"save_revision": 0
	}

func load_state() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		state = _default_state()
		return state
	var file := FileAccess.open_encrypted_with_pass(save_path, FileAccess.READ, SAVE_PASSWORD)
	if file == null:
		_integrity_failure()
		return state
	var envelope = JSON.parse_string(file.get_as_text())
	file.close()
	if not envelope is Dictionary or not envelope.has("payload") or not envelope.has("mac"):
		_integrity_failure()
		return state
	var payload_text := str(envelope.payload)
	if not _constant_time_equal(str(envelope.mac), _mac(payload_text)):
		_integrity_failure()
		return state
	var loaded = JSON.parse_string(payload_text)
	if not loaded is Dictionary:
		_integrity_failure()
		return state
	state = _normalize(loaded)
	return state

func save_state() -> bool:
	state.save_revision = int(state.get("save_revision", 0)) + 1
	var payload_text := JSON.stringify(state)
	var envelope := {"payload": payload_text, "mac": _mac(payload_text)}
	var file := FileAccess.open_encrypted_with_pass(save_path, FileAccess.WRITE, SAVE_PASSWORD)
	if file == null:
		save_failed.emit("Nao foi possivel abrir o arquivo de salvamento.")
		return false
	file.store_string(JSON.stringify(envelope))
	file.close()
	return true

func _normalize(raw: Dictionary) -> Dictionary:
	var clean := _default_state()
	# JSON representa todos os numeros como float. Convertemos e validamos cada
	# campo explicitamente em vez de confiar nos tipos vindos do disco.
	clean.schema = int(raw.get("schema", SCHEMA_VERSION))
	clean.available_spins = maxi(0, int(raw.get("available_spins", 0)))
	clean.daily_spins_earned = clampi(int(raw.get("daily_spins_earned", 0)), 0, RouletteConfig.DAILY_SPIN_LIMIT)
	clean.daily_ads_watched = clampi(int(raw.get("daily_ads_watched", 0)), 0, RouletteConfig.DAILY_AD_LIMIT)
	clean.last_daily_date = str(raw.get("last_daily_date", ""))
	clean.last_seen_unix = maxi(0, int(raw.get("last_seen_unix", 0)))
	clean.save_revision = maxi(0, int(raw.get("save_revision", 0)))
	if raw.get("processed_ad_ids", null) is Array:
		clean.processed_ad_ids = raw.processed_ad_ids
	if raw.get("awarded_spin_ids", null) is Array:
		clean.awarded_spin_ids = raw.awarded_spin_ids
	if raw.get("spin_history", null) is Array:
		clean.spin_history = raw.spin_history
	if raw.get("pending_spin", null) is Dictionary:
		clean.pending_spin = raw.pending_spin
	if raw.get("inventory", null) is Dictionary:
		clean.inventory = raw.inventory
	if raw.get("wallet", null) is Dictionary:
		clean.wallet.coins = maxi(0, int(raw.wallet.get("coins", 0)))
	if clean.processed_ad_ids.size() > RouletteConfig.OPERATION_HISTORY_LIMIT:
		clean.processed_ad_ids = clean.processed_ad_ids.slice(-RouletteConfig.OPERATION_HISTORY_LIMIT)
	if clean.awarded_spin_ids.size() > RouletteConfig.OPERATION_HISTORY_LIMIT:
		clean.awarded_spin_ids = clean.awarded_spin_ids.slice(-RouletteConfig.OPERATION_HISTORY_LIMIT)
	if clean.spin_history.size() > RouletteConfig.HISTORY_LIMIT:
		clean.spin_history = clean.spin_history.slice(0, RouletteConfig.HISTORY_LIMIT)
	return clean

func _integrity_failure() -> void:
	state = _default_state()
	integrity_failed.emit()

func _mac(text: String) -> String:
	var crypto := Crypto.new()
	return crypto.hmac_digest(
		HashingContext.HASH_SHA256,
		MAC_KEY.to_utf8_buffer(),
		text.to_utf8_buffer()
	).hex_encode()

func _constant_time_equal(a: String, b: String) -> bool:
	if a.length() != b.length():
		return false
	var difference := 0
	for index in a.length():
		difference |= a.unicode_at(index) ^ b.unicode_at(index)
	return difference == 0
