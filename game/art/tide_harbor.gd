extends "res://art/world_canvas.gd"
## Twilight wharves, a watch beacon and two lateen sailboats.
const DARK := 0x10172b
const BLUE := 0x203855
const LAMPS := [Vector2i(32, 65), Vector2i(66, 52), Vector2i(260, 51), Vector2i(293, 72)]


func paint() -> void:
	gradient(0, 59, 0x161e46, 0x875488)
	gradient(59, 94, 0x875488, 0xffac73)
	stars(75, 0xaf8caf, 0xfbdec1)
	glow(139, 68, 63, 0xffaa5a, 0.88)
	oval(139, 68, 26, 26, 0xffb861)
	oval(139, 68, 24, 24, 0xffe69e)
	for i in 75:
		var x := rand(5, 301)
		var y := rand(38, 88)
		if y < 69 and absi(x - 125) < 47:
			continue
		var cloud := 0xb66785 if y < 60 else 0xff9d70
		box(x, y, rand(9, 46), 1, cloud)
		if i % 2:
			box(x + 5, y - 1, rand(3, 24), 1, cloud)
	for x in range(0, 320, 4):
		var y := rand(80, 87) - roundi(absf(x - 147) * 0.08)
		box(x, y, 4, 98 - y, 0x7e506f)
		if rand(0, 3) == 0:
			box(x + 2, y - rand(4, 11), 1, 12, 0x7e506f)
	_lighthouse(201, 48)
	for i in range(0, 320, 7):
		if i < 111 or i > 228:
			var y := rand(62, 82)
			box(i, y, 7, 96 - y, 0x443562)
			gem(i + 3, y, 4, rand(3, 12), 0x342d50)
			box(i + 1, y + 3, 2, 3, 0xfb9967)
			box(i + 4, y + 6, 1, 3, 0xd86c58)
	gradient(92, FLOOR, 0x38748b, 0x112b46)
	for i in 220:
		var x := rand(0, 318)
		var y := rand(93, 135)
		var c := 0x418f9a if i % 2 else 0x35637d
		if absi(x - 133) < (y - 74):
			c = 0xf6a76f if i % 3 else 0xffdd91
		box(x, y, rand(3, 19), 1, c)
	_ship(93, 98, 1)
	_ship(232, 105, -1)
	for at in [Vector2i(121, 46), Vector2i(132, 54), Vector2i(142, 51), Vector2i(127, 51)]:
		line(at.x - 2, at.y - 1, at.x, at.y, BLUE)
		line(at.x, at.y, at.x + 2, at.y - 2, BLUE)
	haze(81, 0x10223d, 0.81)
	for s in [1, -1]:
		var x := 10 if s == 1 else 309
		box(x - 8, 0, 17, FLOOR, DARK)
		box(x - 6, 0, 12, FLOOR, 0x4a3040)
		box(x - 4, 0, 2, FLOOR, 0x6c4150)
		for y in [24, 56, 91, 122]:
			box(x - 10, y, 21, 8, DARK)
			for k in 3:
				box(x - 10, y + k * 2 + 1, 21, 1, 0x9e5840)
		line(x, 86, x + s * 79, 0, DARK, 3)
		for j in 104:
			var y := roundi(38 - (j - 25) * (j - 25) * 0.0053)
			box(x + j * s, y, 1, 2, DARK)
			if j % 11 == 0:
				box(x + j * s, y + 2, 1, 4, 0xac5460)
		for i in 4:
			var xx: int = x + s * (28 + i * 44)
			box(xx - 3, 119, 7, 20, DARK)
			box(xx - 4, 119, 9, 2, 0x623c4a)
			if i < 3:
				for dx in 44:
					dot(xx + s * dx, 122 + roundi(6 * sin(dx * PI / 44)), DARK)
	for at in LAMPS:
		box(at.x, 33 if at.x == 66 or at.x == 260 else 38, 1, at.y - 38, DARK)
		glow(at.x, at.y, 22, 0xfca54c, 0.61)
		box(at.x - 5, at.y - 6, 11, 13, DARK)
		box(at.x - 3, at.y - 5, 7, 10, 0xed6941)
		box(at.x - 2, at.y - 4, 5, 8, 0xffb74b)
		box(at.x - 1, at.y - 2, 3, 5, 0xfff6bc)
		box(at.x - 5, at.y - 6, 11, 1, 0xdb7a49)
		gem(at.x, at.y + 8, 1, 2, 0xe19555)
	paving(0x0b1726, 0x755055, 0xfed19b, 0x985a43, 0xe69255)
	box(0, 146, 320, 14, 0x31253a)
	box(0, 153, 320, 1, 0x644045)
	for x in range(-2, 320, 26):
		box(x, 146, 7, 16, DARK)
		box(x + 1, 146, 4, 15, 0x4a3443)
		box(x, 149, 7, 1, 0x915448)
		box(x, 151, 7, 1, 0x724246)
		line(x + 7, 146, x + 22, 146, 0x764344)
		gem(x + 15, 153, 3, 3, DARK)
		gem(x + 15, 153, 1, 1, 0xde9d52)


func _lighthouse(x: int, y: int) -> void:
	oval(x, 91, 32, 10, 0x383458)
	for j in 38:
		var w := 6 + floori(j / 7.0)
		var tint := 0x813f57 if j % 15 < 5 else 0x694e6c
		box(x - w, y + j, w * 2 + 1, 1, 0x342d53)
		box(x - w, y + j, w, 1, tint)
		dot(x - w, y + j, 0xdc8068)
	for j in 3:
		box(x - 1, y + j * 12 + 3, 3, 5, 0x231e45)
		box(x - 1, y + j * 12 + 4, 1, 3, 0xef9b67)
	box(x - 11, y - 1, 23, 3, 0x292644)
	box(x - 7, y - 11, 15, 11, 0x292644)
	box(x - 5, y - 10, 11, 8, 0xffad55)
	box(x - 3, y - 9, 7, 6, 0xffedac)
	gem(x, y - 14, 10, 4, 0x332647)
	box(x, y - 23, 1, 10, 0x332647)
	glow(x, y - 6, 26, 0xffb055, 0.61)


func _ship(x: int, y: int, s: int) -> void:
	for j in 7:
		box(x - 25 + j, y + j, 51 - j * 2, 1, 0x282547)
		if j == 1:
			box(x - 21, y + j, 43, 1, 0x915463)
	box(x, y - 44, 2, 46, BLUE)
	line(x - 25, y, x, y - 40, BLUE)
	line(x + 25, y, x, y - 40, BLUE)
	for j in range(4, 36):
		var w := roundi(j * 0.57)
		var dx: int = x + 3 if s == 1 else x - w - 1
		box(dx, y - 41 + j, w, 1, 0x8b536a if j % 9 else 0x623c59)
		dot(x + (w + 1) * s, y - 41 + j, 0xd98a77)
	box(x - 9, y - 45, 10, 2, 0xbc4d54)
	for dx in [-14, -6, 4, 12]:
		box(x + dx, y + 3, 2, 1, 0xe68b54)


static func animate(scene: Node2D, light: Texture2D, t: float) -> void:
	for at in LAMPS:
		scene.draw_texture(light, Vector2(at) - Vector2(24, 24), Color(1, 0.63, 0.22, 0.19 + 0.08 * sin(t * 3 + at.x)))
	for i in 24:
		var x := 119 + (i * 17) % 62 + roundi(6 * sin(t + i))
		var y := 93 + (i * 13) % 29
		scene.draw_rect(Rect2(x, y, 3 + i % 7, 1), Color(1, 0.78, 0.48, 0.16 + 0.14 * sin(t * 2 + i)))
	var a := 0.22 + 0.42 * pow(maxf(0, sin(t * 1.41)), 4)
	scene.draw_texture(light, Vector2(177, 18), Color(1, 0.91, 0.55, a))
