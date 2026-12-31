extends RefCounted
## IDs are persisted in run snapshots. One instance manages a single loadout.
const Fighter = preload("res://combat/swordsman.gd")
const Rules = preload("res://combat/rules.gd")
const Strike = preload("res://combat/strike.gd")
const Weave = preload("res://run/weave.gd")
enum Id {
	BREAK_SEAL, KEEN_EAR, RESONANCE, SIPHON,
	SUNDER, RESERVE, PURSUIT, DEFIANCE,
	FEATHER, MEND, LAST_STAND, EMBERS,
}
const COUNT := 12
const LIMIT := Weave.LIMIT
var weave: Weave
var _owned := {}
var _book: Rules
var _fighter: Fighter
var _charged := false
var _pursuit := false
var _siphoned := false
var _mended := false
var _blocked := false
var _won := false


func _init(ids: Array, enabled := false) -> void:
	weave = Weave.new(ids, enabled)
	for id in ids:
		if id is int and id >= 0 and id < COUNT:
			_owned[id] = true
		if _owned.size() == LIMIT:
			break


func prepare(rules: Rules) -> void:
	# The caller supplies a per-encounter copy after applying enemy modifiers.
	if _book == rules:
		return
	_book = rules
	if Id.KEEN_EAR in _owned:
		rules.perfect_ticks = mini(rules.i_frames, rules.perfect_ticks + 2)
	if Id.FEATHER in _owned:
		rules.recharge = maxi(rules.evade_ticks, rules.recharge - 6)


func enter(fighter: Fighter) -> void:
	_fighter = fighter
	_charged = false
	_pursuit = false
	_siphoned = false
	_mended = false
	_blocked = false
	_won = false
	if weave.enabled:
		weave.enter(fighter)


func on_perfect(fighter: Fighter, acquired: bool) -> void:
	# Resonance belongs to the held move. Acquiring a new one clears a missed cast.
	_charged = Id.RESONANCE in _owned and not acquired and fighter.stored != null
	if weave.enabled:
		weave.on_perfect(acquired)


func primed() -> int:
	if _charged and _fighter.stored != null:
		return Id.RESONANCE
	return Id.PURSUIT if _pursuit else -1


func strike(fighter: Fighter) -> Strike:
	# Called exactly once on confirmed contact. Sample low health before healing.
	var bonus := 5 if Id.DEFIANCE in _owned and fighter.health <= 40 else 0
	if fighter.mode == Fighter.Mode.CAST:
		if Id.BREAK_SEAL in _owned:
			bonus += 6
		if _charged:
			bonus += 16
			_charged = false
		_pursuit = Id.PURSUIT in _owned
		if Id.SIPHON in _owned and not _siphoned:
			_siphoned = true
			_heal(fighter, 10)
	elif fighter.mode == Fighter.Mode.CUT:
		if Id.RESERVE in _owned and fighter.stored != null:
			bonus += 2
		if _pursuit:
			bonus += 10
			_pursuit = false
		if fighter.index == 2:
			if Id.SUNDER in _owned:
				bonus += 5
			if Id.MEND in _owned and not _mended:
				_mended = true
				_heal(fighter, 6)
	if weave.enabled:
		if fighter.stored == null:
			_charged = false
		weave.on_hit(fighter)
	if bonus == 0:
		return fighter.move
	var hit := fighter.move.duplicate() as Strike
	hit.damage += bonus
	return hit


func on_hurt(fighter: Fighter) -> bool:
	if weave.enabled and weave.absorb(fighter):
		return true
	if _blocked or Id.LAST_STAND not in _owned or fighter.stored == null or (
			fighter.health <= 0 or fighter.health > fighter.rules.foe_damage):
		if weave.enabled:
			if fighter.stored == null:
				_charged = false
			weave.on_injury(fighter)
		return false
	_blocked = true
	_charged = false
	fighter.stored = null
	fighter.body.get_node("Hero").imprint = null
	fighter.counter_queue = 0
	fighter.protection = fighter.rules.hurt_protection
	if weave.enabled:
		weave.on_sacrifice()
	return true


func win(fighter: Fighter) -> void:
	if not _won and Id.EMBERS in _owned:
		_heal(fighter, 5)
	_won = true


func _heal(fighter: Fighter, amount: int) -> void:
	if fighter.health > 0:
		fighter.health = mini(fighter.rules.max_hp, fighter.health + amount)
