class_name SupabaseManager
extends Node

## Gerenciador REST leve para o Supabase
## Criado para manter a prioridade Android sem pesar a inicialização com plugins completos.

signal auth_completed(success: bool, id: String)
signal data_saved(success: bool)

var _url := ""
var _anon_key := ""
var _session_token := ""
var _user_id := ""
var _http: HTTPRequest

func _ready() -> void:
	_http = HTTPRequest.new()
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)

func configure(url: String, anon_key: String) -> void:
	_url = url
	_anon_key = anon_key

func is_configured() -> bool:
	return not _url.is_empty() and not _anon_key.is_empty()

func login_with_eos_token(_eos_puid: String, _eos_id_token: String) -> void:
	# Integração customizada para trocar o token EOS por uma sessão Supabase, 
	# ou simplesmente registrar o UUID via Edge Function segura.
	# A ser implementado na Fase 4 (Login/Identidade).
	auth_completed.emit(false, "")

func save_match_result(player_won: bool, pocketed_count: int, reward: int) -> void:
	if not is_configured() or _user_id.is_empty():
		return
	
	var payload := JSON.stringify({
		"user_id": _user_id,
		"player_won": player_won,
		"pocketed_count": pocketed_count,
		"reward": reward,
		"timestamp": Time.get_datetime_string_from_system()
	})
	
	var headers := [
		"apikey: " + _anon_key,
		"Authorization: Bearer " + (_session_token if not _session_token.is_empty() else _anon_key),
		"Content-Type: application/json",
		"Prefer: return=minimal"
	]
	
	_http.request(_url + "/rest/v1/match_history", headers, HTTPClient.METHOD_POST, payload)

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	# Tratar repostas de forma enxuta sem lockar a Main Thread
	if result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300:
		data_saved.emit(true)
	else:
		data_saved.emit(false)
