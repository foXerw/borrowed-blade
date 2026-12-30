extends "res://tests/combat.gd"
## Real arenas, movement, hit boxes, rewards and achievements. No player saves.
const Board = preload("res://levels/expedition.tscn")
const Journey = preload("res://run/journey.gd")
const Layout = preload("res://art/path_layout.gd")
const Bells = preload("res://run/bells.gd")
var trip := Journey.new("")
var fights := 0
var total_steps := 0
var elapsed := 0


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	level = Board.instantiate()
	level.trip = trip
	root.add_child(level)
	level.get_node("Sound").volume = 0
	trip.profile.unlocked = 4
	TranslationServer.set_locale("zh_CN")
	await tick(6)
	if "--steel" in OS.get_cmdline_user_args():
		for style in 3:
			await _run_trial(1,style)
	elif "--matrix" in OS.get_cmdline_user_args():
		for id in 12:
			for style in 3:
				await _run_trial(id,style)
		check(Bells.count_seals(trip.profile.marks) == 36,"all 36 seals")
		print("Seals ",Bells.count_seals(trip.profile.marks)," / fights ",fights," / ticks ",total_steps)
	else:
		await _menu()
		await _rules()
		await _run_trial(6,2)
	check(level.ui.overflows.is_empty(),"layout")
	level.get_node("Sound").stop()
	await tick(3)
	OS.delay_msec(140)
	print("Marathon: %d checks / %d failures" % [checks,failures])
	quit(1 if failures else 0)


func _menu() -> void:
	tap(KEY_ENTER)
	await tick(5)
	tap(KEY_UP)
	tap(KEY_ENTER)
	await tick(5)
	check(level.page == "RING","select bell")
	for i in 6:
		tap(KEY_RIGHT)
	await tick(2)
	check(level.book == 6,"choose keeper")
	await snapshot("m8-ring")
	tap(KEY_ENTER)
	await tick(5)
	tap(KEY_DOWN)
	await tick(2)
	await snapshot("m8-oath")
	tap(KEY_ENTER)
	await tick(7)
	check(trip.run.bell == 6 and trip.run.oath == 1, "technique and contract")
	trip.finish(false)


func _rules() -> void:
	for lang in ["zh_CN","en"]:
		TranslationServer.set_locale(lang)
		for i in 12:
			level.book = i
			level.bell = i
			level._show("RING")
			await tick(2)
			level._show("ARM")
			level._select(i%4)
			await tick(2)
			trip.begin(799990+i%5,4,i%3,i)
			check(Journey.valid(trip.profile),"initial profile")
			trip.enter(true)
			trip.win(50,0,1,1)
			check(Journey.valid(trip.profile),"reward profile")
			level._show("REWARD")
			await tick(2)
			trip.choose(-1)
			trip.enter(false)
			trip.win(40,-1,0,0)
			trip.choose(-1)
			trip.explore()
			var gift := trip.gift()
			trip.arrive(1,true)
			check(trip.run.slot == gift and trip.run.matches == 1,"gift slot")
			trip.finish(false)
			check(not trip.result.rang, "no medal on incomplete run")
	TranslationServer.set_locale("zh_CN")


func _run_trial(id: int, style: int) -> void:
	# Choose the full-health default ruleset for the first run and vary later fights.
	var seed_id := 753000 + id*40 + style*5
	trip.begin(seed_id,4 if id == 11 else 0,style,id)
	level._advance()
	await tick(5)
	elapsed = 0
	for step_index in 38:
		if level.page == "RESULT":
			break
		var stage: int = trip.run.stage
		var elite := id == 4 or (id == 11 and stage%2 == 1)
		match level.page:
			"ROUTE":
				if elite and level.choices.size() > 1:
					tap(KEY_RIGHT)
				tap(KEY_ENTER)
			"FIGHT":
				await _duel(level.chamber,id)
			"REWARD":
				if id == 1 and level.choices.has(-1) and trip.run.hp < 78:
					tap(KEY_UP)
				tap(KEY_ENTER)
			"CROSS":
				if id not in [5,6]:
					tap(KEY_RIGHT)
				elif id == 6 and stage == 2:
					await snapshot("m8-pact")
				tap(KEY_ENTER)
			"TRAIL":
				await _path(level.chamber,7 if id == 5 else trip.pattern())
			"FALLEN": tap(KEY_ENTER)
			_:
				check(false,"bad page "+level.page)
				break
		await tick(6)
	if trip.result.is_empty():
		check(false,"no conclusion")
		trip.finish(false)
	var result := trip.result
	print("Trial ",id+1," style ",style," ticks ",elapsed," cleared ",result.victory," progress ",Bells.progress(result,result.victory)," / ",Bells.TARGET[id])
	check(result.rang and result.first,"seal earned %d / %d" % [id,style])
	check(Journey.valid(trip.profile),"result profile")
	if capture:
		await snapshot("m8-clear")


func _duel(arena: Node2D,id: int) -> void:
	fights += 1
	arena.sound.volume = 0
	arena.assist = true
	arena.set_paused(false)
	var age := 0
	var left := false
	var right := false
	for t in 2700:
		if level.page != "FIGHT" or not is_instance_valid(arena):
			break
		var foe: Warden = arena.foe
		var fighter: Fighter = arena.fighter
		var dx: float = foe.position.x - arena.hero.position.x
		var attack: bool = id == 1 and (int(trip.run.get("finishers",8)) + arena.finishers) < 8
		var close := absf(dx) < 27
		var axis := 0
		if foe.health > 0 and fighter.health > 0:
			if fighter.mode == Fighter.Mode.FREE and not close and not foe.gold():
				axis = int(signf(dx))
			if foe.state == Warden.Mode.TELL and foe.technique.pillar():
				axis = 0
		if left != (axis < 0):
			left = axis < 0
			key(KEY_A,left)
		if right != (axis > 0):
			right = axis > 0
			key(KEY_D,right)
		if foe.health > 0 and fighter.health > 0:
			if foe.gold() and fighter.can_evade_within(1) and not fighter.dash_queue and foe.danger().intersects(fighter.hurt_box()):
				tap(KEY_K)
			elif attack:
				if close and t%4 == 0:
					tap(KEY_J)
			elif fighter.stored and not fighter.counter_queue:
				tap(KEY_L)
		age += 1
		await tick()
	if left:
		key(KEY_A,false)
	if right:
		key(KEY_D,false)
	total_steps += age
	elapsed += age
	check(level.page != "FIGHT","room ended")


func _path(path: Node2D, mask: int) -> void:
	var points: Array[int] = []
	var floor_index := 0
	var step_index := 0
	for i in 3:
		var fork: Dictionary = Layout.FORKS[path.layout.forks[i]]
		if mask & (1 << i):
			points.append(path.layout.platforms[step_index].position.x-32)
			for j in fork.steps.size():
				points.append(path.layout.platforms[step_index+j].end.x-8)
		else:
			for j in fork.gaps.size():
				points.append(path.layout.floors[floor_index+j].end.x-11)
		step_index += fork.steps.size()
		floor_index += fork.gaps.size()
	key(KEY_D,true)
	var index := 0
	var jumping := false
	for i in 740:
		if level.page != "TRAIL" or not is_instance_valid(path):
			break
		if jumping and path.hero.velocity.y >= 0:
			key(KEY_SPACE,false)
			jumping = false
		if index < points.size() and path.hero.is_on_floor() and path.hero.position.x >= points[index]:
			key(KEY_SPACE,true)
			jumping = true
			index += 1
		if capture and i == 136:
			await snapshot("m8-contract")
		await tick()
	key(KEY_D,false)
	key(KEY_SPACE,false)
	check(level.page == "ROUTE","trail completed")
