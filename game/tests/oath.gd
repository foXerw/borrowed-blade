extends "res://tests/combat.gd"
## Input events run through the same mappings and duel resolution as an expedition.
const Bindings = preload("res://run/bindings.gd")
const Encounter = preload("res://run/encounter.gd")
const Oath = Fighter.Oath
const Mode = Fighter.Mode
const EchoMove = preload("res://combat/echo_move.gd")


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	Bindings.install("")
	level = Duel.instantiate()
	level.assist = false
	level.get_node("Interface/HUD").persist = false
	root.add_child(level)
	hero = level.hero
	f = level.fighter
	w = level.foe
	await tick(4)
	await _gale_hit()
	await _gale_miss()
	await _gale_window()
	await _still()
	await _missed_guard()
	await _stacked_window()
	await _remapped()
	check(completed == 7, "all oath scenarios finished")
	Bindings.install("")
	level.set_physics_process(false)
	level.sound.stop()
	OS.delay_msec(120)
	await tick(2)
	print("Oaths: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _frame(label: String) -> void:
	if capture:
		level.set_physics_process(false)
		await snapshot(label)
		await physics_frame
		level.set_physics_process(true)


func _gale_hit() -> void:
	await stage(21)
	f.oath = Oath.GALE
	key(KEY_D, true)
	tap(KEY_K)
	await tick(9)
	check(f.mode == Mode.DASH and f.invulnerable() and f.draw_open(), "gale window")
	check(hero.position.x > w.position.x and hero.facing == 1, "crossed while holding forward")
	tap(KEY_J)
	await tick()
	key(KEY_D, false)
	check(f.mode == Mode.CUT and f.gale_cut and f.index == 1, "draw directly into lift")
	check(hero.facing == -1 and not f.invulnerable() and f.cooldown > 0, "turn, lose protection, keep cooldown")
	await tick(f.move.windup)
	check(f.connected and level.total == f.rules.cuts[1].damage, "gale strike contact")
	await _frame("m8-gale")
	tap(KEY_J)
	for i in 18:
		if f.index == 2:
			break
		await tick()
	check(f.mode == Mode.CUT and f.index == 2 and not f.gale_cut, "chain from lift to cleave")
	await tick(f.move.windup)
	check(level.total == 30, "one hit per gale and finisher")
	completed += 1


func _gale_miss() -> void:
	await stage(134)
	f.oath = Oath.GALE
	tap(KEY_K)
	await tick()
	tap(KEY_J)
	await tick(Fighter.DRAW_FIRST - 1)
	check(f.mode == Mode.DASH, "buffer cannot skip minimum travel")
	await tick()
	check(f.gale_cut and f.frame == 0, "buffered draw at first tick")
	await tick(f.move.windup + f.move.active)
	check(not f.connected and level.total == 0, "whiff")
	f.stored = f.rules.quake
	tap(KEY_J)
	tap(KEY_L)
	await tick(8)
	check(f.gale_cut and f.index == 1 and f.mode == Mode.CUT, "no chain or cast to cancel a whiff")
	check(not f.can_evade_within(1) and f.stored == f.rules.quake, "committed recovery")
	await tick(7)
	check(f.gale_cut and f.frame == f.move.duration - 1, "final committed recovery tick")
	await tick()
	check(f.mode == Mode.CAST and not f.gale_cut, "queued cast only after full recovery")
	completed += 1


func _gale_window() -> void:
	for boundary in [Fighter.DRAW_LAST, Fighter.DRAW_LAST + 1]:
		await stage(120)
		f.oath = Oath.GALE
		tap(KEY_K)
		await tick(boundary)
		check(f.draw_open(1) == (boundary == Fighter.DRAW_LAST), "cue matches input tick")
		tap(KEY_J)
		await tick()
		check(f.gale_cut == (boundary == Fighter.DRAW_LAST), "last draw tick inclusive")
	await stage(92)
	check(f.oath == Oath.STANDARD, "reset restores standard controls")
	var start: Vector2 = hero.position
	tap(KEY_K)
	await tick(5)
	tap(KEY_J)
	await tick()
	check(f.mode == Mode.DASH and f.invulnerable() and hero.position.x > start.x, "standard cannot draw")
	completed += 1


func _guard_stage(kind: int, ahead: int) -> void:
	w.drill = Warden.Drill.QUAKE if kind == EchoMove.Kind.QUAKE else Warden.Drill.RUSH
	await stage(29)
	f.oath = Oath.STILL
	if kind == EchoMove.Kind.PILLAR:
		w.configure(2, false, 0, 0)
		w.enter(Warden.Mode.TELL)
		w.enter(Warden.Mode.LUNGE)
	w.enter(Warden.Mode.TELL)
	w.frame = w.technique.tell_ticks - ahead


func _still() -> void:
	for kind in [EchoMove.Kind.RUSH, EchoMove.Kind.QUAKE, EchoMove.Kind.PILLAR]:
		await _guard_stage(kind, f.rules.perfect_ticks)
		var start: Vector2 = hero.position
		tap(KEY_K)
		await tick()
		check(f.braced and f.precision_open() and not f.invulnerable(), "parry window without dodge %d" % kind)
		if kind == EchoMove.Kind.RUSH:
			await _frame("m8-still")
		await tick(f.rules.perfect_ticks - 1)
		check(hero.position.x == start.x and f.health == 100, "hold ground %d" % kind)
		check(f.precise and f.stored != null and f.stored.kind == kind, "capture %d" % kind)
		if kind == EchoMove.Kind.PILLAR:
			await _frame("m8-catch")
		var stamp: int = f.frame
		tap(KEY_L)
		await tick(f.rules.capture_freeze)
		check(f.braced and f.frame == stamp, "counter input survives hitstop %d" % kind)
		await tick()
		check(f.mode == Mode.CAST and f.frame == 0 and not f.braced, "immediate cast %d" % kind)
		for i in 20:
			if level.counters > 0:
				break
			await tick()
		check(level.counters == 1 and f.stored == null, "one confirmed parry return %d" % kind)
	await _guard_stage(EchoMove.Kind.RUSH, 1)
	f.stored = f.rules.quake
	tap(KEY_K)
	await tick()
	check(f.precise and f.stored == f.rules.quake and level.captures == 0, "full slot retained")
	tap(KEY_J)
	await tick(22)
	check(level.total > 0 and f.stored == f.rules.quake, "slash after a parry keeps the charge")
	completed += 1


func _missed_guard() -> void:
	await _guard_stage(EchoMove.Kind.RUSH, f.rules.perfect_ticks + 1)
	tap(KEY_K)
	await tick(f.rules.perfect_ticks + 1)
	check(f.mode == Mode.HURT and not f.braced and f.health < 100, "early parry takes the hit")
	check(not f.stored and not level.perfects, "no charge on failure")
	await _guard_stage(EchoMove.Kind.RUSH, f.rules.perfect_ticks + 1)
	key(KEY_A, true)
	tap(KEY_K)
	key(KEY_A, false)
	await tick(f.rules.perfect_ticks + 1)
	check(not f.braced and f.mode == Mode.DASH and f.invulnerable(), "direction tap keeps normal dodge")
	check(hero.position.x < 125 and f.health == 100, "directional escape")
	await stage(105)
	f.oath = Oath.STILL
	f.stored = f.rules.rush
	tap(KEY_K)
	await tick(11)
	tap(KEY_L)
	await tick(4)
	check(f.braced and f.mode == Mode.DASH and not f.precision_open(), "failed guard cannot cancel early")
	await tick(2)
	check(f.mode == Mode.CAST, "buffer releases after full recovery")
	completed += 1


func _stacked_window() -> void:
	await stage(29)
	var encounter := Encounter.new({
		"style":1, "tier":4, "elite":false, "opening":1, "sigil":2, "bell":3,
		"items":[1], "life":60, "slot":-1, "hp":140, "damage":18, "oath":Oath.STILL,
	})
	f.rules = encounter.prepare(level.rules)
	w.reset(f.rules, w.position, false)
	encounter.start(f, w)
	check(f.oath == Oath.STILL and f.rules.perfect_ticks == 9, "bell plus relic extend the encounter guard")
	w.enter(Warden.Mode.TELL)
	w.frame = w.technique.tell_ticks - f.rules.perfect_ticks
	tap(KEY_K)
	await tick(9)
	check(f.braced and f.precise and f.stored == f.rules.quake, "parry on expanded ninth tick")
	f.rules = level.rules
	level.restart()
	check(f.oath == Oath.STANDARD and f.rules.perfect_ticks == 5, "no changes to training defaults")
	completed += 1


func _remapped() -> void:
	# No user profile is loaded or written.
	var key_event := InputEventKey.new()
	key_event.physical_keycode = KEY_P
	check(Bindings.bind(&"evade", Bindings.Device.KEYBOARD, key_event) == "BIND_SAVED", "remap guard")
	var button_event := InputEventJoypadButton.new()
	button_event.button_index = JOY_BUTTON_LEFT_STICK
	check(Bindings.bind(&"evade", Bindings.Device.PAD, button_event) == "BIND_SAVED", "remap pad")
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_XBUTTON1
	check(Bindings.bind(&"slash", Bindings.Device.MOUSE, mouse_event) == "BIND_SAVED", "remap cut")
	await stage(108)
	f.oath = Oath.STILL
	tap(KEY_K)
	await tick()
	check(f.mode == Mode.FREE, "old guard binding removed")
	tap(KEY_P)
	await tick()
	check(f.braced, "keyboard parry remapped")
	await stage(90)
	f.oath = Oath.GALE
	button(JOY_BUTTON_LEFT_STICK, true)
	button(JOY_BUTTON_LEFT_STICK, false)
	await tick(6)
	click(MOUSE_BUTTON_XBUTTON1, Vector2(96, 80))
	await tick()
	check(f.gale_cut and f.mode == Mode.CUT, "draw via custom pad and mouse")
	completed += 1
