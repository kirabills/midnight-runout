class_name LocalEventTimeProvider
extends EventTimeProvider

func unix_time() -> int:
	return int(Time.get_unix_time_from_system())

func source_name() -> String:
	return "local_device"
