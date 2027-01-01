extends RefCounted
## Only stable outcomes enter the journal. A dropped chain, the seventeen
## beats and a swinging press are reconstructed from completed steps.
const River=preload("res://run/river.gd")
const Echo=preload("res://combat/echo_move.gd")
enum Step { LESSON, DOLL, COPY, PIN, ARCH,
	RULER, PAPERS, SMITH, HAMMER, BAND, SHAFT,
	CRADLE, LADDER, LOWER, REPEAT, DEEP, MAUL, WEIGHTS, CAGE,
	PAWL, MAIL, BENCH, PUSH, DOOR, SHADOW, HAND, BOWLS, NAIL, ASCEND, END }
enum Weight { RUST, FREE, HELD, HUNG }
const FIGHTS:=[Step.COPY,Step.HAMMER,Step.REPEAT,Step.MAUL,Step.SHADOW]
const ENTRY:=[Step.DOLL,Step.SMITH,Step.LOWER,Step.DEEP,Step.DOOR]
const ENEMIES:=[9,10,9,10,11]
# Two dedicated lamps between battles. Each pair appears once, so a skipped
# charm or a reload cannot change the pool for a later checkpoint.
const GIFTS:=[Step.PIN,Step.BAND,Step.LADDER,Step.DEEP,Step.WEIGHTS,Step.MAIL]
const PAIRS:=[[1,4],[0,8],[3,9],[2,5],[6,7],[10,11]]
const LAMPS:={Step.LADDER:422,Step.MAIL:346}
var state: Dictionary


func start(river: Dictionary) -> bool:
	if not state.is_empty() or river.step!=River.Step.END or river.side: return false
	state={"step":Step.LESSON,"style":river.style,"tier":river.tier,"hp":100,"slot":river.slot,
		"seen":0,"weights":[0,0],"read":false,"echo":-1,"used":false,"picks":[],"prepared":false}
	return true


static func valid(s: Dictionary,river: Dictionary) -> bool:
	if river.step!=River.Step.END or s.size()!=12: return false
	for key in ["step","style","tier","hp","slot","seen","echo"]:
		if not s.get(key) is int: return false
	if not s.get("read") is bool or not s.get("used") is bool: return false
	if s.style not in range(3) or s.tier not in range(5) or s.step not in range(Step.END+1): return false
	if not s.get("prepared") is bool or (not s.prepared and (s.step!=Step.LESSON or s.seen!=0)): return false
	if not s.get("picks") is Array or s.picks.size()>GIFTS.size(): return false
	for i in GIFTS.size():
		if i<s.picks.size():
			var id: Variant=s.picks[i]
			if not id is int or (id!=-1 and id not in PAIRS[i]) or s.step<GIFTS[i]: return false
		elif s.step>GIFTS[i]: return false
	if s.hp not in range(1,101) or s.slot not in range(-1,8) or s.echo not in range(-1,8): return false
	if s.step<=Step.COPY and (s.slot!=river.slot or s.hp!=100 or s.echo!=-1): return false
	if s.step<=Step.HAMMER and (s.slot==7 or s.echo==7): return false
	if s.seen not in range(4) or (s.seen==3)!=(s.step>Step.LESSON): return false
	if not s.get("weights") is Array or s.weights.size()!=2: return false
	for v in s.weights:
		if not v is int or v not in range(4): return false
	if s.step<Step.WEIGHTS and (s.weights!=[0,0] or s.used): return false
	if s.used and (s.weights==[0,0] or (s.step<=Step.SHADOW and s.slot!=-1)): return false
	if s.step==Step.WEIGHTS and s.picks.size()<5 and s.weights!=[0,0]: return false
	if Step.DOOR<=s.step and s.step<=Step.SHADOW and s.hp!=100: return false
	if (s.weights==[3,3])!=(s.step>Step.WEIGHTS): return false
	if s.read and s.step<Step.PUSH: return false
	return true


func chamber() -> int:
	var step: int=state.step
	if step<=Step.ARCH: return 0
	if step<=Step.SHAFT: return 1
	if step<=Step.LADDER: return 2
	if step<=Step.CAGE: return 3
	if step<=Step.DOOR: return 4
	if step<=Step.HAND: return 5
	if step==Step.BOWLS: return 6
	return 7


func observe(id: int) -> bool:
	if state.step!=Step.LESSON or id not in [0,1] or state.seen & (1<<id): return false
	state.seen|=1<<id
	if state.seen==3: state.step=Step.DOLL
	return true


func adjust(side: int,action: String) -> bool:
	if state.step!=Step.WEIGHTS or side not in [0,1]: return false
	var weight: int=state.weights[side]
	match action:
		"FD_STRIKE":
			if weight!=Weight.RUST or state.slot!=Echo.Kind.HAMMER: return false
			state.slot=-1
			state.used=true
		"FD_WHEEL":
			if weight!=Weight.RUST: return false
		"FD_HOLD":
			if weight!=Weight.FREE: return false
		"FD_HANG":
			if weight!=Weight.HELD: return false
		_: return false
	state.weights[side]+=1
	if state.weights==[3,3]: state.step=Step.CAGE
	return true


func offering() -> bool:
	var n: int=state.picks.size()
	return n<GIFTS.size() and state.step==GIFTS[n]


func pick(index: int) -> bool:
	if not offering() or index not in range(3): return false
	if index==2:
		state.hp=mini(100,state.hp+28)
		state.picks.append(-1)
	else: state.picks.append(PAIRS[state.picks.size()][index])
	return true


func items() -> Array:
	var equipped: Array=[]
	for id in state.picks:
		if id!=-1: equipped.append(id)
	return equipped


func encounter() -> Dictionary:
	var n:=FIGHTS.find(state.step)
	return {"story":true,"stage":n,"count":5,"region":0,"tier":state.tier,"elite":false,
		"style":ENEMIES[n],"opening":state.echo,"oath":state.style,"sigil":-1,
		"items":items(),"hp":roundi([98,119,133,152,182][n]*(1+0.135*state.tier)),
		"damage":13+n*2+state.tier*2,"life":state.hp,"slot":state.slot}


func won(hp: int,held: int,echo: int) -> void:
	if state.step not in FIGHTS or hp<1: return
	state.hp=mini(100,hp+24)
	state.slot=held
	state.echo=echo
	state.step+=1


func has_orders() -> bool:
	return state.step>=Step.SHAFT


func has_nail() -> bool:
	return state.step>=Step.ASCEND
