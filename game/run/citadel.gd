extends RefCounted
## A completed duel and the morning being played are independent cursors.
## Replays never replace the handoff inventory, even when the cast changes.
const Kitchen=preload("res://run/city_kitchen.gd")
const Forge=preload("res://run/foundry.gd")
const Voyage=preload("res://run/voyage.gd")
const A=Kitchen.Action
enum Step { SETUP, TABLES, SMITH, GALLERY, LOWER, FROST, SIGNALS, UPPER, RELAY,
	STAFF, FALL, GATE, CROWN, SPOONS, CHOOSE, REPLAY }
const FIGHTS:=[Step.SMITH,Step.FROST,Step.RELAY,Step.CROWN,Step.REPLAY]
const GIFTS:=[Step.TABLES,Step.GALLERY,Step.GATE]
const OFFERS:=[[[1,4],[0,8]],[[3,5],[2,9]],[[6,10],[7,11]]]
const END_KEYS:=["KC_STAY","KC_RIVER","KC_SHIFT"]
const END_NAMES:=["KC_HOME","KC_ROAD","KC_DAWN"]
const EPISODES:=[
	["SIGN","LEFT","HELP","HEDOR","SATTIN","DEEDS","OPEN"],
	["PULL","TOWN","SHOP","SQUARE","DUCK","HEDOR","SATTIN","DEEDS","ROW","PLANK","CHILD"],
	["CUT","RING","TAKE","LOOSE","STONE","NEXT","HEDOR","SATTIN","DEEDS","WAKE","DOOR"]]
var state: Dictionary
var kitchen:=Kitchen.new()


func start(f: Dictionary) -> bool:
	if not state.is_empty() or f.step!=Forge.Step.END: return false
	state={"step":Step.SETUP,"style":f.style,"tier":f.tier,"slot":f.slot,"hp":100,
		"table":kitchen.snapshot(),"picks":[],"tried":0,"messages":0,"post":1,
		"ending":-1,"beat":0,"seen":0,"entry":{},"return_x":-1}
	return true


func load_state(data: Dictionary) -> void:
	state=data
	kitchen.restore(state.table)


static func gear(tower: Dictionary,sea: Dictionary,river: Dictionary) -> int:
	return int(tower.bell==4)+2*int(sea.ratchet==2)+4*int(river.knots==Forge.River.Test.DONE)


static func valid(s: Dictionary,f: Dictionary,ready: int) -> bool:
	if f.step!=Forge.Step.END or s.size()!=15: return false
	if not s.get("return_x") is int or (s.return_x!=-1 and s.return_x not in range(14,667)): return false
	for k in ["step","style","tier","slot","hp","tried","messages","post","ending","beat","seen"]:
		if not s.get(k) is int: return false
	if s.return_x!=-1 and (s.step not in [Step.GALLERY,Step.CHOOSE] or s.ending!=-1): return false
	if s.step not in range(Step.size()) or s.style not in range(3) or s.tier not in range(5): return false
	if s.hp not in range(1,101) or s.slot not in range(-1,8) or s.post not in range(3): return false
	var k:=Kitchen.new()
	if not s.get("table") is Dictionary or not k.restore(s.table): return false
	if k.step<=A.GUARD and (s.slot!=f.slot or s.hp!=100): return false
	if s.step==Step.SETUP and k.step!=A.KNOCK: return false
	if s.step==Step.SMITH and k.step!=A.GUARD: return false
	if s.step>=Step.GALLERY and k.step!=A.EXIT: return false
	if not s.get("picks") is Array or s.picks.size()>3: return false
	for i in GIFTS.size():
		if i<s.picks.size():
			if not s.picks[i] is int or s.picks[i] not in [-1,0,1] or s.step<GIFTS[i]: return false
		elif s.step>GIFTS[i] or (i==0 and k.step!=A.KNOCK) or (i==1 and s.tried): return false
	if s.tried not in range(8) or (s.tried&4 and ready!=7): return false
	if s.step<Step.GALLERY and s.tried: return false
	if s.step>Step.GALLERY and s.tried&3!=3: return false
	if s.messages not in range(5) or (s.step<Step.SIGNALS and s.messages): return false
	if s.step==Step.SIGNALS and s.messages==4: return false
	if s.step>Step.SIGNALS and s.messages!=4: return false
	if not s.get("entry") is Dictionary: return false
	if s.step>=Step.CROWN:
		if s.entry.size()!=1 or not s.entry.get("slot") is int or s.entry.slot not in range(-1,8): return false
		if s.step==Step.CROWN and (s.slot!=s.entry.slot or s.hp!=100): return false
	elif not s.entry.is_empty(): return false
	if s.seen not in range(8) or (s.seen&4 and ready!=7): return false
	if s.step<Step.CHOOSE and s.seen: return false
	if s.step==Step.REPLAY and not s.seen: return false
	if s.ending==-1: return s.beat==0
	return s.step==Step.CHOOSE and available(s.ending,ready) and s.beat in range(EPISODES[s.ending].size())


func offering() -> bool:
	var n: int=state.picks.size()
	return n<3 and state.step==GIFTS[n]


func pick(index: int) -> bool:
	if not offering() or index not in range(3): return false
	state.picks.append(index if index<2 else -1)
	if index==2: state.hp=mini(100,state.hp+28)
	return true


func items() -> Array:
	var ids: Array=[]
	for i in state.picks.size():
		if state.picks[i]>=0: ids.append_array(OFFERS[i][state.picks[i]])
	return ids


static func available(id: int,ready: int) -> bool:
	return id in [0,1] or (id==2 and ready==7)


func simulate(id: int,ready: int) -> bool:
	if state.step!=Step.GALLERY or offering() or not available(id,ready): return false
	state.tried|=1<<id
	state.post=id
	state.return_x=-1
	return true


func begin_ending(id: int,ready: int) -> bool:
	if state.step!=Step.CHOOSE or state.ending!=-1 or not available(id,ready): return false
	state.post=id
	state.ending=id
	state.return_x=-1
	state.beat=0
	return true


func moment() -> String:
	if state.ending<0: return ""
	return EPISODES[state.ending][state.beat]


func finish_ending() -> bool:
	if state.ending<0: return false
	state.seen|=1<<state.ending
	state.ending=-1
	state.beat=0
	return true


func engage() -> bool:
	if offering() or state.ending>=0: return false
	match state.step:
		Step.TABLES:
			if kitchen.step!=A.GUARD: return false
			state.step=Step.SMITH
		Step.LOWER: state.step=Step.FROST
		Step.UPPER: state.step=Step.RELAY
		Step.GATE:
			state.entry={"slot":state.slot}
			state.hp=100
			state.step=Step.CROWN
		Step.CHOOSE:
			if not state.seen: return false
			state.return_x=-1
			state.step=Step.REPLAY
		_: return false
	return true


func encounter() -> Dictionary:
	var n:=mini(3,FIGHTS.find(state.step))
	var hp:=roundi([122,128,204,336][n]*(1+0.135*state.tier))
	var style: int=[10,1,3,12][n]
	var spec: Dictionary=Voyage.pair(0,0,hp) if n==2 else {"style":style,"opening":1 if n==1 else -1,"hp":hp}
	spec.merge({"story":true,"stage":n,"count":4,"region":[0,1,2,0][n],"tier":state.tier,
		"elite":false,"oath":state.style,"sigil":-1,"items":items(),"damage":12+n*2+state.tier*2,
		"life":100 if n==3 else state.hp,"slot":state.entry.slot if n==3 else state.slot})
	return spec


func victory(hp: int,slot: int) -> bool:
	if hp<1 or state.step not in FIGHTS: return false
	if state.step==Step.REPLAY:
		state.step=Step.CHOOSE
		return true
	state.slot=slot
	state.hp=mini(100,hp+28)
	if state.step==Step.SMITH:
		kitchen.finish_guard(true)
		state.table=kitchen.snapshot()
		state.step=Step.TABLES
	else: state.step+=1
	return true
