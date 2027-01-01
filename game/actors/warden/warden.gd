extends Node2D
const Rules = preload("res://combat/rules.gd")
const Strike = preload("res://combat/strike.gd")
const EchoMove = preload("res://combat/echo_move.gd")
const Pattern = preload("res://actors/warden/pattern.gd")
const Keeper = preload("res://actors/warden/keeper.gd")
const Tide = preload("res://actors/warden/tide.gd")
enum Drill { ALTERNATE, RUSH, QUAKE }
enum Mode { WATCH, CHASE, TELL, LUNGE, REST, STUN, DEAD, CROWN, STANDBY }

signal warn
signal swing
signal phase_changed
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
var keeper: Keeper
var tide: Tide
var phase := 1
var _next_quake := false
var _player_x := 0.0
var sidestepping := false


func reset(book: Rules, at: Vector2, wait_for_input: bool) -> void:
	sidestepping = false
	keeper = null
	tide = null
	phase = 1
	_player_x = at.x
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
	phase = 1
	keeper = Keeper.new(rules, technique, position.y) if pattern.style == Pattern.Style.BELL else null
	tide = Tide.new(rules, pattern.style, opening, position.y) if pattern.style >= Pattern.Style.ROOK else null
	if tide != null:
		technique = tide.next
	_set_livery(pattern.style)
	queue_redraw()


func _set_livery(style: int) -> void:
	var art := get_node_or_null("Art")
	if art != null:
		art.set_variant(style)


func _pending() -> EchoMove:
	if tide != null:
		return tide.next
	if keeper != null:
		return keeper.next
	return rules.quake if _next_quake else rules.rush


func is_boss() -> bool:
	return keeper != null or (tide != null and pattern.style == Pattern.Style.ADMIRAL)


func airborne() -> bool:
	return tide != null and (state == Mode.CROWN or (state == Mode.TELL and technique.crash() and tide.lift > 0))


func walking() -> bool:
	return state == Mode.CHASE or (state == Mode.STANDBY and sidestepping)


## A saved imprint is a kind, never an attack resource from another room.
func echo_for(kind: int) -> EchoMove:
	match kind:
		EchoMove.Kind.RUSH: return rules.rush
		EchoMove.Kind.QUAKE: return rules.quake
		EchoMove.Kind.PILLAR:
			return keeper.pillar if keeper != null else Keeper.new(rules, rules.rush, position.y).pillar
		EchoMove.Kind.SKIM, EchoMove.Kind.CRASH:
			if tide != null:
				return tide.skim if kind == EchoMove.Kind.SKIM else tide.crash
			return Tide.move_for(rules, kind, position.y)
	return null


func enter(next: Mode) -> void:
	state = next
	frame = 0
	if next == Mode.TELL:
		technique = _pending()
		if tide != null:
			tide.wind_up(position.x, _player_x, facing)
			if tide.reversed:
				facing = tide.wake_dir if tide.wake else -facing
		_origin = roundf(_player_x) if technique.pillar() else position.x
		spent = false
		warn.emit()
	elif next == Mode.LUNGE:
		if pattern != null:
			pattern.on_swing(technique.radial(), health, rules.foe_hp)
			if tide != null:
				tide.advance(pattern, phase, facing)
			elif keeper != null:
				pattern.link_ready = keeper.advance(phase)
			else:
				_next_quake = not technique.radial()
		elif drill == Drill.ALTERNATE:
			_next_quake = not _next_quake
		swing.emit()
	queue_redraw()


func step(dt: float, target: Vector2) -> void:
	frame += 1
	flash = maxi(0, flash - 1)
	_player_x = target.x
	var dx := _player_x - position.x
	match state:
		Mode.CHASE:
			facing = 1 if dx > 0 else -1
			var gap := absf(dx)
			var speed := 45.0 if gap > (50 if _next_quake else 34) else 0.0
			if pattern != null:
				var room := position.x - 23 if facing > 0 else 297 - position.x
				if tide != null:
					speed = tide.approach(pattern, frame, gap, room)
				else:
					var move := _pending()
					speed = 0.0 if move.pillar() else pattern.approach(frame, gap, room, move.threat_px, move.radial())
			if speed == 0.0:
				enter(Mode.TELL)
			else:
				position.x += facing * speed * dt
		Mode.TELL:
			if tide != null and technique.crash():
				position.x = tide.leap(float(frame) / technique.tell_ticks)
			if frame >= technique.tell_ticks:
				enter(Mode.LUNGE)
		Mode.LUNGE:
			if technique.kind == EchoMove.Kind.RUSH and frame < 6:
				position.x += facing * 3.0
			if frame >= Pattern.ACTIVE_TICKS:
				enter(Mode.REST)
		Mode.REST:
			if frame >= rest_ticks():
				if keeper != null or tide != null:
					pattern.second_strike = pattern.link_ready
					pattern.link_ready = false
				elif pattern != null:
					_next_quake = pattern.select_quake(absf(dx), technique.radial())
				enter(Mode.CHASE)
		Mode.CROWN:
			position.x = tide.crossing(frame) if tide != null else keeper.retreat(frame)
			if frame >= (Tide.CROSS_TICKS if tide != null else Keeper.RISE_TICKS):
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
	var rest := pattern.recovery(rules.recover, rules.recharge, _pending().tell_ticks, rules.perfect_ticks)
	if is_boss() and pattern.tier < 2:
		rest += 4 if pattern.link_ready else 8
	return rest


func hurt_box() -> Rect2:
	if tide != null:
		var at := position - Vector2(0, tide.lift if airborne() else 0)
		var half := 12 if is_boss() else 10
		var tall := 32 if is_boss() else (22 if pattern.style == Pattern.Style.HOUND else 26)
		return Rect2(at - Vector2(half, tall), Vector2(half * 2, tall))
	return Rect2(position + Vector2(-9, -27), Vector2(18, 27))


func danger() -> Rect2:
	if tide != null:
		return tide.zone(technique, position.y, facing, frame if state == Mode.LUNGE else 0)
	var reach := technique.threat_px
	if technique.pillar():
		return EchoMove.column(Vector2(_origin, position.y), reach)
	if technique.radial():
		return Rect2(_origin - reach, position.y - 17, 2 * reach, 17)
	var left := _origin - (reach if facing < 0 else 3)
	return Rect2(left, position.y - 21, reach + 3, 21)


func hit_box() -> Rect2:
	return danger() if state == Mode.LUNGE and not spent else Rect2()


func gold() -> bool:
	return state == Mode.TELL and frame >= technique.tell_ticks - rules.perfect_ticks


func armored() -> bool:
	if state == Mode.CROWN or airborne() or (state == Mode.TELL and technique.pillar()):
		return true
	if pattern != null and pattern.plate:
		return true
	return (state == Mode.TELL and frame >= technique.tell_ticks - 8) or state == Mode.LUNGE


func take_hit(move: Strike, direction: int, breaks_guard := false) -> int:
	var dealt := mini(health, move.damage)
	health -= dealt
	flash = 4
	if is_boss() and phase == 1 and health > 0 and 2 * health <= rules.foe_hp:
		# The threshold blow counts in full and immediately disarms the live attack.
		phase = 2
		spent = true
		push = 0.0
		if tide != null:
			tide.change_shore(position.x)
		else:
			keeper.break_crown(position.x, direction)
		pattern = Pattern.new(pattern.style, true, pattern.tier)
		enter(Mode.CROWN)
		phase_changed.emit()
		return dealt
	if health == 0 or breaks_guard or not armored():
		if tide != null:
			tide.interrupt()
		push = direction * move.impulse
		_stun = move.stagger
		if pattern != null and health > 0:
			_stun = pattern.stagger(move.stagger, breaks_guard)
			if pattern.plate:
				push *= 0.2
		enter(Mode.DEAD if health == 0 else Mode.STUN)
	return dealt
