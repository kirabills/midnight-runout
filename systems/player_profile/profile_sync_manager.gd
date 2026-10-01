class_name ProfileSyncManager
extends Node

const SETTINGS_POLICY := preload("res://systems/player_profile/profile_settings_policy.gd")

signal sync_finished(result: Dictionary)
signal conflict_detected(conflict: Dictionary)

var local_save: LocalProfileSaveService
var cloud_save: Node
var transaction_queue: ProfileTransactionQueue
var conflict_resolver := ProfileConflictResolver.new()
var _syncing := false
var _existing_cloud: Dictionary = {}

func configure(local_service: LocalProfileSaveService, cloud_service: Node, queue: ProfileTransactionQueue) -> void:
	local_save = local_service
	cloud_save = cloud_service
	transaction_queue = queue

## [prefer_existing_cloud] is used only immediately after an explicit account
## login. An existing account save is authoritative in that transition; the
## guest snapshot is backed up before it is replaced.
func sync_profile(local_profile: Dictionary, prefer_existing_cloud: bool = false) -> Dictionary:
	if _syncing:
		return {"status":"BUSY", "profile":local_profile}
	if local_save == null or cloud_save == null or transaction_queue == null or not cloud_save.is_available():
		return {"status":"OFFLINE", "profile":local_profile}
	_syncing = true
	var result := await _perform_sync(local_profile, prefer_existing_cloud)
	_syncing = false
	sync_finished.emit(result.duplicate(true))
	return result

func force_upload(profile: Dictionary, status_value: String) -> Dictionary:
	var download: Dictionary = await cloud_save.download_profile()
	if not bool(download.get("ok", false)):
		return {"status":"ERROR", "error":"download_before_force_upload_failed", "profile":profile}
	_existing_cloud = Dictionary(download.get("profile", {})).duplicate(true)
	return await _upload_and_confirm(profile, status_value)

func force_adopt(profile: Dictionary, status_value: String) -> Dictionary:
	return _adopt_cloud(profile, status_value)

func _perform_sync(local_profile: Dictionary, prefer_existing_cloud: bool) -> Dictionary:
	var download: Dictionary = await cloud_save.download_profile()
	_existing_cloud = Dictionary(download.get("profile", {})).duplicate(true)
	if not bool(download.get("ok", false)):
		return {"status":"ERROR", "error":String(download.get("error", "download_failed")), "profile":local_profile}
	if not bool(download.get("exists", false)):
		var initial_status := "UPLOADED_ACCOUNT_INITIAL" if prefer_existing_cloud else "UPLOADED_INITIAL"
		return await _upload_and_confirm(local_profile, initial_status)
	var cloud_profile: Dictionary = download.profile
	if prefer_existing_cloud:
		return _adopt_existing_account_cloud(local_profile, cloud_profile)
	var local_revision := int(local_profile.metadata.get("revision", 0))
	var cloud_revision := int(cloud_profile.metadata.get("revision", 0))
	var sync_metadata := local_save.load_metadata()
	var last_synced_revision := int(sync_metadata.get("last_synced_revision", -1))
	var last_cloud_revision := int(sync_metadata.get("last_cloud_revision", -1))
	var last_common_revision := int(sync_metadata.get("last_common_revision", -1))
	var local_clean := local_revision == last_synced_revision
	var cloud_unchanged := cloud_revision == last_cloud_revision

	var compare_preferences := SETTINGS_POLICY.enabled(local_profile)
	if local_revision == cloud_revision and _sync_payload(local_profile, compare_preferences) == _sync_payload(cloud_profile, compare_preferences):
		return _mark_synced(local_profile, "IN_SYNC")
	if local_revision == 0 and last_synced_revision < 0:
		return _adopt_cloud(cloud_profile, "DOWNLOADED_INITIAL", local_profile)
	# Transaction ancestry is stronger evidence than a revision counter. A client
	# can create harmless local revisions while another device spends coins. The
	# profile containing every known transaction plus additional IDs is the true
	# descendant even when its numeric revision is lower.
	if _strictly_extends_transaction_history(cloud_profile, local_profile):
		return _adopt_cloud(cloud_profile, "DOWNLOADED_NEWER", local_profile)
	if _strictly_extends_transaction_history(local_profile, cloud_profile):
		return await _upload_and_confirm(local_profile, "UPLOADED_NEWER")
	if local_clean and not cloud_unchanged:
		return _adopt_cloud(cloud_profile, "DOWNLOADED", local_profile)
	if cloud_unchanged and not local_clean:
		return await _upload_and_confirm(local_profile, "UPLOADED")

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
	var upload: Dictionary = await cloud_save.upload_profile(SETTINGS_POLICY.upload(synced, _existing_cloud))
	if not bool(upload.get("ok", false)):
		return {"status":"ERROR", "error":"upload_failed", "profile":profile}
	if not local_save.save_profile(synced):
		return {"status":"ERROR", "error":"local_commit_after_upload_failed", "profile":synced}
	var transaction_ids: Array[String] = []
	var applied_ids: Array = synced.metadata.get("applied_transaction_ids", [])
	for transaction: Dictionary in transaction_queue.pending():
		var transaction_id := String(transaction.get("transaction_id", ""))
		if applied_ids.has(transaction_id):
			transaction_ids.append(transaction_id)
	if not transaction_queue.confirm(transaction_ids):
		return {"status":"ERROR", "error":"pending_confirmation_failed", "profile":synced}
	return _mark_synced(synced, status_value)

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
	if not transaction_queue.confirm(pending_transaction_ids):
		return {"status":"ERROR", "error":"guest_pending_archive_failed", "profile":local_profile, "local_backup":local_copy}
	var result := _adopt_cloud(cloud_profile, "DOWNLOADED_ACCOUNT", local_profile)
	result["local_backup"] = local_copy
	result["isolated_guest_operations"] = pending_transaction_ids.size()
	return result

func _adopt_cloud(cloud_profile: Dictionary, status_value: String, local_context: Dictionary = {}) -> Dictionary:
	if local_context.is_empty():
		local_context = local_save.load_profile()
	var adopted := SETTINGS_POLICY.adopt(cloud_profile, local_context)
	var metadata := local_save.load_metadata()
	var local_profile_metadata: Dictionary = local_context.get("metadata", {}) if local_context.get("metadata") is Dictionary else {}
	var installation_id := String(metadata.get("installation_id", local_profile_metadata.get("installation_id", adopted.metadata.get("installation_id", ""))))
	metadata["installation_id"] = installation_id
	adopted.metadata.installation_id = installation_id
	adopted.metadata.device_id = installation_id
	adopted.metadata.platform = String(local_profile_metadata.get("platform", adopted.metadata.get("platform", PlayerProfile.current_platform())))
	if not local_save.save_profile(adopted):
		return {"status":"ERROR", "error":"local_cloud_commit_failed", "profile":cloud_profile}
	var confirmed_ids: Array[String] = []
	var applied_ids: Array = adopted.metadata.get("applied_transaction_ids", [])
	for transaction: Dictionary in transaction_queue.pending():
		var transaction_id := String(transaction.get("transaction_id", ""))
		if applied_ids.has(transaction_id):
			confirmed_ids.append(transaction_id)
	if not transaction_queue.confirm(confirmed_ids):
		return {"status":"ERROR", "error":"cloud_pending_confirmation_failed", "profile":adopted}
	return _mark_synced(adopted, status_value)

func _mark_synced(profile: Dictionary, status_value: String) -> Dictionary:
	var metadata := local_save.load_metadata()
	var revision := int(profile.metadata.get("revision", 0))
	metadata["last_synced_revision"] = revision
	metadata["last_cloud_revision"] = revision
	metadata["last_common_revision"] = revision
	metadata["last_sync"] = int(Time.get_unix_time_from_system())
	local_save.save_metadata(metadata)
	return {"status":status_value, "profile":profile}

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
