class_name EventTimeProvider
extends RefCounted
## Fonte de tempo substituível por horário validado de servidor no modo online.

func unix_time() -> int:
	return 0

func source_name() -> String:
	return "abstract"
