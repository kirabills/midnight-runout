class_name ClubFacilityVisual
extends Node2D

@export var facility_id: String = "arena"
@export var visible_when_locked: bool = true

var facility_level: int = 0
var under_construction: bool = false

func _ready() -> void:
	add_to_group("club_facility_visuals")

func apply_facility_state(level: int, construction: bool) -> void:
	facility_level = clampi(level, 0, CareerClubManager.MAX_FACILITY_LEVEL)
	under_construction = construction
	visible = visible_when_locked or facility_level > 0 or under_construction
	modulate = Color.WHITE
	var locked_visual: CanvasItem = get_node_or_null("LockedVisual") as CanvasItem
	if locked_visual != null:
		locked_visual.visible = facility_level == 0 and not under_construction
	var construction_visual: CanvasItem = get_node_or_null("Construction") as CanvasItem
	if construction_visual != null:
		construction_visual.visible = under_construction
	for detail_level in range(2, CareerClubManager.MAX_FACILITY_LEVEL + 1):
		var details: CanvasItem = get_node_or_null("Level%dDetails" % detail_level) as CanvasItem
		if details != null:
			details.visible = facility_level >= detail_level
