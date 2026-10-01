extends SceneTree

var _failures: Array[String] = []

class FakeStartupCloudSave extends Node:
	var stored_profile: Dictionary = {}

	func is_available() -> bool:
		return true

	func download_profile() -> Dictionary:
		return {"ok":true, "exists":true, "profile":stored_profile.duplicate(true)}

	func upload_profile(profile: Dictionary) -> Dictionary:
		stored_profile = profile.duplicate(true)
		return {"ok":true}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene_error := change_scene_to_file("res://ui/main.tscn")
	_expect(scene_error == OK, "a cena principal deve abrir")
	for _frame_index: int in range(8):
		await process_frame
	# Cross the real splash delay so startup services and the first navigation
	# complete exactly as they do after launching the closed application.
	await create_timer(1.25).timeout
	await process_frame
	var root_scene := current_scene
	_expect(root_scene != null, "a cena principal deve estar ativa")
	var save_service := root.get_node_or_null("SaveService")
	var profile_manager := root.get_node_or_null("PlayerProfileManager")
	var eos_manager := root.get_node_or_null("EOSManager")
	_expect(save_service != null, "SaveService deve estar ativo")
	_expect(profile_manager != null, "PlayerProfileManager deve estar ativo")
	_expect(eos_manager != null, "EOSManager deve estar ativo")
	if save_service == null or profile_manager == null or eos_manager == null:
		quit(1)
		return
	var save_data: Dictionary = save_service.get("data")
	var profile: Dictionary = profile_manager.get("current_profile")
	var initial_coins := int(save_data.get("coins", 0))
	_expect(bool(save_service.call("save_now")), "normalização inicial do save deve persistir com sucesso")
	profile = profile_manager.get("current_profile")
	var initial_revision := int(Dictionary(profile.metadata).get("revision", 0))
	_expect(bool(save_service.call("save_now")), "save idêntico deve continuar persistindo com sucesso")
	profile = profile_manager.get("current_profile")
	_expect(int(Dictionary(profile.metadata).get("revision", 0)) == initial_revision, "save idêntico não pode fabricar uma nova revisão de nuvem")
	var transaction_id := "profile-flow-%d" % Time.get_ticks_usec()
	var granted: bool = bool(save_service.call("grant_coins", 17, "match", transaction_id))
	_expect(granted, "recompensa deve ser salva pelo fluxo real")
	save_data = save_service.get("data")
	profile = profile_manager.get("current_profile")
	var queue: ProfileTransactionQueue = profile_manager.get("transaction_queue")
	var local_save: LocalProfileSaveService = profile_manager.get("local_save")
	_expect(int(save_data.get("coins", 0)) == initial_coins + 17, "saldo local deve mudar")
	_expect(int(Dictionary(profile.metadata).get("revision", 0)) > initial_revision, "revisão do perfil deve avançar")
	_expect(queue.contains(transaction_id), "operação offline deve permanecer pendente")
	_expect(FileAccess.file_exists(local_save.profile_path), "perfil central deve existir")
	_expect(FileAccess.file_exists(local_save.pending_operations_path), "fila persistida deve existir")
	_expect(not bool(save_service.call("grant_coins", 17, "match", transaction_id)), "recompensa duplicada deve ser rejeitada")
	var recent_event_id := "recent-match-%d" % Time.get_ticks_usec()
	_expect(bool(save_service.call("record_recent_match", true, 6, {
		"event_id":recent_event_id,
		"mode_id":"quick_match",
		"mode_label":"Partida rápida",
		"opponent":"Rival de Teste",
	}, true)), "partida recente deve ser persistida")
	var recent_matches: Array = save_service.call("recent_matches")
	_expect(recent_matches.size() == 1, "histórico deve conter a partida concluída")
	_expect(String(Dictionary(recent_matches[0]).get("result", "")) == "WIN", "histórico deve preservar vitória/derrota")
	_expect(String(Dictionary(recent_matches[0]).get("opponent", "")) == "Rival de Teste", "histórico deve preservar o adversário real")
	var pending_ids: Array[String] = []
	for pending_operation: Dictionary in queue.pending():
		pending_ids.append(String(pending_operation.get("transaction_id", "")))
	_expect(queue.confirm(pending_ids), "operações locais do cenário de abertura devem ser confirmadas")
	var local_profile: Dictionary = profile_manager.call("snapshot")
	local_profile.metadata.applied_transaction_ids = ["common-history"]
	local_profile.metadata.revision = maxi(2, int(local_profile.metadata.get("revision", 0)))
	profile_manager.set("current_profile", local_profile)
	_expect(local_save.save_profile(local_profile), "perfil local do cenário de abertura deve ser salvo")
	var startup_metadata := local_save.load_metadata()
	startup_metadata.last_synced_revision = int(local_profile.metadata.revision) - 1
	startup_metadata.last_cloud_revision = int(local_profile.metadata.revision) - 1
	startup_metadata.last_common_revision = int(local_profile.metadata.revision) - 1
	_expect(local_save.save_metadata(startup_metadata), "metadados do cenário de abertura devem ser salvos")
	var cloud_profile := local_profile.duplicate(true)
	cloud_profile.metadata.revision = int(local_profile.metadata.revision) + 5
	cloud_profile.metadata.applied_transaction_ids = ["common-history", "remote-match"]
	cloud_profile.economy.coins = int(local_profile.economy.coins) + 321
	cloud_profile.game_state.coins = int(local_profile.game_state.coins) + 321
	var startup_cloud := FakeStartupCloudSave.new()
	startup_cloud.stored_profile = cloud_profile
	root.add_child(startup_cloud)
	var sync_manager: ProfileSyncManager = profile_manager.get("sync_manager")
	sync_manager.configure(local_save, startup_cloud, queue)
	var startup_sync: Dictionary = await profile_manager.call("synchronize_now")
	_expect(String(startup_sync.get("status", "")) == "DOWNLOADED_NEWER", "abertura autenticada deve reconhecer o save remoto descendente")
	_expect(int(save_service.get("data").get("coins", 0)) == int(cloud_profile.economy.coins), "save baixado na abertura deve ser aplicado imediatamente ao jogo em memória")
	var auth_metadata := local_save.load_metadata()
	auth_metadata["auth_choice_completed"] = true
	auth_metadata["auth_mode"] = "GOOGLE"
	_expect(local_save.save_metadata(auth_metadata), "escolha Google deve ser persistida no armazenamento local")
	_expect(profile_manager.call("can_reuse_persisted_google_identity", "puid-estavel", "puid-estavel"), "mesmo PUID deve restaurar login Google sem UI")
	_expect(not profile_manager.call("can_reuse_persisted_google_identity", "puid-estavel", "puid-diferente"), "PUID convidado antigo deve iniciar a reparacao silenciosa da conta Google")
	_expect(bool(eos_manager.call("should_transfer_device_id_account", "puid-convidado", "puid-google")), "primeiro login Google deve transferir o Device ID para a conta")
	_expect(not bool(eos_manager.call("should_transfer_device_id_account", "puid-google", "puid-google")), "login ja transferido nao deve repetir a operacao destrutiva")
	_expect(bool(eos_manager.call("google_identity_matches_expected", "puid-google", "puid-google")), "reparo silencioso deve aceitar a conta Google salva")
	_expect(not bool(eos_manager.call("google_identity_matches_expected", "puid-google", "puid-outra-conta")), "reparo silencioso deve recusar outra conta Google")
	var google_provider := profile_manager.get("google_identity_provider") as Node
	_expect(google_provider != null and not bool(google_provider.get("_request_active")), "PUID ja transferido nao deve abrir Credential Manager novamente")
	root_scene.call("show_first_run_auth", true)
	await process_frame
	var first_run_screen := root_scene.find_child("FirstRunAuthScreen", true, false) as Control
	var guest_button := root_scene.find_child("FirstRunGuestButton", true, false) as Button
	var connect_button := root_scene.find_child("FirstRunConnectEpicButton", true, false) as Button
	var google_button := root_scene.find_child("FirstRunConnectGoogleButton", true, false) as Button
	_expect(first_run_screen != null, "primeiro acesso deve abrir a escolha de identidade")
	_expect(guest_button != null and guest_button.custom_minimum_size.y >= 48.0, "entrada de convidado deve ter alvo de toque mobile")
	_expect(connect_button != null and connect_button.custom_minimum_size.y >= 48.0, "conexão Epic deve ter alvo de toque mobile")
	_expect(google_button != null and google_button.custom_minimum_size.y >= 48.0, "conexão Google deve ter alvo de toque mobile")
	_expect(google_button == null or google_button.disabled, "Google deve permanecer indisponível fora do Android")
	if DisplayServer.get_name() != "headless":
		await create_timer(0.5).timeout
		var auth_image := root_scene.get_viewport().get_texture().get_image()
		_expect(auth_image != null and auth_image.save_png("res://.tooling/account-save-first-run.png") == OK, "tela real de autenticação deve permitir inspeção visual")
	if guest_button != null:
		guest_button.pressed.emit()
		await process_frame
	_expect(profile_manager.call("auth_mode") == "GUEST", "escolha convidada deve ser persistida")
	_expect(root_scene.get("screen") == &"menu", "convidado deve seguir ao menu principal")
	root_scene.call("show_progression")
	await process_frame
	var recent_result := root_scene.find_child("RecentMatchResult0", true, false) as Label
	_expect(recent_result != null and recent_result.text.contains("VITÓRIA") and recent_result.text.contains("PARTIDA RÁPIDA"), "perfil deve renderizar o resultado da partida em vez do histórico de XP")
	var epic_button := root_scene.find_child("ConnectEpicAccountButton", true, false) as Button
	var epic_status := root_scene.find_child("EpicIdentityStatus", true, false) as Label
	_expect(epic_button != null, "perfil offline deve oferecer conexão explícita da conta Epic")
	_expect(epic_status != null and epic_status.text.contains("SAVE LOCAL"), "perfil deve comunicar fallback offline")
	for _frame_index: int in range(3):
		await process_frame
	if _failures.is_empty():
		print("PLAYER_PROFILE_FLOW_TESTS_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
