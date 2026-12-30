extends CharacterBody2D

const Movement = preload("res://actors/player/movement.gd")
enum State { IDLE, RUN, RISE, FALL, LAND }

signal landed(speed: float)
signal jumped

@export var tuning: Movement
var state := State.IDLE
var facing := 1
var grace := 0
var buffered := 0
var _landing := 0
var _fresh := true
var _queued_press := false


func reset_at(point: Vector2) -> void:
	position = point
	velocity = Vector2.ZERO
	state = State.IDLE
	facing = 1
	grace = 0
	buffered = 0
	_landing = 0
	_queued_press = false
	# CharacterBody retains its previous contact until the next move_and_slide.
	_fresh = true
	$Hero.reset_pose()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"jump"):
		_queued_press = true


func _physics_process(delta: float) -> void:
	var axis := Input.get_axis(&"move_left", &"move_right")
	# Capture each edge exactly once, even if rendering and physics ticks differ.
	var pressed := _queued_press
	_queued_press = false
	step(delta, axis, pressed, Input.is_action_pressed(&"jump"))


func step(delta: float, axis: float, pressed: bool, held: bool) -> void:
	var grounded := not _fresh and is_on_floor()
	if grounded:
		grace = tuning.coyote_ticks
	if pressed:
		buffered = tuning.buffer_ticks
	var accel := tuning.ground_accel if grounded else tuning.air_accel
	if not is_zero_approx(axis):
		facing = 1 if axis > 0 else -1
	elif grounded:
		accel = tuning.ground_brake
	velocity.x = move_toward(velocity.x, axis * tuning.speed, accel * delta)

	if not held and velocity.y < -tuning.jump_cut:
		velocity.y = -tuning.jump_cut
	var gravity := tuning.gravity if velocity.y < 0 else tuning.fall_gravity
	velocity.y = minf(velocity.y + gravity * delta, tuning.max_fall)
	if (grounded or grace > 0) and (pressed or buffered > 0):
		velocity.y = -tuning.takeoff
		buffered = 0
		grace = 0
		jumped.emit()
	elif not grounded and grace > 0:
		grace -= 1
	if not pressed and buffered > 0:
		buffered -= 1

	var impact := velocity.y
	move_and_slide()
	if is_on_floor() and not grounded and not _fresh and impact > 65.0:
		_landing = 4
		landed.emit(impact)
	_fresh = false
	if not is_on_floor():
		_landing = 0
		state = State.RISE if velocity.y < 0 else State.FALL
	elif _landing > 0:
		_landing -= 1
		state = State.LAND
	else:
		state = State.RUN if absf(velocity.x) > 1.0 else State.IDLE
	$Hero.pose(State.keys()[state], facing, velocity.x, delta)
