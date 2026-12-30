extends RefCounted
## Three different depth planes. Seeded once, independent of gameplay RNG.
const Pixels = preload("res://art/pixels.gd")


static func sky() -> Texture2D:
	var p := Pixels.new(384, 180, 154)
	var colors := [0x101733,0x1d3152,0x33607b,0x66a0a0,0xf6cb92,0x295975]
	for y in 180:
		var t := clampf(y / 31.0, 0, 4.99)
		var c := p.ink(colors[int(t)]).lerp(p.ink(colors[int(t) + 1]), snappedf(fmod(t, 1), 0.125))
		p.img.fill_rect(Rect2i(0, y, 384, 1), c)
	for i in 145:
		var x := p.rand(0, 383)
		var y := p.rand(0, 72)
		if i % 18 == 0:
			p.line(x - 1, y, x + 1, y, 0x609ead)
			p.line(x, y - 2, x, y + 2, 0x609ead)
		p.dot(x, y, 0xfff4d4 if i % 4 == 0 else 0x658ca6)
	# Pale moon with broken concentric light and a mottled lower rim.
	for y in 126:
		for x in range(113, 272):
			var r := Vector2(x - 190, y - 54).length()
			var alpha := pow(maxf(0, 1.0 - r / 79), 2.4) * 0.89
			if absf(r - 39.0) < 0.46 or absf(r - 42) < 0.42:
				alpha += 0.09
			var a := snappedf(alpha + p.rng.randf_range(-0.009, 0.009), 0.03)
			p.img.set_pixel(x, y, p.img.get_pixel(x, y).lerp(Color("83fce3"), a))
	p.oval(190, 54, 28, 28, 0xacf2dd)
	p.oval(190, 53, 27, 27, 0xfffbd5)
	for i in 42:
		var x := p.rand(167, 213)
		var y := p.rand(33, 78)
		if Vector2(x - 190, y - 53).length() < 21:
			p.oval(x, y, p.rand(1, 4), p.rand(1, 3), 0xe3f6cf if i % 3 else 0xf5f9cd)
	for i in 45:
		var x := p.rand(0, 383)
		var y := p.rand(41, 106)
		if absi(x - 190) < 33 and y < 68:
			continue
		var col := 0x5791a1 if y < 69 else 0x86b9b1
		p.box(x, y, p.rand(6, 39), 1, col)
		if i % 2 == 0:
			p.box(x + 5, y - 1, p.rand(5, 19), 1, col)
	for z in 2:
		var col := 0x548e9a if z == 0 else 0x387588
		var height := 0.0
		for x in 384:
			height = clampf(height + p.rand(-2, 2), -5, 5)
			var y := int(88 + 15 * z + 10 * sin(x * 0.049 + z * 8) + 5 * sin(x * 0.14) + height)
			p.box(x, y, 1, 180 - y, col)
			if p.rand(1, 13) == 1:
				_pine(p, x, y + 3, p.rand(8, 24), col)
	return p.tex()


static func _pine(p: Pixels, x: int, y: int, h: int, col: int) -> void:
	p.box(x, y - h, 1, h, col)
	for j in range(2, h - 2, 2):
		var w := maxi(1, roundi(j * 0.18) + p.rand(-1, 1))
		p.line(x, y - h + j - 3, x - w, y - h + j, col, 2)
		p.line(x, y - h + j - 3, x + w, y - h + j, col, 2)


static func _tower(p: Pixels, x: int, y: int, w: int, col: int) -> void:
	p.box(x - w, y + 8, w * 2 + 1, 120, col)
	p.box(x - w, y, 3, 11, col)
	p.box(x + w - 2, y, 3, 11, col)
	p.box(x - w - 1, y, w * 2 + 3, 2, col)
	p.box(x - 1, y, 3, 5, col)
	p.box(x - 2, y + 4, 5, 2, col)
	p.box(x - w - 2, y + 8, w * 2 + 5, 2, col)
	for i in range(w + 3):
		p.box(x - i, y - (w + 2 - i) * 2, 2 * i + 1, 2, col)
	p.box(x, y - (w + 5) * 2, 1, 9, col)
	p.box(x, y - (w + 5) * 2, 6, 2, col)
	p.box(x + 6, y - (w + 5) * 2 + 1, 3, 1, col)
	for i in 4:
		p.box(x - w + 2 + (i % 2) * 4, y + 14 + i * 6, 2, 3, 0xe8b987 if i == 0 else 0x559499)


static func hills() -> Texture2D:
	var p := Pixels.new(510, 180, 713)
	for x in range(0, 510, 4):
		_pine(p, x, 148, p.rand(28, 59), 0x2a5d73)
	for x in [134, 312, 480]:
		for i in range(-3, 4):
			p.box(x + 17 * i, 93, 3, 70, 0x265167)
			p.line(x + 17 * i - 5, 93, x + 17 * i, 99, 0x265167, 3)
			p.line(x + 17 * i + 5, 93, x + 17 * i, 99, 0x265167, 3)
		p.box(x - 51, 90, 104, 4, 0x265167)
		_tower(p, x - 19, 73, 4, 0x255065)
		_tower(p, x, 51, 7, 0x1e455e)
		_tower(p, x + 14, 67, 5, 0x20465e)
		p.oval(x, 114, 40, 19, 0x20465e)
	for x in range(0, 510, 5):
		_pine(p, x, 162, p.rand(36, 65), 0x193e55)
	# Strands of mist separate the treeline from the arches.
	for i in 80:
		p.box(p.rand(0, 505), p.rand(99, 150), p.rand(4, 38), 1, 0x427b89)
	return p.tex()


static func trees() -> Texture2D:
	var p := Pixels.new(720, 180, 187)
	for i in 3:
		var col: int = [0x245268,0x16394f,0x112940][i]
		for x in range(-10, 740, 27 + 17 * i):
			# Leave a vista around the moon and the distant belfry.
			if (x > 92 and x < 254) or (x > 276 and x < 370) or (x > 421 and x < 543):
				continue
			var top := p.rand(21, 89) - i * 7
			var w := 3 + i * 2
			p.box(x, top, w, 162 - top, col)
			p.line(x, top + 13, x + 23, top - 6, col, 3)
			p.line(x, top + 33, x - 17, top + 14, col, 3)
			for k in 11:
				p.oval(x + p.rand(-26, 25), top + p.rand(-12, 10), p.rand(5, 15), p.rand(3, 8), col)
			for k in 12:
				p.box(x + p.rand(-17, 17), top + p.rand(10, 31), 1, p.rand(2, 7), col)
	for x in range(0, 730, 4):
		p.oval(x, p.rand(133, 148), p.rand(6, 20), p.rand(6, 16), 0x0c2037)
	p.box(0, 140, 730, 50, 0x0c2037)
	return p.tex()
