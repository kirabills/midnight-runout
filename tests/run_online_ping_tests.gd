extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var multiplayer_service := root.get_node_or_null("MultiplayerManager")
	if multiplayer_service == null:
		_fail("MultiplayerManager autoload was not created")
		return
	var indicator := OnlinePingIndicator.new()
	root.add_child(indicator)
	await process_frame
	if indicator.displayed_latency_for_test() != "PING -- ms":
		_fail("indicator did not start in the waiting state")
		return
	multiplayer_service.emit_signal("latency_updated", 64)
	if indicator.displayed_latency_for_test() != "PING 64 ms" or indicator.quality_for_test(64) != "CONEXÃO BOA":
		_fail("good latency was not shown correctly")
		return
	multiplayer_service.emit_signal("latency_updated", 120)
	if indicator.displayed_latency_for_test() != "PING 120 ms" or indicator.quality_for_test(120) != "CONEXÃO ESTÁVEL":
		_fail("stable latency was not shown correctly")
		return
	multiplayer_service.emit_signal("latency_updated", 220)
	if indicator.displayed_latency_for_test() != "PING 220 ms" or indicator.quality_for_test(220) != "CONEXÃO LENTA":
		_fail("slow latency was not shown correctly")
		return
	indicator.queue_free()
	await process_frame
	print("ONLINE PING TESTS PASS: waiting state • 3 quality ranges • signal-driven HUD updates")
	quit(0)

func _fail(message: String) -> void:
	push_error("ONLINE PING TESTS FAIL: %s" % message)
	quit(1)
