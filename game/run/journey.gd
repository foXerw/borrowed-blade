extends RefCounted
## Only the entrance to a room is durable. All random choices are pure functions of
## the contract seed, room and salt. Opening a menu never advances the RNG.
const Store = preload("res://run/save_store.gd")
const Bells = preload("res://run/bells.gd")
const Voyage = preload("res://run/voyage.gd")
const LAST := 6
var tide := false
const TIERS := 5
const ITEM_COUNT := 12
const MAX_HP := 100
const RIVAL_HP := [78, 98, 116, 132, 148, 166, 320]
const DAMAGE := [12, 13, 14, 14, 15, 16, 18]
const MAX_HISTORY := 8
const SIGILS := ["PULSE", "HUNGER", "STORM", "SILENCE"]
const STOPS := ["ROUTE", "FIGHT", "REWARD", "CROSS", "TRAIL", "FALLEN"]
var profile := {"schema":1, "played":0, "won":0, "best":0, "unlocked":1,
	"catalog":0, "last":0, "history":[], "active":{}, "marks":0,"last_bell":0,"last_oath":0,"last_tier":0}
var result := {}
var store: Store
var problem: Error = OK
var recovered := false
var _expected_generation := 0
var run: Dictionary:
	get: return profile.active


func _init(prefix := "user://chime", at_sea := false) -> void:
	tide = at_sea
	if tide and prefix == "user://chime":
		prefix = "user://tide"
	if prefix.is_empty():
		return
	store = Store.new(prefix, _accepts)
	var old := store.read_snapshot()
	_expected_generation = store.generation
	problem = store.last_error
	recovered = store.recovered
	if not old.is_empty():
		profile = old
		_upgrade(profile)


func _accepts(data: Dictionary) -> bool:
	return valid(data) and (data.active.is_empty() or data.active.has("isles") == tide)


static func _upgrade(d: Dictionary) -> void:
	d.merge({"marks":0,"last_bell":0,"last_oath":0,"last_tier":0})
	if not d.active.is_empty():
		d.active.merge({"oath":0,"bell":0,"matches":0,"finishers":0,"flawless":0})


static func _numbers(d: Dictionary, keys: Dictionary) -> bool:
	for key in keys:
		var n = d.get(key)
		if not n is int or n < keys[key][0] or n > keys[key][1]:
			return false
	return true


static func valid(data: Dictionary) -> bool:
	if not _numbers(data, {"schema":[1,1],"played":[0,99999999],"won":[0,99999999],
			"best":[0,99999999],"unlocked":[1,TIERS-1],"catalog":[0,4095],"last":[0,999999]}):
		return false
	if data.won > data.played or not data.get("history") is Array or data.history.size() > MAX_HISTORY:
		return false
	for line in data.history:
		if not line is Dictionary or not _numbers(line,{"seed":[1,999999],"tier":[0,4],"cleared":[0,7],"score":[0,99999999]}):
			return false
	var r = data.get("active")
	if not r is Dictionary:
		return false
	_upgrade(data)
	if not _numbers(data,{"marks":[0,(1<<36)-1],"last_bell":[0,11],"last_oath":[0,2],"last_tier":[0,data.unlocked]}):
		return false
	if r.is_empty():
		return true
	if not _numbers(r,{"oath":[0,2],"bell":[0,11],"matches":[0,3],"finishers":[0,99999],"flawless":[0,7]}):
		return false
	if not _numbers(r, {"seed":[1,999999],"tier":[0,data.unlocked],"stage":[0,LAST],
			"hp":[1,100],"slot":[-1,4 if r.has("isles") else 1],"score":[0,99999999],"stars":[0,9],"perfect":[0,99999999],
			"casts":[0,99999999],"retries":[0,99999999],"lives":[0,2],"risks":[0,6]}):
		return false
	if not r.get("elite") is bool or not r.get("items") is Array:
		return false
	if r.get("room") not in STOPS and not (r.has("isles") and r.get("room") in ["CHART","DOCK"]):
		return false
	if r.has("isles") and not Voyage.valid(r):
		return false
	if r.room == "FALLEN" and r.stage < LAST and r.lives == 0:
		return false
	if r.elite and (r.room not in ["FIGHT","FALLEN","REWARD"] or r.stage == LAST):
		return false
	if (r.room == "REWARD" and r.stage == LAST) or (r.room in ["CROSS","TRAIL"] and r.stage not in [2,4,6]):
		return false
	if r.items.size() > r.stage:
		return false
	if r.hp > Bells.life_cap(r.bell) or (r.bell == 7 and not r.items.is_empty()):
		return false
	for id in r.items:
		if not id is int or id < 0 or id >= ITEM_COUNT or r.items.count(id) != 1:
			return false
	return true


func save() -> void:
	if store:
		problem = store.write(profile, _expected_generation)
		# A failed write may have seen newer data, but this profile did not load it.
		if problem == OK:
			_expected_generation = store.generation


func begin(code: int, tier: int, oath := 0, bell := 0) -> void:
	assert(code >= 1 and code <= 999999 and tier <= profile.unlocked and tier >= 0)
	result = {}
	profile.last = code
	profile.last_oath = oath
	profile.last_tier = tier
	profile.last_bell = bell
	profile.played += 1
	profile.active = {
		"seed":code,"tier":tier,"stage":0,"room":"ROUTE","hp":Bells.life_cap(bell),"slot":-1,
		"oath":oath,"bell":bell,"finishers":0,"matches":0,"flawless":0,
		"items":[],"stars":0,"score":0,"perfect":0,"casts":0,"retries":0,
		"lives":2 if tier == 0 else 1,"elite":false,"risks":0}
	if tide:
		Voyage.launch(run)
	save()


func region() -> int:
	return Voyage.current(run) if tide else int(run.stage / 2.0)


func sigil() -> int:
	return int(run.seed) % SIGILS.size()


func pattern() -> int:
	return 1 + roll(55) % 6


func gift() -> int:
	return roll(87) % 2 if run.slot < 0 else -1


func capped(hp: int) -> int:
	return clampi(hp,1,Bells.life_cap(run.bell))


func roll(salt: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(run.seed) * 719 + int(run.stage) * 101 + salt
	return rng.randi()


func opponent(hard: bool) -> Dictionary:
	var stage: int = run.stage
	var tier: int = run.tier
	var boss := stage == LAST
	hard = not boss and (hard or run.bell == 4)
	var style := 2 if boss else (roll(0) % 2 + int(hard)) % 2
	var opening := (roll(1) % 2 + int(hard)) % 2
	if tide:
		var pair := Voyage.foe(run,hard,roll(0),roll(1))
		style = pair[0]
		opening = pair[1]
	var hp: int = (Voyage.HEALTH[stage] if tide else RIVAL_HP[stage]) + (26 if hard else 0)
	var damage: int = DAMAGE[stage] + (2 if hard else 0)
	return {"tide":tide,"style":style, "opening":opening, "tier":tier, "elite":hard,
		"hp":Bells.enemy_hp(roundi(hp * (1.0 + 0.135*tier)),run.bell),
		"damage":damage + tier*2 + (6 if run.bell == 10 else 0),
		"region":region(), "stage":stage, "oath":run.oath,"bell":run.bell,
		"slot":opening if run.bell == 9 and run.slot < 0 else run.slot,"items":run.items.duplicate(),
		"life":run.hp,"sigil":sigil()}


func enter(hard: bool) -> void:
	assert(run.room == "ROUTE")
	run.elite = (hard or run.bell == 4) and run.stage < LAST
	run.room = "FIGHT"
	save()


func win(hp: int, slot: int, perfect: int, casts: int, finishers := 0, flawless := false, surges := 0) -> void:
	assert(run.room == "FIGHT")
	run.hp = capped(hp + (0 if run.elite or run.stage == LAST else 10) + (4 if run.bell == 4 and run.elite else 0))
	run.slot = slot
	run.finishers += finishers
	run.flawless += int(flawless)
	run.perfect += perfect
	run.casts += casts
	run.risks += int(run.elite)
	if tide:
		run.surges += surges
		run.score += 25 * surges
		if run.elite and run.bell != 7:
			run.rolls += 1
	run.score += 100 + run.tier * 40 + int(run.elite) * 100 + mini(150,perfect * 8 + casts * 14)
	if run.stage == LAST:
		finish(true)
	else:
		run.room = "REWARD"
		save()


func offers() -> Array:
	if run.bell == 7:
		return [-2,-3] if run.slot == -1 else []
	if tide:
		var initial := Voyage.offers(run,roll(7))
		if run.redrawn:
			return Voyage.offers(run,roll(120),initial)
		return initial
	var bag := []
	for i in ITEM_COUNT:
		if not run.items.has(i):
			bag.append(i)
	var choices := []
	for i in (3 if run.elite else 2):
		choices.append(bag.pop_at(roll(7+i) % bag.size()))
	return choices


func redraw() -> void:
	assert(tide and run.room == "REWARD" and run.rolls > 0 and not run.redrawn and run.bell != 7)
	run.redrawn = true
	run.rolls -= 1
	save()


func sail(isle: int) -> void:
	assert(tide and run.room == "CHART" and isle in Voyage.open_isles(run))
	run.isles.append(isle)
	run.room = "ROUTE"
	save()


func dock_move() -> int:
	return 3 + roll(201)%2


func provision(action: String) -> void:
	assert(tide and run.room == "DOCK" and action in Voyage.dock_choices(run))
	match action:
		"DOCK_HP": run.hp = capped(run.hp+32)
		"DOCK_PLUS": run.lives += 1
		"DOCK_SWAP": run.rolls += 2
		"DOCK_MOVE": run.slot = dock_move()
	run.room = "ROUTE"
	if run.stage == 2:
		run.room = "CHART"
	elif run.stage == 4:
		run.isles.append(Voyage.open_isles(run)[0])
	else:
		run.hp = capped(maxi(run.hp,60))
	save()


func choose(id: int) -> void:
	assert(run.room == "REWARD" and (id == -1 or offers().has(id)))
	if id == -1:
		run.hp = capped(run.hp+28)
	elif id <= -2:
		run.slot = -2-id
	else:
		run.items.append(id)
		profile.catalog |= 1 << id
	run.stage += 1
	run.elite = false
	run.room = "CROSS" if run.stage % 2 == 0 else "ROUTE"
	if tide:
		run.redrawn = false
		if run.room == "CROSS":
			run.room = "DOCK"
	save()


func explore() -> void:
	assert(run.room == "CROSS")
	run.room = "TRAIL"
	save()


func arrive(stars: int, matched := false) -> void:
	assert(run.room in ["CROSS","TRAIL"] and stars >= 0 and stars <= 3)
	run.stars += stars
	run.score += stars * 55
	if matched and run.room == "TRAIL":
		run.matches += 1
		if run.slot < 0:
			run.slot = gift()
		else:
			run.score += 55
	run.hp = capped(run.hp + (8+stars*6 if run.room == "TRAIL" else 0))
	if stars == 3 and run.stage < LAST:
		run.lives = mini(2,run.lives+1)
	if run.stage == LAST:
		run.hp = capped(maxi(run.hp,60))
	run.room = "ROUTE"
	save()


func lose() -> void:
	assert(run.room == "FIGHT")
	if run.stage != LAST and run.lives == 0:
		finish(false)
		return
	run.room = "FALLEN"
	save()


func retry() -> void:
	assert(run.room == "FALLEN")
	run.room = "FIGHT"
	run.retries += 1
	if run.stage != LAST:
		run.lives -= 1
	run.score = maxi(0,run.score - 50)
	save()


func finish(victory: bool) -> void:
	result = run.duplicate(true)
	result.victory = victory
	result.unlocked = false
	result.rang = victory and Bells.won(run)
	result.first = false
	if result.rang:
		var seal := Bells.medal(run.bell,run.oath)
		result.first = (profile.marks & seal) == 0
		profile.marks |= seal
	if victory:
		profile.won += 1
		result.score += 500 + result.hp * 2
		if run.tier == profile.unlocked and profile.unlocked < TIERS-1:
			profile.unlocked += 1
			result.unlocked = true
	profile.best = maxi(profile.best, result.score)
	profile.history.push_front({"seed":run.seed,"tier":run.tier,"cleared":7 if victory else run.stage,"score":result.score})
	profile.history.resize(mini(MAX_HISTORY,profile.history.size()))
	profile.active = {}
	save()
