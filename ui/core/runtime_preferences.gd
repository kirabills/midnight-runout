class_name RuntimePreferences
extends RefCounted

const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const UI_TRANSLATIONS := preload("res://ui/core/ui_translations.gd")

static func apply(app: Control, previous: Dictionary, settings: Dictionary) -> void:
	MOBILE_UI.refresh_tree(app, previous, settings)
	UI_TRANSLATIONS.refresh_tree(app)
	if not bool(settings.get("notifications_enabled", true)):
		for notice: Node in app.get_tree().get_nodes_in_group("game_notifications"):
			notice.queue_free()
	var game := app.get("game") as Node
	if game != null and is_instance_valid(game):
		var quality := StringName(settings.get("graphics", "auto"))
		game.call("configure_graphics_quality", quality)
		var cosmetics := app.get_node_or_null("/root/CosmeticManager")
		if cosmetics != null:
			game.set("cosmetic_effect_quality", cosmetics.call("effect_quality", quality))
		game.call("queue_redraw")
		if previous.get("text_scale", 1.0) != settings.get("text_scale", 1.0):
			var navigator: RefCounted = app.get("_app_navigator")
			navigator.call("refresh_match_layout_after_transition")
