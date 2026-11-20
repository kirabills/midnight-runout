extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := root.get_node("EOSManager")
	if not manager.is_cloud_storage_configured():
		print("EOS_CLOUD_READ_TEST_SKIPPED_NO_CONFIGURATION")
		quit(0)
		return
	if not await manager.ensure_ready():
		print("EOS_CLOUD_READ_TEST_NOT_CONFIRMED_AUTH_UNAVAILABLE")
		quit(1)
		return
	var profiles := root.get_node("PlayerProfileManager")
	var before: Dictionary = profiles.snapshot()
	var cloud: Node = profiles.cloud_save
	var result: Dictionary = await cloud.download_profile()
	if not bool(result.get("ok", false)):
		print("EOS_CLOUD_READ_TEST_NOT_CONFIRMED code=%d error=%s" % [int(result.get("result_code", -1)), String(result.get("error", ""))])
		quit(1)
		return
	if not PlayerProfile.semantically_equal(before, profiles.snapshot()):
		push_error("Leitura isolada modificou o perfil ativo")
		quit(1)
		return
	var revision := int(Dictionary(Dictionary(result.get("profile", {})).get("metadata", {})).get("revision", -1))
	print("EOS_CLOUD_READ_TESTS_OK exists=%s revision=%d" % [bool(result.get("exists", false)), revision])
	manager.shutdown()
	await process_frame
	quit(0)
