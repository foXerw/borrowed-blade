extends RefCounted
## Optional set effects. All transient charges live for a single encounter.
const Fighter = preload("res://combat/swordsman.gd")
const EchoMove = preload("res://combat/echo_move.gd")
enum Family { ECHO, EDGE, EMBER }
const BY_ID := [0, 0, 0, 0, 1, 1, 1, 2, 1, 2, 2, 2]
const LIMIT := 6
const GUARD_TICKS := 12

signal pulse(family_id: int)
var enabled := false
var counts_by_family: Array[int] = [0, 0, 0]
var serial := 0
var last_fx := -1
var reprisal := false
var _fighter: Fighter
var _first_return := false
var _resonating := false
var _edge_guard := false
var _shield := false


static func family(id: int) -> int:
	return BY_ID[id] if id >= 0 and id < BY_ID.size() else -1


static func _owned(ids: Array) -> Dictionary:
	var found := {}
	for id in ids:
		if id is int and family(id) >= 0:
			found[id] = true
			if found.size() >= LIMIT:
				break
	return found


static func counts(ids: Array) -> Array[int]:
	var tally: Array[int] = [0, 0, 0]
	for id in _owned(ids):
		tally[family(id)] += 1
	return tally


static func offers(ids: Array, seed_value: int, amount := 3) -> Array[int]:
	# Slot one can always finish a pair or quartet if one is within reach.
	# Slot two keeps a different route open. Later slots use the whole remaining pool.
	var result: Array[int] = []
	var owned := _owned(ids)
	if amount <= 0 or owned.size() >= LIMIT:
		return result
	var tally := counts(ids)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var eligible := []
	for id in BY_ID.size():
		if not owned.has(id):
			eligible.append(id)
	while not eligible.is_empty() and result.size() < amount:
		var best := -1
		var pool := []
		for id in eligible:
			var group := family(id)
			var rank := 0
			if result.is_empty():
				rank = [0, 2, 1, 3][tally[group]]
			elif result.size() == 1:
				rank = int(group != family(result[0]))
			if rank > best:
				pool.clear()
				best = rank
			if rank == best:
				pool.append(id)
		var choice: int = pool[random.randi_range(0, pool.size() - 1)]
		eligible.erase(choice)
		result.append(choice)
	return result


func _init(ids: Array, active := true) -> void:
	enabled = active
	if enabled:
		counts_by_family = counts(ids)


func enter(fighter: Fighter) -> void:
	_fighter = fighter
	serial = 0
	last_fx = -1
	reprisal = false
	_resonating = false
	_edge_guard = false
	_shield = false
	_first_return = counts_by_family[Family.ECHO] == 4
	if _first_return and _give(fighter, fighter.rules.quake):
		_emit(Family.ECHO)


func primed(group: int) -> bool:
	if not enabled or _fighter == null:
		return false
	match group:
		Family.ECHO: return (_first_return or _resonating) and _fighter.stored != null
		Family.EDGE: return _edge_guard and _fighter.protection > 0
		Family.EMBER: return _shield
	return false


func on_perfect(acquired: bool) -> void:
	# A fresh capture replaces any resonance lost on a whiff.
	_resonating = counts_by_family[Family.ECHO] >= 2 and not acquired and _fighter.stored != null
	if _resonating:
		_emit(Family.ECHO)


func on_hit(fighter: Fighter) -> void:
	if fighter.mode == Fighter.Mode.CAST:
		var from_full_slot := _resonating
		if (from_full_slot or _first_return) and _give(fighter, fighter.casting):
			# Spend the full-slot bonus first. A returned move cannot refund itself.
			if not from_full_slot:
				_first_return = false
			# A press during hitstop must survive the rest of this cast.
			fighter.rules.counter_buffer = maxi(fighter.rules.counter_buffer, fighter.move.duration - fighter.frame)
			_emit(Family.ECHO)
		if reprisal:
			reprisal = false
			_shield = true
			_emit(Family.EMBER)
	elif fighter.mode == Fighter.Mode.CUT and fighter.index == 2 and counts_by_family[Family.EDGE] >= 2:
		fighter.cooldown = 0
		_edge_guard = fighter.protection <= GUARD_TICKS
		fighter.protection = maxi(fighter.protection, GUARD_TICKS)
		if counts_by_family[Family.EDGE] == 4:
			_give(fighter, fighter.rules.rush)
		_emit(Family.EDGE)


func absorb(fighter: Fighter) -> bool:
	if not _shield or fighter.health <= 0:
		return false
	_shield = false
	_edge_guard = false
	fighter.protection = fighter.rules.hurt_protection
	_emit(Family.EMBER)
	return true


func on_injury(fighter: Fighter) -> void:
	# The arena calls before damage, after both shield and lethal-save checks.
	_edge_guard = false
	if counts_by_family[Family.EMBER] < 2 or fighter.health <= fighter.rules.foe_damage:
		return
	reprisal = counts_by_family[Family.EMBER] == 4
	if _give(fighter, fighter.rules.quake) or reprisal:
		_emit(Family.EMBER)


func on_sacrifice() -> void:
	_resonating = false
	_edge_guard = false


func _give(fighter: Fighter, skill: EchoMove) -> bool:
	if skill == null or fighter.stored != null:
		return false
	# A new imprint never inherits the charge of an earlier missed cast.
	_resonating = false
	fighter.stored = skill
	fighter.body.get_node("Hero").imprint = skill
	return true


func _emit(group: int) -> void:
	last_fx = group
	serial += 1
	pulse.emit(group)
