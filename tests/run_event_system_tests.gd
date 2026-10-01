extends SceneTree

const LOCAL_PROVIDER_SCRIPT := preload("res://systems/events/providers/local_event_data_provider.gd")

class FixedTimeProvider extends EventTimeProvider:
	var current_timestamp: int

	func _init(timestamp: int) -> void:
		current_timestamp = timestamp

	func unix_time() -> int:
		return current_timestamp

	func source_name() -> String:
		return "test_fixed"

class MemoryEventProvider extends EventDataProvider:
	var definitions: Array[EventDefinition]

	func _init(values: Array[EventDefinition]) -> void:
		definitions = values

	func load_events() -> Array[EventDefinition]:
		return definitions

	func source_name() -> String:
		return "test_memory"

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var manager: Node = root.get_node_or_null("EventManager")
	var save: Node = root.get_node_or_null("SaveService")
	var progression: Node = root.get_node_or_null("ProgressionManager")
	var cosmetics: Node = root.get_node_or_null("CosmeticManager")
	_expect(manager != null and save != null and progression != null and cosmetics != null, "Autoloads necessários não foram carregados")
	if manager == null or save == null or progression == null or cosmetics == null:
		_finish()
		return
	progression.persistence_enabled = false
	cosmetics.persistence_enabled = false
	save.data = save.defaults()
	progression.reset_for_tests()
	cosmetics.state = cosmetics.normalize(CosmeticData.defaults())
	save.data["cosmetics"] = cosmetics.state
	var halloween_timestamp := int(Time.get_unix_time_from_datetime_string("2026-10-25T12:00:00Z"))
	var clock := FixedTimeProvider.new(halloween_timestamp)
	var local_provider := LOCAL_PROVIDER_SCRIPT.new()
	manager.configure(local_provider, clock)
	_expect(local_provider.errors.is_empty(), "JSON local inválido: %s" % str(local_provider.errors))
	_expect(manager.is_event_active("event_halloween_2026"), "Halloween deveria estar ativo na data simulada")
	_expect(is_equal_approx(float(manager.get_modifier("coin_multiplier", 1.0)), 1.25), "Multiplicador local incorreto")
	_test_weekly_schedule(manager, clock, halloween_timestamp)
	_test_progress_and_rewards(manager, save)
	_test_simultaneous_stacking(manager, clock)
	clock.current_timestamp = int(Time.get_unix_time_from_datetime_string("2026-11-04T00:00:00Z"))
	manager.refresh_events()
	_expect(manager.state_for("event_halloween_2026") == manager.STATE_ENDED, "Evento não encerrou automaticamente")
	_finish()

func _test_weekly_schedule(manager: Node, clock: FixedTimeProvider, restore_timestamp: int) -> void:
	var checks: Array[Dictionary] = [
		{"time":"2026-09-26T22:59:00Z", "active":false, "label":"sábado 19:59"},
		{"time":"2026-09-26T23:00:00Z", "active":true, "label":"sábado 20:00"},
		{"time":"2026-09-27T00:59:59Z", "active":true, "label":"sábado 21:59"},
		{"time":"2026-09-27T01:00:00Z", "active":false, "label":"sábado 22:00"},
	]
	for check: Dictionary in checks:
		clock.current_timestamp = int(Time.get_unix_time_from_datetime_string(String(check.time)))
		manager.refresh_events()
		_expect(manager.is_event_active("double_xp_saturday") == bool(check.active), "Janela semanal incorreta em %s" % String(check.label))
		if bool(check.active):
			_expect(is_equal_approx(float(manager.get_modifier("xp_multiplier", 1.0)), 2.0), "XP em dobro não foi aplicado em %s" % String(check.label))
	clock.current_timestamp = restore_timestamp
	manager.refresh_events()

func _test_progress_and_rewards(manager: Node, save: Node) -> void:
	for match_index: int in range(10):
		var payload := {
			"completed":true,
			"won":match_index < 5,
			"pocketed":5,
			"mode_id":"eight_ball",
			"online":false,
		}
		manager.record_gameplay_event(&"match_finished", payload, "event-test-match-%d" % match_index)
	manager.record_gameplay_event(&"match_finished", {"completed":true, "won":true, "pocketed":5}, "event-test-match-0")
	var progress: Dictionary = manager.get_event_progress("event_halloween_2026")
	var values: Dictionary = progress.get("challenge_progress", {})
	_expect(int(values.get("halloween_win_5", 0)) == 5, "Vitórias não foram limitadas/idempotentes")
	_expect(int(values.get("halloween_pocket_50", 0)) == 50, "Bolas encaçapadas não progrediram")
	_expect(int(values.get("halloween_play_10", 0)) == 10, "Partidas jogadas não progrediram")
	var coins_before := int(save.data.get("coins", 0))
	for reward_id: String in ["halloween_reward_coins", "halloween_reward_box", "halloween_reward_cue"]:
		var claim: Dictionary = manager.claim_reward("event_halloween_2026", reward_id)
		_expect(bool(claim.get("ok", false)), "Falha ao resgatar %s: %s" % [reward_id, str(claim)])
	_expect(int(save.data.get("coins", 0)) == coins_before + 250, "Recompensa de moedas incorreta")
	progress = manager.get_event_progress("event_halloween_2026")
	_expect(int(Dictionary(progress.get("event_currency", {})).get("halloween_tokens", 0)) == 500, "Tokens de evento não ficaram isolados")
	_expect(int(Dictionary(progress.get("event_inventory", {})).get("halloween_box", 0)) == 1, "Caixa de evento não foi registrada")
	_expect(Array(save.data.get("unlocked_cues", [])).has("cue_28"), "Taco do evento não foi desbloqueado")
	var duplicate: Dictionary = manager.claim_reward("event_halloween_2026", "halloween_reward_coins")
	_expect(not bool(duplicate.get("ok", false)) and int(save.data.get("coins", 0)) == coins_before + 250, "Resgate duplicado alterou a carteira")

func _test_simultaneous_stacking(manager: Node, clock: FixedTimeProvider) -> void:
	var halloween := manager.get_event("event_halloween_2026") as EventDefinition
	var bonus := EventDefinition.from_dictionary({
		"event_id":"double_xp_weekend_test",
		"version":1,
		"name":"Bônus simultâneo",
		"start_time":"2026-10-24T00:00:00Z",
		"end_time":"2026-10-27T00:00:00Z",
		"enabled":true,
		"priority":50,
		"event_type":"BONUS",
		"modifiers":{"coin_multiplier":2.0, "xp_multiplier":2.0},
		"rules":{"modifier_stacking":{"coin_multiplier":"multiply", "xp_multiplier":"multiply"}},
	})
	manager.configure(MemoryEventProvider.new([halloween, bonus]), clock)
	_expect(manager.get_active_events().size() == 2, "Eventos simultâneos não foram mantidos")
	_expect(is_equal_approx(float(manager.get_modifier("coin_multiplier", 1.0)), 2.5), "Stacking multiplicativo deveria resultar em 2,5x")
	_expect(is_equal_approx(float(manager.get_modifier("xp_multiplier", 1.0)), 2.0), "Multiplicador de XP simultâneo incorreto")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _finish() -> void:
	if failures.is_empty():
		print("EVENT SYSTEM TESTS: PASS • lifecycle, weekly schedule, tracking, stacking, rewards, currency and idempotency")
		quit(0)
		return
	for failure: String in failures:
		push_error("EVENT SYSTEM TEST: %s" % failure)
	quit(1)
