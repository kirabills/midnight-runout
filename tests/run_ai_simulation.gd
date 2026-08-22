extends SceneTree

const AIMatchSimulatorScript := preload("res://ai/simulation/ai_match_simulator.gd")

func _init() -> void:
	var requested := 200
	for argument in OS.get_cmdline_user_args():
		if argument.is_valid_int():
			requested = maxi(1, int(argument))
	var report: Dictionary = AIMatchSimulatorScript.new().run_matches(requested)
	var json := JSON.stringify(report, "  ")
	print("AI simulation report: ", json)
	var file := FileAccess.open("res://.tooling/ai_simulation_report.json", FileAccess.WRITE)
	if file != null:
		file.store_string(json)
		file.close()
	var valid := int(report.decisions) > requested and float(report.average_decision_ms) < 75.0 and float(report.foul_rate) < 0.55
	quit(0 if valid else 1)
