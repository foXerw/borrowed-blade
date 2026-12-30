extends "res://tests/combat.gd"
## Frame boundaries run in real combat ticks. Guided timing is checked separately.
const EchoMove = preload("res://combat/echo_move.gd")


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	level = Duel.instantiate()
	level.get_node("Interface/HUD").persist = false
	root.add_child(level)
	hero = level.hero
	f = level.fighter
	w = level.foe
	await tick(5)
	check(level.assist and f.stored == null, "default guided start")
	await snapshot("m3-court")
	await _guided()
	await _boundaries()
	await _one_slot()
	await _return_rush()
	await _return_quake()
	await _combat_edges()
	await _controls()
	check(completed == 7, "all groups finished")
	level.sound.stop()
	OS.delay_msec(120)
	await tick(2)
	print("M3: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func prep(drill: int, gap := 32.0) -> void:
	w.drill = drill
	await stage(gap)
	w.enter(Warden.Mode.TELL)


func last_ticks(n: int) -> void:
	w.frame = w.technique.tell_ticks - n
	tap(KEY_K)
	await tick(n)


func _guided() -> void:
	level.assist = true
	await prep(Warden.Drill.ALTERNATE)
	await tick(27)
	check(not w.gold(), "no premature gold cue")
	await tick()
	check(w.gold(), "cue begins five combat ticks before contact")
	await snapshot("m3-gold")
	await tick(12)
	check(w.gold() and w.frame == 32, "guide stretches five ticks into fifteen")
	tap(KEY_K)
	await tick(3)
	check(f.stored == f.rules.rush and level.perfects == 1, "last guided input")
	check(level.freeze == 4 and level.focus == 15, "capture feedback")
	await tick(8)
	await snapshot("m3-perfect")
	var left: int = level.focus
	tap(KEY_ESCAPE)
	await tick(18)
	check(level.paused and level.focus == left and f.stored != null, "pause freezes focus and slot")
	tap(KEY_ESCAPE)
	await tick(25)
	check(level.focus == 0 and f.stored != null, "stored after focus")
	await snapshot("m3-ready")
	tap(KEY_F1)
	check(not level.assist, "F1 full speed")
	tap(KEY_R)
	await tick()
	check(not f.stored and not f.casting and not level.focus and not level.freeze, "restart clears capture")
	completed += 1


func _boundaries() -> void:
	for ahead in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]:
		await prep(Warden.Drill.RUSH)
		await last_ticks(ahead)
		check(f.health == 100, "dash i-frame %d" % ahead)
		check((f.stored != null) == (ahead <= 5), "precise boundary %d" % ahead)
		if ahead == 6:
			check(level.message == &"EARLY", "feedback when early")
		await tick(9)
		check(level.perfects <= 1 and f.health == 100, "no repeat contacts %d" % ahead)
	await prep(Warden.Drill.QUAKE)
	await last_ticks(11)
	check(f.health == 84 and f.stored == null, "too early, guard expired")
	await prep(Warden.Drill.RUSH, 97)
	await last_ticks(4)
	check(f.stored == null and level.perfects == 0, "no steal outside attack")
	await prep(Warden.Drill.RUSH, 34)
	key(KEY_A, true)
	await last_ticks(5)
	key(KEY_A, false)
	check(f.stored == f.rules.rush and not w.danger().intersects(f.hurt_box()), "escaped original footprint")
	await prep(Warden.Drill.RUSH)
	key(KEY_SPACE, true)
	await tick(22)
	await last_ticks(4)
	key(KEY_SPACE, false)
	check(not f.stored and not level.perfects, "no steal above the blade")
	await prep(Warden.Drill.RUSH)
	f.protection = 25
	await last_ticks(3)
	check(not f.stored and f.health == 100, "hurt immunity does not earn a charge")
	await prep(Warden.Drill.RUSH)
	tap(KEY_L)
	await tick()
	check(level.message == &"NO_MOVE" and f.mode == Fighter.Mode.FREE, "empty slot feedback")
	await last_ticks(3)
	await tick(37)
	check(f.stored == f.rules.rush and level.total == 0, "input before acquisition cannot auto-fire")
	completed += 1


func _one_slot() -> void:
	await prep(Warden.Drill.ALTERNATE)
	await last_ticks(5)
	for i in 125:
		if w.state == Warden.Mode.TELL:
			break
		await tick()
	check(w.technique == f.rules.quake and w.state == Warden.Mode.TELL, "alternating second move")
	await last_ticks(3)
	check(f.stored == f.rules.rush and level.captures == 1 and level.perfects == 2, "slot never overwritten")
	check(level.message == &"KEPT", "full slot feedback")
	await tick(37)
	f.take_hit(-1)
	check(f.stored == f.rules.rush, "stored through nonlethal hit")
	f.health = 1
	f.take_hit(-1)
	check(f.stored == null, "KO clears imprint")
	completed += 1


func _return_rush() -> void:
	await prep(Warden.Drill.RUSH, 29)
	key(KEY_D, true)
	await last_ticks(4)
	check(f.stored != null and f.counter_queue == 0, "rush learned")
	tap(KEY_L)
	await tick(4)
	check(f.counter_queue == 16 and f.stored != null, "buffer survives hitstop")
	await tick(7)
	check(f.mode == Fighter.Mode.CAST and f.casting == f.rules.rush, "cast on dash cancel")
	check(hero.facing == -1 and hero.position.x > w.position.x, "turn around even holding forward")
	key(KEY_D, false)
	check(f.stored == null and f.counter_queue == 0, "consume on release")
	await tick(2)
	check(w.health == 80, "rush startup")
	await tick()
	check(level.total == 32 and level.freeze == 6 and level.counters == 1, "rush hit and weight")
	await tick(3)
	await snapshot("m3-rush")
	tap(KEY_L)
	await tick(30)
	check(level.total == 32 and level.counters == 1, "no duplicate or free second use")
	await prep(Warden.Drill.RUSH, -33)
	f.stored = f.rules.rush
	w.frame = w.technique.tell_ticks - 4
	tap(KEY_L)
	await tick(4)
	check(w.state == Warden.Mode.STUN and f.health == 100, "counter breaks armor")
	await prep(Warden.Drill.RUSH, 130)
	f.stored = f.rules.rush
	tap(KEY_L)
	await tick(28)
	check(level.total == 0 and not f.stored and level.counters == 0, "miss costs charge")
	completed += 1


func _return_quake() -> void:
	await prep(Warden.Drill.QUAKE, 48)
	await tick(37)
	check(w.gold() and w.danger().size.x == 124, "radial tell")
	await snapshot("m3-quake-tell")
	tap(KEY_K)
	await tick(5)
	check(f.stored == f.rules.quake, "quake learned")
	await tick(38)
	check(f.stored == f.rules.quake and f.mode == Fighter.Mode.FREE, "save until free")
	hero.position.x = 117
	w.position.x = 194
	click(MOUSE_BUTTON_MIDDLE, Vector2(148, 75))
	await tick(6)
	check(f.casting == f.rules.quake and w.health == 80, "middle mouse and traveling front")
	var first := f.hit_box().size.x
	await tick(6)
	check(f.hit_box().size.x > first and level.total == 36, "outgoing wave matches radius")
	check(f.hit_box().get_center().x == hero.position.x, "wave centered on caster")
	await tick(2)
	await snapshot("m3-quake")
	await tick(35)
	check(level.counters == 1 and w.health == 44, "quake hits once")
	await prep(Warden.Drill.QUAKE, -50)
	f.stored = f.rules.quake
	w.health = 20
	tap(KEY_L)
	await tick(14)
	check(level.wins == 1 and w.health == 0 and level.total == 20, "counter KO counts actual HP")
	await tick(110)
	check(not f.stored and not f.casting and level.wins == 1, "no charge carried into next bout")
	completed += 1


func _combat_edges() -> void:
	level.assist = true
	await prep(Warden.Drill.RUSH)
	w.frame = w.technique.tell_ticks - f.rules.perfect_ticks
	var start: float = hero.position.x
	key(KEY_A, true)
	tap(KEY_K)
	await tick()
	key(KEY_A, false)
	check(f.dash_queue > 0 and hero.position.x == start, "tap held in guided time")
	await tick(2)
	check(f.mode == Fighter.Mode.DASH and hero.position.x < start, "left tap survives guided time")
	level.assist = false
	await prep(Warden.Drill.RUSH)
	level.freeze = 2
	stick(-1.0)
	button(JOY_BUTTON_B, true)
	button(JOY_BUTTON_B, false)
	stick(0.0)
	await tick(3)
	check(f.mode == Fighter.Mode.DASH and hero.facing == -1, "stick tap survives hitstop")
	await prep(Warden.Drill.RUSH)
	tap(KEY_K)
	await tick()
	check(hero.facing == 1, "neutral dash has no stale direction")

	await stage(100)
	key(KEY_SPACE, true)
	await tick(3)
	key(KEY_SPACE, false)
	await tick(13)
	tap(KEY_SPACE)
	await tick()
	check(hero.buffered > 0 and not hero.is_on_floor(), "landing jump buffered")
	tap(KEY_ESCAPE)
	check(level.paused and hero.buffered == 0, "pause clears pending landing jump")
	tap(KEY_ESCAPE)
	await tick(8)
	check(hero.is_on_floor(), "no jump after resume")

	await prep(Warden.Drill.RUSH)
	w.frame = w.technique.tell_ticks - 2
	tap(KEY_J)
	await tick()
	check(w.gold() and not f.can_evade_within(1), "locked cut blocks impossible last-frame prompt")
	await prep(Warden.Drill.RUSH)
	f.cooldown = 3
	check(f.can_evade_within(3) and not f.can_evade_within(2), "prompt includes cooldown boundary")
	check(not f.can_evade_within(0), "no prompt after impact")

	for side in [-1, 1]:
		await prep(Warden.Drill.QUAKE)
		w.facing = -side
		w.frame = w.technique.tell_ticks - 1
		hero.position.x = w.position.x + 30 * side
		start = hero.position.x
		await tick()
		check(f.mode == Fighter.Mode.HURT, "backside quake hits")
		await tick(level.freeze + 1)
		check((hero.position.x - start) * side > 0, "backside quake pushes away from source")
	completed += 1


func _controls() -> void:
	w.drill = Warden.Drill.ALTERNATE
	level.restart()
	tap(KEY_TAB)
	await tick()
	check(w.drill == Warden.Drill.RUSH, "Tab locks rush")
	button(JOY_BUTTON_LEFT_SHOULDER, true)
	button(JOY_BUTTON_LEFT_SHOULDER, false)
	await tick()
	check(w.drill == Warden.Drill.QUAKE, "LB locks quake")
	f.stored = f.rules.rush
	w.enter(Warden.Mode.CHASE)
	button(JOY_BUTTON_RIGHT_SHOULDER, true)
	button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await tick(2)
	check(f.casting == f.rules.rush and level.hud.pad, "RB release")
	await stage()
	f.stored = f.rules.quake
	click(MOUSE_BUTTON_LEFT, Vector2(25, 43))
	await tick()
	check(f.casting == f.rules.quake, "slot click")
	await prep(Warden.Drill.RUSH)
	w.frame = w.technique.tell_ticks - 1
	click(MOUSE_BUTTON_RIGHT, Vector2(160, 165))
	await tick()
	check(f.stored == f.rules.rush, "right click over action bar still evades")
	click(MOUSE_BUTTON_MIDDLE, Vector2(160, 165))
	await tick()
	check(f.counter_queue > 0, "middle click over action bar still counters")
	await stage()
	for lang in ["zh_CN", "en"]:
		TranslationServer.set_locale(lang)
		for is_pad in [true, false]:
			level.hud.pad = is_pad
			check(level.hud.bar_gap() > 0, "bar spacing " + lang)
			var counter: String = level.hud._key("COUNTER")
			var label: String = level.hud.tr("PERFECT") % counter
			check(level.hud.font.width(label) <= 118, "success clear of side panels")
			label = level.hud.tr("TEACH") % level.hud._key("DASH")
			check(level.hud.font.width(label) < 280, "start prompt width")
	TranslationServer.set_locale("en")
	f.stored = f.rules.quake
	level.hud.pad = true
	await tick(2)
	await snapshot("m3-english")
	tap(KEY_ESCAPE)
	await tick(2)
	await snapshot("m3-menu")
	tap(KEY_ESCAPE)
	completed += 1
