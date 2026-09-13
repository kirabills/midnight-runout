class_name CelebrationOverlay
extends Control

var particles: Array[Dictionary] = []
var running := false
var elapsed := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.randomize()
	set_process(false)

func burst() -> void:
	particles.clear()
	elapsed = 0.0
	var particle_count := 34 if OS.has_feature("mobile") else 56
	for index in particle_count:
		particles.append({
			"position": Vector2(size.x * 0.5 + rng.randf_range(-120, 120), size.y * 0.38),
			"velocity": Vector2(rng.randf_range(-360, 360), rng.randf_range(-540, -180)),
			"rotation": rng.randf_range(0, TAU),
			"spin": rng.randf_range(-7, 7),
			"color": [Color("#36d8e8"), Color("#d7a84a"), Color("#7550bd"), Color("#cc4f88")][index % 4]
		})
	running = true
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	for particle in particles:
		particle.velocity.y += 620.0 * delta
		particle.position += particle.velocity * delta
		particle.rotation += particle.spin * delta
	queue_redraw()
	if elapsed > 2.6:
		running = false
		set_process(false)
		particles.clear()
		queue_redraw()

func _draw() -> void:
	for particle in particles:
		var transform := Transform2D(float(particle.rotation), particle.position)
		var shape := PackedVector2Array([
			transform * Vector2(-4, -8), transform * Vector2(4, -8),
			transform * Vector2(4, 8), transform * Vector2(-4, 8)
		])
		draw_colored_polygon(shape, particle.color)
