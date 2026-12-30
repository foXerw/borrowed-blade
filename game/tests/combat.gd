extends "res://tests/smoke.gd"
## Tests drive real input events, CharacterBody2D and the normal physics loop.
const Duel = preload("res://levels/sparring.tscn")
const Fighter = preload("res://combat/swordsman.gd")
const Warden = preload("res://actors/warden/warden.gd")
var f: Fighter
var w: Warden
var completed := 0


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func click(which: MouseButton, at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = which
		event.pressed = pressed
		root.push_input(event, true)
		Input.flush_buffered_events()


func stage(gap := 26.0) -> void:
	level.restart()
	hero.position.x = 137
	w.position.x = 137 + gap
	await tick(3)


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	level = Duel.instantiate()
	level.assist = false # M2 timings are in full-speed combat ticks.
	level.get_node("Interface/HUD").persist = false
	root.add_child(level)
	hero = level.hero
	f = level.fighter
	w = level.foe
	await tick(6)
	check(w.state == Warden.Mode.WATCH and f.health == 100, "safe start")
	check(level.sound.sounds.size() >= 7 and level.sound.voices.size() == 8, "audio pool")
	await snapshot("court")
	await _cuts()
	await _evasion()
	await _enemy()
	await _bindings()
	await _round()
	level.sound.stop()
	# Fixed-fps tests can outrun the dummy mixer's independent clock.
	OS.delay_msec(120)
	await tick(2)
	check(completed == 5, "all groups returned")
	print("M2: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _cuts() -> void:
	await stage(110)
	key(KEY_J, true)
	await tick(6)
	check(f.mode == Fighter.Mode.CUT and f.hit_box().has_area(), "active swing")
	check(w.health == 80 and level.freeze == 0 and level.fx.kick == 0, "miss")
	await tick(24)
	check(f.mode == Fighter.Mode.FREE, "holding slash never auto-chains")
	key(KEY_J, false)
	await stage(34)
	tap(KEY_J)
	await tick(3)
	check(w.health == 80 and not f.hit_box().has_area(), "opening startup")
	await tick()
	check(w.health == 70 and level.freeze == 2, "first contact")
	var contact: Vector2 = hero.position
	await snapshot("cut")
	tap(KEY_J)
	await tick(2)
	check(hero.position == contact and f.frame == 3 and level.freeze == 0, "two ticks hitstop")
	await tick(6)
	check(w.health == 70 and f.index == 0, "single contact per cut")
	await tick()
	check(f.index == 1 and f.frame == 0, "buffer retained through freeze")
	await tick(4)
	check(w.health == 58 and level.freeze == 3, "second contact")
	await snapshot("lift")
	await tick(3)
	tap(KEY_J)
	await tick(8)
	check(f.index == 2 and f.frame == 0, "third queued on first eligible frame")
	await tick(7)
	check(w.health == 40 and level.total == 40 and level.freeze == 5, "finisher damage")
	check(level.streak == 3 and level.dps() > 0, "combo counter and DPS")
	await tick(3)
	await snapshot("cleave")
	var at := w.position.x
	await tick(25)
	check(w.position.x > at + 28, "finisher knockback")
	await tick(14)
	tap(KEY_J)
	await tick()
	check(f.index == 0 and f.mode == Fighter.Mode.CUT, "reset to opener")
	await stage(-25)
	tap(KEY_J)
	await tick(4)
	check(hero.facing == -1 and w.health == 70, "face enemy at close range")
	await stage(-25)
	key(KEY_D, true)
	tap(KEY_J)
	await tick(5)
	check(hero.facing == 1 and w.health == 80, "explicit direction beats auto face")
	key(KEY_D, false)
	completed += 1


func _evasion() -> void:
	await stage(85)
	tap(KEY_K)
	await tick()
	check(f.mode == Fighter.Mode.DASH and f.cooldown == 36, "dash starts")
	var start: float = hero.position.x
	await tick(7)
	await snapshot("dash")
	await tick(2)
	check(f.frame == 9 and f.invulnerable(), "last protected tick")
	await tick()
	check(f.frame == 10 and not f.invulnerable(), "first exposed tick")
	tap(KEY_SHIFT)
	await tick(7)
	check(f.mode == Fighter.Mode.FREE and f.cooldown == 19, "cooldown blocks repeat")
	check(hero.position.x > start + 43 and hero.position.x < start + 55, "dash travel")
	await tick(13)
	tap(KEY_SHIFT)
	await tick(6)
	check(f.mode == Fighter.Mode.DASH and f.frame == 0, "Shift buffered through cooldown")
	await stage()
	tap(KEY_J)
	await tick(4)
	tap(KEY_K)
	await tick(3)
	check(f.mode == Fighter.Mode.DASH, "hit confirm cancels recovery")
	await stage(110)
	tap(KEY_J)
	await tick(2)
	tap(KEY_K)
	await tick(4)
	check(f.mode == Fighter.Mode.CUT, "miss cannot cancel startup")
	await tick(2)
	check(f.mode == Fighter.Mode.DASH, "miss cancels after active interval")
	await stage()
	w.enter(Warden.Mode.TELL)
	await tick(28)
	tap(KEY_K)
	await tick(15)
	check(f.health == 100 and hero.position.x > w.position.x, "dash through telegraphed lunge")
	await stage()
	key(KEY_SPACE, true)
	await tick(14)
	tap(KEY_J)
	await tick(4)
	check(f.mode == Fighter.Mode.CUT and w.health == 80, "aerial miss above hurt box")
	key(KEY_SPACE, false)
	completed += 1


func _enemy() -> void:
	await stage(52)
	w.enter(Warden.Mode.CHASE)
	await tick(26)
	check(w.state == Warden.Mode.TELL, "chase then telegraph")
	await tick(25)
	check(not w.hit_box().has_area() and w.armored(), "late tell armor, no early damage")
	await snapshot("tell")
	await tick(7)
	check(f.health == 84 and f.protection > 0 and level.freeze > 0, "enemy contact")
	await tick(16)
	check(f.health == 84 and hero.position.x < 132, "single damage and recoil")
	while f.protection > 1:
		await tick()
	check(f.invulnerable(), "penultimate protection tick")
	await tick()
	check(not f.invulnerable(), "hurt protection expired")
	await stage()
	w.enter(Warden.Mode.TELL)
	w.frame = 29
	tap(KEY_J)
	await tick(4)
	check(w.health == 70 and f.health == 84, "simultaneous trade on late armor")
	await stage()
	w.enter(Warden.Mode.TELL)
	w.frame = 29
	w.health = 10
	tap(KEY_J)
	await tick(4)
	check(w.health == 0 and f.health == 100, "lethal cut suppresses enemy contact")
	await stage()
	f.health = 10
	w.enter(Warden.Mode.TELL)
	await tick(33)
	check(f.health == 0 and f.mode == Fighter.Mode.DOWN, "hero down")
	await tick(96)
	check(f.health == 100 and w.state == Warden.Mode.WATCH, "auto retry")
	completed += 1


func _bindings() -> void:
	await stage()
	button(JOY_BUTTON_X, true)
	await tick()
	button(JOY_BUTTON_X, false)
	check(f.mode == Fighter.Mode.CUT and level.hud.pad, "pad X")
	await tick(6)
	button(JOY_BUTTON_B, true)
	await tick()
	button(JOY_BUTTON_B, false)
	check(f.mode == Fighter.Mode.DASH, "pad B")
	button(JOY_BUTTON_START, true)
	button(JOY_BUTTON_START, false)
	var at: Vector2 = hero.position
	await tick(10)
	check(level.paused and hero.position == at, "pause freezes simulation")
	await snapshot("options")
	button(JOY_BUTTON_DPAD_DOWN, true)
	button(JOY_BUTTON_DPAD_DOWN, false)
	button(JOY_BUTTON_A, true)
	button(JOY_BUTTON_A, false)
	check(level.shake == 2, "controller menu")
	tap(KEY_ESCAPE)
	tap(KEY_F4)
	tap(KEY_M)
	check(not level.paused and level.shake == 0 and level.sound.volume == 2, "settings shortcuts")
	tap(KEY_F2)
	tap(KEY_F3)
	await tick(2)
	check(level.debug and level.hud.tr("CUT") == "SLASH", "debug toggle and localization")
	for locale in ["en", "zh_CN"]:
		TranslationServer.set_locale(locale)
		for pad in [false, true]:
			level.hud.pad = pad
			check(level.hud.bar_gap() >= 1, "hints fit %s pad=%s" % [locale, pad])
	await stage()
	click(MOUSE_BUTTON_LEFT, Vector2(140, 100))
	await tick(5)
	check(w.health == 70 and level.get_node("Camera").offset == Vector2.ZERO, "left mouse attack, shake off")
	await snapshot("boxes")
	click(MOUSE_BUTTON_RIGHT, Vector2(140, 105))
	await tick(3)
	check(f.mode == Fighter.Mode.DASH, "right mouse dodge")
	tap(KEY_R)
	await tick()
	check(f.mode == Fighter.Mode.FREE and f.cooldown == 0 and level.total == 0, "manual retry")
	tap(KEY_F3)
	level.shake = 1
	completed += 1


func _round() -> void:
	await stage()
	for i in 2:
		key(KEY_D, true)
		for j in 60:
			if w.position.x - hero.position.x <= 25:
				break
			await tick()
		key(KEY_D, false)
		tap(KEY_J)
		await tick(9)
		tap(KEY_J)
		await tick(14)
		tap(KEY_J)
		await tick(36 if i == 0 else 18)
	print("Round total=", level.total, " hp=", f.health, " wins=", level.wins)
	check(w.health == 0 and level.total == 80 and level.wins == 1, "two complete chains win")
	await snapshot("win")
	await tick(110)
	check(w.state == Warden.Mode.WATCH and w.health == 80 and level.wins == 1, "round resets with score")
	completed += 1
