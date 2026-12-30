extends "res://tests/combat.gd"
## Drive the shipped game through the same event stream as the desktop window.
const Trip = preload("res://run/journey.gd")
const Board = preload("res://levels/expedition.tscn")
var trip := Trip.new("")
var ticks := 0
var rooms := 0
var fought := 0
var max_transition := 0
var snapshots := {}
var took := 0


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	level = Board.instantiate()
	level.trip = trip
	root.add_child(level)
	level.fresh = 457312
	TranslationServer.set_locale("zh_CN")
	await tick(9)
	await snapshot("m5-lobby")
	tap(KEY_ENTER)
	await tick(5)
	check(level.page == "ARM","select technique")
	await snapshot("m8-arm")
	tap(KEY_ENTER)
	await tick(6)
	while rooms < 40 and level.page != "RESULT":
		var page: String = level.page
		if page not in snapshots:
			snapshots[page] = true
			await snapshot("m5-"+page.to_lower())
		match page:
			"ROUTE":
				if trip.run.stage in [1,3,5]:
					tap(KEY_RIGHT)
					await tick()
				var start := Time.get_ticks_msec()
				tap(KEY_ENTER)
				await tick(2)
				max_transition = maxi(max_transition,Time.get_ticks_msec()-start)
			"FIGHT":
				fought += 1
				await _fight(level.chamber)
			"REWARD":
				tap(KEY_ENTER)
			"CROSS":
				if took > 0:
					tap(KEY_RIGHT)
				tap(KEY_ENTER)
			"TRAIL":
				took += 1
				await _cross(level.chamber)
			"FALLEN":
				tap(KEY_ENTER)
			_:
				check(false, "unexpected page " + page)
				break
		await tick(6)
		rooms += 1
	check(not trip.result.is_empty() and trip.result.victory and trip.result.items.size() == 6,"six rewards and a clear")
	check(took == 1 and fought == 7,"full trip")
	print("Fights ",fought," / combat ticks ",ticks," / transition max ms ",max_transition," / result ",trip.result)
	await snapshot("m5-result")
	if not trip.result.is_empty():
		level._show("RECORDS")
		await tick(4)
		await snapshot("m5-history")
		tap(KEY_ENTER)
		await tick(4)
		await snapshot("m5-book")
	check(level.ui.overflows.is_empty(),"no overflows")
	level.get_node("Sound").stop()
	OS.delay_msec(120)
	await tick(2)
	print("Expedition: %d checks / %d failures" % [checks,failures])
	quit(1 if failures else 0)


func _fight(arena: Node2D) -> void:
	arena.set_paused(false)
	var start := ticks
	var boss: bool = trip.run.stage == 6
	for i in 4100:
		if level.page != "FIGHT" or not is_instance_valid(arena):
			break
		if arena.paused:
			arena.set_paused(false)
		var foe: Warden = arena.foe
		var fighter: Fighter = arena.fighter
		var gap: float = foe.position.x - arena.hero.position.x
		key(KEY_A,false)
		key(KEY_D,false)
		if foe.health and fighter.health:
			if fighter.stored and not fighter.counter_queue:
				tap(KEY_L)
			elif foe.gold() and fighter.mode == Fighter.Mode.FREE and not fighter.dash_queue:
				key(KEY_D if gap > 0 else KEY_A,true)
				tap(KEY_K)
			elif fighter.mode == Fighter.Mode.FREE and absf(gap) > 28:
				key(KEY_D if gap > 0 else KEY_A,true)
		if boss and i == 11:
			await snapshot("m5-throne")
		if boss and foe.health > 0 and foe.health < arena.rules.foe_hp*0.43 and not snapshots.has("late"):
			snapshots.late = true
			await snapshot("m5-late")
		await tick()
		ticks += 1
	key(KEY_A,false)
	key(KEY_D,false)
	check(level.page != "FIGHT","victory returned to map")
	print("Combat ",fought," ticks ",ticks-start)


func _cross(path: Node2D) -> void:
	var next := 0
	var jumping := false
	key(KEY_D,true)
	for i in 820:
		if level.page != "TRAIL" or not is_instance_valid(path):
			break
		if jumping and path.hero.velocity.y >= 0:
			jumping = false
			key(KEY_SPACE,false)
		if next < path.layout.floors.size()-1 and path.hero.is_on_floor() and path.hero.position.x >= path.layout.floors[next].end.x-11:
			jumping = true
			next += 1
			key(KEY_SPACE,true)
		if i == 175:
			await snapshot("m5-path")
		await tick()
	key(KEY_D,false)
	key(KEY_SPACE,false)
	check(level.page == "ROUTE","complete path")
