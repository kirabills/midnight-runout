class_name LeagueSeries
extends RefCounted
## Small, serializable checkpoint. No scene references or per-frame processing.

static func create(match_key: String) -> Dictionary:
	return {"match_id":match_key, "frame_index":1, "player_frames":0, "opponent_frames":0,
		"pocketed":0, "actions":0, "duration_msec":0, "duration_seconds":0.0, "metrics":{}}

static func record_frame(session: Dictionary, frame_index: int, won: bool, pocketed: int, context: Dictionary, target: int) -> bool:
	if frame_index != int(session.get("frame_index", 1)):
		return false
	if maxi(int(session.get("player_frames", 0)), int(session.get("opponent_frames", 0))) >= target:
		return false
	var score_key := "player_frames" if won else "opponent_frames"
	session[score_key] = int(session.get(score_key, 0)) + 1
	session["pocketed"] = int(session.get("pocketed", 0)) + maxi(0, pocketed)
	session["actions"] = int(session.get("actions", 0)) + maxi(0, int(context.get("actions", 0)))
	session["duration_msec"] = int(session.get("duration_msec", 0)) + maxi(0, int(context.get("duration_msec", 0)))
	session["duration_seconds"] = float(session.get("duration_seconds", 0.0)) + maxf(0.0, float(context.get("duration_seconds", float(context.get("duration_msec", 0)) / 1000.0)))
	var metrics: Dictionary = session.get("metrics", {})
	for metric: String in MissionMatchTracker.DEFAULT_METRICS:
		var previous := int(metrics.get(metric, 0))
		var current := maxi(0, int(context.get(metric, 0)))
		metrics[metric] = maxi(previous, current) if metric in ["max_run", "max_balls_shot", "max_deficit"] else previous + current
	session["metrics"] = metrics
	session["frame_index"] = frame_index + 1
	return true
