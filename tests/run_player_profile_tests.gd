extends SceneTree

var _failures: Array[String] = []

class FakeCloudSaveService extends Node:
	var stored_profile: Dictionary = {}
	var upload_count := 0

	func is_available() -> bool:
		return true

	func download_profile() -> Dictionary:
		if stored_profile.is_empty():
			return {"ok":true, "exists":false}
		return {"ok":true, "exists":true, "profile":stored_profile.duplicate(true)}

	func upload_profile(profile: Dictionary) -> Dictionary:
		upload_count += 1
		stored_profile = profile.duplicate(true)
		return {"ok":true}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var test_dir := "user://profile-unit-%d" % Time.get_ticks_usec()
	var local_save := LocalProfileSaveService.new(test_dir)
	var installation_id := "WINDOWS-11111111-2222-4333-8444-555555555555"
	var game_state := {
		"version":16,
		"coins":250,
		"xp":40,
		"progression":{"level":2, "current_xp":10, "total_xp":40, "win_streak":1},
		"player_profile":{"name":"Teste", "avatar":3},
		"wins":2,
		"losses":1,
		"balls_pocketed":18,
		"unlocked_cues":["aurora"],
		"selected_cue":"aurora",
		"cosmetics":{"owned":[]},
		"events":{"progress":{}},
		"settings":{},
	}
	var profile := PlayerProfile.create_default(installation_id, "WINDOWS", game_state)
	_expect(bool(PlayerProfile.validate(profile).ok), "perfil padrão deve ser válido")
	var json_game_state: Variant = JSON.parse_string(JSON.stringify(game_state))
	_expect(PlayerProfile.semantically_equal(game_state, json_game_state), "round-trip JSON não deve transformar inteiros em uma alteração real")
	var changed_fraction := Dictionary(json_game_state).duplicate(true)
	changed_fraction.settings["sensitivity"] = 0.75
	_expect(not PlayerProfile.semantically_equal(game_state, changed_fraction), "valores fracionários reais devem continuar sendo detectados")
	var later_mission_clock := game_state.duplicate(true)
	later_mission_clock.missions = {"last_time":123456}
	var earlier_mission_clock := later_mission_clock.duplicate(true)
	earlier_mission_clock.missions.last_time = 123000
	_expect(PlayerProfile.game_states_equal(later_mission_clock, earlier_mission_clock), "relógio interno das missões não deve criar revisão de nuvem")
	earlier_mission_clock.missions["daily"] = {"progress":{"win":1}}
	_expect(not PlayerProfile.game_states_equal(later_mission_clock, earlier_mission_clock), "progresso real de missão deve continuar criando revisão")
	_expect(String(profile.identity.display_name) == "Teste", "nome legado deve migrar")
	_expect(String(profile.identity.login_provider) == "GUEST", "perfil legado deve assumir provedor convidado")
	_expect(int(profile.statistics.matches_played) == 3, "estatísticas devem migrar")
	_expect(int(profile.economy.coins) == 250, "economia deve migrar")
	_expect(local_save.save_profile(profile), "primeiro save atômico deve funcionar")

	var second_profile := PlayerProfile.refresh_from_game_state(profile, game_state, true)
	second_profile.economy.coins = 300
	second_profile.game_state.coins = 300
	_expect(local_save.save_profile(second_profile), "segundo save deve criar backup")
	_expect(FileAccess.file_exists(local_save.backup_path), "backup deve existir")
	var corrupt_file := FileAccess.open(local_save.profile_path, FileAccess.WRITE)
	if corrupt_file != null:
		corrupt_file.store_string("{corrompido")
		corrupt_file.close()
	var restored := local_save.load_profile()
	_expect(not restored.is_empty(), "backup válido deve ser restaurado")
	_expect(int(restored.metadata.revision) == int(profile.metadata.revision), "restore deve usar última cópia válida")

	var queue := ProfileTransactionQueue.new(local_save)
	var transaction := queue.enqueue("MATCH_REWARD", "", 75, "MATCH", "player", installation_id, {"matches":1}, "fixed-id")
	_expect(not transaction.is_empty(), "transação válida deve entrar na fila")
	_expect(queue.enqueue("MATCH_REWARD", "", 75, "MATCH", "player", installation_id, {}, "fixed-id").is_empty(), "transaction_id duplicado deve ser rejeitado")
	var reloaded_queue := ProfileTransactionQueue.new(local_save)
	_expect(reloaded_queue.pending().size() == 1, "fila deve sobreviver a recarga")
	var replay_result := reloaded_queue.replay_pending(profile)
	_expect(Array(replay_result.replayed).has("fixed-id"), "operação confirmada localmente deve poder ser refeita após interrupção")
	_expect(int(Dictionary(replay_result.profile.economy).get("coins", 0)) == 325, "replay de recompensa deve recompor economia sem usar relógio")
	var google_profile := PlayerProfile.bind_eos_identity(profile, "PUID-GOOGLE", "Jogador Google", "GOOGLE")
	_expect(String(google_profile.identity.eos_product_user_id) == "PUID-GOOGLE", "Google deve reutilizar a identidade EOS")
	_expect(String(google_profile.identity.login_provider) == "GOOGLE", "perfil deve registrar o provedor Google")
	_test_cloud_transfer_lifetime_guard()
	_test_android_google_credentials_export()
	_test_native_android_identity_and_cloud_guards()
	_test_recent_match_history()
	_test_conflict_history_is_bounded()
	var repeated_replay := reloaded_queue.replay_pending(replay_result.profile)
	_expect(Array(repeated_replay.replayed).is_empty(), "transação aplicada não pode ser executada duas vezes")
	_expect(reloaded_queue.confirm(["fixed-id"]), "confirmação deve persistir")
	_expect(reloaded_queue.pending().is_empty(), "operação só deve sair após confirmação")

	var local_profile := profile.duplicate(true)
	var cloud_profile := profile.duplicate(true)
	local_profile.identity.eos_product_user_id = "PUID"
	cloud_profile.identity.eos_product_user_id = "PUID"
	local_profile.settings.graphics.quality = "LOW"
	local_profile.inventory.cues["cue_gold_01"] = {"quantity":1, "state":"owned"}
	var resolver := ProfileConflictResolver.new()
	var safe_merge := resolver.resolve(local_profile, cloud_profile, 4)
	_expect(String(safe_merge.status) == "MERGED", "configuração e desbloqueio devem permitir merge seguro")
	_expect(Dictionary(safe_merge.profile.inventory.cues).has("cue_gold_01"), "união de cosméticos deve preservar IDs")
	cloud_profile.economy.coins = 999
	var unsafe_merge := resolver.resolve(local_profile, cloud_profile, 4)
	_expect(String(unsafe_merge.status) == "SYNC_CONFLICT", "economia divergente não pode usar merge ingênuo")
	_expect(int(unsafe_merge.last_common_revision) == 4, "conflito deve manter revisão comum")
	await _test_existing_account_save_replaces_guest_snapshot()
	await _test_same_account_relogin_preserves_newer_local()
	await _test_lower_cloud_transaction_history_requires_resolution()
	await _test_android_pending_purchase_history_wins()
	await _test_cloud_numeric_types_do_not_create_conflict()

	if _failures.is_empty():
		print("PLAYER_PROFILE_TESTS_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)

func _test_cloud_transfer_lifetime_guard() -> void:
	# Load after autoload initialization. EOSG's generated API reads its runtime
	# singleton while the script is parsed, which is unavailable during the
	# command-line SceneTree script's initial compile phase.
	var cloud_service_script := load("res://systems/player_profile/eos_cloud_save_service.gd") as Script
	var cloud_service := cloud_service_script.new() as Node
	var options: RefCounted = RefCounted.new()
	var transfer_request: RefCounted = RefCounted.new()
	var options_reference: WeakRef = weakref(options)
	var request_reference: WeakRef = weakref(transfer_request)
	cloud_service.call("_guard_transfer", "lifetime-test", options, transfer_request)
	options = null
	transfer_request = null
	_expect(options_reference.get_ref() != null, "opções EOS devem permanecer vivas durante a transferência")
	_expect(request_reference.get_ref() != null, "handle EOS deve permanecer vivo durante a transferência")
	cloud_service.call("_retire_transfer", "lifetime-test")
	_expect(options_reference.get_ref() == null, "opções EOS devem ser liberadas após o callback final")
	_expect(request_reference.get_ref() == null, "handle EOS deve ser liberado após o callback final")
	cloud_service.free()

func _test_android_google_credentials_export() -> void:
	var export_configuration := ConfigFile.new()
	_expect(export_configuration.load("res://export_presets.cfg") == OK, "preset Android deve ser legível")
	var include_filter := String(export_configuration.get_value("preset.0", "include_filter", ""))
	_expect(include_filter.contains("google_credentials.local.cfg"), "APK deve incluir a configuração local do OAuth Web Client ID")

func _test_native_android_identity_and_cloud_guards() -> void:
	var java_source := FileAccess.get_file_as_string("res://native/google_identity_android/plugin/src/main/java/com/aletecnoapps/midnightrunout/googleidentity/GoogleIdentityPlugin.java")
	var restore_source := java_source.get_slice("public void restoreSignIn", 1).get_slice("@Override", 0)
	_expect(restore_source.contains("INTERACTION_REQUIRED") and not restore_source.contains("requestCredential("), "restauração não pode chamar uma API capaz de exibir seletor de contas")
	var eosg_patch := FileAccess.get_file_as_string("res://native/eosg_android_player_data_storage_lifetime.patch")
	_expect(eosg_patch.contains("PlayerDataStorageCallbackContext"), "patch Android do EOS deve usar contexto nativo independente")
	_expect(not eosg_patch.contains("\n+    p_options->reference()"), "transferência EOS não pode reter ponteiro cru para RefCounted do Godot")

func _test_recent_match_history() -> void:
	var history: Array[Dictionary] = []
	for index in range(RecentMatchHistory.LIMIT + 3):
		history = RecentMatchHistory.append(history, {
			"event_id":"match-%d" % index,
			"timestamp":1000 + index,
			"result":"WIN" if index % 2 == 0 else "LOSS",
			"mode_id":"quick_match",
			"mode_label":"Partida rápida",
			"opponent":"Rival %d" % index,
		})
	_expect(history.size() == RecentMatchHistory.LIMIT, "histórico de partidas deve permanecer limitado")
	_expect(String(history[0].event_id) == "match-22", "partida mais recente deve aparecer primeiro")
	var replaced := RecentMatchHistory.append(history, {
		"event_id":"match-22", "timestamp":2000, "result":"DRAW", "mode_label":"Online",
	})
	_expect(replaced.size() == RecentMatchHistory.LIMIT, "evento repetido não pode duplicar partida")
	_expect(String(replaced[0].result) == "DRAW", "evento repetido deve atualizar o resultado existente")

func _test_conflict_history_is_bounded() -> void:
	var test_dir := "user://profile-conflict-limit-%d" % Time.get_ticks_usec()
	var local_save := LocalProfileSaveService.new(test_dir)
	var profile := PlayerProfile.create_default("WINDOWS-CONFLICT", "WINDOWS", {"coins":500})
	for index: int in range(LocalProfileSaveService.CONFLICT_FILE_LIMIT + 5):
		var path_value := local_save.write_conflict_copy(profile, "local", "%010d-%03d" % [index, index])
		_expect(not path_value.is_empty(), "cópia de conflito válida deve ser gravada")
	var conflict_dir := ProjectSettings.globalize_path(test_dir.path_join("conflicts"))
	var conflict_files := DirAccess.get_files_at(conflict_dir)
	_expect(conflict_files.size() == LocalProfileSaveService.CONFLICT_FILE_LIMIT, "histórico de conflitos deve permanecer limitado")

func _test_existing_account_save_replaces_guest_snapshot() -> void:
	var test_dir := "user://profile-account-restore-%d" % Time.get_ticks_usec()
	var local_save := LocalProfileSaveService.new(test_dir)
	var installation_id := "ANDROID-LOCAL-INSTALLATION"
	var local_game_state := {
		"version":16, "coins":650, "wins":0, "losses":0, "balls_pocketed":0,
		"progression":{"level":1, "current_xp":0, "total_xp":0},
		"player_profile":{"name":"Convidado", "avatar":0},
		"unlocked_cues":["aurora"], "selected_cue":"aurora", "cosmetics":{"owned":[]},
		"events":{"progress":{}}, "settings":{},
	}
	var cloud_game_state := local_game_state.duplicate(true)
	cloud_game_state.coins = 4200
	cloud_game_state.wins = 19
	cloud_game_state.progression = {"level":8, "current_xp":35, "total_xp":1835}
	cloud_game_state.player_profile = {"name":"Conta Recuperada", "avatar":7}
	var local_profile := PlayerProfile.create_default(installation_id, "ANDROID", local_game_state)
	local_profile = PlayerProfile.bind_eos_identity(local_profile, "PUID-ACCOUNT", "Convidado", "GOOGLE")
	local_profile.metadata.revision = 8
	var cloud_profile := PlayerProfile.create_default("WINDOWS-OLD-INSTALLATION", "WINDOWS", cloud_game_state)
	cloud_profile = PlayerProfile.bind_eos_identity(cloud_profile, "PUID-ACCOUNT", "Conta Recuperada", "EPIC")
	cloud_profile.metadata.revision = 4
	_expect(local_save.save_profile(local_profile), "perfil convidado do cenário de recuperação deve ser salvo")
	var sync_metadata := local_save.load_metadata()
	sync_metadata.installation_id = installation_id
	sync_metadata.last_synced_revision = 8
	sync_metadata.last_cloud_revision = 8
	sync_metadata.last_common_revision = 8
	_expect(local_save.save_metadata(sync_metadata), "histórico de sincronização convidado deve ser preparado")
	var queue := ProfileTransactionQueue.new(local_save)
	_expect(not queue.enqueue("ADD_COINS", "", 25, "MATCH", "PUID-GUEST", installation_id, {}, "guest-pending").is_empty(), "operação convidada pendente deve ser preparada")
	var fake_cloud := FakeCloudSaveService.new()
	fake_cloud.stored_profile = cloud_profile
	var sync_manager := ProfileSyncManager.new()
	sync_manager.configure(local_save, fake_cloud, queue)
	var result: Dictionary = await sync_manager.sync_profile(local_profile, true)
	var restored_profile: Dictionary = result.get("profile", {}) if result.get("profile") is Dictionary else {}
	_expect(String(result.get("status", "")) == "DOWNLOADED_ACCOUNT", "login deve priorizar o save já existente da conta")
	_expect(int(Dictionary(restored_profile.get("economy", {})).get("coins", 0)) == 4200, "saldo da conta deve ser recuperado mesmo com revisão convidada maior")
	_expect(int(Dictionary(restored_profile.get("statistics", {})).get("matches_won", 0)) == 19, "progresso competitivo da conta deve ser recuperado")
	_expect(String(Dictionary(restored_profile.get("metadata", {})).get("installation_id", "")) == installation_id, "save baixado deve manter a instalação Android atual")
	_expect(String(result.get("local_backup", "")).begins_with(test_dir), "perfil convidado deve ter cópia recuperável antes da troca")
	_expect(queue.pending().is_empty(), "operações do convidado não podem reaparecer na conta restaurada")
	_expect(fake_cloud.upload_count == 0, "login não pode sobrescrever um save de conta existente com o convidado")
	sync_manager.free()
	fake_cloud.free()

	var new_account_dir := "user://profile-new-account-%d" % Time.get_ticks_usec()
	var new_account_save := LocalProfileSaveService.new(new_account_dir)
	_expect(new_account_save.save_profile(local_profile), "perfil convidado deve ser salvo antes de conectar uma conta nova")
	var new_account_queue := ProfileTransactionQueue.new(new_account_save)
	var empty_cloud := FakeCloudSaveService.new()
	var new_account_sync := ProfileSyncManager.new()
	new_account_sync.configure(new_account_save, empty_cloud, new_account_queue)
	var initial_upload: Dictionary = await new_account_sync.sync_profile(local_profile, true)
	_expect(String(initial_upload.get("status", "")) == "UPLOADED_ACCOUNT_INITIAL", "conta sem save remoto deve manter e enviar o progresso convidado")
	_expect(int(Dictionary(empty_cloud.stored_profile.get("economy", {})).get("coins", 0)) == 650, "conta nova não pode zerar o saldo convidado")
	new_account_sync.free()
	empty_cloud.free()

func _test_same_account_relogin_preserves_newer_local() -> void:
	var test_dir := "user://profile-same-account-%d" % Time.get_ticks_usec()
	var local_save := LocalProfileSaveService.new(test_dir)
	var local_profile := PlayerProfile.create_default("ANDROID-CURRENT", "ANDROID", {"coins":587451})
	local_profile = PlayerProfile.bind_eos_identity(local_profile, "PUID-SAME", "Jogador", "EPIC")
	local_profile.metadata.revision = 97
	local_profile.metadata.applied_transaction_ids = ["common", "android-spend"]
	var cloud_profile := local_profile.duplicate(true)
	cloud_profile.economy.coins = 587441
	cloud_profile.game_state.coins = 587441
	cloud_profile.metadata.revision = 70
	cloud_profile.metadata.applied_transaction_ids = ["common"]
	_expect(local_save.save_profile(local_profile), "perfil Android mais novo deve ser salvo")
	var metadata := local_save.load_metadata()
	metadata.last_synced_revision = 90
	metadata.last_cloud_revision = 90
	metadata.last_common_revision = 90
	_expect(local_save.save_metadata(metadata), "histórico da conta deve ser preparado")
	var queue := ProfileTransactionQueue.new(local_save)
	var fake_cloud := FakeCloudSaveService.new()
	fake_cloud.stored_profile = cloud_profile
	var sync_manager := ProfileSyncManager.new()
	sync_manager.configure(local_save, fake_cloud, queue)
	var result: Dictionary = await sync_manager.sync_profile(local_profile, false)
	_expect(String(result.get("status", "")) == "UPLOADED_NEWER", "relogin na mesma conta deve enviar o descendente transacional local")
	_expect(int(fake_cloud.stored_profile.economy.coins) == 587451, "relogin não pode restaurar o saldo remoto antigo")
	_expect(fake_cloud.upload_count == 1, "saldo Android mais novo deve ser enviado uma vez")
	sync_manager.free()
	fake_cloud.free()

func _test_android_pending_purchase_history_wins() -> void:
	var test_dir := "user://profile-android-purchase-%d" % Time.get_ticks_usec()
	var local_save := LocalProfileSaveService.new(test_dir)
	var cloud_profile := PlayerProfile.create_default("WINDOWS-CURRENT", "WINDOWS", {"coins":587451, "powerups":{"ball_in_hand":0}})
	cloud_profile = PlayerProfile.bind_eos_identity(cloud_profile, "PUID-SAME", "Jogador", "EPIC")
	cloud_profile.metadata.revision = 107
	cloud_profile.metadata.applied_transaction_ids = ["common"]
	var local_profile := cloud_profile.duplicate(true)
	local_profile.economy.coins = 567451
	local_profile.game_state.coins = 567451
	local_profile.game_state.powerups = {"ball_in_hand":4}
	local_profile.metadata.revision = 118
	local_profile.metadata.platform = "ANDROID"
	local_profile.metadata.applied_transaction_ids = ["common", "spend-1", "item-1", "spend-2", "item-2", "spend-3", "item-3", "spend-4", "item-4"]
	_expect(local_save.save_profile(local_profile), "perfil Android com compras pendentes deve ser salvo")
	var metadata := local_save.load_metadata()
	metadata.last_synced_revision = 90
	metadata.last_cloud_revision = 90
	metadata.last_common_revision = 90
	_expect(local_save.save_metadata(metadata), "metadados anteriores às compras devem ser salvos")
	var queue := ProfileTransactionQueue.new(local_save)
	for purchase_index in range(1, 5):
		_expect(not queue.enqueue("REMOVE_COINS", "", 5000, "GAME", "PUID-SAME", "ANDROID", {}, "spend-%d" % purchase_index).is_empty(), "gasto Android deve permanecer pendente")
		_expect(not queue.enqueue("ADD_ITEM", "ball_in_hand", 1, "SHOP", "PUID-SAME", "ANDROID", {}, "item-%d" % purchase_index).is_empty(), "item Android deve permanecer pendente")
	var fake_cloud := FakeCloudSaveService.new()
	fake_cloud.stored_profile = cloud_profile
	var sync_manager := ProfileSyncManager.new()
	sync_manager.configure(local_save, fake_cloud, queue)
	var result: Dictionary = await sync_manager.sync_profile(local_profile, false)
	_expect(String(result.get("status", "")) == "UPLOADED_NEWER", "histórico Android descendente deve vencer uma nuvem divergente")
	_expect(int(fake_cloud.stored_profile.economy.coins) == 567451, "quatro gastos Android de 5.000 devem chegar à nuvem")
	_expect(int(Dictionary(fake_cloud.stored_profile.game_state.powerups).get("ball_in_hand", 0)) == 4, "itens comprados no Android devem chegar à nuvem")
	_expect(queue.pending().is_empty(), "operações Android devem ser confirmadas somente após upload concluído")
	_expect(fake_cloud.upload_count == 1, "descendente Android deve realizar um único upload")
	sync_manager.free()
	fake_cloud.free()

func _test_cloud_numeric_types_do_not_create_conflict() -> void:
	var test_dir := "user://profile-cloud-number-types-%d" % Time.get_ticks_usec()
	var local_save := LocalProfileSaveService.new(test_dir)
	var local_profile := PlayerProfile.create_default("WINDOWS-NUMBERS", "WINDOWS", {"coins":567683})
	local_profile = PlayerProfile.bind_eos_identity(local_profile, "PUID-SAME", "Jogador", "EPIC")
	local_profile.metadata.revision = 123
	local_profile.metadata.applied_transaction_ids = ["common", "android-purchase"]
	_expect(local_save.save_profile(local_profile), "perfil local com inteiros deve ser salvo")
	var metadata := local_save.load_metadata()
	metadata.last_synced_revision = 123
	metadata.last_cloud_revision = 123
	metadata.last_common_revision = 123
	_expect(local_save.save_metadata(metadata), "metadados sincronizados devem ser preparados")
	var cloud_variant: Variant = JSON.parse_string(JSON.stringify(local_profile))
	_expect(cloud_variant is Dictionary, "perfil remoto deve sobreviver ao round-trip JSON")
	var queue := ProfileTransactionQueue.new(local_save)
	var fake_cloud := FakeCloudSaveService.new()
	fake_cloud.stored_profile = Dictionary(cloud_variant).duplicate(true)
	var sync_manager := ProfileSyncManager.new()
	sync_manager.configure(local_save, fake_cloud, queue)
	var result: Dictionary = await sync_manager.sync_profile(local_profile, false)
	_expect(String(result.get("status", "")) == "IN_SYNC", "int e float equivalentes da nuvem não podem criar conflito")
	_expect(fake_cloud.upload_count == 0, "perfil semanticamente idêntico não deve ser reenviado")
	sync_manager.free()
	fake_cloud.free()

func _test_lower_cloud_transaction_history_requires_resolution() -> void:
	var test_dir := "user://profile-cloud-descendant-%d" % Time.get_ticks_usec()
	var local_save := LocalProfileSaveService.new(test_dir)
	var local_profile := PlayerProfile.create_default("WINDOWS-CURRENT", "WINDOWS", {"coins":686641})
	local_profile = PlayerProfile.bind_eos_identity(local_profile, "PUID-SAME", "Jogador", "EPIC")
	local_profile.metadata.revision = 75
	local_profile.metadata.applied_transaction_ids = ["common"]
	var cloud_profile := local_profile.duplicate(true)
	cloud_profile.economy.coins = 587441
	cloud_profile.game_state.coins = 587441
	cloud_profile.metadata.revision = 70
	cloud_profile.metadata.applied_transaction_ids = ["common", "android-spend"]
	_expect(local_save.save_profile(local_profile), "perfil antigo do PC deve ser salvo")
	var metadata := local_save.load_metadata()
	metadata.last_synced_revision = 67
	metadata.last_cloud_revision = 67
	metadata.last_common_revision = 67
	_expect(local_save.save_metadata(metadata), "histórico antigo do PC deve ser preparado")
	var queue := ProfileTransactionQueue.new(local_save)
	var fake_cloud := FakeCloudSaveService.new()
	fake_cloud.stored_profile = cloud_profile
	var sync_manager := ProfileSyncManager.new()
	sync_manager.configure(local_save, fake_cloud, queue)
	var result: Dictionary = await sync_manager.sync_profile(local_profile, false)
	var downloaded_profile: Dictionary = result.get("profile", {}) if result.get("profile") is Dictionary else {}
	_expect(String(result.get("status", "")) == "SYNC_CONFLICT", "revision remota menor com histórico divergente exige decisão explícita")
	_expect(int(Dictionary(downloaded_profile.get("economy", {})).get("coins", 0)) == 686641, "cloud antigo não pode substituir silenciosamente o local mais novo")
	_expect(fake_cloud.upload_count == 0, "PC antigo não pode sobrescrever o save Android mais novo")
	sync_manager.free()
	fake_cloud.free()
