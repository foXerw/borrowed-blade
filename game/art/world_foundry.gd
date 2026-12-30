extends "res://art/world_canvas.gd"
## An iron beast suspended over an ore crucible, pouring the steel of the keep.
const METAL := 0x24192b
const IRON := 0x120f20
const HEAT := 0xffad47
const FLOW := [Vector2i(66, 62), Vector2i(160, 72), Vector2i(254, 62)]


func paint() -> void:
	gradient(0, 76, 0x1c1329, 0xad3d35)
	gradient(76, 120, 0xad3d35, 0xf8903b)
	gradient(120, FLOOR, 0x642132, 0x25142b)
	for x in range(0, 337, 14):
		var y := rand(10, 61)
		var w := rand(5, 11)
		box(x, y, w, 112 - y, 0x682937)
		for j in range(y + 3, 108, 15):
			box(x - 2, j, w + 4, 3, 0x582238)
			box(x + 2, j + 5, 1, 5, 0xb95439)
		for i in range(5):
			oval(x + i * 5, y - i * 5, 4 + i, 4 + i, 0x482137)
	for y in [48, 81, 95]:
		_gantry(0, 319, y, 0x482033)
	for s in [-1, 1]:
		_sluice(s)
	for at in FLOW:
		_torrent(at.x, at.y, 8 if at.x == 160 else 3)
	_maw()
	_crucible()
	for x in range(0, 326, 6):
		box(x, rand(121, 126), 5, 1, 0x993339)
		oval(x, 134, 12, rand(3, 8), 0x180f23)
	haze(82, 0x20142b, 0.84)
	for s in [-1, 1]:
		var x: int = 160 + 149 * s
		chain(x - s * 49, 0, x, 106, 0x24162b, 0xa04430)
		chain(x - s * 20, 24, x - s * 20, 92, IRON, 0x9e4531)
		_gear(x - s * 20, 95, 13)
		_pipe(x, s)
	for x in range(0, 321, 19):
		box(x - 2, 114, 4, 26, IRON)
		box(x - 3, 114, 6, 2, 0x542739)
		box(x - 2, 117, 1, 16, 0x402135)
	box(0, 118, 320, 3, IRON)
	box(0, 118, 320, 1, 0x593040)
	paving(IRON, 0x70515b, 0xeab477, 0x995336, 0xf4782c)
	for x in range(20, 321, 40):
		box(x - 7, 148, 15, 11, IRON)
		for j in range(-5, 6, 3):
			box(x + j, 149, 2, 9, 0x812d27)
			box(x + j, 152, 2, 5, 0xc54e28)
			box(x + j, 155, 2, 2, 0xfc8f3c)


func _gantry(start: int, end: int, y: int, col: int) -> void:
	box(start, y, end - start, 3, col)
	box(start, y - 5, end - start, 1, col)
	for i in range(start, end, 10):
		box(i, y - 5, 1, 6, col)
		line(i, y + 2, i + 5, y + 8, col)
		line(i + 5, y + 8, i + 10, y + 2, col)


func _gear(x: int, y: int, r: int) -> void:
	oval(x, y, r, r, IRON)
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12)
		box(x + roundi(r * d.x) - 2, y + roundi(r * d.y) - 2, 5, 5, IRON)
	ring(x, y, r - 2, 0x74323a)
	for i in 6:
		var d := Vector2.from_angle(TAU * i / 6)
		line(x, y, x + roundi((r - 3) * d.x), y + roundi((r - 3) * d.y), 0x532336, 2)
	oval(x, y, 5, 5, IRON)
	ring(x, y, 4, 0xb45635)
	gem(x, y, 2, 2, 0x803a38)


func _pipe(x: int, s: int) -> void:
	box(x - 12, 0, 25, FLOOR, IRON)
	box(x - 9, 0, 17, FLOOR, 0x322037)
	box(x - 7 * s, 0, 2, FLOOR, 0x6a3038)
	box(x + 4 * s, 0, 3, FLOOR, METAL)
	for y in [41, 67, 114, 129]:
		box(x - 14, y, 29, 8, IRON)
		box(x - 13, y + 1, 27, 4, 0x552937)
		box(x - 13, y + 5, 27, 1, 0x8a3835)
		for dx in range(-10, 11, 5):
			box(x + dx, y + 2, 2, 2, METAL)
			dot(x + dx, y + 3, 0xb45834)
	box(x - 5, 81, 11, 26, IRON)
	for y in range(83, 104, 5):
		box(x - 3, y, 7, 3, 0x9d3228)
		box(x - 2, y + 1, 5, 2, 0xff8132)


func _sluice(s: int) -> void:
	var x := 160 + 94 * s
	box(x - 15, 0, 31, 60, METAL)
	box(x - 13, 0, 26, 57, 0x442134)
	for i in range(-11, 12, 5):
		box(x + i, 0, 3, 49, METAL)
	for i in range(5):
		box(x - 18 + 2 * i, 47 + i * 3, 37 - 4 * i, 4, METAL)
		box(x - 17 + 2 * i, 49 + i * 3, 35 - 4 * i, 1, 0x893436)
	_gear(x + s * 10, 35, 10)
	chain(x - s * 16, 0, x - s * 43, 103, METAL, 0xbf4b32)
	chain(x - s * 24, 6, x - s * 66, 99, 0x422037, 0xa04231)


func _torrent(x: int, y: int, w: int) -> void:
	box(x - w, y, w * 2 + 1, 120 - y, 0xe34b26)
	box(x - w + 1, y, w * 2 - 1, 118 - y, 0xfc7c27)
	box(x - w + 2, y, w, 116 - y, HEAT)
	for j in 15:
		var x1 := x + rand(-w + 1, w - 1)
		box(x1, y + rand(0, 32), 1, rand(2, 13), 0xef5b25 if j % 2 else 0xffcb59)
	glow(x, y + 14, 35, 0xff9733, 0.56)


func _maw() -> void:
	# Broad flared horns cast into the iron frame.
	for s in [-1, 1]:
		chain(160 + s * 47, 0, 160 + s * 21, 52, IRON, 0xa04b35)
		for i in 25:
			var x: int = 160 + s * (23 + i)
			var y := 50 - roundi(i * i * 0.048)
			var h := 20 - roundi(i * 0.79)
			box(x, y, 1, h, IRON)
			box(x, y + h - 1, 1, 2, 0x984132)
			if h > 4:
				box(x, y + h - 4, 1, 2, 0x6b2d37)
			if i % 6 == 0:
				box(x, y + 1, 1, h, 0x713134)
	box(130, 0, 61, 55, IRON)
	for i in range(-29, 30):
		var a := absi(i)
		var h := 73 - maxi(0, a - 14)
		box(160 + i, 31, 1, h - 31, METAL)
		box(160 + i, h - 2, 1, 2, 0xb1452d)
		box(160 + i, h - 1, 1, 1, 0xfd7a28)
		box(160 + i, 32 + int(a * 0.3), 1, 2, 0x823637)
		box(160 + i, 38 + int(a * 0.3), 1, 3, IRON)
	for s in [-1, 1]:
		for i in range(6, 24):
			var y := 60 - roundi(i * 0.46)
			var x: int = 160 + i * s
			box(x, y - 1, 1, 8, IRON)
			box(x, y, 1, 5, 0xc24327)
			if i < 20:
				box(x, y + 1, 1, 3, HEAT)
				dot(x, y + 1, 0xffe090)
			dot(x, y - 3, 0xaa4634)
		glow(160 + s * 13, 55, 15, 0xff7727, 0.37)
	gem(160, 40, 7, 12, IRON)
	gem(160, 40, 5, 9, 0xab432c)
	gem(160, 40, 3, 7, 0x5c2632)
	gem(160, 40, 1, 4, HEAT)
	oval(160, 72, 12, 8, IRON)
	oval(160, 72, 10, 6, 0xfa5924)
	oval(160, 72, 8, 4, HEAT)
	oval(160, 72, 5, 3, 0xffea88)
	box(152, 73, 17, 9, 0xff902b)
	box(154, 73, 10, 8, 0xffcf56)
	box(156, 73, 7, 5, 0xffea88)


func _crucible() -> void:
	for i in 16:
		box(128 + i, 98 + i, 65 - i * 2, 1, IRON if i % 5 else 0x7f3034)
	box(122, 95, 77, 7, METAL)
	box(123, 96, 75, 1, 0xeb6230)
	oval(160, 95, 37, 3, 0xef5a28)
	oval(160, 94, 29, 2, 0xffb441)
	for x in range(126, 198, 6):
		box(x, 99, 2, 2, 0x8c342c)
	for x in range(106, 220, 36):
		box(x, 98, 5, 25, 0x2f1e2e)
	_gantry(60, 260, 110, 0x2f1e2e)
	for i in 22:
		var x := 160 + rand(-21, 21)
		box(x, rand(86, 94), 1, rand(1, 4), HEAT)
