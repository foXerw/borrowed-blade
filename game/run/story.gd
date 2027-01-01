extends RefCounted
## A checkpoint is the next unfulfilled action. Possessions are derived from
## that single cursor, so a reload cannot award the sword or tag a second time.
const Store = preload("res://run/save_store.gd")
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


func _init(prefix := PREFIX) -> void:
	store = Store.new(prefix, _valid)
	var data := store.read_snapshot()
	generation = store.generation
	problem = store.last_error
	recovered = store.recovered
	if not data.is_empty():
		step = data.step
		style = data.style
		slot = data.slot
		method = data.method


static func _valid(data: Dictionary) -> bool:
	if data.get("version") != 1 or data.size() != 5:
		return false
	for key in ["step","style","slot","method"]:
		if not data.get(key) is int:
			return false
	return data.step >= 0 and data.step <= Step.DONE and data.style in [0,1,2] and (
		data.step == Step.DONE or data.style == 0) and data.slot in [-1,0,1] and (
		(data.step < Step.TAG and data.slot == -1 and data.method == 0) or
		(data.step >= Step.TAG and data.method in [1,2]))


func _save() -> void:
	var data := {"version":1, "step":step, "style":style, "slot":slot, "method":method}
	problem = store.write(data,generation)
	if problem == OK:
		generation = store.generation
		recovered = store.recovered


func begin() -> void:
	step = Step.HOME
	style = 0
	slot = -1
	method = 0
	_save()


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
