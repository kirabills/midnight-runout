extends SceneTree

const CLOUD_STORAGE_PLATFORM_POLICY := preload("res://systems/player_profile/cloud_storage_platform_policy.gd")

var failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var cosmetic_manager := root.get_node_or_null("CosmeticManager")
	var save_service := root.get_node_or_null("SaveService")
	_expect(cosmetic_manager != null and save_service != null, "Autoloads de cosméticos e save precisam estar ativos")
	_test_catalog()
	_test_defaults_and_sets()
	_test_pool_reuse()
	if cosmetic_manager != null and save_service != null:
		_test_inventory_and_equipment(cosmetic_manager, save_service)
		_test_android_quality_cap(cosmetic_manager)
	_test_android_cloud_transfer_guard()
	_test_visual_only_simulation()
	_test_network_id()
	_test_official_store_integration()
	if failures == 0:
		print("COSMETIC TESTS PASS: catálogo • inventário • preview • física neutra • pool • multiplayer")
	quit(0 if failures == 0 else 1)

func _test_catalog() -> void:
	var ids: Dictionary = {}
	var categories: Dictionary = {}
	for item_data in CosmeticData.ITEMS:
		var item_id := String(item_data.get("id", ""))
		_expect(not item_id.is_empty() and not ids.has(item_id), "Todo cosmético precisa de ID único")
		ids[item_id] = true
		categories[String(item_data.get("category", ""))] = true
		_expect(CosmeticData.RARITIES.has(String(item_data.get("rarity", ""))), "Raridade inválida em %s" % item_id)
		for forbidden_key in ["power", "aim", "spin", "control", "mass", "radius", "friction", "restitution"]:
			_expect(not item_data.has(forbidden_key), "%s não pode definir o atributo físico %s" % [item_id, forbidden_key])
	for required_category in ["cue", "table", "cloth", "balls", "shot_effect", "ball_effect", "pocket_effect", "trajectory"]:
		_expect(categories.has(required_category), "Categoria cosmética ausente: %s" % required_category)

func _test_defaults_and_sets() -> void:
	var defaults := CosmeticData.defaults()
	for slot in CosmeticData.DEFAULT_EQUIPPED:
		var item_id := String(Dictionary(defaults.equipped).get(slot, ""))
		_expect(Array(defaults.owned).has(item_id), "Item padrão equipado precisa estar no inventário")
		_expect(CosmeticData.category_for_item(item_id) == String(slot), "Item padrão precisa ocupar o slot correto")
	for set_data in CosmeticData.SETS:
		var cue_id := String(set_data.get("cue_id", ""))
		_expect(GameContent.cues().any(func(cue_data: Dictionary) -> bool: return String(cue_data.id) == cue_id), "Conjunto deve usar um taco existente: %s" % cue_id)
		for item_id in set_data.items:
			_expect(not CosmeticData.item(String(item_id)).is_empty(), "Conjunto referencia ID inexistente: %s" % String(item_id))

func _test_pool_reuse() -> void:
	var pool := CosmeticEffectPool.new(4)
	for index in range(12):
		pool.spawn("neon", Vector2(index, index), Vector2.RIGHT, Color.CYAN, 0.1, 2.0, 3)
	_expect(pool._entries.size() == 4, "Pool cosmético não pode crescer após a pré-alocação")
	pool.advance(0.11)
	_expect(pool.active_entries().is_empty(), "Entradas expiradas precisam voltar ao pool")
	_expect(pool.entries().size() == 4, "Leitura do pool para renderizacao nao pode alocar outra capacidade")

func _test_android_quality_cap(manager: Node) -> void:
	_expect(manager.resolve_effect_quality(&"ultra", &"low", true) == &"low", "Android LOW deve limitar efeitos ultra para evitar spikes")
	_expect(manager.resolve_effect_quality(&"ultra", &"medium", true) == &"medium", "Android MEDIUM deve limitar efeitos ultra ao orçamento medio")
	_expect(manager.resolve_effect_quality(&"ultra", &"high", true) == &"high", "Android HIGH ainda deve evitar o custo ultra")
	_expect(manager.resolve_effect_quality(&"ultra", &"low", false) == &"ultra", "Desktop deve preservar a escolha explicita do jogador")

func _test_android_cloud_transfer_guard() -> void:
	_expect(CLOUD_STORAGE_PLATFORM_POLICY.native_transfers_supported("Android"), "Android deve enviar e baixar o mesmo save da conta")
	_expect(CLOUD_STORAGE_PLATFORM_POLICY.native_transfers_supported("Windows"), "Cloud save deve permanecer ativo no desktop")

func _test_inventory_and_equipment(manager: Node, save_service: Node) -> void:
	var original_state: Dictionary = manager.state.duplicate(true)
	var original_data: Dictionary = save_service.data.duplicate(true)
	var original_persistence: bool = manager.persistence_enabled
	manager.persistence_enabled = false
	manager.state = manager.normalize(CosmeticData.defaults())
	save_service.data.coins = 50000
	var purchase: Dictionary = manager.purchase("table_modern")
	_expect(bool(purchase.get("ok", false)), "Cosmético disponível deve poder ser comprado com moedas")
	_expect(manager.equip("table_modern"), "Cosmético adquirido deve poder ser equipado")
	var loadout: Dictionary = manager.match_loadout()
	_expect(String(Dictionary(loadout.ids).get("table", "")) == "table_modern", "Loadout deve persistir somente o ID equipado")
	var restored: Dictionary = manager.normalize(manager.state.duplicate(true))
	_expect(String(Dictionary(restored.equipped).get("table", "")) == "table_modern", "Equipamento deve sobreviver ao ciclo de serialização e normalização")
	var migrated: Dictionary = save_service._migrate({"version":9, "settings":{"graphics":"low"}})
	_expect(migrated.has("cosmetics") and String(Dictionary(migrated.cosmetics).get("quality", "")) == "auto", "Save antigo deve receber cosméticos padrão sem erro")
	manager.state = original_state
	save_service.data = original_data
	manager.persistence_enabled = original_persistence

func _test_visual_only_simulation() -> void:
	var simulation := PoolSimulation.new()
	var cue := GameContent.cue("aurora")
	simulation.configure_content(cue, GameContent.REGIONS[0])
	var physical_before := [simulation.cue_power_multiplier, simulation.cue_spin_multiplier, simulation.cue_aim_multiplier, simulation.cue_control_multiplier, PoolSimulation.BALL_RADIUS]
	var loadout := CosmeticData.defaults()
	loadout = {
		"ids": CosmeticData.DEFAULT_EQUIPPED.duplicate(true),
		"cue": CosmeticData.item("cue_equipment"),
		"table": CosmeticData.item("table_neon"),
		"cloth": CosmeticData.item("cloth_neon"),
		"balls": CosmeticData.item("balls_neon"),
		"shot_effect": CosmeticData.item("shot_neon"),
		"ball_effect": CosmeticData.item("ball_fx_energy"),
		"pocket_effect": CosmeticData.item("pocket_neon"),
		"trajectory": CosmeticData.item("trajectory_neon"),
	}
	simulation.configure_cosmetics(loadout, &"low")
	var physical_after := [simulation.cue_power_multiplier, simulation.cue_spin_multiplier, simulation.cue_aim_multiplier, simulation.cue_control_multiplier, PoolSimulation.BALL_RADIUS]
	_expect(physical_before == physical_after, "Aplicar cosméticos não pode mudar física ou atributos")
	_expect(simulation.cue_design_index == int(cue.sprite_index) and simulation.cosmetic_cue_content_id == String(cue.id) and simulation.table_cosmetic_style == "neon", "Loadout deve preservar o taco atual e alcançar o renderer visual")
	simulation.free()

func _test_network_id() -> void:
	var packet := PoolStateCodec.encode_cue_pose(3, 0.2, 0.5, Vector2.ZERO, PoolStateCodec.CuePhase.PREPARE, "cue_28")
	var decoded := PoolStateCodec.decode(packet)
	_expect(String(decoded.get("cosmetic_cue_id", "")) == "cue_28", "Multiplayer deve transmitir o taco atual por ID")
	_expect(packet.size() < 96, "ID cosmético não deve inflar desnecessariamente o pacote de pose")

func _test_official_store_integration() -> void:
	var shop_source := FileAccess.get_file_as_string("res://ui/premium/shop_screen.gd")
	var coordinator_source := FileAccess.get_file_as_string("res://ui/app/match_coordinator.gd")
	_expect(shop_source.contains('"label":"TACOS"') and shop_source.contains('"label":"COSMÉTICOS"'), "Tacos atuais e demais visuais devem existir na área Equipamentos")
	_expect(coordinator_source.contains("CosmeticManager.match_loadout()"), "Partidas devem usar o loadout global")

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error("COSMETIC TEST FAIL: %s" % message)
