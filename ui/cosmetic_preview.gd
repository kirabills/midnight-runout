class_name CosmeticPreview
extends TextureRect

const POOL_SIMULATION := preload("res://gameplay/physics/pool_simulation.gd")
const RENDER_SIZE := Vector2i(640, 360)
const MAX_CACHED_PREVIEWS := 12
const POWERUP_ICONS := {
	"ball_in_hand": preload("res://assets/ui/ball_in_hand_glove.png"),
	"precision_line": preload("res://assets/ui/powerups/precision_line.svg"),
	"control_boost": preload("res://assets/ui/powerups/control_boost.svg"),
}

static var _texture_cache: Dictionary = {}
static var _texture_cache_order: Array[String] = []
static var _render_busy := false

var item_data: Dictionary = {}
var _render_revision := 0
var _animated_frames: Array[Texture2D] = []
var _animation_elapsed := 0.0
var _animation_index := 0

func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	_render_revision += 1
	_render_gameplay_preview(_render_revision)

func configure(value: Dictionary) -> void:
	item_data = value.duplicate(true)
	if is_inside_tree():
		_render_revision += 1
		_render_gameplay_preview(_render_revision)

func _render_gameplay_preview(revision: int) -> void:
	if item_data.is_empty():
		return
	if String(item_data.get("category", "")) == "powerup":
		texture = POWERUP_ICONS.get(String(item_data.get("id", ""))) as Texture2D
		return
	var loadout := _preview_loadout()
	var cache_key := _preview_cache_key(loadout)
	var live_effect := _uses_live_effect_preview()
	if live_effect:
		await _start_live_effect_preview(loadout)
		return
	if _texture_cache.has(cache_key):
		texture = _texture_cache[cache_key] as Texture2D
		return
	while _render_busy:
		await get_tree().process_frame
		if revision != _render_revision or not is_inside_tree():
			return
		if _texture_cache.has(cache_key):
			texture = _texture_cache[cache_key] as Texture2D
			return
	_render_busy = true
	var rendered_texture := await _capture_real_gameplay(loadout)
	_render_busy = false
	if rendered_texture != null:
		_store_cached_texture(cache_key, rendered_texture)
		if revision == _render_revision and is_inside_tree():
			texture = rendered_texture

func _store_cached_texture(cache_key: String, rendered_texture: Texture2D) -> void:
	if _texture_cache.has(cache_key):
		_texture_cache_order.erase(cache_key)
	_texture_cache[cache_key] = rendered_texture
	_texture_cache_order.append(cache_key)
	while _texture_cache_order.size() > MAX_CACHED_PREVIEWS:
		var oldest_key: String = _texture_cache_order.pop_front()
		_texture_cache.erase(oldest_key)

func _uses_live_effect_preview() -> bool:
	var category := String(item_data.get("category", ""))
	var visual: Dictionary = item_data.get("visual", {})
	return custom_minimum_size.x >= 240.0 and category in ["shot_effect", "ball_effect", "pocket_effect"] and String(visual.get("effect", "none")) != "none"

func _process(delta: float) -> void:
	if _animated_frames.size() < 2:
		set_process(false)
		return
	_animation_elapsed += delta
	const ANIMATION_FRAME_STEP := 1.0 / 12.0
	if _animation_elapsed < ANIMATION_FRAME_STEP:
		return
	_animation_elapsed = fmod(_animation_elapsed, ANIMATION_FRAME_STEP)
	_animation_index = (_animation_index + 1) % _animated_frames.size()
	texture = _animated_frames[_animation_index]

func _preview_loadout() -> Dictionary:
	var loadout: Dictionary = CosmeticManager.match_loadout().duplicate(true)
	var category := String(item_data.get("category", ""))
	if CosmeticData.DEFAULT_EQUIPPED.has(category):
		loadout[category] = item_data.duplicate(true)
		var ids: Dictionary = loadout.get("ids", {})
		ids[category] = String(item_data.get("id", ""))
		loadout["ids"] = ids
	return loadout

func _preview_cache_key(loadout: Dictionary) -> String:
	var ids: Dictionary = loadout.get("ids", {})
	var ordered_ids: Array[String] = []
	for slot: String in CosmeticData.DEFAULT_EQUIPPED:
		ordered_ids.append(String(ids.get(slot, CosmeticData.DEFAULT_EQUIPPED[slot])))
	return "%s|%s|%s|%s|%s" % [
		String(item_data.get("category", "")),
		String(item_data.get("id", "")),
		String(SaveService.data.get("selected_region", "velvet")),
		String(SaveService.data.get("selected_cue", "aurora")),
		"|".join(PackedStringArray(ordered_ids)),
	]

func _start_live_effect_preview(loadout: Dictionary) -> void:
	var preview_viewport := SubViewport.new()
	preview_viewport.name = "AnimatedGameplayPreviewViewport"
	preview_viewport.size = RENDER_SIZE
	preview_viewport.disable_3d = true
	preview_viewport.transparent_bg = false
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(preview_viewport)

	var backdrop := ColorRect.new()
	backdrop.color = Color("#050b0e")
	backdrop.position = Vector2.ZERO
	backdrop.size = Vector2(RENDER_SIZE)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_viewport.add_child(backdrop)

	var simulation := POOL_SIMULATION.new()
	simulation.name = "AnimatedExactGameplayPreview"
	simulation.configure_mode(&"eight_ball")
	preview_viewport.add_child(simulation)
	await get_tree().process_frame

	var region_id := String(SaveService.data.get("selected_region", "velvet"))
	var cue_id := String(SaveService.data.get("selected_cue", "aurora"))
	var graphics_quality := StringName(SaveService.data.settings.get("graphics", "auto"))
	simulation.configure_content(GameContent.cue(cue_id), GameContent.region(region_id))
	simulation.configure_graphics_quality(graphics_quality)
	simulation.configure_cosmetics(loadout, CosmeticManager.effect_quality(graphics_quality))
	simulation.configure_ai_quality(&"low")
	simulation.set_play_area(Rect2(Vector2(20, 18), Vector2(RENDER_SIZE) - Vector2(40, 36)))
	_prepare_real_match_state(simulation)
	_configure_preview_event(simulation, false)
	simulation.call("_sync_ball_sphere_sprites", true)
	simulation.set_process(false)
	simulation.set_physics_process(false)
	simulation.queue_redraw()

	_animated_frames.clear()
	_animation_index = 0
	_animation_elapsed = 0.0
	for frame_index in range(8):
		if frame_index > 0:
			_advance_preview_effect(simulation, 0.04)
		simulation.queue_redraw()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var frame_image := preview_viewport.get_texture().get_image()
		frame_image = _crop_for_product(frame_image)
		if not frame_image.is_empty():
			_animated_frames.append(ImageTexture.create_from_image(frame_image))
	remove_child(preview_viewport)
	preview_viewport.queue_free()
	if not _animated_frames.is_empty():
		texture = _animated_frames[0]
		set_process(_animated_frames.size() > 1)

func _capture_real_gameplay(loadout: Dictionary) -> Texture2D:
	var preview_viewport := SubViewport.new()
	preview_viewport.name = "GameplayPreviewViewport"
	preview_viewport.size = RENDER_SIZE
	preview_viewport.disable_3d = true
	preview_viewport.transparent_bg = false
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(preview_viewport)

	var backdrop := ColorRect.new()
	backdrop.color = Color("#050b0e")
	backdrop.position = Vector2.ZERO
	backdrop.size = Vector2(RENDER_SIZE)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_viewport.add_child(backdrop)

	var simulation := POOL_SIMULATION.new()
	simulation.name = "ExactGameplayPreview"
	simulation.configure_mode(&"eight_ball")
	preview_viewport.add_child(simulation)
	await get_tree().process_frame

	var region_id := String(SaveService.data.get("selected_region", "velvet"))
	var cue_id := String(SaveService.data.get("selected_cue", "aurora"))
	var graphics_quality := StringName(SaveService.data.settings.get("graphics", "auto"))
	simulation.configure_content(GameContent.cue(cue_id), GameContent.region(region_id))
	simulation.configure_graphics_quality(graphics_quality)
	simulation.configure_cosmetics(loadout, CosmeticManager.effect_quality(graphics_quality))
	simulation.configure_ai_quality(&"low")
	simulation.set_play_area(Rect2(Vector2(20, 18), Vector2(RENDER_SIZE) - Vector2(40, 36)))
	_prepare_real_match_state(simulation)
	_configure_preview_event(simulation)
	simulation.call("_sync_ball_sphere_sprites", true)
	simulation.set_process(false)
	simulation.set_physics_process(false)
	simulation.queue_redraw()

	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := preview_viewport.get_texture().get_image()
	image = _crop_for_product(image)
	var result: ImageTexture
	if not image.is_empty():
		result = ImageTexture.create_from_image(image)
	remove_child(preview_viewport)
	preview_viewport.queue_free()
	return result

func _prepare_real_match_state(simulation: Node) -> void:
	# A partida real começa pela disputa de saída, que exibe apenas a branca.
	# O preview cancela somente essa sequência e restaura a formação oficial;
	# toda a geometria e os materiais continuam vindo do simulador real.
	var current_token := int(simulation.get("_ai_analysis_token"))
	simulation.set("_ai_analysis_token", current_token + 1)
	simulation.set("_lag_active", false)
	simulation.set("_lag_result_visible", false)
	simulation.set("_opening_draw_visible", false)
	simulation.set("_opening_draw_result_revealed", true)
	simulation.set("_opening_placement_active", false)
	if simulation.balls.is_empty():
		return
	var cue_ball: Variant = simulation.balls[0]
	cue_ball.position = Vector2(230.0, 250.0)
	cue_ball.previous_position = cue_ball.position
	simulation.call("_rack_standard")

func _configure_preview_event(simulation: Node, representative_frame: bool = true) -> void:
	var category := String(item_data.get("category", ""))
	var visual: Dictionary = item_data.get("visual", {})
	simulation.set("_opening_draw_visible", false)
	simulation.set("_opening_draw_result_revealed", true)
	simulation.set("_lag_active", false)
	simulation.controls_locked = category != "trajectory"
	match category:
		"balls":
			_arrange_ball_showcase(simulation)
		"shot_effect":
			_arrange_event_balls(simulation, [0, 1], [Vector2(330, 250), Vector2(430, 250)])
			simulation.call("_spawn_cosmetic_effect", visual, Vector2(330, 250), Vector2.RIGHT, 0.34, POOL_SIMULATION.SHOT_COSMETIC_VISUAL_SIZE)
			if representative_frame:
				_advance_preview_effect(simulation, 0.14)
		"ball_effect":
			_arrange_event_balls(simulation, [2, 3], [Vector2(570, 250), Vector2(625, 250)])
			simulation.call("_spawn_cosmetic_effect", visual, Vector2(598, 250), Vector2.RIGHT, 0.26, POOL_SIMULATION.BALL_COSMETIC_VISUAL_MAX_SIZE)
			if representative_frame:
				_advance_preview_effect(simulation, 0.11)
		"pocket_effect":
			_arrange_event_balls(simulation, [8], [Vector2(956, 44)])
			simulation.call("_spawn_cosmetic_effect", visual, Vector2(1000, 0), Vector2.LEFT, 0.48, POOL_SIMULATION.POCKET_COSMETIC_VISUAL_SIZE)
			if representative_frame:
				_advance_preview_effect(simulation, 0.19)
		_:
			pass

func _arrange_ball_showcase(simulation: Node) -> void:
	var showcase_numbers: Array[int] = [1, 2, 3, 8, 9]
	for ball_value: Variant in simulation.balls:
		var ball_number := int(ball_value.number)
		ball_value.pocketed = not showcase_numbers.has(ball_number)
		if ball_value.pocketed:
			continue
		var showcase_index := showcase_numbers.find(ball_number)
		ball_value.position = Vector2(430.0 + float(showcase_index) * 42.0, 235.0 + float(showcase_index % 2) * 30.0)
		ball_value.previous_position = ball_value.position

func _arrange_event_balls(simulation: Node, numbers: Array[int], positions: Array[Vector2]) -> void:
	for ball_value: Variant in simulation.balls:
		var ball_number := int(ball_value.number)
		var event_index := numbers.find(ball_number)
		ball_value.pocketed = event_index < 0
		if event_index < 0:
			continue
		ball_value.position = positions[event_index]
		ball_value.previous_position = ball_value.position

func _advance_preview_effect(simulation: Node, elapsed: float) -> void:
	var effect_pool: Variant = simulation.get("_cosmetic_effect_pool")
	if effect_pool != null:
		effect_pool.call("advance", elapsed)

func _crop_for_product(source: Image) -> Image:
	return source.get_region(_crop_rect_for_product(source.get_size()))

func _crop_rect_for_product(source_size: Vector2i = RENDER_SIZE) -> Rect2i:
	var category := String(item_data.get("category", ""))
	var crop := Rect2i(Vector2i.ZERO, source_size)
	match category:
		"balls":
			crop = Rect2i(250, 119, 150, 84)
		"ball_effect":
			crop = Rect2i(300, 119, 150, 84)
		"shot_effect":
			crop = Rect2i(165, 119, 150, 84)
		"pocket_effect":
			crop = Rect2i(380, 0, 260, 146)
		_:
			pass
	return crop
