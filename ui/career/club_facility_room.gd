class_name CareerClubFacilityRoom
extends Control

const NPC_SCENE := preload("res://ui/career/club_npc.tscn")

@onready var title_label: Label = $Title
@onready var status_label: Label = $Status

var facility_id := "arena"
var facility_level := 0
var club_stage := 1
var under_construction := false
var sponsor: Dictionary = {}
var trophy_count := 0
var activity_count := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	queue_redraw()

func configure(id: String, level: int, stage: int, construction: bool, sponsor_data: Dictionary, trophies: int, activities: int) -> void:
	facility_id = id
	facility_level = level
	club_stage = stage
	under_construction = construction
	sponsor = sponsor_data
	trophy_count = trophies
	activity_count = activities
	var definition: Dictionary = CareerClubManager.FACILITIES[id]
	title_label.text = String(definition.short)
	status_label.text = "EM OBRAS" if construction else ("PLANEJADO" if level == 0 else "NÍVEL %d" % level)
	status_label.modulate = Color("#f2c84b") if construction else (Color("#6d7088") if level == 0 else Color("#63e6c3"))
	tooltip_text = "%s — %s" % [String(definition.label), String(definition.benefit)]
	for child in get_children():
		if child is CareerClubNpc:
			child.queue_free()
	_spawn_people()
	queue_redraw()

func _spawn_people() -> void:
	if facility_level == 0 and not under_construction:
		return
	var people_count: int = 1 if under_construction else mini(2, 1 + floori(float(club_stage) / 5.0))
	if facility_id == "trophy_room" and trophy_count == 0:
		people_count = 0
	for index in range(people_count):
		var npc: CareerClubNpc = NPC_SCENE.instantiate()
		add_child(npc)
		var worker := under_construction
		var role := "Trabalhador" if worker else ("Atleta" if index == 0 else "Funcionário")
		npc.configure(role, Color("#f08a4b") if worker else (Color("#36d8e8") if index == 0 else Color("#b680ff")), worker)
		var y: float = 132.0 + float(index) * 18.0
		npc.start_route([Vector2(32 + index * 58, y), Vector2(92 + index * 70, y - 8)], 5.0 + index)

func _draw() -> void:
	var premium: float = float(club_stage - 1) / 9.0
	var wall := Color("#24213a").lerp(Color("#253e58"), premium)
	var floor_color := Color("#151426").lerp(Color("#202d3b"), premium)
	if facility_level == 0:
		wall = Color("#171724")
		floor_color = Color("#101019")
	draw_rect(Rect2(Vector2.ZERO, size), wall, true)
	draw_rect(Rect2(5, 48, size.x - 10, size.y - 53), floor_color, true)
	draw_line(Vector2(5, 48), Vector2(size.x - 5, 48), Color("#4d5274"), 2.0)
	if facility_level == 0 and not under_construction:
		_draw_planned()
	else:
		_draw_facility()
	_draw_sponsor_sign()
	if under_construction:
		_draw_construction()

func _draw_planned() -> void:
	for x in range(20, int(size.x) - 20, 28):
		draw_line(Vector2(x, 72), Vector2(x + 40, 112), Color(0.32, 0.33, 0.42, 0.24), 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(24, size.y - 24), "ESPAÇO DISPONÍVEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#6d7088"))

func _draw_facility() -> void:
	match facility_id:
		"arena", "training", "academy": _draw_tables()
		"reception": _draw_reception()
		"bar": _draw_bar()
		"shop": _draw_shop()
		"storage": _draw_storage()
		"vip": _draw_vip()
		"events": _draw_events()
		"analysis": _draw_analysis()
		"recovery": _draw_gym()
		"workshop": _draw_workshop()
		"player_area": _draw_player_area()
		"office": _draw_office()
		"trophy_room": _draw_trophies()
	for index in range(mini(facility_level, 4)):
		draw_circle(Vector2(24 + index * 28, 62), 4.0, Color("#f4d35e").lightened(float(index) * 0.04))

func _draw_tables() -> void:
	var count: int = clampi(1 + floori(float(facility_level) / 2.0), 1, 3)
	for index in range(count):
		var table_rect := Rect2(24 + index * 78, 82 + (index % 2) * 28, 64, 34)
		draw_rect(table_rect.grow(4), Color("#4a2e22"), true)
		draw_rect(table_rect, Color("#14745d").lerp(Color("#26a884"), float(facility_level) / 5.0), true)
		for pocket in [table_rect.position, Vector2(table_rect.end.x, table_rect.position.y), table_rect.end, Vector2(table_rect.position.x, table_rect.end.y)]:
			draw_circle(pocket, 3.0, Color("#090b12"))
	if facility_id == "training" and activity_count > 0:
		draw_string(ThemeDB.fallback_font, Vector2(24, size.y - 18), "%d SESSÃO(ÕES) NA AGENDA" % activity_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#63e6c3"))

func _draw_analysis() -> void:
	for index in range(clampi(1 + facility_level / 2, 1, 3)):
		var monitor := Rect2(24 + index * 70, 76, 54, 34)
		draw_rect(monitor, Color("#101828"), true)
		draw_rect(monitor.grow(-4), Color("#226c8c").lightened(index * 0.08), true)
		draw_line(Vector2(monitor.position.x + 8, monitor.end.y - 8), Vector2(monitor.end.x - 8, monitor.position.y + 9), Color("#63e6ff"), 2.0)
	draw_rect(Rect2(18, 121, size.x - 36, 12), Color("#604631"), true)

func _draw_reception() -> void:
	draw_rect(Rect2(22, 102, size.x - 44, 34), Color("#6f4c32"), true)
	draw_rect(Rect2(32, 88, size.x - 64, 17), Color("#a97845"), true)
	draw_circle(Vector2(size.x * 0.5, 77), 10.0, Color("#f4d35e"), false, 3.0)

func _draw_bar() -> void:
	draw_rect(Rect2(18, 91, size.x - 36, 44), Color("#493326"), true)
	draw_rect(Rect2(18, 87, size.x - 36, 8), Color("#c48a48"), true)
	for index in range(3 + facility_level):
		var x := 30.0 + index * 31.0
		draw_rect(Rect2(x, 63, 10, 22), Color("#43a897").lerp(Color("#d49a54"), float(index % 2)), true)

func _draw_shop() -> void:
	for row in range(2):
		draw_rect(Rect2(22, 72 + row * 36, size.x - 44, 5), Color("#ad7744"), true)
		for index in range(3 + mini(facility_level, 2)):
			var x := 33.0 + index * 42.0
			draw_line(Vector2(x, 76 + row * 36), Vector2(x + 22, 58 + row * 36), Color("#d6dae5"), 3.0)

func _draw_storage() -> void:
	for row in range(2):
		for column in range(3 + mini(facility_level, 2)):
			var crate := Rect2(20 + column * 46, 73 + row * 34, 36, 28)
			draw_rect(crate, Color("#725037"), true)
			draw_rect(crate, Color("#c08a52"), false, 2.0)

func _draw_vip() -> void:
	draw_rect(Rect2(20, 100, size.x - 40, 35), Color("#573f69").lightened(facility_level * 0.035), true)
	draw_rect(Rect2(42, 77, 58, 25), Color("#7b5a91"), true)
	draw_circle(Vector2(size.x - 52, 91), 22.0, Color("#c69b4b"), false, 3.0)

func _draw_events() -> void:
	draw_rect(Rect2(20, 112, size.x - 40, 22), Color("#4e372a"), true)
	for index in range(3):
		var x := 45.0 + index * 70.0
		draw_circle(Vector2(x, 83), 12.0, Color("#223a57"), true)
		draw_line(Vector2(x, 95), Vector2(x, 112), Color("#b7bdcb"), 3.0)

func _draw_gym() -> void:
	for index in range(clampi(1 + facility_level, 2, 5)):
		var x := 28.0 + index * 44.0
		draw_line(Vector2(x, 89), Vector2(x, 133), Color("#b7bdcb"), 4.0)
		draw_circle(Vector2(x - 8, 91), 6.0, Color("#ef5d72"))
		draw_circle(Vector2(x + 8, 91), 6.0, Color("#ef5d72"))

func _draw_workshop() -> void:
	draw_rect(Rect2(18, 112, size.x - 36, 22), Color("#6f4c32"), true)
	for index in range(2 + facility_level):
		var x := 30.0 + index * 34.0
		draw_line(Vector2(x, 78), Vector2(x + 12, 108), Color("#d6dae5"), 3.0)
		draw_circle(Vector2(x, 77), 4.0, Color("#f2c84b"))

func _draw_player_area() -> void:
	draw_rect(Rect2(22, 102, 92 + facility_level * 10, 34), Color("#5d447d").lightened(facility_level * 0.035), true)
	draw_rect(Rect2(size.x - 82, 72, 56, 38), Color("#101828"), true)
	draw_rect(Rect2(size.x - 77, 77, 46, 28), Color("#36647b"), true)

func _draw_office() -> void:
	draw_rect(Rect2(20, 111, size.x - 40, 24), Color("#6b4933"), true)
	draw_rect(Rect2(42, 74, 66, 38), Color("#121a2b"), true)
	draw_rect(Rect2(48, 80, 54, 27), Color("#2f7390"), true)
	if facility_level >= 3:
		draw_rect(Rect2(size.x - 76, 72, 52, 62), Color("#30354b"), true)

func _draw_trophies() -> void:
	var shown: int = mini(maxi(trophy_count, facility_level), 8)
	for index in range(shown):
		var column := index % 4
		var row := index / 4
		var center := Vector2(40 + column * 58, 84 + row * 48)
		draw_circle(center, 10.0, Color("#e4b84b"))
		draw_rect(Rect2(center.x - 4, center.y + 8, 8, 13), Color("#e4b84b"), true)
		draw_rect(Rect2(center.x - 10, center.y + 20, 20, 5), Color("#b87825"), true)

func _draw_sponsor_sign() -> void:
	if sponsor.is_empty() or facility_id not in ["arena", "training", "office"]:
		return
	var palette: Array = sponsor.get("palette", ["#36d8e8", "#102a35"])
	var sign_color := Color(String(palette[0])) if not palette.is_empty() else Color("#36d8e8")
	var rect := Rect2(size.x - 104, size.y - 39, 92, 26)
	draw_rect(rect, sign_color.darkened(0.55), true)
	draw_rect(rect, sign_color, false, 2.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 18), String(sponsor.get("short", sponsor.get("name", "MARCA"))).left(10).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 75, 11, sign_color.lightened(0.35))

func _draw_construction() -> void:
	draw_rect(Rect2(6, 50, size.x - 12, size.y - 56), Color(0.16, 0.12, 0.04, 0.35), true)
	for x in range(18, int(size.x), 42):
		draw_line(Vector2(x, 55), Vector2(x, size.y - 10), Color("#aeb5c4"), 2.0)
		draw_line(Vector2(x - 8, 78), Vector2(x + 28, 78), Color("#aeb5c4"), 2.0)
		draw_line(Vector2(x - 8, 123), Vector2(x + 28, 123), Color("#aeb5c4"), 2.0)
	draw_line(Vector2(12, size.y - 15), Vector2(size.x - 12, 62), Color("#f2c84b"), 6.0)
