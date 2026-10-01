class_name OnlineModeCatalog
extends RefCounted

## Regras competitivas aceitas pelo protocolo online. O transporte EOS e a UI
## consomem este catálogo sem conhecer detalhes da simulação de cada modo.

const DEFAULT_MODE: StringName = &"eight_ball"
const MODES: Array[StringName] = [&"eight_ball", &"mode_61"]

static func is_supported(value: Variant) -> bool:
	return StringName(value) in MODES

static func normalize(value: Variant) -> StringName:
	var mode := StringName(value)
	return mode if mode in MODES else DEFAULT_MODE

static func label(value: Variant) -> String:
	return "MODO 61" if normalize(value) == &"mode_61" else "BOLA 8"

static func description(value: Variant) -> String:
	if normalize(value) == &"mode_61":
		return "Some o valor das bolas. O primeiro jogador a alcançar 61 pontos vence."
	return "Regra clássica: escolha seu grupo e encaçape a bola 8 por último."

static func card_data(value: Variant) -> Dictionary:
	if normalize(value) == &"mode_61":
		return {
			"eyebrow": "CORRIDA DE PONTOS",
			"title": "MODO 61",
			"description": "Cada bola vale seu número. Some pontos e seja o primeiro a chegar a 61.",
			"facts": ["META 61", "VALOR DA BOLA", "SEM GRUPOS"],
			"preview_balls": [15, 14, 12],
			"accent": Color("#e7bd55"),
			"preview_caption": "15 + 14 + 12",
		}
	return {
		"eyebrow": "REGRA CLÁSSICA",
		"title": "BOLA 8",
		"description": "Defina lisas ou listradas e deixe a bola 8 para a tacada final.",
		"facts": ["2 GRUPOS", "BOLA 8 FINAL", "REGRA OFICIAL"],
		"preview_balls": [1, 9, 8],
		"accent": Color("#24df82"),
		"preview_caption": "LISAS • LISTRADAS • 8",
	}
