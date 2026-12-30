extends RefCounted
const Pixels = preload("res://art/pixels.gd")
const DARK := 0x080f21
const MUSHROOMS := [
	Vector2i(24, 142), Vector2i(205, 123), Vector2i(279, 140), Vector2i(409, 122),
	Vector2i(568, 133), Vector2i(680, 115), Vector2i(846, 133),
]


static func _leaves(p: Pixels, x: int, y: int, size: int, col: int) -> void:
	p.oval(x, y, size, maxi(2, int(size * 0.57)), col)
	for i in range(size):
		var xx := x + p.rand(-size, size)
		var yy := y + p.rand(-int(size * 0.5), int(size * 0.5))
		p.oval(xx, yy, p.rand(2, 7), p.rand(2, 5), col)
		p.line(xx + 4, yy + 4, xx + 6, yy + 7, col)


static func _oak(p: Pixels, x: int, y: int, s: int) -> void:
	# A scalloped overhanging canopy, with knotted wood and hanging moss.
	for i in 9:
		_leaves(p, x + s * p.rand(-42, 67), p.rand(0, 22), p.rand(10, 19), 0x10354a)
	for i in 12:
		var root := x + p.rand(-21, 20)
		p.line(root, y, x + 3 * s, 75, DARK, 9)
		p.line(x + 3 * s, 81, x - 18 * s + p.rand(-12, 13), 22, DARK, 12)
		p.line(x - 17 * s, 22, x + p.rand(-17, 17), -15, DARK, 10)
	for i in 12:
		var h := p.rand(10, 59)
		var xx := x + s * p.rand(27, 86)
		p.line(x, h + 30, xx, h, DARK, 5)
		p.line(xx, h, xx + s * 23, h - 26, DARK, 3)
		_leaves(p, xx, h - 21, p.rand(8, 21), DARK)
		if i % 2 == 0:
			var end := h + p.rand(11, 39)
			p.line(xx, h, xx, end, 0x0b2430)
			for a in range(h, end, 4):
				p.box(xx + p.rand(-1, 0), a, 2, 2, 0x1a4951)
	for i in 18:
		var h := p.rand(60, y - 11)
		var xx := x + p.rand(-7, 8)
		p.line(xx, h, xx + s * 4, h + 11, 0x132338, p.rand(1, 3))
	for i in 21:
		_leaves(p, x + p.rand(-64, 76), p.rand(-12, 13), p.rand(9, 21), DARK)
	for i in 36:
		var xx := x + p.rand(-21, 30)
		p.line(x, y + 4, xx, y - p.rand(0, 23), 0x0d2531, 2)


static func _ferns(p: Pixels, x: int, y: int) -> void:
	for k in 16:
		var dx := p.rand(-20, 20)
		var h := p.rand(6, 19)
		var col := 0x134452 if k % 2 == 0 else 0x0b273a
		p.line(x, y - 1, x + dx, y - h, col, 2)
		for l in range(4, h, 4):
			var u := x + roundi(float(l * dx) / h)
			p.line(u, y - l, u - 3, y - l - 3, col)
			p.line(u, y - l, u + 4, y - l - 2, col)
		if k % 3 == 0:
			p.line(x + dx, y - h, x + dx + 2, y - h - 2, 0x247378)


static func _mushrooms(p: Pixels, x: int, y: int) -> void:
	for i in 3:
		var h: int = [10, 6, 5][i]
		var at: int = x + [0, -7, 5][i]
		var w := int(h * 0.5)
		p.line(at + 2, y, at, y - h, 0x287583, 2)
		p.line(at + 1, y - 4, at, y - h, 0x65cabc)
		p.oval(at, y - h, w, 1, 0x16758c)
		p.oval(at, y - h - 1, w - 1, 2, 0x24c5c0)
		p.box(at - w + 1, y - h - 1, w * 2, 1, 0x98ffda)
		p.box(at - 1, y - h - 3, 2, 1, 0xddffda)


static func _ledge(p: Pixels, rect: Rect2i) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var right := rect.end.x
	p.box(x, y, rect.size.x, 190 - y, DARK)
	for j in range(y + 4, 166, 8):
		var i := x
		while i < right:
			var w := mini(right - i, p.rand(8, 21))
			var palette := [0x193144,0x193446,0x254259] if j < y + 18 else [0x101c31,0x0d192b,0x111f32]
			p.box(i, j, w - 1, 7, palette[p.rand(0, 2)])
			if w > 6:
				p.box(i + 1, j, p.rand(2, w - 2), 1, 0x385568 if j < y + 16 else 0x1a2b3c)
				p.box(i, j + 6, p.rand(1, w - 1), 1, DARK)
			i += w
	for i in range(x, right):
		var n := p.rand(3, 8)
		p.box(i, y, 1, n, 0x103644)
		p.box(i, y, 1, p.rand(2, 4), 0x19605d)
		p.box(i, y - 1, 1, p.rand(1, 3), 0x419379)
		p.dot(i, y - 1, 0x87d89b if p.rand(0, 2) else 0xe5e8a1)
		if p.rand(0, 2) == 0:
			var h := p.rand(1, 5)
			p.line(i, y - 1, i + p.rand(-2, 2), y - h, 0x4db995 if h < 4 else 0x287363)
		if p.rand(0, 8) == 0:
			var vine := p.rand(5, 22)
			p.box(i, y + 2, 1, vine, 0x15413e)
			for j in range(2, vine, 4):
				p.box(i + p.rand(-1, 0), y + j, 2, 2, 0x25645a)
	for i in range(x + 4, right - 4, 12):
		if p.rand(0, 2) == 0:
			p.box(i, y - 7, 1, 6, 0x499e78)
			p.box(i - 1, y - 8, 3, 2, 0xfda248)
			p.dot(i, y - 9, 0xffdf84)
	p.box(x, y, 1, 8, 0x74bf94)
	p.box(right - 1, y, 1, 8, 0x74bf94)


static func _sign(p: Pixels, x: int, y: int) -> void:
	p.box(x, y - 23, 4, 24, DARK)
	p.box(x + 1, y - 22, 1, 23, 0x835248)
	p.box(x - 9, y - 20, 21, 10, DARK)
	p.box(x - 8, y - 19, 20, 8, 0x85513c)
	p.box(x - 9, y - 20, 20, 1, 0xc88a52)
	p.box(x - 6, y - 16, 13, 2, 0xffdc86)
	p.line(x + 4, y - 18, x + 7, y - 15, 0xffdc86, 2)
	p.line(x + 4, y - 13, x + 7, y - 16, 0xffdc86, 2)


static func _shrine(p: Pixels, x: int, y: int) -> void:
	for dx in [-27, 21]:
		p.box(x + dx, y - 58, 7, 59, DARK)
		p.box(x + dx + 1, y - 55, 4, 54, 0x603740)
		p.box(x + dx + 3, y - 55, 2, 54, 0xb66b49)
		for h in [9, 44, 50]:
			p.box(x + dx - 1, y - h, 9, 3, DARK)
			p.box(x + dx, y - h, 7, 1, 0xe3a558)
	p.box(x - 34, y - 54, 69, 5, 0x561f31)
	p.box(x - 34, y - 54, 69, 1, 0xe69749)
	p.box(x, y - 57, 2, 24, 0xf6bd64)
	for i in range(-39, 40):
		var h := roundi(absf(i) * 0.38) - maxi(0, absi(i) - 29)
		p.box(x + i, y - 72 + h, 1, 13 - int(h * 0.45), DARK)
		p.box(x + i, y - 72 + h, 1, 2, 0x3c9086)
		p.dot(x + i, y - 70 + h, 0x206565)
	p.line(x, y - 72, x, y - 78, 0xf7cb71)


static func make(ledges: Array, width: int, bell: Vector2) -> Texture2D:
	var p := Pixels.new(width, 180, 173)
	_oak(p, 9, 142, 1)
	_oak(p, 309, 140, -1)
	_oak(p, 572, 133, 1)
	_oak(p, 935, 133, -1)
	for at in [Vector2i(18, 142), Vector2i(94, 142), Vector2i(197, 123), Vector2i(299, 140),
			Vector2i(394, 122), Vector2i(580, 133), Vector2i(696, 115), Vector2i(857, 133)]:
		_ferns(p, at.x, at.y)
	_sign(p, 115, 142)
	_sign(p, 484, 102)
	_shrine(p, int(bell.x), int(bell.y))
	for rect in ledges:
		_ledge(p, rect)
	for at in MUSHROOMS:
		_mushrooms(p, at.x, at.y)
	for x in range(0, width, 7):
		var y := p.rand(161, 180)
		p.oval(x, y + 9, p.rand(7, 14), 10, 0x060c1b)
		p.line(x, y + 7, x - p.rand(1, 7), y - p.rand(0, 6), 0x060c1b, 2)
	p.box(0, 173, width, 8, 0x060c1b)
	return p.tex()
