extends RefCounted
## The arena advances this controller once per unfrozen physics tick.
const Player = preload("res://actors/player/player.gd")
const Rules = preload("res://combat/rules.gd")
const Strike = preload("res://combat/strike.gd")
enum Mode { FREE, CUT, DASH, HURT, DOWN }

signal swoosh(index: int)
signal dashed
signal afterimage(at: Vector2, facing: int)

var body: Player
var rules: Rules
var mode := Mode.FREE
var frame := 0
var index := 0
var move: Strike
var connected := false
var health := 0
var cooldown := 0
var protection := 0
var slash_queue := 0
var dash_queue := 0
var jump_queue := 0
var _push := 0.0
var _facing := 1


func _init(avatar: Player, book: Rules) -> void:
	body = avatar
	rules = book
	body.set_physics_process(false)
	body.set_process_unhandled_input(false)


func reset(at: Vector2) -> void:
	body.reset_at(at)
	mode = Mode.FREE
	index = 0
	frame = 0
	connected = false
	health = rules.max_hp
	cooldown = 0
	protection = 0
	clear_inputs()


func clear_inputs() -> void:
	slash_queue = 0
	dash_queue = 0
	jump_queue = 0


func press(action: StringName) -> void:
	match action:
		&"slash": slash_queue = rules.buffer
		&"evade": dash_queue = rules.buffer
		&"jump": jump_queue = body.tuning.buffer_ticks


func _face(axis: float, foe_x: float) -> void:
	if absf(axis) > 0.05:
		body.facing = 1 if axis > 0 else -1
	elif absf(foe_x - body.position.x) < 74:
		body.facing = 1 if foe_x >= body.position.x else -1
	_facing = body.facing


func _cut(stage: int, axis: float, foe_x: float) -> void:
	_face(axis, foe_x)
	mode = Mode.CUT
	index = stage
	move = rules.cuts[stage]
	frame = 0
	connected = false
	slash_queue = 0
	body.buffered = 0


func _can_dodge() -> bool:
	if cooldown > 0:
		return false
	if mode == Mode.CUT:
		return connected or frame >= move.windup + move.active
	return mode == Mode.FREE


func _advance(axis: float, foe_x: float) -> void:
	frame += 1
	cooldown = maxi(0, cooldown - 1)
	protection = maxi(0, protection - 1)
	if (mode == Mode.CUT and frame >= move.duration) or (
			mode == Mode.DASH and frame >= rules.evade_ticks) or (mode == Mode.HURT and frame >= 13):
		mode = Mode.FREE
		body.velocity.x = 0
	if dash_queue > 0 and _can_dodge():
		_facing = body.facing if is_zero_approx(axis) else int(signf(axis))
		body.facing = _facing
		cooldown = rules.recharge
		mode = Mode.DASH
		frame = 0
		body.buffered = 0
		clear_inputs()
		dashed.emit()
	elif slash_queue > 0:
		if mode == Mode.FREE:
			_cut(0, axis, foe_x)
		elif mode == Mode.CUT and index < rules.cuts.size() - 1 and frame >= move.chain_at:
			_cut(index + 1, axis, foe_x)


func step(dt: float, axis: float, held: bool, foe_x: float) -> void:
	_advance(axis, foe_x)
	match mode:
		Mode.FREE:
			body.step(dt, axis, jump_queue > 0, held)
			jump_queue = 0
		Mode.CUT:
			if frame == move.windup - 2:
				swoosh.emit(index)
			var drive := move.step_speed if frame >= move.windup - 1 and frame < move.windup + move.active else 0.0
			_motion(dt, _facing * drive, "CUT")
		Mode.DASH:
			if frame % 3 == 0 and frame < 13:
				afterimage.emit(body.position, _facing)
			var ease := clampf(float(rules.evade_ticks - frame) / 7, 0, 1)
			_motion(dt, _facing * rules.dash_speed * ease, "DASH")
		Mode.HURT, Mode.DOWN:
			_motion(dt, _push, "DOWN" if mode == Mode.DOWN else "HURT")
			_push = move_toward(_push, 0, dt * 760)
	body.get_node("Hero").combat_pose(index, frame, move, protection)
	dash_queue = maxi(0, dash_queue - 1)
	slash_queue = maxi(0, slash_queue - 1)
	jump_queue = maxi(0, jump_queue - 1)


func _motion(dt: float, vx: float, pose: String) -> void:
	body.velocity.x = vx
	body.velocity.y = minf(body.velocity.y + body.tuning.fall_gravity * dt, body.tuning.max_fall)
	body.move_and_slide()
	body.grace = 0
	body.get_node("Hero").pose(pose, body.facing, vx, dt)


func invulnerable() -> bool:
	return mode == Mode.DOWN or protection > 0 or (mode == Mode.DASH and frame < rules.i_frames)


func hurt_box() -> Rect2:
	return Rect2(body.position + Vector2(-5, -21), Vector2(10, 21))


func hit_box() -> Rect2:
	if mode != Mode.CUT or frame < move.windup or frame >= move.windup + move.active:
		return Rect2()
	var reach := move.reach
	var height := 24 if index == 0 else 30
	return Rect2(body.position + Vector2(-2 if _facing > 0 else -reach, -height), Vector2(reach + 2, height))


func take_hit(direction: int) -> void:
	health = maxi(0, health - rules.foe_damage)
	protection = rules.hurt_protection
	mode = Mode.DOWN if health == 0 else Mode.HURT
	frame = 0
	_push = direction * 148.0
	body.velocity.y = -65
	body.buffered = 0
	clear_inputs()
	body.get_node("Hero").pose("HURT", body.facing, 0, 0)
	body.get_node("Hero").combat_pose(index, frame, move, protection)
