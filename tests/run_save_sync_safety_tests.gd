extends SceneTree

var _failures: Array[String] = []

class FailingStorage extends LocalProfileSaveService:
	var reject_profile := false
	func save_profile(profile: Dictionary) -> bool:
		return false if reject_profile else super.save_profile(profile)

class FailingQueue extends ProfileTransactionQueue:
	var reject_confirmation := false
	func confirm(transaction_ids: Array[String]) -> bool:
		return false if reject_confirmation else super.confirm(transaction_ids)

class ControlledCloud extends Node:
	signal native_complete(response: Dictionary)
	signal continue_upload
	signal continue_download
	var stored: Dictionary = {}
	var hold_upload := false
	var hold_download := false
	var upload_started := false
	var download_started := false
	var fail_upload := false
	var fail_download := false
	var upload_count := 0
	var available := true

	func is_available() -> bool:
		return available

	func download_profile() -> Dictionary:
		download_started = true
		var result := stored.duplicate(true)
		if hold_download:
			await continue_download
		if fail_download:
			return {"ok":false, "error":"connection_lost", "retryable":true}
		return {"ok":true, "exists":not result.is_empty(), "profile":result}

	func upload_profile(profile: Dictionary) -> Dictionary:
		upload_started = true
		upload_count += 1
		var snapshot := profile.duplicate(true)
		if hold_upload:
			await continue_upload
		if fail_upload:
			return {"ok":false, "error":"connection_lost", "retryable":true}
		stored = snapshot
		return {"ok":true}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_test_atomic_recovery()
	_test_validation()
	_test_long_offline_history()
	_test_legacy_mirror_failure()
	_test_autosave_after_caller_rollback()
	await _test_sync_decisions()
	await _test_remote_includes_local_rotation()
	await _test_login_callback_during_download()
	await _test_change_during_upload()
	await _test_change_during_download()
	await _test_account_commit_failures()
	await _test_real_gameplay_during_upload()
	await _test_waiter_lifecycle()
	if _failures.is_empty():
		print("SAVE_SYNC_SAFETY_TESTS_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _profile(revision: int, coins: int = 500) -> Dictionary:
	var game_state: Dictionary = root.get_node("SaveService").call("defaults")
	game_state.coins = coins
	var profile := PlayerProfile.create_default("SAFETY-INSTALL", "WINDOWS", game_state)
	profile.metadata.revision = revision
	profile.identity.eos_product_user_id = "SAME-PLAYER"
	return profile

func _harness(profile: Dictionary, remote: Dictionary = {}) -> Dictionary:
	var storage := LocalProfileSaveService.new("user://save-safety-%d" % Time.get_ticks_usec())
	_expect(storage.save_profile(profile), "fixture persistido")
	var metadata := {"last_synced_revision":int(profile.metadata.revision), "last_cloud_revision":int(profile.metadata.revision), "last_common_revision":int(profile.metadata.revision)}
	_expect(storage.save_metadata(metadata), "metadados persistidos")
	var queue := ProfileTransactionQueue.new(storage)
	var cloud := ControlledCloud.new()
	cloud.stored = remote.duplicate(true)
	root.add_child(cloud)
	var sync := ProfileSyncManager.new()
	root.add_child(sync)
	sync.configure(storage, cloud, queue)
	return {"storage":storage, "queue":queue, "cloud":cloud, "sync":sync}

func _dispose(harness: Dictionary) -> void:
	harness.sync.free()
	harness.cloud.free()

func _test_atomic_recovery() -> void:
	var storage := LocalProfileSaveService.new("user://atomic-safety-%d" % Time.get_ticks_usec())
	var initial := _profile(5)
	_expect(storage.save_profile(initial), "primeira instalação grava perfil")
	_expect(storage.save_profile(_profile(6, 600)), "save cria backup válido")
	var corrupt := FileAccess.open(storage.profile_path, FileAccess.WRITE)
	corrupt.store_string("{broken")
	corrupt.close()
	_expect(storage.save_profile(_profile(7, 700)), "gravar após corrupção preserva backup")
	var backup := AtomicSaveFile.read(storage.backup_path)
	_expect(int(backup.metadata.revision) == 5, "principal corrompido não sobrescreve backup válido")
	var temp := FileAccess.open(storage.temporary_path, FileAccess.WRITE)
	temp.store_string(JSON.stringify(AtomicSaveFile.sealed(_profile(8, 800))))
	temp.close()
	_expect(int(storage.load_profile().metadata.revision) == 8, "fechamento antes do rename recupera temp mais novo")
	var tampered := AtomicSaveFile.sealed(_profile(9, 900))
	tampered.game_state.coins = 999
	var damaged := FileAccess.open(storage.profile_path, FileAccess.WRITE)
	damaged.store_string(JSON.stringify(tampered))
	damaged.close()
	_expect(int(storage.load_profile().metadata.revision) == 7, "integridade inválida recupera backup")
	_expect(storage.save_metadata({"last_synced_revision":1}), "metadados iniciais")
	_expect(storage.save_metadata({"last_synced_revision":2}), "backup de metadados")
	var broken_metadata := FileAccess.open(storage.metadata_path, FileAccess.WRITE)
	broken_metadata.store_string("{broken")
	broken_metadata.close()
	_expect(int(storage.load_metadata().last_synced_revision) == 1, "metadados corrompidos recuperam backup")
	var queue := ProfileTransactionQueue.new(storage)
	_expect(not queue.enqueue("ADD_COINS", "", 10, "TEST", "P", "D", {}, "op-1").is_empty(), "fila inicial")
	_expect(not queue.enqueue("ADD_COINS", "", 20, "TEST", "P", "D", {}, "op-2").is_empty(), "fila sequencial")
	var broken_queue := FileAccess.open(storage.pending_operations_path, FileAccess.WRITE)
	broken_queue.store_string("{\"operations\":false}")
	broken_queue.close()
	var recovered_queue := ProfileTransactionQueue.new(storage)
	_expect(recovered_queue.contains("op-1"), "fila inválida não impede recuperar o backup")

func _test_validation() -> void:
	for invalid_revision: Variant in ["153", -1, 1.5, null]:
		var candidate := _profile(10)
		candidate.metadata.revision = invalid_revision
		_expect(not bool(PlayerProfile.validate(candidate).ok), "revision inválida rejeitada")
	var future := _profile(10)
	future.metadata.save_version = PlayerProfile.SAVE_VERSION + 1
	_expect(not bool(PlayerProfile.validate(future).ok), "schema futuro rejeitado sem downgrade")
	var bad_shape := _profile(10)
	bad_shape.game_state.powerups = []
	_expect(not bool(PlayerProfile.validate(bad_shape).ok), "shape que causaria runtime rejeitado")
	var nested := _profile(10)
	nested.game_state.cosmetics.owned = {}
	_expect(not bool(PlayerProfile.validate(nested).ok), "coleção cosmética inválida não chega ao runtime")
	nested.game_state.cosmetics = {"owned":[{}], "equipped":{}}
	_expect(not bool(PlayerProfile.validate(nested).ok), "IDs cosméticos precisam ser strings")
	nested.game_state.cosmetics = {"owned":[], "equipped":{}}
	nested.game_state.unlocked_cues = [{}]
	_expect(not bool(PlayerProfile.validate(nested).ok), "IDs de tacos precisam ser strings")
	nested.game_state.unlocked_cues = []
	nested.game_state.selected_cue = {}
	_expect(not bool(PlayerProfile.validate(nested).ok), "seleção de taco inválida rejeitada antes da conversão")
	var missing := _profile(10)
	missing.economy.clear()
	_expect(not bool(PlayerProfile.validate(missing).ok), "campos obrigatórios da carteira não podem desaparecer")
	_expect(bool(PlayerProfile.validate(JSON.parse_string(JSON.stringify(_profile(10)))).ok), "JSON numérico legado continua compatível")
	var encoded := AtomicSaveFile.encode(_profile(10))
	_expect(bool(AtomicSaveFile.decode(encoded).ok), "integridade sobre os bytes gravados aceita JSON nativo")
	var changed_text := encoded.get_string_from_utf8().replace('"coins":500', '"coins":501')
	_expect(not bool(AtomicSaveFile.decode(changed_text.to_utf8_buffer()).ok), "JSON válido alterado não passa na integridade dos bytes")

func _test_sync_decisions() -> void:
	var profile := _profile(153)
	for cloud_revision: int in [149, 153, 160]:
		var remote := profile.duplicate(true)
		remote.metadata.revision = cloud_revision
		if cloud_revision == 160:
			remote.economy.coins = 600
			remote.game_state.coins = 600
		var h := _harness(profile, remote)
		var result: Dictionary = await h.sync.sync_profile(profile)
		var expected := "UPLOADED_NEWER" if cloud_revision < 153 else ("IN_SYNC" if cloud_revision == 153 else "DOWNLOADED")
		_expect(String(result.status) == expected, "decisão revisions local153/cloud%d" % cloud_revision)
		_expect(int(h.storage.load_profile().metadata.revision) >= 153, "nunca regride revision local")
		_dispose(h)
	var no_cloud := _harness(profile)
	var initial: Dictionary = await no_cloud.sync.sync_profile(profile)
	_expect(String(initial.status) == "UPLOADED_INITIAL", "ausência confirmada faz upload")
	no_cloud.cloud.fail_download = true
	var failed_download: Dictionary = await no_cloud.sync.sync_profile(profile)
	_expect(String(failed_download.status) == "ERROR", "falha de download não é ausência de cloud")
	_expect(int(no_cloud.storage.load_profile().metadata.revision) == 153, "queda no download preserva local")
	no_cloud.cloud.available = false
	var offline: Dictionary = await no_cloud.sync.sync_profile(profile)
	_expect(String(offline.status) == "OFFLINE", "offline não bloqueia nem apaga save")
	_dispose(no_cloud)
	var divergent := _harness(profile, _profile(154, 900))
	divergent.storage.save_metadata({"last_synced_revision":152, "last_cloud_revision":152, "last_common_revision":152})
	var conflict: Dictionary = await divergent.sync.sync_profile(profile)
	_expect(String(conflict.status) == "SYNC_CONFLICT", "dois dispositivos divergentes exigem escolha")
	_expect(not String(conflict.local_copy).is_empty() and not String(conflict.cloud_copy).is_empty(), "duas cópias recuperáveis no conflito")
	_dispose(divergent)
	var invalid := _harness(profile, _profile(160))
	invalid.cloud.stored.metadata.revision = -1
	var rejected: Dictionary = await invalid.sync.sync_profile(profile)
	_expect(String(rejected.status) == "ERROR" and not bool(rejected.retryable), "cloud inválido não entra em retry infinito")
	_dispose(invalid)

func _test_remote_includes_local_rotation() -> void:
	var base := _profile(154, 568924)
	base.metadata.applied_transaction_ids = ["common-reward"]
	base.game_state.missions = {"last_time":100, "daily":{"period":20, "selected":["old"], "progress":{}, "claimed":[]}, "history":{"daily":[]}}
	var local := base.duplicate(true)
	local.metadata.revision = 155
	local.game_state.missions.last_time = 200
	local.game_state.missions.daily.period = 21
	local.game_state.missions.daily.selected = ["new"]
	local.game_state.missions.history.daily = [{"period":"20", "ids":["old"], "completed":[]}]
	var remote := local.duplicate(true)
	remote.metadata.revision = 158
	remote.metadata.applied_transaction_ids = ["common-reward", "android-match"]
	remote.economy.coins = 569506
	remote.game_state.coins = 569506
	remote.game_state.missions.last_time = 190
	remote.game_state.missions.history.daily[0].completed = ["android-mission"]
	var h := _harness(base, remote)
	_expect(h.storage.save_confirmed_profile(base), "baseline confirmada persistida")
	_expect(h.storage.save_profile(local) and h.storage.save_profile(local), "rotação diária pode substituir backup sem perder baseline")
	h.sync.configure(h.storage, h.cloud, h.queue)
	var result: Dictionary = await h.sync.sync_profile(local)
	_expect(String(result.status) == "DOWNLOADED_NEWER", "rotação diária já contida na nuvem não bloqueia saldo Android")
	_expect(int(h.storage.load_profile().game_state.coins) == 569506, "PC adota saldo Android sem duplicar recompensa")
	_expect(h.cloud.upload_count == 0, "saldo inferior do PC não é publicado")
	_dispose(h)
	for field: String in ["coins", "player_profile", "story"]:
		var changed := local.duplicate(true)
		if field == "coins":
			changed.economy.coins = 568800
			changed.game_state.coins = 568800
		elif field == "player_profile":
			changed.game_state.player_profile.name = "Nome offline"
		else:
			changed.game_state.story = {"important_choices":{"new_choice":true}}
		var divergent := _harness(base, remote)
		divergent.storage.save_profile(changed)
		var conflict: Dictionary = await divergent.sync.sync_profile(changed)
		_expect(String(conflict.status) == "SYNC_CONFLICT", "alteração local exclusiva em %s exige escolha" % field)
		_expect(divergent.cloud.upload_count == 0, "conflito não substitui perfil remoto")
		_dispose(divergent)
	var unknown := _harness(local, remote)
	unknown.sync.set("_confirmed_profile", {})
	unknown.storage.save_metadata({"last_synced_revision":154, "last_cloud_revision":154})
	var no_base: Dictionary = await unknown.sync.sync_profile(local)
	_expect(String(no_base.status) == "SYNC_CONFLICT", "baseline ausente não autoriza adoção automática")
	_dispose(unknown)
	var claimed := local.duplicate(true)
	claimed.game_state.missions.history.daily[0].completed = ["pc-only-mission"]
	_expect(not ProfileSyncAncestry.includes_local_changes(base, claimed, remote, false), "conclusão local ausente no histórico remoto não pode desaparecer")

func _test_login_callback_during_download() -> void:
	var local := _profile(155, 568924)
	local.metadata.applied_transaction_ids = ["common"]
	var remote := local.duplicate(true)
	remote.metadata.revision = 158
	remote.metadata.applied_transaction_ids = ["common", "android"]
	remote.economy.coins = 569506
	remote.game_state.coins = 569506
	var h := _harness(local, remote)
	h.cloud.hold_download = true
	var active := local.duplicate(true)
	h.sync.current_profile_provider = func() -> Dictionary: return active
	var output := {}
	var run_sync := func() -> void: output["result"] = await h.sync.sync_profile(local)
	run_sync.call_deferred()
	await process_frame
	active.identity.last_login = int(active.identity.last_login) + 10
	h.cloud.continue_download.emit()
	await process_frame
	await process_frame
	_expect(output.has("result") and String(output.result.status) == "DOWNLOADED_NEWER", "callback de login durante download não cria conflito de saldo")
	_expect(int(h.storage.load_profile().game_state.coins) == 569506, "saldo remoto é aplicado após callback tardio de login")
	_dispose(h)

func _test_legacy_mirror_failure() -> void:
	var manager := root.get_node("PlayerProfileManager")
	var save := root.get_node("SaveService")
	var previous_path := String(save.get("_temp_path"))
	var coins_before := int(save.data.coins)
	save.set("_temp_path", "user://missing-save-mirror-%d/legacy.tmp" % Time.get_ticks_usec())
	_expect(bool(save.grant_coins(7, "TEST", "durable-central-with-failed-mirror")), "falha no espelho não desfaz recompensa já persistida no perfil central")
	var stored: Dictionary = manager.local_save.load_profile()
	_expect(int(stored.game_state.coins) == coins_before + 7 and int(save.data.coins) == coins_before + 7, "perfil central e memória mantêm a mesma recompensa")
	save.set("_temp_path", previous_path)
	_expect(bool(save.save_now()), "gravação seguinte recupera espelho legado")

func _test_autosave_after_caller_rollback() -> void:
	var manager := root.get_node("PlayerProfileManager")
	var save := root.get_node("SaveService")
	var original_storage: LocalProfileSaveService = manager.local_save
	var storage := FailingStorage.new(original_storage.base_dir)
	manager.local_save = storage
	var before: Dictionary = save.data.duplicate(true)
	storage.reject_profile = true
	save.data.coins = int(save.data.coins) + 9
	_expect(not bool(save.save_now()), "falha central continua sendo reportada ao chamador")
	# Same rollback performed by gameplay reward callers after a failed commit.
	save.data = before
	storage.reject_profile = false
	manager._on_autosave_timeout()
	_expect(int(storage.load_profile().game_state.coins) == int(before.coins), "autosave não ressuscita snapshot que o chamador desfez")
	manager.local_save = original_storage

func _test_long_offline_history() -> void:
	var ids: Array[String] = []
	var operations: Array[Dictionary] = []
	for index: int in range(620):
		var transaction_id := "offline-%d" % index
		ids.append(transaction_id)
		operations.append({"transaction_id":transaction_id, "operation":"ADD_COINS", "amount":1, "status":"PENDING"})
	var profile := _profile(620, 1120)
	profile.metadata.applied_transaction_ids = PlayerProfile.retain_transaction_ids(ids, ids)
	var normalized := PlayerProfile.normalize(profile, "SAFETY-INSTALL", "WINDOWS", profile.game_state)
	_expect(Array(normalized.metadata.applied_transaction_ids).size() == 620, "mais de512 operações offline mantêm IDs de deduplicação ao carregar")
	var storage := LocalProfileSaveService.new("user://offline-history-%d" % Time.get_ticks_usec())
	storage.save_profile(normalized)
	_expect(AtomicSaveFile.write(storage.pending_operations_path, {"operations":operations}), "fila extensa offline persistida")
	var queue := ProfileTransactionQueue.new(storage)
	var replay := queue.replay_pending(storage.load_profile())
	_expect(Array(replay.replayed).is_empty() and int(replay.profile.economy.coins) == 1120, "reiniciar após620 operações não duplica saldo")

func _test_change_during_upload() -> void:
	var profile := _profile(153)
	var h := _harness(profile)
	h.cloud.hold_upload = true
	var output := {}
	var run_sync := func() -> void: output["result"] = await h.sync.sync_profile(profile)
	run_sync.call_deferred()
	await process_frame
	_expect(h.cloud.upload_started, "upload153 começou")
	var newer := _profile(154, 700)
	newer.metadata.applied_transaction_ids = ["new-op"]
	h.queue.enqueue("ADD_COINS", "", 200, "TEST", "P", "D", {}, "new-op")
	h.storage.save_profile(newer)
	var concurrent: Dictionary = await h.sync.force_upload(newer, "RESOLVED_LOCAL")
	_expect(String(concurrent.status) == "BUSY", "resolver conflito não inicia operação paralela")
	h.cloud.continue_upload.emit()
	await process_frame
	var result: Dictionary = output.result
	_expect(int(result.profile.metadata.revision) == 154 and bool(result.cloud_dirty), "upload153 mantém154 pendente")
	_expect(int(h.storage.load_profile().metadata.revision) == 154, "upload antigo não grava snapshot sobre disco")
	_expect(h.queue.contains("new-op"), "operação produzida durante upload não é confirmada")
	_expect(int(h.storage.load_metadata().last_synced_revision) == 153, "somente revision enviada é confirmada")
	h.cloud.hold_upload = false
	h.cloud.fail_upload = true
	var failed: Dictionary = await h.sync.sync_profile(newer)
	_expect(String(failed.status) == "ERROR" and h.queue.contains("new-op"), "queda durante upload preserva pendência")
	h.cloud.fail_upload = false
	var recovered: Dictionary = await h.sync.sync_profile(newer)
	_expect(String(recovered.status).begins_with("UPLOADED") and not h.queue.contains("new-op"), "internet volta e upload154 confirma operação")
	_dispose(h)

func _test_change_during_download() -> void:
	var profile := _profile(153)
	var h := _harness(profile, _profile(160, 900))
	h.cloud.hold_download = true
	var output := {}
	var run_sync := func() -> void: output["result"] = await h.sync.sync_profile(profile)
	run_sync.call_deferred()
	await process_frame
	h.storage.save_profile(_profile(154, 700))
	h.cloud.continue_download.emit()
	await process_frame
	_expect(String(output.result.status) == "SYNC_CONFLICT", "download tardio reavalia progresso atual")
	_expect(int(h.storage.load_profile().metadata.revision) == 154, "download160 não apaga mudança154")
	_dispose(h)

func _test_real_gameplay_during_upload() -> void:
	var manager := root.get_node("PlayerProfileManager")
	var save := root.get_node("SaveService")
	var cloud := ControlledCloud.new()
	root.add_child(cloud)
	cloud.hold_upload = true
	manager.sync_manager.configure(manager.local_save, cloud, manager.transaction_queue)
	var output := {}
	var run_sync := func() -> void: output["result"] = await manager.synchronize_now()
	run_sync.call_deferred()
	await process_frame
	var coins_before := int(save.data.coins)
	_expect(save.grant_coins(31, "TEST", "gameplay-during-upload"), "gameplay real grava enquanto EOS espera")
	var latest_revision := int(manager.current_profile.metadata.revision)
	cloud.continue_upload.emit()
	await process_frame
	_expect(int(save.data.coins) == coins_before + 31, "callback não reverte carteira em memória")
	_expect(int(manager.current_profile.metadata.revision) == latest_revision and manager.cloud_dirty, "manager preserva revisão e dirty")
	_expect(int(manager.local_save.load_profile().metadata.revision) == latest_revision, "perfil no disco preservado")
	manager.sync_manager.configure(manager.local_save, manager.cloud_save, manager.transaction_queue)
	cloud.free()
	var auth: Node = load("res://addons/epic-online-services-godot/heos/hauth.gd").new()
	root.add_child(auth)
	auth.prepare_shutdown()
	_expect(not bool(await auth._connect_account_async()), "expiração tardia não usa interface Auth liberada")
	auth.free()

func _test_account_commit_failures() -> void:
	var profile := _profile(153)
	var h := _harness(profile, _profile(160, 900))
	var storage := FailingStorage.new(h.storage.base_dir)
	h.queue.enqueue("ADD_COINS", "", 25, "TEST", "GUEST", "D", {}, "guest-before-commit")
	h.sync.configure(storage, h.cloud, h.queue)
	storage.reject_profile = true
	var failed: Dictionary = await h.sync.sync_profile(profile, true)
	_expect(String(failed.status) == "ERROR" and h.queue.contains("guest-before-commit"), "falha ao adotar conta não remove operações convidadas")
	_expect(int(storage.load_profile().metadata.revision) == 153, "falha de commit da conta mantém perfil anterior")
	storage.reject_profile = false
	var queue := FailingQueue.new(storage)
	queue.reject_confirmation = true
	h.sync.configure(storage, h.cloud, queue)
	var committed: Dictionary = await h.sync.sync_profile(profile, true)
	_expect(String(committed.status) == "ERROR" and bool(committed.get("local_committed", false)), "erro após commit informa o perfil ativo ao manager")
	var reopened := storage.load_profile()
	var recovered_queue := ProfileTransactionQueue.new(storage)
	var replay := recovered_queue.replay_pending(reopened)
	_expect(int(replay.profile.economy.coins) == 900 and Array(replay.replayed).is_empty(), "crash entre perfil e fila não mistura recompensas convidadas na conta")
	_expect(not ProfileSettingsPolicy.upload(reopened, h.cloud.stored).metadata.has("isolated_transaction_ids"), "journal de isolamento permanece somente nesta instalação")
	queue.reject_confirmation = false
	h.cloud.fail_upload = true
	var forced: Dictionary = await h.sync.force_upload(reopened, "RESOLVED_LOCAL")
	_expect(String(forced.status) == "ERROR" and bool(forced.get("local_committed", false)), "falha de upload mantém revision explicitamente escolhida e já gravada")
	_dispose(h)

func _test_waiter_lifecycle() -> void:
	var waiter := EOSSaveRequestWaiter.new()
	waiter.request_id = "new-operation"
	waiter.pending_result_codes = [19]
	waiter.receive({"client_data":"new-operation", "result_code":19, "pending":true})
	await process_frame
	_expect(not waiter.completed, "resultado EOS ainda pendente não confirma sincronização")
	waiter.receive({"client_data":"old-operation", "result_code":0})
	await process_frame
	_expect(not waiter.completed, "callback antigo não conclui operação nova")
	waiter.timeout()
	_expect(waiter.completed, "timeout termina espera sem congelar thread")
	waiter.receive({"client_data":"new-operation", "result_code":0})
	await process_frame
	_expect(waiter.completed, "callback tardio após timeout não reaplica resultado")
	var cloud: Node = load("res://systems/player_profile/eos_cloud_save_service.gd").new()
	root.add_child(cloud)
	var corrupted: Dictionary = cloud.decode_profile_payload("{broken".to_utf8_buffer())
	_expect(not bool(corrupted.ok) and not bool(corrupted.retryable), "JSON cloud corrompido preserva local sem retry")
	var valid_payload := AtomicSaveFile.sealed(_profile(153))
	_expect(bool(cloud.decode_profile_payload(JSON.stringify(valid_payload).to_utf8_buffer()).ok), "cloud com integridade válida aceito")
	valid_payload.game_state.coins = 999
	_expect(not bool(cloud.decode_profile_payload(JSON.stringify(valid_payload).to_utf8_buffer()).ok), "cloud adulterado com JSON válido rejeitado")
	var source := ControlledCloud.new()
	root.add_child(source)
	var output := {}
	var wait_native := func() -> void: output["response"] = await cloud._await_matching(source.native_complete, "current")
	wait_native.call_deferred()
	await process_frame
	source.native_complete.emit({"client_data":"old", "result_code":0})
	await process_frame
	_expect(not output.has("response"), "serviço ignora callback antigo em execução real")
	source.native_complete.emit({"client_data":"current", "result_code":0})
	await process_frame
	await process_frame
	_expect(output.has("response") and int(output.response.result_code) == 0, "callback atual conclui fora da pilha EOS")
	cloud._guard_transfer("pending", RefCounted.new(), RefCounted.new())
	cloud._release()
	_expect(bool(cloud.get("_busy")), "timeout não abre gate enquanto EOS ainda opera")
	cloud._on_transfer_complete({"client_data":"pending"})
	await process_frame
	_expect(not bool(cloud.get("_busy")), "callback final libera gate")
	output.clear()
	wait_native.call_deferred()
	await process_frame
	cloud.stop()
	await process_frame
	_expect(output.has("response") and String(output.response.error) == "service_stopping", "shutdown libera a espera sem Node inválido")
	source.free()
	cloud._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_expect(not cloud.is_available(), "background impede novas transferências")
	cloud._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	cloud.stop()
	_expect(not cloud.is_available(), "shutdown invalida operações futuras")
	cloud.free()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
