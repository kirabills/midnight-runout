class_name CommerceFlow
extends RefCounted
## Fluxo de comércio e configurações da aplicação.
##
## Mantém a compatibilidade com o AppRoot durante a migração: o root ainda
## controla a árvore visual e expõe as ações públicas, enquanto este objeto
## concentra a montagem das cenas de compra, coleção e configurações.

const COIN_STORE_SCENE := preload("res://ui/screens/coin_store_screen.tscn")
const ROULETTE_SCENE := preload("res://ui/roulette/roulette_screen.tscn")
const INVENTORY_SCENE := preload("res://ui/screens/inventory_screen.tscn")
const PREMIUM_INVENTORY_SCENE := preload("res://ui/premium/inventory_screen.tscn")
const SETTINGS_SCENE := preload("res://ui/premium/settings_screen.tscn")
const PREMIUM_SHOP_SCENE := preload("res://ui/premium/shop_screen.tscn")
const PREMIUM_SHELL := preload("res://ui/premium/premium_shell.gd")
const RUNTIME_PREFERENCES := preload("res://ui/core/runtime_preferences.gd")
const SHOP_RESOURCE_PATHS: Array[String] = [
	"res://assets/cues/cue_atlas_premium_redesign.png",
	"res://assets/cues/cue_atlas_professional_2_redesign.png",
]

var _app_root: Control
var _applied_settings: Dictionary = {}

func _init(app_root: Control) -> void:
	_app_root = app_root
	_applied_settings = Dictionary(SaveService.data.get("settings", {})).duplicate(true)

func show_coin_store() -> void:
	_app_root.set("screen", &"coin_store")
	_app_root.call("_clear_screen")
	var root_box := COIN_STORE_SCENE.instantiate() as VBoxContainer
	var safe_root := _app_root.get("safe_root") as MarginContainer
	safe_root.add_child(root_box)
	root_box.build(Callable(_app_root, "show_main_menu"), int(_app_root.call("_responsive_menu_columns")))

func show_roulette() -> void:
	_app_root.set("screen", &"roulette")
	_app_root.call("_clear_screen")
	var roulette_shell := VBoxContainer.new()
	roulette_shell.name = "PremiumRouletteScreen"
	roulette_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roulette_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roulette_shell.alignment = BoxContainer.ALIGNMENT_BEGIN
	roulette_shell.add_theme_constant_override("separation", 7)
	var safe_root := _app_root.get("safe_root") as MarginContainer
	safe_root.add_child(roulette_shell)
	var roulette_screen := ROULETTE_SCENE.instantiate() as VBoxContainer
	roulette_screen.name = "RouletteScreen"
	roulette_shell.add_child(roulette_screen)
	var window_size := DisplayServer.window_get_size()
	var roulette_compact := bool(_app_root.call("_is_compact_layout")) or window_size.x < 1000 or window_size.x < window_size.y
	roulette_screen.build(Callable(_app_root, "show_main_menu"), roulette_compact)
	roulette_shell.add_child(PREMIUM_SHELL.bottom_navigation(_app_root, &"roulette"))

func show_inventory(category: String = "cues", focus_id: String = "") -> void:
	_app_root.set("screen", &"inventory")
	_app_root.call("_clear_screen")
	CosmeticManager.refresh_unlocks()
	var inventory := PREMIUM_INVENTORY_SCENE.instantiate() as VBoxContainer
	var safe_root := _app_root.get("safe_root") as MarginContainer
	safe_root.add_child(inventory)
	inventory.build(_app_root, category, focus_id)

func show_legacy_inventory(category: String = "all") -> void:
	_app_root.set("screen", &"inventory")
	_app_root.call("_clear_screen")
	CosmeticManager.refresh_unlocks()
	var inventory_screen := INVENTORY_SCENE.instantiate() as VBoxContainer
	var safe_root := _app_root.get("safe_root") as MarginContainer
	safe_root.add_child(inventory_screen)
	inventory_screen.build(_app_root, Callable(_app_root, "show_main_menu"), category)

func show_shop(focus_id: String = "", category: String = "featured") -> void:
	await LoadingManager.preload_resources(SHOP_RESOURCE_PATHS, &"shop")
	_app_root.set("screen", &"shop")
	_app_root.call("_clear_screen")
	var shop := PREMIUM_SHOP_SCENE.instantiate() as VBoxContainer
	var safe_root := _app_root.get("safe_root") as MarginContainer
	safe_root.add_child(shop)
	shop.build(_app_root, focus_id, category)

func show_customization(category: String = "cue", focus_id: String = "") -> void:
	var shop_category := category
	match category:
		"cue": shop_category = "cues"
		"cloth", "effects", "shot_effect", "ball_effect", "pocket_effect", "trajectory": shop_category = "cosmetics"
		"powerup", "powerups": shop_category = "others"
	await show_shop(focus_id, shop_category)
	_app_root.set("screen", &"customization")

func show_powerup_shop() -> void:
	await show_shop("", "others")
	_app_root.set("screen", &"powerup_shop")

func confirm_purchase(kind: String, item_id: String, category: String) -> void:
	if _app_root.get("modal") != null:
		return
	var item_name := "Item"
	var price := 0
	match kind:
		"cue":
			var cue_data := GameContent.cue(item_id)
			item_name = String(cue_data.get("name", item_name))
			price = int(cue_data.get("price", 0))
		"cosmetic":
			var cosmetic_data := CosmeticData.item(item_id)
			item_name = String(cosmetic_data.get("name", item_name))
			price = int(cosmetic_data.get("price", 0))
		"powerup":
			for powerup: Dictionary in GameContent.POWERUPS:
				if String(powerup.get("id", "")) == item_id:
					item_name = String(powerup.get("name", item_name))
					price = int(powerup.get("price", 0))
					break
	var dialog := _app_root.call("_modal_panel", Vector2(500, 320)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	dialog.add_child(box)
	box.add_child(_app_root.call("_label", "CONFIRMAR COMPRA", 28, Color("#e5b94f"), HORIZONTAL_ALIGNMENT_CENTER))
	var copy := _app_root.call("_label", "Comprar %s por %s moedas?" % [item_name, _app_root.call("_format_number", price)], 17, Color("#f3f6f4"), HORIZONTAL_ALIGNMENT_CENTER) as Label
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(copy)
	box.add_child(_app_root.call("_label", "Saldo atual: %s moedas" % _app_root.call("_format_number", int(SaveService.data.get("coins", 0))), 13, Color("#aab7b4"), HORIZONTAL_ALIGNMENT_CENTER))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	actions.add_child(_app_root.call("_button", "CANCELAR", Callable(_app_root, "_close_modal")))
	actions.add_child(_app_root.call("_button", "COMPRAR", complete_purchase.bind(kind, item_id, category, price), true))

func complete_purchase(kind: String, item_id: String, category: String, price: int) -> void:
	_app_root.call("_close_modal")
	var purchased := false
	match kind:
		"cue": purchased = SaveService.buy_cue(item_id, price)
		"cosmetic": purchased = bool(CosmeticManager.purchase(item_id).get("ok", false))
		"powerup": purchased = SaveService.buy_powerup(item_id, price)
	if purchased:
		show_shop(item_id, category)
	else:
		show_not_enough_coins()

func equip_cue(cue_id: String) -> void:
	if not SaveService.select_cue(cue_id):
		return
	_app_root.set("current_cue", GameContent.cue(cue_id))
	if _app_root.get("screen") == &"inventory":
		_app_root.call("show_inventory", "cues", cue_id)
	else:
		show_shop(cue_id, "cues")

func equip_cosmetic(item_id: String, category: String) -> void:
	if not CosmeticManager.equip(item_id):
		return
	if _app_root.get("screen") == &"inventory":
		_app_root.call("show_inventory", category, item_id)
	else:
		show_shop(item_id, category)

func show_not_enough_coins() -> void:
	var dialog := _app_root.call("_modal_panel", Vector2(430, 250)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	dialog.add_child(box)
	box.add_child(_app_root.call("_label", "MOEDAS INSUFICIENTES", 24, Color("#e5b94f"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_label", "Vença rivais ou visite a loja para ganhar moedas.", 16, Color("#aab7b4"), HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_app_root.call("_button", "ABRIR LOJA DE MOEDAS", func() -> void:
		_app_root.call("_close_modal")
		show_coin_store(), true))
	box.add_child(_app_root.call("_button", "ENTENDI", Callable(_app_root, "_close_modal"), true))

func on_store_updated() -> void:
	if _app_root.get("screen") == &"coin_store" and _app_root.get("modal") == null:
		show_coin_store()

func on_purchase_completed(_product_id: String, coins: int) -> void:
	on_monetization_message("Compra validada: +%d moedas." % coins)

func on_reward_completed(coins: int) -> void:
	on_monetization_message("Recompensa recebida: +%d moedas." % coins)

func on_monetization_message(message: String) -> void:
	if not _app_root.is_inside_tree():
		return
	if _app_root.get("screen") == &"coin_store":
		show_coin_store()
	var dialog := _app_root.call("_modal_panel", Vector2(480, 250)) as PanelContainer
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	dialog.add_child(box)
	box.add_child(_app_root.call("_label", "COFRE DE MOEDAS", 25, Color("#e5b94f"), HORIZONTAL_ALIGNMENT_CENTER))
	var copy := _app_root.call("_label", message, 15, Color("#f3f6f4"), HORIZONTAL_ALIGNMENT_CENTER) as Label
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(copy)
	box.add_child(_app_root.call("_button", "CONTINUAR", Callable(_app_root, "_close_modal"), true))

func show_settings() -> void:
	if _app_root.get("modal") != null:
		return
	var game := _app_root.get("game") as PoolSimulation
	var was_playing: bool = _app_root.get("screen") == &"match" and game != null
	if was_playing:
		game.paused = true
	var dialog := _app_root.call("_modal_panel", Vector2(1210, 660)) as PanelContainer
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#061317e8")
	panel_style.border_color = Color("#47cdd5")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(18)
	panel_style.shadow_color = Color(0, 0, 0, 0.72)
	panel_style.shadow_size = 18
	panel_style.shadow_offset = Vector2(0, 8)
	dialog.add_theme_stylebox_override("panel", panel_style)
	dialog.clip_contents = true
	var settings_view := SETTINGS_SCENE.instantiate() as PremiumSettingsScreen
	settings_view.name = "SettingsScreen"
	settings_view.finished.connect(_on_settings_finished.bind(was_playing))
	settings_view.credits_requested.connect(_on_settings_credits_requested)
	settings_view.quit_requested.connect(_on_settings_quit_requested)
	dialog.add_child(settings_view)
	settings_view.build(_app_root, was_playing)

func _on_settings_finished(saved: bool, was_playing: bool) -> void:
	_app_root.call("_close_modal")
	if saved:
		apply_preferences(SaveService.data.settings)
	var game := _app_root.get("game") as PoolSimulation
	if was_playing and game != null:
		game.paused = false

func apply_preferences(settings: Dictionary) -> void:
	AudioService.apply_audio_settings(settings)
	var language := String(settings.get("language", "pt_BR"))
	if TranslationServer.get_locale() != language:
		TranslationServer.set_locale(language)
	RUNTIME_PREFERENCES.apply(_app_root, _applied_settings, settings)
	_applied_settings = settings.duplicate(true)

func _on_settings_credits_requested() -> void:
	_app_root.call("_close_modal")
	_app_root.call("show_credits")

func _on_settings_quit_requested() -> void:
	_app_root.call("_close_modal")
	_app_root.call("show_quit_confirmation")
