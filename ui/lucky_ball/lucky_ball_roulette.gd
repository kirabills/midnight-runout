class_name LuckyBallRoulette
extends HBoxContainer
## Apresentação compacta da roleta; usa o mesmo atlas das bolas do gameplay.

const BALL_ATLAS := preload("res://assets/balls/pool_ball_64f_atlas.png")
const COLOR_GOLD := Color("#e5b94f")
const COLOR_TEXT := Color("#f3f6f4")

var _title: Label
var _ball_view: TextureRect
var _result: Label
var _pulse_tween: Tween

func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 7)
	_title = Label.new()
	_title.text = "BOLA DA SORTE"
	_title.add_theme_font_size_override("font_size", 12)
	_title.add_theme_color_override("font_color", COLOR_GOLD)
	add_child(_title)
	_ball_view = TextureRect.new()
	_ball_view.custom_minimum_size = Vector2(34, 34)
	_ball_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ball_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_ball_view)
	_result = Label.new()
	_result.custom_minimum_size.x = 58
	_result.add_theme_font_size_override("font_size", 14)
	_result.add_theme_color_override("font_color", COLOR_TEXT)
	add_child(_result)
	visible = false

func start(_candidates: Array[int], _duration: float, final_ball: bool) -> void:
	visible = true
	_title.text = "ALVO FINAL" if final_ball else "BOLA DA SORTE"
	_result.text = "…"
	modulate = Color.WHITE

func show_step(ball_number: int) -> void:
	_set_ball(ball_number)
	_result.text = "BOLA %d" % ball_number

func confirm(ball_number: int) -> void:
	show_step(ball_number)
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_ball_view.scale = Vector2.ONE
	_ball_view.pivot_offset = _ball_view.size * 0.5
	_pulse_tween = create_tween()
	_pulse_tween.tween_property(_ball_view, "scale", Vector2.ONE * 1.18, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(_ball_view, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func hide_roulette() -> void:
	visible = false

func _set_ball(ball_number: int) -> void:
	var texture := AtlasTexture.new()
	texture.atlas = BALL_ATLAS
	texture.region = BallSpriteSheet.frame_region(clampi(ball_number, 0, 15), 0)
	_ball_view.texture = texture
