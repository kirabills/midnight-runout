class_name ProfilePlatformService
extends RefCounted

func platform_name() -> String:
	return PlayerProfile.current_platform()

func load_or_create_installation_id(local_save: LocalProfileSaveService) -> String:
	var metadata := local_save.load_metadata()
	var installation_id := String(metadata.get("installation_id", ""))
	if not installation_id.is_empty():
		return installation_id
	installation_id = "%s-%s" % [platform_name(), _uuid_v4().to_upper()]
	metadata["installation_id"] = installation_id
	metadata["created_at"] = int(Time.get_unix_time_from_system())
	metadata["platform"] = platform_name()
	local_save.save_metadata(metadata)
	return installation_id

func _uuid_v4() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 0x0F) | 0x40
	bytes[8] = (bytes[8] & 0x3F) | 0x80
	var value := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [value.substr(0, 8), value.substr(8, 4), value.substr(12, 4), value.substr(16, 4), value.substr(20, 12)]
