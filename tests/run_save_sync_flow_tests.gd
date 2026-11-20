extends SceneTree

var _failures: Array[String] = []

class FakeCloud extends Node:
	var stored: Dictionary = {}
	func is_available() -> bool:
		return true
	func download_profile() -> Dictionary:
		return {"ok":true, "exists":true, "profile":stored.duplicate(true)}
	func upload_profile(profile: Dictionary) -> Dictionary:
		stored = profile.duplicate(true)
		return {"ok":true}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	change_scene_to_file("res://ui/main.tscn")
	await create_timer(2.0).timeout
	var app := current_scene
	var manager := root.get_node("PlayerProfileManager")
	var save := root.get_node("SaveService")
	save.save_now()
	var snapshot: Dictionary = manager.snapshot()
	var original_coins := int(save.data.coins)
	var metadata: Dictionary = manager.local_save.load_metadata()
	metadata["last_synced_revision"] = int(snapshot.metadata.revision) - 1
	metadata["last_cloud_revision"] = int(snapshot.metadata.revision) - 1
	metadata["last_common_revision"] = int(snapshot.metadata.revision) - 1
	manager.local_save.save_metadata(metadata)
	var cloud := FakeCloud.new()
	root.add_child(cloud)
	cloud.stored = snapshot.duplicate(true)
	cloud.stored.metadata.revision = int(snapshot.metadata.revision) + 5
	cloud.stored.economy.coins = original_coins + 900
	cloud.stored.game_state.coins = original_coins + 900
	manager.sync_manager.configure(manager.local_save, cloud, manager.transaction_queue)
	var conflicted: Dictionary = await manager.synchronize_now()
	_expect(String(conflicted.status) == "SYNC_CONFLICT", "conflito real chega ao manager")
	app.call("show_progression")
	await process_frame
	var resolve_button := app.find_child("ResolveSyncConflictButton", true, false) as Button
	_expect(resolve_button != null and resolve_button.visible, "perfil oferece resolução explícita")
	if resolve_button != null:
		resolve_button.pressed.emit()
	await process_frame
	await create_timer(0.25).timeout
	var dialog_content := app.find_child("ProfileSyncConflictContent", true, false) as VBoxContainer
	var dialog := dialog_content.get_parent().get_parent() as PanelContainer if dialog_content != null else null
	_expect(dialog != null and dialog.is_visible_in_tree() and dialog.modulate.a > 0.95, "modal de escolha visível após animação real")
	var description := app.find_child("SyncConflictDescription", true, false) as Label
	_expect(description != null and description.size.y >= 100 and description.text.contains("revisão"), "mensagem e revisões devem aparecer no modal")
	if DisplayServer.get_name() != "headless":
		var screenshot := app.get_viewport().get_texture().get_image()
		_expect(screenshot.save_png("res://.tooling/save-sync-conflict.png") == OK, "captura fiel da UI em execução")
	var local_button := app.find_child("ResolveWithLocalButton", true, false) as Button
	var cloud_button := app.find_child("ResolveWithCloudButton", true, false) as Button
	_expect(local_button != null and local_button.size.y >= 48, "escolha local com alvo touch preservado")
	_expect(cloud_button != null and cloud_button.size.y >= 48, "escolha cloud com alvo touch preservado")
	if local_button != null:
		local_button.pressed.emit()
	await process_frame
	await process_frame
	_expect(manager.last_sync_status() == "RESOLVED_LOCAL", "escolha local conclui com confirmação")
	_expect(int(save.data.coins) == original_coins, "escolha local preserva saldo")
	_expect(int(cloud.stored.metadata.revision) > int(snapshot.metadata.revision) + 5, "resolução local publica revision monotônica")
	# Re-enter a conflict and exercise the other actual UI action.
	cloud.stored.metadata.revision = int(cloud.stored.metadata.revision) + 5
	cloud.stored.economy.coins = original_coins + 900
	cloud.stored.game_state.coins = original_coins + 900
	metadata = manager.local_save.load_metadata()
	metadata.erase("last_synced_fingerprint")
	metadata["last_synced_revision"] = -1
	manager.local_save.save_metadata(metadata)
	await manager.synchronize_now()
	app.call("show_progression")
	await process_frame
	resolve_button = app.find_child("ResolveSyncConflictButton", true, false) as Button
	if resolve_button != null:
		resolve_button.pressed.emit()
	await process_frame
	cloud_button = app.find_child("ResolveWithCloudButton", true, false) as Button
	if cloud_button != null:
		cloud_button.pressed.emit()
	await process_frame
	await process_frame
	_expect(manager.last_sync_status() == "RESOLVED_CLOUD", "escolha cloud passa pelo mesmo bloqueio")
	_expect(int(save.data.coins) == original_coins + 900, "cloud escolhido é aplicado à carteira real")
	app.call("show_progression")
	await process_frame
	cloud.stored.metadata.revision = int(manager.current_profile.metadata.revision) + 1
	cloud.stored.game_state.player_profile.name = "Perfil Android"
	cloud.stored.identity.display_name = "Perfil Android"
	cloud.stored.economy.coins = original_coins + 1100
	cloud.stored.game_state.coins = original_coins + 1100
	await manager.synchronize_now()
	await process_frame
	await process_frame
	var name_label := app.find_child("ProfileDisplayName", true, false) as Label
	_expect(name_label != null and name_label.text == "PERFIL ANDROID", "perfil aberto atualiza nome após download sem exigir navegação")
	_expect(int(save.data.coins) == original_coins + 1100, "perfil aberto recebe a carteira remota junto com o nome")
	# Rapid screen navigation must not invalidate the persistent synchronization service.
	for _iteration: int in range(4):
		app.call("show_progression")
		await process_frame
		app.call("show_main_menu")
		await process_frame
	manager.sync_manager.configure(manager.local_save, manager.cloud_save, manager.transaction_queue)
	cloud.free()
	if _failures.is_empty():
		print("SAVE_SYNC_FLOW_TESTS_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
