extends "res://tests/combat.gd"
## Godot 4.5, --fixed-fps 60. No user progress or settings are written.
const Field = preload("res://art/tide_region.gd")
const Court = preload("res://art/court.gd")
const Encounter = preload("res://run/encounter.gd")
var pulses := 0
var cases := 0


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	await _plates()
	_mechanics()
	for region in 4:
		await _arena(region)
	await _classic()
	check(cases == 7, "all region checks returned")
	OS.delay_msec(100)
	await tick(2)
	print("Tide regions: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _plates() -> void:
	var board := Court.new()
	board.set_tide_region(2)
	root.add_child(board)
	await tick(2)
	check(board._plates.size() == 1, "pre-tree opt-in skips default background")
	var seen := {}
	for i in 4:
		var art = Court.TIDE_THEMES[i].new(320, 180, 814)
		var start := Time.get_ticks_usec()
		art.paint()
		print("Region %d static background: %.2f ms" % [i, (Time.get_ticks_usec() - start) / 1000.0])
		var pixels: PackedByteArray = art.img.get_data()
		var opaque := true
		for alpha in range(3, pixels.size(), 4):
			if pixels[alpha] != 255:
				opaque = false
				break
		check(opaque, "background fully covers viewport")
		check(art.img.get_size() == Vector2i(320, 180), "background size")
		for prev in seen.values():
			check(prev != pixels, "different scenery per region")
		seen[i] = pixels
		var repeat = Court.TIDE_THEMES[i].new(320, 180, 814)
		repeat.paint()
		check(repeat.img.get_data() == pixels, "seeded background")
		board.set_tide_region(i)
		await tick(2)
		check(board._plates[board._theme].get_size() == Vector2(320, 180), "solo board")
		await snapshot("tide-landscape-" + str(i))
	check(board._plates.size() == 4, "cache visited tide themes")
	board.set_theme_index(0)
	await tick(2)
	check(board._theme == 0 and board._plates.size() == 5, "classic index restored")
	board.set_tide_region(0)
	check(board._plates.size() == 5, "cached tide plate reused")
	board.queue_free()
	await tick(2)
	cases += 1


func _pulse() -> void:
	pulses += 1


func _mechanics() -> void:
	var field := Field.new()
	var actor := CharacterBody2D.new()
	field.charged.connect(_pulse)
	field.setup(0)
	actor.position = Vector2(field.center_x, 139)
	actor.velocity.x = 95
	for i in 35:
		field.tick(actor)
	check(field.progress == 0 and not field.ready_charge, "port requires a stop")
	actor.velocity = Vector2.ZERO
	actor.position.y = 126
	for i in 30:
		field.tick(actor)
	check(field.progress == 0, "standing above dock is not a landing")
	actor.position.y = 139
	for i in 23:
		field.tick(actor)
	check(not field.ready_charge and field.progress < 100, "port last unfilled tick")
	field.tick(actor)
	check(field.ready_charge and pulses == 1 and field.progress == 100, "standing charge")
	var old_x := field.center_x
	for i in 300:
		field.tick(actor)
	check(field.ready_charge and pulses == 1, "cannot stack idle charges")
	check(field.take_bonus() == 5 and field.center_x != old_x, "bonus moves next dock")
	check(field.take_bonus(true) == 0, "only one payout")
	actor.position.x = field.center_x
	for i in 25:
		field.tick(actor)
	check(field.take_bonus(true) == 9, "counter payout")
	field.setup(1)
	check(field.progress == 0 and not field.ready_charge, "clean wind entry")
	actor.position = Vector2(field.center_x, 111)
	for i in 23:
		actor.position.x = field.center_x
		field.tick(actor)
	check(not field.ready_charge, "jump needs 24 wind ticks")
	actor.position.x = field.center_x
	field.tick(actor)
	check(field.ready_charge, "jump double rate")
	field.take_bonus()
	actor.position.y = 139
	for i in 47:
		actor.position.x = field.center_x
		field.tick(actor)
	check(not field.ready_charge, "ground takes twice as long")
	field.tick(actor)
	check(field.ready_charge, "ground wind charge")
	field.setup(1)
	actor.position.x = 160
	for i in 990:
		field.tick(actor)
	check(not field.ready_charge, "stationary mid-point cannot farm moving gusts")
	field.setup(2)
	actor.position.x = field.center_x
	for i in Field.BEACON_WAIT:
		field.tick(actor)
	check(not field.ready_charge and field.progress == 99, "warning gives no early reward")
	field.tick(actor)
	check(field.ready_charge, "opening tick")
	field.take_bonus()
	actor.position = Vector2(field.center_x, 115)
	for i in Field.BEACON_WAIT + Field.BEACON_OPEN - 1:
		field.tick(actor)
	check(not field.ready_charge, "airborne over a beacon")
	actor.position.y = 139
	field.tick(actor)
	check(field.ready_charge, "landing on final lit tick")
	field.take_bonus()
	old_x = field.center_x
	actor.position.x = 15
	for i in Field.BEACON_WAIT + Field.BEACON_OPEN:
		field.tick(actor)
	check(not field.ready_charge and field.progress == 0 and field.center_x != old_x, "miss rotates beacon")
	field.setup(3)
	for i in Field.BEACON_WAIT + Field.BEACON_OPEN:
		field.tick(actor)
	check(field.mode == Field.Mode.WIND, "starfall swaps on miss")
	for i in Field.WIND_MIX_TICKS:
		field.tick(actor)
	check(field.mode == Field.Mode.BEACON, "starfall wind timeout")
	actor.position.x = field.center_x
	for i in Field.BEACON_WAIT + 1:
		field.tick(actor)
	check(field.take_bonus() == 5 and field.mode == Field.Mode.WIND, "starfall swaps after banked hit")
	for i in Field.WIND_HOLD:
		actor.position.x = field.center_x
		field.tick(actor)
	check(field.take_bonus(true) == 9 and field.mode == Field.Mode.BEACON, "starfall loops")
	check(actor.position.y == 139 and actor.velocity == Vector2.ZERO, "no knockback or input changes")
	actor.free()
	field.free()
	cases += 1


func _arena(region: int) -> void:
	level = Duel.instantiate()
	level.get_node("Interface/HUD").persist = false
	level.encounter = Encounter.new({
		"tide": true, "region": region, "items": [], "stage": region * 2, "life": 100,
		"tier": 0, "elite": false, "style": 5 if region == 3 else 3 + region % 2,
		"opening": 3, "hp": 200, "damage": 12, "sigil": 2, "slot": -1,
	})
	root.add_child(level)
	hero = level.hero
	f = level.fighter
	w = level.foe
	var field: Field = level.field
	await tick(6)
	check(field.region == region and field.progress == 0, "field idle before first action")
	check(field.get_index() > level.get_node("Court").get_index() and field.get_index() < hero.get_index(), "actors above field")
	await snapshot("tide-field-" + str(region))
	if region == 0:
		hero.position.x = field.center_x
		w.position.x = 289
		w.enter(Warden.Mode.CHASE)
		await tick(9)
		var start := field.progress
		check(start > 0, "arena advances floor clock")
		level.set_paused(true)
		await tick(6)
		check(field.progress == start, "pause preserves charge")
		level.set_paused(false)
		level.freeze = 4
		await tick(4)
		check(field.progress == start, "combat freeze preserves charge")
		await tick(17)
		check(field.ready_charge, "live charge")
		await snapshot("tide-ready")
		var original: int = f.rules.cuts[0].damage
		f._cut(0, 1, w.position.x)
		f.frame = f.move.windup
		level._resolve()
		check(field.ready_charge and level.surges == 0, "a whiff keeps the banked bonus")
		w.position = hero.position + Vector2(19, 0)
		var before := w.health
		level._resolve()
		check(before - w.health == original + 5 and level.surges == 1, "confirmed contact adds five")
		check(f.rules.cuts[0].damage == original and not field.ready_charge, "immutable move")
		level.restart()
		check(level.surges == 0 and field.progress == 0, "room retry clears progress")
		hero.position = Vector2(field.center_x, 139)
		for i in Field.HARBOR_HOLD:
			field.tick(hero)
		w.position = hero.position + Vector2(20, 0)
		f.stored = f.rules.rush
		f._cast(w.position.x)
		f.frame = f.move.windup
		before = w.health
		level._resolve()
		check(before - w.health == f.rules.rush.damage + 9 and level.surges == 1, "return strike adds nine")
	level.sound.stop()
	level.queue_free()
	await tick(2)
	cases += 1


func _classic() -> void:
	level = Duel.instantiate()
	level.get_node("Interface/HUD").persist = false
	root.add_child(level)
	await tick(4)
	check(level.field == null and level.surges == 0, "no field in classic training")
	level.queue_free()
	await tick(2)
	cases += 1
