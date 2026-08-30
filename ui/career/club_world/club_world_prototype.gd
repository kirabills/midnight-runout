extends Control

@onready var club_world: CareerClubWorld = $ClubWorld

func _ready() -> void:
	club_world.configure({
		"club":{
			"name":"Clube Aurora",
			"development_stage":3,
			"facilities":{"arena":2, "reception":1, "bar":2, "shop":2},
			"construction_projects":[],
		},
		"club_business":{"customers":{"last_visitors":54}},
	})
	if "--capture-club-world-prototype" in OS.get_cmdline_user_args():
		_capture_and_exit.call_deferred()

func _capture_and_exit() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var image: Image = get_viewport().get_texture().get_image()
	if image == null:
		push_error("CLUB WORLD PROTOTYPE: viewport sem textura para captura")
		get_tree().quit(1)
		return
	var error: Error = image.save_png("res://.tooling/capture-club-world-prototype.png")
	if error != OK:
		push_error("CLUB WORLD PROTOTYPE: falha ao salvar captura (%s)" % error_string(error))
		get_tree().quit(1)
		return
	print("CLUB WORLD PROTOTYPE: PASS • cena física capturada sem UI")
	get_tree().quit(0)
