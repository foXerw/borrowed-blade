extends "res://art/world_canvas.gd"
## A coronation under the black sun.
const DARK := 0x100f21
const ONYX := 0x2d1930
const BRASS := 0xa45243


func paint() -> void:
	gradient(0, 68, 0x331832, 0xba3549)
	gradient(68, 108, 0xba3549, 0xff8859)
	gradient(108, FLOOR, 0x91243d, 0x271430)
	stars(67, 0xba3c4f, 0xfb8c69)
	_eclipse(160, 56)
	for i in 60:
		var x := rand(1, 300)
		var y := rand(42, 101)
		if y < 76 and absi(x - 140) < 57:
			continue
		var c := 0xc25555 if y < 76 else 0xff986b
		box(x, y, rand(5, 36), 1, c)
		box(x + 4, y - 1, rand(3, 16), 1, c)
	for i in range(0, 320, 6):
		var y := rand(86, 104)
		var col := 0x7a2d45 if i % 3 else 0x872b41
		box(i, y, 6, 125 - y, col)
		gem(i + 3, y, 4, rand(6, 18), col)
		box(i + 3, y + 4, 1, 4, 0xcc5351)
	for s in [-1, 1]:
		_spire(160 + 48 * s, 60)
		_spire(160 + 82 * s, 42)
		_spire(160 + 94 * s, 66)
		_broken_arch(s)
		_banner(160 + s * 103, 35, s)
		_banner(160 + s * 132, 22, s)
		for j in 18:
			var x: int = 160 + s * rand(40, 133)
			var y := rand(92, 109)
			line(x, 120, x + s * 7, y, ONYX, 2)
			gem(x + s * 7, y, 2, 5, ONYX)
			box(x + s * 7 - 3, y + 6, 7, 1, ONYX)
	_throne()
	haze(81, 0x1b142b, 0.74)
	for s in [-1, 1]:
		_thorns(s)
	for i in range(0, 320, 5):
		oval(i, 138, rand(5, 12), rand(1, 7), DARK)
	paving(0x130d20, 0x6d475d, 0xfec4a1, BRASS, 0xff6d52)
	for x in range(20, 321, 40):
		for s in [-1, 1]:
			for i in 3:
				var dx: int = x + s * (3 + i * 3)
				line(dx, 149, x + i * 2 * s, 153 + i * 2, 0x783546)
		gem(x, 153, 2, 3, 0xcf4753)


func _eclipse(x: int, y: int) -> void:
	glow(x, y, 74, 0xff613d, 0.84)
	for i in 80:
		var d := Vector2.from_angle(TAU * i / 80)
		var a := d * rand(30, 32)
		var b := d * (rand(34, 46) if i % 5 == 0 else rand(30, 35))
		line(x + roundi(a.x), y + roundi(a.y), x + roundi(b.x), y + roundi(b.y), 0xff9956)
	ring(x, y, 43, 0xdc614a, 5)
	ring(x, y, 37, 0xf78655, 7)
	oval(x, y, 32, 32, 0xff6032)
	oval(x, y, 31, 31, 0xffac58)
	oval(x, y, 30, 30, 0xffe09a)
	oval(x, y - 1, 29, 29, 0x831e3e)
	oval(x, y - 1, 28, 28, 0x44182e)
	oval(x, y - 2, 27, 27, 0x21142b)
	for i in 17:
		var dx := rand(-23, 23)
		var dy := rand(-18, 15)
		if dx * dx + dy * dy < 505:
			dot(x + dx, y + dy, 0x912345)


func _spire(x: int, tip: int) -> void:
	var c := 0x5e223d
	box(x - 6, tip + 12, 13, 102 - tip, c)
	for i in 8:
		box(x - i, tip + 2 * i, 2 * i + 1, 2, c)
	box(x - 7, tip + 18, 15, 1, 0x9a3343)
	box(x, tip - 6, 1, 9, c)
	for dx in [-8, 8]:
		box(x + dx, tip + 7, 1, 13, c)
		gem(x + dx, tip + 10, 1, 3, c)
	for j in range(tip + 20, 102, 9):
		for dx in [-3, 0, 3]:
			box(x + dx, j, 1, 4, 0xd74647)


func _broken_arch(s: int) -> void:
	var x := 160 + s * 150
	for i in range(42, 153):
		var xx := 160 + s * i
		var y := 26 + roundi(0.005 * (i - 43) * (i - 43))
		if i < 67 and i != 54:
			var up := rand(0, 7)
			box(xx, y - up, 1, up + rand(0, 5), DARK)
			dot(xx, y - up, BRASS)
			continue
		box(xx, 0, 1, y, DARK)
		box(xx, y - 9, 1, 5, ONYX)
		dot(xx, y - 3, 0x673044)
		dot(xx, y, BRASS)
	box(x - 11, 0, 23, FLOOR, DARK)
	box(x - 7, 42, 13, 95, ONYX)
	box(x - s * 8, 42, 2, 95, 0x602b3d)
	for y in [64, 83, 105, 110]:
		box(x - 13, y, 27, 6, DARK)
		box(x - 12, y + 1, 25, 1, BRASS)
		box(x - 11, y + 3, 23, 2, ONYX)
	chain(x - s * 66, 0, x, 90, DARK, BRASS)


func _banner(x: int, y: int, s: int) -> void:
	for i in range(-10, 11):
		var h := 42 + absi(i) - rand(0, 5)
		if i % 6 == 0:
			h -= rand(4, 12)
		var col := 0x762038 if (i + 11) % 7 < 4 else 0x8b2037
		box(x + i, y, 1, h, 0x3b162c if absi(i) == 10 else col)
		if absi(i) == 8:
			box(x + i, y, 1, h - 3, 0xc46945)
		dot(x + i, y + h - 3, BRASS)
		if i % 5 == 0:
			line(x + i, y + h, x + i - s, y + h + 4, col)
	box(x - 13, y, 27, 3, DARK)
	box(x - 13, y + 2, 27, 1, 0xb66847)
	gem(x, y + 26, 6, 9, 0xf29557)
	gem(x, y + 26, 5, 7, 0x531a32)
	gem(x, y + 26, 2, 4, 0xdf6042)
	box(x, y + 15, 1, 24, 0xffb962)


func _throne() -> void:
	for j in 6:
		box(121 - j * 9, 104 + j * 6, 79 + j * 18, 7, DARK)
		box(121 - j * 9, 104 + j * 6, 79 + j * 18, 2, 0x553146)
		box(145 - j * 3, 104 + j * 6, 31 + j * 6, 6, 0x751733)
		box(145 - j * 3, 104 + j * 6, 31 + j * 6, 1, 0xba3340)
	for s in [-1, 1]:
		for i in 4:
			var x: int = 160 + s * (i * 6 + 7)
			var y := 51 + i * 7
			gem(x, y + 19, 5, 19, DARK)
			line(x, y + 1, x + s * 4, y + 18, BRASS)
			box(x - 3, y + 14, 7, 40 - i * 7, DARK)
			box(x - s * 2, y + 17, 1, 31 - i * 7, 0x672539)
		box(160 + s * 19 - 5, 84, 11, 21, DARK)
		box(160 + s * 19 - 6, 85, 13, 1, BRASS)
		gem(160 + s * 19, 90, 2, 3, 0xf54b38)
	box(147, 69, 27, 36, DARK)
	box(149, 67, 23, 26, 0x49162c)
	box(148, 94, 25, 2, BRASS)
	gem(160, 58, 8, 15, 0xcb613c)
	gem(160, 58, 7, 13, DARK)
	gem(160, 58, 4, 8, 0xce2836)
	gem(160, 58, 2, 5, 0xffaa5c)
	glow(160, 58, 21, 0xff2436, 0.52)


func _thorns(s: int) -> void:
	for j in 5:
		var prev := Vector2i(160 + s * 163, 134)
		for k in 9:
			var x: int = prev.x - s * rand(4, 10)
			var y := prev.y + rand(-8, 3)
			line(prev.x, prev.y, x, y, DARK, 3 if k < 5 else 2)
			line(x, y, x + s * 3, y - 4, DARK)
			dot(x + 2 * s, y - 3, 0x9d3943)
			prev = Vector2i(x, y)
