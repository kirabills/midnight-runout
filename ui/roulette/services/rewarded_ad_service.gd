class_name RewardedAdService
extends RefCounted

signal state_changed(state: AdState, operation_id: String)
signal completed(operation_id: String)
signal failed(operation_id: String, reason: String)
signal cancelled(operation_id: String)

enum AdState { IDLE, LOADING, AVAILABLE, STARTED, COMPLETED, FAILED, CANCELLED }

var current_state := AdState.IDLE
var is_busy := false

func show_rewarded_ad(_operation_id: String) -> bool:
	push_error("RewardedAdService.show_rewarded_ad deve ser implementado pelo provedor.")
	return false

func _set_state(value: AdState, operation_id: String) -> void:
	current_state = value
	state_changed.emit(value, operation_id)

func _complete(operation_id: String) -> void:
	_set_state(AdState.COMPLETED, operation_id)
	completed.emit(operation_id)

func _fail(operation_id: String, reason: String) -> void:
	_set_state(AdState.FAILED, operation_id)
	failed.emit(operation_id, reason)

func _cancel(operation_id: String) -> void:
	_set_state(AdState.CANCELLED, operation_id)
	cancelled.emit(operation_id)

static func state_label(value: AdState) -> String:
	match value:
		AdState.LOADING: return "Carregando anuncio..."
		AdState.AVAILABLE: return "Anuncio disponivel"
		AdState.STARTED: return "Anuncio em exibicao..."
		AdState.COMPLETED: return "Anuncio concluido"
		AdState.FAILED: return "Falha ao carregar anuncio"
		AdState.CANCELLED: return "Anuncio cancelado"
		_: return ""
