class_name TrophyCatalog
extends RefCounted

const ENTRIES: Array[Dictionary] = [
	{"id":"medal_first_win", "kind":&"medal", "icon":&"check", "name":"Primeira Vitória", "description":"Vença sua primeira partida.", "metric":"wins", "target":1, "tier":"BRONZE", "accent":"#c98552"},
	{"id":"medal_regular", "kind":&"medal", "icon":&"calendar-days", "name":"Frequentador da Madrugada", "description":"Complete 10 partidas.", "metric":"matches", "target":10, "tier":"BRONZE", "accent":"#c98552"},
	{"id":"medal_veteran", "kind":&"medal", "icon":&"shield-check", "name":"Veterano do Feltro", "description":"Complete 50 partidas.", "metric":"matches", "target":50, "tier":"PRATA", "accent":"#b9c8d8"},
	{"id":"medal_century", "kind":&"medal", "icon":&"trophy", "name":"Centenário de Vitórias", "description":"Alcance 100 vitórias.", "metric":"wins", "target":100, "tier":"OURO", "accent":"#e4b84f"},
	{"id":"medal_modes", "kind":&"medal", "icon":&"gamepad-2", "name":"Explorador de Regras", "description":"Jogue quatro modalidades diferentes.", "metric":"modes_played", "target":4, "tier":"PRATA", "accent":"#82d9e5"},
	{"id":"medal_all_modes", "kind":&"medal", "icon":&"sparkles", "name":"Mestre das Regras", "description":"Jogue oito modalidades diferentes.", "metric":"modes_played", "target":8, "tier":"PLATINA", "accent":"#ba8cff"},
	{"id":"medal_achiever", "kind":&"medal", "icon":&"target", "name":"Caçador de Conquistas", "description":"Conclua 10 conquistas permanentes.", "metric":"achievements", "target":10, "tier":"OURO", "accent":"#e4b84f"},
	{"id":"medal_achievement_legend", "kind":&"medal", "icon":&"badge-info", "name":"Lenda das Conquistas", "description":"Conclua 50 conquistas permanentes.", "metric":"achievements", "target":50, "tier":"PLATINA", "accent":"#ba8cff"},
	{"id":"medal_first_district", "kind":&"medal", "icon":&"map", "name":"Distrito Dominado", "description":"Derrote os 10 rivais de um distrito da história.", "metric":"story_wins", "target":10, "tier":"OURO", "accent":"#e4b84f"},
	{"id":"medal_story_legend", "kind":&"medal", "icon":&"globe", "name":"Lenda do Circuito", "description":"Derrote os 60 rivais do circuito da história.", "metric":"story_wins", "target":60, "tier":"PLATINA", "accent":"#63e4d7"},
	{"id":"trophy_tournament", "kind":&"trophy", "icon":&"trophy", "name":"Campeão de Torneio", "description":"Conquiste um título de torneio.", "metric":"tournament_titles", "target":1, "tier":"OURO", "accent":"#e4b84f", "repeatable":true},
	{"id":"trophy_tournament_dynasty", "kind":&"trophy", "icon":&"sparkles", "name":"Dinastia dos Torneios", "description":"Conquiste três títulos de torneio.", "metric":"tournament_titles", "target":3, "tier":"PLATINA", "accent":"#ba8cff"},
	{"id":"trophy_league", "kind":&"trophy", "icon":&"chart-no-axes-column-increasing", "name":"Campeão da Liga", "description":"Conquiste um título da Liga.", "metric":"league_titles", "target":1, "tier":"OURO", "accent":"#e4b84f", "repeatable":true},
	{"id":"trophy_league_dynasty", "kind":&"trophy", "icon":&"target", "name":"Rei da Liga", "description":"Conquiste três títulos da Liga.", "metric":"league_titles", "target":3, "tier":"PLATINA", "accent":"#63e4d7"},
	{"id":"trophy_level_50", "kind":&"trophy", "icon":&"graduation-cap", "name":"Lenda do Feltro", "description":"Alcance o nível 50.", "metric":"level", "target":50, "tier":"OURO", "accent":"#e4b84f"},
	{"id":"trophy_level_100", "kind":&"trophy", "icon":&"sparkles", "name":"Ícone da Meia-Noite", "description":"Alcance o nível 100.", "metric":"level", "target":100, "tier":"PLATINA", "accent":"#ba8cff"},
]

static func evaluated(context: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for definition: Dictionary in ENTRIES:
		var entry := definition.duplicate(true)
		var current := maxi(0, int(context.get(String(definition.metric), 0)))
		var target := maxi(1, int(definition.target))
		entry["current"] = current
		entry["unlocked"] = current >= target
		entry["progress"] = clampf(float(current) / float(target), 0.0, 1.0)
		result.append(entry)
	return result

static func summary(context: Dictionary) -> Dictionary:
	var unlocked := 0
	for entry: Dictionary in evaluated(context):
		if bool(entry.unlocked):
			unlocked += 1
	return {"unlocked":unlocked, "total":ENTRIES.size()}
