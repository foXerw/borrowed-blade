extends RefCounted
## F01 bench mechanics. Each hand drives both its leaf display and its cue
## from the same beat. No sound or animation completion is needed to advance.
enum Beat { TURN, PRESS, OPEN }
enum Bench { MODEL, PINNED }
const LIMIT:=17
signal changed(bench: Bench,pose: Beat)
var leaves:=[0,0]
var strokes:=[0,0]
var pin:=true
var cleared:=false


func beat(bench: Bench) -> bool:
	if bench not in [Bench.MODEL,Bench.PINNED] or leaves[bench]==3: return false
	var pose:=Beat.TURN
	if leaves[bench]==0:
		leaves[bench]=1
	elif not strokes[bench] or (bench==Bench.PINNED and pin):
		if strokes[bench]>=LIMIT: return false
		strokes[bench]+=1
		leaves[bench]=2
		pose=Beat.PRESS
	else:
		leaves[bench]=3
		pose=Beat.OPEN
	changed.emit(bench,pose)
	return true


func pull_pin() -> bool:
	if not pin or not cleared or leaves[Bench.MODEL]!=3 or strokes[Bench.PINNED]!=LIMIT: return false
	pin=false
	return beat(Bench.PINNED)


func exit_open() -> bool:
	return not pin and leaves[Bench.PINNED]==3


## A pair holds its original direction and kind even if Li crosses over
## or casts a different move in between. No player inventory is writable.
class CopyPair:
	const Echo=preload("res://combat/echo_move.gd")
	var observed:=Echo.Kind.RUSH
	var kind:=Echo.Kind.RUSH
	var facing:=1
	var remaining:=0

	func observe(id: int) -> void:
		if id in Echo.Kind.values(): observed=id as Echo.Kind

	func wind_up(side: int) -> void:
		if remaining>0: return
		kind=observed
		facing=-1 if side<0 else 1
		remaining=2

	func swing() -> bool:
		if remaining==0: return false
		remaining-=1
		return true
