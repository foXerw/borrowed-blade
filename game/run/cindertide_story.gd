extends RefCounted
## Chapter two. A shore becomes evidence only after its second fight and
## inspection. Visited shores alone must never unlock the fleet graveyard.
const Tower=preload("res://run/belltower.gd")
const Voyage=preload("res://run/voyage.gd")
const Journey=preload("res://run/journey.gd")
enum Step { CHART, LAND, FIGHT, REWARD, WORK, SECOND, INSPECT, DOCK,
	OVERLAY, WALL, WHEEL, TEMPLE, ADMIRAL, HOLD, STAIRS }
enum Evidence { LANDING_STAMP, EVACUATION_CHART, WATERLINE }
enum Cable { SHIP_WALL, RETURN_WHEEL }
const SHORES:=[Evidence.LANDING_STAMP,Evidence.EVACUATION_CHART,Evidence.WATERLINE]
var state: Dictionary


func embark(tower: Dictionary) -> bool:
	if not state.is_empty() or not Tower.valid(tower) or tower.mark!=Tower.Mark.SAILED or tower.well:
		return false
	# The voyage has its own six reward slots. Keep the original loadout on
	# the tower record for return trips. A carried move belongs to the hero.
	state={"step":Step.CHART,"isles":[],"stage":0,"seed":tower.seed,"tier":tower.tier,
		"style":tower.style,"hp":100,"slot":tower.slot,"items":[],"elite":false,
		"anchors":0,"ratchet":0,"side":false,"probed":0,"primed":false,
		"ruler":false,"briefed":false}
	return true


static func valid(s: Dictionary, tower: Dictionary) -> bool:
	if s.size()!=17 or tower.mark!=Tower.Mark.SAILED: return false
	for key in ["stage","step","tier","seed","style","hp","slot","anchors","ratchet","probed"]:
		if not s.get(key) is int: return false
	for key in ["elite","side","primed","ruler","briefed"]:
		if not s.get(key) is bool: return false
	for key in ["seed","style","tier"]:
		if s[key]!=tower[key]: return false
	if not s.get("isles") is Array or not s.get("items") is Array: return false
	if s.stage not in range(7) or s.step not in range(Step.STAIRS+1): return false
	if s.hp not in range(1,101) or s.slot not in [-1,0,1,2,3,4]: return false
	if s.items.size()>s.stage or s.isles.size()>3: return false
	for id in s.items:
		if not id is int or id not in range(12) or s.items.count(id)!=1: return false
	for id in s.isles:
		if not id is int or id not in SHORES or s.isles.count(id)!=1: return false
	var ashore: bool=s.step in [Step.LAND,Step.FIGHT,Step.REWARD,Step.WORK,Step.SECOND]
	if s.isles.size()!=int(s.stage/2.0)+int(ashore): return false
	if s.step in [Step.CHART,Step.LAND] and s.stage not in [0,2,4]: return false
	if s.step in [Step.WORK,Step.SECOND] and s.stage%2!=1: return false
	if s.step in [Step.INSPECT,Step.DOCK] and s.stage not in [2,4,6]: return false
	if s.step>=Step.OVERLAY and s.stage!=6: return false
	if s.elite and (s.step not in [Step.FIGHT,Step.REWARD] or s.stage%2!=1): return false
	if s.primed and s.step!=Step.LAND: return false
	if s.ruler and (s.step!=Step.WORK or s.isles.back()!=2): return false
	if s.probed not in range(4) or (s.step<Step.WALL and s.probed>0): return false
	if s.step>=Step.WHEEL and s.probed!=3: return false
	if s.ratchet not in range(3) or s.anchors not in [[0,1,3],[2,3],[0]][s.ratchet]: return false
	if s.step<Step.WALL and (s.ratchet!=0 or s.anchors!=0): return false
	if s.side and s.step not in [Step.WALL,Step.WHEEL,Step.TEMPLE,Step.STAIRS]: return false
	return true


func choices() -> Array[int]:
	if state.is_empty() or state.step!=Step.CHART: return []
	return Voyage.open_isles(state)


func land(isle: int) -> bool:
	if isle not in choices(): return false
	state.isles.append(isle)
	state.step=Step.LAND
	state.briefed=false
	return true


func evidence() -> Array:
	var count:=int(state.stage/2.0)
	if state.step==Step.INSPECT: count-=1
	return state.isles.slice(0,count)


func encounter(pair:=false) -> Dictionary:
	var n: int=state.stage
	var boss:=n==6
	var isle: int=3 if boss else state.isles.back()
	var elite: bool=n%2==1 and (state.elite if state.step==Step.FIGHT else pair)
	var hp:=roundi((Voyage.HEALTH[n]+(26 if elite else 0))*(1+0.135*state.tier))
	var first: int=(state.seed+isle+int(n/2.0))%2
	var spec: Dictionary
	if elite:
		spec=Voyage.pair(isle,first,hp)
	elif boss:
		spec={"style":5,"opening":3+first,"hp":hp}
	else:
		var enemy: int=Voyage.PAIRS[isle][n%2]
		spec={"style":enemy,"opening":enemy,"hp":hp}
	spec.merge({"story":true,"tide":true,"stage":n,"region":isle,"tier":state.tier,
		"elite":elite,"oath":state.style,"bell":0,"sigil":-1,"items":state.items.duplicate(),
		"damage":Journey.DAMAGE[n]+2*state.tier+(2 if elite else 0),
		"life":state.hp,"slot":state.slot})
	return spec


func engage(pair:=false) -> bool:
	if state.step not in [Step.LAND,Step.SECOND,Step.TEMPLE]: return false
	state.elite=state.step==Step.SECOND and pair
	state.primed=false
	state.briefed=false
	state.step=Step.ADMIRAL if state.step==Step.TEMPLE else Step.FIGHT
	return true


func won(hp: int,held: int) -> void:
	if state.step not in [Step.FIGHT,Step.ADMIRAL] or hp<1: return
	state.slot=held
	if state.step==Step.ADMIRAL:
		state.hp=hp
		state.step=Step.HOLD
	else:
		state.hp=mini(100,hp+(0 if state.elite else 10))
		state.step=Step.REWARD


func offers() -> Array:
	if state.step!=Step.REWARD: return []
	var data: Dictionary=state.merged({"room":"REWARD","bell":0})
	var result:=Voyage.offers(data,state.seed+7919*(1+state.stage))
	result.append(-1)
	return result


func choose(id: int) -> bool:
	if id not in offers(): return false
	if id==-1: state.hp=mini(100,state.hp+28)
	else: state.items.append(id)
	state.stage+=1
	state.elite=false
	state.briefed=false
	state.step=Step.WORK if state.stage%2 else Step.INSPECT
	return true


func work(isle: int) -> bool:
	if state.step!=Step.WORK or state.isles.back()!=isle: return false
	state.ruler=false
	state.step=Step.SECOND
	return true


func collect(isle: int) -> bool:
	if state.step!=Step.INSPECT or state.isles.back()!=isle: return false
	state.step=Step.DOCK
	state.briefed=false
	return true


func resupply(move:=false) -> bool:
	if state.step!=Step.DOCK or (move and state.slot>=0): return false
	if move: state.slot=Voyage.PAIRS[state.isles.back()][0]
	else: state.hp=mini(100,state.hp+32)
	state.step=Step.OVERLAY if evidence().size()==3 else Step.CHART
	state.briefed=false
	return true


func project_chart() -> bool:
	if state.step!=Step.OVERLAY or evidence().size()!=3: return false
	state.step=Step.WALL
	state.briefed=false
	return true


func probe(cable: Cable) -> void:
	if state.step==Step.WALL and not state.side: state.probed|=1<<cable


func pull(cable: Cable) -> bool:
	if state.side or state.step not in [Step.WALL,Step.WHEEL] or state.probed!=3: return false
	if state.step==Step.WALL and cable==Cable.SHIP_WALL:
		state.step=Step.WHEEL
		return true
	if state.step==Step.WHEEL and cable==Cable.RETURN_WHEEL:
		state.hp=maxi(state.hp,60)
		state.step=Step.TEMPLE
		state.briefed=false
		return true
	state.step=Step.WALL
	return false


func winch() -> bool:
	return state.ratchet==2


func anchor(id: int, tighten: bool) -> bool:
	if state.step not in [Step.WALL,Step.WHEEL,Step.TEMPLE,Step.STAIRS] or winch() or id not in [0,1]:
		return false
	var lead: int=state.ratchet
	var bit:=1<<id
	if tighten:
		if state.anchors & bit or (not state.anchors and id!=lead): return false
		state.anchors|=bit
		return true
	if state.anchors!=3 or id!=lead:
		state.anchors=0 if lead==0 else 2
		return false
	state.ratchet+=1
	state.anchors=0 if winch() else 2
	return true


func release(third_lamp_out: bool) -> bool:
	if state.step!=Step.HOLD or not third_lamp_out: return false
	state.step=Step.STAIRS
	state.briefed=false
	return true
