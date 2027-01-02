extends Node2D
## Bounded pools keep bloodless hit sparks, numbers and echoes off the allocation path.
const Type = preload("res://ui/pixel_type.gd")
const HeroSprite = preload("res://actors/player/hero_sprite.gd")
const CAP := 96
var font := Type.new()
var _cursor := 0
var _points := PackedVector2Array()
var _speed := PackedVector2Array()
var _color := PackedColorArray()
var _life := PackedFloat32Array()
var _burst := Vector2.ZERO
var _size := 0.0
var _flare := 0.0
var _shelter := 0.0
var _origin := Vector2.ZERO
var _numbers: Array[Dictionary] = []
var _ghosts: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var kick := 0.0
var direction := 1
var age := 0.0
var _echo: Texture2D


func _ready() -> void:
	_echo = HeroSprite.dash_echo()
	_points.resize(CAP)
	_speed.resize(CAP)
	_color.resize(CAP)
	_life.resize(CAP)


func clear() -> void:
	_life.fill(0)
	_numbers.clear()
	_ghosts.clear()
	_flare = 0
	_shelter = 0
	kick = 0


func echo(at: Vector2, facing: int) -> void:
	_ghosts.append({"at": at, "dir": facing, "t": 0.16})


func dust(at: Vector2, count: int) -> void:
	for i in count:
		_points[_cursor] = at - Vector2(0, 1)
		_speed[_cursor] = Vector2(_rng.randf_range(-45, 45), _rng.randf_range(-46, -17))
		_life[_cursor] = _rng.randf_range(0.08, 0.2)
		_color[_cursor] = Color("c0cec8")
		_cursor = (_cursor + 1) % CAP


func burst(at: Vector2, dir: int, damage: int, power: int, hurt := false) -> void:
	_burst = at
	_flare = 0.12
	_size = 9 + power * 4
	kick = 1.0 + 0.65 * power
	direction = dir
	age = 0
	var ink := Color("ff674e") if hurt else Color("ffbc3d")
	if power == 3:
		ink = Color("7bffff")
	if damage:
		var x := clampf(at.x + dir * 6, 10, 293)
		_numbers.append({"at": Vector2(x, at.y - 29), "t": 0.54, "num": str(damage),
				"ink": ink if hurt or power >= 2 else Color("fffbce"), "dx": dir})
	for i in range(11 + 8 * power):
		var a := _rng.randf_range(-2, 1.1) if i % 3 else _rng.randf_range(0, TAU)
		var v := Vector2.from_angle(a) * _rng.randf_range(45, 128 + 28 * power)
		_points[_cursor] = at
		_speed[_cursor] = Vector2(v.x * dir, v.y - 24)
		_life[_cursor] = _rng.randf_range(0.14, 0.36)
		_color[_cursor] = ink if i % 3 else Color("ffffd5")
		_cursor = (_cursor + 1) % CAP


func shelter(at: Vector2) -> void:
	_shelter = 0.4
	_origin = at.round() - Vector2(0,16)


func step(dt: float, amount: int) -> Vector2:
	_shelter = maxf(0, _shelter-dt)
	age += dt
	kick = maxf(0, kick - dt * 15)
	_flare = maxf(0, _flare - dt)
	for i in CAP:
		if _life[i] > 0:
			_life[i] -= dt
			_points[i] += _speed[i] * dt
			_speed[i].y += 260.0 * dt
	for items in [_numbers, _ghosts]:
		for item in items:
			item.t -= dt
		while not items.is_empty() and items[0].t <= 0:
			items.pop_front()
	queue_redraw()
	if amount == 0:
		return Vector2.ZERO
	return (Vector2(direction * cos(age * 152), 0.58 * sin(age * 210)) * kick * amount * 0.72).round()


func _draw() -> void:
	if _shelter>0:
		var t:=1.0-_shelter/0.4
		var c:=Color("ffce65")
		c.a=1.0-t*t
		for i in 12:
			var a:=TAU*i/12
			var r:=17+floori(t*t*(10+i%3*6))
			draw_arc(_origin,r,a+t,a+t+0.46*(1.0-t),5,c,2)
			var p:=(_origin+Vector2.from_angle(a)*r-Vector2(0,8*t)).round()
			draw_rect(Rect2(p,Vector2(2,2)),c)
	for ghost in _ghosts:
		var at: Vector2 = ghost.at
		var ink := Color(0.25, 1, 0.94, ghost.t * 2.6)
		draw_set_transform(at.round(), 0, Vector2(ghost.dir, 1))
		draw_texture(_echo, Vector2(-7, -22), Color(1, 1, 1, ghost.t * 3.4))
		draw_set_transform(Vector2.ZERO)
		for i in 3:
			var head := at - Vector2(0, 16 - i * 5)
			draw_line(head, head - Vector2((17 - i * 4) * ghost.dir, 0), ink, 1)
	for i in CAP:
		if _life[i] > 0:
			draw_line(_points[i].round(), (_points[i] - _speed[i] * _life[i] * 0.14).round(), _color[i], 1)
	if _flare > 0:
		for i in 8:
			var v := Vector2.from_angle(i * PI / 4 - 0.39)
			var extent := _size * (_flare / 0.12) * (1.7 if i % 2 == 0 else 0.9)
			draw_colored_polygon(PackedVector2Array([_burst - v.orthogonal() * 2, _burst + v * extent,
					_burst + v.orthogonal() * 2]), Color("ffffbf"))
	for num in _numbers:
		var t: float = 0.54 - num.t
		var x := clampi(roundi(num.at.x + num.dx * t * 13), 1, 306)
		var y := roundi(num.at.y - sin(t * 4.5) * 17)
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			font.write(self, num.num, x + offset.x, y + offset.y, Color("160c24"))
		font.write(self, num.num, x, y, num.ink)
