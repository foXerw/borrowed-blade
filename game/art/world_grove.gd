extends "res://art/world_canvas.gd"
## The bell trees mark the old crossing to the castle.
const Moonwood = preload("res://art/moonwood.gd")
const Trail = preload("res://art/trail.gd")
const BIRCH := 0x09162a
const BELLS := [Vector2i(38, 78), Vector2i(74, 53), Vector2i(257, 57), Vector2i(287, 83)]


func paint() -> void:
	gradient(0, 59, 0x131935, 0x356582)
	gradient(59, 108, 0x356582, 0x98d4bd)
	stars(160, 0x6dabbc, 0xc0f3d8)
	_moon(145, 55)
	for i in 58:
		var y := rand(56, 96)
		var x := rand(13, 270)
		if y < 69 and absi(x - 131) < 45:
			continue
		box(x, y, rand(8, 34), 1, 0x639bad if y < 70 else 0x9dd1c3)
		if i % 4 == 0:
			box(x + 6, y - 1, 9, 1, 0x9dd1c3)
	for x in range(0, 320, 3):
		var y := 88 + roundi(5 * cos(x * 0.095)) + rand(-2, 2)
		Moonwood._pine(self, x, 107, 107 - y, 0x4a8ca1)
		box(x, y + 8, 3, 11, 0x4a8ca1)
	_castle()
	# A thin silver reflection opens the shadowed forest behind the fighters.
	gradient(105, FLOOR, 0x366e80, 0x143449)
	for i in 128:
		var y := rand(105, FLOOR)
		var d := 9 + (y - 105)
		box(rand(145 - d, 145 + d), y, rand(2, 14), 1, 0x709b9a if i % 3 else 0xa2cead)
	for side in [-1, 1]:
		var origin := 0 if side == 1 else 319
		for layer in 2:
			var col := 0x16425a if layer == 0 else 0x0e2b42
			var reach := 129 - layer * 20
			for i in range(0, reach, 3):
				var x: int = origin + side * i
				var top := 54 + roundi(i * 0.4) + layer * 13 + rand(-9, 9)
				var bottom := 110 + layer * 9
				Moonwood._pine(self, x, bottom, maxi(7, bottom - top), col)
				box(x, mini(top + 22, bottom - 4), 4, maxi(4, bottom - top - 22), col)
				box(x, bottom, rand(4, 20), rand(1, 4), col)
	haze(84, 0x10223b, 0.8)
	for side in [-1, 1]:
		_tree(1 if side == 1 else 318, side)
	for at in BELLS:
		_bell(at.x, at.y)
	for x in range(0, 328, 5):
		var h := rand(1, 6) + maxi(0, absi(x - 160) - 108) / 3
		box(x, FLOOR - int(h), 5, int(h), BIRCH)
		line(x, FLOOR, x + rand(-6, 6), FLOOR - int(h) - 3, BIRCH, 2)
	for x in [9, 21, 45, 274, 297, 313]:
		Trail._ferns(self, x, FLOOR)
	for x in [22, 294]:
		glow(x, 130, 16, 0x31c8b6, 0.39)
		Trail._mushrooms(self, x, FLOOR)
	paving(0x0a1528, 0x3f6471, 0xb6e4cd, 0x996743, 0x52c6b3)
	for i in 25:
		var x := rand(0, 316)
		for j in rand(2, 12):
			box(x + j, 139, 1, rand(2, 5), 0x235657)
			box(x + j, 139, 1, rand(1, 3), 0x438a79)
			dot(x + j, 139, 0x99d4a0)
		if i % 4 == 0:
			_ivy(x, 142, rand(148, 162))


func _moon(x: int, y: int) -> void:
	glow(x, y, 76, 0x73ffe4, 0.97)
	ring(x, y, 36, 0x58a39e, 4)
	ring(x, y, 40, 0x4e8795, 9)
	oval(x, y, 25, 25, 0x95f0ce)
	oval(x, y - 1, 24, 24, 0xfff8c9)
	for i in 42:
		var dx := rand(-20, 20)
		var dy := rand(-20, 20)
		if dx * dx + dy * dy < 354:
			oval(x + dx, y + dy, rand(1, 4), rand(1, 2), 0xe2f3c5 if i % 3 else 0xf2f7c4)
	for at in [Vector2i(116, 63), Vector2i(126, 57), Vector2i(129, 66), Vector2i(133, 61)]:
		line(at.x - 2, at.y - 1, at.x, at.y, 0x254865)
		line(at.x, at.y, at.x + 2, at.y - 2, 0x254865)


func _castle() -> void:
	for x in range(75, 261, 16):
		box(x, 89, 3, 18, 0x28556b)
		for side in [-1, 1]:
			line(x + 1, 96, x + 1 + side * 6, 90, 0x28556b, 2)
	box(61, 87, 228, 4, 0x28556b)
	box(61, 87, 228, 1, 0x559498)
	for spec in [Vector3i(102, 74, 4), Vector3i(190, 58, 4), Vector3i(215, 64, 5),
			Vector3i(201, 47, 6), Vector3i(178, 77, 3), Vector3i(212, 77, 3)]:
		var x: int = spec.x
		var y: int = spec.y
		var w: int = spec.z
		var wall := 0x204560
		box(x - w, y + 2, w * 2 + 1, 104 - y, wall)
		box(x - w, y + 4, 2, 96 - y, 0x386780)
		box(x - w - 2, y, 2 * w + 5, 3, wall)
		for i in (w + 2):
			box(x - i, y - (w + 2 - i) * 2, i * 2 + 1, 2, wall)
			box(x - i, y - (w + 2 - i) * 2, 1, 2, 0x438093)
		box(x, y - 2 * w - 10, 1, 8, wall)
		box(x, y - 2 * w - 10, 6, 2, 0x89475a)
		box(x + 5, y - 2 * w - 9, 3, 2, 0x89475a)
		for j in 3:
			for k in [-1, 1]:
				box(x + k * 2, y + 5 + j * 6, 1, 3, 0xffc073 if rand(0, 2) else 0x52909a)
	for x in range(174, 238, 4):
		var y := 87 + roundi(absf(x - 207) * 0.34)
		box(x, y, 4, 107 - y, 0x1f485e)


func _tree(x: int, s: int) -> void:
	for i in range(6, 114, 7):
		Trail._leaves(self, x + i * s, 46 - int(i * 0.32), rand(6, 16), 0x163851)
	for i in 22:
		var a := rand(-10, 18)
		line(x + s * rand(-5, 33), 141, x + s * a, 86, BIRCH, 5)
		line(x + s * a, 86, x + s * (a - 9), 42, BIRCH, 6)
		line(x + s * (a - 9), 42, x + s * rand(14, 34), 4, BIRCH, 7)
	for i in range(0, 10):
		line(x + i * s, 83 - i, x + s * (42 + i), 43, BIRCH, 3)
		line(x + s * (42 + i), 43, x + 92 * s, 32 - i, BIRCH, 3)
		line(x + s * (82 + i), 32, x + 110 * s, 5, BIRCH, 3)
	for i in 24:
		var y := rand(75, 117)
		var dx := rand(-3, 14)
		line(x + dx * s, y, x + (dx + 3) * s, y + 11, 0x112c40, rand(1, 2))
	for i in range(18, 105, 5):
		var end := 44 - int((i - 41) * 0.35)
		if i % 3 == 0:
			_ivy(x + i * s, end - 11, end + rand(7, 31))
		Trail._leaves(self, x + i * s, end - 19, rand(9, 18), BIRCH)
	for i in 38:
		var dx := rand(25, 104)
		var y := 44 - int((dx - 41) * 0.35) + rand(-3, 0)
		line(x + dx * s, y, x + (dx + 3) * s, y - 1, 0x1c4350)


func _ivy(x: int, y: int, end: int) -> void:
	box(x, y, 1, end - y, 0x112d3d)
	for j in range(y, end, 3):
		var s := 1 if j % 2 else -1
		line(x, j, x + s * 2, j + 2, 0x206059, 2)
		dot(x + s, j + 1, 0x347e67)


func _bell(x: int, y: int) -> void:
	box(x, 28, 1, y - 28, 0x271c30)
	for row in range(31, y, 6):
		dot(x, row, 0xba8047)
	glow(x, y, 26, 0xfa8932, 0.70)
	gem(x, y - 10, 1, 2, 0xf2a350)
	oval(x, y - 3, 5, 5, 0x27182d)
	box(x - 5, y - 4, 11, 6, 0x27182d)
	oval(x, y - 3, 4, 4, 0x9d4735)
	box(x - 4, y - 3, 9, 5, 0xe98b3e)
	box(x - 2, y - 5, 4, 6, 0xffcd65)
	box(x + 3, y - 4, 1, 5, 0x873438)
	box(x - 6, y + 1, 13, 3, 0x432334)
	box(x - 6, y + 1, 13, 1, 0xffcd65)
	box(x - 3, y + 2, 7, 1, 0xfff7bd)
	gem(x, y + 5, 1, 2, 0xffb451)
