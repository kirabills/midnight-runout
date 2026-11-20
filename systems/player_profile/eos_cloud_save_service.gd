class_name EOSCloudSaveService
extends Node

const CLOUD_FILENAME := "midnight_runout_profile.json"
const CHUNK_SIZE := 16 * 1024
const PLATFORM_POLICY := preload("res://systems/player_profile/cloud_storage_platform_policy.gd")
signal stopping

const MAX_DOWNLOAD_BYTES := AtomicSaveFile.MAX_BYTES
var _stopped := false
var _backgrounded := false
var _generation := 0
var _retained_queries: Dictionary = {}
var _chunk_errors: Dictionary = {}
var _download_sizes: Dictionary = {}

func _ready() -> void:
	IEOS.playerdatastorage_interface_read_file_callback.connect(_on_transfer_complete)
	IEOS.playerdatastorage_interface_write_file_callback.connect(_on_transfer_complete)
	for source: Signal in [IEOS.playerdatastorage_interface_query_file_callback, IEOS.playerdatastorage_interface_delete_file_callback]:
		source.connect(_on_query_complete)

var _busy := false
var _read_buffers: Dictionary = {}
var _active_transfers: Dictionary = {}

func native_transfers_supported(platform_name: String = OS.get_name()) -> bool:
	return PLATFORM_POLICY.native_transfers_supported(platform_name)

func is_available() -> bool:
	# Resolve the project service at runtime so this reusable class can also be
	# parsed and unit-tested before the autoload scene has finished composing.
	if _stopped or _backgrounded or not native_transfers_supported():
		return false
	var eos_manager := get_node_or_null("/root/EOSManager")
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	if profile_manager != null and not bool(profile_manager.call("can_synchronize_identity")):
		return false
	return eos_manager != null \
			and bool(eos_manager.call("is_ready")) \
			and bool(eos_manager.call("is_cloud_storage_configured"))

func cloud_save_exists() -> bool:
	if not _acquire():
		return false
	var request_id := _request_id()
	var options := EOS.PlayerDataStorage.QueryFileOptions.new()
	options.filename = CLOUD_FILENAME
	options.client_data = request_id
	_retained_queries[request_id] = options
	EOS.PlayerDataStorage.PlayerDataStorageInterface.query_file(options)
	var response := await _await_matching(IEOS.playerdatastorage_interface_query_file_callback, request_id)
	_release()
	return EOS.is_success(int(response.get("result_code", EOS.Result.UnexpectedError)))

func unavailability_details() -> Dictionary:
	var eos_manager := get_node_or_null("/root/EOSManager")
	var profile_manager := get_node_or_null("/root/PlayerProfileManager")
	if _stopped:
		return {"error":"service_stopping", "retryable":false}
	if not native_transfers_supported() or eos_manager == null or not bool(eos_manager.call("is_cloud_storage_configured")):
		return {"error":"cloud_not_configured_or_supported", "retryable":false}
	if profile_manager != null and not bool(profile_manager.call("can_synchronize_identity")):
		return {"error":"account_reauthentication_required", "retryable":false}
	return {"error":"cloud_temporarily_unavailable", "retryable":bool(eos_manager.call("is_authentication_retryable"))}

func get_cloud_metadata() -> Dictionary:
	if not _acquire():
		return {}
	var request_id := _request_id()
	var query_options := EOS.PlayerDataStorage.QueryFileOptions.new()
	query_options.filename = CLOUD_FILENAME
	query_options.client_data = request_id
	_retained_queries[request_id] = query_options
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
	if not bool(PlayerProfile.validate(profile).ok) or not is_available() or not _acquire():
		return {"ok":false, "error":"cloud_unavailable_or_invalid"}
	var request_id := _request_id()
	var options := EOS.PlayerDataStorage.WriteFileOptions.new()
	options.filename = CLOUD_FILENAME
	options.client_data = request_id
	options.chunk_length_bytes = CHUNK_SIZE
	options.data = AtomicSaveFile.encode(profile)
	if options.data.size() > MAX_DOWNLOAD_BYTES:
		_release()
		return {"ok":false, "error":"save_too_large", "retryable":false}
	var transfer_request: Variant = EOS.PlayerDataStorage.PlayerDataStorageInterface.write_file(options)
	if transfer_request == null:
		_release()
		return {"ok":false, "error":"write_not_started"}
	_guard_transfer(request_id, options, transfer_request)
	var response := await _await_matching(IEOS.playerdatastorage_interface_write_file_callback, request_id)
	_release()
	return _result(response)

func download_profile() -> Dictionary:
	if not is_available() or not _acquire():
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
	IEOS.playerdatastorage_interface_read_file_data_callback.disconnect(chunk_callback)
	var bytes: PackedByteArray = _read_buffers.get(request_id, PackedByteArray())
	var invalid_chunks := _chunk_errors.has(request_id) or (EOS.is_success(int(response.get("result_code", -1))) and bytes.size() != int(_download_sizes.get(request_id, -1)))
	_read_buffers.erase(request_id)
	_chunk_errors.erase(request_id)
	_download_sizes.erase(request_id)
	_release()
	var result_code := int(response.get("result_code", EOS.Result.UnexpectedError))
	if result_code == EOS.Result.NotFound:
		return {"ok":true, "exists":false, "result_code":result_code}
	if not EOS.is_success(result_code):
		return _result(response).merged({"exists":false})
	if invalid_chunks:
		return {"ok":false, "exists":true, "error":"invalid_cloud_chunks", "retryable":false}
	return decode_profile_payload(bytes).merged({"result_code":result_code})

func decode_profile_payload(bytes: PackedByteArray) -> Dictionary:
	if bytes.is_empty() or bytes.size() > MAX_DOWNLOAD_BYTES:
		return {"ok":false, "exists":true, "error":"invalid_cloud_size", "retryable":false}
	var decoded := AtomicSaveFile.decode(bytes)
	if not bool(decoded.ok):
		return {"ok":false, "exists":true, "error":"cloud_%s" % String(decoded.error), "retryable":false}
	var parsed: Dictionary = decoded.value
	if not bool(PlayerProfile.validate(parsed).ok):
		return {"ok":false, "exists":true, "error":"invalid_cloud_profile", "retryable":false}
	return {"ok":true, "exists":true, "profile":parsed}

func delete_cloud_save() -> bool:
	if not is_available() or not _acquire():
		return false
	var request_id := _request_id()
	var options := EOS.PlayerDataStorage.DeleteFileOptions.new()
	options.filename = CLOUD_FILENAME
	options.client_data = request_id
	_retained_queries[request_id] = options
	EOS.PlayerDataStorage.PlayerDataStorageInterface.delete_file(options)
	var response := await _await_matching(IEOS.playerdatastorage_interface_delete_file_callback, request_id)
	_release()
	return EOS.is_success(int(response.get("result_code", EOS.Result.UnexpectedError)))

func _on_read_chunk(callback_data: Dictionary, request_id: String) -> void:
	if String(callback_data.get("client_data", "")) != request_id or not _read_buffers.has(request_id):
		return
	var bytes: PackedByteArray = _read_buffers[request_id]
	var chunk: Variant = callback_data.get("data_chunk")
	var total := int(callback_data.get("total_file_size_bytes", -1))
	if not chunk is PackedByteArray or total < 0 or total > MAX_DOWNLOAD_BYTES or bytes.size() + chunk.size() > total or int(callback_data.get("data_chunk_length_bytes", -1)) != chunk.size():
		_chunk_errors[request_id] = true
		return
	if _download_sizes.has(request_id) and int(_download_sizes[request_id]) != total:
		_chunk_errors[request_id] = true
		return
	_download_sizes[request_id] = total
	bytes.append_array(chunk)
	_read_buffers[request_id] = bytes

func _await_matching(source_signal: Signal, request_id: String) -> Dictionary:
	var waiter := EOSSaveRequestWaiter.new()
	waiter.pending_result_codes = [EOS.Result.OperationWillRetry]
	waiter.request_id = request_id
	waiter.timeout_code = EOS.Result.TimedOut
	waiter.stopped_code = EOS.Result.Canceled
	source_signal.connect(waiter.receive)
	stopping.connect(waiter.stopped)
	var timer := get_tree().create_timer(45.0, true, false, true)
	timer.timeout.connect(waiter.timeout)
	var response: Dictionary = await waiter.finished
	source_signal.disconnect(waiter.receive)
	stopping.disconnect(waiter.stopped)
	if timer.timeout.is_connected(waiter.timeout):
		timer.timeout.disconnect(waiter.timeout)
	print("[CLOUD_SAVE] operation_id=%s result_code=%d background=%s" % [request_id, int(response.get("result_code", -1)), _backgrounded])
	return response

func _acquire() -> bool:
	if _busy or not is_available():
		return false
	_busy = true
	return true

func _release() -> void:
	# A timed-out native operation is still active until EOS reports completion.
	# Keep the gate closed, including after resume, instead of launching a second.
	_busy = not _active_transfers.is_empty() or not _retained_queries.is_empty()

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
	_release()

func _on_transfer_complete(response: Dictionary) -> void:
	if int(response.get("result_code", EOS.Result.Success)) == EOS.Result.OperationWillRetry:
		return
	var request_id := String(response.get("client_data", ""))
	if _active_transfers.has(request_id):
		_retire_transfer.call_deferred(request_id)
	else:
		print("[CLOUD_SAVE] IGNORE_OLD_CALLBACK")

func _on_query_complete(response: Dictionary) -> void:
	if int(response.get("result_code", EOS.Result.Success)) == EOS.Result.OperationWillRetry:
		return
	var request_id := String(response.get("client_data", ""))
	if _retained_queries.has(request_id):
		_retire_query.call_deferred(request_id)

func _retire_query(request_id: String) -> void:
	_retained_queries.erase(request_id)
	_release()

func _result(response: Dictionary) -> Dictionary:
	var code := int(response.get("result_code", EOS.Result.UnexpectedError))
	var recoverable := code in [EOS.Result.TimedOut, EOS.Result.NoConnection, EOS.Result.NetworkDisconnected, EOS.Result.ApplicationSuspended, EOS.Result.ServiceFailure, EOS.Result.TooManyRequests, EOS.Result.Canceled, EOS.Result.OperationWillRetry, EOS.Result.RequestInProgress]
	return {"ok":EOS.is_success(code), "result_code":code, "error":String(response.get("error", "eos_%d" % code)), "retryable":recoverable}

func stop() -> void:
	if _stopped:
		return
	_stopped = true
	_generation += 1
	stopping.emit()
	# Cancel without dropping the handle; its final callback owns retirement.
	for transfer: Dictionary in _active_transfers.values():
		var request: Variant = transfer.get("request")
		if is_instance_valid(request) and request.has_method("cancel_request"):
			request.call("cancel_request")

func _notification(notification_code: int) -> void:
	if notification_code == NOTIFICATION_APPLICATION_PAUSED:
		_backgrounded = true
	elif notification_code == NOTIFICATION_APPLICATION_RESUMED:
		_backgrounded = false

func _exit_tree() -> void:
	stop()

func _request_id() -> String:
	return "%s:%d:%d:%d" % [CLOUD_FILENAME, _generation, Time.get_ticks_usec(), randi()]
