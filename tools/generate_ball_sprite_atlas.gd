extends SceneTree

const FRAME_COUNT := 64
const FRAME_COLUMNS := 8
const FRAME_SIZE := 64
const BALL_COLUMNS := 4
const BALL_SHEET_SIZE := FRAME_SIZE * FRAME_COLUMNS
const ATLAS_SIZE := BALL_SHEET_SIZE * BALL_COLUMNS
const SAMPLES_PER_AXIS := 3
const OUTPUT_PATH := "res://assets/balls/pool_ball_64f_atlas.png"
const DRAWER_FRAME_SIZE := 128
const DRAWER_COLUMNS := 4
const DRAWER_SAMPLES_PER_AXIS := 4
const DRAWER_ATLAS_SIZE := DRAWER_FRAME_SIZE * DRAWER_COLUMNS
const DRAWER_OUTPUT_PATH := "res://assets/balls/pool_ball_drawer_atlas.png"
const SURFACE_MAP_SIZE := Vector2i(256, 128)
const SURFACE_PADDING := 16
const SURFACE_CELL_SIZE := SURFACE_MAP_SIZE + Vector2i.ONE * SURFACE_PADDING * 2
const SURFACE_COLUMNS := 4
const SURFACE_ATLAS_SIZE := Vector2i(SURFACE_CELL_SIZE.x * SURFACE_COLUMNS, SURFACE_CELL_SIZE.y * SURFACE_COLUMNS)
const SURFACE_OUTPUT_PATH := "res://assets/balls/pool_ball_surface_atlas.png"

const BALL_COLORS: Array[Color] = [
	Color("#f7f4ec"), Color("#f7d047"), Color("#2b70d6"), Color("#dc3d44"),
	Color("#7f43c8"), Color("#f08a31"), Color("#2f9a66"), Color("#77352d"),
	Color("#161a25"), Color("#f7d047"), Color("#2b70d6"), Color("#dc3d44"),
	Color("#7f43c8"), Color("#f08a31"), Color("#2f9a66"), Color("#77352d")
]
const SEGMENTS: Array[String] = ["abcdef", "bc", "abdeg", "abcdg", "bcfg", "acdfg", "acdefg", "abc", "abcdefg", "abcdfg"]

func _init() -> void:
	var output_dir := ProjectSettings.globalize_path("res://assets/balls")
	DirAccess.make_dir_recursive_absolute(output_dir)
	var surface_only := "--surface-only" in OS.get_cmdline_user_args()
	var drawer_only := "--drawer-only" in OS.get_cmdline_user_args()
	if not surface_only and not drawer_only:
		var atlas := Image.create(ATLAS_SIZE, ATLAS_SIZE, false, Image.FORMAT_RGBA8)
		atlas.fill(Color.TRANSPARENT)
		for number in range(16):
			for frame in range(FRAME_COUNT):
				_render_frame(atlas, number, frame)
		var error := atlas.save_png(OUTPUT_PATH)
		if error != OK:
			push_error("Falha ao salvar atlas de bolas: %s" % error_string(error))
			quit(1)
			return
		print("Atlas 2D gerado: %s (%dx%d, %d bolas x %d frames)" % [OUTPUT_PATH, ATLAS_SIZE, ATLAS_SIZE, 16, FRAME_COUNT])
	if not surface_only:
		var drawer_error := _generate_drawer_atlas()
		if drawer_error != OK:
			push_error("Falha ao salvar atlas da gaveta: %s" % error_string(drawer_error))
			quit(1)
			return
	if drawer_only:
		quit()
		return
	var surface_error := _generate_surface_atlas()
	if surface_error != OK:
		push_error("Falha ao salvar atlas esférico: %s" % error_string(surface_error))
		quit(1)
		return
	quit()

func _generate_drawer_atlas() -> Error:
	# A gaveta só exibe uma orientação por bola. Um atlas pequeno e dedicado
	# evita amostrar o atlas animado 2048x2048 comprimido e permite uma fonte
	# 128 px supersampleada com custo de memória muito menor no Android.
	var atlas := Image.create(DRAWER_ATLAS_SIZE, DRAWER_ATLAS_SIZE, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for number in range(16):
		var frame_origin := Vector2i(number % DRAWER_COLUMNS, floori(float(number) / float(DRAWER_COLUMNS))) * DRAWER_FRAME_SIZE
		for pixel_y in range(DRAWER_FRAME_SIZE):
			for pixel_x in range(DRAWER_FRAME_SIZE):
				var accumulated := Color.TRANSPARENT
				for sample_y in range(DRAWER_SAMPLES_PER_AXIS):
					for sample_x in range(DRAWER_SAMPLES_PER_AXIS):
						var sample_offset := Vector2(float(sample_x) + 0.5, float(sample_y) + 0.5) / float(DRAWER_SAMPLES_PER_AXIS)
						accumulated += _shade_sample(number, 0.0, Vector2(pixel_x, pixel_y) + sample_offset, DRAWER_FRAME_SIZE, false)
				accumulated /= float(DRAWER_SAMPLES_PER_AXIS * DRAWER_SAMPLES_PER_AXIS)
				atlas.set_pixelv(frame_origin + Vector2i(pixel_x, pixel_y), accumulated)
	var error := atlas.save_png(DRAWER_OUTPUT_PATH)
	if error == OK:
		print("Atlas da gaveta gerado: %s (%dx%d)" % [DRAWER_OUTPUT_PATH, DRAWER_ATLAS_SIZE, DRAWER_ATLAS_SIZE])
	return error

func _generate_surface_atlas() -> Error:
	var atlas := Image.create(SURFACE_ATLAS_SIZE.x, SURFACE_ATLAS_SIZE.y, false, Image.FORMAT_RGB8)
	for number in range(16):
		var origin := Vector2i(number % SURFACE_COLUMNS, floori(float(number) / float(SURFACE_COLUMNS))) * SURFACE_CELL_SIZE
		for pixel_y in range(SURFACE_CELL_SIZE.y):
			for pixel_x in range(SURFACE_CELL_SIZE.x):
				var accumulated := Color.BLACK
				for sample_y in range(2):
					for sample_x in range(2):
						var padded_pixel := Vector2(pixel_x - SURFACE_PADDING, pixel_y - SURFACE_PADDING) + Vector2(sample_x + 0.5, sample_y + 0.5) * 0.5
						var uv := Vector2(
							fposmod(padded_pixel.x, float(SURFACE_MAP_SIZE.x)) / float(SURFACE_MAP_SIZE.x),
							clampf(padded_pixel.y, 0.0, float(SURFACE_MAP_SIZE.y) - 0.001) / float(SURFACE_MAP_SIZE.y)
						)
						var longitude := (uv.x - 0.5) * TAU
						var latitude := (0.5 - uv.y) * PI
						var latitude_cosine := cos(latitude)
						var surface := Vector3(sin(longitude) * latitude_cosine, sin(latitude), cos(longitude) * latitude_cosine)
						accumulated += _surface_color(number, surface)
				accumulated *= 0.25
				atlas.set_pixelv(origin + Vector2i(pixel_x, pixel_y), accumulated)
	var error := atlas.save_png(SURFACE_OUTPUT_PATH)
	if error == OK:
		print("Atlas esférico gerado: %s (%dx%d)" % [SURFACE_OUTPUT_PATH, SURFACE_ATLAS_SIZE.x, SURFACE_ATLAS_SIZE.y])
	return error

func _render_frame(atlas: Image, number: int, frame: int) -> void:
	var ball_origin := Vector2i((number % BALL_COLUMNS) * BALL_SHEET_SIZE, floori(float(number) / float(BALL_COLUMNS)) * BALL_SHEET_SIZE)
	var frame_origin := ball_origin + Vector2i((frame % FRAME_COLUMNS) * FRAME_SIZE, floori(float(frame) / float(FRAME_COLUMNS)) * FRAME_SIZE)
	var phase := float(frame) * TAU / float(FRAME_COUNT)
	for pixel_y in range(FRAME_SIZE):
		for pixel_x in range(FRAME_SIZE):
			var accumulated := Color.TRANSPARENT
			for sample_y in range(SAMPLES_PER_AXIS):
				for sample_x in range(SAMPLES_PER_AXIS):
					var sample_offset := Vector2(float(sample_x) + 0.5, float(sample_y) + 0.5) / float(SAMPLES_PER_AXIS)
					var local_pixel := Vector2(pixel_x, pixel_y) + sample_offset
					accumulated += _shade_sample(number, phase, local_pixel, FRAME_SIZE, true)
			accumulated /= float(SAMPLES_PER_AXIS * SAMPLES_PER_AXIS)
			atlas.set_pixelv(frame_origin + Vector2i(pixel_x, pixel_y), accumulated)

func _shade_sample(number: int, phase: float, pixel: Vector2, frame_size: int, tilt_paint: bool) -> Color:
	var radius := float(frame_size) * 0.455
	var normalized := (pixel - Vector2.ONE * float(frame_size) * 0.5) / radius
	var radius_squared := normalized.length_squared()
	if radius_squared > 1.0:
		return Color.TRANSPARENT
	var view_normal := Vector3(normalized.x, -normalized.y, sqrt(maxf(0.0, 1.0 - radius_squared)))
	var cosine := cos(phase)
	var sine := sin(phase)
	# Rotação inversa em Y: recupera a coordenada pintada na superfície.
	var surface := Vector3(
		view_normal.x * cosine - view_normal.z * sine,
		view_normal.y,
		view_normal.x * sine + view_normal.z * cosine
	)
	# Cada bola começa com a pintura levemente inclinada em torno do eixo da
	# câmera. Assim faixas e números atravessam a curvatura durante a rolagem,
	# em vez de permanecerem horizontais como a arte de um disco plano.
	var paint_tilt := deg_to_rad(-24.0 + fposmod(float(number * 17), 49.0)) if tilt_paint else 0.0
	var tilt_cosine := cos(paint_tilt)
	var tilt_sine := sin(paint_tilt)
	surface = Vector3(
		surface.x * tilt_cosine - surface.y * tilt_sine,
		surface.x * tilt_sine + surface.y * tilt_cosine,
		surface.z
	)
	var base := _surface_color(number, surface)
	var key := Vector3(-0.48, 0.62, 0.62).normalized()
	var fill := Vector3(0.66, -0.45, 0.60).normalized()
	var diffuse := 0.50 + maxf(0.0, view_normal.dot(key)) * 0.46 + maxf(0.0, view_normal.dot(fill)) * 0.07
	var rim := pow(1.0 - view_normal.z, 2.15) * 0.18
	var shaded := base * (diffuse - rim)
	var highlight := pow(maxf(0.0, view_normal.dot(Vector3(-0.43, 0.56, 0.71).normalized())), 25.0)
	var tight_highlight := pow(maxf(0.0, view_normal.dot(Vector3(-0.52, 0.52, 0.68).normalized())), 105.0)
	shaded = shaded.lerp(Color("#fff8e8"), highlight * 0.42 + tight_highlight * 0.68)
	var cool_rim := pow(maxf(0.0, view_normal.dot(Vector3(0.78, -0.34, 0.52).normalized())), 15.0) * 0.13
	shaded = shaded.lerp(Color("#c9efff"), cool_rim)
	shaded.a = 1.0
	return shaded

func _surface_color(number: int, surface: Vector3) -> Color:
	var ivory := Color("#f2efe7")
	var base := ivory if number == 0 or number >= 9 else BALL_COLORS[number]
	if number >= 9 and absf(surface.y) < 0.34:
		base = BALL_COLORS[number]
	if number == 0:
		return _cue_ball_marking(surface, base)
	var longitude := atan2(surface.x, surface.z)
	var latitude := asin(clampf(surface.y, -1.0, 1.0))
	var patch_longitude := 0.0 if absf(_wrapped_angle(longitude)) <= absf(_wrapped_angle(longitude - PI)) else PI
	var patch_x := _wrapped_angle(longitude - patch_longitude) / 0.56
	var patch_y := latitude / 0.56
	var patch_distance := Vector2(patch_x, patch_y).length()
	if patch_distance > 1.0:
		return base
	if patch_distance > 0.97:
		return Color("#e5e1d8")
	if _digit_ink(number, Vector2(patch_x, patch_y)):
		return Color("#10131a")
	return Color("#fffdf6")

func _cue_ball_marking(surface: Vector3, base: Color) -> Color:
	var longitude := atan2(surface.x, surface.z)
	var latitude := asin(clampf(surface.y, -1.0, 1.0))
	for center_longitude in [0.0, PI]:
		var distance := Vector2(_wrapped_angle(longitude - center_longitude), latitude).length()
		if distance < 0.095:
			return Color("#d9343a")
	return base

func _digit_ink(number: int, point: Vector2) -> bool:
	# Coordenadas do selo: y positivo aponta para cima, como na superfície.
	var digit_point := Vector2(point.x, -point.y)
	if number < 10:
		return _single_digit_ink(number, digit_point / Vector2(0.66, 0.84))
	var tens := floori(float(number) / 10.0)
	var units := number % 10
	return _single_digit_ink(tens, (digit_point - Vector2(-0.29, 0.0)) / Vector2(0.48, 0.75)) or _single_digit_ink(units, (digit_point - Vector2(0.29, 0.0)) / Vector2(0.48, 0.75))

func _single_digit_ink(digit: int, point: Vector2) -> bool:
	var active := SEGMENTS[clampi(digit, 0, 9)]
	const HALF_WIDTH := 0.44
	const HALF_HEIGHT := 0.78
	const THICKNESS := 0.20
	if "a" in active and _inside_segment(point, Vector2(0.0, -HALF_HEIGHT), Vector2(HALF_WIDTH, THICKNESS)):
		return true
	if "g" in active and _inside_segment(point, Vector2.ZERO, Vector2(HALF_WIDTH, THICKNESS)):
		return true
	if "d" in active and _inside_segment(point, Vector2(0.0, HALF_HEIGHT), Vector2(HALF_WIDTH, THICKNESS)):
		return true
	if "f" in active and _inside_segment(point, Vector2(-HALF_WIDTH, -0.39), Vector2(THICKNESS, 0.39)):
		return true
	if "b" in active and _inside_segment(point, Vector2(HALF_WIDTH, -0.39), Vector2(THICKNESS, 0.39)):
		return true
	if "e" in active and _inside_segment(point, Vector2(-HALF_WIDTH, 0.39), Vector2(THICKNESS, 0.39)):
		return true
	return "c" in active and _inside_segment(point, Vector2(HALF_WIDTH, 0.39), Vector2(THICKNESS, 0.39))

func _inside_segment(point: Vector2, center: Vector2, half_size: Vector2) -> bool:
	# Retângulo arredondado em vez de segmentos quadrados: mantém os números
	# legíveis em 24–32 px sem o aspecto serrilhado de um display digital.
	var corner_radius := minf(half_size.x, half_size.y) * 0.82
	var inner_half_size := half_size - Vector2.ONE * corner_radius
	var outside := ((point - center).abs() - inner_half_size).max(Vector2.ZERO)
	return outside.length_squared() <= corner_radius * corner_radius

func _wrapped_angle(angle: float) -> float:
	return fposmod(angle + PI, TAU) - PI
