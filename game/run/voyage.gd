extends RefCounted
## Cindertide shares the combat room lifecycle, never the original progress file.
const Weave = preload("res://run/weave.gd")
const MOVES := ["RUSH","QUAKE","PILLAR","SKIM","CRASH"]
const HEALTH := [94,112,138,152,176,194,402]
const CHART := "CHART"
const DOCK := "DOCK"
const PAIRS := [[3,4], [3,1], [4,0]]


static func launch(r: Dictionary) -> void:
	r.merge({"isles":[],"rolls":2,"redrawn":false,"surges":0,"relays":true})
	r.room = CHART


static func valid(r: Dictionary) -> bool:
	if not r.get("relays",false) is bool:
		return false
	if not r.get("isles") is Array or not r.get("redrawn") is bool:
		return false
	if not r.get("rolls") is int or r.rolls < 0 or r.rolls > 12:
		return false
	if not r.get("surges") is int or r.surges < 0 or r.surges > 999999:
		return false
	if r.room in ["TRAIL","CROSS"] or r.slot == 2:
		return false
	if r.room == CHART and r.stage not in [0,2]:
		return false
	if r.room == DOCK and r.stage not in [2,4,6]:
		return false
	if r.redrawn and (r.bell == 7 or r.room != "REWARD"):
		return false
	var expected := mini(3,1+int(r.stage/2.0))
	if r.room in [CHART,DOCK]:
		expected = int(r.stage/2.0)
	if r.isles.size() != expected:
		return false
	for id in r.isles:
		if not id is int or id < 0 or id > 2 or r.isles.count(id) != 1:
			return false
	return true


static func open_isles(r: Dictionary) -> Array[int]:
	var result: Array[int] = []
	for i in 3:
		var id: int = (r.seed + i) % 3
		if id not in r.isles:
			result.append(id)
	return result


static func current(r: Dictionary) -> int:
	if r.stage == 6 and r.room != DOCK:
		return 3
	if r.room == CHART:
		return open_isles(r)[0]
	return r.isles.back()


static func dock_choices(r: Dictionary) -> Array:
	var result := ["DOCK_HP"]
	if r.stage < 6:
		if r.lives < 2:
			result.append("DOCK_PLUS")
		if r.bell != 7:
			result.append("DOCK_SWAP")
	if r.slot < 0:
		result.append("DOCK_MOVE")
	return result


static func foe(r: Dictionary, hard: bool, draw: int, lead: int, hp: int) -> Dictionary:
	if r.stage == 6:
		return {"style":5,"opening":3+lead%2,"hp":hp}
	# Keep rooms in M9 saves exactly as rolled, including a retry at the door.
	if hard and r.stage % 2 and r.get("relays",false):
		return pair(current(r),draw%2,hp)
	if not hard and r.stage%2 and draw%3 == 0:
		return {"style":lead%2,"opening":draw%2,"hp":hp}
	var primary: int = 3 + (r.seed + current(r) + r.stage + int(hard)) % 2
	return {"style":primary,"opening":primary,"hp":hp}


static func pair(island: int, first: int, hp: int) -> Dictionary:
	var team: Array = PAIRS[island]
	# Split the elite HP budget after tier and order adjustments. These four
	# styles share IDs with their signature openers (rush, quake, skim, crash).
	var back := roundi(hp * 0.5)
	return {"style":team[first],"opening":team[first],"hp":hp-back,
		"partner":{"style":team[1-first],"opening":team[1-first],"hp":back}}


static func offers(r: Dictionary, code: int, avoid: Array = []) -> Array[int]:
	if r.stage >= 6:
		return []
	var n := 3 if r.elite else 2
	var list := Weave.offers(r.items,code,n)
	var counts := Weave.counts(r.items)
	# Satisfy the region and contract independently before shuffling the display.
	var promised := current(r) if r.stage%2 == 0 and counts[current(r)] < 4 else -1
	var extra := -1
	if r.bell == 6 and counts.max() <= 2:
		if promised < 0 or counts[promised] >= 2:
			extra = counts.find(counts.min())
	if r.bell == 5 and counts.max() < 4:
		extra = counts.find(counts.max()) if counts.max() > 0 else promised
	var reserved := []
	for group in [promised,extra]:
		if group < 0:
			continue
		var available: Array[int] = []
		for id in 12:
			if Weave.family(id) == group and id not in r.items:
				available.append(id)
		if available.is_empty():
			continue
		var selected: int = available[code%available.size()]
		for id in list:
			if Weave.family(id) == group:
				selected = id
				break
		if selected not in list:
			for j in range(n-1,-1,-1):
				if list[j] not in reserved:
					list[j] = selected
					break
		reserved.append(selected)
	# On a reroll, prefer a fresh piece from a matching family. Never silently
	# consume a token on an identical set of choices.
	if not avoid.is_empty() and not list.any(func(id): return id not in avoid):
		for i in list.size():
			var pool := []
			for id in 12:
				if id not in avoid and id not in r.items and (list[i] not in reserved or Weave.family(id) == Weave.family(list[i])):
					pool.append(id)
			if not pool.is_empty():
				list[i] = pool[code%pool.size()]
				break
	var order := RandomNumberGenerator.new()
	order.seed = code+717
	for i in range(list.size()-1,0,-1):
		var k := order.randi_range(0,i)
		var prev := list[i]
		list[i] = list[k]
		list[k] = prev
	return list


static func contract(key: String, id: int) -> String:
	var prefix := "T" if (id in [5,6] or (id == 0 and key == "Q")) else ""
	return prefix + key + str(id)
