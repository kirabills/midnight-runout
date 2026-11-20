class_name EOSSaveRequestWaiter
extends RefCounted

signal finished(response: Dictionary)

var request_id := ""
var completed := false
var pending_result_codes: Array[int] = []
var timeout_code := -1
var stopped_code := -1

func receive(response: Dictionary) -> void:
	if bool(response.get("pending", false)) or pending_result_codes.has(int(response.get("result_code", -1))):
		return
	if not completed and (request_id.is_empty() or response.get("client_data") == request_id):
		complete.call_deferred(response.duplicate(true))

func timeout() -> void:
	complete({"result_code":timeout_code, "error":"callback_timeout", "retryable":true})

func stopped() -> void:
	complete({"result_code":stopped_code, "error":"service_stopping", "retryable":true})

func complete(response: Dictionary) -> void:
	if completed:
		return
	completed = true
	finished.emit(response)
