class_name AIPersonalityProfile
extends Resource

@export var id: StringName = &"strategic"
@export var display_name: String = "Estratégico"
@export_range(0.5, 1.8, 0.01) var offense_multiplier: float = 1.0
@export_range(0.5, 1.8, 0.01) var position_multiplier: float = 1.0
@export_range(0.5, 2.0, 0.01) var safety_multiplier: float = 1.0
@export_range(0.5, 1.8, 0.01) var risk_tolerance: float = 1.0
@export_range(0.0, 2.0, 0.01) var spin_preference: float = 1.0
@export_range(0.0, 2.0, 0.01) var bank_preference: float = 1.0
@export_range(0.0, 0.5, 0.01) var choice_variance: float = 0.08
@export_range(0.7, 1.4, 0.01) var thinking_multiplier: float = 1.0

static func from_descriptor(descriptor: Variant) -> AIPersonalityProfile:
	if descriptor is AIPersonalityProfile:
		return (descriptor as AIPersonalityProfile).duplicate() as AIPersonalityProfile
	var text := String(descriptor).to_lower()
	var profile_id := &"strategic"
	if "defens" in text or "cautel" in text or "seren" in text:
		profile_id = &"defensive"
	elif "efeito" in text or "spin" in text:
		profile_id = &"spin_specialist"
	elif "tabela" in text or "reflex" in text or "caramb" in text:
		profile_id = &"bank_specialist"
	elif "atac" in text or "agress" in text or "aposta" in text:
		profile_id = &"aggressive"
	elif "imprevis" in text or "ritmo" in text:
		profile_id = &"unpredictable"
	elif "precis" in text or "técnic" in text or "controle" in text or "calcul" in text:
		profile_id = &"technical"
	var path := "res://ai/resources/personalities/%s.tres" % String(profile_id)
	var loaded := ResourceLoader.load(path) as AIPersonalityProfile
	return loaded.duplicate() as AIPersonalityProfile if loaded != null else AIPersonalityProfile.new()
