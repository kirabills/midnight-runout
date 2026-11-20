class_name GameSaveWorker
extends RefCounted
## Only immutable snapshots and RefCounted filesystem services cross the thread.

static func persist(local_save: LocalProfileSaveService, profile: Dictionary, game: Dictionary, paths: Array[String], template: Dictionary, metadata: Dictionary) -> Dictionary:
	var central := not profile.is_empty() and local_save != null
	var profile_candidate := profile
	if central:
		if not PlayerProfile.game_states_equal(Dictionary(profile.get("game_state", {})), game):
			profile_candidate = PlayerProfile.refresh_from_game_state(profile, game, true)
			Dictionary(profile_candidate.get("metadata", {})).merge(metadata, true)
		if not local_save.save_profile(profile_candidate):
			return {"ok":false, "mirror_saved":false}
	var validator := func(candidate: Dictionary) -> bool:
		if not PlayerProfile.matches_shape(candidate, PlayerProfile.GAME_STATE_SHAPE):
			return false
		if not candidate.get("settings") is Dictionary or not PlayerProfile._valid_integer(candidate.get("version"), 1):
			return false
		if int(candidate.version) > int(game.get("version", 17)):
			return false
		for key: Variant in candidate:
			if not template.has(key):
				continue
			var expected: Variant = template[key]
			if expected is Dictionary and not candidate[key] is Dictionary:
				return false
			if expected is Array and not candidate[key] is Array:
				return false
			if expected is int and not PlayerProfile._valid_integer(candidate[key], 0):
				return false
		return true
	var mirror_saved := AtomicSaveFile.write(paths[0], game, validator, paths[1], paths[2])
	return {"ok":central or mirror_saved, "mirror_saved":mirror_saved, "profile":profile_candidate}
