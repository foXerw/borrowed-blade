extends SceneTree
## Exercise actual move resources and the player's capture, cast and combo transitions.
const Relics = preload("res://run/relics.gd")
const Fighter = preload("res://combat/swordsman.gd")
const Strike = preload("res://combat/strike.gd")
const Rules = preload("res://combat/rules.gd")
const Warden = preload("res://actors/warden/warden.gd")
const Avatar = preload("res://actors/player/player.tscn")
var base: Rules
var hero := Avatar.instantiate()
var f: Fighter
var kit: Relics
var checks := 0
var failures := 0
var completed := 0


func _initialize() -> void:
	base = load("res://combat/sparring.tres")
	_setup()
	_borrow()
	_blade()
	_survival()
	_combinations()
	check(completed == 5, "all relic groups finished")
	check(base.max_hp == 100 and base.perfect_ticks == 5 and base.recharge == 36, "shared rules unchanged")
	check(base.rush.damage == 32 and base.quake.damage == 36 and base.cuts[2].damage == 18, "shared moves unchanged")
	hero.free()
	print("Relics: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 10:
			printerr("FAIL: ", label)


func _equip(ids: Array) -> void:
	var rules := base.duplicate(true) as Rules
	kit = Relics.new(ids)
	kit.prepare(rules)
	f = Fighter.new(hero, rules)
	f.reset(Vector2.ZERO)
	kit.enter(f)


func _borrow_move(radial := false) -> void:
	var acquired := f.capture(f.rules.quake if radial else f.rules.rush)
	kit.on_perfect(f, acquired)


func _counter() -> Strike:
	f._cast(160)
	return kit.strike(f)


func _cut(index: int) -> Strike:
	f._cut(index, 0, 160)
	return kit.strike(f)


func _setup() -> void:
	check(Relics.Id.size() == Relics.COUNT and Relics.COUNT == 12, "stable ID range")
	_equip([])
	check(_cut(0) == f.move and kit.primed() == -1, "empty kit needs no move clone")
	_equip([-1, 12, "0", 1, 1, 8, 4, 4, 0, 5, 6, 7])
	kit.prepare(f.rules)
	check(f.rules.max_hp == 100 and f.rules.foe_damage == 16, "preserve base health and enemy damage")
	check(f.rules.perfect_ticks == 7 and f.rules.recharge == 30, "once per book despite repeats")
	f.mode = Fighter.Mode.DASH
	f.frame = 6
	check(f.precision_open(), "seventh frame now precise")
	f.frame = 7
	check(not f.precision_open() and f.invulnerable(), "invulnerability unchanged")
	f.health = 40
	_borrow_move()
	check(_cut(2).damage == 25, "ignore extra, invalid and duplicate IDs")
	check(_counter().damage == 38 and kit.primed() == 6, "sixth distinct relic still applies")
	completed += 1


func _borrow() -> void:
	_equip([0, 2, 3, 6])
	f.health = 55
	_borrow_move()
	check(kit.primed() == -1, "first capture no resonance")
	_borrow_move(true)
	_borrow_move(true)
	check(kit.primed() == 2 and f.stored == f.rules.rush, "resonance preserves slot")
	var hit := _counter()
	check(hit.damage == 54 and hit != f.move and f.move.damage == 32, "one bonus, original unmodified")
	check(hit is Fighter.EchoMove and hit.stagger == f.move.stagger, "copy preserves technique and impact")
	var foe := Warden.new()
	foe.reset(f.rules, Vector2.ZERO, false)
	foe.enter(Warden.Mode.LUNGE)
	check(foe.take_hit(hit, 1, true) == 54 and foe.state == Warden.Mode.STUN, "enhanced counter breaks armor")
	foe.free()
	check(f.health == 65 and kit.primed() == 6, "first counter heals and primes")
	_borrow_move(true)
	_borrow_move()
	check(kit.primed() == 2, "resonance shown over pursuit")
	check(_counter().damage == 58 and f.health == 65, "quake boosted, no repeat heal")
	check(_cut(0).damage == 20 and kit.primed() == -1, "one pursuit, no stacking")
	check(_cut(1).damage == 12, "pursuit consumed")
	_borrow_move()
	_borrow_move()
	f._cast(160) # No strike hook for a whiff.
	check(kit.primed() == -1, "miss spends stored resonance")
	_borrow_move()
	check(_counter().damage == 38, "new capture after a miss is uncharged")
	kit.enter(f)
	check(kit.primed() == -1 and f.health == 65, "new room clears short buffs only")
	_borrow_move()
	_counter()
	check(f.health == 75, "new room renews first counter heal")
	completed += 1


func _blade() -> void:
	_equip([4, 5, 7, 9])
	f.health = 41
	check(_cut(0).damage == 10, "no slot and above low-health threshold")
	_borrow_move()
	check(_cut(1).damage == 14 and f.health == 41, "reserve affects non-finisher")
	f.health = 40
	check(_cut(2).damage == 30 and f.health == 46, "low HP sampled before first finisher heal")
	check(_cut(2).damage == 25 and f.health == 46, "healed past threshold, no repeat heal")
	f.health = 40
	check(_counter().damage == 37, "low health boosts counter, reserve does not")
	check(_cut(0).damage == 15, "no reserve after spending imprint")
	kit.enter(f)
	f.health = 99
	_cut(2)
	check(f.health == 100, "healing capped")
	completed += 1


func _survival() -> void:
	_equip([2, 10, 11])
	f.health = 16
	check(not kit.on_hurt(f), "empty slot cannot block")
	_borrow_move()
	_borrow_move()
	f.health = 17
	check(not kit.on_hurt(f) and f.stored != null, "nonlethal hit preserves lifeline")
	f.health = 16
	f.press(&"counter")
	hero.get_node("Hero").imprint = f.stored
	check(kit.on_hurt(f) and f.health == 16 and f.invulnerable(), "exact lethal hit blocked")
	check(f.stored == null and f.counter_queue == 0 and kit.primed() == -1, "spend slot and pending use")
	check(hero.get_node("Hero").imprint == null, "remove held icon")
	_borrow_move()
	check(not kit.on_hurt(f) and f.stored != null, "one block only")
	kit.enter(f)
	check(kit.on_hurt(f), "next encounter renews lifeline")
	kit.win(f)
	kit.win(f)
	check(f.health == 21, "one victory heal only")
	kit.enter(f)
	f.health = 0
	kit.win(f)
	check(f.health == 0, "cannot resurrect on victory")
	completed += 1


func _combinations() -> void:
	var total := 0
	for mask in 1 << Relics.COUNT:
		var ids := []
		for i in Relics.COUNT:
			if mask & (1 << i):
				ids.append(i)
		if ids.size() > 6:
			continue
		total += 1
		_equip(ids)
		f.health = 34
		_borrow_move(true)
		_borrow_move()
		var expected := 36 + 6 * int(0 in ids) + 16 * int(2 in ids) + 5 * int(7 in ids)
		check(_counter().damage == expected, "counter for mask %d" % mask)
		var hp := 34 + 10 * int(3 in ids)
		_borrow_move()
		expected = 18 + 5 * int(4 in ids) + 2 * int(5 in ids) + 10 * int(6 in ids)
		expected += 5 * int(7 in ids and hp <= 40)
		check(_cut(2).damage == expected, "finisher for mask %d" % mask)
		kit.win(f)
		check(f.health == hp + 6 * int(9 in ids) + 5 * int(11 in ids), "health for mask %d" % mask)
	check(total == 2510, "every loadout of zero to six relics tested")
	completed += 1
