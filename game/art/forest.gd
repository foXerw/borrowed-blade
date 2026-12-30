extends Node2D

const Moonwood = preload("res://art/moonwood.gd")
const Trail = preload("res://art/trail.gd")
const Pixels = preload("res://art/pixels.gd")
const MAX_FX := 64
const LANTERNS := [Vector2(34, 92), Vector2(292, 90), Vector2(599, 82)]
var scroll := 0
var _sky: Texture2D
var _hills: Texture2D
var _trees: Texture2D
var _path: Texture2D
var _light: Texture2D
var _glow: Texture2D
var _clock := 0.0
var _bell: Vector2
var _chime := -1.0
var _next := 0
var _pos := PackedVector2Array()
var _vel := PackedVector2Array()
var _life := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()


func build(ledges: Array, width: int, bell: Vector2) -> void:
	_bell = bell
	_sky = Moonwood.sky()
	_hills = Moonwood.hills()
	_trees = Moonwood.trees()
	_path = Trail.make(ledges, width, bell)
	var p := Pixels.new(49, 49)
	for x in 49:
		for y in 49:
			var d := Vector2(x - 24, y - 24).length() / 24.0
			p.img.set_pixel(x, y, Color(1, 0.57, 0.12, 0.6 * pow(maxf(0, 1 - d), 2)))
	_light = p.tex()
	for x in 49:
		for y in 49:
			var a := p.img.get_pixel(x, y).a
			p.img.set_pixel(x, y, Color(0.12, 1.0, 0.81, a * 0.73))
	_glow = p.tex()
	_pos.resize(MAX_FX)
	_vel.resize(MAX_FX)
	_life.resize(MAX_FX)


func reset_trail() -> void:
	scroll = 0
	_chime = -1.0
	_life.fill(0.0)


func _mote(at: Vector2, force: Vector2, life: float) -> void:
	_pos[_next] = at
	_vel[_next] = force
	_life[_next] = life
	_next = (_next + 1) % MAX_FX


func dust(at: Vector2, count: int) -> void:
	for i in count:
		var speed := _rng.randf_range(16, 39) * (-1 if i % 2 else 1)
		_mote(at - Vector2(0, 1), Vector2(speed, _rng.randf_range(-31, -15)), 0.27)


func ring() -> void:
	_chime = 0.0
	for i in 36:
		var v := Vector2.from_angle(TAU * i / 36) * _rng.randf_range(29, 79)
		_mote(_bell - Vector2(0, 31), v - Vector2(0, 32), 0.67)


func _process(delta: float) -> void:
	_clock += delta
	if _chime >= 0:
		_chime += delta
	for i in MAX_FX:
		if _life[i] > 0.0:
			_life[i] -= delta
			_vel[i].y += 135.0 * delta
			_pos[i] += _vel[i] * delta
	queue_redraw()


func _box(x: int, y: int, w: int, h: int, col: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(col))


func _lantern(at: Vector2) -> void:
	var x := int(at.x)
	var y := int(at.y)
	_box(x, 28, 1, y - 31, "151327")
	_box(x - 4, y - 5, 9, 11, "301a29")
	_box(x - 2, y - 6, 5, 15, "924034")
	_box(x - 3, y - 3, 7, 8, "ff9435")
	_box(x - 2, y - 2, 5, 6, "ffd758")
	_box(x - 1, y - 1, 3, 4, "fffad2")
	_box(x - 4, y - 5, 9, 1, "f3af57")
	draw_texture(_light, at - Vector2(24, 24), Color(1, 1, 1, 0.83 + sin(_clock * 4 + x) * 0.14))


func _draw_bell() -> void:
	var x := int(_bell.x)
	var y := int(_bell.y) - 34
	if _chime >= 0.0:
		x += roundi(5 * sin(15 * _chime) * exp(-1.4 * _chime))
		draw_texture(_light, Vector2(x - 24, y - 24))
	_box(x - 2, y - 7, 5, 17, "e09049")
	_box(x - 6, y - 5, 13, 11, "753e39")
	_box(x - 4, y - 6, 9, 12, "d57935")
	_box(x - 2, y - 5, 6, 10, "ffa83b")
	_box(x - 3, y - 3, 2, 7, "ffe48a")
	_box(x - 7, y + 4, 15, 3, "be7035")
	_box(x - 8, y + 6, 17, 1, "ffefa6")
	if _chime < 0.0:
		var offset := roundi(sin(_clock * 3) * 2)
		for i in 4:
			_box(x - 3 + i, y - 22 + offset + i, 7 - i * 2, 1, "fff2ac")


func _draw() -> void:
	if not _path:
		return
	draw_texture(_sky, Vector2(roundf(scroll * 0.91), 0))
	draw_texture(_hills, Vector2(roundf(scroll * 0.72), 0))
	draw_texture(_trees, Vector2(roundf(scroll * 0.41), 0))
	draw_texture(_path, Vector2.ZERO)
	for at in Trail.MUSHROOMS:
		var pulse := 0.71 + sin(at.x + _clock * 2) * 0.18
		draw_texture(_glow, Vector2(at) - Vector2(24, 34), Color(1, 1, 1, pulse))
	for at in LANTERNS:
		_lantern(at)
	_draw_bell()
	for i in 53:
		var x := (i * 131 + 11) % 341 - 10
		var y := (i * i * 17 + i * 37) % 114 + 25
		var a := sin(_clock * 1.8 + i * 2.73)
		var pos := Vector2(scroll + x + 5 * sin(_clock * 0.63 + i), y + a * 3).round()
		draw_rect(Rect2(pos, Vector2.ONE), Color(1, 0.93, 0.5, 0.5 + a * 0.46))
	for i in MAX_FX:
		if _life[i] > 0:
			draw_rect(Rect2(_pos[i].round(), Vector2.ONE * (2 if _life[i] > 0.14 else 1)), Color("ffdf93"))
