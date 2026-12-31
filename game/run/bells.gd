extends RefCounted
## One chosen bell changes the rules for a run. Its three seals are independent.
const COUNT := 12
const OATHS := 3
const TARGET := [7,8,10,12,6,9,3,7,7,7,5,3]


static func medal(id: int, oath: int) -> int:
	return 1 << (id*OATHS + oath)


static func count_seals(marks: int) -> int:
	var n := 0
	for i in COUNT * OATHS:
		if marks & (1 << i):
			n += 1
	return n


static func target(r: Dictionary) -> int:
	return 4 if r.has("isles") and r.bell == 5 else TARGET[r.bell]


static func progress(r: Dictionary, cleared := false) -> int:
	if r.has("isles") and r.bell in [5,6]:
		var counts := preload("res://run/weave.gd").counts(r.items)
		if r.bell == 5:
			return counts.max()
		return counts.filter(func(n): return n >= 2).size()
	match r.bell:
		1: return r.finishers
		2: return r.casts
		3: return r.perfect
		4,11: return r.risks
		5: return r.stars
		6: return r.matches
		7: return (7 if cleared else r.stage) if r.items.is_empty() else 0
		9: return (7 if cleared else r.stage) if r.retries == 0 else 0
		10: return r.flawless
	return 7 if cleared else r.stage


static func won(r: Dictionary) -> bool:
	if r.bell == 11 and r.tier < 4:
		return false
	return progress(r,true) >= target(r)


static func life_cap(bell: int) -> int:
	return 50 if bell == 8 else 100


static func enemy_hp(hp: int, bell: int) -> int:
	return roundi(hp * 0.80) if bell == 10 else hp


static func modify(rules: Resource, bell: int) -> void:
	match bell:
		1:
			rules.cuts[2].damage += 8
			rules.rush.damage -= 10
			rules.quake.damage -= 10
		2:
			for move in rules.cuts:
				move.damage -= 3
			rules.rush.damage += 8
			rules.quake.damage += 8
		3:
			rules.perfect_ticks += 2
			rules.rush.tell_ticks = maxi(15,rules.rush.tell_ticks-4)
			rules.quake.tell_ticks = maxi(15,rules.quake.tell_ticks-4)
		8:
			for move in rules.cuts:
				move.damage += 4
		11:
			rules.recover = maxi(10,rules.recover-5)
	rules.max_hp = life_cap(bell)
