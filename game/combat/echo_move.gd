extends "res://combat/strike.gd"
## Shared identity for a tell, a stored imprint and its player-owned counter.
enum Kind { RUSH, QUAKE }
@export var kind: Kind
@export var tell_ticks := 33
@export var threat_px := 46
@export var guard_ticks := 9


func label() -> StringName:
	return &"RUSH" if kind == Kind.RUSH else &"QUAKE"


func radial() -> bool:
	return kind == Kind.QUAKE


func wave_radius(frame: int) -> int:
	var t := clampf(float(frame - windup) / maxi(active - 1, 1), 0, 1)
	return roundi(lerpf(0.26, 1, t) * reach)
