extends "res://art/world_canvas.gd"
## The spillway sits above a drowned district. Four sluices carry light down
## from the suspended storm catcher into the towers below.
const DARK := 0x111931
const STONE := 0x263656
const TRIM := 0xad7354
const FALLS := [73, 110, 210, 247]


func paint() -> void:
	gradient(0, 86, 0x171e47, 0x619dc3)
	gradient(86, FLOOR, 0x619dc3, 0x9ae8da)
	for i in 40:
		var x := rand(-10, 330)
		var y := rand(6, 41)
		var r := rand(9, 28)
		oval(x, y + 3, r, 12, 0x62709b)
		oval(x, y, r, 12, 0x374373)
	for i in 20:
		oval(rand(0, 329), rand(4, 27), rand(15, 38), rand(7, 21), STONE)
	for s in [-1, 1]:
		var x: int = 160 + s * 45
		var y := 18
		for j in 11:
			var px: int = x + s * rand(-5, 8)
			line(x, y, px, y + 6, 0x7ecfe3, 2)
			line(x, y, px, y + 6, 0xe2fcfa)
			x = px
			y += 6
		glow(x, 52, 26, 0x86e6ff, 0.47)
	for x in range(0, 320, 12):
		var y := rand(72, 104)
		box(x - 3, y, 12, FLOOR - y, 0x445a84)
		gem(x + 2, y, 6, 14, 0x3e5079)
		for j in range(y + 6, 112, 7):
			box(x, j, 2, 4, 0x79a4b5)
	for x in range(1, 320, 6):
		var h := 66 - roundi(pow(absf(x - 160) * 0.04, 2))
		box(x, h, 6, FLOOR - h, 0x26395c)
		box(x, h + 5, 1, 63, 0x405575)
		box(x, h, 6, 2, 0x7593ac)
		box(x, h + 3, 6, 2, DARK)
		if x % 18 == 1:
			box(x, h - 6, 4, 8, STONE)
	for x in FALLS:
		_sluice(x, 65 - roundi(pow(absf(x - 160) * 0.04, 2)))
	for y in range(126, 97, -4):
		for x in range(5, 326, 18):
			var w := rand(10, 24)
			oval(x, y + rand(-5, 5), w, rand(4, 8), 0x64a8bf if y > 100 else 0x87c2d2)
	_spindle()
	haze(79, 0x131f3f, 0.90)
	for s in [1, -1]:
		var x := 16 if s == 1 else 303
		chain(x, 0, x + s * 47, 54, DARK, 0x7789ae)
		_tower(x)
		for j in 4:
			var x1: int = x + s * (21 + j * 10)
			var y1 := 76 + j * 8
			box(x1 - 5, y1, 11, 63, DARK)
			box(x1, y1, 3, 59, STONE)
			gem(x1, y1, 6, 7, DARK)
			gem(x1, y1, 2, 4, 0x457d90)
	for x in range(10, 320, 12):
		box(x - 2, 126, 5, 13, DARK)
		gem(x, 125, 3, 5, DARK)
		dot(x, 124, 0x6284a2)
	box(0, 130, 320, 3, DARK)
	paving(0x0c1931, 0x486188, 0xc9f6ff, 0x82778a, 0x70b4ea)
	for x in range(20, 320, 40):
		box(x - 6, 148, 13, 10, DARK)
		for i in [-4, 0, 4]:
			box(x + i - 1, 150, 2, 6, 0x497aa7)
			box(x + i - 1, 150, 2, 2, 0x85c9dc)


func _sluice(x: int, y: int) -> void:
	oval(x, y, 12, 11, STONE)
	oval(x, y, 10, 9, DARK)
	ring(x, y, 11, 0x7994af)
	box(x - 8, y, 17, 63, 0x4f98c1)
	box(x - 6, y - 1, 12, 63, 0x73cddd)
	box(x - 3, y - 1, 6, 63, 0x82e2e5)
	for j in 21:
		box(x + rand(-7, 7), y + rand(2, 37), 1, rand(3, 21), 0x9de9e6 if j % 2 else 0x62b8d0)
	box(x - 6, y - 1, 12, 1, 0xc9f7eb)
	box(x - 8, y - 1, 1, 22, 0xace9ed)


func _spindle() -> void:
	for s in [-1, 1]:
		chain(160 + s * 44, 0, 160 + s * 20, 58, DARK, TRIM)
	glow(160, 55, 51, 0x56e0ff, 0.80)
	for i in [28, 23, 15]:
		ring(160, 55, i, DARK)
		ring(160, 55, i - 1, 0x84d5da if i == 15 else TRIM)
	ring(160, 55, 30, 0x9dbac4, 3)
	for i in 12:
		var d := Vector2.from_angle(i * TAU / 12)
		var x := 160 + roundi(26 * d.x)
		var y := 55 + roundi(26 * d.y)
		gem(x, y, 4, 6, DARK)
		gem(x, y, 2, 3, 0xcf895c)
		dot(x, y, 0xffefc7)
	gem(160, 55, 11, 33, DARK)
	gem(160, 55, 8, 26, 0xc47d55)
	gem(160, 55, 7, 24, 0x247d9b)
	gem(160, 55, 5, 19, 0x48d6f2)
	gem(160, 55, 2, 14, 0xd7ffef)
	box(146, 54, 29, 2, 0xbcffff)
	glow(160, 55, 24, 0xabf6ff, 0.63)


func _tower(x: int) -> void:
	box(x - 17, 0, 35, FLOOR, DARK)
	box(x - 13, 0, 27, FLOOR, STONE)
	for dx in [-10, -6, 6, 10]:
		box(x + dx, 0, 2, FLOOR, 0x151d36)
	for y in [31, 52, 94, 121]:
		box(x - 18, y, 37, 8, DARK)
		box(x - 17, y + 1, 35, 1, TRIM)
		box(x - 16, y + 3, 33, 3, STONE)
		for dx in [-10, 0, 10]:
			box(x + dx - 1, y + 3, 3, 2, 0x65758a)
	for r in [12, 10, 8]:
		oval(x, 77, r, r, DARK)
		ring(x, 77, r - 1, 0x8c6858)
	gem(x, 77, 4, 11, 0x4596cd)
	gem(x, 77, 1, 7, 0xc6f9ff)


static func animate(scene: Node2D, light: Texture2D, t: float) -> void:
	scene.draw_texture(light, Vector2(136, 31), Color(0.53, 0.92, 1, 0.33 + 0.14 * sin(t * 3)))
	for x in FALLS:
		for i in 5:
			var dy := roundi(fmod(t * 38 + i * 13, 30))
			scene.draw_rect(Rect2(x + (i * 3) - 6, 64 + dy, 1, 3), Color("e7ffff85"))
	for i in 38:
		var y := roundi(fmod(t * 83 + i * 53, 131))
		var x := (i * 93) % 340 - floori(y * 0.15)
		scene.draw_rect(Rect2(x, y, 1, 3), Color("a4d8ef4e"))
