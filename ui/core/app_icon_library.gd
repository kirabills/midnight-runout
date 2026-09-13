class_name AppIconLibrary
extends RefCounted

const ICON_ROOT := "res://assets/ui/icons/"

static var _textures: Dictionary = {}

static func texture(icon_id: StringName) -> Texture2D:
	if icon_id == &"":
		return null
	if _textures.has(icon_id):
		return _textures[icon_id] as Texture2D
	var loaded := load(ICON_ROOT + String(icon_id) + ".svg") as Texture2D
	if loaded != null:
		_textures[icon_id] = loaded
	return loaded

static func clean_button_label(value: String) -> String:
	var cleaned := value.replace("‹  ", "").replace("  ›", "").replace("  →", "")
	if cleaned.begins_with("⚡  "):
		cleaned = cleaned.trim_prefix("⚡  ")
	if cleaned in ["Ⅱ", "◀", "▶", "●", "−", "+"]:
		return ""
	return cleaned

static func accessibility_label(value: String) -> String:
	match value:
		"Ⅱ": return "Pausar partida"
		"◀": return "Ajustar mira para a esquerda"
		"▶": return "Ajustar mira para a direita"
		"●": return "Escolher efeito da bola branca"
		"−": return "Diminuir zoom"
		"+": return "Aumentar zoom"
	return clean_button_label(value).replace("\n", ". ")

static func icon_id_for_text(value: String) -> StringName:
	match value:
		"Ⅱ": return &"pause"
		"◀": return &"chevron-left"
		"▶": return &"chevron-right"
		"●": return &"circle-dot"
		"−": return &"zoom-out"
		"+": return &"zoom-in"
	var label := value.to_upper()
	if label == "INÍCIO" or label == "INICIO":
		return &"house"
	if label.begins_with("‹") or "VOLTAR" in label:
		return &"arrow-left"
	if "MENU PRINCIPAL" in label or label == "MENU":
		return &"house"
	if "CONFIGURA" in label or "AJUSTE" in label:
		return &"settings"
	if "CRÉDIT" in label or "CREDIT" in label:
		return &"badge-info"
	if "SAIR" in label or "ABANDONAR" in label:
		return &"x"
	if "FECHAR" in label or "CANCELAR" in label or "AGORA NÃO" in label:
		return &"x"
	if "REINICIAR" in label or "REPETIR" in label or "REVANCHE" in label or "RECOMEÇAR" in label or "NOVA RUN" in label:
		return &"rotate-ccw"
	if "TREIN" in label or "PRÁTICA" in label or "PRATICA" in label:
		return &"graduation-cap"
	if "HISTÓRIA" in label or "HISTORIA" in label or "INVESTIGA" in label or "CAPÍTULO" in label:
		return &"book-open"
	if "TORNEIO" in label:
		return &"trophy"
	if "TROFÉU" in label or "TROFEU" in label or "MEDALHA" in label or "CONQUISTA" in label:
		return &"trophy"
	if "COMPET" in label:
		return &"trophy"
	if "LIGA" in label or "CLASSIFICA" in label:
		return &"chart-no-axes-column-increasing"
	if "CARREIRA" in label:
		return &"chart-no-axes-column-increasing"
	if "RANKING" in label:
		return &"chart-no-axes-column-increasing"
	if "CALENDÁRIO" in label or "CALENDARIO" in label:
		return &"calendar-days"
	if "HISTÓRICO" in label or "HISTORICO" in label:
		return &"history"
	if "MISSÃO" in label or "MISSAO" in label or "MISSÕES" in label or "MISSOES" in label:
		return &"target"
	if "ROLETA" in label:
		return &"rotate-ccw"
	if "EDITAR" in label:
		return &"user-round"
	if "PROGRESS" in label or "PERFIL" in label or "SAVE" in label:
		return &"user-round"
	if "ONLINE" in label or "MULTIJOGADOR" in label or "VERSUS" in label:
		return &"globe"
	if "DESAFIO" in label or "RUN" in label:
		return &"target"
	if "MODOS" in label or "PARTIDA RÁPIDA" in label or "JOGAR NOVAMENTE" in label:
		return &"gamepad-2"
	if "POWER-UP" in label or label.begins_with("⚡"):
		return &"zap"
	if "VISUA" in label:
		return &"palette"
	if "EQUIP" in label or "OFICINA" in label or "TACO" in label:
		return &"wrench"
	if "MOEDA" in label:
		return &"coins"
	if "LOJA" in label or "COMPRAR" in label:
		return &"shopping-cart"
	if "MAPA" in label or "REGI" in label:
		return &"map"
	if "RECOMPENSA" in label:
		return &"gift"
	if "DESBLOQUEAR" in label:
		return &"lock-open"
	if "BLOQUEADO" in label:
		return &"lock"
	if "DEBUG" in label:
		return &"bug"
	if "VALIDAR" in label:
		return &"shield-check"
	if "CENTRALIZAR" in label or "CENTRAR" in label or "CENTER" in label:
		return &"focus"
	if "EFEITO" in label or "SPIN" in label:
		return &"circle-dot"
	if "SALVAR" in label or "CONFIRMAR" in label or "EQUIPAR" in label or "USAR" in label or "ENTENDI" in label or label == "OK":
		return &"check"
	if "CONTINUAR" in label:
		return &"arrow-right"
	if "JOGAR" in label or "INICIAR" in label or "COMEÇAR" in label or "ENTRAR" in label or "ACEITAR" in label or "ENFRENTAR" in label:
		return &"play"
	return &""
