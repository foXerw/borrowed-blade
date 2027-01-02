extends RefCounted
## Pip's pages are projections of completed checkpoints, never a second
## set of completion flags. Old saves and ferry detours open the same book.
const Journal = preload("res://run/story.gd")
const S = Journal.Step
const C = Journal.Sea.Step
const R = Journal.River.Step
const F = Journal.Foundry.Step
const K = Journal.Citadel.Step
const PLACES := [
	"LL_HOUSE","LL_BELL","LL_GATE",
	"ARENA_0","ARENA_1","ARENA_2","BT_BRIDGE","ARENA_3",
	"CT_HARBOR","CT_WIND","CT_DAM","CT_GRAVE","ISLE3",
	"RV_Z0","RV_Z1","RV_Z3","RV_Z5","RV_Z6",
	"FD_Z0","FD_Z1","FD_Z3","FD_Z4","FD_Z5",
	"BK_KITCHEN","KC_MODELS","BK_STEPS","KC_BOSS","BK_LAST",
	"BT_BELL","CT_SIDE","RV_Z2","KC_HOME","KC_ROAD","KC_DAWN"]
const LETTERS := "PBTRFKSE"
const STARTS := [0,3,8,13,18,23,28,31]
var location := 0
var place := ""
var code := ""
var pages: Array[int] = []
var main := 0
var sides := 0
var endings := 0


static func group(id: int) -> int:
	return STARTS.bsearch(id,false)-1


static func label(id: int) -> String:
	var chapter := group(id)
	return LETTERS[chapter]+"%02d" % (id-STARTS[chapter]+1)


static func landscape(id: int) -> int:
	if id>=31: return 6+id-31
	if id>=28: return id-27
	return group(id)


func _locate(id: int) -> void:
	location = id
	code = label(id)
	place = PLACES[id]


func _init(j: Journal) -> void:
	if j.problem!=OK or not j.generation: return
	_locate(j.segment()-1)
	var done := 3 if j.step==S.DONE else location
	var tower := j.chapter.state
	var sea := j.sea.state
	var river := j.river.state
	var forge := j.foundry.state
	var city := j.city.state
	var islands: Array = []
	if tower:
		var zone := j.chapter.main_zone()
		_locate(3+mini(zone,4))
		done = 3+mini(zone,5)
	if sea:
		islands = j.sea.evidence()
		done = 8
		if sea.step in [C.CHART,C.OVERLAY]:
			_locate(8)
			place = "CT_CHART"
			code = "SEA"
		elif sea.step in [C.WALL,C.WHEEL,C.TEMPLE]:
			_locate(11)
		elif sea.step in [C.ADMIRAL,C.HOLD,C.STAIRS]:
			_locate(12)
			done = 13 if sea.step==C.STAIRS else 12
		else:
			_locate(8+sea.isles.back())
	if river:
		var n: int = river.step
		var zone := 0 if n<=R.RAFT else 1 if n<=R.FORK else 2 if n<=R.EXIT else 3 if n<=R.GATE else 4
		_locate(13+zone)
		done = 18 if n==R.END else location
	if forge:
		var zone: int = [0,1,2,2,3,4,4,4][j.foundry.chamber()]
		_locate(18+zone)
		done = 23 if forge.step==F.END else location
	if city:
		var n: int = city.step
		var zone := 0 if n<=K.SMITH else 1 if n==K.GALLERY else 2 if n<=K.FALL else 3 if n<=K.SPOONS else 4
		_locate(23+zone)
		done = 28 if city.seen else location
		if n==K.REPLAY: _locate(26)
		elif city.ending>=0:
			_locate(31+city.ending)
			if not city.seen & (1<<city.ending): place = "BK_DAWN"
	# The first three shores can be visited in any order. A reward alone
	# does not earn a page until the corresponding evidence is collected.
	for id in mini(8,done): pages.append(id)
	for shore in islands: pages.append(8+shore)
	for id in range(11,done): pages.append(id)
	main = pages.size()
	if tower and tower.bell==4: pages.append(28)
	if sea and sea.ratchet==2: pages.append(29)
	if river and river.knots==Journal.River.Test.DONE: pages.append(30)
	sides = pages.size()-main
	if city:
		for i in 3:
			if city.seen & (1<<i):
				pages.append(31+i)
				endings += 1
	if tower and tower.well: _locate(28)
	elif sea and sea.side: _locate(29)
	elif river and river.side: _locate(30)
