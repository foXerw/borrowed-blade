extends Node2D
## Hand-built night courtyard, baked into a single texture before combat.
const Moonwood = preload("res://art/moonwood.gd")
const Pixels = preload("res://art/pixels.gd")
const Trail = preload("res://art/trail.gd")
const COAL := 0x0b1429
const STONE := 0x24374a
var _plate: Texture2D
var _light: Texture2D
var _time := 0.0
var hero: CharacterBody2D
var foe: Node2D


func _ready() -> void:
	var p := Pixels.new(320, 180, 814)
	p.img.blit_rect(Moonwood.sky().get_image(), Rect2i(30, 0, 320, 180), Vector2i.ZERO)
	var hills := Moonwood.hills().get_image()
	p.img.blend_rect(hills, Rect2i(61, 0, 320, 180), Vector2i.ZERO)
	for x in range(0, 320, 6):
		var h := 116 - roundi(0.28 * absf(x - 160)) + p.rand(-7, 8)
		Moonwood._pine(p, x, 139, 139 - h, 0x132e46)
	for x in range(0, 320, 17):
		p.box(x, 121, 6, 19, COAL)
		p.box(x - 1, 121, 8, 2, STONE)
		p.box(x + 1, 124, 2, 13, STONE)
	p.box(0, 119, 320, 5, COAL)
	p.box(0, 119, 320, 1, 0x446378)
	for x in [10, 310]:
		var s := 1 if x == 10 else -1
		_gate(p, x, s)
		Trail._ferns(p, x + s * 7, 139)
	for x in [42, 277]:
		p.box(x - 4, 104, 9, 34, COAL)
		p.box(x - 3, 104, 2, 31, 0x4c4751)
		for i in 5:
			p.box(x - 5 - i, 108 - i, 11 + 2 * i, 1, 0xa45a39 if i % 2 == 0 else 0x431e30)
		p.box(x - 10, 102, 21, 2, 0xffb244)
		p.box(x - 5, 117, 11, 2, 0xdc914d)
	p.box(0, 139, 320, 41, COAL)
	for i in range(-12, 338, 22):
		p.box(i, 139, 21, 6, 0x476776)
		p.box(i, 139, 21, 1, 0xbcd3bb)
		p.box(i, 140, 21, 1, 0x7eaca9)
		p.box(i, 144, 21, 1, 0x2c4558)
		p.box(i + 3, 142, p.rand(2, 8), 1, 0x345165)
		p.box(i - 8, 146, 21, 14, 0x19293d)
		p.box(i - 8, 146, 21, 1, 0x324b5a)
		p.box(i, 151, 5, 5, 0x273e50)
		p.dot(i + 2, 153, 0x7b938f)
	for x in [49, 105, 160, 215, 271]:
		p.box(x - 27, 153, 55, 1, 0x635245)
		for i in 6:
			p.box(x - i, 148 + i, 2 * i + 1, 11 - 2 * i, 0xb97a47 if i == 5 else COAL)
		for i in 3:
			p.box(x - i, 151 + i, 2 * i + 1, 7 - 2 * i, 0x60ded2)
	_plate = p.tex()
	var light := Pixels.new(61, 61)
	for x in 61:
		for y in 61:
			var d := Vector2(x - 30, y - 30).length() / 30
			light.img.set_pixel(x, y, Color(1, 0.39, 0.04, 0.62 * pow(maxf(0, 1 - d), 1.6)))
	_light = light.tex()


func _gate(p: Pixels, x: int, s: int) -> void:
	for i in 14:
		Trail._leaves(p, x + s * p.rand(0, 75), p.rand(4, 39), p.rand(9, 24), 0x11283a)
	for i in 13:
		Trail._leaves(p, x + s * p.rand(0, 88), p.rand(-6, 28), p.rand(9, 17), COAL)
	p.box(x - 10, 0, 21, 139, COAL)
	p.box(x - 7, 0, 14, 139, STONE)
	p.box(x - 5, 0, 3, 139, 0x111c2b)
	for h in [58, 65, 100, 128]:
		p.box(x - 13, h, 27, 5, COAL)
		p.box(x - 12, h + 1, 25, 1, 0x915739)
	p.line(x, 80, x + 47 * s, 34, COAL, 5)
	p.box(x + 1 if s == 1 else x - 60, 31, 61, 5, COAL)
	# Torn ceremonial banners, each with a pierced diamond.
	var mid := x + 30 * s
	for i in range(-10, 11):
		var height := 42 + absi(i) - p.rand(0, 4)
		p.box(mid + i, 36, 1, height, 0x812038 if i % 6 else 0x671d39)
		p.dot(mid + i, height + 32, 0xc79150)
		if absi(i) == 9:
			p.box(mid + i, 36, 1, height - 3, 0xd28947)
	for size in [6, 3]:
		for i in range(-size, size + 1):
			p.dot(mid + i, 52 + absi(i), 0xffbe5c)
			p.dot(mid + i, 64 - absi(i), 0xffbe5c)
	p.box(mid, 47, 1, 22, 0xe9974c)
	p.box(mid - 11, 36, 23, 2, 0xe9974c)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_texture(_plate, Vector2.ZERO)
	for x in [42, 277]:
		var t: float = _time * 11 + x
		draw_texture(_light, Vector2(x - 30, 67), Color(1, 1, 1, 0.88 + sin(t) * 0.12))
		for i in range(-6, 7):
			var h := roundi((11 - absi(i)) * (1.0 + 0.34 * sin(t + i * 0.82)))
			draw_rect(Rect2(x + i, 102 - h, 1, h), Color("ff6923"))
			draw_rect(Rect2(x + i, 102 - h * 0.6, 1, h * 0.6), Color("ffdf66"))
		for i in 8:
			var age := fmod(t + i * 5, 25.0)
			draw_rect(Rect2(x + sin(i * 7 + t * 0.34) * 8, 98 - age, 1, 1), Color("ffe293"))
	for i in 36:
		var at := Vector2((i * 107) % 320, (i * 43) % 87 + 37)
		at += Vector2(4 * cos(i + _time), 3 * sin(i + _time))
		draw_rect(Rect2(at.round(), Vector2.ONE), Color(1, 0.9, 0.44, 0.45 + 0.4 * sin(_time * 2 + i)))
	for actor in [hero, foe]:
		if is_instance_valid(actor) and actor.visible:
			var w := clampf(13 - (139 - actor.position.y) * 0.18, 4, 13)
			draw_rect(Rect2(actor.position.x - w, 137, w * 2, 3), Color("070816aa"))
