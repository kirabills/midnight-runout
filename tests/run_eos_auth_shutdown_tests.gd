extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := root.get_node("EOSManager")
	if not manager.is_configured():
		print("EOS_AUTH_SHUTDOWN_TEST_SKIPPED_NO_CONFIGURATION")
		quit(0)
		return
	var output := {}
	var start_login := func() -> void: output["ready"] = await manager.ensure_ready()
	start_login.call_deferred()
	await process_frame
	await process_frame
	manager.shutdown()
	await process_frame
	await process_frame
	if manager.is_ready() or not bool(manager.get("_shutting_down")):
		push_error("EOS continua pronto após shutdown")
		quit(1)
		return
	print("EOS_AUTH_SHUTDOWN_TESTS_OK login_wait_completed=%s" % output.has("ready"))
	quit(0)
