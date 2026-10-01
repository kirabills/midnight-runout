extends SceneTree

var _failures: Array[String] = []

class CountingGoogleProvider extends Node:
	var requests := 0

	func is_available() -> bool:
		return true

	func sign_in(_interactive: bool = true) -> Dictionary:
		requests += 1
		return {"ok":false, "error":"UNEXPECTED_REQUEST"}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_expect(change_scene_to_file("res://ui/main.tscn") == OK, "Cena principal deve abrir")
	await create_timer(1.5).timeout
	var manager := root.get_node("PlayerProfileManager")
	var eos_manager := root.get_node("EOSManager")
	var auth := root.get_node("HAuth")
	var local_save: LocalProfileSaveService = manager.get("local_save")
	var original_provider: Node = manager.get("google_identity_provider")
	var provider := CountingGoogleProvider.new()
	root.add_child(provider)
	manager.set("google_identity_provider", provider)
	var profile: Dictionary = manager.call("snapshot")
	profile = PlayerProfile.bind_eos_identity(profile, "saved-google-puid", "Nome Google", "GOOGLE")
	manager.set("current_profile", profile)
	auth.set("product_user_id", "saved-google-puid")
	eos_manager.set("state", 3)
	_expect(manager.call("_save_auth_choice", "GOOGLE"), "Login deve persistir conta e PUID locais")
	_expect(local_save.load_metadata().get("auth_product_user_id") == "saved-google-puid", "PUID deve pertencer aos metadados de login")

	# A cloud profile or a guest session must not replace the account chosen on
	# this installation, even if a retry fires while the account is unresolved.
	auth.set("product_user_id", "old-guest-puid")
	_expect(not manager.call("_restore_persisted_google_identity"), "Convidado antigo não autentica a conta Google")
	var before: Dictionary = manager.call("snapshot")
	var blocked: Dictionary = await manager.call("synchronize_now")
	_expect(blocked.status == "OFFLINE", "Sincronização com PUID convidado deve ser bloqueada")
	await manager.call("_on_retry_timeout")
	_expect(manager.call("snapshot") == before, "Retry não pode sobrescrever perfil Google com convidado")
	_expect(provider.requests == 0, "Retry não pode consultar Credential Manager")

	# Open the real profile before restoration finishes and verify that its
	# already rendered controls update from the identity event.
	current_scene.call("show_progression")
	await process_frame
	var google_button := current_scene.find_child("ConnectGoogleAccountButton", true, false) as Button
	var status_label := current_scene.find_child("EpicIdentityStatus", true, false) as Label
	_expect(google_button != null and status_label != null, "Perfil deve exibir controles Google reais")
	auth.set("product_user_id", "saved-google-puid")
	_expect(manager.call("_restore_persisted_google_identity"), "Device ID deve restaurar Google sem seletor")
	manager.emit_signal("identity_state_changed")
	_expect(status_label != null and status_label.text.contains("CONTA GOOGLE"), "Perfil aberto deve acompanhar restauração")
	_expect(google_button != null and google_button.disabled and google_button.text == "GOOGLE CONECTADO", "Botão deve indicar sessão já conectada")
	_expect(await manager.call("sign_in_with_google_account"), "Login repetido deve reutilizar sessão")
	_expect(provider.requests == 0, "Conta conectada não deve reabrir seletor")

	# Recompose the manager from persisted data to exercise a fresh session.
	var fresh_manager := load("res://autoload/player_profile_manager.gd").new() as Node
	fresh_manager.set("local_save", local_save)
	fresh_manager.set("current_profile", manager.call("snapshot"))
	_expect(fresh_manager.call("_restore_persisted_google_identity"), "Nova sessão deve recuperar escolha Google persistida")
	var remote_profile: Dictionary = manager.call("snapshot")
	remote_profile.identity.eos_product_user_id = "different-cloud-puid"
	fresh_manager.set("current_profile", remote_profile)
	_expect(fresh_manager.call("saved_account_product_user_id") == "saved-google-puid", "Perfil cloud não pode substituir PUID de login salvo")
	fresh_manager.free()
	var native_provider := GoogleIdentityProvider.new()
	root.add_child(native_provider)
	var restore_result: Dictionary = await native_provider.sign_in(false)
	_expect(restore_result.error == "INTERACTION_REQUIRED", "Restauração não pode iniciar fluxo de credenciais")
	native_provider.queue_free()
	if DisplayServer.get_name() != "headless":
		await create_timer(0.3).timeout
		var screenshot := current_scene.get_viewport().get_texture().get_image()
		_expect(screenshot.save_png("res://.tooling/google-session-profile.png") == OK, "Perfil real deve renderizar")
	manager.set("google_identity_provider", original_provider)
	provider.queue_free()
	manager.call("continue_as_guest")
	auth.set("product_user_id", "")
	eos_manager.set("state", 0)
	if _failures.is_empty():
		print("GOOGLE_SESSION_TESTS_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
