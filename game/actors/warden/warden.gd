extends Node2D
const Rules = preload("res://combat/rules.gd")
const Strike = preload("res://combat/strike.gd")
const EchoMove = preload("res://combat/echo_move.gd")
const Pattern = preload("res://actors/warden/pattern.gd")
enum Drill { ALTERNATE, RUSH, QUAKE }
enum Mode { WATCH, CHASE, TELL, LUNGE, REST, STUN, DEAD }

signal warn
signal swing
var rules: Rules
var state := Mode.WATCH
var frame := 0
var facing := -1
var health := 0
var flash := 0
var spent := false
var push := 0.0
var _stun := 0
var _origin := 0.0
var drill := Drill.ALTERNATE
var technique: EchoMove
var pattern: Pattern
var _next_quake := false


func reset(book: Rules, at: Vector2, wait_for_input: bool) -> void:
	if pattern != null:
		pattern = null
		_set_livery(0)
	rules = book
	health = book.foe_hp
	position = at
	facing = -1
	flash = 0
	spent = false
	push = 0
	_next_quake = drill == Drill.QUAKE
	technique = book.quake if _next_quake else book.rush
	enter(Mode.WATCH if wait_for_input else Mode.CHASE)


## Adventure opts in after reset. Training keeps its own drill and visual preset.
func configure(style: int, elite: bool, opening: int, tier: int) -> void:
	pattern = Pattern.new(style, elite, tier)
	_next_quake = opening == EchoMove.Kind.QUAKE
	technique = rules.quake if _next_quake else rules.rush
	_set_livery(pattern.style)
	queue_redraw()


func _set_livery(style: int) -> void:
	var art := get_node_or_null("Art")
	if art != null:
		art.set_variant(style)


func enter(next: Mode) -> void:
	state = next
	frame = 0
	if next == Mode.TELL:
		technique = rules.quake if _next_quake else rules.rush
		_origin = position.x
		spent = false
		warn.emit()
	elif next == Mode.LUNGE:
		if pattern != null:
			pattern.on_swing(technique.radial(), health, rules.foe_hp)
			_next_quake = not technique.radial()
		elif drill == Drill.ALTERNATE:
			_next_quake = not _next_quake
		swing.emit()
	queue_redraw()


func step(dt: float, target: Vector2) -> void:
	frame += 1
	flash = maxi(0, flash - 1)
	var dx := target.x - position.x
	match state:
		Mode.CHASE:
			facing = 1 if dx > 0 else -1
			var gap := absf(dx)
			var speed := 45.0 if gap > (50 if _next_quake else 34) else 0.0
			if pattern != null:
				var room := position.x - 23 if facing > 0 else 297 - position.x
				var reach := rules.quake.threat_px if _next_quake else rules.rush.threat_px
				speed = pattern.approach(frame, gap, room, reach, _next_quake)
			if speed == 0.0:
				enter(Mode.TELL)
			else:
				position.x += facing * speed * dt
		Mode.TELL:
			if frame >= technique.tell_ticks:
				enter(Mode.LUNGE)
		Mode.LUNGE:
			if not technique.radial() and frame < 6:
				position.x += facing * 3.0
			if frame >= Pattern.ACTIVE_TICKS:
				enter(Mode.REST)
		Mode.REST:
			if frame >= rest_ticks():
				if pattern != null:
					_next_quake = pattern.select_quake(absf(dx), technique.radial())
				enter(Mode.CHASE)
		Mode.STUN, Mode.DEAD:
			position.x += push * dt
			push = move_toward(push, 0.0, dt * 650.0)
			if state == Mode.STUN and frame >= _stun:
				enter(Mode.CHASE)
	position.x = clampf(position.x, 23, 297)
	queue_redraw()


func rest_ticks() -> int:
	if pattern == null:
		return rules.recover
	var tell := rules.quake.tell_ticks if _next_quake else rules.rush.tell_ticks
	return pattern.recovery(rules.recover, rules.recharge, tell, rules.perfect_ticks)


func hurt_box() -> Rect2:
	return Rect2(position + Vector2(-9, -27), Vector2(18, 27))


func danger() -> Rect2:
	var reach := technique.threat_px
	if technique.radial():
		return Rect2(_origin - reach, position.y - 17, 2 * reach, 17)
	var left := _origin - (reach if facing < 0 else 3)
	return Rect2(left, position.y - 21, reach + 3, 21)


func hit_box() -> Rect2:
	return danger() if state == Mode.LUNGE and not spent else Rect2()


func gold() -> bool:
	return state == Mode.TELL and frame >= technique.tell_ticks - rules.perfect_ticks


func armored() -> bool:
	if pattern != null and pattern.plate:
		return true
	return (state == Mode.TELL and frame >= technique.tell_ticks - 8) or state == Mode.LUNGE


func take_hit(move: Strike, direction: int, breaks_guard := false) -> int:
	var dealt := mini(health, move.damage)
	health -= dealt
	flash = 4
	if health == 0 or breaks_guard or not armored():
		push = direction * move.impulse
		_stun = move.stagger
		if pattern != null and health > 0:
			_stun = pattern.stagger(move.stagger, breaks_guard)
			if pattern.plate:
				push *= 0.2
		enter(Mode.DEAD if health == 0 else Mode.STUN)
	return dealt
