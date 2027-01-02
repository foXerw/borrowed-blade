extends "combat.gd"
## Unit geometry and real input in the normal duel. -- --capture is optional.
const EchoMove = preload("res://combat/echo_move.gd")
const Encounter = preload("res://run/encounter.gd")
const BOOK = preload("res://combat/sparring.tres")
const Kind = EchoMove.Kind
const Mode = Warden.Mode
const DT := 1.0 / 60.0
const HOME := Vector2(160, 139)
var transitions := 0


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	var foe := Warden.new()
	_geometry(foe)
	_phase(foe)
	foe.free()
	level = Duel.instantiate()
	level.assist = false
	level.encounter = Encounter.new({
		"region":3, "stage":6, "style":5, "opening":3, "elite":false, "tier":0,
		"life":60, "hp":402, "damage":18, "items":[], "slot":-1, "sigil":1, "tide":true,
	})
	level.get_node("Interface/HUD").persist = false
	root.add_child(level)
	hero = level.hero
	f = level.fighter
	w = level.foe
	w.phase_changed.connect(_changed)
	await tick(4)
	_transfer()
	for kind in [Kind.SKIM, Kind.CRASH]:
		await _escape(kind)
		await _borrow(kind)
		await _aerial(kind)
	await _corners()
	await _round_trip()
	check(completed == 8, "all tide input groups finished")
	level.set_physics_process(false)
	level.sound.stop()
	OS.delay_msec(120)
	await tick(2)
	print("Cindertide foes: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _changed() -> void:
	transitions += 1


func _still(label: String) -> void:
	if capture:
		level.set_physics_process(false)
		await snapshot(label)
		await physics_frame
		level.set_physics_process(true)


func _until(foe: Warden, target: Vector2, state: int) -> int:
	for i in 240:
		if foe.state == state:
			return i
		foe.step(DT, target)
	return -1


func _geometry(foe: Warden) -> void:
	for style in [3, 4, 5]:
		for move in [Kind.SKIM, Kind.CRASH]:
			for tier in [0, 4]:
				for side in [-1, 1]:
					var target := HOME + Vector2(side * 80, 0)
					var tag := "%d %d %d %d" % [style, move, tier, side]
					foe.reset(BOOK, HOME, false)
					foe.configure(style, true, move, tier)
					check(foe.is_boss() == (style == 5), "actor type " + tag)
					check(_until(foe, target, Mode.TELL) > 0 and foe.technique.kind == move, "opening " + tag)
					var first := foe.danger()
					var gold := 0
					var airborne := false
					var safe := true
					for i in foe.technique.tell_ticks:
						if foe.gold():
							gold += 1
						if foe.airborne():
							airborne = true
						safe = safe and foe.danger() == first and not foe.hit_box().has_area()
						foe.step(DT, HOME)
					check(first.get_center().x == target.x and safe, "stable mark " + tag)
					check(gold == BOOK.perfect_ticks and foe.hit_box() == first, "gold then contact " + tag)
					check(airborne == (move == Kind.CRASH) and not foe.airborne(), "arc " + tag)
					foe.step(DT, HOME)
					var travel := foe.hit_box().position.x - first.position.x
					check(travel == (side * Warden.Tide.SKIM_STEP if move == Kind.SKIM else 0), "sweep " + tag)
					foe.spent = true
					check(not foe.hit_box().has_area(), "single hit " + tag)
	foe.reset(BOOK, HOME, false)
	foe.configure(3, false, 3, 0)
	foe.step(DT, HOME + Vector2(22, 0))
	check(foe.position.x < HOME.x and foe.pattern.retreating, "rook keeps its distance")
	foe.reset(BOOK, HOME, false)
	foe.configure(4, false, 4, 0)
	foe.step(DT, HOME + Vector2(22, 0))
	check(foe.state == Mode.TELL and not foe.pattern.retreating, "hound commits up close")


func _phase(foe: Warden) -> void:
	var book := BOOK.duplicate(true) as Warden.Rules
	book.foe_hp = 402
	var target := Vector2(115, 139)
	foe.phase_changed.connect(_changed)
	foe.reset(book, HOME + Vector2(60, 0), false)
	foe.configure(5, false, 3, 0)
	check(_until(foe, target, Mode.LUNGE) > 0, "boss attack")
	foe.health = 202
	foe.take_hit(book.cuts[0], 1)
	check(foe.phase == 2 and foe.health == 192 and not foe.hit_box().has_area(), "threshold cancels hazard")
	check(foe.airborne() and _until(foe, target, Mode.CHASE) == Warden.Tide.CROSS_TICKS, "bounded shore crossing")
	check(foe.position.x == 55 and not foe.airborne(), "other shore")
	var landing := 0.0
	var launch_dir := 0
	for i in 3:
		var moved := target + Vector2(65, 0) if i == 1 else target
		check(_until(foe, moved, Mode.TELL) > 0, "second phase warning")
		check(foe.technique.kind == [4,3,3][i] and foe.tide.reversed == (i == 1), "undertow rhythm")
		if i == 0:
			landing = foe.danger().get_center().x
			launch_dir = foe.facing
		if i == 1:
			check(foe.tide.wake and foe.facing == -launch_dir, "blade arrives from opposite shore")
			check(foe.danger().get_center().x == landing and not foe.danger().has_point(moved - Vector2(0, 6)), "undertow cannot re-track")
		check(_until(foe, moved, Mode.LUNGE) == foe.technique.tell_ticks, "no shortened gold window")
		check(foe.pattern.link_ready == (i == 0), "only the landing calls a return")
	check(_until(foe, target, Mode.TELL) > 0 and foe.technique.crash(), "repeat phase cycle")
	check(_until(foe, target, Mode.LUNGE) > 0 and foe.tide.wake, "landing leaves a wake")
	foe.take_hit(book.rush, 1, true)
	check(not foe.tide.wake and foe.state == Mode.STUN and not foe.pattern.link_ready, "counter disperses wake")
	check(transitions == 1, "single transition")
	foe.reset(BOOK, HOME, true)
	check(not foe.is_boss() and foe.phase == 1 and not foe.tide and not foe.airborne(), "no training leak")


func _transfer() -> void:
	for style in range(6):
		for kind in [Kind.SKIM, Kind.CRASH]:
			level.encounter.spec.style = style
			level.encounter.spec.slot = kind
			level.restart()
			var key := &"SKIM" if kind == Kind.SKIM else &"CRASH"
			check(f.stored != null and f.stored.label() == key, "room restore %d %s" % [style, key])
			check(f.stored.target.y == 139 and f.stored == hero.get_node("Hero").imprint, "restored floor and sprite")
	for i in 5:
		check(w.echo_for(i).kind == i, "stable skill id %d" % i)
	check(w.echo_for(-1) == null and w.echo_for(5) == null, "invalid slots are empty")
	for kind in [Kind.LIFT, Kind.SNIP, Kind.HAMMER]:
		level.encounter.spec.slot = kind
		level.encounter.spec.story = true
		level.restart()
		check(f.stored and f.stored.kind == kind and f.stored.target.y == 139, "story slot %d" % kind)
		level.encounter.spec.erase("story")
		level.restart()
		check(f.stored == null and hero.get_node("Hero").imprint == null, "no story move in voyage")


func _stage(style: int, opening: int, gap: int, slot := -1, oath := 0) -> void:
	var spec: Dictionary = level.encounter.spec
	spec.style = style
	spec.opening = opening
	spec.slot = slot
	spec.oath = oath
	level.restart()
	w.position.x = hero.position.x + gap
	w.enter(Mode.CHASE)
	await tick()
	check(w.state == Mode.TELL, "room starts its first attack")


func _escape(kind: int) -> void:
	await _stage(kind, kind, 108)
	key(KEY_D, true)
	await tick(w.technique.tell_ticks + 6)
	key(KEY_D, false)
	check(f.health == 60 and not f.stored, "walk out of attack %d" % kind)
	await _stage(kind, kind, 108)
	await tick(w.technique.tell_ticks - 20)
	key(KEY_SPACE, true)
	await tick(26)
	key(KEY_SPACE, false)
	check(f.health == 60 and hero.position.y < 120, "jump over attack %d" % kind)
	await _stage(kind, kind, 108)
	await tick(w.technique.tell_ticks + 6)
	check(f.health < 60 and level.injuries == 1, "standing still takes one hit %d" % kind)
	completed += 1


func _borrow(kind: int) -> void:
	await _stage(kind, kind, 108)
	await tick(15)
	await _still("m9-rook" if kind == Kind.SKIM else "m9-hound")
	await tick(w.technique.tell_ticks - 15 - f.rules.perfect_ticks)
	check(w.gold() and w.danger().intersects(f.hurt_box()), "gold at target %d" % kind)
	tap(KEY_K)
	await tick(f.rules.perfect_ticks)
	check(f.stored != null and f.stored.kind == kind and level.perfects == 1, "gold borrow %d" % kind)
	tap(KEY_L)
	for i in 54:
		if level.counters:
			break
		await tick()
	check(level.counters == 1 and not f.stored and f.health == 60, "return %d" % kind)
	await _still("m9-skim" if kind == Kind.SKIM else "m9-crash")
	var total: int = level.total
	await tick(28)
	check(level.total == total and total >= w.echo_for(kind).damage, "no multi-hit %d" % kind)
	completed += 1


func _aerial(kind: int) -> void:
	await _stage(4, Kind.CRASH, 44, kind)
	await tick(18)
	check(w.airborne() and w.tide.lift > 20, "target midair")
	tap(KEY_L)
	for i in 18:
		if level.counters:
			break
		await tick()
	check(level.counters == 1 and w.state == Mode.STUN and not w.airborne(), "aerial intercept %d" % kind)
	check(w.hurt_box().end.y == 139, "foe grounded cleanly")
	completed += 1


func _corners() -> void:
	for side in [-1, 1]:
		level.encounter.spec.style = 0
		level.encounter.spec.slot = Kind.SKIM
		level.restart()
		hero.position.x = 15 if side > 0 else 305
		w.position.x = 297 if side > 0 else 23
		hero.facing = -side
		var keycode := KEY_A if side > 0 else KEY_D
		key(keycode, true)
		tap(KEY_L)
		await tick()
		check(f.casting != null and f.casting.flight == side, "auto turn in corner")
		await tick(27)
		key(keycode, false)
		check(level.counters == 1, "cross arena counter from corner")
	completed += 1


func _round_trip() -> void:
	var spec: Dictionary = level.encounter.spec
	spec.style = 5
	spec.opening = Kind.SKIM
	spec.slot = -1
	level.restart()
	var moving := 0
	var before := transitions
	var crossed := false
	await _still("m9-admiral")
	for i in 2600:
		if level.wins or not f.health:
			break
		var gap: float = w.position.x - hero.position.x
		var hold := w.state == Mode.TELL
		var steer := int(signf(gap)) if absf(gap) > 24 and not hold else 0
		if steer != moving:
			if moving:
				key(KEY_D if moving > 0 else KEY_A, false)
			moving = steer
			if moving:
				key(KEY_D if moving > 0 else KEY_A, true)
		if w.gold() and f.can_evade_within(1) and w.danger().intersects(f.hurt_box()):
			tap(KEY_K)
		elif f.stored:
			tap(KEY_L)
		elif not hold and absf(gap) < 30 and i % 5 == 0:
			tap(KEY_J)
		await tick()
		if not crossed and w.phase == 2 and w.state == Mode.TELL:
			crossed = true
			await _still("m9-finale")
	check(level.wins == 1 and f.health > 0 and transitions == before + 1, "full input victory")
	check(level.counters > 0 and crossed, "actual second phase returns")
	key(KEY_A, false)
	key(KEY_D, false)
	print("Admiral / 60 HP, no relics: hp=", f.health, " counters=", level.counters, " ticks=", level.spar_ticks)
	completed += 1
