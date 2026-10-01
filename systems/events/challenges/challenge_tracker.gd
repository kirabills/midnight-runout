class_name EventChallengeTracker
extends RefCounted
## Traduz eventos de gameplay genéricos em progresso, sem conhecer eventos sazonais.

func apply_activity(
	definition: EventDefinition,
	progress: Dictionary,
	activity_type: StringName,
	payload: Dictionary,
) -> Array[Dictionary]:
	var changes: Array[Dictionary] = []
	var values: Dictionary = progress.get("challenge_progress", {})
	var state: Dictionary = progress.get("challenge_state", {})
	for challenge: EventChallenge in definition.challenges:
		if not _matches_filters(challenge, payload):
			continue
		var before := clampi(int(values.get(challenge.challenge_id, 0)), 0, challenge.target)
		var after := _updated_value(challenge, before, state, activity_type, payload)
		after = clampi(after, 0, challenge.target)
		if after == before:
			continue
		values[challenge.challenge_id] = after
		changes.append({
			"challenge_id":challenge.challenge_id,
			"reward_id":challenge.reward_id,
			"before":before,
			"after":after,
			"target":challenge.target,
			"completed":after >= challenge.target,
			"completed_now":before < challenge.target and after >= challenge.target,
		})
	progress["challenge_progress"] = values
	progress["challenge_state"] = state
	return changes

func _updated_value(
	challenge: EventChallenge,
	current: int,
	state: Dictionary,
	activity_type: StringName,
	payload: Dictionary,
) -> int:
	match challenge.type:
		&"matches_played":
			return current + 1 if activity_type == &"match_finished" and bool(payload.get("completed", true)) else current
		&"match_wins":
			return current + 1 if activity_type == &"match_finished" and bool(payload.get("won", false)) else current
		&"balls_pocketed":
			if activity_type == &"match_finished":
				return current + maxi(0, int(payload.get("pocketed", 0)))
			if activity_type == &"ball_pocketed":
				return current + maxi(1, int(payload.get("amount", 1)))
			return current
		&"win_streak":
			if activity_type != &"match_finished":
				return current
			var streak_key := "%s:streak" % challenge.challenge_id
			var streak := int(state.get(streak_key, 0)) + 1 if bool(payload.get("won", false)) else 0
			state[streak_key] = streak
			return maxi(current, streak)
		&"foul_free_wins":
			var foul_free := int(payload.get("fouls", 0)) == 0
			return current + 1 if activity_type == &"match_finished" and bool(payload.get("won", false)) and foul_free else current
		&"mode_completions":
			return current + 1 if activity_type == &"match_finished" and bool(payload.get("completed", true)) else current
		&"boxes_opened":
			return current + maxi(1, int(payload.get("amount", 1))) if activity_type == &"box_opened" else current
		&"score_reached":
			return maxi(current, maxi(0, int(payload.get("score", 0)))) if activity_type in [&"score_changed", &"match_finished"] else current
		_:
			return current

func _matches_filters(challenge: EventChallenge, payload: Dictionary) -> bool:
	var mode_id := String(payload.get("mode_id", ""))
	var expected_mode := String(challenge.metadata.get("mode_id", ""))
	if not expected_mode.is_empty() and mode_id != expected_mode:
		return false
	var allowed_modes: Array = challenge.metadata.get("mode_ids", []) if challenge.metadata.get("mode_ids", []) is Array else []
	if not allowed_modes.is_empty() and not allowed_modes.has(mode_id):
		return false
	if not bool(challenge.metadata.get("online_allowed", true)) and bool(payload.get("online", false)):
		return false
	return true
