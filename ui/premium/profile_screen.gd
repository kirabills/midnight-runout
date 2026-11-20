class_name PremiumProfileScreen
extends VBoxContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")
const MOBILE_UI := preload("res://ui/core/mobile_ui_policy.gd")
const TROPHY_ROOM := preload("res://ui/screens/trophy_room_screen.gd")
const TOUCH_SCROLL := preload("res://ui/touch_scroll_container.gd")
const SYNC_CONFLICT_DIALOG := preload("res://ui/premium/profile_sync_conflict_dialog.gd")

var _host: Control
var _compact_layout := false
var _refresh_queued := false

func build(host: Control) -> void:
	_host = host
	PlayerProfileManager.runtime_profile_applied.connect(_on_runtime_profile_applied)
	var viewport_size := host.get_viewport_rect().size
	_compact_layout = MOBILE_UI.is_compact(viewport_size) or viewport_size.y < 760.0
	name = "PremiumProfileScreen"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override("separation", 7)
	add_child(SHELL.header(host, _compact_layout))
	add_child(SHELL.section_title("PERFIL", "SUA JORNADA NAS MESAS"))
	var content_scroll := TOUCH_SCROLL.new() as ScrollContainer
	content_scroll.name = "ProfileContentScroll"
	content_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	content_scroll.set_scrollbars_hidden(true)
	add_child(content_scroll)
	var content := HBoxContainer.new()
	content.name = "ProfileContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	content_scroll.add_child(content)
	content.add_child(_identity_card(host))
	content.add_child(_statistics_card())
	content.add_child(_history_and_trophies(host))
	add_child(SHELL.bottom_navigation(host, &"profile"))
	MOBILE_UI.enforce_touch_targets(self)

func _identity_card(host: Control) -> PanelContainer:
	var card := SHELL.panel(SHELL.COLOR_GOLD, true)
	card.custom_minimum_size.x = 250 if _compact_layout else 270
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 3 if _compact_layout else 6)
	card.add_child(box)
	var profile: Dictionary = SaveService.player_profile()
	var portrait_size := Vector2(96, 96) if _compact_layout else Vector2(126, 126)
	var portrait_value: Variant = host.call("_portrait", int(profile.get("avatar", 0)), portrait_size)
	var portrait := portrait_value as TextureRect
	if portrait != null:
		box.add_child(portrait)
	var display_name := SHELL.label(String(profile.get("name", "Jogador")).to_upper(), 21 if _compact_layout else 24, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	display_name.name = "ProfileDisplayName"
	box.add_child(display_name)
	var progression: Dictionary = ProgressionManager.snapshot()
	box.add_child(SHELL.label("NÍVEL %d" % int(progression.get("level", 1)), 14 if _compact_layout else 15, SHELL.COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(SHELL.progress_bar(float(progression.get("progress_ratio", 0.0)), Color("#20c9f4"), 7 if _compact_layout else 9))
	box.add_child(SHELL.label("%s / %s XP" % [SHELL.format_number(int(progression.get("current_xp", 0))), SHELL.format_number(int(progression.get("xp_required", 0)))], 11, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	if CareerManager.has_career():
		var summary: Dictionary = CareerManager.summary()
		box.add_child(SHELL.label(String(Dictionary(summary.get("division", {})).get("name", "Liga")).to_upper(), 15 if _compact_layout else 17, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(SHELL.label("RANKING #%d" % int(Dictionary(summary.get("ranking", {})).get("position", 0)), 12, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		box.add_child(SHELL.label("SEM DIVISÃO", 16, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_online_identity_panel())
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	box.add_child(SHELL.button("EDITAR PERFIL", Callable(host, "show_profile_editor")))
	return card

func _online_identity_panel() -> VBoxContainer:
	var online_box := VBoxContainer.new()
	online_box.name = "EpicIdentityPanel"
	online_box.add_theme_constant_override("separation", 2 if _compact_layout else 4)
	var status_label := SHELL.label(_online_identity_status(), 10, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	status_label.name = "EpicIdentityStatus"
	online_box.add_child(status_label)
	if HAuth.epic_account_id.is_empty():
		var epic_button_text := "CONECTAR EPIC" if _compact_layout else "CONECTAR CONTA EPIC"
		var connect_button := SHELL.button(epic_button_text, Callable(self, "_connect_epic_account").bind(status_label))
		connect_button.name = "ConnectEpicAccountButton"
		connect_button.accessibility_description = "Conectar a conta Epic e sincronizar o perfil."
		online_box.add_child(connect_button)
	if _should_show_google_button():
		var google_button_text := "CONECTAR GOOGLE" if _compact_layout else "CONECTAR CONTA GOOGLE"
		var google_button := SHELL.button(google_button_text, Callable(self, "_connect_google_account").bind(status_label))
		google_button.name = "ConnectGoogleAccountButton"
		google_button.accessibility_description = "Conectar a conta Google e sincronizar o perfil."
		google_button.disabled = not PlayerProfileManager.is_google_sign_in_available() or PlayerProfileManager.is_google_account_connected()
		online_box.add_child(google_button)
	var sync_button := SHELL.button("SINCRONIZAR AGORA", Callable(self, "_sync_profile_now").bind(status_label))
	sync_button.name = "SyncProfileButton"
	online_box.add_child(sync_button)
	var conflict_button := SHELL.button("RESOLVER CONFLITO", SYNC_CONFLICT_DIALOG.show_dialog.bind(_host))
	conflict_button.name = "ResolveSyncConflictButton"
	online_box.add_child(conflict_button)
	PlayerProfileManager.sync_state_changed.connect(_on_sync_state_changed.bind(online_box))
	PlayerProfileManager.identity_state_changed.connect(_refresh_online_identity_panel.bind(online_box))
	EOSManager.ready_changed.connect(_on_online_ready_changed.bind(online_box))
	_refresh_online_identity_panel(online_box)
	return online_box

func _on_online_ready_changed(_is_ready: bool, panel: VBoxContainer) -> void:
	_refresh_online_identity_panel(panel)

func _on_sync_state_changed(_state_value: String, _details: Dictionary, panel: VBoxContainer) -> void:
	_refresh_online_identity_panel(panel)

func _refresh_online_identity_panel(panel: VBoxContainer) -> void:
	if not is_instance_valid(panel):
		return
	var status_label := panel.get_node("EpicIdentityStatus") as Label
	status_label.text = _online_identity_status()
	var conflict_button := panel.get_node("ResolveSyncConflictButton") as Button
	conflict_button.visible = PlayerProfileManager.last_sync_status() == "SYNC_CONFLICT"
	var google_button := panel.get_node_or_null("ConnectGoogleAccountButton") as Button
	if google_button != null:
		google_button.text = "GOOGLE CONECTADO" if PlayerProfileManager.is_google_account_connected() \
			else ("CONECTAR GOOGLE" if _compact_layout else "CONECTAR CONTA GOOGLE")
		google_button.disabled = PlayerProfileManager.is_authenticating() \
			or not PlayerProfileManager.is_google_sign_in_available() or PlayerProfileManager.is_google_account_connected()
	var epic_button := panel.get_node_or_null("ConnectEpicAccountButton") as Button
	if epic_button != null:
		epic_button.visible = HAuth.epic_account_id.is_empty()
		epic_button.disabled = PlayerProfileManager.is_authenticating()
	var sync_button := panel.get_node("SyncProfileButton") as Button
	sync_button.visible = not HAuth.epic_account_id.is_empty() or PlayerProfileManager.is_google_account_connected()
	sync_button.disabled = PlayerProfileManager.is_authenticating() or not EOSManager.is_cloud_storage_configured() \
		or not PlayerProfileManager.can_synchronize_identity()

func _should_show_google_button() -> bool:
	if OS.has_feature("android"):
		return true
	for argument_value: Variant in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if String(argument_value).contains("profile-google-layout-test"):
			return true
	return false

func _online_identity_status() -> String:
	if PlayerProfileManager.last_sync_status() == "SYNC_CONFLICT":
		return "CONFLITO DE PROGRESSO • SAVE LOCAL PRESERVADO"
	if PlayerProfileManager.cloud_dirty and EOSManager.is_ready():
		return "SINCRONIZAÇÃO PENDENTE • SAVE LOCAL PRESERVADO"
	if PlayerProfileManager.is_google_account_connected():
		return "CONTA GOOGLE CONECTADA" if EOSManager.is_cloud_storage_configured() else "CONTA GOOGLE • CLOUD SAVE NAO CONFIGURADO"
	if PlayerProfileManager.auth_mode() == PlayerProfileManager.AUTH_MODE_GOOGLE:
		return "CONTA GOOGLE • SAVE LOCAL" if EOSManager.is_ready() else "CONTA GOOGLE • RECONECTANDO"
	if not HAuth.epic_account_id.is_empty():
		return "CONTA EPIC CONECTADA" if EOSManager.is_cloud_storage_configured() else "CONTA EPIC • CLOUD SAVE NÃO CONFIGURADO"
	if EOSManager.is_ready():
		return "MODO CONVIDADO • SAVE LOCAL"
	return "MODO OFFLINE • SAVE LOCAL"

func _connect_epic_account(status_label: Label) -> void:
	var button := status_label.get_parent().get_node_or_null("ConnectEpicAccountButton") as Button
	if button != null:
		button.disabled = true
	status_label.text = "AGUARDANDO AUTENTICAÇÃO EPIC…"
	var authenticated := await PlayerProfileManager.sign_in_with_epic_account()
	if not is_instance_valid(status_label):
		return
	if authenticated and PlayerProfileManager.last_sync_status() == "DOWNLOADED_ACCOUNT":
		_refresh_after_account_restore()
		return
	status_label.text = _login_result_status(authenticated)
	if button != null and is_instance_valid(button):
		button.disabled = false

func _connect_google_account(status_label: Label) -> void:
	var button := status_label.get_parent().get_node_or_null("ConnectGoogleAccountButton") as Button
	if button != null:
		button.disabled = true
	status_label.text = "AGUARDANDO AUTENTICACAO GOOGLE…"
	var authenticated := await PlayerProfileManager.sign_in_with_google_account()
	if not is_instance_valid(status_label):
		return
	if authenticated and PlayerProfileManager.last_sync_status() == "DOWNLOADED_ACCOUNT":
		_refresh_after_account_restore()
		return
	status_label.text = _login_result_status(authenticated)
	if button != null and is_instance_valid(button):
		button.disabled = authenticated or not PlayerProfileManager.is_google_sign_in_available()

func _sync_profile_now(status_label: Label) -> void:
	status_label.text = "SINCRONIZANDO…"
	var result: Dictionary = await PlayerProfileManager.synchronize_now()
	if is_instance_valid(status_label):
		var status_value := String(result.get("status", ""))
		status_label.text = "SINCRONIZADO" if status_value in ["IN_SYNC", "UPLOADED", "UPLOADED_NEWER", "MERGED", "DOWNLOADED", "DOWNLOADED_INITIAL", "DOWNLOADED_ACCOUNT", "DOWNLOADED_NEWER", "UPLOADED_ACCOUNT_INITIAL"] else _online_identity_status()

func _login_result_status(authenticated: bool) -> String:
	if not authenticated:
		return "LOGIN NÃO CONCLUÍDO • SAVE LOCAL PRESERVADO"
	var sync_status := PlayerProfileManager.last_sync_status()
	if sync_status in ["ERROR", "OFFLINE", "SYNC_CONFLICT"]:
		return "CONTA CONECTADA • SINCRONIZAÇÃO PENDENTE • SAVE LOCAL PRESERVADO"
	return _online_identity_status()

func _refresh_after_account_restore() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_rebuild_after_profile_apply.call_deferred()

func _on_runtime_profile_applied(_game_state: Dictionary) -> void:
	_refresh_after_account_restore()

func _rebuild_after_profile_apply() -> void:
	_refresh_queued = false
	if is_inside_tree() and is_instance_valid(_host) and _host.get("screen") == &"progression":
		_host.call("show_progression")

func _statistics_card() -> PanelContainer:
	var card := SHELL.panel(SHELL.COLOR_GREEN, true)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)
	box.add_child(SHELL.label("ESTATÍSTICAS", 18, SHELL.COLOR_TEXT))
	var wins: int = int(SaveService.data.get("wins", 0))
	var losses: int = int(SaveService.data.get("losses", 0))
	var matches: int = wins + losses
	var win_rate: float = float(wins) / float(matches) * 100.0 if matches > 0 else 0.0
	var progression: Dictionary = ProgressionManager.snapshot()
	var grid := GridContainer.new()
	grid.name = "ProfileStatisticsGrid"
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	box.add_child(grid)
	var metrics: Array[Dictionary] = [
		{"title":"PARTIDAS", "value":SHELL.format_number(matches), "icon":"⚔"},
		{"title":"VITÓRIAS", "value":SHELL.format_number(wins), "icon":"🏆"},
		{"title":"DERROTAS", "value":SHELL.format_number(losses), "icon":"×"},
		{"title":"APROVEITAMENTO", "value":"%.1f%%" % win_rate, "icon":"◔"},
		{"title":"SEQUÊNCIA ATUAL", "value":str(int(progression.get("win_streak", 0))), "icon":"◆"},
		{"title":"BOLAS ENCAÇAPADAS", "value":SHELL.format_number(int(SaveService.data.get("balls_pocketed", 0))), "icon":"●"},
		{"title":"TÍTULOS DE LIGA", "value":str(int(progression.get("league_titles", 0))), "icon":"♛"},
		{"title":"TÍTULOS DE TORNEIO", "value":str(int(progression.get("tournament_titles", 0))), "icon":"♜"},
		{"title":"DESAFIOS VENCIDOS", "value":str(int(SaveService.data.get("challenge_wins", 0))), "icon":"◎"},
	]
	for metric_data: Dictionary in metrics:
		grid.add_child(SHELL.metric(String(metric_data.title), String(metric_data.value), String(metric_data.icon)))
	return card

func _history_and_trophies(host: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 330
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 9)
	var history := SHELL.panel()
	history.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(history)
	var history_box := VBoxContainer.new()
	history_box.add_theme_constant_override("separation", 5)
	history.add_child(history_box)
	history_box.add_child(SHELL.label("HISTÓRICO RECENTE", 16, SHELL.COLOR_TEXT))
	var recent: Array[Dictionary] = SaveService.recent_matches()
	if recent.is_empty():
		history_box.add_child(SHELL.label("Suas próximas partidas aparecerão aqui.", 12, SHELL.COLOR_MUTED))
	else:
		for index in range(mini(4, recent.size())):
			var entry: Dictionary = recent[index]
			var row := HBoxContainer.new()
			row.name = "RecentMatchRow%d" % index
			row.custom_minimum_size.y = 44
			var details := VBoxContainer.new()
			details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(details)
			var outcome := String(entry.get("result", "LOSS"))
			var outcome_text := "EMPATE" if outcome == "DRAW" else ("VITÓRIA" if outcome == "WIN" else "DERROTA")
			var outcome_color := SHELL.COLOR_GOLD if outcome == "DRAW" else (SHELL.COLOR_GREEN if outcome == "WIN" else SHELL.COLOR_DANGER)
			var result_label := SHELL.label("%s  •  %s" % [outcome_text, String(entry.get("mode_label", "Partida")).to_upper()], 11, outcome_color)
			result_label.name = "RecentMatchResult%d" % index
			details.add_child(result_label)
			var opponent := String(entry.get("opponent", ""))
			var detail_text := "ADVERSÁRIO • %s" % opponent.to_upper() if not opponent.is_empty() else "PARTIDA CONCLUÍDA"
			details.add_child(SHELL.label(detail_text, 10, SHELL.COLOR_MUTED))
			var spacer := Control.new()
			spacer.custom_minimum_size.x = 8
			row.add_child(spacer)
			row.add_child(SHELL.label(_recent_match_time(int(entry.get("timestamp", 0))), 10, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
			history_box.add_child(row)
	var trophies := SHELL.panel(SHELL.COLOR_GOLD, true)
	trophies.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(trophies)
	var trophy_box := VBoxContainer.new()
	trophy_box.add_theme_constant_override("separation", 7)
	trophies.add_child(trophy_box)
	var summary: Dictionary = TROPHY_ROOM.collection_summary()
	trophy_box.add_child(SHELL.label("VITRINE DE CONQUISTAS", 16, SHELL.COLOR_GOLD))
	var icons := HBoxContainer.new()
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	icons.add_theme_constant_override("separation", 16)
	trophy_box.add_child(icons)
	for icon_text in ["🏆", "♛", "◆", "◎"]:
		icons.add_child(SHELL.label(icon_text, 27, SHELL.COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	trophy_box.add_child(SHELL.label("%d DE %d CONQUISTADOS" % [int(summary.get("unlocked", 0)), int(summary.get("total", 0))], 12, SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var trophy_button := SHELL.button("VER TROFÉUS E MEDALHAS", Callable(host, "show_trophy_room"), true)
	trophy_button.name = "TrophyRoomButton"
	trophy_box.add_child(trophy_button)
	return column

func _recent_match_time(timestamp: int) -> String:
	if timestamp <= 0:
		return ""
	var date := Time.get_datetime_dict_from_unix_time(timestamp)
	return "%02d/%02d\n%02d:%02d" % [int(date.day), int(date.month), int(date.hour), int(date.minute)]
