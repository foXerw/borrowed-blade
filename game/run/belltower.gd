extends RefCounted
## Chapter one has its own route. The two seven-fight score runs never read it.
enum Mark { MEALS, GATE, TREE, BASKET, PATH_A,
	HANDS, HAMMER, PLATE, WHEEL, LEDGER, PATH_B,
	BEAM, FROST, COPPER, SPLICE, PATH_C, FORK,
	AHEAD, DOUBLE_BACK, SECOND, THIRD, RELEASE,
	KING, THREADS, CALL, MAP, SHIP, SAILED }
const FIGHTS := [Mark.GATE,Mark.TREE,Mark.HAMMER,Mark.PLATE,Mark.FROST,Mark.COPPER,Mark.KING]
const TRAILS := [Mark.PATH_A,Mark.PATH_B,Mark.PATH_C]
const SIDES := [Mark.FORK,Mark.SHIP,Mark.SAILED]
const ACTORS := [0,1,0,0,1,0,2]
const FIRST := [0,1,1,0,1,0,0]
const LIFE := [58,68,82,94,110,126,280]
const HITS := [10,11,12,13,14,15,17]
const CHARMS = preload("res://run/relics.gd")
var state: Dictionary


func _init(data: Dictionary = {}) -> void:
	state = data


func start(style: int, slot: int, tier: int, code: int) -> void:
	state = {"mark":Mark.MEALS,"phase":"walk","hp":100,"slot":slot,"style":style,
		"tier":tier,"items":[],"seed":code,"hard":false,"bell":0,"well":false,
		"stars":0,"pacts":0}


static func valid(s: Dictionary) -> bool:
	if s.size()!=13: return false
	for key in ["mark","hp","slot","style","tier","seed","bell","stars","pacts"]:
		if not s.get(key) is int: return false
	if not s.get("hard") is bool or not s.get("well") is bool or not s.get("items") is Array:
		return false
	if not s.get("phase") is String or s.phase not in ["walk","fight","reward"]:
		return false
	if s.mark<0 or s.mark>Mark.SAILED or s.hp<1 or s.hp>100 or s.slot not in [-1,0,1,2]:
		return false
	if s.tier not in range(5) or s.style not in range(3) or s.bell not in range(5) or s.seed<0 or s.seed>=1000000:
		return false
	if (s.well and (s.mark not in SIDES or s.bell==4)) or (s.bell>0 and s.mark<Mark.FORK):
		return false
	var fight := FIGHTS.find(s.mark)
	if (s.phase!="walk" and fight<0) or (s.phase=="walk" and s.hard): return false
	if fight==6 and (s.hard or s.phase=="reward"): return false
	var clears := 0
	for goal in FIGHTS:
		if goal<s.mark and goal!=Mark.KING: clears+=1
	if s.items.size()>clears: return false
	var seen := {}
	for id in s.items:
		if not id is int or id<0 or id>=CHARMS.COUNT or seen.has(id): return false
		seen[id]=true
	var paths := 0
	for goal in TRAILS:
		if goal<s.mark: paths+=1
	return s.stars>=0 and s.stars<=paths*3 and s.pacts>=0 and s.pacts<=paths


func zone() -> int:
	if state.well: return 5
	return main_zone()


func main_zone() -> int:
	if state.mark<=Mark.PATH_A: return 0
	if state.mark<=Mark.PATH_B: return 1
	if state.mark<=Mark.FORK: return 2
	if state.mark<=Mark.RELEASE: return 3
	if state.mark<=Mark.MAP: return 4
	return 6


func forward() -> void:
	assert(state.phase=="walk" and state.mark<Mark.SAILED and not state.well)
	state.mark+=1
	if state.mark==Mark.KING: state.hp=maxi(state.hp,60)


func encounter(hard: bool) -> Dictionary:
	var index := FIGHTS.find(state.mark)
	assert(index>=0)
	hard = hard and index!=6
	return {"story":true,"stage":index,"region":int(index/2.0),"tier":state.tier,
		"style":ACTORS[index],"oath":state.style,"opening":FIRST[index],
		"elite":hard,"hp":roundi(LIFE[index]*(1+0.13*state.tier))+(24 if hard else 0),
		"damage":HITS[index]+2*state.tier+(2 if hard else 0),"life":state.hp,
		"sigil":-1,"slot":state.slot,"items":state.items.duplicate()}


func engage(hard: bool) -> void:
	assert(state.mark in FIGHTS and state.phase=="walk")
	state.phase="fight"
	state.hard=hard and state.mark!=Mark.KING


func win(hp: int,slot: int) -> void:
	if state.phase!="fight": return
	state.hp=mini(100,hp+(0 if state.hard or state.mark==Mark.KING else 10))
	state.slot=slot
	if state.mark==Mark.KING:
		state.phase="walk"
		forward()
	else:
		state.phase="reward"


func offers() -> Array:
	if state.phase!="reward": return []
	var rng := RandomNumberGenerator.new()
	rng.seed=state.seed + 7919*state.mark
	var bag := range(CHARMS.COUNT)
	for id in state.items: bag.erase(id)
	var result := []
	for i in (3 if state.hard else 2):
		result.append(bag.pop_at(rng.randi_range(0,bag.size()-1)))
	result.append(-1)
	return result


func choose(id: int) -> void:
	if id not in offers(): return
	if id<0: state.hp=mini(100,state.hp+28)
	else: state.items.append(id)
	state.hard=false
	state.phase="walk"
	forward()


func pattern() -> int:
	return 5 if state.well else [3,6,5][TRAILS.find(state.mark)]


func trail_result(stars: int,match_lamps: bool) -> void:
	if state.well:
		if state.bell==0 and match_lamps: state.bell=1
		return
	if state.mark not in TRAILS: return
	state.stars+=stars
	state.hp=mini(100,state.hp+8+stars*6)
	if match_lamps:
		state.pacts+=1
		if state.slot<0: state.slot=TRAILS.find(state.mark)%2
	forward()


func return_to_well() -> bool:
	if state.mark not in SIDES or state.bell==4: return false
	state.well=true
	return true


func signal_bell() -> void:
	if not state.well or state.bell not in [1,2,3]: return
	state.bell+=1
	if state.bell==4: state.well=false
