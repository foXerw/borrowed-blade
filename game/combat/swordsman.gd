extends RefCounted
## The arena advances this controller once per unfrozen physics tick.
const Player = preload("res://actors/player/player.gd")
const Rules = preload("res://combat/rules.gd")
const Strike = preload("res://combat/strike.gd")
const EchoMove = preload("res://combat/echo_move.gd")
const HURT_TICKS := 13
const DRAW_FIRST := 5
const DRAW_LAST := 12
enum Mode { FREE, CUT, DASH, HURT, DOWN, CAST }
enum Oath { STANDARD, GALE, STILL }

signal swoosh(index: int)
signal dashed
signal afterimage(at: Vector2, facing: int)
signal released(skill: EchoMove)
signal unleashed(skill: EchoMove)

var body: Player
var rules: Rules
var mode := Mode.FREE
var frame := 0
var index := 0
var move: Strike
var connected := false
var hit_targets: Array[Node2D] = []
var health := 0
var cooldown := 0
var protection := 0
var slash_queue := 0
var dash_queue := 0
var jump_queue := 0
var counter_queue := 0
var stored: EchoMove
var casting: EchoMove
var dash_origin := Rect2()
var precise := false
var oath: int = Oath.STANDARD
var braced := false
var gale_cut := false
var _push := 0.0
var _facing := 1
var _dash_direction := 0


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
	hit_targets.clear()
	health = rules.max_hp
	cooldown = 0
	protection = 0
	move = null
	casting = null
	stored = null
	precise = false
	oath = Oath.STANDARD
	braced = false
	gale_cut = false
	clear_inputs()


func clear_inputs() -> void:
	counter_queue = 0
	slash_queue = 0
	dash_queue = 0
	jump_queue = 0
	_dash_direction = 0
	body.buffered = 0


func press(action: StringName) -> void:
	match action:
		&"counter":
			if stored != null:
				counter_queue = rules.counter_buffer
		&"slash":
			slash_queue = rules.buffer
			# The swing sound is an input cue. A tap on that frame must
			# survive until the next cut opens, even through hitstop.
			if mode == Mode.CUT and index + 1 < rules.cuts.size() and frame >= move.windup - 2:
				slash_queue = maxi(slash_queue, move.chain_at - frame)
		&"evade":
			dash_queue = rules.buffer
			# A short directional tap may end before hitstop or gold slowdown does.
			_dash_direction = int(signf(Input.get_axis(&"move_left", &"move_right")))
		&"jump": jump_queue = body.tuning.buffer_ticks


func _face(axis: float, foe_x: float) -> void:
	if absf(axis) > 0.05:
		body.facing = 1 if axis > 0 else -1
	elif absf(foe_x - body.position.x) < 74:
		body.facing = 1 if foe_x >= body.position.x else -1
	_facing = body.facing


func _cut(stage: int, axis: float, foe_x: float, draw_cut := false) -> void:
	gale_cut = draw_cut
	braced = false
	if draw_cut:
		# Turn back towards the target even if the player still holds the dash direction.
		_facing = 1 if foe_x >= body.position.x else -1
		body.facing = _facing
	else:
		_face(axis, foe_x)
	mode = Mode.CUT
	index = stage
	move = rules.cuts[stage]
	frame = 0
	connected = false
	hit_targets.clear()
	slash_queue = 0
	body.buffered = 0


func _can_dodge(ahead := 0) -> bool:
	if cooldown > ahead:
		return false
	match mode:
		Mode.FREE: return true
		Mode.CUT: return connected or frame + ahead >= (move.duration if gale_cut else move.windup + move.active)
		Mode.HURT: return frame + ahead >= HURT_TICKS
		Mode.DASH: return frame + ahead >= rules.evade_ticks
		Mode.CAST: return frame + ahead >= move.duration
	return false


func can_evade_within(ticks: int) -> bool:
	# Only offer the prompt when pressing now can still cancel before impact.
	return ticks > 0 and _can_dodge(mini(ticks, rules.buffer))


func precision_open() -> bool:
	return mode == Mode.DASH and protection == 0 and frame < mini(rules.perfect_ticks, rules.i_frames) and not precise


func draw_open(ahead := 0) -> bool:
	return mode == Mode.DASH and oath == Oath.GALE and frame + ahead >= DRAW_FIRST and frame + ahead <= DRAW_LAST


func capture(skill: EchoMove) -> bool:
	precise = true
	if braced:
		# The capture freeze starts before the next movement tick.
		body.get_node("Hero").parry_pose(false, true)
	if stored != null:
		return false
	stored = skill
	return true


func _can_cast() -> bool:
	match mode:
		Mode.FREE: return true
		Mode.DASH: return precise if braced else frame >= rules.i_frames
		Mode.CUT: return connected or (not gale_cut and frame >= move.windup + move.active)
	return false


func _cast(foe_x: float) -> void:
	# Aim after crossing the opponent, even if the original dash key is held.
	_facing = 1 if foe_x >= body.position.x else -1
	body.facing = _facing
	mode = Mode.CAST
	braced = false
	gale_cut = false
	casting = stored
	if casting.kind == EchoMove.Kind.HAMMER:
		casting = stored.duplicate() as EchoMove
		casting.target = Vector2(clampf(roundf(body.position.x)+26*_facing,32,288),stored.target.y)
	elif casting.pillar() or casting.skim() or casting.crash() or casting.kind == EchoMove.Kind.SNIP:
		# Lock the return stroke here, before startup. A moving enemy can leave it.
		casting = stored.duplicate() as EchoMove
		casting.flight = _facing
		var origin := body.position.x if casting.skim() or casting.kind == EchoMove.Kind.SNIP else foe_x
		casting.target = Vector2(roundf(origin), stored.target.y)
	stored = null
	move = casting
	connected = false
	hit_targets.clear()
	frame = 0
	clear_inputs()
	released.emit(casting)


func _advance(axis: float, foe_x: float) -> void:
	frame += 1
	cooldown = maxi(0, cooldown - 1)
	protection = maxi(0, protection - 1)
	if (mode in [Mode.CUT, Mode.CAST] and frame >= move.duration) or (
			mode == Mode.DASH and frame >= rules.evade_ticks) or (mode == Mode.HURT and frame >= HURT_TICKS):
		mode = Mode.FREE
		casting = null
		braced = false
		gale_cut = false
		body.velocity.x = 0
	if dash_queue > 0 and _can_dodge():
		braced = oath == Oath.STILL and _dash_direction == 0 and is_zero_approx(axis)
		gale_cut = false
		_facing = _dash_direction
		if braced:
			_facing = 1 if foe_x >= body.position.x else -1
		elif _facing == 0:
			_facing = body.facing if is_zero_approx(axis) else int(signf(axis))
		body.facing = _facing
		cooldown = rules.recharge
		mode = Mode.DASH
		dash_origin = hurt_box()
		precise = false
		frame = 0
		clear_inputs()
		dashed.emit()
	elif counter_queue > 0 and stored != null and _can_cast():
		_cast(foe_x)
	elif slash_queue > 0:
		if mode == Mode.FREE:
			_cut(0, axis, foe_x)
		elif draw_open() and counter_queue == 0 and rules.cuts.size() > 1:
			_cut(1, 0, foe_x, true)
		elif mode == Mode.DASH and braced and precise:
			_cut(0, 0, foe_x)
		elif mode == Mode.CUT and (not gale_cut or connected) and index < rules.cuts.size() - 1 and frame >= move.chain_at:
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
			_motion(dt, _facing * drive, "DRAW" if gale_cut else "CUT")
		Mode.DASH:
			if braced:
				_motion(dt, 0.0, "BRACE")
				body.get_node("Hero").parry_pose(precision_open(), precise)
			else:
				if frame % 3 == 0 and frame < 13:
					afterimage.emit(body.position, _facing)
				var ease := clampf(float(rules.evade_ticks - frame) / 7, 0, 1)
				# A press on this displayed frame resolves on the next simulation tick.
				_motion(dt, _facing * rules.dash_speed * ease, "GALE" if draw_open(1) else "DASH")
		Mode.CAST:
			if frame == move.windup:
				unleashed.emit(casting)
			var advance := frame >= move.windup - 1 and frame < move.windup + move.active
			if advance and casting.kind == EchoMove.Kind.RUSH and frame % 2 == 0:
				afterimage.emit(body.position, _facing)
			_motion(dt, _facing * move.step_speed if advance else 0.0, "CAST")
		Mode.HURT, Mode.DOWN:
			_motion(dt, _push, "DOWN" if mode == Mode.DOWN else "HURT")
			_push = move_toward(_push, 0, dt * 760)
	body.get_node("Hero").combat_pose(index, frame, move, protection)
	body.get_node("Hero").imprint = stored
	counter_queue = maxi(0, counter_queue - 1)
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
	return invulnerability_left() > 0 or mode == Mode.DOWN


func invulnerability_left() -> int:
	var skill_guard := 0
	if mode == Mode.CAST:
		skill_guard = casting.guard_ticks - frame
	elif mode == Mode.DASH and not braced:
		skill_guard = rules.i_frames - frame
	return maxi(protection, skill_guard)


func hurt_box() -> Rect2:
	return Rect2(body.position + Vector2(-5, -21), Vector2(10, 21))


func hit_box() -> Rect2:
	if mode not in [Mode.CUT, Mode.CAST] or frame < move.windup or frame >= move.windup + move.active:
		return Rect2()
	var reach := move.reach
	if mode == Mode.CAST and casting.kind == EchoMove.Kind.LIFT:
		return Rect2(body.position + Vector2(0 if _facing>0 else -reach,-42),Vector2(reach,42))
	if mode == Mode.CAST and (casting.skim() or casting.crash() or casting.kind in [EchoMove.Kind.SNIP,EchoMove.Kind.HAMMER]):
		return casting.return_box(frame)
	if mode == Mode.CAST and casting.pillar():
		return EchoMove.column(casting.target, reach)
	if mode == Mode.CAST and casting.radial():
		var spread := casting.wave_radius(frame)
		return Rect2(body.position - Vector2(spread, 27), Vector2(2 * spread, 27))
	var height := 24 if mode == Mode.CUT and index == 0 else 30
	return Rect2(body.position + Vector2(-2 if _facing > 0 else -reach, -height), Vector2(reach + 2, height))


func take_hit(direction: int, minimum_hp := 0) -> void:
	health = maxi(minimum_hp, health - rules.foe_damage)
	protection = rules.hurt_protection
	mode = Mode.DOWN if health == 0 else Mode.HURT
	braced = false
	gale_cut = false
	casting = null
	if health == 0:
		stored = null
	frame = 0
	_push = direction * 148.0
	body.velocity.y = -65
	clear_inputs()
	body.get_node("Hero").pose("HURT", body.facing, 0, 0)
	body.get_node("Hero").combat_pose(index, frame, move, protection)
