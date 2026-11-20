class_name ServerEventTimeProvider
extends EventTimeProvider
## Relógio monotônico ancorado por timestamp confiável recebido do backend.

var _server_unix_anchor := 0
var _local_ticks_anchor := 0

func synchronize(server_unix_time: int) -> bool:
	if server_unix_time <= 0:
		return false
	_server_unix_anchor = server_unix_time
	_local_ticks_anchor = Time.get_ticks_msec()
	return true

func unix_time() -> int:
	if _server_unix_anchor <= 0:
		return 0
	return _server_unix_anchor + floori(maxi(0, Time.get_ticks_msec() - _local_ticks_anchor) / 1000.0)

func source_name() -> String:
	return "server_anchor"
