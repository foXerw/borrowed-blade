extends "res://combat/strike.gd"
## Shared identity for a tell, a stored imprint and its player-owned counter.
enum Kind { RUSH, QUAKE, PILLAR }
const COLUMN_HEIGHT := 78
@export var kind: Kind
@export var tell_ticks := 33
@export var threat_px := 46
@export var guard_ticks := 9
# Only a private return-cast copy carries a target. No arena writes to shared moves.
var target := Vector2.ZERO


func label() -> StringName:
	if pillar():
		return &"PILLAR"
	return &"RUSH" if kind == Kind.RUSH else &"QUAKE"


func radial() -> bool:
	return kind == Kind.QUAKE


func pillar() -> bool:
	return kind == Kind.PILLAR


static func column(at: Vector2, radius: int) -> Rect2:
	return Rect2(roundf(at.x) - radius, at.y - COLUMN_HEIGHT, radius * 2, COLUMN_HEIGHT)


func wave_radius(frame: int) -> int:
	var t := clampf(float(frame - windup) / maxi(active - 1, 1), 0, 1)
	return roundi(lerpf(0.26, 1, t) * reach)
