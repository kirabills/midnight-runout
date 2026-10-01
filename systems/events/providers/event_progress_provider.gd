class_name EventProgressProvider
extends RefCounted
## Cache/persistência do progresso. Não pressupõe SaveService, nuvem ou EOS.

func load_root() -> Dictionary:
	return {}

func store_root(_root: Dictionary, _persist: bool = true) -> bool:
	return false

func source_name() -> String:
	return "abstract"
