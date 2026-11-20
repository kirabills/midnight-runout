class_name LocalProfileSaveService
extends RefCounted

const CONFLICT_FILE_LIMIT := 12

var base_dir := "user://profile"
var profile_path := ""
var backup_path := ""
var temporary_path := ""
var pending_operations_path := ""
var metadata_path := ""
var confirmed_profile_path := ""

func _init(custom_base_dir: String = "user://profile") -> void:
	base_dir = custom_base_dir.trim_suffix("/")
	profile_path = base_dir.path_join("player_profile.json")
	backup_path = base_dir.path_join("player_profile.backup.json")
	temporary_path = base_dir.path_join("player_profile.tmp")
	pending_operations_path = base_dir.path_join("pending_operations.json")
	metadata_path = base_dir.path_join("save_metadata.json")
	confirmed_profile_path = base_dir.path_join("last_synced_profile.json")
	_prune_conflict_copies(base_dir.path_join("conflicts"))

func ensure_directory() -> bool:
	var absolute_dir := ProjectSettings.globalize_path(base_dir)
	return DirAccess.make_dir_recursive_absolute(absolute_dir) in [OK, ERR_ALREADY_EXISTS]

func reset_test_storage() -> bool:
	if base_dir != "user://profile-tests":
		return false
	var cleared := true
	for path_value: String in [
		profile_path,
		backup_path,
		temporary_path,
		pending_operations_path,
		pending_operations_path + ".backup",
		pending_operations_path + ".tmp",
		pending_operations_path + ".backup.tmp",
		confirmed_profile_path,
		confirmed_profile_path + ".backup",
		confirmed_profile_path + ".tmp",
		confirmed_profile_path + ".backup.tmp",
		metadata_path,
		metadata_path + ".tmp",
		metadata_path + ".backup",
		metadata_path + ".backup.tmp",
		backup_path + ".tmp",
	]:
		if FileAccess.file_exists(path_value):
			cleared = DirAccess.remove_absolute(ProjectSettings.globalize_path(path_value)) == OK and cleared
	var conflict_dir := base_dir.path_join("conflicts")
	var absolute_conflict_dir := ProjectSettings.globalize_path(conflict_dir)
	if DirAccess.dir_exists_absolute(absolute_conflict_dir):
		for file_name: String in DirAccess.get_files_at(absolute_conflict_dir):
			cleared = DirAccess.remove_absolute(absolute_conflict_dir.path_join(file_name)) == OK and cleared
	return cleared

func load_profile() -> Dictionary:
	# A validated temp can be newer than the primary after an interrupted commit.
	var pending := AtomicSaveFile.read(temporary_path, _valid_profile)
	var primary := AtomicSaveFile.read(profile_path, _valid_profile)
	if not pending.is_empty() and (primary.is_empty() or int(pending.metadata.revision) > int(primary.metadata.revision)):
		if save_profile(pending):
			print("[LOCAL_SAVE] RECOVER_TEMP revision=%d" % int(pending.metadata.revision))
		return pending
	for path_value: String in [profile_path, backup_path]:
		var loaded := _read_json_dictionary(path_value)
		if not loaded.is_empty() and bool(PlayerProfile.validate(loaded).ok):
			if path_value == backup_path:
				restore_backup()
			return loaded
	return {}

func save_profile(profile: Dictionary) -> bool:
	if not bool(PlayerProfile.validate(profile).ok) or not ensure_directory():
		return false
	return AtomicSaveFile.write(profile_path, profile, _valid_profile, backup_path, temporary_path)

func _valid_profile(profile: Dictionary) -> bool:
	return bool(PlayerProfile.validate(profile).ok)

func load_confirmed_profile() -> Dictionary:
	var confirmed_revision := int(load_metadata().get("last_synced_revision", -1))
	if confirmed_revision < 0:
		return {}
	# The previous valid profile migrates installations without a sync baseline.
	for path_value: String in [confirmed_profile_path, confirmed_profile_path + ".backup", backup_path, profile_path]:
		var candidate := AtomicSaveFile.read(path_value, _valid_profile)
		if not candidate.is_empty() and int(candidate.metadata.revision) == confirmed_revision:
			return candidate
	return {}

func save_confirmed_profile(profile: Dictionary) -> bool:
	return ensure_directory() and AtomicSaveFile.write(confirmed_profile_path, profile, _valid_profile)

func create_default_profile(installation_id: String, platform_name: String, game_state: Dictionary = {}) -> Dictionary:
	return PlayerProfile.create_default(installation_id, platform_name, game_state)

func validate_profile(profile: Variant) -> Dictionary:
	return PlayerProfile.validate(profile)

func backup_profile() -> bool:
	if AtomicSaveFile.read(profile_path, _valid_profile).is_empty() or not ensure_directory():
		return false
	return DirAccess.copy_absolute(ProjectSettings.globalize_path(profile_path), ProjectSettings.globalize_path(backup_path)) == OK

func restore_backup() -> bool:
	var backup := _read_json_dictionary(backup_path)
	if backup.is_empty() or not bool(PlayerProfile.validate(backup).ok):
		return false
	return save_profile(backup)

func load_metadata() -> Dictionary:
	for path_value: String in [metadata_path, metadata_path + ".tmp", metadata_path + ".backup"]:
		var loaded := _read_json_dictionary(path_value)
		if not loaded.is_empty():
			return loaded
	return {}

func save_metadata(metadata: Dictionary) -> bool:
	return ensure_directory() and _write_verified_json(metadata_path, metadata)

func write_conflict_copy(profile: Dictionary, label: String, conflict_id: String) -> String:
	var conflict_dir := base_dir.path_join("conflicts")
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(conflict_dir)) not in [OK, ERR_ALREADY_EXISTS]:
		return ""
	var safe_label := label if label in ["local", "cloud", "merged"] else "unknown"
	var path_value := conflict_dir.path_join("%s-%s.json" % [conflict_id, safe_label])
	if not _write_verified_json(path_value, profile):
		return ""
	_prune_conflict_copies(conflict_dir)
	return path_value

func _prune_conflict_copies(conflict_dir: String) -> void:
	var absolute_dir := ProjectSettings.globalize_path(conflict_dir)
	if not DirAccess.dir_exists_absolute(absolute_dir):
		return
	var entries: Array[Dictionary] = []
	for file_name: String in DirAccess.get_files_at(absolute_dir):
		if not file_name.ends_with(".json"):
			continue
		var absolute_path := absolute_dir.path_join(file_name)
		entries.append({
			"file_name": file_name,
			"modified": FileAccess.get_modified_time(absolute_path),
		})
	entries.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		var left_modified := int(left.get("modified", 0))
		var right_modified := int(right.get("modified", 0))
		if left_modified == right_modified:
			return String(left.get("file_name", "")) > String(right.get("file_name", ""))
		return left_modified > right_modified
	)
	for index: int in range(CONFLICT_FILE_LIMIT, entries.size()):
		var expired_path := absolute_dir.path_join(String(entries[index].get("file_name", "")))
		DirAccess.remove_absolute(expired_path)

func _read_json_dictionary(path_value: String) -> Dictionary:
	return AtomicSaveFile.read(path_value)

func _write_verified_json(path_value: String, value: Dictionary) -> bool:
	return AtomicSaveFile.write(path_value, value)

func _remove_file(path_value: String) -> void:
	if FileAccess.file_exists(path_value):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path_value))
