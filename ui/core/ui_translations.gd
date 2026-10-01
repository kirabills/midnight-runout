class_name UiTranslations
extends RefCounted

# Literal UI strings also serve as translation keys for Controls constructed
# outside the shared factories. Formatting is resolved only on UI events.
const ROWS: Array[Array] = [
	["CONFIGURAÇÕES", "SETTINGS", "CONFIGURACIÓN"],
	["PERSONALIZE SUA EXPERIÊNCIA", "PERSONALIZE YOUR EXPERIENCE", "PERSONALIZA TU EXPERIENCIA"],
	["JOGUE DO SEU JEITO", "PLAY YOUR WAY", "JUEGA A TU MANERA"],
	["╱   JOGUE DO SEU JEITO", "╱   PLAY YOUR WAY", "╱   JUEGA A TU MANERA"],
	["GERAL", "GENERAL", "GENERAL"],
	["Idioma e preferências", "Language and preferences", "Idioma y preferencias"],
	["CONTROLES", "CONTROLS", "CONTROLES"],
	["Jogabilidade e vibração", "Gameplay and vibration", "Jugabilidad y vibración"],
	["GRÁFICOS", "GRAPHICS", "GRÁFICOS"],
	["Qualidade e desempenho", "Quality and performance", "Calidad y rendimiento"],
	["ÁUDIO", "AUDIO", "AUDIO"],
	["Música e efeitos", "Music and effects", "Música y efectos"],
	["INTERFACE", "INTERFACE", "INTERFAZ"],
	["Mira e texto", "Aim and text", "Puntería y texto"],
	["SOBRE", "ABOUT", "ACERCA DE"],
	["Créditos e informações", "Credits and information", "Créditos e información"],
	["Idioma e preferências básicas do jogo", "Language and basic game preferences", "Idioma y preferencias básicas del juego"],
	["Ajustes de mira e resposta dos controles", "Aim and control response settings", "Ajustes de puntería y respuesta de controles"],
	["Resposta, precisão e feedback dos controles", "Control response, precision and feedback", "Respuesta, precisión y respuesta de controles"],
	["Qualidade visual equilibrada para seu aparelho", "Balanced visual quality for your device", "Calidad visual equilibrada para tu dispositivo"],
	["Música, mesa e respostas da interface", "Music, table sounds and interface feedback", "Música, sonidos de mesa y respuesta de interfaz"],
	["Legibilidade, mira e feedback visual", "Readability, aiming and visual feedback", "Legibilidad, puntería y respuesta visual"],
	["Créditos, versão e informações do jogo", "Credits, version and game information", "Créditos, versión e información del juego"],
	["IDIOMA", "LANGUAGE", "IDIOMA"],
	["Selecione o idioma do jogo", "Select the game language", "Selecciona el idioma del juego"],
	["ESQUEMA DE CONTROLE", "CONTROL SCHEME", "ESQUEMA DE CONTROL"],
	["Escolha o estilo de controle", "Choose the control style", "Elige el estilo de control"],
	["Simplificado", "Simplified", "Simplificado"],
	["Mais fácil e intuitivo", "Easier and intuitive", "Más fácil e intuitivo"],
	["Avançado", "Advanced", "Avanzado"],
	["Mais precisão e controle", "More precision and control", "Más precisión y control"],
	["Simplificado prioriza resposta rápida; avançado amplia o ajuste fino", "Simplified prioritizes quick response; advanced improves fine adjustment", "Simplificado prioriza respuesta rápida; avanzado mejora el ajuste fino"],
	["SENSIBILIDADE DA MIRA", "AIM SENSITIVITY", "SENSIBILIDAD DE PUNTERÍA"],
	["Ajuste a velocidade do arrasto horizontal", "Adjust horizontal drag speed", "Ajusta la velocidad del arrastre horizontal"],
	["Precisa", "Precise", "Precisa"],
	["Equilibrada", "Balanced", "Equilibrada"],
	["Rápida", "Fast", "Rápida"],
	["VIBRAÇÃO", "VIBRATION", "VIBRACIÓN"],
	["Feedback tátil no dispositivo", "Haptic feedback on the device", "Respuesta háptica del dispositivo"],
	["Reduzida", "Reduced", "Reducida"],
	["Ativada", "Enabled", "Activada"],
	["Desativada", "Disabled", "Desactivada"],
	["NOTIFICAÇÕES DO JOGO", "GAME NOTIFICATIONS", "NOTIFICACIONES DEL JUEGO"],
	["Avisos dentro do jogo de missões, conquistas e eventos", "In-game notices for missions, achievements and events", "Avisos dentro del juego de misiones, logros y eventos"],
	["SALVAR CONFIGURAÇÕES NA NUVEM", "SAVE SETTINGS TO CLOUD", "GUARDAR AJUSTES EN LA NUBE"],
	["Sincroniza preferências entre aparelhos; o progresso sempre é salvo", "Sync preferences between devices; progress is always saved", "Sincroniza preferencias entre dispositivos; el progreso siempre se guarda"],
	["Conecte uma conta Google ou Epic para sincronizar preferências", "Connect a Google or Epic account to sync preferences", "Conecta una cuenta Google o Epic para sincronizar preferencias"],
	["ASSISTÊNCIA DE MIRA", "AIM ASSISTANCE", "AYUDA DE PUNTERÍA"],
	["Mostra contato, trajetória e desvio previstos", "Shows predicted contact, trajectory and deflection", "Muestra contacto, trayectoria y desvío previstos"],
	["QUALIDADE GRÁFICA", "GRAPHICS QUALITY", "CALIDAD GRÁFICA"],
	["Ajusta efeitos, partículas e acabamento visual sem reduzir a precisão", "Adjust effects, particles and visual detail without reducing precision", "Ajusta efectos, partículas y detalle visual sin reducir la precisión"],
	["Automático", "Automatic", "Automático"],
	["Baixo", "Low", "Bajo"],
	["Médio", "Medium", "Medio"],
	["Alto", "High", "Alto"],
	["DESEMPENHO ADAPTATIVO", "ADAPTIVE PERFORMANCE", "RENDIMIENTO ADAPTATIVO"],
	["No Android, Automático prioriza estabilidade e frame time; no PC, usa o perfil médio. A física, o touch e a mira mantêm a mesma precisão em todos os níveis.", "On Android, Automatic prioritizes stability and frame time; on PC, it uses Medium. Physics, touch and aiming keep the same precision at every level.", "En Android, Automático prioriza estabilidad y tiempo de cuadro; en PC, usa Medio. La física, el toque y la puntería mantienen la misma precisión en todos los niveles."],
	["Perfil %s selecionado. Sombras decorativas, partículas e efeitos secundários são escalados; controles e física não mudam.", "%s profile selected. Decorative shadows, particles and secondary effects are scaled; controls and physics remain unchanged.", "Perfil %s seleccionado. Sombras decorativas, partículas y efectos secundarios se ajustan; controles y física no cambian."],
	["MÚSICA", "MUSIC", "MÚSICA"],
	["Liga ou desliga a trilha musical", "Enable or disable background music", "Activa o desactiva la música de fondo"],
	["VOLUME DA MÚSICA", "MUSIC VOLUME", "VOLUMEN DE MÚSICA"],
	["Controle independente da trilha", "Independent music control", "Control independiente de la música"],
	["EFEITOS SONOROS", "SOUND EFFECTS", "EFECTOS DE SONIDO"],
	["Tacadas, colisões, caçapas e alertas da partida", "Shots, collisions, pockets and match alerts", "Tiros, colisiones, troneras y alertas de partida"],
	["VOLUME DOS EFEITOS", "EFFECTS VOLUME", "VOLUMEN DE EFECTOS"],
	["Intensidade dos sons da mesa", "Table sound intensity", "Intensidad de los sonidos de mesa"],
	["VOLUME DA INTERFACE", "INTERFACE VOLUME", "VOLUMEN DE INTERFAZ"],
	["Botões e respostas de navegação", "Buttons and navigation feedback", "Botones y respuesta de navegación"],
	["TAMANHO DO TEXTO", "TEXT SIZE", "TAMAÑO DEL TEXTO"],
	["Ajusta a legibilidade de toda a interface", "Adjust readability across the interface", "Ajusta la legibilidad de toda la interfaz"],
	["Compacto", "Compact", "Compacto"],
	["Padrão", "Default", "Predeterminado"],
	["Grande", "Large", "Grande"],
	["ALTO CONTRASTE", "HIGH CONTRAST", "ALTO CONTRASTE"],
	["Reforça textos secundários e contornos dos painéis", "Enhance secondary text and panel borders", "Refuerza textos secundarios y bordes de paneles"],
	["ELEMENTOS DE MIRA", "AIM ELEMENTS", "ELEMENTOS DE PUNTERÍA"],
	["Exibe a previsão de contato e trajetória durante a tacada", "Show predicted contact and trajectory while aiming", "Muestra contacto y trayectoria previstos al apuntar"],
	["PREPARAÇÃO DO TRIÂNGULO", "RACK PREPARATION", "PREPARACIÓN DEL TRIÁNGULO"],
	["Anima a montagem das bolas antes da primeira tacada", "Animate ball setup before the first shot", "Anima la colocación de bolas antes del primer tiro"],
	["Versão %s\nSinuca original para Android e PC, construída com Godot Engine.", "Version %s\nAn original pool game for Android and PC, built with Godot Engine.", "Versión %s\nUn juego original de billar para Android y PC, creado con Godot Engine."],
	["DESENVOLVIMENTO", "DEVELOPMENT", "DESARROLLO"],
	["Equipe Midnight Runout\nInterface, gameplay, física e identidade visual originais.", "Midnight Runout Team\nOriginal interface, gameplay, physics and visual identity.", "Equipo Midnight Runout\nInterfaz, jugabilidad, física e identidad visual originales."],
	["CRÉDITOS", "CREDITS", "CRÉDITOS"],
	["SAIR DO JOGO", "QUIT GAME", "SALIR DEL JUEGO"],
	["RESTAURAR PADRÃO\nVoltar às configurações originais", "RESTORE DEFAULTS\nReturn to original settings", "RESTAURAR VALORES\nVolver a los ajustes originales"],
	["SALVAR E FECHAR     ›", "SAVE AND CLOSE     ›", "GUARDAR Y CERRAR     ›"],
	["DESCARTAR ALTERAÇÕES?", "DISCARD CHANGES?", "¿DESCARTAR CAMBIOS?"],
	["As mudanças feitas nesta janela ainda não foram salvas.", "Changes in this window have not been saved yet.", "Los cambios de esta ventana aún no se han guardado."],
	["DESCARTAR", "DISCARD", "DESCARTAR"],
	["CANCELAR", "CANCEL", "CANCELAR"],
	["RESTAURAR CONFIGURAÇÕES?", "RESTORE SETTINGS?", "¿RESTAURAR AJUSTES?"],
	["Todas as preferências voltarão aos valores originais. Você ainda precisará salvar.", "All preferences will return to their defaults. You will still need to save.", "Todas las preferencias volverán a sus valores originales. Aún tendrás que guardar."],
	["RESTAURAR", "RESTORE", "RESTAURAR"],
	["Salve antes de abrir os créditos ou descarte as mudanças atuais.", "Save before opening credits or discard the current changes.", "Guarda antes de abrir los créditos o descarta los cambios actuales."],
	["As mudanças não salvas serão perdidas antes da confirmação de saída.", "Unsaved changes will be discarded before the quit confirmation.", "Los cambios sin guardar se descartarán antes de confirmar la salida."],
	["NÃO FOI POSSÍVEL SALVAR", "COULD NOT SAVE", "NO SE PUDO GUARDAR"],
	["Tente novamente. Suas alterações continuam nesta janela.", "Try again. Your changes remain in this window.", "Inténtalo de nuevo. Tus cambios siguen en esta ventana."],
	["FERRAMENTAS DO EDITOR", "EDITOR TOOLS", "HERRAMIENTAS DEL EDITOR"],
	["Libera os distritos somente nesta sessão, sem alterar moedas, vitórias ou o save.", "Unlock districts for this session only, without changing coins, wins or your save.", "Desbloquea distritos solo en esta sesión, sin cambiar monedas, victorias ni la partida guardada."],
	["Código administrativo", "Admin code", "Código administrativo"],
	["Disponível somente ao executar pelo editor Godot.", "Available only when running from the Godot editor.", "Disponible solo al ejecutar desde el editor Godot."],
	["DESBLOQUEAR", "UNLOCK", "DESBLOQUEAR"],
	["INÍCIO", "HOME", "INICIO"], ["COMPETIR", "COMPETE", "COMPETIR"],
	["MISSÕES", "MISSIONS", "MISIONES"], ["INVENTÁRIO", "INVENTORY", "INVENTARIO"],
	["LOJA", "SHOP", "TIENDA"], ["ROLETA", "ROULETTE", "RULETA"], ["PERFIL", "PROFILE", "PERFIL"],
	["SINUCA COMPETITIVA", "COMPETITIVE POOL", "BILLAR COMPETITIVO"],
	["SEM DIVISÃO", "NO DIVISION", "SIN DIVISIÓN"], ["Inicie uma liga", "Start a league", "Inicia una liga"],
	["Nível %d   •   %s / %s XP", "Level %d   •   %s / %s XP", "Nivel %d   •   %s / %s XP"],
	["NÍVEL %d", "LEVEL %d", "NIVEL %d"], ["Ranking #%d", "Ranking #%d", "Clasificación #%d"],
	["RANKING #%d", "RANKING #%d", "CLASIFICACIÓN #%d"],
	["JOGAR", "PLAY", "JUGAR"], ["COMPETIÇÃO ATUAL", "CURRENT COMPETITION", "COMPETICIÓN ACTUAL"],
	["LIGA INDIVIDUAL", "INDIVIDUAL LEAGUE", "LIGA INDIVIDUAL"],
	["Comece sua temporada e dispute posições na classificação.", "Start your season and compete for ranking positions.", "Inicia tu temporada y compite por posiciones en la clasificación."],
	["INICIAR LIGA", "START LEAGUE", "INICIAR LIGA"], ["VER CLASSIFICAÇÃO", "VIEW STANDINGS", "VER CLASIFICACIÓN"],
	["HISTÓRIA PRINCIPAL  •  A ÚLTIMA TACADA", "MAIN STORY  •  THE LAST SHOT", "HISTORIA PRINCIPAL  •  EL ÚLTIMO TIRO"],
	["1x1 ONLINE\nMatchmaking e salas", "1v1 ONLINE\nMatchmaking and rooms", "1 contra 1 ONLINE\nEmparejamiento y salas"],
	["TORNEIOS\nGrupos, mata-mata e final", "TOURNAMENTS\nGroups, knockout and final", "TORNEOS\nGrupos, eliminatorias y final"],
	["TREINO\nMira, força, efeito e controle", "PRACTICE\nAim, power, spin and control", "PRÁCTICA\nPuntería, fuerza, efecto y control"],
	["MODOS ESPECIAIS\nOito regras competitivas", "SPECIAL MODES\nEight competitive rule sets", "MODOS ESPECIALES\nOcho reglas competitivas"],
	["EVENTO EM DESTAQUE", "FEATURED EVENT", "EVENTO DESTACADO"], ["NENHUM EVENTO", "NO EVENT", "NINGÚN EVENTO"],
	["Novos eventos aparecerão aqui.", "New events will appear here.", "Aquí aparecerán nuevos eventos."],
	["ATIVO", "ACTIVE", "ACTIVO"], ["EM BREVE", "COMING SOON", "PRÓXIMAMENTE"], ["ENCERRADO", "ENDED", "FINALIZADO"],
	["MOEDAS  •  CAIXAS  •  TACOS", "COINS  •  BOXES  •  CUES", "MONEDAS  •  CAJAS  •  TACOS"],
	["VER EVENTO", "VIEW EVENT", "VER EVENTO"], ["SUA JORNADA NAS MESAS", "YOUR JOURNEY AT THE TABLES", "TU RECORRIDO EN LAS MESAS"],
	["EDITAR PERFIL", "EDIT PROFILE", "EDITAR PERFIL"], ["CONECTAR EPIC", "CONNECT EPIC", "CONECTAR EPIC"],
	["CONECTAR CONTA EPIC", "CONNECT EPIC ACCOUNT", "CONECTAR CUENTA EPIC"],
	["CONECTAR GOOGLE", "CONNECT GOOGLE", "CONECTAR GOOGLE"], ["CONECTAR CONTA GOOGLE", "CONNECT GOOGLE ACCOUNT", "CONECTAR CUENTA GOOGLE"],
	["GOOGLE CONECTADO", "GOOGLE CONNECTED", "GOOGLE CONECTADO"], ["CONTA GOOGLE CONECTADA", "GOOGLE ACCOUNT CONNECTED", "CUENTA GOOGLE CONECTADA"],
	["SINCRONIZAR AGORA", "SYNC NOW", "SINCRONIZAR AHORA"],
	["ESTATÍSTICAS", "STATISTICS", "ESTADÍSTICAS"], ["PARTIDAS", "MATCHES", "PARTIDAS"],
	["VITÓRIAS", "WINS", "VICTORIAS"], ["DERROTAS", "LOSSES", "DERROTAS"],
	["APROVEITAMENTO", "WIN RATE", "PORCENTAJE DE VICTORIAS"], ["SEQUÊNCIA ATUAL", "CURRENT STREAK", "RACHA ACTUAL"],
	["BOLAS ENCAÇAPADAS", "BALLS POCKETED", "BOLAS EMBOCADAS"], ["TÍTULOS DE LIGA", "LEAGUE TITLES", "TÍTULOS DE LIGA"],
	["TÍTULOS DE TORNEIO", "TOURNAMENT TITLES", "TÍTULOS DE TORNEO"], ["DESAFIOS VENCIDOS", "CHALLENGES WON", "DESAFÍOS GANADOS"],
	["HISTÓRICO RECENTE", "RECENT HISTORY", "HISTORIAL RECIENTE"], ["VITRINE DE CONQUISTAS", "ACHIEVEMENT SHOWCASE", "VITRINA DE LOGROS"],
	["VER TROFÉUS E MEDALHAS", "VIEW TROPHIES AND MEDALS", "VER TROFEOS Y MEDALLAS"],
	["Temporada %d  •  Rodada %d/%d", "Season %d  •  Round %d/%d", "Temporada %d  •  Ronda %d/%d"],
	["TEMPORADA %d  •  RODADA %d/%d", "SEASON %d  •  ROUND %d/%d", "TEMPORADA %d  •  RONDA %d/%d"],
	["%dº COLOCADO", "POSITION #%d", "POSICIÓN #%d"],
	["%d pts  •  %dV  %dD", "%d pts  •  %dW  %dL", "%d pts  •  %dV  %dD"],
	["PRÓXIMA RODADA", "NEXT ROUND", "PRÓXIMA RONDA"],
	["Suas próximas partidas aparecerão aqui.", "Your next matches will appear here.", "Tus próximas partidas aparecerán aquí."],
	["EMPATE", "DRAW", "EMPATE"], ["VITÓRIA", "VICTORY", "VICTORIA"], ["DERROTA", "DEFEAT", "DERROTA"],
	["%d DE %d CONQUISTADOS", "%d OF %d UNLOCKED", "%d DE %d DESBLOQUEADOS"],
	["CONTA EPIC CONECTADA", "EPIC ACCOUNT CONNECTED", "CUENTA EPIC CONECTADA"],
	["MODO CONVIDADO • SAVE LOCAL", "GUEST MODE • LOCAL SAVE", "MODO INVITADO • GUARDADO LOCAL"],
	["MODO OFFLINE • SAVE LOCAL", "OFFLINE MODE • LOCAL SAVE", "MODO SIN CONEXIÓN • GUARDADO LOCAL"],
	["CONTA GOOGLE • SAVE LOCAL", "GOOGLE ACCOUNT • LOCAL SAVE", "CUENTA GOOGLE • GUARDADO LOCAL"],
	["CONTA GOOGLE • RECONECTANDO", "GOOGLE ACCOUNT • RECONNECTING", "CUENTA GOOGLE • RECONECTANDO"],
	["CONTA GOOGLE • CLOUD SAVE NAO CONFIGURADO", "GOOGLE ACCOUNT • CLOUD SAVE NOT CONFIGURED", "CUENTA GOOGLE • GUARDADO EN LA NUBE SIN CONFIGURAR"],
	["CONTA EPIC • CLOUD SAVE NÃO CONFIGURADO", "EPIC ACCOUNT • CLOUD SAVE NOT CONFIGURED", "CUENTA EPIC • GUARDADO EN LA NUBE SIN CONFIGURAR"],
	["AGUARDANDO AUTENTICAÇÃO EPIC…", "WAITING FOR EPIC SIGN-IN…", "ESPERANDO AUTENTICACIÓN EPIC…"],
	["AGUARDANDO AUTENTICACAO GOOGLE…", "WAITING FOR GOOGLE SIGN-IN…", "ESPERANDO AUTENTICACIÓN GOOGLE…"],
	["SINCRONIZANDO…", "SYNCING…", "SINCRONIZANDO…"], ["SINCRONIZADO", "SYNCED", "SINCRONIZADO"],
	["LOGIN NÃO CONCLUÍDO • SAVE LOCAL PRESERVADO", "SIGN-IN INCOMPLETE • LOCAL SAVE PRESERVED", "INICIO DE SESIÓN INCOMPLETO • GUARDADO LOCAL CONSERVADO"],
	["CONTA CONECTADA • SINCRONIZAÇÃO PENDENTE • SAVE LOCAL PRESERVADO", "ACCOUNT CONNECTED • SYNC PENDING • LOCAL SAVE PRESERVED", "CUENTA CONECTADA • SINCRONIZACIÓN PENDIENTE • GUARDADO LOCAL CONSERVADO"],
	["SUA LIGA COMEÇA AQUI", "YOUR LEAGUE STARTS HERE", "TU LIGA COMIENZA AQUÍ"],
	["INICIAR NA LIGA", "JOIN THE LEAGUE", "COMENZAR EN LA LIGA"],
	["Dispute uma temporada individual contra jogadores controlados pelo jogo. Cada rodada simula os demais confrontos e atualiza classificação, promoção e rebaixamento.", "Play an individual season against computer players. Each round simulates the other matches and updates standings, promotion and relegation.", "Disputa una temporada individual contra jugadores controlados por el juego. Cada ronda simula los demás encuentros y actualiza la clasificación, el ascenso y el descenso."],
	["TEMPORADA CONCLUÍDA", "SEASON COMPLETE", "TEMPORADA COMPLETADA"],
	["VER RESULTADO", "VIEW RESULT", "VER RESULTADO"], ["VOCÊ", "YOU", "TÚ"],
	["VER CONFRONTO", "VIEW MATCH", "VER ENCUENTRO"],
	["●  CLASSIFICAÇÃO", "●  QUALIFICATION", "●  CLASIFICACIÓN"],
	["●  PLAYOFFS", "●  PLAYOFFS", "●  ELIMINATORIAS"],
	["●  REBAIXAMENTO", "●  RELEGATION", "●  DESCENSO"],
	["TORNEIOS PROFISSIONAIS", "PROFESSIONAL TOURNAMENTS", "TORNEOS PROFESIONALES"],
	["ETAPA ATUAL  •  %s", "CURRENT STAGE  •  %s", "ETAPA ACTUAL  •  %s"],
	["CONTINUAR TORNEIO", "CONTINUE TOURNAMENT", "CONTINUAR TORNEO"],
	["Escolha a regra, acompanhe o chaveamento e avance da fase de grupos até a final.", "Choose the rules, follow the bracket and advance from the group stage to the final.", "Elige las reglas, sigue el cuadro y avanza desde la fase de grupos hasta la final."],
	["ESCOLHER TORNEIO", "CHOOSE TOURNAMENT", "ELEGIR TORNEO"],
	["RANKING INDIVIDUAL  •  SUA POSIÇÃO #%d  •  %d PONTOS", "INDIVIDUAL RANKING  •  YOUR POSITION #%d  •  %d POINTS", "CLASIFICACIÓN INDIVIDUAL  •  TU POSICIÓN #%d  •  %d PUNTOS"],
	["CALENDÁRIO DA TEMPORADA", "SEASON SCHEDULE", "CALENDARIO DE TEMPORADA"],
	["RODADA %02d", "ROUND %02d", "RONDA %02d"],
	["JOGADOR", "PLAYER", "JUGADOR"], ["SALDO", "DIFFERENCE", "DIFERENCIA"],
	["TACOS", "CUES", "TACOS"], ["MESAS", "TABLES", "MESAS"], ["BOLAS", "BALLS", "BOLAS"],
	["EFEITOS", "EFFECTS", "EFECTOS"], ["COSMÉTICOS", "COSMETICS", "COSMÉTICOS"],
	["VER INVENTÁRIO", "VIEW INVENTORY", "VER INVENTARIO"],
	["‹ ANTERIOR", "‹ PREVIOUS", "‹ ANTERIOR"], ["PRÓXIMA ›", "NEXT ›", "SIGUIENTE ›"],
	["VER", "VIEW", "VER"], ["EQUIPADO", "EQUIPPED", "EQUIPADO"],
	["✓ EQUIPADO", "✓ EQUIPPED", "✓ EQUIPADO"], ["EQUIPAR", "EQUIP", "EQUIPAR"],
	["COMPRAR", "BUY", "COMPRAR"], ["ADQUIRIDO", "OWNED", "ADQUIRIDO"],
	["TACO EQUIPADO", "EQUIPPED CUE", "TACO EQUIPADO"],
	["%d–%d DE %d ITENS  •  PÁGINA %d/%d", "%d–%d OF %d ITEMS  •  PAGE %d/%d", "%d–%d DE %d ARTÍCULOS  •  PÁGINA %d/%d"],
	["RESULTADO DA PARTIDA", "MATCH RESULT", "RESULTADO DE LA PARTIDA"],
	["BOA PARTIDA  •  CADA MESA CONTA", "GOOD GAME  •  EVERY TABLE COUNTS", "BUENA PARTIDA  •  CADA MESA CUENTA"],
	["RECOMPENSAS", "REWARDS", "RECOMPENSAS"], ["MOEDAS", "COINS", "MONEDAS"],
	["EXPERIÊNCIA", "EXPERIENCE", "EXPERIENCIA"], ["NÍVEL", "LEVEL", "NIVEL"],
	["ESTATÍSTICAS DA PARTIDA", "MATCH STATISTICS", "ESTADÍSTICAS DE LA PARTIDA"],
	["RESULTADO", "RESULT", "RESULTADO"], ["VENCEU", "WON", "GANÓ"], ["PERDEU", "LOST", "PERDIÓ"],
	["JOGAR NOVAMENTE", "PLAY AGAIN", "JUGAR DE NUEVO"],
	["NÃO INICIADA", "NOT STARTED", "SIN INICIAR"], ["PARTIDA", "MATCH", "PARTIDA"],
	["PROGRESSO DAS MISSÕES", "MISSION PROGRESS", "PROGRESO DE MISIONES"],
	["Mesa aberta", "Open table", "Mesa abierta"],
	["Lisas", "Solids", "Lisas"], ["Listradas", "Stripes", "Rayadas"],
	["Pares", "Evens", "Pares"], ["Ímpares", "Odds", "Impares"],
	["Sua vez", "Your turn", "Tu turno"],
	["Rival preparando a tacada…", "Rival is lining up…", "El rival está apuntando…"],
	["Bolas em movimento…", "Balls in motion…", "Bolas en movimiento…"],
	["Evento disponível: %s", "Event available: %s", "Evento disponible: %s"],
	["Recompensa disponível: %s", "Reward available: %s", "Recompensa disponible: %s"],
	["Conquista: %s", "Achievement: %s", "Logro: %s"], ["Missão: %s", "Mission: %s", "Misión: %s"],
	["%d objetivos concluídos!", "%d objectives completed!", "¡%d objetivos completados!"],
	["Confira missões e eventos para resgatar suas recompensas", "Check missions and events to claim your rewards", "Consulta misiones y eventos para reclamar tus recompensas"],
]

static var _installed := false
static var _formats: Array[Dictionary] = []

static func install() -> void:
	if _installed:
		return
	_installed = true
	for locale: String in ["pt_BR", "en", "es"]:
		var translation := Translation.new()
		translation.set_locale(locale)
		var index := 0 if locale == "pt_BR" else (1 if locale == "en" else 2)
		for row: Array in ROWS:
			for alias: String in row:
				translation.add_message(alias, String(row[index]))
		TranslationServer.add_translation(translation)
	for row: Array in ROWS:
		if not String(row[0]).contains("%s") and not String(row[0]).contains("%d") and not String(row[0]).contains("%02d"):
			continue
		for template: String in row:
			var pattern := "(?s)^"
			var types: Array[String] = []
			var cursor := 0
			while cursor < template.length():
				var padded_number := template.substr(cursor, 4) == "%02d"
				if padded_number or template.substr(cursor, 2) in ["%s", "%d"]:
					var token := "d" if padded_number else template.substr(cursor + 1, 1)
					types.append(token)
					pattern += "(.*?)" if token == "s" else "(-?[0-9]+)"
					cursor += 4 if padded_number else 2
				else:
					var character := template.substr(cursor, 1)
					pattern += ("\\" if character in ["\\", ".", "^", "$", "*", "+", "?", "(", ")", "[", "]", "{", "}", "|"] else "") + character
					cursor += 1
			var expression := RegEx.new()
			if expression.compile(pattern + "$") == OK:
				_formats.append({"regex":expression, "source":String(row[0]), "types":types})

static func text(value: String) -> String:
	var translated := String(TranslationServer.translate(value))
	if translated != value:
		return translated
	for format_data: Dictionary in _formats:
		var match_result: RegExMatch = format_data.regex.search(value)
		if match_result == null:
			continue
		var values: Array = []
		for index: int in range(format_data.types.size()):
			var captured := match_result.get_string(index + 1)
			if format_data.types[index] == "d":
				values.append(captured.to_int())
			else:
				values.append(text(captured))
		return String(TranslationServer.translate(format_data.source)) % values
	if value.contains("\n"):
		var lines := PackedStringArray()
		for line: String in value.split("\n"):
			lines.append(text(line))
		return "\n".join(lines)
	return value

static func bind_text(control: Control, value: String) -> void:
	control.set_meta("ui_source_text", value)
	var translated := text(value)
	control.set("text", translated)
	control.set_meta("ui_last_text", translated)

static func refresh_tree(root: Node) -> void:
	if root is Control and root.has_meta("ui_source_text"):
		var control := root as Control
		var current := String(control.get("text"))
		if current != String(control.get_meta("ui_last_text", "")):
			control.set_meta("ui_source_text", current)
		bind_text(control, String(control.get_meta("ui_source_text")))
	for child: Node in root.get_children():
		refresh_tree(child)
