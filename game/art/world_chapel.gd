extends "res://art/world_canvas.gd"
## Beneath the inverted city, glass fragments rise towards the rose.
const BLUE := 0x292850
const DARK := 0x111630
const GLASS := [0x4387bd, 0x76bdd9, 0x9872cb, 0xb588ce]
const ROSE := Vector2i(160, 58)


func paint() -> void:
	gradient(0, 52, 0x302b64, 0x8767b1)
	gradient(52, 96, 0x8767b1, 0xe0a3bf)
	gradient(96, FLOOR, 0xe0a3bf, 0x695994)
	stars(135, 0x8c8fc8, 0xf9dbe0)
	for i in 46:
		var x := rand(4, 297)
		var y := rand(72, 104)
		box(x, y, rand(9, 36), 1, 0xf0bccd)
		box(x + 5, y - 1, rand(2, 15), 1, 0xe5b2ca)
	for x in range(20, 311, 16):
		var tip := rand(43, 79)
		var w := rand(2, 5)
		_tower(x, tip, w, 0x604b92, 0x8362ac, 0xd3a1c3)
	for x in range(0, 320, 14):
		var h := rand(9, 22)
		box(x, FLOOR - h, 11, h, 0x64588f)
		gem(x + 5, FLOOR - h, 6, 12, 0x64588f)
	for x in [46, 109, 214, 286]:
		var tip := rand(75, 88)
		_tower(x - 9, tip - 14, 3, BLUE, 0x424073, 0xa99ed5)
		_tower(x + 8, tip - 12, 4, BLUE, 0x424073, 0xcd95c9)
		_tower(x, tip, 6, BLUE, 0x424073, 0xe6bec4)
	for i in 17:
		var x := rand(10, 310)
		var y := rand(76, 113)
		var w := rand(1, 4)
		gem(x, y, w, w * 2, 0x5f528a)
		line(x, y, x, y - w * 2, 0xbcb3dc)
	for s in [-1, 1]:
		_arcade(s)
	_rose()
	# A fractured stone bridge recedes into the rising mist.
	for x in range(3, 320, 25):
		var h := rand(0, 4)
		box(x, 105 + h, 24, 3, BLUE)
		for i in 6:
			box(x + i, 108 + h + i, 24 - 2 * i, 1, BLUE)
		box(x + 7, 114 + h, 10, 25, BLUE)
	for i in 16:
		box(rand(11, 305), rand(112, 131), rand(13, 42), 1, 0xa389be)
	haze(80, 0x191c40, 0.91)
	for s in [-1, 1]:
		_pillar(160 + s * 148, s)
	for x in range(0, 321, 24):
		box(x - 2, 124, 5, 15, DARK)
		box(x - 3, 126, 7, 1, 0x484971)
		gem(x, 121, 3, 5, DARK)
		gem(x, 121, 1, 2, 0x625687)
		line(x, 124, x + 11, 133, DARK, 2)
		line(x + 11, 133, x + 23, 124, DARK, 2)
	box(0, 134, 320, 5, DARK)
	box(0, 134, 320, 1, 0x373756)
	paving(0x161632, 0x5e6692, 0xcae6f4, 0xb38d72, 0x97cdf1)
	for x in range(20, 321, 40):
		for i in range(-2, 3):
			var w := 6 - absi(i) * 2
			gem(x + i * 4, 153, 2, w, DARK)
			gem(x + i * 4, 153, 1, w - 1, GLASS[absi(i)])


func _tower(x: int, tip: int, w: int, dark: int, face: int, glow_col: int) -> void:
	var y := tip - w * 4 - 3
	box(x - w, 0, 2 * w + 1, y, dark)
	box(x - w + 1, 0, w, y, face)
	for j in range(y - 8, 2, -12):
		box(x - w - 1, j, w * 2 + 3, 2, dark)
		box(x - w, j + 2, w * 2 + 1, 1, face)
		for i in range(-w + 1, w, 3):
			box(x + i, j + 4, 1, 3, glow_col if rand(0, 3) else face)
	for i in range(w + 2):
		box(x - w - 1 + i, y + i * 3, (w - i) * 2 + 3, 3, dark)
		box(x - w + i, y + i * 3, maxi(1, w - i), 3, face)
	box(x - w - 2, y, w * 2 + 5, 2, dark)
	box(x - w - 2, y + 2, w * 2 + 5, 1, face)
	box(x, tip - 7, 1, 8, dark)
	gem(x, tip + 2, 1, 2, glow_col)


func _arcade(s: int) -> void:
	# The underside of the transept frames the falling towers.
	for i in range(31, 133):
		var x := 160 + s * i
		var y := 13 + roundi(0.018 * pow(absf(i - 82), 2))
		box(x, 0, 1, y, DARK)
		box(x, y, 1, 4, BLUE)
		dot(x, y + 3, 0x977790)
		if i % 6 == 0:
			box(x, y, 1, 4, DARK)
	for dx in [46, 73, 129]:
		var x: int = 160 + s * dx
		var y: int = 64 + (dx % 7) * 3
		chain(x, 17, x, y, BLUE, 0xb28cb0)
		gem(x, y + 5, 4, 8, DARK)
		gem(x, y + 5, 2, 5, 0xcf9cb6)
		gem(x, y + 4, 1, 3, 0xffeed1)


func _rose() -> void:
	var x := ROSE.x
	var y := ROSE.y
	glow(x, y, 62, 0x8ac3fa, 0.89)
	oval(x, y, 39, 39, DARK)
	ring(x, y, 38, 0x916fa4)
	ring(x, y, 36, 0x554b88)
	ring(x, y, 33, 0xdeb090)
	ring(x, y, 31, 0x614983)
	for i in 12:
		var angle := TAU * i / 12
		var d := Vector2.from_angle(angle)
		var outer := ROSE + Vector2i((d * 36).round())
		gem(outer.x, outer.y, 2, 2, 0x966590)
		gem(outer.x, outer.y, 1, 1, 0xffdcad)
		var pane := ROSE + Vector2i((Vector2.from_angle(angle + PI / 12) * 26).round())
		oval(pane.x, pane.y, 3, 3, GLASS[2 + i % 2])
		gem(pane.x, pane.y, 1, 2, 0xf6c6db)
	# Inverse-map each pixel to its petal to avoid holes in the rotated panes.
	for dy in range(-31, 32):
		for dx in range(-31, 32):
			var pos := Vector2(dx, dy)
			var petal := roundi(pos.angle() * 12 / TAU)
			var local := pos.rotated(-petal * TAU / 12)
			var j := roundi(local.x)
			var k := roundi(absf(local.y))
			var w := roundi(5.3 * sin(PI * (j - 5) / 27.0))
			if k > w or j > 31 or j < 6:
				continue
			var col: int = GLASS[(absi(petal) % 2) * 2 + int(k < w - 1)]
			if k == 0 or j == 21:
				col = 0x49447a
			if j == 12 or (j == 26 and k == 0):
				col = 0xffe1bd
			dot(x + dx, y + dy, col)
	oval(x, y, 10, 10, DARK)
	ring(x, y, 9, 0xc697a1)
	ring(x, y, 6, 0x8d80b9)
	gem(x, y, 11, 2, 0xffcdab)
	gem(x, y, 4, 12, 0xffcdab)
	gem(x, y, 2, 7, 0xfff5d6)
	glow(x, y, 21, 0xffd1d4, 0.56)


func _pillar(x: int, s: int) -> void:
	for i in range(-13, 14):
		var col := 0x27244a if i % 6 else 0x3a3761
		box(x + i, 0, 1, FLOOR, DARK if absi(i) > 11 else col)
	box(x - 10 * s, 0, 2, FLOOR, 0x5b507b)
	for y in [36, 48, 98, 122, 130]:
		box(x - 15, y, 31, 8, DARK)
		box(x - 14, y + 1, 29, 1, 0xb48f91)
		box(x - 13, y + 3, 27, 3, 0x483662)
		box(x - 12, y + 5, 25, 1, 0x745477)
	glow(x, 75, 23, 0xa17eff, 0.47)
	gem(x, 75, 8, 20, DARK)
	gem(x, 75, 6, 17, 0xb28392)
	gem(x, 75, 5, 15, BLUE)
	gem(x, 75, 3, 12, 0x7991c9)
	gem(x, 75, 1, 8, 0xeed9dc)
