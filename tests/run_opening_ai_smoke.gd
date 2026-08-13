extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var simulation := PoolSimulation.new()
	simulation._opening_player_override = 1
	root.add_child(simulation)
	var saw_visible_draw := simulation._opening_draw_visible
	var saw_revealed_result := false
	var legal_ai_placement := false
	var deadline := Time.get_ticks_msec() + 7000
	while Time.get_ticks_msec() < deadline and not simulation._shot_active:
		await process_frame
		saw_visible_draw = saw_visible_draw or simulation._opening_draw_visible
		saw_revealed_result = saw_revealed_result or simulation._opening_draw_result_revealed
		if not simulation._ai_has_ball_in_hand and not simulation._opening_draw_visible:
			var cue: Variant = simulation._ball_by_number(0)
			legal_ai_placement = cue != null and cue.position.x <= PoolSimulation.HEAD_STRING_X
	var passed := simulation.opening_player == 1 and saw_visible_draw and saw_revealed_result and legal_ai_placement and simulation._shot_active and simulation._maximum_ball_speed() > 40.0
	if passed:
		print("OPENING AI SMOKE: PASS • sorteio apareceu e rival abriu legalmente atrás da linha")
	else:
		push_error("OPENING AI SMOKE: FAIL • rival sorteado não conseguiu executar a abertura")
	var audio_service := root.get_node_or_null("AudioService")
	if audio_service != null:
		audio_service.stop_all()
	simulation.free()
	await create_timer(0.25).timeout
	quit(0 if passed else 1)
