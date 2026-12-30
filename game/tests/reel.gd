extends "res://tests/combat.gd"
## A capture-only montage of playable scenes at their normal update rate.
const Title = preload("res://levels/front.tscn")
const Board = preload("res://levels/expedition.tscn")
const Road = preload("res://levels/pilgrimage.tscn")
const Journey = preload("res://run/journey.gd")
const Encounter = preload("res://run/encounter.gd")


func _switch(node: Node) -> void:
	if is_instance_valid(level):
		level.queue_free()
	level = node
	root.add_child(level)
	await tick(1)


func _run() -> void:
	Words.install(false)
	var title = Title.instantiate()
	title.persist = false
	await _switch(title)
	await tick(76)
	var board := Board.instantiate()
	board.trip = Journey.new("")
	await _switch(board)
	board.trip.begin(753250,0,1,6)
	board._advance()
	await tick(44)
	tap(KEY_RIGHT)
	await tick(32)
	var duel := Duel.instantiate()
	duel.encounter = Encounter.new(board.trip.opponent(true))
	duel.get_node("Interface/HUD").persist = false
	await _switch(duel)
	key(KEY_D,true)
	var draw := false
	for i in 196:
		var knight: Fighter = duel.fighter
		var guard: Warden = duel.foe
		if guard.state == Warden.Mode.TELL:
			key(KEY_D,false)
		if guard.gold() and knight.mode == Fighter.Mode.FREE:
			tap(KEY_K)
		elif knight.mode == Fighter.Mode.DASH and knight.frame == 8:
			tap(KEY_J)
			draw = true
		elif draw and knight.mode == Fighter.Mode.CUT and knight.index == 1 and knight.frame == 8:
			tap(KEY_J)
		elif draw and knight.mode == Fighter.Mode.FREE and knight.stored:
			tap(KEY_L)
		await tick()
	key(KEY_D,false)
	var road := Road.instantiate()
	road.layout_seed = 3672
	road.target_mask = 5
	road.region = 1
	await _switch(road)
	var count := 0
	var jumping := false
	key(KEY_D,true)
	for i in 169:
		if road.hero.velocity.y >= 0 and jumping:
			key(KEY_SPACE,false)
			jumping = false
		var x: int = road.layout.platforms[0].position.x-32 if count == 0 else road.layout.platforms[count-1].end.x-8
		if road.hero.is_on_floor() and road.hero.position.x >= x:
			key(KEY_SPACE,true)
			count += 1
			jumping = true
		await tick()
	key(KEY_SPACE,false)
	key(KEY_D,false)
	var arena := Duel.instantiate()
	arena.get_node("Interface/HUD").persist = false
	arena.encounter = Encounter.new({"region":3,"stage":6,"style":2,"opening":0,"elite":false,
		"tier":0,"life":75,"hp":320,"damage":18,"items":[0,2,3,4,5,6],"slot":-1,"sigil":0,"oath":2})
	await _switch(arena)
	var moving := true
	key(KEY_D,true)
	for i in 475:
		var boss: Warden = arena.foe
		if moving and boss.state == Warden.Mode.TELL:
			key(KEY_D,false)
			moving = false
		if boss.gold() and boss.danger().intersects(arena.fighter.hurt_box()) and arena.fighter.mode == Fighter.Mode.FREE:
			tap(KEY_K)
		elif arena.fighter.stored:
			tap(KEY_L)
		await tick()
	print("Reel: ",arena.counters," counters / phase ",arena.foe.phase)
	arena.sound.stop()
	OS.delay_msec(130)
	await tick(4)
	quit()
