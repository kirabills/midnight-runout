class_name RouletteService
extends RefCounted

signal data_changed
signal ad_state_changed(state: RewardedAdService.AdState, message: String)
signal ad_reward_granted(spins: int)
signal spin_started(spin_id: String, reward: Dictionary, reward_index: int)
signal spin_finished(spin_id: String, reward: Dictionary)
signal reward_collected(reward: Dictionary)
signal operation_rejected(reason: String)

var save_data: SaveDataService
var daily_limits: DailyLimitService
var rewards: RewardService
var ad_service: RewardedAdService
var rng := RandomNumberGenerator.new()
var is_spinning := false

func _init(
	save_service: SaveDataService,
	limit_service: DailyLimitService,
	reward_service: RewardService,
	rewarded_ad_service: RewardedAdService
) -> void:
	save_data = save_service
	daily_limits = limit_service
	rewards = reward_service
	ad_service = rewarded_ad_service
	rng.randomize()
	daily_limits.counters_changed.connect(_on_counters_changed)
	ad_service.state_changed.connect(_on_ad_state_changed)
	ad_service.completed.connect(_on_ad_completed)
	ad_service.failed.connect(_on_ad_failed)
	ad_service.cancelled.connect(_on_ad_cancelled)

func request_rewarded_ad() -> bool:
	if is_spinning or ad_service.is_busy:
		operation_rejected.emit("Aguarde a operacao atual terminar.")
		return false
	if not daily_limits.can_receive_ad_reward():
		operation_rejected.emit("Limite diario atingido.")
		return false
	var operation_id := _unique_id("ad")
	if not ad_service.show_rewarded_ad(operation_id):
		operation_rejected.emit("O anuncio ainda nao esta disponivel.")
		return false
	return true

func request_spin() -> bool:
	daily_limits.ensure_current_day()
	if is_spinning or ad_service.is_busy:
		operation_rejected.emit("Aguarde a operacao atual terminar.")
		return false
	if not save_data.state.pending_spin.is_empty():
		operation_rejected.emit("Colete o premio anterior antes de girar novamente.")
		return false
	if int(save_data.state.available_spins) <= 0:
		operation_rejected.emit("Voce nao possui giros disponiveis.")
		return false
	var reward := RouletteConfig.pick_weighted(rng)
	if str(reward.type) == "loot_box":
		var contents: Array = reward.get("contents", [])
		if contents.is_empty():
			operation_rejected.emit("A caixa especial está sem conteúdo configurado.")
			return false
		reward["content_id"] = str(contents[rng.randi_range(0, contents.size() - 1)])
	var spin_id := _unique_id("spin")
	save_data.state.available_spins = maxi(0, int(save_data.state.available_spins) - 1)
	save_data.state.pending_spin = {
		"id": spin_id,
		"reward_id": reward.id,
		"content_id": str(reward.get("content_id", "")),
		"created_at": int(Time.get_unix_time_from_system())
	}
	save_data.state.spin_history.push_front({
		"id": spin_id,
		"reward_id": reward.id,
		"reward_name": reward.name,
		"timestamp": int(Time.get_unix_time_from_system()),
		"status": "pending"
	})
	while save_data.state.spin_history.size() > RouletteConfig.HISTORY_LIMIT:
		save_data.state.spin_history.pop_back()
	is_spinning = true
	save_data.save_state()
	data_changed.emit()
	spin_started.emit(spin_id, reward, RouletteConfig.reward_index(reward.id))
	return true

func finish_spin_animation() -> void:
	if not is_spinning or save_data.state.pending_spin.is_empty():
		return
	is_spinning = false
	var pending: Dictionary = save_data.state.pending_spin
	var reward := _reward_from_pending(pending)
	spin_finished.emit(str(pending.id), reward)
	data_changed.emit()

func collect_pending_reward() -> bool:
	if is_spinning or save_data.state.pending_spin.is_empty():
		return false
	var pending: Dictionary = save_data.state.pending_spin.duplicate(true)
	var reward := _reward_from_pending(pending)
	if reward.is_empty():
		operation_rejected.emit("Premio invalido. O giro foi preservado para suporte.")
		return false
	# Se houve queda entre a concessao e a limpeza, grant_once retorna false,
	# mas o ID existente prova que o premio ja foi entregue e permite finalizar.
	var granted_now := rewards.grant_once(str(pending.id), reward)
	var already_granted: bool = str(pending.id) in save_data.state.awarded_spin_ids
	if not granted_now and not already_granted:
		return false
	for entry in save_data.state.spin_history:
		if str(entry.get("id", "")) == str(pending.id):
			entry.status = "collected"
			break
	save_data.state.pending_spin = {}
	save_data.save_state()
	reward_collected.emit(reward)
	data_changed.emit()
	return true

func get_snapshot() -> Dictionary:
	var limits := daily_limits.get_status()
	limits["coins"] = int(SaveService.data.coins)
	limits["inventory"] = save_data.state.inventory.duplicate(true)
	limits["pending_spin"] = save_data.state.pending_spin.duplicate(true)
	limits["is_busy"] = is_spinning or ad_service.is_busy
	return limits

func pending_reward() -> Dictionary:
	return _reward_from_pending(save_data.state.pending_spin)

func _on_ad_completed(operation_id: String) -> void:
	if daily_limits.complete_ad(operation_id):
		ad_reward_granted.emit(RouletteConfig.SPINS_PER_AD)
		data_changed.emit()
	else:
		operation_rejected.emit("Esta recompensa ja foi processada ou o limite diario foi atingido.")

func _on_ad_state_changed(state: RewardedAdService.AdState, _operation_id: String) -> void:
	ad_state_changed.emit(state, RewardedAdService.state_label(state))
	data_changed.emit()

func _on_ad_failed(_operation_id: String, reason: String) -> void:
	operation_rejected.emit(reason)

func _on_ad_cancelled(_operation_id: String) -> void:
	operation_rejected.emit("Anuncio cancelado. Nenhum giro foi concedido.")

func _on_counters_changed() -> void:
	data_changed.emit()

func _unique_id(prefix: String) -> String:
	return "%s_%s_%s" % [
		prefix,
		str(int(Time.get_unix_time_from_system() * 1000.0)),
		Crypto.new().generate_random_bytes(12).hex_encode()
	]

func _reward_from_pending(pending: Dictionary) -> Dictionary:
	var reward := RouletteConfig.reward_by_id(str(pending.get("reward_id", "")))
	var content_id := str(pending.get("content_id", ""))
	if not reward.is_empty() and not content_id.is_empty():
		reward["content_id"] = content_id
	return reward
