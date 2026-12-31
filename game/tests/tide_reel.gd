extends "res://tests/combat.gd"
## Local press-kit capture. Fixed-step gameplay, representative starting loadouts.
const Front = preload("res://levels/front.tscn")
const Board = preload("res://levels/expedition.tscn")
const Journey = preload("res://run/journey.gd")
const Encounter = preload("res://run/encounter.gd")


func _cut(next: Node) -> void:
	if is_instance_valid(level):
		level.queue_free()
	level = next
	root.add_child(level)
	await tick()


func _run() -> void:
	Words.install(false)
	preload("res://run/bindings.gd").install("")
	TranslationServer.set_locale("zh_CN")
	var title := Front.instantiate()
	title.persist = false
	await _cut(title)
	await tick(85)
	var board := Board.instantiate()
	board.trip = Journey.new("",true)
	await _cut(board)
	board.trip.begin(602100,0)
	board._advance()
	await tick(45)
	tap(KEY_RIGHT)
	await tick(24)
	tap(KEY_LEFT)
	await tick(22)
	await _fight(0,3,3,0,[],170)
	await _fight(1,4,4,1,[4,5],196)
	board = Board.instantiate()
	board.trip = Journey.new("",true)
	await _cut(board)
	board.trip.begin(602100,0)
	board.trip.sail(2)
	board.trip.enter(true)
	board.trip.win(88,4,1,1)
	board._advance()
	await tick(58)
	tap(KEY_DOWN)
	await tick(48)
	await _fight(2,3,3,2,[0,1,4,5],186)
	await _fight(3,5,4,0,[0,1,2,3,4,6],910)
	level.sound.stop()
	OS.delay_msec(180)
	await tick(4)
	print("Reel done")
	quit()


func _fight(region: int, style: int, opening: int, oath: int, items: Array, duration: int) -> void:
	var arena := Duel.instantiate()
	arena.get_node("Interface/HUD").persist = false
	arena.encounter = Encounter.new({"region":region,"stage":region*2,"style":style,"opening":opening,
		"tier":0,"life":100,"hp":[94,138,176,402][region],"damage":12+region*2,"elite":false,"tide":true,
		"slot":-1,"sigil":0,"oath":oath,"items":items})
	await _cut(arena)
	arena.sound.volume = 1
	arena.assist = true
	var last := 0
	for i in duration:
		# A hidden capture window can lose focus. Only the recorder resumes it.
		if arena.paused:
			arena.set_paused(false)
		var enemy: Warden = arena.foe
		var player: Fighter = arena.fighter
		var dx: float = enemy.position.x-arena.hero.position.x
		var axis := 0
		if player.mode == Fighter.Mode.FREE and enemy.state != Warden.Mode.TELL and absf(dx) > 26:
			axis = int(signf(dx))
		if axis != last:
			if last:
				key(KEY_A if last < 0 else KEY_D,false)
			if axis:
				key(KEY_A if axis < 0 else KEY_D,true)
			last = axis
		if enemy.gold() and player.can_evade_within(1) and enemy.danger().intersects(player.hurt_box()):
			tap(KEY_K)
		elif region == 1 and player.mode == Fighter.Mode.DASH and player.frame == 6:
			tap(KEY_J)
		elif player.stored and not player.counter_queue:
			tap(KEY_L)
		elif region == 3 and absf(dx) < 26 and enemy.state != Warden.Mode.TELL and i%6 == 0:
			tap(KEY_J)
		await tick()
		if enemy.health == 0 and enemy.frame >= 40:
			break
	if last:
		key(KEY_A if last < 0 else KEY_D,false)
	print("Scene ",region," / counters ",arena.counters," phase ",arena.foe.phase," enemy ",arena.foe.health," paused ",arena.paused)
