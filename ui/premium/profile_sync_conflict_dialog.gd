class_name ProfileSyncConflictDialog
extends RefCounted

const SHELL := preload("res://ui/premium/premium_shell.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")

static func show_dialog(host: Control) -> void:
	var panel := host.call("_modal_panel", Vector2(510, 450)) as PanelContainer
	var scroll := TOUCH_SCROLL.new() as ScrollContainer
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.name = "ProfileSyncConflictContent"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	scroll.add_child(box)
	box.add_child(SHELL.label("PROGRESSOS DIFERENTES", 24, SHELL.COLOR_GOLD))
	var details: Dictionary = PlayerProfileManager.last_sync_result()
	var message := SHELL.label("Neste aparelho: revisão %d\nNa nuvem: revisão %d\n\nEscolha qual progresso usar. As duas versões ficam guardadas para recuperação. Você também pode continuar offline e decidir depois." % [int(details.get("local_revision", 0)), int(details.get("cloud_revision", 0))], 15, SHELL.COLOR_TEXT)
	message.name = "SyncConflictDescription"
	message.custom_minimum_size.y = 130
	message.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(message)
	var local_button := SHELL.button("MANTER DESTE APARELHO", _resolve.bind(host, true))
	local_button.name = "ResolveWithLocalButton"
	box.add_child(local_button)
	var cloud_button := SHELL.button("USAR PROGRESSO DA NUVEM", _resolve.bind(host, false))
	cloud_button.name = "ResolveWithCloudButton"
	box.add_child(cloud_button)
	box.add_child(SHELL.button("DECIDIR DEPOIS", Callable(host, "_close_modal")))

static func _resolve(host: Control, use_local: bool) -> void:
	host.call("_close_modal")
	var result: Dictionary = await PlayerProfileManager.resolve_conflict_with_local() if use_local else await PlayerProfileManager.resolve_conflict_with_cloud()
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	if String(result.get("status", "")) in ["RESOLVED_LOCAL", "RESOLVED_CLOUD"]:
		host.call("show_progression")
	else:
		var panel := host.call("_modal_panel", Vector2(460, 220)) as PanelContainer
		var box := VBoxContainer.new()
		panel.add_child(box)
		var message := SHELL.label("O progresso local foi preservado. A resolução não terminou; tente novamente quando estiver conectado.", 16, SHELL.COLOR_TEXT)
		message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		message.custom_minimum_size.y = 80
		box.add_child(message)
		box.add_child(SHELL.button("OK", Callable(host, "_close_modal")))
