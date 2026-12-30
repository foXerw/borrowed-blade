extends "res://tests/combat.gd"
## Pattern math runs in isolation. The last two scenarios drive the real combat scene.
const DT := 1.0 / 60.0
const BOOK = preload("res://combat/sparring.tres")
const HOME := Vector2(160, 139)
const Mode = Warden.Mode


func _run() -> void:
	var foe := Warden.new()
	_openings(foe)
	_spacing(foe)
	_elite(foe)
	_guard(foe)
	_training(foe)
	foe.free()
	level = Duel.instantiate()
	level.assist = false
	level.get_node("Interface/HUD").persist = false
	root.add_child(level)
	hero = level.hero
	f = level.fighter
	w = level.foe
	await tick(4)
	await _borrow_break()
	for style in [0, 1]:
		await _cuts_only(style)
	level.sound.stop()
	OS.delay_msec(120)
	await tick(2)
	check(completed == 3, "all combat scenarios finished")
	print("Adventure patterns: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _until(foe: Warden, target: Vector2, state: int, limit := 180) -> int:
	for i in limit:
		if foe.state == state:
			return i
		foe.step(DT, target)
	return -1


func _openings(foe: Warden) -> void:
	for style in [0, 1]:
		for tier in 5:
			for opening in [0, 1]:
				for dir in [-1, 1]:
					var tag := "style %d tier %d open %d dir %d" % [style, tier, opening, dir]
					var target := HOME + Vector2(dir * 98, 0)
					foe.reset(BOOK, HOME, false)
					foe.configure(style, false, opening, tier)
					check(_until(foe, target, Mode.TELL) > 0, "can approach " + tag)
					check(foe.facing == dir and foe.technique.kind == opening, "opening " + tag)
					var zone := foe.danger()
					var gold := 0
					var locked := true
					for i in foe.technique.tell_ticks:
						if foe.gold():
							gold += 1
						locked = locked and not foe.hit_box().has_area() and foe.danger() == zone
						foe.step(DT, HOME - Vector2(dir * 98, 0))
					check(locked and foe.facing == dir and gold == BOOK.perfect_ticks, "timing " + tag)
					check(foe.state == Mode.LUNGE and foe.hit_box() == zone, "contact " + tag)
					foe.spent = true
					foe.step(DT, target)
					check(not foe.hit_box().has_area(), "one contact " + tag)


func _spacing(foe: Warden) -> void:
	var close := HOME + Vector2(23, 0)
	foe.reset(BOOK, HOME, false)
	foe.configure(0, false, 0, 0)
	foe.step(DT, close)
	check(foe.state == Mode.TELL, "gate guard holds ground at close range")
	foe.reset(BOOK, HOME, false)
	foe.configure(1, false, 0, 0)
	foe.step(DT, close)
	check(foe.position.x < HOME.x and foe.pattern.retreating, "frost retreats")
	check(_until(foe, close, Mode.TELL) <= 8 and foe.state == Mode.TELL, "retreat bounded")
	check(foe.danger().has_point(close - Vector2(0, 4)), "threat after retreat")
	foe.reset(BOOK, Vector2(23, 139), false)
	foe.configure(1, false, 1, 4)
	foe.step(DT, Vector2(44, 139))
	check(foe.position.x == 23 and foe.state == Mode.TELL, "retreat blocked by wall")
	for gap in [22, 76]:
		foe.reset(BOOK, HOME, false)
		foe.configure(1, false, 1, 2)
		foe.enter(Mode.LUNGE)
		var next := HOME + Vector2(gap, 0)
		check(_until(foe, next, Mode.TELL) > 0 and foe.technique.radial() == (gap < 35), "frost reads gap %d" % gap)
		if gap == 22:
			foe.enter(Mode.LUNGE)
			check(_until(foe, next, Mode.TELL) > 0 and not foe.technique.radial(), "two-repeat limit")


func _elite(foe: Warden) -> void:
	var target := HOME - Vector2(25, 0)
	foe.reset(BOOK, HOME, false)
	foe.configure(0, true, 0, 0)
	foe.enter(Mode.LUNGE)
	check(not foe.pattern.link_ready and foe.rest_ticks() == BOOK.recover, "low tier safe start")
	foe.health = BOOK.foe_hp / 2
	foe.enter(Mode.TELL)
	foe.enter(Mode.LUNGE)
	check(foe.pattern.link_ready and foe.rest_ticks() < BOOK.recover, "elite half-health link")
	var elapsed := _until(foe, target, Mode.TELL)
	check(elapsed > 0 and not foe.technique.radial(), "link to other technique")
	var gold_start := elapsed + foe.technique.tell_ticks - BOOK.perfect_ticks
	check(gold_start >= BOOK.recharge, "dodge ready by second gold")
	foe.enter(Mode.LUNGE)
	check(not foe.pattern.link_ready and foe.rest_ticks() == BOOK.recover, "no third move")
	foe.reset(BOOK, HOME, false)
	foe.configure(1, true, 0, 4)
	foe.enter(Mode.LUNGE)
	check(foe.pattern.link_ready, "late tier elite opens with pair")
	foe.take_hit(BOOK.rush, 1, true)
	check(foe.state == Mode.STUN and not foe.pattern.link_ready, "counter cancels link")
	var fast := BOOK.duplicate(true) as Warden.Rules
	fast.rush.tell_ticks = 18
	fast.perfect_ticks = 7
	foe.reset(fast, HOME, false)
	foe.configure(0, true, 1, 4)
	foe.enter(Mode.LUNGE)
	var next := _until(foe, target, Mode.TELL)
	check(next > 0 and next + fast.rush.tell_ticks - fast.perfect_ticks >= fast.recharge, "short tells respect cooldown")


func _guard(foe: Warden) -> void:
	for elite in [false, true]:
		foe.reset(BOOK, HOME, false)
		foe.configure(0, elite, 0, 1)
		for i in (2 if elite else 3):
			check(not foe.armored(), "initial cut causes stagger")
			foe.take_hit(BOOK.cuts[0], 1)
		check(foe.armored() and foe.pattern.plate, "anti-lock guard")
		var target := HOME - Vector2(23, 0)
		check(_until(foe, target, Mode.TELL) == 7, "short stagger into committed tell")
		var hp := foe.health
		foe.take_hit(BOOK.cuts[0], 1)
		check(foe.health == hp - 10 and foe.state == Mode.TELL, "chip through armor")
		foe.take_hit(BOOK.rush, 1, true)
		check(not foe.armored() and foe.state == Mode.STUN, "break extra armor")
		check(_until(foe, target, Mode.CHASE) == BOOK.rush.stagger + 8, "extended punish")
	foe.reset(BOOK, HOME, false)
	foe.configure(0, true, 0, 3)
	for i in 2:
		foe.take_hit(BOOK.cuts[0], 1)
	for i in 70:
		if foe.state == Mode.LUNGE:
			break
		if i % 11 == 0:
			foe.take_hit(BOOK.cuts[0], 1)
		foe.step(DT, HOME - Vector2(23, 0))
	check(foe.state == Mode.LUNGE and not foe.pattern.plate, "sustained pressure cannot prevent retaliation")
	check(_until(foe, HOME, Mode.REST) > 0 and not foe.armored(), "normal punish after armored swing")
	foe.reset(BOOK, HOME, false)
	foe.configure(0, true, 0, 3)
	for i in 2:
		foe.take_hit(BOOK.cuts[0], 1)
	foe.health = 3
	check(foe.take_hit(BOOK.cuts[0], 1) == 3 and foe.state == Mode.DEAD, "normal cuts can kill through plate")


func _training(foe: Warden) -> void:
	foe.drill = Warden.Drill.QUAKE
	foe.reset(BOOK, HOME, false)
	check(foe.pattern == null and foe.technique == BOOK.quake, "reset removes adventure pattern")
	for i in 4:
		foe.take_hit(BOOK.cuts[0], 1)
	check(not foe.armored() and foe.state == Mode.STUN, "no training pressure guard")
	foe.enter(Mode.LUNGE)
	check(foe.rest_ticks() == BOOK.recover, "training recovery")
	foe.enter(Mode.TELL)
	check(foe.technique == BOOK.quake, "original drill retained")


func _borrow_break() -> void:
	level.restart()
	w.reset(level.rules, hero.position + Vector2(29, 0), false)
	w.configure(0, true, 0, 2)
	for i in 2:
		w.take_hit(BOOK.cuts[0], 1)
	for i in 70:
		if w.gold():
			break
		await tick()
	check(w.gold() and w.pattern.plate, "guard remains through gold")
	tap(KEY_K)
	await tick(BOOK.perfect_ticks)
	check(f.stored == w.technique and w.pattern.link_ready, "borrow in paired attack")
	tap(KEY_L)
	for i in 38:
		if level.counters:
			break
		await tick()
	check(level.counters == 1 and w.state == Mode.STUN, "real buffered counter")
	check(not w.pattern.link_ready and not w.pattern.plate and f.health == BOOK.max_hp, "follow-up suppressed")
	completed += 1


func _cuts_only(style: int) -> void:
	level.restart()
	w.reset(level.rules, hero.position + Vector2(99, 0), false)
	w.configure(style, false, 0, 1)
	key(KEY_D, true)
	for i in 360:
		if level.wins or not f.health:
			break
		if i % 5 == 0 and absf(hero.position.x - w.position.x) < 30:
			tap(KEY_J)
		await tick()
	key(KEY_D, false)
	check(level.wins == 1 and f.health > 0 and not level.captures, "normal cuts viable, style %d" % style)
	completed += 1
