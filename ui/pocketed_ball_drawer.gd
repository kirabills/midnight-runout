class_name PocketedBallDrawer
extends Control

const COLORS: Array[Color] = [
	Color.WHITE, Color("#f7d047"), Color("#2b70d6"), Color("#dc3d44"), Color("#7f43c8"),
	Color("#f08a31"), Color("#2f9a66"), Color("#77352d"), Color("#161a25"), Color("#f7d047"),
	Color("#2b70d6"), Color("#dc3d44"), Color("#7f43c8"), Color("#f08a31"), Color("#2f9a66"), Color("#77352d")
]
const DRAWER_BALL_ATLAS := preload("res://assets/balls/pool_ball_drawer_atlas.png")
const DRAWER_BALL_FRAME_SIZE := 128.0
const DRAWER_BALL_COLUMNS := 4
const BALL_ROUTE_PROGRESS_PER_SECOND := 0.62
const BALL_CENTER_PROGRESS_PER_SECOND := 1.55
const BALL_SPACING := 24.0
const COLLECTION_PUSH_PROGRESS := 0.30
const COLLECTION_PUSH_SPEED := 96.0

var _entries: Array[Dictionary] = []
var _pulse: float = 0.0
var _reveal: float = 0.0
var _rail_color := Color("#6a2635")
var _accent_color := Color("#9e6de8")
var _felt_color := Color("#563b73")
var _outlet_x_positions := PackedFloat32Array()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	custom_minimum_size = Vector2(maxf(custom_minimum_size.x, 180.0), maxf(custom_minimum_size.y, 56.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Os três dutos sobem até as caçapas inferiores. O desenho pode ultrapassar
	# o retângulo da canaleta, mas permanece dentro do HUD da partida.
	clip_contents = false
	set_process(true)
	queue_redraw()

func configure_palette(rail: Color, accent: Color, felt: Color) -> void:
	_rail_color = rail
	_accent_color = accent
	_felt_color = felt
	queue_redraw()

func configure_pocket_screen_positions(screen_positions: PackedVector2Array) -> void:
	if screen_positions.size() < 6:
		_outlet_x_positions = PackedFloat32Array()
		queue_redraw()
		return
	_outlet_x_positions = PackedFloat32Array()
	var drawer_origin := global_position
	for pocket_index in range(3, 6):
		_outlet_x_positions.append(clampf(screen_positions[pocket_index].x - drawer_origin.x, 14.0, size.x - 14.0))
	queue_redraw()

func add_ball(number: int, pocket_index: int = -1) -> void:
	if number <= 0 or number >= COLORS.size():
		return
	for entry: Dictionary in _entries:
		if int(entry.number) == number:
			return
	_entries.append({
		"number":number,
		"pocket_index":pocket_index,
		"progress":0.0,
		"active":false,
		"push_started":false,
		"x":_outlet_x(1 if pocket_index < 0 else posmod(pocket_index, 3)),
		"target_x":_outlet_x(1 if pocket_index < 0 else posmod(pocket_index, 3)),
		"push_rotation":0.0,
	})
	_pulse = 1.0
	set_process(true)
	queue_redraw()

func clear_balls() -> void:
	_entries.clear()
	set_process(_reveal < 1.0)
	queue_redraw()

func remove_ball(number: int) -> void:
	for index in range(_entries.size() - 1, -1, -1):
		if int(_entries[index].number) == number:
			_entries.remove_at(index)
			_compact_collection()
			_pulse = 0.7
			set_process(true)
			queue_redraw()
			return

func _compact_collection() -> void:
	# Retarget only on removal. Waiting arrivals reserve no slot; an arrival that
	# has already pushed the collection keeps its place in the physical order.
	var collection: Array[Dictionary] = []
	for entry: Dictionary in _entries:
		if float(entry.progress) >= 1.0 or bool(entry.push_started):
			collection.append(entry)
	if collection.is_empty():
		return
	collection.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.target_x) < float(right.target_x))
	var center_x := _outlet_x(1)
	var anchor_index := 0
	var closest_distance := INF
	for index: int in range(collection.size()):
		var distance := absf(float(collection[index].target_x) - center_x)
		if distance < closest_distance:
			closest_distance = distance
			anchor_index = index
	for index: int in range(collection.size()):
		collection[index].target_x = center_x + float(index - anchor_index) * BALL_SPACING

func _process(delta: float) -> void:
	var animating := _reveal < 1.0
	_reveal = minf(1.0, _reveal + delta * 3.8)
	var active_entry_index := -1
	var collection_settled := true
	for entry_index in range(_entries.size()):
		var candidate: Dictionary = _entries[entry_index]
		if bool(candidate.active) and float(candidate.progress) < 1.0:
			active_entry_index = entry_index
		if absf(float(candidate.x) - float(candidate.target_x)) > 0.01:
			collection_settled = false
	if active_entry_index < 0 and collection_settled:
		for entry_index in range(_entries.size()):
			var candidate: Dictionary = _entries[entry_index]
			if float(candidate.progress) < 1.0:
				candidate.active = true
				_prepare_arrival(entry_index)
				active_entry_index = entry_index
				break
	for entry_index in range(_entries.size()):
		var entry: Dictionary = _entries[entry_index]
		if entry_index == active_entry_index:
			var old_progress := float(entry.progress)
			var route_index := 1 if int(entry.pocket_index) < 0 else posmod(int(entry.pocket_index), 3)
			var progress_per_second := BALL_CENTER_PROGRESS_PER_SECOND if route_index == 1 else BALL_ROUTE_PROGRESS_PER_SECOND
			entry.progress = minf(1.0, old_progress + delta * progress_per_second)
			if not bool(entry.push_started) and float(entry.progress) >= COLLECTION_PUSH_PROGRESS:
				_prepare_arrival(entry_index)
				entry.push_started = true
				_apply_arrival_push(entry_index)
			if float(entry.progress) >= 1.0:
				entry.x = float(entry.target_x)
				entry.active = false
		if entry_index != active_entry_index and float(entry.progress) >= 1.0:
			var old_x := float(entry.x)
			var new_x := move_toward(old_x, float(entry.target_x), delta * COLLECTION_PUSH_SPEED)
			entry.x = new_x
			entry.push_rotation = float(entry.push_rotation) + (new_x - old_x) / 11.5
		animating = animating or float(entry.progress) < 1.0
		animating = animating or not is_equal_approx(float(entry.x), float(entry.target_x))
	_pulse = maxf(0.0, _pulse - delta * 2.8)
	if animating or _pulse > 0.0:
		queue_redraw()
	else:
		set_process(false)

func _draw() -> void:
	var eased_reveal := 1.0 - pow(1.0 - _reveal, 3.0)
	var drawer_offset := Vector2(0.0, size.y * (1.0 - eased_reveal) * 0.72)
	draw_set_transform(drawer_offset)
	var channel_y := minf(35.0, size.y - 20.0)
	var first_outlet_x := _outlet_x(0)
	var last_outlet_x := _outlet_x(2)
	var channel_start := maxf(8.0, first_outlet_x - 10.0)
	var channel_end := minf(size.x - 8.0, last_outlet_x + 10.0)
	var collection_center_x := (first_outlet_x + last_outlet_x) * 0.5
	var pulse_accent := _accent_color.lerp(Color.WHITE, 0.18 + _pulse * 0.18)
	# Os ramais verticais ficam completamente ocultos atrás da mesa. Só a
	# canaleta inferior aparece; assim nenhum tubo atravessa a boca da caçapa.
	# Canaleta horizontal: sombra profunda, madeira da mesa e leito escuro.
	draw_line(Vector2(channel_start, channel_y + 3.0), Vector2(channel_end, channel_y + 3.0), Color(0, 0, 0, 0.60), 38.0, true)
	draw_line(Vector2(channel_start, channel_y), Vector2(channel_end, channel_y), _rail_color.darkened(0.28), 33.0, true)
	draw_line(Vector2(channel_start, channel_y - 1.0), Vector2(channel_end, channel_y - 1.0), _felt_color.darkened(0.78), 23.0, true)
	draw_line(Vector2(channel_start + 3.0, channel_y - 13.0), Vector2(channel_end - 3.0, channel_y - 13.0), Color(pulse_accent, 0.62), 1.7, true)
	draw_line(Vector2(channel_start + 3.0, channel_y + 12.0), Vector2(channel_end - 3.0, channel_y + 12.0), _rail_color.lightened(0.11), 2.0, true)
	draw_arc(Vector2(channel_start, channel_y), 16.0, PI * 0.5, PI * 1.5, 18, _rail_color.lightened(0.08), 2.5, true)
	draw_arc(Vector2(channel_end, channel_y), 16.0, -PI * 0.5, PI * 0.5, 18, _rail_color.lightened(0.08), 2.5, true)
	# Baia central rebaixada onde as bolas ficam expostas, como no retorno de
	# uma mesa física. Ela não cria Control/Node adicional nem custo por frame.
	var collection_half_width := minf(188.0, (channel_end - channel_start) * 0.25)
	draw_line(Vector2(collection_center_x - collection_half_width, channel_y + 1.0), Vector2(collection_center_x + collection_half_width, channel_y + 1.0), Color(0, 0, 0, 0.72), 43.0, true)
	draw_line(Vector2(collection_center_x - collection_half_width, channel_y), Vector2(collection_center_x + collection_half_width, channel_y), _rail_color.darkened(0.38), 37.0, true)
	draw_line(Vector2(collection_center_x - collection_half_width + 7.0, channel_y), Vector2(collection_center_x + collection_half_width - 7.0, channel_y), _felt_color.darkened(0.84), 25.0, true)
	draw_arc(Vector2(collection_center_x - collection_half_width, channel_y), 18.0, PI * 0.5, PI * 1.5, 18, Color(pulse_accent, 0.72), 2.0, true)
	draw_arc(Vector2(collection_center_x + collection_half_width, channel_y), 18.0, -PI * 0.5, PI * 0.5, 18, Color(pulse_accent, 0.72), 2.0, true)
	# Posições persistentes preservam a ordem física: nenhuma bola muda de lado
	# apenas porque outra entrou na coleção.
	for index in range(_entries.size()):
		var entry := _entries[index]
		var progress := float(entry.progress)
		if progress < 1.0 and not bool(entry.active):
			continue
		var visual := _entry_visual_state(progress, int(entry.pocket_index), float(entry.x), float(entry.target_x))
		var center: Vector2 = visual.center
		var ball_scale: float = visual.scale
		if progress < 0.70:
			draw_line(center - Vector2(0.0, 10.0), center, Color(COLORS[int(entry.number)], 0.14 * (1.0 - progress)), 4.0, true)
		var total_rotation := float(visual.rotation) + float(entry.push_rotation)
		_draw_mini_ball(center, int(entry.number), 11.5 * ball_scale, total_rotation, drawer_offset)
	draw_set_transform(Vector2.ZERO)

func _entry_visual_state(progress: float, pocket_index: int = -1, x_override: float = NAN, target_x_override: float = NAN) -> Dictionary:
	var channel_y := minf(35.0, size.y - 20.0)
	var route_index := 1 if pocket_index < 0 else posmod(pocket_index, 3)
	var start := Vector2(_outlet_x(route_index), channel_y)
	if route_index == 1:
		start.y -= 22.0
	var target_x := _outlet_x(1) if is_nan(target_x_override) else target_x_override
	var roll_progress := clampf(progress, 0.0, 1.0)
	var eased_roll := roll_progress * roll_progress * (3.0 - 2.0 * roll_progress)
	var center := Vector2(lerpf(start.x, target_x, eased_roll), lerpf(start.y, channel_y, eased_roll))
	if progress >= 1.0 and not is_nan(x_override):
		center.x = x_override
	var travelled_distance := center.distance_to(start)
	var roll_direction := signf(target_x - start.x)
	if is_zero_approx(roll_direction):
		roll_direction = 1.0
	var rotation_angle := travelled_distance / 11.5 * roll_direction
	return {"center":center, "scale":1.0, "rotation":rotation_angle}

func _prepare_arrival(entry_index: int) -> void:
	var entry: Dictionary = _entries[entry_index]
	var route_index := 1 if int(entry.pocket_index) < 0 else posmod(int(entry.pocket_index), 3)
	var center_x := _outlet_x(1)
	var leftmost := center_x
	var rightmost := center_x
	var settled_count := 0
	for other_index in range(_entries.size()):
		if other_index == entry_index or float(_entries[other_index].progress) < 1.0:
			continue
		settled_count += 1
		leftmost = minf(leftmost, float(_entries[other_index].target_x))
		rightmost = maxf(rightmost, float(_entries[other_index].target_x))
	var target_x := center_x
	if settled_count > 0 and route_index == 0:
		target_x = leftmost - BALL_SPACING
	elif settled_count > 0 and route_index == 2:
		target_x = rightmost + BALL_SPACING
	entry.target_x = target_x

func _apply_arrival_push(entry_index: int) -> void:
	var entry: Dictionary = _entries[entry_index]
	var route_index := 1 if int(entry.pocket_index) < 0 else posmod(int(entry.pocket_index), 3)
	if route_index != 1:
		return
	var center_x := _outlet_x(1)
	var left_count := 0
	var right_count := 0
	for other_index in range(_entries.size()):
		if other_index == entry_index or float(_entries[other_index].progress) < 1.0:
			continue
		if float(_entries[other_index].target_x) < center_x - 0.5:
			left_count += 1
		else:
			right_count += 1
	var center_side := -1.0 if left_count < right_count else 1.0
	for other_index in range(_entries.size()):
		if other_index == entry_index or float(_entries[other_index].progress) < 1.0:
			continue
		var other: Dictionary = _entries[other_index]
		var other_x := float(other.target_x)
		if absf(other_x - center_x) <= 0.5 or (other_x - center_x) * center_side > 0.0:
			other.target_x = float(other.target_x) + center_side * BALL_SPACING

func _outlet_x(index: int) -> float:
	if _outlet_x_positions.size() == 3:
		return _outlet_x_positions[clampi(index, 0, 2)]
	return lerpf(24.0, maxf(24.0, size.x - 24.0), float(clampi(index, 0, 2)) * 0.5)

func _draw_mini_ball(center: Vector2, number: int, radius: float, rotation_angle: float, drawer_offset: Vector2) -> void:
	draw_circle(center + Vector2(1.4, 2.0), radius * 1.08, Color(0, 0, 0, 0.38), true, -1.0, true)
	var diameter := radius * 2.0
	var safe_number := clampi(number, 0, 15)
	var frame_origin := Vector2(
		float(safe_number % DRAWER_BALL_COLUMNS),
		floorf(float(safe_number) / float(DRAWER_BALL_COLUMNS))
	) * DRAWER_BALL_FRAME_SIZE
	# Girar a própria arte torna número e faixa solidários ao rolamento. Ao
	# repousar, a bola conserva a orientação final alcançada.
	draw_set_transform(drawer_offset + center, rotation_angle)
	draw_texture_rect_region(
		DRAWER_BALL_ATLAS,
		Rect2(-Vector2.ONE * radius, Vector2.ONE * diameter),
		Rect2(frame_origin, Vector2.ONE * DRAWER_BALL_FRAME_SIZE),
		Color.WHITE,
		false
	)
	draw_set_transform(drawer_offset)

func ball_visual_kind(number: int) -> StringName:
	return &"stripe" if EightBallRules.is_striped_number(number) else &"solid"
