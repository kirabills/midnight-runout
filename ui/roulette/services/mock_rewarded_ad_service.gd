class_name MockRewardedAdService
extends RewardedAdService

var scene_tree: SceneTree

func _init(node_host: Node) -> void:
	scene_tree = node_host.get_tree()

func show_rewarded_ad(operation_id: String) -> bool:
	if is_busy or operation_id.is_empty():
		return false
	is_busy = true
	_run_simulation(operation_id)
	return true

func _run_simulation(operation_id: String) -> void:
	_set_state(AdState.LOADING, operation_id)
	await scene_tree.create_timer(0.8).timeout
	_set_state(AdState.AVAILABLE, operation_id)
	await scene_tree.create_timer(0.35).timeout
	_set_state(AdState.STARTED, operation_id)
	await scene_tree.create_timer(RouletteConfig.MOCK_AD_DURATION_SECONDS - 1.15).timeout
	_complete(operation_id)
	is_busy = false
	await scene_tree.create_timer(0.2).timeout
	_set_state(AdState.IDLE, operation_id)
