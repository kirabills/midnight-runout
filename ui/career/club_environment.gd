class_name CareerClubEnvironment
extends VBoxContainer

signal facility_selected(facility_id: String)
signal facility_upgrade_requested(facility_id: String)
signal facility_manage_requested(facility_id: String)

@onready var identity_label: Label = $ClubCanvas/Header/Identity
@onready var stage_label: Label = $ClubCanvas/Header/Stage
@onready var progress_bar: ProgressBar = $ClubCanvas/Development
@onready var club_world: CareerClubWorld = $ClubCanvas/ClubWorld
@onready var event_banner: Label = $ClubCanvas/EventBanner
@onready var era_caption: Label = $EraCaption
@onready var context_panel: PanelContainer = $ContextPanel
@onready var selected_title: Label = $ContextPanel/Margin/Content/Details/SelectedTitle
@onready var selected_stats: Label = $ContextPanel/Margin/Content/Details/SelectedStats
@onready var selected_benefit: Label = $ContextPanel/Margin/Content/Details/SelectedBenefit
@onready var manage_button: Button = $ContextPanel/Margin/Content/Details/Actions/Manage
@onready var upgrade_button: Button = $ContextPanel/Margin/Content/Details/Actions/Upgrade

var _state: Dictionary = {}
var _selected_facility_id: String = ""

func _ready() -> void:
	club_world.facility_selected.connect(_select_facility)
	manage_button.pressed.connect(_on_manage_pressed)
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	_style_context_button(manage_button, false)
	_style_context_button(upgrade_button, true)
	context_panel.visible = false

func configure(state: Dictionary) -> void:
	_state = state
	var club: Dictionary = state.get("club", {})
	var development: Dictionary = CareerClubManager.update_development(state)
	var stage: int = int(development.get("stage", 1))
	identity_label.text = String(club.get("name", "Clube")).to_upper()
	stage_label.text = "ESTÁGIO %d/10  •  %s" % [stage, String(development.get("name", "Clube de bairro")).to_upper()]
	progress_bar.value = float(development.get("score", 0.0))
	progress_bar.tooltip_text = "Desenvolvimento %.1f/100 — instalações, resultados, elenco, caixa, títulos e patrocinadores" % float(development.get("score", 0.0))
	era_caption.text = _era_description(stage)
	_selected_facility_id = ""
	context_panel.visible = false
	club_world.configure(state)
	club_world.clear_selection()
	_update_event_banner()
	if int(club.get("last_visual_upgrade_day", -1)) == int(state.get("career_day", 0)):
		club_world.play_upgrade_reveal()

func show_overview() -> void:
	club_world.clear_selection()
	context_panel.visible = false
	var stage: int = int(Dictionary(_state.get("club", {})).get("development_stage", 1))
	era_caption.text = _era_description(stage)

func show_all_facilities() -> void:
	club_world.clear_selection()
	context_panel.visible = false
	era_caption.text = "INSTALAÇÕES FÍSICAS  •  toque diretamente em uma área do clube"

func _select_facility(facility_id: String) -> void:
	if not CareerClubManager.FACILITIES.has(facility_id):
		return
	_selected_facility_id = facility_id
	context_panel.visible = true
	var club: Dictionary = _state.get("club", {})
	var facilities: Dictionary = club.get("facilities", {})
	var level: int = int(facilities.get(facility_id, 0))
	var under_construction: bool = false
	for project_value: Variant in club.get("construction_projects", []):
		if project_value is Dictionary and String(Dictionary(project_value).get("facility_id", "")) == facility_id:
			under_construction = true
			break
	var definition: Dictionary = CareerClubManager.FACILITIES[facility_id]
	var quote: Dictionary = CareerClubManager.upgrade_quote(_state, facility_id)
	selected_title.text = String(definition.label).to_upper()
	selected_benefit.text = String(definition.benefit)
	selected_benefit.tooltip_text = String(definition.benefit)
	selected_stats.text = _facility_stats(level, quote, under_construction)
	manage_button.text = _manage_label(facility_id)
	manage_button.disabled = level <= 0 and not under_construction
	upgrade_button.text = "EM OBRAS" if under_construction else ("NÍVEL MÁXIMO" if level >= CareerClubManager.MAX_FACILITY_LEVEL else "MELHORAR")
	upgrade_button.disabled = not bool(quote.get("ok", false))
	facility_selected.emit(facility_id)

func _facility_stats(level: int, quote: Dictionary, under_construction: bool) -> String:
	if under_construction:
		return "OBRA EM ANDAMENTO  •  andaimes aplicados à própria instalação"
	if level >= CareerClubManager.MAX_FACILITY_LEVEL:
		return "NÍVEL %d/%d  •  estrutura no máximo" % [level, CareerClubManager.MAX_FACILITY_LEVEL]
	if bool(quote.get("ok", false)):
		return "NÍVEL %d/%d  •  € %s  •  %d dias  •  manutenção +€ %s/dia  •  retorno ~%d dias" % [level, CareerClubManager.MAX_FACILITY_LEVEL, _format_number(int(quote.get("cost", 0))), int(quote.get("duration", 0)), _format_number(int(quote.get("maintenance_delta", 0))), int(quote.get("roi_days", 0))]
	return "NÍVEL %d/%d  •  %s" % [level, CareerClubManager.MAX_FACILITY_LEVEL, String(quote.get("reason", "Indisponível"))]

func _manage_label(facility_id: String) -> String:
	if facility_id == "bar":
		return "GERENCIAR BAR"
	if facility_id == "shop":
		return "GERENCIAR LOJA"
	return "DETALHES"

func _on_manage_pressed() -> void:
	if not _selected_facility_id.is_empty():
		facility_manage_requested.emit(_selected_facility_id)

func _on_upgrade_pressed() -> void:
	if not _selected_facility_id.is_empty():
		facility_upgrade_requested.emit(_selected_facility_id)

func _update_event_banner() -> void:
	var pending: Array = Dictionary(_state.get("club_business", {})).get("pending_events", [])
	event_banner.visible = not pending.is_empty()
	if not pending.is_empty() and pending[0] is Dictionary:
		event_banner.text = "EVENTO  •  %s" % String(Dictionary(pending[0]).get("title", "Movimento especial")).to_upper()

func _style_context_button(button: Button, primary: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#126a77") if primary else Color("#211e3d")
	normal.border_color = Color("#55e7ee") if primary else Color("#4b4966")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(13)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#168594") if primary else Color("#312d53")
	hover.border_color = Color("#f4d35e")
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#0e535f") if primary else Color("#17152b")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_font_size_override("font_size", 15)

func _era_description(stage: int) -> String:
	if stage <= 1:
		return "SEDE DE BAIRRO  •  uma mesa ativa, equipe enxuta e espaço para crescer"
	if stage <= 3:
		return "CLUBE REGIONAL  •  novos serviços, mais público e identidade própria"
	if stage <= 5:
		return "CENTRO PROFISSIONAL  •  treinamento, eventos e estrutura competitiva"
	if stage <= 7:
		return "REFERÊNCIA NACIONAL  •  área VIP, transmissão e patrocinadores presentes"
	if stage <= 9:
		return "CLUBE DE ELITE  •  galeria de troféus e instalações de alto rendimento"
	return "ÍCONE MUNDIAL  •  sede completa que materializa a história do clube"

func _format_number(value: int) -> String:
	var negative: bool = value < 0
	var digits: String = str(absi(value))
	var formatted: String = ""
	for index in range(digits.length()):
		if index > 0 and (digits.length() - index) % 3 == 0:
			formatted += "."
		formatted += digits[index]
	return ("-" if negative else "") + formatted
