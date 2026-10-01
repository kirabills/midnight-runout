class_name EventRewardCard
extends PanelContainer

const SHELL := preload("res://ui/premium/premium_shell.gd")

func setup(reward: EventReward, claimed: bool, accent: Color) -> void:
	name = "EventReward_%s" % reward.reward_id
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(180, 96)
	var style_template := SHELL.panel(accent if not claimed else SHELL.COLOR_GREEN)
	var style := style_template.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style_template.free()
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	box.add_child(SHELL.label(_type_label(reward.reward_type), 10, SHELL.COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var reward_label := SHELL.label(reward.label, 14, SHELL.COLOR_GREEN if claimed else SHELL.COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(reward_label)
	box.add_child(SHELL.label("RECEBIDA" if claimed else "DISPONÍVEL NOS DESAFIOS", 9, SHELL.COLOR_GREEN if claimed else accent, HORIZONTAL_ALIGNMENT_CENTER))

func _type_label(reward_type: StringName) -> String:
	match reward_type:
		&"coins": return "MOEDAS"
		&"xp": return "XP"
		&"box": return "CAIXA"
		&"cue": return "TACO"
		&"cosmetic", &"table_skin": return "COSMÉTICO"
		&"event_currency": return "MOEDA DO EVENTO"
		&"bundle": return "PACOTE"
		_: return String(reward_type).replace("_", " ").to_upper()
