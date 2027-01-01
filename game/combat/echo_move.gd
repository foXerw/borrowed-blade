extends "res://combat/strike.gd"
## Shared identity for a tell, a stored imprint and its player-owned counter.
enum Kind { RUSH, QUAKE, PILLAR, SKIM, CRASH, LIFT, SNIP, HAMMER }
const COLUMN_HEIGHT := 78
@export var kind: Kind
@export var tell_ticks := 33
@export var threat_px := 46
@export var guard_ticks := 9
# Only a private return-cast copy carries a target. No arena writes to shared moves.
var target := Vector2.ZERO
var flight := 1


func label() -> StringName:
	if kind == Kind.HAMMER: return &"FD_HAMMER"
	if kind == Kind.LIFT: return &"RV_LIFT"
	if kind == Kind.SNIP: return &"RV_SNIP"
	if skim():
		return &"SKIM"
	if crash():
		return &"CRASH"
	if pillar():
		return &"PILLAR"
	return &"RUSH" if kind == Kind.RUSH else &"QUAKE"


func radial() -> bool:
	return kind == Kind.QUAKE


func pillar() -> bool:
	return kind == Kind.PILLAR


func skim() -> bool:
	return kind == Kind.SKIM


func crash() -> bool:
	return kind == Kind.CRASH


## World-space return footprint, clamped for startup and recovery illustrations.
func return_box(tick: int) -> Rect2:
	var age := clampi(tick - windup, 0, active - 1)
	if kind == Kind.HAMMER:
		return Rect2(target.x - reach,target.y-42,reach*2,42)
	if kind == Kind.SNIP:
		var d := 9 * (age+1) if age<8 else 72 - (age-7)*11
		return Rect2(target.x + flight*d - 7,target.y-28,14,28)
	if skim():
		var center := target.x + flight * (11 + age * 13)
		return Rect2(center - 12, target.y - 48, 24, 48)
	if crash():
		var radius := roundi(lerpf(14.0, float(reach), float(age) / maxi(active - 1, 1)))
		return Rect2(target.x - radius, target.y - 58, 2 * radius, 58)
	return Rect2()


static func column(at: Vector2, radius: int) -> Rect2:
	return Rect2(roundf(at.x) - radius, at.y - COLUMN_HEIGHT, radius * 2, COLUMN_HEIGHT)


func wave_radius(frame: int) -> int:
	var t := clampf(float(frame - windup) / maxi(active - 1, 1), 0, 1)
	return roundi(lerpf(0.26, 1, t) * reach)
