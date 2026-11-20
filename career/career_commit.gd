class_name CareerCommit
extends RefCounted
## A league result and its rewards become visible only after one durable save.

static func run(career: Node, mutation: Callable) -> Dictionary:
	if bool(career.get("commit_in_progress")):
		return {"ok":false, "reason":"commit_in_progress"}
	career.set("commit_in_progress", true)
	var transaction := _stage(career, mutation)
	var result: Dictionary = transaction.result
	var committed := bool(result.get("ok", false))
	if committed and bool(transaction.persist_flags[0]):
		committed = bool(transaction.save.call("save_now"))
	return _finish(career, transaction, committed)

static func run_async(career: Node, mutation: Callable) -> Dictionary:
	if bool(career.get("commit_in_progress")):
		return {"ok":false, "reason":"commit_in_progress"}
	career.set("commit_in_progress", true)
	var profile := career.get_node_or_null("/root/PlayerProfileManager")
	while profile != null and (bool(profile.get("_sync_in_progress")) or bool(profile.get("_authentication_in_progress"))):
		await career.get_tree().process_frame
	var transaction := _stage(career, mutation)
	var result: Dictionary = transaction.result
	var committed := bool(result.get("ok", false))
	if committed and bool(transaction.persist_flags[0]):
		committed = bool(await transaction.save.call("save_now_async"))
	return _finish(career, transaction, committed)

static func _stage(career: Node, mutation: Callable) -> Dictionary:
	var save: Node = career.get_node("/root/SaveService")
	var participants: Array[Node] = [career]
	var previous_states: Array[Dictionary] = [Dictionary(career.get("state")).duplicate(true)]
	var persist_flags: Array[bool] = []
	var signal_flags: Array[bool] = []
	for manager_name: String in ["ProgressionManager", "CosmeticManager", "MissionManager"]:
		var manager := career.get_node("/root/%s" % manager_name)
		participants.append(manager)
		previous_states.append(Dictionary(manager.get("state")).duplicate(true))
	for manager: Node in participants:
		persist_flags.append(bool(manager.get("persistence_enabled")))
		signal_flags.append(manager.is_blocking_signals())
		manager.set("persistence_enabled", false)
		manager.set_block_signals(true)
	var profile := career.get_node_or_null("/root/PlayerProfileManager")
	var events := career.get_node("/root/EventManager")
	var events_blocked := events.is_blocking_signals()
	events.set_block_signals(true)
	var transaction := {
		"events":events, "events_blocked":events_blocked,
		"save":save, "previous_data":Dictionary(save.get("data")).duplicate(true),
		"participants":participants, "previous_states":previous_states,
		"persist_flags":persist_flags, "signal_flags":signal_flags, "profile":profile,
		"previous_profile":profile.get("current_profile") if profile != null else {},
		"previous_dirty":bool(profile.get("profile_dirty")) if profile != null else false,
		"previous_cloud_dirty":bool(profile.get("cloud_dirty")) if profile != null else false,
	}
	transaction["result"] = mutation.call()
	return transaction

static func _finish(career: Node, transaction: Dictionary, committed: bool) -> Dictionary:
	var result: Dictionary = transaction.result
	var participants: Array[Node] = transaction.participants
	if not committed:
		transaction.save.set("data", transaction.previous_data)
		for index in range(participants.size()):
			participants[index].set("state", transaction.previous_states[index])
			var key: String = ["career", "progression", "cosmetics", "missions"][index]
			Dictionary(transaction.save.get("data"))[key] = participants[index].get("state")
		if transaction.profile != null:
			transaction.profile.set("current_profile", transaction.previous_profile)
			transaction.profile.set("profile_dirty", transaction.previous_dirty)
			transaction.profile.set("cloud_dirty", transaction.previous_cloud_dirty)
		if bool(result.get("ok", false)):
			result = {"ok":false, "reason":"save_failed"}
	for index in range(participants.size()):
		participants[index].set("persistence_enabled", transaction.persist_flags[index])
		participants[index].set_block_signals(transaction.signal_flags[index])
	transaction.events.set_block_signals(transaction.events_blocked)
	career.set("commit_in_progress", false)
	if committed:
		var changes: Array = result.get("event_changes", [])
		for change: Dictionary in changes:
			transaction.events.emit_signal("challenge_progress_changed", String(change.get("event_id", "")), String(change.get("challenge_id", "")))
			if bool(change.get("completed_now", false)):
				transaction.events.emit_signal("challenge_completed", String(change.get("event_id", "")), String(change.get("challenge_id", "")))
				if not String(change.get("reward_id", "")).is_empty():
					transaction.events.emit_signal("reward_available", String(change.get("event_id", "")), String(change.get("reward_id", "")))
		if not changes.is_empty():
			transaction.events.emit_signal("events_changed")
		if participants[2].get("state") != transaction.previous_states[2]:
			participants[2].emit_signal("cosmetics_changed")
		career.emit_signal("career_changed")
		var xp: Dictionary = result.get("xp_result", {})
		if bool(xp.get("ok", false)):
			for level_value: Variant in xp.get("levels_gained", []):
				var level_rewards: Array[Dictionary] = []
				for reward: Dictionary in xp.get("rewards", []):
					if int(reward.get("level", 0)) == int(level_value):
						level_rewards.append(reward.duplicate(true))
				participants[1].emit_signal("level_up", int(level_value), level_rewards)
			for change: Dictionary in xp.get("mission_progress", []):
				if bool(change.get("completed", false)) and int(change.get("before", 0)) < int(change.get("target", 0)):
					participants[3].emit_signal("completed", String(change.get("title", "")), bool(change.get("achievement", false)))
			participants[1].emit_signal("xp_awarded", xp.duplicate(true))
			participants[1].emit_signal("progression_changed", participants[1].call("snapshot"))
			participants[3].emit_signal("changed")
	return result
