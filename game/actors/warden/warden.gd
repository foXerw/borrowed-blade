extends Node2D
const Rules = preload("res://combat/rules.gd")
const Strike = preload("res://combat/strike.gd")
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


func reset(book: Rules, at: Vector2, wait_for_input: bool) -> void:
	rules = book
	health = book.foe_hp
	position = at
	facing = -1
	flash = 0
	spent = false
	push = 0
	enter(Mode.WATCH if wait_for_input else Mode.CHASE)


func enter(next: Mode) -> void:
	state = next
	frame = 0
	if next == Mode.TELL:
		_origin = position.x
		spent = false
		warn.emit()
	elif next == Mode.LUNGE:
		swing.emit()
	queue_redraw()


func step(dt: float, target: Vector2) -> void:
	frame += 1
	flash = maxi(0, flash - 1)
	var dx := target.x - position.x
	match state:
		Mode.CHASE:
			facing = 1 if dx > 0 else -1
			if absf(dx) <= 34:
				enter(Mode.TELL)
			else:
				position.x += facing * 45.0 * dt
		Mode.TELL:
			if frame >= rules.tell:
				enter(Mode.LUNGE)
		Mode.LUNGE:
			if frame < 6:
				position.x += facing * 3.0
			if frame >= 7:
				enter(Mode.REST)
		Mode.REST:
			if frame >= rules.recover:
				enter(Mode.CHASE)
		Mode.STUN, Mode.DEAD:
			position.x += push * dt
			push = move_toward(push, 0.0, dt * 650.0)
			if state == Mode.STUN and frame >= _stun:
				enter(Mode.CHASE)
	position.x = clampf(position.x, 23, 297)
	queue_redraw()


func hurt_box() -> Rect2:
	return Rect2(position + Vector2(-9, -27), Vector2(18, 27))


func danger() -> Rect2:
	var left := _origin - (rules.threat if facing < 0 else 3)
	return Rect2(left, position.y - 21, rules.threat + 3, 21)


func hit_box() -> Rect2:
	return danger() if state == Mode.LUNGE else Rect2()


func armored() -> bool:
	return (state == Mode.TELL and frame >= rules.tell - 8) or state == Mode.LUNGE


func take_hit(move: Strike, direction: int) -> int:
	var dealt := mini(health, move.damage)
	health -= dealt
	flash = 4
	if health == 0 or not armored():
		push = direction * move.impulse
		_stun = move.stagger
		enter(Mode.DEAD if health == 0 else Mode.STUN)
	return dealt
