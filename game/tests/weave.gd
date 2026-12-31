extends "res://tests/relics.gd"
## Confirmed contacts use real fighter states. Rewards are sampled without touching profile data.
const Weave = preload("res://run/weave.gd")
const Tide = preload("res://actors/warden/tide.gd")
const ECHO := Weave.Family.ECHO
const EDGE := Weave.Family.EDGE
const EMBER := Weave.Family.EMBER
const SEEDS := 512
var events: Array[int] = []


func _initialize() -> void:
	base = load("res://combat/sparring.tres")
	_classic()
	_echo()
	_edge()
	_ember()
	_mixed()
	_rewards()
	_reachability()
	check(completed == 7, "all weave groups completed")
	check(base.counter_buffer == 16 and base.rush.damage == 32, "no shared resource mutations")
	hero.free()
	print("Weave: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _wear(ids: Array, carry := -1) -> void:
	events.clear()
	var rules := base.duplicate(true) as Rules
	f = Fighter.new(hero, rules)
	f.reset(Vector2(82, 139))
	if carry == 0:
		f.stored = rules.rush
	elif carry == 1:
		f.stored = rules.quake
	elif carry in [3, 4]:
		f.stored = Tide.move_for(rules, carry, 139)
	kit = Relics.new(ids, true)
	kit.weave.pulse.connect(_event)
	kit.prepare(rules)
	kit.enter(f)


func _event(group: int) -> void:
	events.append(group)


func _cast_hit() -> Strike:
	f._cast(200)
	f.frame = f.move.windup
	f.connected = true
	return kit.strike(f)


func _classic() -> void:
	_equip([0, 1, 2, 3])
	check(not kit.weave.enabled and not f.stored, "no auto slot in classic")
	_borrow_move()
	_borrow_move()
	_cast_hit()
	check(not f.stored and kit.weave.serial == 0 and f.rules.counter_buffer == 16, "no classic refund")
	_equip([4, 5, 6, 8])
	f.cooldown = 29
	_cut(2)
	check(not f.stored and f.cooldown == 29 and f.protection == 0, "no classic finisher guard")
	_equip([7, 9, 10, 11])
	check(not kit.on_hurt(f) and not f.stored and not kit.weave.reprisal, "no classic injury bonus")
	completed += 1


func _echo() -> void:
	_wear([0, 2])
	_borrow_move()
	check(not kit.weave.primed(ECHO), "one capture is insufficient")
	_borrow_move(true)
	_borrow_move(true)
	check(f.stored == f.rules.rush and kit.weave.primed(ECHO), "second perfect keeps original")
	check(_cast_hit().damage == 54, "regular charm bonus still applies")
	check(f.stored == f.rules.rush and not kit.weave.primed(ECHO), "one refund only")
	check(hero.get_node("Hero").imprint == f.stored, "refund shown immediately")
	check(_cast_hit().damage == 38 and not f.stored, "no feedback loop")
	_wear([0, 1, 2, 3])
	check(f.stored == f.rules.quake and kit.weave.primed(ECHO), "start loaded")
	_borrow_move()
	_cast_hit()
	check(f.stored == f.rules.quake and kit.weave.primed(ECHO), "save first refund for later")
	_cast_hit()
	check(f.stored == f.rules.quake and not kit.weave.primed(ECHO), "second refund consumed")
	_cast_hit()
	check(not f.stored and kit.weave.serial == events.size() and kit.weave.last_fx == ECHO, "all echo pulses")
	for kind in [0, 1, 3, 4]:
		_wear([0, 1, 2, 3], kind)
		check(f.stored.kind == kind and events.is_empty(), "carried skill never replaced")
		_cast_hit()
		check(f.stored.kind == kind, "return current technique")
		f.press(&"counter")
		check(f.counter_queue >= f.move.duration - f.frame, "immediate input covers remaining cast")
		var end: int = f.move.duration
		for frame in range(f.frame, end):
			f._advance(0, 25)
			f.counter_queue = maxi(0, f.counter_queue - 1)
		check(f.mode == Fighter.Mode.CAST and f.frame == 0 and f.stored == null, "buffered second cast")
		if kind in [3, 4]:
			check(f.casting.flight == -1, "return locks a fresh direction")
		kit.strike(f)
		check(not f.stored, "first cast benefit cannot chain forever")
	completed += 1


func _edge() -> void:
	_wear([4, 8])
	f.cooldown = 18
	f.oath = Fighter.Oath.GALE
	f._cut(1, 0, 160, true)
	kit.strike(f)
	check(f.cooldown == 18 and f.protection == 0, "gale draw is the second cut")
	f._cut(2, 0, 160)
	check(f.cooldown == 18 and not kit.weave.primed(EDGE), "no reward before contact")
	f.connected = true
	kit.strike(f)
	check(f.cooldown == 0 and f.protection == 12 and not f.stored, "pair enables escape")
	f.press(&"evade")
	f._advance(1, 160)
	check(f.mode == Fighter.Mode.DASH and kit.weave.primed(EDGE), "finisher cancels into a new dash")
	for i in 11:
		f._advance(1, 160)
	check(not kit.weave.primed(EDGE) and not f.invulnerable(), "guard expires at twelve ticks")
	_wear([4, 5, 6, 8])
	check(_cut(2).damage == 23 and f.stored == f.rules.rush, "finisher adds rush after damage sample")
	_cast_hit()
	check(_cut(0).damage == 20, "rush primes pursuit on next slash")
	_wear([4, 5, 6, 8], 4)
	f.protection = 28
	check(_cut(2).damage == 25 and f.stored.kind == 4, "preserve carried crash and reserve bonus")
	check(f.protection == 28 and not kit.weave.primed(EDGE), "longer protection never shortened")
	completed += 1


func _ember() -> void:
	_wear([7, 11])
	check(not kit.on_hurt(f), "pair does not block injury")
	f.take_hit(1)
	check(f.stored == f.rules.quake and f.health == 84 and not kit.weave.reprisal, "paid HP for quake")
	_cast_hit()
	check(not kit.weave.primed(EMBER), "no shield at two pieces")
	_wear([7, 9, 10, 11], 3)
	check(not kit.on_hurt(f) and f.stored.kind == 3, "existing move preserved on injury")
	f.take_hit(-1)
	check(kit.weave.reprisal and not kit.weave.primed(EMBER), "retaliation is pending")
	f._cast(173)
	check(kit.weave.reprisal, "a whiff cannot grant a shield")
	_borrow_move()
	_cast_hit()
	check(kit.weave.primed(EMBER) and not kit.weave.reprisal, "counter earns one shield")
	f.health = f.rules.foe_damage
	f.protection = 0
	_borrow_move()
	check(kit.on_hurt(f) and f.stored != null, "shield takes priority over lethal sacrifice")
	check(not kit.weave.primed(EMBER) and not kit.weave.reprisal, "blocked hit cannot rearm")
	f.protection = 0
	check(kit.on_hurt(f) and f.stored == null, "lethal sacrifice still available once")
	check(not kit.on_hurt(f) and not f.stored, "lethal hit cannot generate an emergency move")
	kit.enter(f)
	check(kit.weave.serial == 0 and not kit.weave.primed(EMBER), "no shield leaks between rooms")
	completed += 1


func _mixed() -> void:
	_wear([0, 2, 4, 5, 6, 8])
	_borrow_move(true)
	_borrow_move()
	f._cast(275)
	_cut(2)
	check(f.stored == f.rules.rush and not kit.weave.primed(ECHO), "finisher resets stale charge after miss")
	check(_cast_hit().damage == 38 and not f.stored, "missed resonance not transferred")
	_wear([1, 2, 7, 9, 10, 11], 3)
	_borrow_move()
	check(not kit.on_hurt(f), "mixed build takes damage")
	f.take_hit(-1)
	_cast_hit()
	check(kit.weave.primed(EMBER) and f.stored.kind == 3, "same return both shields and refunds")
	check(events == [ECHO, EMBER, ECHO, EMBER], "each mixed trigger emits its own pulse")
	_wear([0, 2, 4, 8, 7, 9])
	check(kit.weave.counts_by_family == [2, 2, 2], "three active pairs")
	kit.on_hurt(f)
	f.take_hit(1)
	f.protection = 0
	_borrow_move()
	_cast_hit()
	_cut(2)
	check(f.stored == f.rules.quake and kit.weave.primed(EDGE), "three pairs interact")
	completed += 1


func _rewards() -> void:
	check(Weave.family(-1) == -1 and Weave.family(12) == -1, "invalid IDs are never a family")
	check(Weave.counts([0, 0, -1, 12, 5, 8, 7, "3"]) == [1, 2, 1], "deduplicate and validate")
	check(Weave.offers([], 5, 0).is_empty(), "zero offers requested")
	check(Weave.offers([0, 1, 2, 3, 4, 5], 10).is_empty(), "no slot left")
	check(Weave.offers([0, 1], 77, 20).size() == 10, "bounded by remaining pool")
	var eligible := {}
	for seed_value in 128:
		var options := Weave.offers([0, 1, 2, 4], seed_value)
		check(options[0] == 3 and Weave.family(options[1]) != ECHO, "finish a quartet first")
		check(options == Weave.offers([4, 2, 1, 0], seed_value), "independent of inventory order")
		eligible[str(options)] = true
	check(eligible.size() >= 25, "reroll changes the remaining options")
	completed += 1


func _reachability() -> void:
	var mains: Array[int] = [0, 0, 0]
	var split := 0
	var mixed := 0
	var mixed_roll := 0
	for run_seed in SEEDS:
		for style in 3:
			var ids := []
			for room in Weave.LIMIT:
				var value := run_seed * 719 + room * 101
				var n := 2 if room % 2 == 0 else 3
				var options := Weave.offers(ids, value, n)
				var before := Weave.counts(ids)
				if style == 2 and before[Weave.family(_spread(options, before))] >= 2:
					options = Weave.offers(ids, value + 17, n)
				for id in options:
					check(id not in ids and options.count(id) == 1 and Weave.family(id) >= 0, "unique valid offer")
				ids.append(options[0] if style == 0 else _spread(options, before))
			var after := Weave.counts(ids)
			if style == 0 and 4 in after and 2 in after:
				split += 1
				mains[after.find(4)] += 1
			elif style == 1 and after == [2, 2, 2]:
				mixed += 1
			elif style == 2 and after == [2, 2, 2]:
				mixed_roll += 1
	print("%d seeds, focus 4+2: %d main %s, mix 2+2+2: %d, mix with reroll: %d" % [
		SEEDS, split, mains, mixed, mixed_roll])
	check(split == SEEDS and mains.min() > 100, "all three focused builds reachable")
	check(mixed * 2 >= SEEDS and mixed_roll >= mixed, "mixed builds and reroll value")
	completed += 1


func _spread(options: Array[int], tally: Array[int]) -> int:
	var id := options[0]
	for choice in options:
		if tally[Weave.family(choice)] < tally[Weave.family(id)]:
			id = choice
	return id
