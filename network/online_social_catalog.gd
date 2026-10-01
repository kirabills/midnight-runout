class_name OnlineSocialCatalog
extends RefCounted

## Catálogo fechado: o protocolo envia somente um byte e nunca transporta texto
## livre. Isso reduz tráfego, evita abuso e mantém a apresentação consistente.

const PHRASES: Array[Dictionary] = [
	{"id": 0, "text": "Boa sorte!"},
	{"id": 1, "text": "Boa jogada!"},
	{"id": 2, "text": "Quase!"},
	{"id": 3, "text": "Sua vez!"},
	{"id": 4, "text": "Foi sorte 😄"},
	{"id": 5, "text": "GG!"},
]

const EMOJIS: Array[Dictionary] = [
	{"id": 32, "text": "👍"},
	{"id": 33, "text": "👏"},
	{"id": 34, "text": "😄"},
	{"id": 35, "text": "😮"},
	{"id": 36, "text": "🔥"},
	{"id": 37, "text": "🎱"},
	{"id": 38, "text": "😂"},
	{"id": 39, "text": "😎"},
	{"id": 40, "text": "🤔"},
	{"id": 41, "text": "😅"},
	{"id": 42, "text": "💪"},
	{"id": 43, "text": "🤝"},
]

static func is_valid(message_id: int) -> bool:
	return not entry(message_id).is_empty()

static func entry(message_id: int) -> Dictionary:
	for value: Dictionary in PHRASES:
		if int(value.id) == message_id:
			return value
	for value: Dictionary in EMOJIS:
		if int(value.id) == message_id:
			return value
	return {}

static func text(message_id: int) -> String:
	return String(entry(message_id).get("text", ""))
