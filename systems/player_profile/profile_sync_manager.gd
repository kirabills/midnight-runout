class_name ProfileSyncManager
extends Node

const SETTINGS_POLICY := preload("res://systems/player_profile/profile_settings_policy.gd")
const SYNC_ANCESTRY := preload("res://systems/player_profile/profile_sync_ancestry.gd")

signal sync_finished(result: Dictionary)
signal conflict_detected(conflict: Dictionary)

var local_save: LocalProfileSaveService
var cloud_save: Node
var transaction_queue: ProfileTransactionQueue
var conflict_resolver := ProfileConflictResolver.new()
var _syncing := false
var _existing_cloud: Dictionary = {}
var current_profile_provider: Callable
var state := "IDLE"
var operation_id := 0
var _local_at_start: Dictionary = {}
var _confirmed_profile: Dictionary = {}

func configure(local_service: LocalProfileSaveService, cloud_service: Node, queue: ProfileTransactionQueue, confirmed_context: Dictionary = {}) -> void:
	local_save = local_service
	cloud_save = cloud_service
	transaction_queue = queue
	_confirmed_profile = confirmed_context.duplicate(true) if not confirmed_context.is_empty() else local_save.load_confirmed_profile()

## [prefer_existing_cloud] is used only immediately after an explicit account
## login. An existing account save is authoritative in that transition; the
## guest snapshot is backed up before it is replaced.
func sync_profile(local_profile: Dictionary, prefer_existing_cloud: bool = false) -> Dictionary:
	if _syncing:
		return {"status":"BUSY", "profile":local_profile}
	if local_save == null or cloud_save == null or transaction_queue == null or not cloud_save.is_available():
		var offline := {"status":"OFFLINE", "profile":local_profile}
		if cloud_save != null and cloud_save.has_method("unavailability_details"):
			offline.merge(cloud_save.call("unavailability_details"))
		return offline
	_syncing = true
	operation_id += 1
	_local_at_start = local_profile.duplicate(true)
	state = "DOWNLOADING"
	_log("SYNC_START", local_profile)
	var result := await _perform_sync(_local_at_start, prefer_existing_cloud)
	_syncing = false
	state = "RESOLVING_CONFLICT" if String(result.get("status", "")) == "SYNC_CONFLICT" else "IDLE"
	_log(String(result.get("status", "ERROR")), Dictionary(result.get("profile", local_profile)))
	sync_finished.emit(result.duplicate(true))
	return result

func force_upload(profile: Dictionary, status_value: String) -> Dictionary:
	if _syncing or cloud_save == null or not cloud_save.is_available():
		return {"status":"BUSY", "profile":_latest(profile)}
	_syncing = true
	operation_id += 1
	_local_at_start = profile.duplicate(true)
	var result := await _force_upload(profile.duplicate(true), status_value)
	_syncing = false
	state = "IDLE"
	return result

func _force_upload(profile: Dictionary, status_value: String) -> Dictionary:
	var download: Dictionary = await cloud_save.download_profile()
	if not bool(download.get("ok", false)):
		return {"status":"ERROR", "error":"download_before_force_upload_failed", "profile":profile}
	_existing_cloud = Dictionary(download.get("profile", {})).duplicate(true)
	if not _existing_cloud.is_empty() and not bool(PlayerProfile.validate(_existing_cloud).ok):
		return {"status":"ERROR", "error":"invalid_cloud_profile", "retryable":false, "profile":_latest(profile)}
	var chosen := _latest(profile).duplicate(true)
	if not _existing_cloud.is_empty():
		var copy_path := local_save.write_conflict_copy(_existing_cloud, "cloud", "resolved-%d" % Time.get_ticks_usec())
		if copy_path.is_empty():
			return {"status":"ERROR", "error":"conflict_backup_failed", "retryable":false, "profile":chosen}
		chosen.metadata.revision = maxi(int(chosen.metadata.revision), int(_existing_cloud.metadata.revision)) + 1
	# Persist the explicitly chosen revision before sending it.
	if not local_save.save_profile(chosen):
		return {"status":"ERROR", "error":"local_commit_failed", "retryable":false, "profile":_latest(profile)}
	var result := await _upload_and_confirm(chosen, status_value)
	var current := _latest(profile)
	if String(result.get("status", "")) == "ERROR" and (_unchanged(_local_at_start, current) or _unchanged(chosen, current)):
		result["profile"] = chosen
		result["local_committed"] = true
	return result

func force_adopt(profile: Dictionary, status_value: String) -> Dictionary:
	if _syncing:
		return {"status":"BUSY"}
	return _adopt_cloud(profile, status_value)

func resolve_with_cloud(local_profile: Dictionary) -> Dictionary:
	if _syncing or cloud_save == null or not cloud_save.is_available():
		return {"status":"BUSY", "profile":_latest(local_profile)}
	_syncing = true
	operation_id += 1
	_local_at_start = local_profile.duplicate(true)
	var download: Dictionary = await cloud_save.download_profile()
	var result := {"status":"ERROR", "error":"download_failed", "profile":_latest(local_profile)}
	if bool(download.get("ok", false)) and bool(download.get("exists", false)):
		if _unchanged(_local_at_start, _latest(local_profile)):
			var backup := local_save.write_conflict_copy(_latest(local_profile), "local", "resolved-%d" % Time.get_ticks_usec())
			if not backup.is_empty():
				result = _adopt_cloud(download.profile, "RESOLVED_CLOUD", _latest(local_profile))
		else:
			result = {"status":"LOCAL_CHANGED", "profile":_latest(local_profile)}
	_syncing = false
	state = "IDLE"
	return result

func _perform_sync(local_profile: Dictionary, prefer_existing_cloud: bool) -> Dictionary:
	var download: Dictionary = await cloud_save.download_profile()
	_existing_cloud = Dictionary(download.get("profile", {})).duplicate(true)
	if not bool(download.get("ok", false)):
		return {"status":"ERROR", "error":String(download.get("error", "download_failed")), "retryable":bool(download.get("retryable", true)), "result_code":download.get("result_code", -1), "profile":_latest(local_profile)}
	# Read the active revision again after every network wait.
	var current := _latest(local_profile)
	if not _unchanged(local_profile, current):
		prefer_existing_cloud = false
	local_profile = current.duplicate(true)
	if not bool(download.get("exists", false)):
		var initial_status := "UPLOADED_ACCOUNT_INITIAL" if prefer_existing_cloud else "UPLOADED_INITIAL"
		return await _upload_and_confirm(local_profile, initial_status)
	var cloud_profile: Dictionary = download.profile
	if not bool(PlayerProfile.validate(cloud_profile).ok):
		return {"status":"ERROR", "error":"invalid_cloud_profile", "retryable":false, "profile":local_profile}
	if not conflict_resolver._same_player(local_profile, cloud_profile):
		return {"status":"ERROR", "error":"cloud_identity_mismatch", "retryable":false, "profile":local_profile}
	if prefer_existing_cloud:
		return _adopt_existing_account_cloud(local_profile, cloud_profile)
	var local_revision := int(local_profile.metadata.get("revision", 0))
	var cloud_revision := int(cloud_profile.metadata.get("revision", 0))
	var sync_metadata := local_save.load_metadata()
	var last_synced_revision := int(sync_metadata.get("last_synced_revision", -1))
	var last_cloud_revision := int(sync_metadata.get("last_cloud_revision", -1))
	var last_common_revision := int(sync_metadata.get("last_common_revision", -1))
	if _confirmed_profile.is_empty():
		_confirmed_profile = local_save.load_confirmed_profile()
	var local_clean := local_revision == last_synced_revision
	var cloud_unchanged := cloud_revision == last_cloud_revision
	var compare_preferences := SETTINGS_POLICY.enabled(local_profile)
	if sync_metadata.has("last_synced_fingerprint"):
		local_clean = local_clean and String(sync_metadata.last_synced_fingerprint) == _fingerprint(local_profile, compare_preferences)
	if sync_metadata.has("last_cloud_fingerprint"):
		cloud_unchanged = cloud_unchanged and String(sync_metadata.last_cloud_fingerprint) == _fingerprint(cloud_profile, compare_preferences)
	_log("COMPARE cloud_revision=%d local_clean=%s cloud_unchanged=%s" % [cloud_revision, local_clean, cloud_unchanged], local_profile)

	if local_revision == cloud_revision and _sync_payload(local_profile, compare_preferences) == _sync_payload(cloud_profile, compare_preferences):
		return _mark_synced(local_profile, "IN_SYNC")
	if local_revision == 0 and last_synced_revision < 0:
		return _adopt_cloud(cloud_profile, "DOWNLOADED_INITIAL", local_profile)
	if not local_clean and cloud_revision > local_revision and _strictly_extends_transaction_history(cloud_profile, local_profile) and _unchanged(_local_at_start, local_profile):
		var base_matches := not _confirmed_profile.is_empty() and int(_confirmed_profile.metadata.revision) == last_synced_revision
		if base_matches and sync_metadata.has("last_synced_fingerprint"):
			base_matches = String(sync_metadata.last_synced_fingerprint) == _fingerprint(_confirmed_profile, compare_preferences)
		var includes_local_changes := base_matches and SYNC_ANCESTRY.includes_local_changes(_confirmed_profile, local_profile, cloud_profile, compare_preferences)
		if includes_local_changes:
			_log("CLOUD_INCLUDES_LOCAL_CHANGES", local_profile)
			return _adopt_cloud(cloud_profile, "DOWNLOADED_NEWER", local_profile)
	# Transaction ancestry supports a newer revision; it never authorizes an
	# automatic rollback to a lower remote revision.
	if cloud_revision > local_revision and local_clean and _strictly_extends_transaction_history(cloud_profile, local_profile) and _unchanged(_local_at_start, local_profile):
		return _adopt_cloud(cloud_profile, "DOWNLOADED_NEWER", local_profile)
	if local_revision > cloud_revision and _strictly_extends_transaction_history(local_profile, cloud_profile):
		return await _upload_and_confirm(local_profile, "UPLOADED_NEWER")
	if local_clean and not cloud_unchanged and cloud_revision > local_revision:
		return _adopt_cloud(cloud_profile, "DOWNLOADED", local_profile)
	if cloud_unchanged and not local_clean:
		return await _upload_and_confirm(local_profile, "UPLOADED")
	if local_clean and cloud_revision < local_revision and not _strictly_extends_transaction_history(cloud_profile, local_profile):
		return await _upload_and_confirm(local_profile, "UPLOADED_NEWER")

	var resolution := conflict_resolver.resolve(local_profile, cloud_profile, last_common_revision)
	if String(resolution.get("status", "")) == "MERGED":
		return await _upload_and_confirm(resolution.profile, "MERGED")
	var conflict_id := "%d-%d-%d" % [Time.get_unix_time_from_system(), local_revision, cloud_revision]
	var local_copy := local_save.write_conflict_copy(local_profile, "local", conflict_id)
	var cloud_copy := local_save.write_conflict_copy(cloud_profile, "cloud", conflict_id)
	resolution["conflict_id"] = conflict_id
	resolution["local_copy"] = local_copy
	resolution["cloud_copy"] = cloud_copy
	resolution["profile"] = local_profile
	conflict_detected.emit(resolution.duplicate(true))
	return resolution

func _upload_and_confirm(profile: Dictionary, status_value: String) -> Dictionary:
	var synced := profile.duplicate(true)
	synced.metadata.last_sync = int(Time.get_unix_time_from_system())
	var outgoing := SETTINGS_POLICY.upload(synced, _existing_cloud)
	var before_upload := _latest(profile)
	state = "UPLOADING"
	_log("UPLOAD_START", synced)
	var upload: Dictionary = await cloud_save.upload_profile(outgoing)
	if not bool(upload.get("ok", false)):
		return {"status":"ERROR", "error":String(upload.get("error", "upload_failed")), "result_code":upload.get("result_code", -1), "retryable":bool(upload.get("retryable", true)), "profile":_latest(profile)}
	var current := _latest(profile)
	var changed_during_upload := not _unchanged(before_upload, current)
	if not changed_during_upload and not local_save.save_profile(synced):
		return {"status":"ERROR", "error":"local_commit_after_upload_failed", "retryable":false, "profile":current}
	var transaction_ids: Array[String] = []
	var applied_ids: Array = synced.metadata.get("applied_transaction_ids", [])
	for transaction: Dictionary in transaction_queue.pending():
		var transaction_id := String(transaction.get("transaction_id", ""))
		if applied_ids.has(transaction_id):
			transaction_ids.append(transaction_id)
	if not transaction_queue.confirm(transaction_ids):
		return {"status":"ERROR", "error":"pending_confirmation_failed", "retryable":false, "profile":current if changed_during_upload else synced, "local_committed":not changed_during_upload, "apply_game_state":not changed_during_upload}
	_existing_cloud = outgoing
	var confirmed := _mark_synced(synced, status_value)
	if String(confirmed.get("status", "")) == "ERROR" and not changed_during_upload:
		confirmed["profile"] = synced
		confirmed["local_committed"] = true
		confirmed["apply_game_state"] = true
	if changed_during_upload:
		confirmed["profile"] = current
		confirmed["cloud_dirty"] = true
		_log("UPLOAD_SUCCESS pending_revision=%d" % int(current.metadata.revision), synced)
	return confirmed

func _adopt_existing_account_cloud(local_profile: Dictionary, cloud_profile: Dictionary) -> Dictionary:
	# Never let a fresh/guest revision overwrite an established account merely
	# because both identities reused the same local synchronization metadata.
	var conflict_id := "account-login-%d-%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	var local_copy := local_save.write_conflict_copy(local_profile, "local", conflict_id)
	if local_copy.is_empty():
		return {"status":"ERROR", "error":"local_backup_before_account_download_failed", "profile":local_profile}
	var pending_transaction_ids: Array[String] = []
	for transaction: Dictionary in transaction_queue.pending():
		var transaction_id := String(transaction.get("transaction_id", ""))
		if not transaction_id.is_empty():
			pending_transaction_ids.append(transaction_id)
	# The local profile journals isolated guest IDs before the queue is changed.
	# A crash between these two files cannot replay guest rewards into the account.
	var result := _adopt_cloud(cloud_profile, "DOWNLOADED_ACCOUNT", local_profile, pending_transaction_ids)
	result["local_backup"] = local_copy
	result["isolated_guest_operations"] = pending_transaction_ids.size()
	return result

func _adopt_cloud(cloud_profile: Dictionary, status_value: String, local_context: Dictionary = {}, isolated_ids: Array[String] = []) -> Dictionary:
	if not bool(PlayerProfile.validate(cloud_profile).ok):
		return {"status":"ERROR", "error":"invalid_cloud_profile", "retryable":false, "profile":_latest(local_context)}
	if local_context.is_empty():
		local_context = local_save.load_profile()
	var adopted := SETTINGS_POLICY.adopt(cloud_profile, local_context)
	var isolated: Array = Array(Dictionary(local_context.get("metadata", {})).get("isolated_transaction_ids", [])).duplicate()
	for transaction_id: String in isolated_ids:
		if not isolated.has(transaction_id):
			isolated.append(transaction_id)
	if not isolated.is_empty():
		adopted.metadata["isolated_transaction_ids"] = isolated
	var metadata := local_save.load_metadata()
	var local_profile_metadata: Dictionary = local_context.get("metadata", {}) if local_context.get("metadata") is Dictionary else {}
	var installation_id := String(metadata.get("installation_id", local_profile_metadata.get("installation_id", adopted.metadata.get("installation_id", ""))))
	metadata["installation_id"] = installation_id
	adopted.metadata.installation_id = installation_id
	adopted.metadata.device_id = installation_id
	adopted.metadata.platform = String(local_profile_metadata.get("platform", adopted.metadata.get("platform", PlayerProfile.current_platform())))
	if not local_save.save_profile(adopted):
		return {"status":"ERROR", "error":"local_cloud_commit_failed", "retryable":false, "profile":local_context}
	var confirmed_ids: Array[String] = []
	var applied_ids: Array = adopted.metadata.get("applied_transaction_ids", [])
	for transaction: Dictionary in transaction_queue.pending():
		var transaction_id := String(transaction.get("transaction_id", ""))
		if applied_ids.has(transaction_id) or isolated.has(transaction_id):
			confirmed_ids.append(transaction_id)
	if not transaction_queue.confirm(confirmed_ids):
		return {"status":"ERROR", "error":"cloud_pending_confirmation_failed", "retryable":false, "profile":adopted, "local_committed":true, "apply_game_state":true}
	_existing_cloud = cloud_profile
	var result := _mark_synced(adopted, status_value)
	if String(result.get("status", "")) == "ERROR":
		result["profile"] = adopted
		result["local_committed"] = true
		result["apply_game_state"] = true
	return result

func _mark_synced(profile: Dictionary, status_value: String) -> Dictionary:
	if not local_save.save_confirmed_profile(profile):
		return {"status":"ERROR", "error":"confirmed_profile_commit_failed", "retryable":false, "profile":_latest(profile)}
	var metadata := local_save.load_metadata()
	var revision := int(profile.metadata.get("revision", 0))
	metadata["last_synced_revision"] = revision
	metadata["last_cloud_revision"] = revision
	metadata["last_common_revision"] = revision
	metadata["last_sync"] = int(Time.get_unix_time_from_system())
	metadata["last_synced_fingerprint"] = _fingerprint(profile, SETTINGS_POLICY.enabled(profile))
	metadata["last_cloud_fingerprint"] = _fingerprint(_existing_cloud if not _existing_cloud.is_empty() else profile, SETTINGS_POLICY.enabled(profile))
	if not local_save.save_metadata(metadata):
		return {"status":"ERROR", "error":"sync_metadata_commit_failed", "retryable":false, "profile":_latest(profile)}
	_confirmed_profile = profile.duplicate(true)
	return {"status":status_value, "profile":profile, "cloud_dirty":false, "confirmed_revision":revision}

func _latest(fallback: Dictionary) -> Dictionary:
	if current_profile_provider.is_valid():
		return Dictionary(current_profile_provider.call()).duplicate(true)
	var stored := local_save.load_profile() if local_save != null else {}
	return stored if not stored.is_empty() else fallback.duplicate(true)

func _unchanged(left: Dictionary, right: Dictionary) -> bool:
	# A delayed account callback can refresh last_login during the PDS query.
	# It is session bookkeeping; all gameplay, transaction IDs and revisions
	# remain part of the comparison that protects edits made during the wait.
	var left_progress := left.duplicate()
	var right_progress := right.duplicate()
	var left_identity := Dictionary(left.get("identity", {})).duplicate()
	var right_identity := Dictionary(right.get("identity", {})).duplicate()
	left_identity.erase("last_login")
	right_identity.erase("last_login")
	left_progress["identity"] = left_identity
	right_progress["identity"] = right_identity
	return PlayerProfile.semantically_equal(left_progress, right_progress)

func _fingerprint(profile: Dictionary, compare_preferences: bool) -> String:
	return JSON.stringify(_sync_payload(profile, compare_preferences), "", true, true).sha256_text()

func _log(event: String, profile: Dictionary) -> void:
	print("[CLOUD_SAVE] operation_id=%d state=%s revision=%d %s" % [operation_id, state, int(Dictionary(profile.get("metadata", {})).get("revision", -1)), event])

func _sync_payload(profile: Dictionary, compare_preferences: bool = true) -> Dictionary:
	var comparable := SETTINGS_POLICY.comparable(profile, compare_preferences)
	comparable.metadata.last_sync = 0
	comparable.metadata.installation_id = ""
	comparable.metadata.device_id = ""
	comparable.metadata.platform = ""
	comparable.identity.last_login = 0
	comparable.identity.login_provider = ""
	# EOS JSON decoding represents every number as float, while the local save
	# keeps many values as int. Normalize only integral floats so 567683 and
	# 567683.0 remain the same profile without changing real fractional values.
	return Dictionary(PlayerProfile.normalized_value(comparable))

func _strictly_extends_transaction_history(descendant_profile: Dictionary, ancestor_profile: Dictionary) -> bool:
	var descendant_ids: Array = Dictionary(descendant_profile.get("metadata", {})).get("applied_transaction_ids", [])
	var ancestor_ids: Array = Dictionary(ancestor_profile.get("metadata", {})).get("applied_transaction_ids", [])
	if ancestor_ids.is_empty() or descendant_ids.size() <= ancestor_ids.size():
		return false
	for transaction_id: Variant in ancestor_ids:
		if not descendant_ids.has(transaction_id):
			return false
	return true
