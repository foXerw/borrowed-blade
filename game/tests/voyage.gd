extends SceneTree
## Run state and disk round trips. Combat inputs and rendering have separate tests.
const Journey = preload("res://run/journey.gd")
const Voyage = preload("res://run/voyage.gd")
const Weave = preload("res://run/weave.gd")
const Bells = preload("res://run/bells.gd")
const Store = preload("res://run/save_store.gd")
const Encounter = preload("res://run/encounter.gd")
const Fighter = preload("res://combat/swordsman.gd")
const Warden = preload("res://actors/warden/warden.gd")
const Player = preload("res://actors/player/player.tscn")
const ROUTES := [[0,1,2], [0,2,1], [1,0,2], [1,2,0], [2,0,1], [2,1,0]]
const PER_ROUTE := 64
var folder := "user://qa-voyage-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var prefix := folder + "/tide"
var checks := 0
var failures := 0
var completed := 0
var reloads := 0
var seen_rooms := {}
var ports := {}
var carry := {}
var trip: Journey
var base: Fighter.Rules
var hero := Player.instantiate()
var foe := Warden.new()


func _initialize() -> void:
	base = load("res://combat/sparring.tres")
	_isolation()
	_disk_runs()
	_recovery()
	_limits()
	_bounds()
	_drafts()
	check(completed == 6, "all voyage groups finished")
	check(trip.store.clear() == OK, "remove temporary voyage")
	check(DirAccess.remove_absolute(folder) == OK, "temporary folder empty")
	hero.free()
	foe.free()
	print("Voyage: %d checks / %d failures / %d disk reloads" % [checks, failures, reloads])
	quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 12:
			printerr("FAIL: ", label)


func _isolation() -> void:
	var home := folder + "/classic"
	var legacy := Journey.new("")
	legacy.begin(84796, 1)
	legacy.enter(true)
	legacy.win(61, 1, 2, 1)
	var expected := legacy.profile.duplicate(true)
	# Compatible pre-bell saves have no oath fields or campaign marker.
	for key in ["marks", "last_tier", "last_oath", "last_bell"]:
		legacy.profile.erase(key)
	for key in ["bell", "oath", "flawless", "matches", "finishers"]:
		legacy.run.erase(key)
	expected.last_tier = 0
	var old := Store.new(home)
	check(old.write(legacy.profile) == OK, "legacy fixture")
	var classic := Journey.new(home)
	check(classic.problem == OK and classic.profile == expected, "legacy defaults and existing reward")
	var choices := classic.offers()
	trip = Journey.new(prefix, true)
	check(trip.run.is_empty() and trip.profile.played == 0, "tide starts independently")
	trip.begin(777, 0)
	check(not trip._accepts(classic.profile.duplicate(true)), "reject active classic in tide file")
	check(not classic._accepts(trip.profile.duplicate(true)), "reject active tide in classic file")
	var reopened := Journey.new(home)
	check(reopened.profile == expected and reopened.offers() == choices, "classic offers unchanged")
	reopened.choose(choices[0])
	check(Journey.new(prefix, true).run == trip.run, "classic save cannot change voyage")
	check(old.clear() == OK and trip.store.clear() == OK, "clear both fixtures")
	completed += 1


func _reload(room: String) -> void:
	check(trip.problem == OK, "commit " + room)
	check(Journey.valid(trip.profile.duplicate(true)), "valid state " + room)
	var previous := trip
	trip = Journey.new(prefix, true)
	reloads += 1
	seen_rooms[room] = true
	check(trip.problem == OK and not trip.recovered, "undamaged pair " + room)
	check(trip.profile == previous.profile, "reload exact snapshot " + room)
	check(trip.store.generation == previous.store.generation, "read never advances version")
	check(trip.run.get("room", "RESULT") == room, "next screen " + room)


func _disk_runs() -> void:
	trip = Journey.new(prefix, true)
	for branch in ROUTES.size():
		var order: Array = ROUTES[branch]
		trip.begin(73011 + branch, 1, branch % 3)
		check(trip.run.rolls == 2 and trip.run.items.is_empty(), "fresh voyage")
		for stage in 7:
			if stage in [0, 2]:
				_reload("CHART")
				var available := Voyage.open_isles(trip.run)
				check(available.size() == 3 - trip.run.isles.size(), "all unvisited islands")
				var next: int = order[trip.run.isles.size()]
				check(next in available, "chart offers chosen island")
				trip.sail(next)
			_reload("ROUTE")
			var region: int = 3 if stage == 6 else order[int(stage / 2.0)]
			check(trip.region() == region and trip.run.stage == stage, "correct island at every stop")
			var elite := (stage + branch) % 2 == 0 and stage < 6
			var spec := trip.opponent(elite)
			check(spec.tide and spec.region == region and spec.elite == elite, "map preview")
			check(spec.style == 5 if stage == 6 else spec.style in [0, 1, 3, 4], "campaign enemy pool")
			trip.enter(elite)
			_reload("FIGHT")
			check(trip.opponent(elite) == spec, "same encounter after reload")
			_fighter(spec)
			if stage in [0, 6]:
				_retry(spec, stage == 6)
			var slot: int = [0, -1, 1, -1, 3, 4, -1][stage]
			var tokens: int = trip.run.rolls
			trip.win(28 + stage, slot, 1, 1, 1, true, 1)
			if stage == 6:
				check(trip.result.victory and trip.result.isles == order, "all islands in order")
				check(trip.result.surges == 7 and trip.result.retries == 2, "one settlement per win")
				_reload("RESULT")
				check(trip.profile.won == branch + 1 and trip.profile.history[0].cleared == 7, "victory archived")
				break
			_reload("REWARD")
			check(trip.run.slot == slot and trip.run.rolls == tokens + int(elite), "carry and elite payout")
			_reward(stage, elite)
			if trip.run.room == "DOCK":
				_dock(branch)
	check(ports.size() == 4, "all dock actions exercised")
	for id in [0, 1, 3, 4]:
		check(id in carry, "carried imprint %d" % id)
	check(seen_rooms.size() == 7, "restored chart, route, fight, fallen, reward, dock and result")
	completed += 1


func _fighter(spec: Dictionary) -> void:
	var encounter := Encounter.new(spec)
	var rules := encounter.prepare(base)
	var f := Fighter.new(hero, rules)
	f.reset(Vector2(91, 139))
	foe.reset(rules, Vector2(227, 139), true)
	encounter.start(f, foe)
	check(f.health == trip.run.hp and foe.health == spec.hp, "restore HP in actual encounter")
	check(foe.technique.kind == spec.opening and f.oath == trip.run.oath, "restore opener and stance")
	check(encounter.charms.weave.counts_by_family == Weave.counts(trip.run.items), "weave reassembled")
	if spec.slot >= 0:
		carry[spec.slot] = true
		check(f.stored != null and f.stored.kind == spec.slot, "no overwrite of saved move")


func _retry(spec: Dictionary, boss: bool) -> void:
	var lives: int = trip.run.lives
	var items: Array = trip.run.items.duplicate()
	trip.lose()
	_reload("FALLEN")
	check(trip.run.lives == lives and trip.run.items == items, "no charge on loss screen")
	trip.retry()
	_reload("FIGHT")
	check(trip.run.lives == lives - int(not boss), "only ordinary retries consume lives")
	check(spec == trip.opponent(trip.run.elite), "retry restores room entry")


func _reward(stage: int, elite: bool) -> void:
	var before := trip.offers()
	check(before.size() == (3 if elite else 2), "reward width")
	check(before == trip.offers(), "opening menu does not reroll")
	var options := before
	if stage in [0, 2, 5]:
		var tokens: int = trip.run.rolls
		trip.redraw()
		options = trip.offers()
		_reload("REWARD")
		check(trip.run.redrawn and trip.run.rolls == tokens - 1, "one reroll persisted")
		check(options == trip.offers() and options.any(func(id): return id not in before), "visible change survives reload")
	for list in [before, options]:
		for id in list:
			check(id not in trip.run.items and list.count(id) == 1, "no duplicate charms")
		if stage % 2 == 0 and Weave.counts(trip.run.items)[trip.region()] < 4:
			check(trip.region() in list.map(Weave.family), "chart promise holds through redraw")
	trip.choose(options[0])
	check(not trip.run.redrawn and trip.run.items.size() == stage + 1, "one item awarded")


func _dock(branch: int) -> void:
	_reload("DOCK")
	var old := trip.run.duplicate(true)
	var choices := Voyage.dock_choices(old)
	check(("DOCK_MOVE" in choices) == (old.slot < 0), "no dock overwrite")
	check(("DOCK_PLUS" in choices) == (old.stage < 6 and old.lives < 2), "retry cap")
	check(("DOCK_SWAP" in choices) == (old.stage < 6), "no useless boss reroll")
	var choice: String = choices[(branch + old.stage) % choices.size()]
	ports[choice] = true
	var move := trip.dock_move()
	trip.provision(choice)
	check(trip.run.slot == (move if choice == "DOCK_MOVE" else old.slot), "dock move")
	check(trip.run.rolls == old.rolls + 2 * int(choice == "DOCK_SWAP"), "dock token")
	check(trip.run.lives == old.lives + int(choice == "DOCK_PLUS"), "dock life")
	var expected := mini(100, old.hp + 32 * int(choice == "DOCK_HP"))
	check(trip.run.hp == (maxi(60, expected) if old.stage == 6 else expected), "dock HP and boss minimum")


func _recovery() -> void:
	trip.begin(41466, 1, 2, 6)
	trip.sail(1)
	trip.enter(true)
	trip.win(51, 3, 0, 0)
	trip.redraw()
	var checkpoint := trip.profile.duplicate(true)
	var offered := trip.offers()
	trip.choose(offered[0])
	# Only this test's latest save is damaged. Its previous slot is a paid reroll.
	var newest: String = prefix + Store.SLOTS[trip.store._active]
	var file := FileAccess.open(newest, FileAccess.WRITE)
	file.store_8(0)
	file.close()
	trip = Journey.new(prefix, true)
	reloads += 1
	check(trip.recovered and trip.problem == OK and trip.profile == checkpoint, "recover paid reroll")
	check(trip.offers() == offered and trip.run.rolls == 2 and trip.run.redrawn, "no lost or free reroll")
	trip.choose(offered[0])
	_reload("ROUTE")
	check(trip.run.items == [offered[0]] and trip.run.slot == 3, "new save repairs damaged slot")
	trip.enter(false)
	_retry(trip.opponent(false), false)
	var wins: int = trip.profile.won
	var seals: int = trip.profile.marks
	trip.lose()
	check(not trip.result.victory and not trip.result.rang, "no lives left ends attempt")
	_reload("RESULT")
	check(trip.profile.won == wins and trip.profile.marks == seals, "defeat grants no stamp")
	check(trip.profile.history[0].cleared == 1 and trip.profile.last_bell == 6, "loss in log with last order")
	completed += 1


func _limits() -> void:
	trip.begin(999999, 0, 1, 8)
	for stage in 6:
		if trip.run.room == "CHART":
			trip.sail(Voyage.open_isles(trip.run)[0])
		trip.enter(true)
		trip.win(1, -1, 0, 0)
		trip.choose(trip.offers()[0])
		if trip.run.room == "DOCK":
			trip.provision("DOCK_SWAP" if stage < 5 else "DOCK_MOVE")
		_reload(trip.run.room)
	check(trip.run.hp == 50 and trip.run.rolls == 12, "half-HP cap beats boss floor, max tokens")
	check(trip.run.stage == 6 and trip.run.slot in [3, 4], "boss provisioning saved")
	trip.enter(true)
	check(not trip.run.elite and not trip.opponent(true).elite, "boss cannot become elite")
	trip.win(50, -1, 0, 0)
	check(trip.result.rang and trip.result.risks == 6, "all elites with half-life seal")
	_reload("RESULT")
	completed += 1


func _bounds() -> void:
	var run := Journey.new("", true)
	run.begin(999999, 1)
	for mutation in [{"isles":[0]}, {"rolls":-1}, {"rolls":13}, {"surges":-1}, {"redrawn":true},
			{"slot":2}, {"slot":5}, {"room":"DOCK"}, {"room":"TRAIL"}, {"room":"CROSS"}]:
		var broken := run.profile.duplicate(true)
		broken.active.merge(mutation, true)
		check(not Journey.valid(broken), "reject " + str(mutation))
	for islands in [[0, 0], [0, 3], ["0", 1], [0]]:
		var bad := run.profile.duplicate(true)
		bad.active.merge({"room":"ROUTE", "stage":2, "isles":islands}, true)
		check(not Journey.valid(bad), "reject invalid chart order")
	run.begin(554, 0, 0, 7)
	run.sail(0)
	run.enter(true)
	run.win(68, -1, 0, 0)
	check(run.offers() == [-2, -3] and run.run.rolls == 2, "no-charm contract skips token payout")
	run.choose(-2)
	run.enter(false)
	run.win(100, 0, 0, 0)
	check(run.offers().is_empty(), "full imprint in no-charm contract")
	run.choose(-1)
	check("DOCK_SWAP" not in Voyage.dock_choices(run.run), "no useless redraw supply")
	completed += 1


func _drafts() -> void:
	var results := [0, 0, 0, 0, 0]
	var redraws := 0
	var n := PER_ROUTE * ROUTES.size()
	for index in ROUTES.size():
		var order: Array = ROUTES[index]
		var by_route := [0, 0, 0, 0, 0]
		for sample in PER_ROUTE:
			var seed_value := 1000 + sample + PER_ROUTE * index
			for style in 5:
				var draft := Journey.new("", true)
				# Mastery, default mixed, default mixed with redraws, Triad, default blind choice.
				var contract: int = [5, 0, 0, 6, 0][style]
				draft.begin(seed_value, 0, sample % 3, contract)
				for stage in 6:
					if draft.run.room == "CHART":
						draft.sail(order[draft.run.isles.size()])
					draft.enter((stage + sample) % 2 == 1)
					draft.win(100, -1, 1, 1)
					var offers := draft.offers()
					var tally := Weave.counts(draft.run.items)
					var choice: int = _pick(offers, tally, style)
					if style == 3:
						check(tally[Weave.family(choice)] < 2, "Triad has a legal next pair")
					var need := style == 2 and tally[Weave.family(choice)] >= 2
					if (need or (style == 3 and (stage + sample) % 2 == 0)) and draft.run.rolls:
						draft.redraw()
						var rerolled := draft.offers()
						check(rerolled.any(func(id): return id not in offers), "paid redraw changes cards")
						choice = _pick(rerolled, tally, style)
						if style == 3:
							check(tally[Weave.family(choice)] < 2, "Triad stays viable after paid redraw")
						else:
							redraws += 1
					draft.choose(choice)
					if draft.run.room == "DOCK":
						draft.provision("DOCK_HP")
				var counts := Weave.counts(draft.run.items)
				var made := (4 in counts and 2 in counts) if style in [0, 4] else counts == [2, 2, 2]
				by_route[style] += int(made)
				results[style] += int(made)
				draft.enter(false)
				draft.win(92, -1, 0, 0)
				var earned := (4 in counts) if contract == 5 else (made or contract == 0)
				check(earned == draft.result.rang, "seal follows actual loadout")
				check(Bells.count_seals(draft.profile.marks) == int(earned), "only completed contract marked")
		check(by_route[0] > 0 and by_route[1] > 0, "both builds reachable on route " + str(order))
	print("%d route/seed pairs, focus 4+2, mix, mix with rerolls, Triad, blind 4+2: %s / mix rerolls %d" % [
		n, results, redraws])
	check(results[1] > n / 2 and results[2] >= results[1], "reachability and reroll benefit")
	check(results[3] == n, "Triad possible across every route and sampled seed")
	completed += 1


func _pick(offers: Array, tally: Array[int], style: int) -> int:
	var id: int = offers[0]
	if style == 4:
		return id
	for candidate in offers:
		var next := tally[Weave.family(candidate)]
		var previous := tally[Weave.family(id)]
		if (style == 0 and next > previous) or (style != 0 and next < previous):
			id = candidate
	return id
