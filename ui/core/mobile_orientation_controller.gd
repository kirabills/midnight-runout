extends RefCounted
## Mantém os dois sentidos horizontais mesmo com a rotação do Android bloqueada.

# ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE. O Godot 4.7 traduz seu
# SCREEN_SENSOR_LANDSCAPE para USER_LANDSCAPE (11), que respeita o bloqueio.
const ANDROID_SENSOR_LANDSCAPE: int = 6

func configure() -> void:
	if OS.has_feature("android") and Engine.has_singleton("AndroidRuntime"):
		if apply_android_runtime(Engine.get_singleton("AndroidRuntime")):
			return
	if DisplayServer.has_feature(DisplayServer.FEATURE_ORIENTATION):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)

func apply_android_runtime(android_runtime: Object) -> bool:
	if android_runtime == null:
		return false
	var activity: Object = android_runtime.getActivity()
	if activity == null:
		return false
	# A Activity só pode ser configurada na thread de UI do Android. Reobtemos
	# a Activity a cada retomada, sem sensores extras nem trabalho por frame.
	var apply_orientation: Callable = func() -> void:
		if activity.isFinishing() or activity.isDestroyed():
			return
		if int(activity.getRequestedOrientation()) != ANDROID_SENSOR_LANDSCAPE:
			activity.setRequestedOrientation(ANDROID_SENSOR_LANDSCAPE)
	var runnable: Object = android_runtime.createRunnableFromGodotCallable(apply_orientation)
	if runnable == null:
		return false
	activity.runOnUiThread(runnable)
	return true
