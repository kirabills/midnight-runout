class_name FirstRunAuthFlow
extends RefCounted
## Coordena a rota de primeiro acesso sem adicionar regra de autenticação ao app.

const FIRST_RUN_AUTH_SCREEN := preload("res://ui/auth/first_run_auth_screen.gd")

var _app_root: Control

func _init(app_root: Control) -> void:
	_app_root = app_root

func show_if_required() -> bool:
	if not PlayerProfileManager.requires_first_run_auth():
		return false
	show(true)
	return true

func show(force: bool = false) -> bool:
	if not force and not PlayerProfileManager.requires_first_run_auth():
		return false
	_app_root.set("screen", &"first_run_auth")
	_app_root.call("_clear_screen")
	var safe_root := _app_root.get("safe_root") as Control
	var auth_screen := FIRST_RUN_AUTH_SCREEN.new() as Control
	auth_screen.connect(&"completed", _continue_to_main_menu)
	safe_root.add_child(auth_screen)
	return true

func _continue_to_main_menu() -> void:
	_app_root.call("show_main_menu")
