class_name AppBootstrap
extends RefCounted
const UI_TRANSLATIONS := preload("res://ui/core/ui_translations.gd")
## Configura a infraestrutura global da cena raiz sem conhecer fluxos de tela.
##
## O AppRoot continua sendo dono das callbacks. Este adaptador reduz o
## acoplamento de `_ready()` antes da migração de rotas para cenas reutilizáveis.

func configure(app_root: Control) -> void:
	UI_TRANSLATIONS.install()
	app_root.call("_configure_mobile_orientation")
	MissionManager.completed.connect(Callable(app_root, "_on_mission_completed"))
	EventManager.event_started.connect(Callable(app_root, "_on_event_notification"))
	EventManager.reward_available.connect(Callable(app_root, "_on_event_notification"))
	PlayerProfileManager.runtime_profile_applied.connect(Callable(app_root, "_on_runtime_profile_applied"))
	app_root.set_process_unhandled_key_input(true)
	var saved_difficulty: StringName = StringName(SaveService.data.settings.get("match_difficulty", "normal"))
	app_root.set("selected_match_difficulty", app_root.call("_normalize_match_difficulty", saved_difficulty))
	_connect_viewport_events(app_root)
	_connect_monetization_events(app_root)
	_connect_multiplayer_events(app_root)
	TranslationServer.set_locale(String(SaveService.data.settings.language))

func _connect_viewport_events(app_root: Control) -> void:
	var viewport := app_root.get_viewport()
	var callback := Callable(app_root, "_on_viewport_size_changed")
	if not viewport.size_changed.is_connected(callback):
		viewport.size_changed.connect(callback)

func _connect_monetization_events(app_root: Control) -> void:
	var purchase_completed := Callable(app_root, "_on_purchase_completed")
	if MonetizationService.purchase_completed.is_connected(purchase_completed):
		return
	MonetizationService.purchase_completed.connect(purchase_completed)
	MonetizationService.purchase_failed.connect(Callable(app_root, "_on_monetization_message"))
	MonetizationService.purchase_pending.connect(Callable(app_root, "_on_monetization_message"))
	MonetizationService.reward_completed.connect(Callable(app_root, "_on_reward_completed"))
	MonetizationService.store_updated.connect(Callable(app_root, "_on_store_updated"))

func _connect_multiplayer_events(app_root: Control) -> void:
	var status_changed := Callable(app_root, "_on_lan_status_changed")
	if MultiplayerManager.status_changed.is_connected(status_changed):
		return
	MultiplayerManager.status_changed.connect(status_changed)
	MultiplayerManager.room_created.connect(Callable(app_root, "_on_online_room_created"))
	MultiplayerManager.match_started.connect(Callable(app_root, "_on_lan_match_started"))
	MultiplayerManager.opponent_disconnected.connect(Callable(app_root, "_on_lan_opponent_disconnected"))
	MultiplayerManager.connection_recovering.connect(Callable(app_root, "_on_online_connection_recovering"))
	MultiplayerManager.connection_recovered.connect(Callable(app_root, "_on_online_connection_recovered"))
	MultiplayerManager.state_received.connect(Callable(app_root, "_on_lan_state_received"))
	MultiplayerManager.remote_profile_received.connect(Callable(app_root, "_on_online_profile_received"))
	MultiplayerManager.remote_shot_received.connect(Callable(app_root, "_on_lan_remote_shot"))
	MultiplayerManager.authoritative_shot_received.connect(Callable(app_root, "_on_authoritative_shot_received"))
	MultiplayerManager.remote_cue_placement_received.connect(Callable(app_root, "_on_lan_remote_cue_placement"))
	MultiplayerManager.remote_cue_pose_received.connect(Callable(app_root, "_on_remote_cue_pose_received"))
	MultiplayerManager.rematch_started.connect(Callable(app_root, "_on_online_rematch_started"))
