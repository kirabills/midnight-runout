class_name CareerEventManager
extends RefCounted

const CATEGORY_META := {
	"club":{"label":"CLUBE", "icon":"◆", "color":"#55e7ee", "source":"Assessoria do Clube"},
	"match":{"label":"RESULTADOS", "icon":"●", "color":"#63e6a5", "source":"Central da Liga"},
	"market":{"label":"MERCADO", "icon":"↔", "color":"#5aa9ff", "source":"Mercado Global"},
	"competition":{"label":"COMPETIÇÕES", "icon":"🏆", "color":"#ffbd4a", "source":"Comitê de Competições"},
	"training":{"label":"TREINAMENTO", "icon":"◎", "color":"#bc72ff", "source":"Centro de Performance"},
	"academy":{"label":"ACADEMIA", "icon":"★", "color":"#ff8cc8", "source":"Rede de Olheiros"},
	"title":{"label":"DESTAQUE", "icon":"🏆", "color":"#ffbd4a", "source":"Midnight Sports"},
	"finance":{"label":"NEGÓCIOS", "icon":"€", "color":"#63e6a5", "source":"Business Desk"},
}

static func add_news(state: Dictionary, title: String, body: String, category: String = "club", extra: Dictionary = {}) -> void:
	var news: Array = state.get("news", [])
	var season := Dictionary(state.get("season", {}))
	var meta: Dictionary = CATEGORY_META.get(category, CATEGORY_META.club)
	var item := {
		"id":"news_%d_%d" % [int(Time.get_unix_time_from_system()), news.size()],
		"title":title, "body":body, "category":category,
		"category_label":String(meta.label), "icon":String(meta.icon), "color":String(meta.color),
		"source":String(extra.get("source", meta.source)), "priority":int(extra.get("priority", 1)),
		"sentiment":String(extra.get("sentiment", "neutral")),
		"season":int(season.get("number", 1)), "week":int(season.get("week", 1)),
		"kicker":String(extra.get("kicker", "TEMPORADA %d • SEMANA %02d" % [int(season.get("number", 1)), int(season.get("week", 1))])),
	}
	for key in extra:
		if not item.has(key):
			item[key] = extra[key]
	news.push_front(item)
	if news.size() > 40:
		news.resize(40)
	state["news"] = news

static func bootstrap_news(state: Dictionary) -> void:
	var club_name := String(Dictionary(state.get("club", {})).get("name", "Novo clube"))
	var season := Dictionary(state.get("season", {}))
	var competition := String(season.get("competition", "Circuito Regional"))
	add_news(state, "Calendário oficial confirmado", "%s disputará 22 rodadas em turno e returno, além da Copa Nacional e das datas do Mundial de Clubes." % club_name, "competition", {"priority":2, "kicker":"GUIA DA TEMPORADA"})
	add_news(state, "Janela de transferências aberta", "Olheiros monitoram atletas do mundo persistente. Clube vendedor, agente, concorrentes e jogador participam de cada negociação.", "market", {"priority":2, "kicker":"BASTIDORES"})
	add_news(state, "%s inicia preparação" % club_name, "A comissão definiu evolução gradual, controle financeiro e desenvolvimento de atletas como pilares do primeiro ano.", "club", {"kicker":"PROJETO ESPORTIVO"})
	add_news(state, "Especial: o caminho até o Mundial", "Em %s, os três primeiros sobem diretamente, do quarto ao sétimo disputam playoff e os quatro últimos caem. A elite define os classificados mundiais." % competition, "competition", {"priority":3, "source":"Midnight Sports", "kicker":"ANÁLISE"})

static func match_news(state: Dictionary, athlete: Dictionary, opponent: Dictionary, won: bool, match_data: Dictionary = {}) -> void:
	var event_name := String(match_data.get("competition", Dictionary(state.get("season", {})).get("competition", "circuito")))
	var title := "%s confirma boa fase" % String(athlete.get("name", "Atleta")) if won else "%s sofre revés no circuito" % String(athlete.get("name", "Atleta"))
	var body := "%s venceu %s em %s e ganhou espaço no ranking." % [String(athlete.get("name", "")), String(opponent.get("name", "")), event_name] if won else "%s foi superado por %s em %s. A comissão já prepara a próxima rodada." % [String(athlete.get("name", "")), String(opponent.get("name", "")), event_name]
	add_news(state, title, body, "match", {"priority":2 if won else 1, "sentiment":"positive" if won else "negative", "kicker":String(match_data.get("stage", "PÓS-JOGO"))})

static func transfer_news(state: Dictionary, athlete: Dictionary, signed: bool) -> void:
	if signed:
		add_news(state, "%s é o novo reforço" % String(athlete.get("name", "Atleta")), "O clube confirmou contrato de %d temporadas com o atleta de overall %d." % [int(athlete.get("contract_seasons", 3)), int(athlete.get("overall", 0))], "market", {"priority":3, "sentiment":"positive", "kicker":"EXCLUSIVO"})
	else:
		add_news(state, "Negociação encerrada", "A direção decidiu não avançar no acordo e continuará monitorando alternativas no mercado.", "market", {"sentiment":"neutral"})
