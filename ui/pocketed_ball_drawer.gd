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

var _entries: Array[Dictionary] = []
var _pulse: float = 0.0
var _reveal: float = 0.0
var _tray_style := StyleBoxFlat.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	custom_minimum_size = Vector2(maxf(custom_minimum_size.x, 58.0), maxf(custom_minimum_size.y, 120.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_configure_tray_style()
	set_process(true)
	queue_redraw()

func add_ball(number: int) -> void:
	if number <= 0 or number >= COLORS.size():
		return
	for entry: Dictionary in _entries:
		if int(entry.number) == number:
			return
	_entries.append({"number":number, "progress":0.0})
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
			_pulse = 0.7
			set_process(true)
			queue_redraw()
			return

func _process(delta: float) -> void:
	var animating := _reveal < 1.0
	_reveal = minf(1.0, _reveal + delta * 3.8)
	for entry in _entries:
		var old_progress := float(entry.progress)
		entry.progress = minf(1.0, old_progress + delta * 1.55)
		animating = animating or float(entry.progress) < 1.0
	_pulse = maxf(0.0, _pulse - delta * 2.8)
	if animating or _pulse > 0.0:
		queue_redraw()
	else:
		set_process(false)

func _draw() -> void:
	var eased_reveal := 1.0 - pow(1.0 - _reveal, 3.0)
	var drawer_offset := Vector2(-size.x * (1.0 - eased_reveal) * 0.82, 0.0)
	draw_set_transform(drawer_offset)
	_tray_style.border_color = Color("#c99e4e").lerp(Color("#57e8ee"), 0.35 + _pulse * 0.28)
	draw_style_box(_tray_style, Rect2(Vector2.ZERO, size))
	draw_line(Vector2(size.x - 6.0, 16.0), Vector2(size.x - 6.0, size.y - 16.0), Color("#d7aa52"), 2.0, true)
	draw_line(Vector2(size.x - 10.0, 18.0), Vector2(size.x - 10.0, size.y - 18.0), Color(1, 1, 1, 0.10), 1.0, true)
	var label_font := ThemeDB.fallback_font
	draw_string(label_font, Vector2(12, 23), "GAVETA", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#6debf0"))
	draw_string(label_font, Vector2(15, 43), "%02d/15" % _entries.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#a9a8bf"))
	draw_line(Vector2(10, 55), Vector2(size.x - 10, 55), Color(1, 1, 1, 0.1), 1.0, true)
	# Trilhos e funil do retorno: a bola entra pela direita e desce pela canaleta.
	draw_line(Vector2(size.x - 2, 62), Vector2(size.x * 0.5 + 8, 62), Color(0, 0, 0, 0.62), 9.0, true)
	draw_line(Vector2(size.x - 2, 60), Vector2(size.x * 0.5 + 8, 60), Color("#566277"), 3.0, true)
	draw_line(Vector2(size.x * 0.5 - 12, 63), Vector2(size.x * 0.5 - 12, size.y - 6), Color("#111725"), 3.0, true)
	draw_line(Vector2(size.x * 0.5 + 12, 63), Vector2(size.x * 0.5 + 12, size.y - 6), Color("#566277"), 3.0, true)
	draw_circle(Vector2(size.x * 0.5, 62), 15.0, Color("#050810"), true, -1.0, true)
	draw_arc(Vector2(size.x * 0.5, 62), 14.0, PI, TAU, 24, Color("#738095"), 2.0, true)
	for index in range(_entries.size() - 1, -1, -1):
		var entry := _entries[index]
		var progress := float(entry.progress)
		var visual := _entry_visual_state(index, progress)
		var center: Vector2 = visual.center
		var ball_scale: float = visual.scale
		if progress < 0.72:
			draw_line(Vector2(center.x, maxf(62.0, center.y - 16.0)), center, Color(COLORS[int(entry.number)], 0.16 * (1.0 - progress)), 5.0, true)
		_draw_mini_ball(center, int(entry.number), 11.5 * ball_scale)
	draw_set_transform(Vector2.ZERO)

func _configure_tray_style() -> void:
	_tray_style.bg_color = Color(0.025, 0.032, 0.062, 0.97)
	_tray_style.border_color = Color("#8f794d")
	_tray_style.set_border_width_all(2)
	_tray_style.set_corner_radius_all(14)
	_tray_style.corner_detail = 8
	_tray_style.shadow_color = Color(0, 0, 0, 0.38)
	_tray_style.shadow_size = 6
	_tray_style.shadow_offset = Vector2(0, 3)

func _entry_visual_state(index: int, progress: float) -> Dictionary:
	# A primeira bola percorre toda a canaleta e repousa no fundo. As seguintes
	# formam a pilha de baixo para cima, como numa gaveta de retorno real.
	var stack_space := maxf(size.y - 88.0, 18.0)
	var stack_step := minf(20.0, stack_space / 15.0)
	var target := Vector2(size.x * 0.5, size.y - 18.0 - index * stack_step)
	# A bola entra lateralmente como uma gaveta real, encaixa no funil e só então
	# desce pela canaleta. Tudo permanece recortado dentro da coluna reservada.
	var entrance_end := 0.24
	var center: Vector2
	if progress < entrance_end:
		var entrance_progress := progress / entrance_end
		var eased_entrance := 1.0 - pow(1.0 - entrance_progress, 3.0)
		center = Vector2(lerpf(size.x + 12.0, size.x * 0.5, eased_entrance), 60.0 + sin(entrance_progress * PI) * 3.0)
	else:
		var drop_progress := (progress - entrance_end) / (1.0 - entrance_end)
		var fall_progress := 1.0 - pow(1.0 - drop_progress, 2.35)
		center = Vector2(
			size.x * 0.5 + sin(drop_progress * PI * 4.0) * (1.0 - drop_progress) * 3.2,
			lerpf(60.0, target.y, fall_progress)
		)
	if progress > 0.80:
		var bounce_progress := (progress - 0.80) / 0.20
		center.y -= sin(bounce_progress * PI) * 5.0 * (1.0 - bounce_progress)
	return {"center":center, "scale":lerpf(1.16, 1.0, progress)}

func _draw_mini_ball(center: Vector2, number: int, radius: float) -> void:
	draw_circle(center + Vector2(1.4, 2.0), radius * 1.08, Color(0, 0, 0, 0.38), true, -1.0, true)
	var diameter := radius * 2.0
	var safe_number := clampi(number, 0, 15)
	var frame_origin := Vector2(
		float(safe_number % DRAWER_BALL_COLUMNS),
		floorf(float(safe_number) / float(DRAWER_BALL_COLUMNS))
	) * DRAWER_BALL_FRAME_SIZE
	draw_texture_rect_region(
		DRAWER_BALL_ATLAS,
		Rect2(center - Vector2.ONE * radius, Vector2.ONE * diameter),
		Rect2(frame_origin, Vector2.ONE * DRAWER_BALL_FRAME_SIZE),
		Color.WHITE,
		false
	)

func ball_visual_kind(number: int) -> StringName:
	return &"stripe" if EightBallRules.is_striped_number(number) else &"solid"
