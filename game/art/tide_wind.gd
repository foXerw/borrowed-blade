extends "res://art/world_canvas.gd"
## A string of hanging mills on the windward face of the gorge.
const SPINDLE := Vector2i(176, 60)
const DARK := 0x0d1d31
const STONE := 0x224255
const GREEN := 0x438479
const BLADES := 20
const SIZE := 75
static var _frames: Array[Texture2D] = []


func paint() -> void:
	gradient(0, 83, 0x234468, 0x83d5bf)
	gradient(83, FLOOR, 0x83d5bf, 0xe3e9b9)
	for i in 28:
		var x := rand(-20, 319)
		var y := rand(37, 92)
		var w := rand(5, 22)
		var c := 0x98cfbf if i % 3 else 0xc9e3c2
		oval(x, y, w, rand(2, 7), c)
		oval(x + 12, y + 2, w + 8, 2, c)
		box(x - w - 23, y + 3, 2 * w + 56, 1, c)
	for i in range(-10, 327, 18):
		var y := rand(44, 82)
		gem(i, y + 57, rand(9, 26), 57, 0x61a59f)
		box(i - 3, y + 4, 6, 38, 0x6eb3a6)
	for i in 24:
		box(rand(-24, 300), rand(65, 100), rand(18, 74), 1, 0x9cc8b7)
	for x in [20, 76, 99, 244, 285]:
		var y := rand(49, 75)
		_rock(x, y, rand(5, 14), 0x3c7f81, 0x61a175)
		if x % 2 == 0:
			_mill(x, y, 4, 0x35627a)
			_rotor(x, y - 16, 12, 0.37)
	for x in range(53, 270):
		var y := 79 + roundi(14 * cos(x * 0.043))
		dot(x, y, STONE)
		dot(x, y + 5, 0x325869)
		if x % 15 == 0:
			box(x, y, 1, 6, STONE)
			gem(x, y + 7, 1, 3, 0xb76e52)
	_rock(177, 99, 34, STONE, GREEN)
	_mill(SPINDLE.x, 100, 10, 0x254960)
	for i in range(0, 320, 7):
		var y := 118 + roundi(6 * sin(0.057 * i))
		oval(i, y + 9, rand(12, 26), rand(6, 14), 0x98c4b0)
	for x in [6, 35, 287, 312]:
		_rock(x, rand(31, 62), 17, STONE, GREEN)
	for x in [53, 269]:
		box(x - 1, 58, 3, 49, STONE)
		gem(x, 60, 3, 7, 0x433441)
		gem(x, 60, 1, 4, 0xf6c56f)
		_rock(x, 96, 12, STONE, GREEN)
	haze(76, 0x0e2537, 0.92)
	for s in [1, -1]:
		var x := 4 if s == 1 else 315
		for j in 9:
			var xx: int = x + s * rand(-12, 20)
			var top := rand(87, 116)
			box(xx - 11, top, 21, 55, DARK)
			box(xx - 9, top, 6, 55, STONE)
			box(xx - 9, top - 1, 18, 3, 0x31605a)
		box(x - 4, 13, 9, 116, DARK)
		box(x, 18, 2, 93, 0x644948)
		for i in 72:
			var xx: int = x + s * i
			var y := 24 + roundi(19 * sin(0.049 * i))
			box(xx, y, 1, 2, DARK)
			if i % 11 < 9:
				var h := 11 - 2 * absi((i % 11) - 4)
				box(xx, y + 2, 1, h, 0xc65547 if i % 22 < 11 else 0xd7b161)
				dot(xx, y + 2, 0xffda88)
	for x in range(5, 320, 18):
		box(x - 1, 122, 4, 17, DARK)
		box(x - 2, 121, 6, 3, 0x253e4a)
		line(x + 2, 126, x + 15, 136, DARK, 2)
	box(0, 125, 320, 2, DARK)
	paving(0x102133, 0x42686b, 0xe2eab0, 0x896145, 0x67b295)
	for i in 54:
		var x := rand(0, 319)
		for j in rand(1, 7):
			box(x + j, FLOOR, 1, rand(2, 5), 0x35745c)
			box(x + j, FLOOR, 1, rand(1, 2), 0x99c87e)
		if i % 3 == 0:
			line(x, FLOOR, x + 3, FLOOR - 3, 0x80bd71)
	# Cache one quarter of a turn. Identical sails repeat at 90 degrees.
	if _frames.is_empty():
		for i in BLADES:
			var blade := new(SIZE, SIZE)
			blade._rotor(37, 37, 35, i * PI * 0.5 / BLADES)
			_frames.append(blade.tex())


func _rock(x: int, y: int, w: int, shade: int, green: int) -> void:
	for j in range(-w, w + 1):
		var h := roundi((w - absi(j)) * 1.7) + rand(8, 16)
		var top := y + roundi(3 * cos(j * 0.24))
		box(x + j, top, 1, h, shade)
		if j % 4 in [0, 1]:
			box(x + j, top + 3, 1, h - 5, blend(shade, DARK, 0.23))
		box(x + j, top, 1, rand(2, 6), green)
		dot(x + j, top, 0x81c588)
	for i in 4:
		var sx := x + rand(-w, w)
		var bottom := y + rand(w + 6, w * 2 + 6)
		box(sx, y + 3, 1, bottom - y - 3, GREEN)
		box(sx, bottom - 1, 2, 3, GREEN)


func _mill(x: int, y: int, w: int, c: int) -> void:
	var top := y - w * 4
	for j in range(w * 4):
		var radius := floori(w * 0.76 + j * 0.16)
		box(x - radius, top + j, radius * 2 + 1, 1, c)
		box(x - radius, top + j, radius, 1, 0x887065)
		dot(x - radius, top + j, 0xd4a273)
	gem(x, top, w + 5, w + 2, 0x85424b)
	box(x - w - 5, top, 2 * w + 11, 3, 0x452e45)
	for i in range(8, w * 4 - 2, 9):
		box(x - 3, top + i, 3, 5, DARK)
		box(x - 2, top + i + 1, 2, 3, 0xf3b85c)


func _rotor(x: int, y: int, r: int, angle: float) -> void:
	for i in 4:
		var d := Vector2.from_angle(angle + i * PI * 0.5)
		var n := d.orthogonal()
		var width := maxi(2, roundi(r * 0.2))
		for k in range(width + 1):
			var a := Vector2i((d * (0.31 * r + k) + n * k).round())
			var b := Vector2i((d * (r - 1) + n * k).round())
			var tint := 0xf0cd8c if k >= 2 else 0x663c42
			if k == width:
				tint = 0xab604b
			line(x + a.x, y + a.y, x + b.x, y + b.y, tint, 2)
		for j in [0.6, 0.84]:
			var a := Vector2i((d * (r * j)).round())
			var b := Vector2i((d * (r * j) + n * width).round())
			line(x + a.x, y + a.y, x + b.x, y + b.y, 0xb74d3d, 2)
		line(x, y, x + roundi(d.x * r), y + roundi(d.y * r), DARK, 2)
	var size := maxi(2, roundi(r / 7.0))
	oval(x, y, size, size, DARK)
	ring(x, y, size - 1, 0xc48a4b)
	gem(x, y, 1, 2, 0xffcd7c)


static func animate(scene: Node2D, _light: Texture2D, t: float) -> void:
	if not _frames.is_empty():
		scene.draw_texture(_frames[int(t * 9) % BLADES], Vector2(SPINDLE) - Vector2(37, 37))
	for i in 25:
		var x := roundi(fposmod(t * (26 + i % 7 * 5) + 99 * i, 344.0)) - 12
		var y := (i * 39) % 79 + 29 + roundi(4 * sin(i + t * 2))
		if i % 4:
			scene.draw_rect(Rect2(x, y, 7 + i % 8, 1), Color("d2f7dd52"))
		else:
			scene.draw_rect(Rect2(x, y, 3, 2), Color("ebd687"))
			scene.draw_rect(Rect2(x + 2, y - 1, 2, 1), Color("ebb468"))
