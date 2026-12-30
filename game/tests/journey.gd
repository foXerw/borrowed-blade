extends "res://tests/smoke.gd"
const Journey = preload("res://run/journey.gd")
const Encounter = preload("res://run/encounter.gd")
const Duel = preload("res://levels/sparring.tscn")
const PREFIX := "user://testing/journey"


func _run() -> void:
	var routes := {}
	var loadouts := {}
	for code in range(1,101):
		var trip := Journey.new("")
		trip.profile.unlocked = 4
		trip.begin(code,code % 5)
		var route := ""
		for chamber in 7:
			var elite := (code + chamber) % 3 == 0 and chamber < 6
			var spec := trip.opponent(elite)
			check(spec == trip.opponent(elite), "opponent is stable")
			if chamber < 6:
				check(spec.opening != trip.opponent(not elite).opening, "distinct openers")
			else:
				check(spec == trip.opponent(true),"boss doorway has no elite variant")
			route += str(spec.style) + str(spec.opening)
			trip.enter(elite)
			check(Journey.valid(trip.profile), "fight snapshot")
			if chamber == 6:
				for j in 3:
					var previous := trip.run.duplicate(true)
					trip.lose()
					check(trip.run.room == "FALLEN", "free retry")
					trip.retry()
					for field in ["hp","items","slot","stage","seed","lives"]:
						check(previous[field] == trip.run[field], "free retry restores " + field)
			trip.win(40,chamber%2,1,1)
			if chamber == 6:
				break
			var offers := trip.offers()
			check(offers.size() == (3 if elite else 2) and offers == trip.offers(), "offers are stable")
			for id in offers:
				check(not trip.run.items.has(id) and offers.count(id)==1,"no duplicates")
			trip.choose(offers[0])
			if trip.run.room == "CROSS":
				if code % 2:
					trip.explore()
					trip.arrive(code % 4)
				else:
					trip.arrive(0)
			check(trip.run.slot == chamber%2 and Journey.valid(trip.profile), "cross-room carry")
		check(trip.result.victory and trip.profile.active.is_empty() and trip.profile.won == 1,"victory")
		routes[route] = 1
		loadouts[str(trip.result.items)] = 1
	print("100 seeds, opponent/opening orders ",routes.size(),", ordered charm picks ",loadouts.size())
	check(routes.size() >= 90 and loadouts.size() >= 90, "diversity")
	var game := Journey.new(PREFIX)
	game.store.clear()
	game = Journey.new(PREFIX)
	for n in 4:
		game.begin(301+n,game.profile.unlocked)
		game.enter(true)
		game.win(18,1,3,0)
		var pick: int = game.offers()[1]
		game.choose(pick)
		game.enter(false)
		var previous := game.run.duplicate(true)
		game = Journey.new(PREFIX)
		check(game.problem == OK and game.run == previous, "save resume")
		var arena := Duel.instantiate()
		arena.encounter = Encounter.new(game.opponent(false))
		root.add_child(arena)
		await tick(3)
		check(arena.fighter.health == 18 and arena.fighter.stored == arena.rules.quake, "carry applied")
		key(KEY_R,true)
		key(KEY_TAB,true)
		await tick(2)
		key(KEY_R,false)
		key(KEY_TAB,false)
		check(arena.fighter.health == 18 and arena.foe.drill == 0, "no training reset exploit")
		arena.queue_free()
		await tick()
		game.lose()
		game.retry()
		game.lose()
		check(game.run.is_empty() and not game.result.victory,"normal retry used")
		var training := Duel.instantiate()
		root.add_child(training)
		await tick(2)
		check(training.rules.foe_hp == 80 and training.rules.cuts[2].damage == 18 and training.rules.rush.damage == 32,"training isolated")
		training.queue_free()
		await tick()
	game.store.clear()
	print("M5 state: %d checks / %d failures" % [checks,failures])
	quit(1 if failures else 0)
