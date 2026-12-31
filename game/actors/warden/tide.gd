extends RefCounted
## The undertow travels from a fixed mark. Neither attacks nor the returning blade
## may re-track a player who moved after the first warning.
const Pattern = preload("res://actors/warden/pattern.gd")
const EchoMove = preload("res://combat/echo_move.gd")
const Rules = preload("res://combat/rules.gd")
const Style = Pattern.Style
const CROSS_TICKS := 46
const SKIM_STEP := 7
const HOP_HEIGHT := 34
var skim: EchoMove
var crash: EchoMove
var next: EchoMove
var mark := 0.0
var start := 0.0
var landing := 0.0
var lift := 0
var reversed := false
var wake := false
var wake_dir := 1
var _from_wake := false
var _beat := 0


static func move_for(book: Rules, kind: int, floor_y: float) -> EchoMove:
	var move := EchoMove.new()
	move.kind = kind
	move.target.y = floor_y
	# Room sigils, bell choices and tier adjustments have already modified book.
	if move.skim():
		move.threat_px = 13
		move.tell_ticks = maxi(27, book.rush.tell_ticks + 5)
		move.windup = 4
		move.active = 22
		move.duration = 31
		move.guard_ticks = 13
		move.reach = 296
		move.damage = book.rush.damage + 3
		move.stagger = 30
		move.impulse = 120.0
		move.freeze = 5
	else:
		move.threat_px = 28
		move.tell_ticks = maxi(32, book.quake.tell_ticks + 4)
		move.windup = 7
		move.active = 9
		move.duration = 28
		move.guard_ticks = 15
		move.reach = 44
		move.damage = book.quake.damage + 6
		move.stagger = 40
		move.impulse = 178.0
		move.freeze = 7
	return move


func _init(book: Rules, style: int, opening: int, floor_y: float) -> void:
	skim = move_for(book, EchoMove.Kind.SKIM, floor_y)
	crash = move_for(book, EchoMove.Kind.CRASH, floor_y)
	if opening not in [EchoMove.Kind.SKIM, EchoMove.Kind.CRASH]:
		opening = EchoMove.Kind.CRASH if style == Style.HOUND else EchoMove.Kind.SKIM
	next = crash if opening == EchoMove.Kind.CRASH else skim


func approach(pattern: Pattern, tick: int, gap: float, room: float) -> float:
	pattern.retreating = false
	if pattern.style == Style.ROOK and not pattern.plate and not pattern.second_strike:
		if tick <= 10 and gap < 70 and room >= 4:
			pattern.retreating = true
			return -112.0
	if gap > (148 if next.skim() else 126) and not _from_wake:
		return (56.0 if next.skim() else 82.0) + pattern.tier * 4.0
	return 0.0


func wind_up(x: float, target: float, facing: int) -> void:
	start = x
	if not wake:
		mark = clampf(roundf(target), 15, 305)
	landing = clampf(mark - facing * 14, 23, 297)
	reversed = _from_wake
	lift = 0


func leap(t: float) -> float:
	var u := clampf((t - 0.14) / 0.86, 0.0, 1.0)
	lift = roundi(4.0 * u * (1.0 - u) * HOP_HEIGHT)
	return lerpf(start, landing, smoothstep(0, 1, u))


func zone(move: EchoMove, floor_y: float, dir: int, active_tick: int) -> Rect2:
	var x := mark
	var height := 16 if move.crash() else 12
	if move.skim():
		x += dir * active_tick * SKIM_STEP
	return Rect2(x - move.threat_px, floor_y - height, move.threat_px * 2, height)


func advance(pattern: Pattern, phase: int, facing: int) -> void:
	_beat += 1
	_from_wake = false
	wake = false
	match pattern.style:
		Style.ROOK:
			next = skim
			_from_wake = pattern.link_ready
		Style.HOUND:
			next = skim if pattern.link_ready else crash
		Style.ADMIRAL:
			if phase == 1:
				pattern.link_ready = false
				next = crash if next.skim() else skim
			else:
				# A landing calls a blade from the far shore. A solo blade then
				# resets the rhythm and gives a regular recover-tick punish.
				var beat := _beat % 3
				_from_wake = beat == 1
				# The Admiral's return reuses the last landing. Stepping out of its
				# wake is safe, waiting in the seal is a chance to steal the blade.
				wake = _from_wake
				wake_dir = -facing
				pattern.link_ready = _from_wake
				next = crash if beat == 0 else skim


func interrupt() -> void:
	wake = false
	_from_wake = false
	reversed = false
	lift = 0


func change_shore(x: float) -> void:
	start = x
	landing = 265.0 if x < 160.0 else 55.0
	_beat = 0
	interrupt()
	next = crash


func crossing(tick: int) -> float:
	var t := clampf(float(tick) / CROSS_TICKS, 0.0, 1.0)
	lift = roundi(30 * sin(t * PI))
	return lerpf(start, landing, smoothstep(0.16, 0.86, t))
