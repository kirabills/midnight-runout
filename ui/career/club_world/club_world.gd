class_name CareerClubWorld
extends Control

signal facility_selected(facility_id: String)

const DESIGN_SIZE: Vector2 = Vector2(960.0, 430.0)

@onready var physical_world: Node2D = $PhysicalWorld
@onready var club_name_sign: Label = $PhysicalWorld/Building/Walls/ClubName

var _state: Dictionary = {}
var _selected_facility_id: String = ""

func _ready() -> void:
	resized.connect(_fit_physical_world)
	_fit_physical_world()
	_connect_interactables()
	if not _state.is_empty():
		_apply_state()

func configure(state: Dictionary) -> void:
	_state = state
	if is_node_ready():
		_apply_state()

func clear_selection() -> void:
	_selected_facility_id = ""
	for area: ClubInteractable in _world_interactables():
		area.set_selected(false)

func play_upgrade_reveal() -> void:
	physical_world.modulate = Color(1.18, 1.10, 0.76, 1.0)
	var reveal: Tween = create_tween()
	reveal.tween_property(physical_world, "modulate", Color.WHITE, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _connect_interactables() -> void:
	for area: ClubInteractable in _world_interactables():
		if not area.facility_pressed.is_connected(_on_facility_pressed):
			area.facility_pressed.connect(_on_facility_pressed)

func _apply_state() -> void:
	var club: Dictionary = _state.get("club", {})
	var facilities: Dictionary = club.get("facilities", {})
	club_name_sign.text = String(club.get("name", "Clube Aurora")).to_upper().left(24)
	var construction_ids: Dictionary = {}
	for project_value: Variant in club.get("construction_projects", []):
		if project_value is Dictionary:
			construction_ids[String(Dictionary(project_value).get("facility_id", ""))] = true
	for visual: ClubFacilityVisual in _world_facility_visuals():
		visual.apply_facility_state(int(facilities.get(visual.facility_id, 0)), construction_ids.has(visual.facility_id))
	for marker: Node in _world_facility_markers():
		var marker_facility_id: String = String(marker.get("facility_id"))
		marker.call("apply_facility_state", int(facilities.get(marker_facility_id, 0)), construction_ids.has(marker_facility_id))
	_apply_stage_details(int(club.get("development_stage", 1)))
	_apply_architecture_style(String(Dictionary(_state.get("club_business", {})).get("architecture_style", "modern")))
	_apply_actor_population(facilities)

func _on_facility_pressed(facility_id: String) -> void:
	_selected_facility_id = facility_id
	for area: ClubInteractable in _world_interactables():
		area.set_selected(area.facility_id == facility_id)
	facility_selected.emit(facility_id)

func _fit_physical_world() -> void:
	if physical_world == null or size.x <= 1.0 or size.y <= 1.0:
		return
	var fit_scale: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	physical_world.scale = Vector2.ONE * fit_scale
	physical_world.position = (size - DESIGN_SIZE * fit_scale) * 0.5

func _world_interactables() -> Array[ClubInteractable]:
	var result: Array[ClubInteractable] = []
	for candidate: Node in get_tree().get_nodes_in_group("club_interactables"):
		if candidate is ClubInteractable and physical_world.is_ancestor_of(candidate):
			result.append(candidate as ClubInteractable)
	return result

func _world_facility_visuals() -> Array[ClubFacilityVisual]:
	var result: Array[ClubFacilityVisual] = []
	for candidate: Node in get_tree().get_nodes_in_group("club_facility_visuals"):
		if candidate is ClubFacilityVisual and physical_world.is_ancestor_of(candidate):
			result.append(candidate as ClubFacilityVisual)
	return result

func _world_facility_markers() -> Array[Node]:
	var result: Array[Node] = []
	for candidate: Node in get_tree().get_nodes_in_group("club_facility_markers"):
		if physical_world.is_ancestor_of(candidate):
			result.append(candidate)
	return result

func _world_actors() -> Array[Node]:
	var result: Array[Node] = []
	for candidate: Node in get_tree().get_nodes_in_group("club_actors"):
		if physical_world.is_ancestor_of(candidate):
			result.append(candidate)
	return result

func _apply_actor_population(facilities: Dictionary) -> void:
	var customers: Dictionary = Dictionary(Dictionary(_state.get("club_business", {})).get("customers", {}))
	var recent_visitors: int = maxi(0, int(customers.get("last_visitors", 0)))
	var visitor_limit: int = 0
	if int(facilities.get("arena", 0)) > 0:
		visitor_limit = clampi(2 + ceili(float(recent_visitors) / 18.0), 2, 6)
	var visitor_index: int = 0
	for actor: Node in _world_actors():
		var active: bool = false
		if bool(actor.get("is_visitor")):
			active = visitor_index < visitor_limit
			visitor_index += 1
		else:
			active = int(facilities.get(String(actor.get("required_facility")), 0)) > 0
		actor.call("set_active", active)

func _apply_stage_details(stage: int) -> void:
	var building: Node = physical_world.get_node_or_null("Building")
	if building == null:
		return
	for detail_stage in range(2, 11):
		var details: CanvasItem = building.get_node_or_null("Stage%dDetails" % detail_stage) as CanvasItem
		if details != null:
			details.visible = stage >= detail_stage

func _apply_architecture_style(style: String) -> void:
	var back_wall: Polygon2D = physical_world.get_node("Building/Walls/BackWallInterior") as Polygon2D
	var hall_floor: Polygon2D = physical_world.get_node("Building/Floor/MainHallFloor") as Polygon2D
	var hall_inset: Polygon2D = physical_world.get_node("Building/Floor/MainHallInset") as Polygon2D
	var foundation: Polygon2D = physical_world.get_node("Building/FoundationEdge") as Polygon2D
	match style:
		"classic":
			back_wall.color = Color("#35201a")
			hall_floor.color = Color("#123c30")
			hall_inset.color = Color("#102f28")
			foundation.color = Color("#6a4326")
		"sporting":
			back_wall.color = Color("#142236")
			hall_floor.color = Color("#0d3940")
			hall_inset.color = Color("#0b2c36")
			foundation.color = Color("#31526a")
		_:
			back_wall.color = Color("#291d1c")
			hall_floor.color = Color("#133d34")
			hall_inset.color = Color("#10302b")
			foundation.color = Color("#573d2e")
