extends RefCounted
## A checkpoint is the next unfulfilled action. Possessions are derived from
## that single cursor, so a reload cannot award the sword or tag a second time.
const Store = preload("res://run/save_store.gd")
const Tower = preload("res://run/belltower.gd")
const Sea = preload("res://run/cindertide_story.gd")
const River = preload("res://run/river.gd")
const Foundry = preload("res://run/foundry.gd")
const Citadel = preload("res://run/citadel.gd")
signal visit_side
var city := Citadel.new()
var foundry := Foundry.new()
var river := River.new()
var chapter := Tower.new()
var sea := Sea.new()
enum Step { HOME, LAMP, STREET, BRIDGE, TABLE, HAND, TRACE, SLIP, SWORD,
	ARMED, BATTLE, TAG, LATCH, LETTER, LEAVE, DONE }
const PREFIX := "user://story"
var store: Store
var step := Step.HOME
var style := 0
var slot := -1
var method := 0
var generation := 0
var problem: Error = OK
var recovered := false
var _baseline: Dictionary


func _init(prefix := PREFIX) -> void:
	store = Store.new(prefix, _valid)
	var data := store.read_snapshot()
	_baseline = data.duplicate(true)
	generation = store.generation
	problem = store.last_error
	recovered = store.recovered
	if not data.is_empty():
		step = data.step
		style = data.style
		slot = data.slot
		method = data.method
		if data.version>=2: chapter=Tower.new(data.tower)
		if data.version>=3: sea.state=data.sea
		if data.version>=4: river.state=data.river
		if data.version>=5: foundry.state=data.foundry
		if data.version==6: city.load_state(data.city)


static func _valid(data: Dictionary) -> bool:
	if not data.get("version") is int or data.version not in [1,2,3,4,5,6] or data.size()!=4+data.version:
		return false
	if data.version>=2 and (data.get("step")!=Step.DONE or not data.get("tower") is Dictionary or not Tower.valid(data.tower)):
		return false
	if data.version>=3 and (not data.get("sea") is Dictionary or not Sea.valid(data.sea,data.tower)):
		return false
	if data.version>=4 and (not data.get("river") is Dictionary or not River.valid(data.river,data.sea)):
		return false
	if data.version>=5 and (not data.get("foundry") is Dictionary or not Foundry.valid(data.foundry,data.river)):
		return false
	if data.version==6:
		var mask:=Citadel.gear(data.tower,data.sea,data.river)
		if not data.get("city") is Dictionary or not Citadel.valid(data.city,data.foundry,mask): return false
		var away:=int(data.tower.well)+int(data.sea.side)+int(data.river.side)
		if away>1 or (away and (data.city.ending>=0 or data.city.step not in [Citadel.Step.GALLERY,Citadel.Step.CHOOSE])): return false
	for key in ["step","style","slot","method"]:
		if not data.get(key) is int:
			return false
	return data.step >= 0 and data.step <= Step.DONE and data.style in [0,1,2] and (
		data.step == Step.DONE or data.style == 0) and data.slot in [-1,0,1] and (
		(data.step < Step.TAG and data.slot == -1 and data.method == 0) or
		(data.step >= Step.TAG and data.method in [1,2]))


func snapshot() -> Dictionary:
	var data := {"version":1, "step":step, "style":style, "slot":slot, "method":method}
	if not chapter.state.is_empty():
		data.version=2
		data.tower=chapter.state
	if not sea.state.is_empty():
		data.version=3
		data.sea=sea.state
	if not river.state.is_empty():
		data.version=4
		data.river=river.state
	if not foundry.state.is_empty():
		data.version=5
		data.foundry=foundry.state
	if not city.state.is_empty():
		data.version=6
		data.city=city.state
	return data


func _save() -> void:
	var data := snapshot()
	problem = store.write(data,generation,_baseline)
	if problem == OK:
		_baseline = data.duplicate(true)
		generation = store.generation
		recovered = store.recovered


func begin() -> void:
	city=Citadel.new()
	chapter=Tower.new()
	sea=Sea.new()
	river=River.new()
	foundry=Foundry.new()
	step = Step.HOME
	style = 0
	slot = -1
	method = 0
	_save()


func start_tower(technique: int, tier: int) -> void:
	if step!=Step.DONE or not chapter.state.is_empty(): return
	chapter.start(technique,slot,tier,randi_range(0,999999))
	_save()


func checkpoint() -> void:
	if step==Step.DONE and not chapter.state.is_empty(): _save()


func advance() -> void:
	if step in [Step.DONE,Step.BATTLE,Step.LEAVE]:
		return
	step = (step + 1) as Step
	_save()


func victory(held: int, cast: bool) -> void:
	if step != Step.BATTLE:
		return
	slot = held
	method = 2 if cast else 1
	step = Step.TAG
	_save()


func leave(choice: int) -> void:
	if step != Step.LEAVE or choice not in [0,1,2]:
		return
	style = choice
	step = Step.DONE
	_save()


func segment() -> int:
	return 1 if step < Step.TABLE else 2 if step < Step.SWORD else 3


func has_slip() -> bool:
	return step >= Step.SWORD


func has_sword() -> bool:
	return step >= Step.ARMED


func has_tag() -> bool:
	return step >= Step.LATCH
