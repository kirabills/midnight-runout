class_name AtomicSaveFile
extends RefCounted

const MAX_BYTES := 4 * 1024 * 1024
const CHECKSUM_KEY := "_integrity_sha256"
const FORMAT_KEY := "_integrity_format"
const RAW_FORMAT := "json-bytes-v1"
const RAW_HEADER := '{"_integrity_format":"json-bytes-v1","_integrity_sha256":"%s",'
static var _verified_primary_hashes: Dictionary = {}
static var _write_mutex := Mutex.new()

static func checksum(value: Dictionary) -> String:
	var payload := value.duplicate(true)
	payload.erase(CHECKSUM_KEY)
	return JSON.stringify(PlayerProfile.normalized_value(payload), "", true, true).sha256_text()

static func sealed(value: Dictionary) -> Dictionary:
	var result := value.duplicate(true)
	result[CHECKSUM_KEY] = checksum(result)
	return result

static func encode(value: Dictionary) -> PackedByteArray:
	var payload := value.duplicate()
	payload.erase(CHECKSUM_KEY)
	payload.erase(FORMAT_KEY)
	var json := JSON.stringify(payload, "", true, true)
	return ((RAW_HEADER % json.sha256_text()) + json.substr(1)).to_utf8_buffer()

static func decode(bytes: PackedByteArray) -> Dictionary:
	if bytes.is_empty() or bytes.size() > MAX_BYTES:
		return {"ok":false, "error":"invalid_size"}
	var text_value := bytes.get_string_from_utf8()
	var parser := JSON.new()
	if parser.parse(text_value) != OK or not parser.data is Dictionary:
		return {"ok":false, "error":"invalid_json"}
	var parsed: Dictionary = parser.data
	if parsed.has(FORMAT_KEY):
		if parsed[FORMAT_KEY] != RAW_FORMAT or not parsed.get(CHECKSUM_KEY) is String:
			return {"ok":false, "error":"invalid_integrity_format"}
		var header := RAW_HEADER % String(parsed[CHECKSUM_KEY])
		if not text_value.begins_with(header) or ("{" + text_value.substr(header.length())).sha256_text() != parsed[CHECKSUM_KEY]:
			return {"ok":false, "error":"invalid_integrity"}
	elif parsed.has(CHECKSUM_KEY) and parsed[CHECKSUM_KEY] != checksum(parsed):
		return {"ok":false, "error":"invalid_integrity"}
	parsed.erase(CHECKSUM_KEY)
	parsed.erase(FORMAT_KEY)
	return {"ok":true, "value":parsed}

static func read(path_value: String, validator: Callable = Callable()) -> Dictionary:
	if not FileAccess.file_exists(path_value):
		return {}
	var result := decode(_read_bytes(path_value))
	if not bool(result.ok):
		if String(result.error).begins_with("invalid_integrity"):
			print("[LOCAL_SAVE] INVALID_INTEGRITY path=%s" % path_value.get_file())
		return {}
	var parsed: Dictionary = result.value
	if validator.is_valid() and not bool(validator.call(parsed)):
		return {}
	return parsed

static func _read_bytes(path_value: String) -> PackedByteArray:
	var file := FileAccess.open(path_value, FileAccess.READ)
	if file == null:
		return PackedByteArray()
	if file.get_length() > MAX_BYTES:
		file.close()
		return PackedByteArray()
	var bytes := file.get_buffer(file.get_length())
	file.close()
	return bytes

static func _bytes_hash(bytes: PackedByteArray) -> String:
	var hasher := HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	hasher.update(bytes)
	return hasher.finish().hex_encode()

static func _valid_primary(path_value: String, bytes: PackedByteArray, validator: Callable) -> bool:
	if bytes.is_empty():
		return false
	var cache_key := _cache_key(path_value, validator)
	if _verified_primary_hashes.get(cache_key, "") == _bytes_hash(bytes):
		return true
	var result := decode(bytes)
	if not bool(result.ok):
		print("[LOCAL_SAVE] INVALID_INTEGRITY path=%s" % path_value.get_file())
		return false
	return not validator.is_valid() or bool(validator.call(result.value))

static func _cache_key(path_value: String, validator: Callable) -> String:
	return "%s:%d:%s" % [path_value, validator.get_object_id(), validator.get_method()]

static func write(path_value: String, value: Dictionary, validator: Callable = Callable(), backup_value: String = "", temp_value: String = "") -> bool:
	_write_mutex.lock()
	var result := _write_locked(path_value, value, validator, backup_value, temp_value)
	_write_mutex.unlock()
	return result

static func _write_locked(path_value: String, value: Dictionary, validator: Callable, backup_value: String, temp_value: String) -> bool:
	if value.is_empty() or (validator.is_valid() and not bool(validator.call(value))):
		return false
	var temporary := temp_value if not temp_value.is_empty() else path_value + ".tmp"
	var backup := backup_value if not backup_value.is_empty() else path_value + ".backup"
	# JSON serialization and hashing run in native code. Verification compares
	# the exact bytes written instead of rebuilding the entire profile repeatedly.
	var bytes := encode(value)
	if bytes.size() > MAX_BYTES:
		return false
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return _failed("open_temp", FileAccess.get_open_error())
	file.store_buffer(bytes)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK or _read_bytes(temporary) != bytes:
		return _failed("verify_temp", write_error)
	# Never replace a valid backup with a damaged primary. A completed temp also
	# remains recoverable if the application stops between filesystem operations.
	var primary := _read_bytes(path_value) if FileAccess.file_exists(path_value) else PackedByteArray()
	if _valid_primary(path_value, primary, validator):
		var backup_temp := backup + ".tmp"
		var copy_error := DirAccess.copy_absolute(ProjectSettings.globalize_path(path_value), ProjectSettings.globalize_path(backup_temp))
		if copy_error != OK or _read_bytes(backup_temp) != primary:
			return _failed("backup", copy_error)
		var backup_error := DirAccess.rename_absolute(ProjectSettings.globalize_path(backup_temp), ProjectSettings.globalize_path(backup))
		if backup_error != OK:
			return _failed("commit_backup", backup_error)
	var rename_error := DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path_value))
	if rename_error != OK:
		return _failed("commit", rename_error)
	if _verified_primary_hashes.size() >= 16:
		_verified_primary_hashes.clear()
	_verified_primary_hashes[_cache_key(path_value, validator)] = _bytes_hash(bytes)
	return true

static func _failed(stage: String, error_code: int) -> bool:
	print("[LOCAL_SAVE] FAILED stage=%s code=%d" % [stage, error_code])
	return false
