extends RefCounted
## No chapter objects survive the initial unlock check. All combats start from
## a fresh room and the five-bout circuit has its own, in-memory backpack.
const Journal = preload("res://run/story.gd")
const Slots = preload("res://run/story_slots.gd")
const Store = preload("res://run/save_store.gd")
const PREFIX := "user://echo_trials"
const CIRCUIT := 6
const HEAL := 25
const NAMES := ["ENEMY_0","ENEMY_2","LL_SA","ENEMY_8","ENEMY_11","ENEMY_12","ET_FIVE"]
var unlocked := 0
var story_error := false
var store: Store
var scores: Dictionary
var choice := 0
var tier := 0
var oath := 0
var splits: Array[Dictionary] = []
var life := 100
var held := -1
var ticks := 0
var hits := 0
var counters := 0
var won := false
var improved := false
var saved := true


func _init(story_prefix := Journal.PREFIX, score_prefix := PREFIX) -> void:
	for i in Slots.COUNT:
		var j := Journal.new(Slots.path(story_prefix,i))
		story_error = story_error or j.problem != OK
		unlocked = maxi(unlocked,progress(j))
	choice = unlocked
	store = Store.new(score_prefix, _valid)
	scores = store.read_snapshot().get("scores",{})


static func progress(j: Journal) -> int:
	if j.chapter.state.is_empty() or j.chapter.state.mark <= Journal.Tower.Mark.KING: return 0
	if j.sea.state.is_empty() or j.sea.state.step <= Journal.Sea.Step.ADMIRAL: return 1
	if j.river.state.is_empty() or j.river.state.step <= Journal.River.Step.NINE: return 2
	if j.foundry.state.is_empty() or j.foundry.state.step <= Journal.Foundry.Step.SHADOW: return 3
	if j.city.state.is_empty() or j.city.state.step <= Journal.Citadel.Step.CROWN: return 4
	return 5


func available(index: int) -> bool:
	return index >= 0 and (index <= unlocked or (index == CIRCUIT and unlocked == 5))


func begin() -> bool:
	if not available(choice): return false
	splits.clear()
	life = 100
	held = -1
	ticks = 0
	hits = 0
	counters = 0
	won = false
	improved = false
	saved = true
	return true


func next() -> int:
	return splits.size()+1 if choice == CIRCUIT else choice


func continuing() -> bool:
	return won and choice == CIRCUIT and splits.size() < 5


func room() -> Dictionary:
	# Only supply the inputs to the chapter's encounter builder. In particular,
	# entry.slot matters at the crown and the sea seed fixes the opening.
	var data := {"tier":tier,"style":oath,"hp":life,"slot":held,"items":[],"picks":[]}
	var spec: Dictionary
	match next():
		0,1:
			data.mark = Journal.Tower.Mark.GATE if next() == 0 else Journal.Tower.Mark.KING
			spec = Journal.Tower.new(data).encounter(false)
		2:
			var sea := Journal.Sea.new()
			sea.state = data
			data.merge({"stage":6,"step":Journal.Sea.Step.ADMIRAL,"seed":0})
			spec = sea.encounter()
		3:
			var river := Journal.River.new()
			river.state = data
			data.step = Journal.River.Step.NINE
			spec = river.encounter([])
		4:
			var forge := Journal.Foundry.new()
			forge.state = data
			data.step = Journal.Foundry.Step.SHADOW
			data.echo = -1
			spec = forge.encounter()
		5:
			var city := Journal.Citadel.new()
			city.state = data
			data.step = Journal.Citadel.Step.CROWN
			data.entry = {"slot":held}
			spec = city.encounter()
			spec.life = life
	# Leave the chapter stage intact for arena scenery.
	spec.trial = splits.size()+1 if choice == CIRCUIT else 0
	spec.elapsed = ticks
	return spec


func settle(victory: bool, arena: Node2D) -> void:
	won = victory
	ticks += arena.spar_ticks
	hits += arena.injuries
	counters += arena.counters
	splits.append({"foe":next(),"ticks":arena.spar_ticks,"hits":arena.injuries})
	life = arena.fighter.health
	held = arena.fighter.stored.kind if arena.fighter.stored else -1
	if continuing():
		life = mini(100, life + HEAL)
	elif won:
		_record()


func _id(index: int) -> int:
	return (index * 5 + tier) * 3 + oath


func best(index: int) -> Dictionary:
	return scores.get(_id(index),{}) if available(index) else {}


static func _valid(snapshot: Dictionary) -> bool:
	if snapshot.size() != 2 or not snapshot.get("version") is int or snapshot.version != 1:
		return false
	if not snapshot.get("scores") is Dictionary:
		return false
	for id in snapshot.scores:
		var record = snapshot.scores[id]
		if not id is int or id < 0 or id >= (CIRCUIT + 1) * 15: return false
		if not record is Dictionary or record.size() != 2: return false
		if not record.get("ticks") is int or record.ticks < 1: return false
		if not record.get("hits") is int or record.hits < 0: return false
	return true


func _record() -> void:
	# A second window may have finished while this fight was in progress.
	var current := store.read_snapshot()
	if store.last_error != OK:
		saved = false
		return
	scores = current.get("scores",{})
	var old := best(choice)
	if old and old.ticks <= ticks and old.hits <= hits: return
	var updated := scores.duplicate(true)
	updated[_id(choice)] = {"ticks":mini(ticks,old.get("ticks",ticks)),"hits":mini(hits,old.get("hits",hits))}
	saved = store.write({"version":1,"scores":updated},store.generation) == OK
	if saved:
		scores = updated
		improved = true
