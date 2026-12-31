extends Node2D
## An optional bonus field. Only the arena advances it, on unfrozen combat
## ticks. No timer, input action, collision layer or mutation of either actor.
enum Mode { HARBOR, WIND, BEACON }
signal charged

const FLOOR := 139
const HARBOR_HOLD := 24
const WIND_HOLD := 48
const BEACON_WAIT := 66
const BEACON_OPEN := 24
const WIND_MIX_TICKS := 168
const NORMAL_BONUS := 5
const COUNTER_BONUS := 9
const POSTS := [144, 230, 162, 80]
const RADIUS := [24, 20, 27]
const TINT := [Color("4eeac2"), Color("a4efd1"), Color("8ccaff")]
const INK := Color("080d24")
const PALE := Color("e6fffb")

var region := 0
var mode := Mode.HARBOR
var ready_charge := false
var progress := 0
var center_x := 0
var _ticks := 0
var _hold := 0
var _step := 0
var _beat := 0
var _direction := 1
var _player_x := 0
var _flash := 0


func setup(index: int) -> void:
	region = clampi(index, 0, 3)
	_step = 0
	_ticks = 0
	_flash = 0
	_player_x = 91
	_begin()


func _begin() -> void:
	ready_charge = false
	_hold = 0
	progress = 0
	_beat = 0
	if region == 3:
		mode = Mode.BEACON if _step % 2 == 0 else Mode.WIND
	else:
		mode = region as Mode
	match mode:
		Mode.HARBOR:
			center_x = 114 if _step % 2 == 0 else 206
		Mode.WIND:
			_direction = 1 if _step % 2 == 0 else -1
			if region == 3:
				_direction = 1 if _step % 4 == 1 else -1
			center_x = 78 if _direction == 1 else 242
		Mode.BEACON:
			var turn := floori(_step / 2.0) if region == 3 else _step
			center_x = POSTS[turn % POSTS.size()]
	queue_redraw()


func _advance() -> void:
	_step += 1
	_begin()


func tick(hero: CharacterBody2D) -> void:
	_player_x = roundi(hero.position.x)
	_ticks += 1
	if _flash > 0:
		_flash -= 1
	queue_redraw()
	if ready_charge:
		return
	var grounded := absf(hero.position.y - FLOOR) <= 1.0 and absf(hero.velocity.y) <= 1.0
	_beat += 1
	if mode == Mode.WIND:
		center_x += _direction
		if center_x <= 54 or center_x >= 266:
			_direction *= -1
	var inside := absf(hero.position.x - center_x) <= float(RADIUS[mode])
	match mode:
		Mode.HARBOR:
			var braced := inside and grounded and absf(hero.velocity.x) < 35
			_build(braced, 1, HARBOR_HOLD)
		Mode.WIND:
			_build(inside, 1 if grounded else 2, WIND_HOLD)
			if region == 3 and _beat >= WIND_MIX_TICKS and not ready_charge:
				_advance()
		Mode.BEACON:
			if _beat <= BEACON_WAIT:
				progress = floori(_beat * 99.0 / BEACON_WAIT)
			elif inside and grounded:
				_charge()
			elif _beat >= BEACON_WAIT + BEACON_OPEN:
				_advance()


func _build(inside: bool, gain: int, required: int) -> void:
	# A quick dodge off the plate sheds a little progress instead of all of it.
	_hold = maxi(0, _hold + (gain if inside else -1))
	progress = floori(_hold * 100.0 / required)
	if _hold >= required:
		_charge()


func _charge() -> void:
	ready_charge = true
	progress = 100
	_flash = 18
	charged.emit()


func take_bonus(counter := false) -> int:
	if not ready_charge:
		return 0
	_advance()
	_flash = 0
	return COUNTER_BONUS if counter else NORMAL_BONUS


func _draw() -> void:
	var tint: Color = TINT[mode]
	if ready_charge:
		_stored(tint)
		return
	var w: int = RADIUS[mode]
	var x := center_x
	var pulse := 0.18 + 0.08 * sin(_ticks * 0.14)
	var open := mode == Mode.BEACON and _beat > BEACON_WAIT
	# Use the masonry band below the contact edge for information. The tall
	# weapon tells, landing shadows and dodge flashes stay in their own space.
	draw_rect(Rect2(x - w - 2, 141, w * 2 + 5, 17), Color("081129ed"))
	draw_rect(Rect2(x - w, 136, w * 2 + 1, 8), Color(tint, 0.44 if open else pulse))
	draw_rect(Rect2(x - w, FLOOR, w * 2 + 1, 2), PALE if open else tint)
	for side in [-1, 1]:
		var edge: int = x + w * side
		draw_rect(Rect2(edge, 135, 1, 19), tint)
		draw_rect(Rect2(edge - 1, 134, 3, 3), PALE)
		draw_rect(Rect2(edge - 1, 153, 3, 2), tint)
	draw_rect(Rect2(x - w + 3, 153, 2 * w - 5, 2), Color("314565"))
	var fill := floori((w - 3) * progress * 0.01)
	if fill > 0:
		draw_rect(Rect2(x - fill, 153, 2 * fill + 1, 2), tint)
	match mode:
		Mode.HARBOR:
			for i in 3:
				var cx := x - 9 + i * 9
				draw_rect(Rect2(cx - 2, 144, 5, 6), Color("355d69"))
				if _hold >= (i + 1) * 8:
					draw_rect(Rect2(cx - 1, 144, 3, 6), PALE)
				else:
					draw_rect(Rect2(cx - 1, 148, 3, 2), tint)
		Mode.WIND:
			for i in 3:
				var cx := x - 9 + 9 * i
				for dy in range(-3, 4):
					draw_rect(Rect2(cx - absi(dy) * _direction, 147 + dy, 2, 1), tint)
		Mode.BEACON:
			var offset := 4 + roundi((1.0 - progress * 0.01) * 15)
			for side in [-1, 1]:
				for dy in range(-3, 4):
					draw_rect(Rect2(x + (offset + absi(dy)) * side, 147 + dy, 2, 1), PALE)
			if open:
				draw_rect(Rect2(x - w + 2, 142, w * 2 - 3, 11), Color(tint, 0.46))
				_spark(x, 147, PALE)


func _stored(tint: Color) -> void:
	# Carry the filled sigil directly below its owner's feet until the next hit.
	var x := clampi(_player_x, 19, 301)
	draw_rect(Rect2(x - 18, 143, 37, 15), INK)
	for s in [-1, 1]:
		for i in 4:
			var dx: int = x + s * (8 + i * 3)
			draw_rect(Rect2(dx, 148 - i, 2, 5), tint if i < 3 else PALE)
		if _flash > 0:
			var flare: int = x + s * (28 - _flash)
			draw_rect(Rect2(flare, 147, 2, 5), Color(tint, _flash / 18.0))
	_spark(x, 150, PALE if _flash > 0 or _ticks % 48 < 24 else tint)


func _spark(x: int, y: int, tint: Color) -> void:
	for i in range(-5, 6):
		var w := maxi(0, 5 - 2 * absi(i))
		draw_rect(Rect2(x - w, y + i, 2 * w + 1, 1), tint)
