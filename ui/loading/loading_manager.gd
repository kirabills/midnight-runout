class_name GlobalLoadingManager
extends CanvasLayer

signal loading_started(context: StringName)
signal loading_progress_changed(progress: float)
signal loading_finished(context: StringName)

const SHOW_DELAY_MS: int = 90
const DEFAULT_BACKDROP_PATH: String = "res://assets/environments/night_lounge.png"
const CONTEXT_BACKDROP_PATHS: Dictionary = {
	&"default":DEFAULT_BACKDROP_PATH,
	&"club":DEFAULT_BACKDROP_PATH,
	&"shop":"res://assets/environments/club/club_room_shop.png",
	&"bar":"res://assets/environments/club/club_room_bar.png",
	&"competition":DEFAULT_BACKDROP_PATH,
	&"story":DEFAULT_BACKDROP_PATH,
	&"training":"res://assets/environments/club/club_room_training.png",
}
const CONTEXT_DATA: Dictionary = {
	&"default":{"message":"Preparando a mesa...", "tip":"Planeje posição e força antes de cada tacada."},
	&"club":{"message":"Preparando o clube...", "tip":"Clientes fiéis toleram pequenas variações de preço."},
	&"shop":{"message":"Abrindo a loja...", "tip":"Estoque parado prende capital e reduz espaço para novidades."},
	&"bar":{"message":"Preparando o bar...", "tip":"Preço, equipe e variedade influenciam a satisfação do público."},
	&"competition":{"message":"Organizando a competição...", "tip":"Mesas melhores elevam capacidade, prestígio e manutenção."},
	&"story":{"message":"Abrindo um novo capítulo...", "tip":"Suas escolhas alteram relações e oportunidades."},
	&"training":{"message":"Montando o treinamento...", "tip":"Recuperação reduz o impacto de sessões intensas."},
}

@onready var blocker: Control = $Blocker
@onready var backdrop: TextureRect = $Blocker/Backdrop
@onready var title_label: Label = $Blocker/Center/Panel/Margin/Content/Title
@onready var message_label: Label = $Blocker/Center/Panel/Margin/Content/Message
@onready var progress_bar: ProgressBar = $Blocker/Center/Panel/Margin/Content/Progress
@onready var tip_label: Label = $Blocker/Center/Panel/Margin/Content/Tip
@onready var pulse: ColorRect = $Blocker/Center/Panel/Margin/Content/Pulse

var _active_context: StringName = &"default"
var _active_operations: int = 0
var _pulse_tween: Tween
var _fade_tween: Tween
var _preloaded_resources: Dictionary = {}
var _context_backdrops: Dictionary = {}

func _ready() -> void:
	blocker.visible = false
	var default_backdrop: Resource = ResourceLoader.load(DEFAULT_BACKDROP_PATH)
	if default_backdrop is Texture2D:
		var default_texture := default_backdrop as Texture2D
		backdrop.texture = default_texture
		_context_backdrops[&"default"] = default_texture

func load_resource(path: String, context: StringName = &"default") -> Resource:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	if ResourceLoader.has_cached(path):
		return ResourceLoader.load(path)
	var request_error: Error = ResourceLoader.load_threaded_request(path)
	if request_error != OK:
		return null
	_active_operations += 1
	var started_at_ms: int = Time.get_ticks_msec()
	var progress: Array[float] = []
	while true:
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path, progress)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var resource: Resource = ResourceLoader.load_threaded_get(path)
			_cache_context_backdrop(path, resource)
			_finish_operation(context)
			return resource
		if status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_finish_operation(context)
			return null
		if Time.get_ticks_msec() - started_at_ms >= SHOW_DELAY_MS and not blocker.visible:
			_show_overlay(context)
		if blocker.visible:
			var real_progress: float = clampf(progress[0] if not progress.is_empty() else 0.0, 0.0, 1.0)
			progress_bar.value = real_progress * 100.0
			loading_progress_changed.emit(real_progress)
		await get_tree().process_frame
	return null

func transition_to_scene(path: String, context: StringName = &"default") -> bool:
	var resource: Resource = await load_resource(path, context)
	if resource is not PackedScene:
		return false
	var change_error: Error = get_tree().change_scene_to_packed(resource as PackedScene)
	return change_error == OK

func preload_resources(paths: Array[String], context: StringName = &"default") -> Dictionary:
	var pending: Dictionary = {}
	for path: String in paths:
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.has_cached(path):
			var cached_resource: Resource = ResourceLoader.load(path)
			if cached_resource != null:
				_preloaded_resources[path] = cached_resource
			continue
		if ResourceLoader.load_threaded_request(path) == OK:
			pending[path] = 0.0
	if pending.is_empty():
		return _preloaded_resources.duplicate()
	_active_operations += 1
	var started_at_ms: int = Time.get_ticks_msec()
	var requested_count: int = pending.size()
	var completed_count: int = 0
	while not pending.is_empty():
		var completed_paths: Array[String] = []
		var progress_total: float = float(completed_count)
		for path_value: Variant in pending.keys():
			var path: String = String(path_value)
			var progress: Array[float] = []
			var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path, progress)
			var item_progress: float = clampf(progress[0] if not progress.is_empty() else 0.0, 0.0, 1.0)
			pending[path] = item_progress
			progress_total += item_progress
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				var resource: Resource = ResourceLoader.load_threaded_get(path)
				if resource != null:
					_preloaded_resources[path] = resource
					_cache_context_backdrop(path, resource)
				completed_paths.append(path)
			elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				completed_paths.append(path)
		for completed_path: String in completed_paths:
			pending.erase(completed_path)
		completed_count += completed_paths.size()
		if Time.get_ticks_msec() - started_at_ms >= SHOW_DELAY_MS and not blocker.visible:
			_show_overlay(context)
		if blocker.visible:
			var real_progress: float = clampf(progress_total / maxf(1.0, float(requested_count)), 0.0, 1.0)
			progress_bar.value = real_progress * 100.0
			loading_progress_changed.emit(real_progress)
		if not pending.is_empty():
			await get_tree().process_frame
	_finish_operation(context)
	return _preloaded_resources.duplicate()

func set_context_backdrop(texture: Texture2D) -> void:
	if texture != null:
		backdrop.texture = texture

func register_context_backdrop(context: StringName, texture: Texture2D) -> void:
	if texture == null:
		return
	_context_backdrops[context] = texture
	if blocker.visible and _active_context == context:
		backdrop.texture = texture

func is_loading() -> bool:
	return blocker.visible

func show_context_preview(context: StringName) -> void:
	_show_overlay(context)

func _show_overlay(context: StringName) -> void:
	_active_context = context if CONTEXT_DATA.has(context) else &"default"
	_apply_context_backdrop(_active_context)
	var context_data: Dictionary = CONTEXT_DATA[_active_context]
	title_label.text = "MIDNIGHT RUNOUT"
	message_label.text = String(context_data.message)
	tip_label.text = "DICA  •  %s" % String(context_data.tip)
	progress_bar.value = 0.0
	blocker.modulate.a = 0.0
	blocker.visible = true
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(blocker, "modulate:a", 1.0, 0.12)
	_start_pulse()
	loading_started.emit(_active_context)

func _hide_overlay() -> void:
	if not blocker.visible:
		return
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(blocker, "modulate:a", 0.0, 0.08)
	_fade_tween.tween_callback(func() -> void: blocker.visible = false)

func _finish_operation(context: StringName) -> void:
	_active_operations = maxi(0, _active_operations - 1)
	if _active_operations > 0:
		return
	_hide_overlay()
	loading_finished.emit(context)

func _start_pulse() -> void:
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	pulse.modulate.a = 0.30
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(pulse, "modulate:a", 0.92, 0.55).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(pulse, "modulate:a", 0.30, 0.55).set_trans(Tween.TRANS_SINE)

func _apply_context_backdrop(context: StringName) -> void:
	if _context_backdrops.has(context):
		backdrop.texture = _context_backdrops[context]
		return
	var path: String = String(CONTEXT_BACKDROP_PATHS.get(context, DEFAULT_BACKDROP_PATH))
	if ResourceLoader.has_cached(path):
		var cached_resource: Resource = ResourceLoader.load(path)
		if cached_resource is Texture2D:
			register_context_backdrop(context, cached_resource as Texture2D)
			return
	if _context_backdrops.has(&"default"):
		backdrop.texture = _context_backdrops[&"default"]

func _cache_context_backdrop(path: String, resource: Resource) -> void:
	if resource is not Texture2D:
		return
	for context_value: Variant in CONTEXT_BACKDROP_PATHS:
		var context := StringName(context_value)
		if String(CONTEXT_BACKDROP_PATHS[context_value]) == path:
			register_context_backdrop(context, resource as Texture2D)
