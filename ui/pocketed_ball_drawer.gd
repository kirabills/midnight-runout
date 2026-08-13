class_name PocketedBallDrawer
extends Control

const COLORS: Array[Color] = [
	Color.WHITE, Color("#f7d047"), Color("#2b70d6"), Color("#dc3d44"), Color("#7f43c8"),
	Color("#f08a31"), Color("#2f9a66"), Color("#77352d"), Color("#161a25"), Color("#f7d047"),
	Color("#2b70d6"), Color("#dc3d44"), Color("#7f43c8"), Color("#f08a31"), Color("#2f9a66"), Color("#77352d")
]

var _entries: Array[Dictionary] = []
var _pulse: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(maxf(custom_minimum_size.x, 58.0), maxf(custom_minimum_size.y, 120.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(true)
	queue_redraw()

func add_ball(number: int) -> void:
	if number <= 0 or number >= COLORS.size():
		return
	_entries.append({"number":number, "progress":0.0})
	_pulse = 1.0
	queue_redraw()

func clear_balls() -> void:
	_entries.clear()
	queue_redraw()

func remove_ball(number: int) -> void:
	for index in range(_entries.size() - 1, -1, -1):
		if int(_entries[index].number) == number:
			_entries.remove_at(index)
			queue_redraw()
			return

func _process(delta: float) -> void:
	var animating := false
	for entry in _entries:
		var old_progress := float(entry.progress)
		entry.progress = minf(1.0, old_progress + delta * 1.55)
		animating = animating or float(entry.progress) < 1.0
	_pulse = maxf(0.0, _pulse - delta * 2.8)
	if animating or _pulse > 0.0:
		queue_redraw()

func _draw() -> void:
	var tray := StyleBoxFlat.new()
	tray.bg_color = Color(0.035, 0.045, 0.085, 0.94)
	tray.border_color = Color(0.25, 0.83, 0.88, 0.24 + _pulse * 0.28)
	tray.set_border_width_all(1)
	tray.set_corner_radius_all(16)
	tray.shadow_color = Color(0, 0, 0, 0.32)
	tray.shadow_size = 7
	tray.shadow_offset = Vector2(0, 3)
	draw_style_box(tray, Rect2(Vector2.ZERO, size))
	var label_font := ThemeDB.fallback_font
	draw_string(label_font, Vector2(12, 23), "GAVETA", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#6debf0"))
	draw_string(label_font, Vector2(15, 43), "%02d/15" % _entries.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#a9a8bf"))
	draw_line(Vector2(10, 55), Vector2(size.x - 10, 55), Color(1, 1, 1, 0.1), 1.0, true)
	# Trilhos e funil do retorno: a bola entra pela direita e desce pela canaleta.
	draw_line(Vector2(size.x - 2, 62), Vector2(size.x * 0.5 + 8, 62), Color(0, 0, 0, 0.62), 9.0, true)
	draw_line(Vector2(size.x - 2, 60), Vector2(size.x * 0.5 + 8, 60), Color("#566277"), 3.0, true)
	draw_line(Vector2(size.x * 0.5 - 12, 63), Vector2(size.x * 0.5 - 12, size.y - 18), Color("#111725"), 3.0, true)
	draw_line(Vector2(size.x * 0.5 + 12, 63), Vector2(size.x * 0.5 + 12, size.y - 18), Color("#566277"), 3.0, true)
	draw_circle(Vector2(size.x * 0.5, 62), 15.0, Color("#050810"), true, -1.0, true)
	draw_arc(Vector2(size.x * 0.5, 62), 14.0, PI, TAU, 24, Color("#738095"), 2.0, true)
	for index in range(_entries.size()):
		var entry := _entries[index]
		var progress := float(entry.progress)
		var visual := _entry_visual_state(index, progress)
		var center: Vector2 = visual.center
		var ball_scale: float = visual.scale
		if progress < 0.72:
			draw_line(Vector2(center.x, maxf(62.0, center.y - 16.0)), center, Color(COLORS[int(entry.number)], 0.16 * (1.0 - progress)), 5.0, true)
		_draw_mini_ball(center, int(entry.number), 9.5 * ball_scale)

func _entry_visual_state(index: int, progress: float) -> Dictionary:
	# A primeira bola percorre toda a canaleta e repousa no fundo. As seguintes
	# formam a pilha de baixo para cima, como numa gaveta de retorno real.
	var stack_space := maxf(size.y - 88.0, 18.0)
	var stack_step := minf(20.0, stack_space / 15.0)
	var target := Vector2(size.x * 0.5, size.y - 18.0 - index * stack_step)
	# Queda imediata: acelera desde o funil, oscila dentro do trilho e dá um
	# pequeno quique ao chegar. Até a primeira bola percorre um trecho visível.
	var fall_progress := 1.0 - pow(1.0 - progress, 2.35)
	var center := Vector2(
		size.x * 0.5 + sin(progress * PI * 4.0) * (1.0 - progress) * 3.2,
		lerpf(60.0, target.y, fall_progress)
	)
	if progress > 0.80:
		var bounce_progress := (progress - 0.80) / 0.20
		center.y -= sin(bounce_progress * PI) * 5.0 * (1.0 - bounce_progress)
	return {"center":center, "scale":lerpf(1.16, 1.0, progress)}

func _draw_mini_ball(center: Vector2, number: int, radius: float) -> void:
	draw_circle(center + Vector2(1.4, 2.0), radius * 1.08, Color(0, 0, 0, 0.38), true, -1.0, true)
	if number >= 9:
		draw_circle(center, radius, Color("#f5f1e8"), true, -1.0, true)
		draw_arc(center, radius * 0.68, 0, TAU, 24, COLORS[number], radius * 0.58, true)
	else:
		draw_circle(center, radius, COLORS[number].darkened(0.18), true, -1.0, true)
		draw_circle(center - Vector2(0.8, 1.1), radius * 0.9, COLORS[number], true, -1.0, true)
	draw_circle(center, radius * 0.42, Color("#fffdf5"), true, -1.0, true)
	var font := ThemeDB.fallback_font
	var text := str(number)
	var font_size := 8
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, center - text_size * 0.5 + Vector2(0, text_size.y * 0.72), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#11131b"))
	draw_circle(center - Vector2(radius * 0.32, radius * 0.34), radius * 0.13, Color(1, 1, 1, 0.64), true, -1.0, true)
