extends RefCounted
## The Keeper owns both his score of attacks and the unique bell move per fight.
const Rules = preload("res://combat/rules.gd")
const EchoMove = preload("res://combat/echo_move.gd")
const RISE_TICKS := 40
var pillar: EchoMove
var next: EchoMove
var _first: Array[EchoMove]
var _finale: Array[EchoMove]
var _cursor := 0
var _start := 0.0
var _end := 0.0


func _init(book: Rules, opening: EchoMove, floor_y: float) -> void:
	pillar = EchoMove.new()
	pillar.kind = EchoMove.Kind.PILLAR
	# Inherit pace and damage modifiers from this encounter's adjusted shockwave.
	pillar.tell_ticks = maxi(32, book.quake.tell_ticks + 6)
	pillar.threat_px = 14
	pillar.guard_ticks = 13
	pillar.windup = 6
	pillar.active = 7
	pillar.duration = 26
	pillar.reach = 18
	pillar.damage = book.quake.damage + 12
	pillar.impulse = 152
	pillar.stagger = 38
	pillar.freeze = 7
	pillar.target.y = floor_y
	var alternate := book.rush if opening.radial() else book.quake
	_first = [opening, pillar, alternate, pillar]
	_finale = [pillar, book.rush, book.quake, book.rush, pillar, book.quake]
	next = opening


## Advance on real contact frames only. A canceled tell never skips an attack.
func advance(phase: int) -> bool:
	var order := _first if phase == 1 else _finale
	var pair := phase == 2 and _cursor in [0, 3]
	_cursor = (_cursor + 1) % order.size()
	next = order[_cursor]
	return pair


func break_crown(at: float, direction: int) -> void:
	_cursor = 0
	next = _finale[0]
	_start = at
	_end = clampf(at + direction * 64.0, 23.0, 297.0)


func retreat(tick: int) -> float:
	return lerpf(_start, _end, smoothstep(0.1, 0.8, float(tick) / RISE_TICKS))
