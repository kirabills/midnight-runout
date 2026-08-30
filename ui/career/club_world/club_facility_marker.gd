class_name ClubFacilityMarker
extends Node2D

@export var facility_id: String = "arena"
@export var title: String = "SALÃO"

@onready var plate: Polygon2D = $Plate
@onready var accent: Polygon2D = $Accent
@onready var title_label: Label = $Title
@onready var level_label: Label = $Level
@onready var construction_strip: Polygon2D = $ConstructionStrip

func _ready() -> void:
	add_to_group("club_facility_markers")
	title_label.text = title

func apply_facility_state(level: int, construction: bool) -> void:
	var safe_level: int = clampi(level, 0, CareerClubManager.MAX_FACILITY_LEVEL)
	title_label.text = title
	construction_strip.visible = construction
	if construction:
		level_label.text = "OBRA EM ANDAMENTO"
		plate.color = Color("#342915")
		accent.color = Color("#f2b84b")
	elif safe_level <= 0:
		level_label.text = "FECHADO  •  ABRIR"
		plate.color = Color("#22262c")
		accent.color = Color("#6e7782")
	else:
		level_label.text = "NÍVEL %d  •  OPERANDO" % safe_level
		plate.color = Color("#102c2b")
		accent.color = Color("#3ad6ac")
