extends RefCounted
## K01. Stable checkpoints only. The three new bundles and the twelve
## occupied seats remain independent, even if power fails during a pull.
enum Action { KNOCK, ANSWER, READ_FIRST, READ_SECOND, GUARD, READ_LAST, UNPLUG, INSCRIBE, EXIT }
const TABLES:=3
const SEATS_PER_TABLE:=4
var step:=Action.KNOCK
var loose:=0
signal answered(seat: int)
signal disconnected(table: int)


func old_pins() -> int:
	return TABLES*SEATS_PER_TABLE


func lit_tables() -> int:
	if step<=Action.READ_FIRST: return 0
	if step==Action.READ_SECOND: return 1
	if step<=Action.READ_LAST: return 2
	return TABLES


func knock() -> bool:
	if step!=Action.KNOCK: return false
	step=Action.ANSWER
	return true


func reply() -> bool:
	if step!=Action.ANSWER: return false
	step=Action.READ_FIRST
	answered.emit(0)
	return true


func read_bundle(table: int) -> bool:
	if table<0 or table>=TABLES: return false
	if step!=[Action.READ_FIRST,Action.READ_SECOND,Action.READ_LAST][table]: return false
	step=[Action.READ_SECOND,Action.GUARD,Action.UNPLUG][table]
	return true


func finish_guard(won: bool) -> bool:
	if step!=Action.GUARD or not won: return false
	step=Action.READ_LAST
	return true


func pull(table: int) -> bool:
	if step!=Action.UNPLUG or table<0 or table>=TABLES or loose & (1<<table): return false
	loose|=1<<table
	if loose==(1<<TABLES)-1: step=Action.INSCRIBE
	disconnected.emit(table)
	return true


func inscribe() -> bool:
	if step!=Action.INSCRIBE: return false
	step=Action.EXIT
	return true


func snapshot() -> Dictionary:
	return {"step":step,"loose":loose}


func restore(data: Dictionary) -> bool:
	if data.size()!=2 or not data.get("step") is int or not data.get("loose") is int: return false
	if data.step not in range(Action.EXIT+1) or data.loose not in range(1<<TABLES): return false
	if data.step<Action.UNPLUG and data.loose!=0: return false
	if (data.step>Action.UNPLUG)!=(data.loose==(1<<TABLES)-1): return false
	step=data.step as Action
	loose=data.loose
	return true
