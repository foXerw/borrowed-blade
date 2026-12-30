extends "res://tests/combat.gd"
## Run --headless --path game --fixed-fps 60 --script res://tests/boss.gd.
const EchoMove = preload("res://combat/echo_move.gd")
const Encounter = preload("res://run/encounter.gd")
const BOOK = preload("res://combat/sparring.tres")
const Mode = Warden.Mode
const DT := 1.0 / 60.0
const POST := Vector2(170, 139)
var transitions := 0


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	_profiles()
	level = Duel.instantiate()
	level.assist = false
	level.encounter = Encounter.new({
		"region":3, "stage":6, "style":2, "opening":0, "elite":false, "tier":0,
		"life":60, "hp":320, "damage":18, "items":[], "slot":-1, "sigil":1,
	})
	level.get_node("Interface/HUD").persist = false
	root.add_child(level)
	hero = level.hero
	f = level.fighter
	w = level.foe
	w.phase_changed.connect(_on_phase)
	await tick(5)
	await _escapes()
	await _borrow_column()
	await _miss()
	await _full_round()
	level.sound.stop()
	OS.delay_msec(120)
	await tick(2)
	check(completed == 4, "all boss scenarios finished")
	print("Keeper: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _on_phase() -> void:
	transitions += 1


func _until(foe: Warden, target: Vector2, state: int) -> int:
	for i in 200:
		if foe.state == state:
			return i
		foe.step(DT, target)
	return -1


func _cycle(foe: Warden, attacks: Array, direction: int) -> void:
	for i in attacks.size():
		var target := foe.position + Vector2(direction * 22, 0)
		var tag := "phase %d move %d" % [foe.phase, i]
		check(_until(foe, target, Mode.TELL) > 0 and foe.technique.kind == attacks[i], "order " + tag)
		var zone := foe.danger()
		var origin := foe.position
		var shifted := target + Vector2(48, 0)
		check(_until(foe, shifted, Mode.LUNGE) == foe.technique.tell_ticks, "full startup " + tag)
		check(foe.hit_box() == zone, "fixed footprint " + tag)
		if foe.technique.pillar():
			check(zone.size == Vector2(28, 78) and zone.get_center().x == roundf(target.x), "mark " + tag)
			check(not zone.has_point(shifted - Vector2(0, 10)), "target not tracked " + tag)
		var linked := foe.phase == 2 and i in [0, 3]
		check(foe.pattern.link_ready == linked, "pairs " + tag)
		check(_until(foe, shifted, Mode.REST) == 7, "active " + tag)
		if foe.technique.pillar():
			check(foe.position == origin, "no rush displacement " + tag)


func _profiles() -> void:
	var foe := Warden.new()
	foe.phase_changed.connect(_on_phase)
	for tier in [0, 4]:
		var rules := BOOK.duplicate(true) as Warden.Rules
		rules.foe_hp = roundi(320 * (1 + tier * 0.135))
		rules.quake.tell_ticks -= tier * 2
		for opener in [0, 1]:
			var dir := 1 if opener else -1
			var previous := transitions
			foe.reset(rules, POST, false)
			foe.configure(2, false, opener, tier)
			var what := foe.keeper.pillar
			check(foe.phase == 1 and foe.health == rules.foe_hp, "scaled HP and phase")
			check(what.label() == &"PILLAR" and what != rules.quake, "new attack identity")
			_cycle(foe, [opener, 2, 1 - opener, 2], dir)
			foe.enter(Mode.TELL)
			foe.enter(Mode.LUNGE)
			foe.health = rules.foe_hp / 2 + 1
			var before := foe.health
			foe.take_hit(rules.cuts[0], -dir)
			check(foe.health == before - 10 and foe.phase == 2, "threshold hit counts")
			check(foe.state == Mode.CROWN and not foe.hit_box().has_area(), "transition cancels attack")
			foe.take_hit(rules.cuts[1], -dir)
			check(foe.health == before - 22 and not foe.gold(), "crown is punishable")
			check(_until(foe, POST, Mode.CHASE) == Warden.Keeper.RISE_TICKS, "finite transition")
			_cycle(foe, [2, 0, 1, 0, 2, 1], dir)
			check(transitions == previous + 1, "single phase signal")
			foe.reset(rules, POST, false)
			foe.configure(2, false, opener, tier)
			check(foe.keeper.pillar != what and foe.phase == 1, "retry gets fresh skill")
			foe.health = 2
			foe.take_hit(rules.cuts[0], -dir)
			check(foe.state == Mode.DEAD and transitions == previous + 1, "defeat takes priority")
	foe.reset(BOOK, POST, false)
	check(foe.keeper == null and foe.phase == 1 and not foe.technique.pillar(), "no training leak")
	check(BOOK.quake.damage == 36 and BOOK.quake.tell_ticks == 42, "no shared move mutation")
	foe.free()


func _prepare_column() -> void:
	level.restart()
	w.enter(Mode.TELL)
	w.enter(Mode.LUNGE)
	w.enter(Mode.CHASE)
	await tick()
	check(w.state == Mode.TELL and w.technique.pillar(), "live pillar setup")


func _escapes() -> void:
	await _prepare_column()
	var original := w.danger()
	key(KEY_D, true)
	await tick(w.technique.tell_ticks)
	key(KEY_D, false)
	check(f.health == 60 and not f.stored, "walk clear without a roll")
	check(original == w.danger() and not original.intersects(f.hurt_box()), "target remains behind")
	await _prepare_column()
	await tick(w.technique.tell_ticks - 20)
	key(KEY_SPACE, true)
	await tick(20)
	key(KEY_SPACE, false)
	check(hero.position.y < 115 and f.health < 60, "vertical attack reaches airborne hero")
	await _prepare_column()
	await tick(w.technique.tell_ticks - f.rules.perfect_ticks - 1)
	tap(KEY_K)
	await tick(f.rules.perfect_ticks + 1)
	check(f.health == 60 and not f.stored, "early dash is safe but earns no skill")
	completed += 1


func _borrow_column() -> void:
	await _prepare_column()
	await tick(12)
	await _still("m6-pillar")
	await tick(w.technique.tell_ticks - f.rules.perfect_ticks - 12)
	check(w.gold() and w.danger().intersects(f.hurt_box()), "gold opens in footprint")
	await _still("m6-gold")
	tap(KEY_K)
	await tick(f.rules.perfect_ticks)
	var original := w.keeper.pillar
	check(f.stored == original and level.perfects == 1, "borrow by dodging out")
	check(not w.danger().intersects(f.hurt_box()), "crossed boundary during dash")
	tap(KEY_L)
	for i in 40:
		if level.counters:
			break
		await tick()
	check(f.casting != null and f.casting != original, "private return-cast copy")
	check(f.hit_box().size == Vector2(36, 78), "return footprint")
	check(level.total == original.damage and level.counters == 1, "full-distance strike")
	check(w.state == Mode.STUN and f.health == 60, "break and punish")
	await snapshot("m6-return")
	await tick(30)
	check(level.total == original.damage and not f.stored and not f.casting, "consumed exactly once")
	completed += 1


func _still(label: String) -> void:
	if not capture:
		return
	# Render without advancing the contact clock. Resume on the same input boundary.
	level.set_physics_process(false)
	await snapshot(label)
	await physics_frame
	level.set_physics_process(true)


func _miss() -> void:
	await _prepare_column()
	hero.position.x = 248
	w.position.x = 86
	f.stored = w.keeper.pillar
	tap(KEY_L)
	await tick()
	check(f.casting.pillar() and hero.facing == -1, "mirrored cast")
	w.position.x += 45
	await tick(f.casting.windup)
	check(f.hit_box().get_center().x == 86 and not f.hit_box().intersects(w.hurt_box()), "cast target locked")
	await tick(15)
	check(level.total == 0 and not f.stored, "moving away avoids return")
	completed += 1


func _full_round() -> void:
	level.restart()
	var previous := transitions
	var moving := 0
	var saw_crown := false
	for i in 2000:
		if level.wins or f.health == 0:
			break
		var gap: float = w.position.x - hero.position.x
		var waiting := w.state == Mode.TELL and (w.technique.pillar() or w.technique.tell_ticks - w.frame < 12)
		var drive := int(signf(gap)) if absf(gap) > 24 and not waiting else 0
		if drive != moving:
			if moving:
				key(KEY_D if moving > 0 else KEY_A, false)
			moving = drive
			if moving:
				key(KEY_D if moving > 0 else KEY_A, true)
		if w.gold() and f.can_evade_within(1) and w.danger().intersects(f.hurt_box()):
			tap(KEY_K)
		elif f.stored:
			tap(KEY_L)
		elif not waiting and absf(gap) < 29 and i % 5 == 0:
			tap(KEY_J)
		await tick()
		if not saw_crown and w.state == Mode.CROWN and w.frame > 16:
			saw_crown = true
			await snapshot("m6-crown")
	key(KEY_D, false)
	key(KEY_A, false)
	print("Tier 0 / 60 starting HP / no relics: hp=", f.health, " counters=", level.counters, " combat ticks=", level.spar_ticks)
	check(level.wins == 1 and f.health > 0, "full boss round via controls")
	check(transitions == previous + 1 and saw_crown and level.counters > 0, "two phases and actual returns")
	completed += 1
