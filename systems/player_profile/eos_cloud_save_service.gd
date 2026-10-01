class_name EOSCloudSaveService
extends Node

const CLOUD_FILENAME := "midnight_runout_profile.json"
const CHUNK_SIZE := 16 * 1024
const PLATFORM_POLICY := preload("res://systems/player_profile/cloud_storage_platform_policy.gd")

var _busy := false
var _read_buffers: Dictionary = {}
var _active_transfers: Dictionary = {}

func native_transfers_supported(platform_name: String = OS.get_name()) -> bool:
	return PLATFORM_POLICY.native_transfers_supported(platform_name)

func is_available() -> bool:
	# Resolve the project service at runtime so this reusable class can also be
	# parsed and unit-tested before the autoload scene has finished composing.
	if not native_transfers_supported():
		return false
	var eos_manager := get_node_or_null("/root/EOSManager")
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	if profile_manager != null and not bool(profile_manager.call("can_synchronize_identity")):
		return false
	return eos_manager != null \
			and bool(eos_manager.call("is_ready")) \
			and bool(eos_manager.call("is_cloud_storage_configured"))

func cloud_save_exists() -> bool:
	if not await _acquire():
		return false
	var request_id := _request_id()
	var options := EOS.PlayerDataStorage.QueryFileOptions.new()
	options.filename = CLOUD_FILENAME
	options.client_data = request_id
	EOS.PlayerDataStorage.PlayerDataStorageInterface.query_file(options)
	var response := await _await_matching(IEOS.playerdatastorage_interface_query_file_callback, request_id)
	_release()
	return EOS.is_success(int(response.get("result_code", EOS.Result.UnexpectedError)))

func get_cloud_metadata() -> Dictionary:
	if not await _acquire():
		return {}
	var request_id := _request_id()
	var query_options := EOS.PlayerDataStorage.QueryFileOptions.new()
	query_options.filename = CLOUD_FILENAME
	query_options.client_data = request_id
	EOS.PlayerDataStorage.PlayerDataStorageInterface.query_file(query_options)
	var query_response := await _await_matching(IEOS.playerdatastorage_interface_query_file_callback, request_id)
	if not EOS.is_success(int(query_response.get("result_code", EOS.Result.UnexpectedError))):
		_release()
		return {}
	var metadata_options := EOS.PlayerDataStorage.CopyFileMetadataByFilenameOptions.new()
	metadata_options.filename = CLOUD_FILENAME
	var metadata_response: Dictionary = EOS.PlayerDataStorage.PlayerDataStorageInterface.copy_file_metadata_by_filename(metadata_options)
	_release()
	return Dictionary(metadata_response.get("metadata", {})).duplicate(true) if EOS.is_success(int(metadata_response.get("result_code", EOS.Result.UnexpectedError))) else {}

func upload_profile(profile: Dictionary) -> Dictionary:
	if not bool(PlayerProfile.validate(profile).ok) or not is_available() or not await _acquire():
		return {"ok":false, "error":"cloud_unavailable_or_invalid"}
	var request_id := _request_id()
	var options := EOS.PlayerDataStorage.WriteFileOptions.new()
	options.filename = CLOUD_FILENAME
	options.client_data = request_id
	options.chunk_length_bytes = CHUNK_SIZE
	options.data = JSON.stringify(profile).to_utf8_buffer()
	var transfer_request: Variant = EOS.PlayerDataStorage.PlayerDataStorageInterface.write_file(options)
	if transfer_request == null:
		_release()
		return {"ok":false, "error":"write_not_started"}
	_guard_transfer(request_id, options, transfer_request)
	var response := await _await_matching(IEOS.playerdatastorage_interface_write_file_callback, request_id)
	_retire_transfer.call_deferred(request_id)
	_release()
	var result_code := int(response.get("result_code", EOS.Result.UnexpectedError))
	return {"ok":EOS.is_success(result_code), "result_code":result_code}

func download_profile() -> Dictionary:
	if not is_available() or not await _acquire():
		return {"ok":false, "exists":false, "error":"cloud_unavailable"}
	var request_id := _request_id()
	_read_buffers[request_id] = PackedByteArray()
	var chunk_callback := _on_read_chunk.bind(request_id)
	IEOS.playerdatastorage_interface_read_file_data_callback.connect(chunk_callback)
	var options := EOS.PlayerDataStorage.ReadFileOptions.new()
	options.filename = CLOUD_FILENAME
	options.client_data = request_id
	options.read_chunk_length_bytes = CHUNK_SIZE
	var transfer_request: Variant = EOS.PlayerDataStorage.PlayerDataStorageInterface.read_file(options)
	if transfer_request == null:
		IEOS.playerdatastorage_interface_read_file_data_callback.disconnect(chunk_callback)
		_read_buffers.erase(request_id)
		_release()
		return {"ok":false, "exists":false, "error":"read_not_started"}
	_guard_transfer(request_id, options, transfer_request)
	var response := await _await_matching(IEOS.playerdatastorage_interface_read_file_callback, request_id)
	_retire_transfer.call_deferred(request_id)
	IEOS.playerdatastorage_interface_read_file_data_callback.disconnect(chunk_callback)
	var bytes: PackedByteArray = _read_buffers.get(request_id, PackedByteArray())
	_read_buffers.erase(request_id)
	_release()
	var result_code := int(response.get("result_code", EOS.Result.UnexpectedError))
	if result_code == EOS.Result.NotFound:
		return {"ok":true, "exists":false, "result_code":result_code}
	if not EOS.is_success(result_code):
		return {"ok":false, "exists":false, "result_code":result_code}
	var parser := JSON.new()
	if parser.parse(bytes.get_string_from_utf8()) != OK:
		return {"ok":false, "exists":true, "error":"invalid_cloud_json"}
	var parsed: Variant = parser.data
	if not parsed is Dictionary or not bool(PlayerProfile.validate(parsed).ok):
		return {"ok":false, "exists":true, "error":"invalid_cloud_profile"}
	return {"ok":true, "exists":true, "profile":parsed, "result_code":result_code}

func delete_cloud_save() -> bool:
	if not is_available() or not await _acquire():
		return false
	var request_id := _request_id()
	var options := EOS.PlayerDataStorage.DeleteFileOptions.new()
	options.filename = CLOUD_FILENAME
	options.client_data = request_id
	EOS.PlayerDataStorage.PlayerDataStorageInterface.delete_file(options)
	var response := await _await_matching(IEOS.playerdatastorage_interface_delete_file_callback, request_id)
	_release()
	return EOS.is_success(int(response.get("result_code", EOS.Result.UnexpectedError)))

func _on_read_chunk(callback_data: Dictionary, request_id: String) -> void:
	if String(callback_data.get("client_data", "")) != request_id or not _read_buffers.has(request_id):
		return
	var bytes: PackedByteArray = _read_buffers[request_id]
	bytes.append_array(callback_data.get("data_chunk", PackedByteArray()))
	_read_buffers[request_id] = bytes

func _await_matching(source_signal: Signal, request_id: String) -> Dictionary:
	while true:
		var response: Dictionary = await source_signal
		if String(response.get("client_data", "")) == request_id:
			return response
	return {}

func _acquire() -> bool:
	while _busy:
		await get_tree().process_frame
	_busy = true
	return true

func _release() -> void:
	_busy = false

func _guard_transfer(request_id: String, options: RefCounted, transfer_request: Variant) -> void:
	# EOSG's native wrapper releases the EOS transfer handle in the wrapper
	# destructor. Keeping both references here prevents GDScript from reclaiming
	# them while progress callbacks are still in flight on Android.
	_active_transfers[request_id] = {
		"options": options,
		"request": transfer_request,
	}

func _retire_transfer(request_id: String) -> void:
	# The completion signal resumes the awaiting coroutine before the native EOS
	# callback has fully unwound. Deferred release avoids freeing its client data
	# or transfer handle from inside that callback.
	_active_transfers.erase(request_id)

func _request_id() -> String:
	return "%s:%d:%d" % [CLOUD_FILENAME, Time.get_ticks_usec(), randi()]
