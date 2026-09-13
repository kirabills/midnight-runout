extends SceneTree

var failures: Array[String] = []
var save_path := "res://.tooling/roulette_test_save.dat"

func _initialize() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	_run_tests()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	if failures.is_empty():
		print("OK: todos os testes da Roleta Premiada passaram.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _run_tests() -> void:
	var save := SaveDataService.new(save_path)
	save.load_state()
	var limits := DailyLimitService.new(save)
	limits.ensure_current_day()
	for index in RouletteConfig.DAILY_AD_LIMIT:
		_expect(limits.complete_ad("ad_%d" % index), "Anuncio %d deveria conceder recompensa" % index)
	_expect(int(save.state.available_spins) == 48, "16 anuncios devem gerar exatamente 48 giros")
	_expect(int(save.state.daily_ads_watched) == 16, "Contador diario deve parar em 16 anuncios")
	_expect(not limits.complete_ad("ad_17"), "17o anuncio deve ser bloqueado")
	_expect(not limits.complete_ad("ad_0"), "Mesmo ID de anuncio nao pode ser processado duas vezes")

	var carried := int(save.state.available_spins)
	save.state.last_daily_date = "2000-01-01"
	save.state.last_seen_unix = 1
	limits.ensure_current_day()
	_expect(int(save.state.daily_ads_watched) == 0, "Novo dia deve zerar anuncios diarios")
	_expect(int(save.state.daily_spins_earned) == 0, "Novo dia deve zerar giros obtidos no dia")
	_expect(int(save.state.available_spins) == carried, "Carry-over deve preservar saldo de giros")

	var loaded := SaveDataService.new(save_path)
	loaded.load_state()
	_expect(int(loaded.state.available_spins) == carried, "Saldo deve persistir apos reinicio")
	_expect(int(loaded.state.daily_ads_watched) == 0, "Reset diario deve persistir apos reinicio")

	var total_weight := 0.0
	var expected_direct_coins := 0.0
	for reward: Dictionary in RouletteConfig.REWARDS:
		total_weight += float(reward.weight)
		if String(reward.type) in ["currency", "jackpot"]:
			expected_direct_coins += float(reward.amount) * float(reward.weight) / 100.0
	_expect(is_equal_approx(total_weight, 100.0), "Pesos centralizados devem somar exatamente 100")
	_expect(is_equal_approx(expected_direct_coins, 88.625), "Valor medio direto por giro deve seguir a economia")
	_expect(RouletteConfig.reward_by_id("coins_25").amount == EconomyBalance.ROULETTE_COIN_1, "Premios devem usar EconomyBalance")
	var special_box := RouletteConfig.reward_by_id("special_box")
	_expect(Array(special_box.get("contents", [])).size() == GameContent.POWERUPS.size(), "Caixa especial deve usar power-ups reais do jogo")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
