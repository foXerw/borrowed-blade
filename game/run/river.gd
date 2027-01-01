extends RefCounted
## River checkpoints live alongside the two older chapters. A carried plate
## is distinct from a checked household. Only the owner at camp can count it.
const Sea=preload("res://run/cindertide_story.gd")
const Cart=preload("res://run/reed_cart.gd")
enum Step { BANK, POLE, HATCH, RAFT, CART, FORK, HULL, NET, BOARDS, EXIT,
	TENT, ALLEY, GUARD, LAMP, RETURN, MEAL, GATE, NINE, OPEN, END }
enum Test { GLOVE, SPACE, DRY, WET, PASS, DONE }
const FIGHTS:=[Step.POLE,Step.NET,Step.GUARD,Step.NINE]
const BRANCH:=[Step.FORK,Step.GATE,Step.END]
var state: Dictionary


func start(sea: Dictionary) -> bool:
	if not state.is_empty() or sea.step!=Sea.Step.STAIRS or not sea.briefed or sea.side: return false
	state={"step":Step.BANK,"style":sea.style,"tier":sea.tier,"slot":sea.slot,
		"hp":100,"stop":0,"knots":0,"side":false,"boards":0,"duck":false,"homes":0,"bowls":0}
	return true


static func valid(s: Dictionary,sea: Dictionary) -> bool:
	if sea.step!=Sea.Step.STAIRS or not sea.briefed or s.size()!=12: return false
	for k in ["side","duck"]:
		if not s.get(k) is bool: return false
	for k in ["step","style","tier","slot","hp","stop","knots","boards","homes","bowls"]:
		if not s.get(k) is int: return false
	if s.step not in range(Step.END+1) or s.style!=sea.style or s.tier!=sea.tier: return false
	if s.slot not in range(-1,7) or s.hp not in range(1,101): return false
	if s.step<=Step.POLE and s.slot!=sea.slot: return false
	if s.step<=Step.NET and s.slot==6: return false
	if s.stop not in range(Cart.Stop.PARKED+1) or s.knots not in range(Test.DONE+1): return false
	if s.step<Step.CART and s.stop!=0: return false
	if (s.step>Step.CART)!=(s.stop==Cart.Stop.PARKED): return false
	if s.step<Step.FORK and s.knots!=0: return false
	if s.side and (s.step not in BRANCH or sea.side): return false
	if s.boards not in range(4) or s.homes not in range(4) or s.bowls not in range(3): return false
	if s.step<Step.BOARDS and s.boards!=0: return false
	if s.duck and s.boards<2: return false
	if (s.step>Step.BOARDS)!=(s.boards==3): return false
	if s.step<Step.TENT and s.homes!=0: return false
	if (s.step>=Step.MEAL)!=(s.homes==3): return false
	if s.step in [Step.ALLEY,Step.GUARD] and s.homes!=0: return false
	if s.step<Step.MEAL and s.bowls!=0: return false
	return (s.step>Step.MEAL)==(s.bowls==2)


func encounter(items: Array) -> Dictionary:
	var n:=FIGHTS.find(state.step)
	var hp: int=[84,104,115,208][n]
	return {"story":true,"stage":n,"count":4,"region":0,"tier":state.tier,"elite":false,
		"style":[6,7,0,8][n],"opening":0,"oath":state.style,"sigil":-1,"items":items.duplicate(),
		"hp":roundi(hp*(1+0.135*state.tier)),"damage":13+n*2+state.tier*2,
		"life":state.hp,"slot":state.slot}


func won(hp: int,slot: int) -> void:
	if state.step not in FIGHTS or hp<=0: return
	state.slot=slot
	state.hp=mini(100,hp+18)
	state.step+=1


func test_rope(action: String) -> bool:
	if not state.side or state.knots==Test.DONE: return false
	var wanted: String=["RV_SOAK","RV_PALM","RV_DRY","RV_SOAK","RV_SWAP"][state.knots]
	if action!=wanted: return false
	state.knots+=1
	return true


func check_plate() -> bool:
	if state.step!=Step.RETURN: return false
	state.homes+=1
	state.step=Step.MEAL if state.homes==3 else Step.TENT
	return true
