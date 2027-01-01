extends "res://tests/combat.gd"
const Journey = preload("res://run/journey.gd")
const Board = preload("res://levels/expedition.tscn")


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	Words.install(false)
	level = Board.instantiate()
	var game := Journey.new("",true)
	level.trip = game
	root.add_child(level)
	level.get_node("Sound").volume = 0
	game.profile.unlocked = 4
	for lang in ["zh_CN","en"]:
		TranslationServer.set_locale(lang)
		level.pad = lang == "en"
		for bell in 12:
			level.book = bell
			level.bell = bell
			level.code = 999999
			game.begin(999999,4,0,bell)
			await _page("ARM")
			await _page("RING")
			if bell == 6:
				await snapshot("m9-orders-"+lang)
			await _page("LOBBY")
			await _page("CHART")
			game.sail(bell%3)
			await _page("ROUTE")
			game.enter(true)
			game.win(45,4,2,1)
			await _page("REWARD")
			if bell == 7:
				game.choose(-1)
			else:
				var id: int = game.offers()[0]
				game.choose(id)
			await _page("ROUTE")
			if bell == 0:
				await snapshot("m10-pair-route-"+lang)
			game.enter(false)
			game.win(40,-1,1,2)
			game.choose(-1)
			await _page("DOCK")
			game.provision("DOCK_HP")
			game.sail((bell+1)%3)
			while game.run.stage < 6:
				game.enter(false)
				game.win(40,3,1,2)
				game.choose(-1)
				if game.run.room == "DOCK":
					game.provision("DOCK_HP")
			await _page("ROUTE")
			game.enter(false)
			game.lose()
			await _page("FALLEN")
			game.retry()
			game.win(40,3,1,3)
			await _page("RESULT")
		await _page("RECORDS")
		await _page("BOOK")
		check(level.ui.overflows.is_empty(),"localized route coverage")
		for row in ["SET02","SET04","SET12","SET14","SET22","SET24","TIDE_HINT5","RELAY_HINT"]:
			check(level.ui.font.width(level.tr(row)) < 277,"hud "+row)
		game.begin(514,1,2,0)
		game.sail(1)
		game.enter(true)
		game.win(22,3,1,2)
		level._advance()
		await tick(5)
		check(level.choices.size() == 5,"elite low health and reroll")
		var old := game.offers()
		var rect: Rect2 = level.ui.rect(4)
		click(MOUSE_BUTTON_LEFT,rect.get_center())
		await tick(5)
		check(game.run.redrawn and not -4 in level.choices and game.offers() != old, "redraw by pointer")
		button(JOY_BUTTON_A,true)
		button(JOY_BUTTON_A,false)
		await tick(5)
		check(level.page == "ROUTE","pad reward")
		game.finish(false)
		await _sets(lang)
	level.queue_free()
	await tick(3)
	await _entry()
	OS.delay_msec(100)
	print("Tide UI: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _page(id: String) -> void:
	level._show(id)
	await tick(2)
	for i in level.choices.size():
		var hit: Rect2 = level.ui.rect(i)
		check(Rect2(0,0,320,160).encloses(hit),"inside "+id)
		for j in i:
			check(not hit.intersects(level.ui.rect(j)),"overlap "+id)
		level._select(i)
		await tick(2)


func _sets(lang: String) -> void:
	var arena := Duel.instantiate()
	arena.encounter = preload("res://run/encounter.gd").new({"tide":true,"stage":6,"region":3,"style":5,
		"opening":4,"tier":1,"hp":460,"life":90,"items":[0,1,2,3,4,5],"slot":3,"damage":20,"sigil":3,"elite":false})
	arena.get_node("Interface/HUD").persist = false
	root.add_child(arena)
	await tick(4)
	arena.set_paused(true)
	arena.hud._option("BUILD")
	await tick(3)
	arena.hud.pad = lang == "en"
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = KEY_ENTER
	arena.hud.handle(e)
	await tick(2)
	check(arena.hud.listing and arena.hud.sets,"inspect active sets")
	await snapshot("m9-sets-"+lang)
	e.keycode = KEY_ESCAPE
	arena.hud.handle(e)
	check(not arena.hud.listing and arena.paused,"back to pause")
	arena.queue_free()
	await tick(3)


func _entry() -> void:
	# Enter from the actual title, but never start or mutate a player's run.
	for index in [0,1]:
		change_scene_to_file("res://levels/front.tscn")
		await tick(7)
		var title = current_scene
		for step in title.ITEMS.find(["TIDE","EXPLORE"][index]):
			tap(KEY_DOWN)
		tap(KEY_ENTER)
		await tick(8)
		var game = current_scene
		check(game.get_script() == preload("res://run/expedition.gd"),"title to board")
		check(game.trip.tide == (index == 0),"correct campaign store")
		game.get_node("Sound").stop()
