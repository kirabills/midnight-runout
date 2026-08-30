extends SceneTree

var failures: Array[String] = []
var selected_facility_id: String = ""

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var resource: Resource = ResourceLoader.load("res://ui/career/club_world/club_world.tscn")
	_expect(resource is PackedScene, "ClubWorld não carrega como PackedScene")
	if resource is not PackedScene:
		_finish()
		return
	var world: CareerClubWorld = (resource as PackedScene).instantiate() as CareerClubWorld
	root.add_child(world)
	await process_frame
	for required_path: String in [
		"PhysicalWorld/Environment",
		"PhysicalWorld/Building",
		"PhysicalWorld/Building/Walls",
		"PhysicalWorld/Building/MainHall",
		"PhysicalWorld/Building/MainHall/Table01",
		"PhysicalWorld/Building/MainHall/Table02",
		"PhysicalWorld/Building/Reception",
		"PhysicalWorld/Building/Bar",
		"PhysicalWorld/Building/Shop",
		"PhysicalWorld/Building/Entrance",
		"PhysicalWorld/Building/FacilityMarkers/ArenaMarker",
		"PhysicalWorld/Building/Actors/Visitor01",
	]:
		_expect(world.get_node_or_null(required_path) != null, "Node físico ausente: %s" % required_path)
	_expect(_count_texture_rects(world) == 0, "ClubWorld ainda contém TextureRect")
	_expect(_count_buttons(world) == 0, "ClubWorld ainda contém Button sobre o ambiente")
	_expect(_count_areas(world) >= 5, "ClubWorld não possui Area2D suficiente para as áreas físicas")
	_expect(_count_polygons(world) >= 30, "ClubWorld não possui composição física detalhada suficiente")
	selected_facility_id = ""
	world.facility_selected.connect(_on_facility_selected)
	var bar_area: ClubInteractable = world.get_node("PhysicalWorld/Building/Bar/InteractionArea") as ClubInteractable
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	bar_area.call("_on_input_event", world.get_viewport(), touch, 0)
	await process_frame
	_expect(selected_facility_id == "bar", "Toque na Area2D do bar não selecionou a instalação")
	var bar_glow: CanvasItem = world.get_node("PhysicalWorld/Building/Bar/SelectionGlow") as CanvasItem
	_expect(bar_glow.visible, "Seleção física do bar não ativou contorno dedicado")
	var state := {
		"club":{
			"name":"Clube Aurora",
			"development_stage":3,
			"facilities":{"arena":2, "reception":1, "bar":2, "shop":1},
			"construction_projects":[{"facility_id":"shop", "target_level":2}],
		},
		"club_business":{"architecture_style":"classic", "customers":{"last_visitors":54}},
	}
	world.configure(state)
	await process_frame
	var bar_level_two: CanvasItem = world.get_node("PhysicalWorld/Building/Bar/Level2Details") as CanvasItem
	var shop_construction: CanvasItem = world.get_node("PhysicalWorld/Building/Shop/Construction") as CanvasItem
	var bar_marker_level: Label = world.get_node("PhysicalWorld/Building/FacilityMarkers/BarMarker/Level") as Label
	var stage_three_details: CanvasItem = world.get_node("PhysicalWorld/Building/Stage3Details") as CanvasItem
	var classic_hall_floor: Polygon2D = world.get_node("PhysicalWorld/Building/Floor/MainHallFloor") as Polygon2D
	_expect(bar_level_two.visible, "Bar nível 2 não ativou seus Nodes de evolução")
	_expect(shop_construction.visible, "Obra da loja não ativou os Nodes de construção")
	_expect(bar_marker_level.text.contains("NÍVEL 2"), "Marcador físico do bar não comunica seu nível")
	_expect(stage_three_details.visible, "Evolução geral do clube não ativou detalhes do estágio")
	_expect(classic_hall_floor.color.is_equal_approx(Color("#123c30")), "Arquitetura escolhida não alterou os materiais físicos")
	_expect(_count_visible_actors(world) >= 6, "Operação física não mostra equipe e visitantes proporcionais ao estado")
	var decoded: Variant = JSON.parse_string(JSON.stringify(state))
	_expect(decoded is Dictionary, "Estado visual não sobreviveu ao JSON")
	if decoded is Dictionary:
		world.configure(Dictionary(decoded))
		await process_frame
		_expect(bar_level_two.visible and shop_construction.visible, "ClubWorld não foi reconstruído corretamente após load")
	world.queue_free()
	_finish()

func _count_texture_rects(node: Node) -> int:
	var count: int = 1 if node is TextureRect else 0
	for child: Node in node.get_children():
		count += _count_texture_rects(child)
	return count

func _count_buttons(node: Node) -> int:
	var count: int = 1 if node is Button else 0
	for child: Node in node.get_children():
		count += _count_buttons(child)
	return count

func _count_areas(node: Node) -> int:
	var count: int = 1 if node is Area2D else 0
	for child: Node in node.get_children():
		count += _count_areas(child)
	return count

func _count_polygons(node: Node) -> int:
	var count: int = 1 if node is Polygon2D else 0
	for child: Node in node.get_children():
		count += _count_polygons(child)
	return count

func _count_visible_actors(node: Node) -> int:
	var count: int = 0
	if node.is_in_group("club_actors") and node is CanvasItem and (node as CanvasItem).visible:
		count = 1
	for child: Node in node.get_children():
		count += _count_visible_actors(child)
	return count

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _on_facility_selected(facility_id: String) -> void:
	selected_facility_id = facility_id

func _finish() -> void:
	if failures.is_empty():
		print("ClubWorld tests: PASS • Nodes físicos, Area2D, evolução e reconstrução por save")
		quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	quit(1)
