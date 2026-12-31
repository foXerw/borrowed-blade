extends "res://art/world_canvas.gd"
## A drowned court of navigators under a fractured, ringed planet.
const BLACK := 0x0e1026
const NAVY := 0x262445
const GOLD := 0xbc7751
const LILAC := 0xa585cc


func paint() -> void:
	gradient(0, 52, 0x101334, 0x443770)
	gradient(52, 104, 0x443770, 0xbb6082)
	stars(245, 0x938ccc, 0xffdca3)
	for i in 19:
		var x := rand(6, 293)
		var y := rand(27, 80)
		if absi(x - 160) < 48:
			continue
		line(x + 21, y - 8, x, y, 0x9e6599)
		line(x + 4, y - 2, x, y, 0xf3c7ae)
	glow(160, 56, 72, 0xf984a0, 0.68)
	_orbit(false)
	_planet()
	_orbit(true)
	for s in [-1, 1]:
		for i in range(0, 91, 15):
			var x: int = 160 + s * (46 + i)
			var y := rand(63, 92)
			var w := rand(3, 6)
			box(x - w, y, w * 2 + 1, 106 - y, 0x54325d)
			gem(x, y, w + 1, w * 3, 0x54325d)
			box(x - w + 2, y + 3, 2, 5, 0xc17e9a)
		for i in 5:
			var x: int = 160 + s * (26 + i * 23)
			var y := 87 - i * 5
			box(x - 6, y, 13, 108 - y, NAVY)
			box(x - 8, y, 17, 2, 0x835278)
			box(x - 5, y + 3, 2, 15, 0x69436d)
			gem(x, y - 6, 3, 5, 0xcc7784)
			gem(x, y - 6, 1, 3, 0xffc17d)
	gradient(100, FLOOR, 0x714469, 0x151636)
	for i in 182:
		var x := rand(0, 315)
		var y := rand(101, 136)
		box(x, y, rand(3, 17), 1, 0xc77c82 if absi(x - 155) < 34 else 0x835180)
	for i in 8:
		var w := 18 + i * 4
		var y := 93 + 4 * i
		box(160 - w, y, 2 * w + 1, 4, NAVY)
		box(160 - w, y, 2 * w + 1, 1, 0x835576)
		box(152 - 2 * i, y, 17 + 4 * i, 4, 0x723350)
		dot(152 - 2 * i, y, GOLD)
		dot(168 + 2 * i, y, GOLD)
	haze(75, 0x101530, 0.85)
	for s in [-1, 1]:
		_arc(s)
		_sail(160 + s * 115, s)
		for i in 9:
			var x: int = 160 + s * rand(82, 154)
			var y := rand(112, 137)
			line(x, 138, x + s * 9, y, BLACK, 2)
			gem(x + s * 9, y, 2, 6, BLACK)
			dot(x + s * 9, y + 1, 0x7e4465)
	for x in range(0, 322, 6):
		oval(x, FLOOR, rand(4, 10), rand(2, 8), BLACK)
	paving(0x110e24, 0x655078, 0xf4c8b3, 0xb27151, 0xeea272)
	for x in range(20, 320, 40):
		ring(x, 153, 6, 0x724555)
		ring(x, 153, 4, 0xcf905e, 2)
		gem(x, 153, 2, 3, 0x9672b4)


func _planet() -> void:
	oval(160, 56, 27, 27, 0xf1a778)
	oval(160, 56, 26, 26, 0x543050)
	oval(160, 56, 25, 25, 0x352147)
	# A long crescent and ridges of incandescent material.
	for j in range(-24, 25):
		var w := roundi(sqrt(625 - j * j))
		var h := clampi(12 - roundi(absf(j + 9) * 0.38), 2, w)
		box(160 - w, 56 + j, h + rand(0, 1), 1, 0xf66c55)
		box(160 - w, 56 + j, maxi(1, h - 3), 1, 0xff9a54)
		box(160 - w, 56 + j, maxi(1, h - 6), 1, 0xffde92)
	for i in 45:
		var x := rand(150, 180)
		var y := rand(35, 73)
		if Vector2(x - 160, y - 56).length() < 21:
			box(x, y, rand(1, 3), 1, 0x7a394e if i % 3 else 0xb85451)
	for segment in [[167, 31, 160, 42], [160, 42, 163, 48], [163, 48, 157, 55],
			[163, 48, 177, 44], [160, 42, 155, 39]]:
		line(segment[0], segment[1], segment[2], segment[3], 0xfc8751)
	glow(162, 45, 16, 0xfd713d, 0.36)


func _orbit(front: bool) -> void:
	for r in [41, 46, 47, 54, 61]:
		var base := PI if not front else 0.0
		for j in 180:
			var angle := base + j * PI / 180
			var v := Vector2(cos(angle) * r, sin(angle) * r * 0.23).rotated(-0.33)
			var col := 0xefa06c if r == 46 else 0xc37476
			if r == 47:
				col = 0xffdfab
			if r == 61 and j % 5:
				continue
			if j % 41 < 2:
				continue
			dot(160 + roundi(v.x), 56 + roundi(v.y), col)
	for i in 7:
		var angle := (PI if not front else 0.0) + i * PI / 7
		var v := Vector2(cos(angle) * 55, sin(angle) * 13).rotated(-0.33)
		gem(160 + roundi(v.x), 56 + roundi(v.y), 1, 2, 0xffdfb1)


func _arc(s: int) -> void:
	var x := 160 + 147 * s
	for j in range(66, 155):
		var y := 17 + roundi(pow((j - 66) * 0.094, 2))
		var xx := 160 + j * s
		box(xx, 0, 1, y, BLACK)
		box(xx, y - 10, 1, 6, NAVY)
		dot(xx, y - 4, GOLD)
		dot(xx, y, 0x875469)
		if j % 9 == 0:
			box(xx, y - 10, 1, 11, BLACK)
	box(x - 12, 0, 25, FLOOR, BLACK)
	box(x - 9, 23, 19, 106, NAVY)
	for dx in [-5, 0, 5]:
		box(x + dx, 34, 2, 98, 0x472a49)
	for y in [43, 52, 103, 113, 128]:
		box(x - 15, y, 31, 8, BLACK)
		box(x - 14, y + 1, 29, 1, GOLD)
		box(x - 13, y + 3, 27, 3, 0x53304b)
	box(x - 2, 59, 5, 43, BLACK)
	ring(x, 81, 10, BLACK)
	ring(x, 81, 8, GOLD)
	gem(x, 81, 5, 14, BLACK)
	gem(x, 81, 3, 10, 0xeb6746)
	gem(x, 81, 1, 7, 0xffd58d)


func _sail(x: int, s: int) -> void:
	for j in range(-17, 18):
		var y := 26 + roundi(j * 0.42)
		var h := 50 - rand(1, 8) + roundi(0.85 * j)
		var xx := x + j * s
		var tint := 0x512347 if j % 7 else 0x3c1e3b
		box(xx, y, 1, h, tint)
		box(xx, y, 1, 2, GOLD)
		dot(xx, y + h - 4, GOLD)
		if absi(j) == 15:
			box(xx, y + 2, 1, h - 5, 0xa44d54)
	ring(x, 52, 10, GOLD, 5)
	gem(x, 52, 9, 3, GOLD)
	gem(x, 52, 4, 15, 0xffbc6e)
	gem(x, 52, 2, 10, 0x581a3d)


static func animate(scene: Node2D, light: Texture2D, t: float) -> void:
	for x in [13, 307]:
		scene.draw_texture(light, Vector2(x - 24, 57), Color(1, 0.39, 0.19, 0.26 + 0.09 * sin(t * 3 + x)))
	for i in 4:
		var a := t * 0.6 + i * PI * 0.5
		var v := Vector2(cos(a) * 54, sin(a) * 12.5).rotated(-0.33)
		var at := v.round() + Vector2(160, 56)
		scene.draw_rect(Rect2(at - Vector2(1, 0), Vector2(3, 1)), Color("ffe29f"))
		scene.draw_rect(Rect2(at - Vector2(0, 2), Vector2(1, 5)), Color("ffddad"))
	for i in 19:
		var age := fmod(t * 0.58 + i * 0.29, 1.0)
		var x := 30 + (i * 103) % 269 - roundi(age * 31)
		var y := 35 + (i * 13) % 62 + roundi(age * 12)
		scene.draw_rect(Rect2(x, y, 2, 1), Color(1, 0.66, 0.43, sin(age * PI)))
