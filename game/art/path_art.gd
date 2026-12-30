extends Node2D
## The path is baked from the collision layout. All in-motion elements snap
## to whole pixels, including the three independent depth planes.
const Layout = preload("res://art/path_layout.gd")
const Painter = preload("res://art/path_painter.gd")
const MAX_MOTES := 48
const IVORY := Color("fffac7")
const GOLD := Color("ffb045")
const MINT := Color("75ffe0")
const DARK := Color("151127")
const TINT := [Color("ffed81"), Color("ff7641"), Color("cfbbff")]

var scroll := 0
var lit := 0
var _region := 0
var _layout: Layout
var _collected: Array[bool]
var _sky: Texture2D
var _ridge: Texture2D
var _terrain: Texture2D
var _light: Texture2D
var _clock := 0.0
var _ring := false
var _next := 0
var _pos := PackedVector2Array()
var _vel := PackedVector2Array()
var _life := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()


func build(layout: Layout, region: int, collected: Array[bool]) -> void:
	_region = region
	_layout = layout
	_collected = collected
	var sky := Painter.new(Painter.SKY_WIDTH, 180, 27)
	sky.sky(region)
	_sky = sky.tex()
	var ridge := Painter.new(Painter.RIDGE_WIDTH, 180, 68)
	ridge.ridge(region)
	_ridge = ridge.tex()
	var ground := Painter.new(Layout.WIDTH, 180, 16)
	ground.terrain(layout, region)
	_terrain = ground.tex()
	var img := Image.create(49, 49, false, Image.FORMAT_RGBA8)
	for i in 49:
		for j in 49:
			var d := Vector2(i - 24, j - 24).length() / 24
			img.set_pixel(i, j, Color(1, 1, 1, pow(maxf(0, 1 - d), 2)))
	_light = ImageTexture.create_from_image(img)
	_pos.resize(MAX_MOTES)
	_vel.resize(MAX_MOTES)
	_life.resize(MAX_MOTES)


func _emit(at: Vector2, velocity: Vector2, life: float) -> void:
	_pos[_next] = at
	_vel[_next] = velocity
	_life[_next] = life
	_next = (_next + 1) % MAX_MOTES


func dust(at: Vector2, count: int) -> void:
	for i in count:
		_emit(at - Vector2(0, 2), Vector2(_rng.randf_range(-31, 31), _rng.randf_range(-33, -16)), 0.25)


func burst(at: Vector2) -> void:
	for i in 21:
		var speed := Vector2.from_angle(TAU * i / 21) * _rng.randf_range(27, 71)
		_emit(at, speed - Vector2(0, 21), 0.48)


func ring() -> void:
	_ring = true
	burst(Vector2(Layout.BELL) - Vector2(0, 32))


func _process(delta: float) -> void:
	if not _terrain:
		return
	_clock += delta
	for i in MAX_MOTES:
		if _life[i] > 0:
			_life[i] -= delta
			_vel[i].y += 137.0 * delta
			_pos[i] += _vel[i] * delta
	queue_redraw()


func _star(at: Vector2i) -> void:
	var x := at.x
	var y := at.y + roundi(2 * sin(_clock * 3 + x))
	draw_texture(_light, Vector2(x - 24, y - 24), Color("ffb641b2"))
	for j in range(-8, 9):
		var w := maxi(0, 8 - 2 * absi(j))
		draw_rect(Rect2(x - w - 1, y + j, 2 * w + 3, 1), DARK)
		if absi(j) < 8:
			draw_rect(Rect2(x - w, y + j, 2 * w + 1, 1), GOLD)
	for j in range(-5, 6):
		var w := maxi(0, 5 - 2 * absi(j))
		draw_rect(Rect2(x - w, y + j, 2 * w + 1, 1), IVORY)
	for i in 3:
		var d := Vector2.from_angle(_clock * 1.5 + TAU * i / 3)
		var spark := Vector2(x, y) + (d * 12).round()
		draw_rect(Rect2(spark, Vector2.ONE), IVORY)


func _bell() -> void:
	var pos := Vector2(Layout.BELL) - Vector2(0, 32)
	draw_texture(_light, pos - Vector2(24, 24), Color("ffb640b5"))
	draw_rect(Rect2(pos.x - 7, pos.y - 7, 15, 15), DARK)
	draw_rect(Rect2(pos.x - 5, pos.y - 6, 11, 12), Color("d16535"))
	draw_rect(Rect2(pos.x - 4, pos.y - 6, 6, 11), GOLD)
	draw_rect(Rect2(pos.x - 3, pos.y - 5, 2, 7), IVORY)
	draw_rect(Rect2(pos.x - 9, pos.y + 4, 19, 3), GOLD)
	draw_rect(Rect2(pos.x - 9, pos.y + 7, 19, 1), IVORY)
	if not _ring:
		var y := pos.y - 15 + roundi(2 * sin(_clock * 3))
		for i in 4:
			draw_rect(Rect2(pos.x - 3 + i, y + i, 7 - 2 * i, 1), IVORY)


func _direction() -> void:
	for i in 3:
		var x := Layout.SPAN * i + 54
		var y := Layout.FLOOR - 13
		for j in range(-4, 5):
			draw_rect(Rect2(x - absi(j) - 1, y + j, 5, 1), DARK)
			draw_rect(Rect2(x - absi(j), y + j, 3, 1), MINT)


func _draw() -> void:
	if not _terrain:
		return
	var ratio := float(scroll) / (Layout.WIDTH - 320)
	draw_texture(_sky, Vector2(scroll - roundi(ratio * (Painter.SKY_WIDTH - 320)), 0))
	draw_texture(_ridge, Vector2(scroll - roundi(ratio * (Painter.RIDGE_WIDTH - 320)), 0), Color("ffffffb8"))
	for i in 30:
		var x := scroll + (i * 97) % 320 + roundi(5 * sin(i + _clock))
		var y := 30 + roundi(fposmod(i * 53 - _clock * (4 + i % 7), 119))
		var tint: Color = TINT[_region]
		tint.a = 0.43 + 0.33 * sin(_clock * 2 + i)
		draw_rect(Rect2(x, y, 1, 1), tint)
	draw_texture(_terrain, Vector2.ZERO)
	_direction()
	var lamp := Vector2(_layout.beacons[lit]) - Vector2(0, 22)
	draw_texture(_light, lamp - Vector2(24, 24), Color("34ffc999"))
	draw_rect(Rect2(lamp.x - 1, lamp.y - 4, 3, 9), MINT)
	draw_rect(Rect2(lamp.x - 2, lamp.y - 2, 5, 5), IVORY)
	for i in 3:
		var star := _layout.stars[i]
		if not _collected[i] and star.x >= scroll - 22 and star.x <= scroll + 342:
			_star(star)
	if scroll + 320 >= Layout.BELL.x - 44:
		_bell()
	for i in MAX_MOTES:
		if _life[i] > 0:
			var size := Vector2.ONE * (2 if _life[i] > 0.15 else 1)
			draw_rect(Rect2(_pos[i].round(), size), IVORY if i % 2 else GOLD)
