class_name ChallengeShotRules
extends RefCounted

# One bounded ledger per table, reset at shot start. No event list or per-frame polling.
var config: Dictionary = {}
var modifiers: Array = []
var targets: Array = []
var blockers: Array = []
var remaining: Array[int] = []
var pocketed_targets: Array[int] = []
var first_contact := -1
var cushion_mask := 0
var cue_bank_before_contact := false
var bank_pot := false
var spin_pot := false
var spin_strength := 0.0
var failure := ""

func configure(value: Dictionary) -> void:
	config = value
	modifiers = config.get("modifiers", [])
	targets = config.get("target_numbers", [])
	blockers = config.get("blocker_numbers", [])

func begin(active_targets: Array[int], spin: Vector2) -> void:
	remaining.assign(active_targets)
	remaining.sort()
	pocketed_targets.clear()
	first_contact = -1
	cushion_mask = 0
	cue_bank_before_contact = false
	bank_pot = false
	spin_pot = false
	spin_strength = spin.length()
	failure = ""

func contact(first_number: int, second_number: int) -> void:
	if modifiers.has("no_blocker_contact") and (blockers.has(first_number) or blockers.has(second_number)):
		_fail("Você atingiu a bola bloqueadora %d." % (first_number if blockers.has(first_number) else second_number))
	if first_contact < 0 and (first_number == 0 or second_number == 0):
		first_contact = second_number if first_number == 0 else first_number
		cue_bank_before_contact = (cushion_mask & 1) != 0
		if modifiers.has("order_required") and not remaining.is_empty() and first_contact != remaining[0]:
			_fail("Acerte primeiro a bola %d; você atingiu a %d." % [remaining[0], first_contact])

func cushion(number: int) -> void:
	cushion_mask |= 1 << number
	if modifiers.has("no_cue_rail") and number == 0:
		_fail("A bola branca tocou uma tabela.")
	if modifiers.has("no_rails"):
		_fail("A bola %d tocou uma tabela." % number)

func pocket(number: int, pocket_index: int) -> void:
	if blockers.has(number) and (modifiers.has("protected_blockers") or modifiers.has("no_blocker_contact")):
		_fail("Você encaçapou a bola bloqueadora %d." % number)
	if not targets.has(number):
		return
	if modifiers.has("order_required") and not remaining.is_empty() and number != remaining[0]:
		_fail("Encaçape primeiro a bola %d; caiu a %d." % [remaining[0], number])
	var required_pocket: int = int(config.get("required_pocket", -1))
	if required_pocket >= 0 and pocket_index != required_pocket:
		_fail("A bola %d caiu na caçapa errada. Use a %s." % [number, ChallengeContent.pocket_name(required_pocket)])
	remaining.erase(number)
	pocketed_targets.append(number)
	bank_pot = bank_pot or (cushion_mask & (1 << number)) != 0 or cue_bank_before_contact
	spin_pot = spin_pot or spin_strength >= 0.22

func finish(scratch: bool) -> String:
	if scratch and not targets.has(0):
		_fail("Você encaçapou a bola branca.")
	if modifiers.has("pot_each_shot") and pocketed_targets.is_empty():
		_fail("Você precisa encaçapar um alvo em cada tacada.")
	if modifiers.has("exactly_one") and pocketed_targets.size() != 1:
		_fail("Encaçape exatamente um alvo por tacada.")
	return failure

func _fail(message: String) -> void:
	if failure.is_empty():
		failure = message
