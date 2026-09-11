extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var eos_manager := root.get_node_or_null("EOSManager")
	var lobby_manager := root.get_node_or_null("EOSLobbyManager")
	if eos_manager == null or lobby_manager == null:
		_fail("EOS autoloads were not created")
		return
	if not bool(eos_manager.call("is_configured")):
		print("EOS LOBBY SMOKE: SKIP • configure eos/* credentials or EOS_* environment variables")
		quit(0)
		return
	if not bool(await eos_manager.call("ensure_ready")):
		_fail("EOS initialization/authentication failed")
		return
	var code := "TST%03d" % (Time.get_ticks_msec() % 1000)
	if not bool(await lobby_manager.call("create_lobby", code, true)):
		_fail("public EOS lobby creation failed")
		return
	var lobby = lobby_manager.get("active_lobby")
	if lobby == null or not bool(lobby.call("is_valid")):
		_fail("EOS returned an invalid lobby")
		return
	await lobby_manager.call("disconnect_session")
	lobby = null
	await process_frame
	eos_manager.call("shutdown")
	print("EOS LOBBY SMOKE: PASS • device auth, public lobby create and cleanup")
	quit(0)

func _fail(message: String) -> void:
	push_error("EOS LOBBY SMOKE: FAIL • %s" % message)
	var lobby_manager := root.get_node_or_null("EOSLobbyManager")
	if lobby_manager != null:
		lobby_manager.call("disconnect_session")
	var eos_manager := root.get_node_or_null("EOSManager")
	if eos_manager != null:
		eos_manager.call("shutdown")
	quit(1)
