extends "res://art/world_canvas.gd"
## Static landscape layers, panning at distinct integer offsets.
const Layout = preload("res://art/path_layout.gd")
const Trail = preload("res://art/trail.gd")
const Grove = preload("res://art/world_grove.gd")
const Foundry = preload("res://art/world_foundry.gd")
const Chapel = preload("res://art/world_chapel.gd")
const REGIONS := [Grove, Foundry, Chapel]
const SKY_WIDTH := 500
const RIDGE_WIDTH := 720
const DARK := [0x09152a, 0x150e20, 0x13132b]
const STONE := [0x2a4b5e, 0x663444, 0x454770]
const FOLIAGE := [0x398570, 0xb8502e, 0x8075ba]
const RIM := [0xa9edb0, 0xffbc66, 0xb9dafd]


func sky(region: int) -> void:
	# Continue each vista into the wing on either side. Its landmarks travel
	# only 180 pixels during the entire crossing, never wrapping into a repeat.
	var vista = REGIONS[region].new(320, 180, 814)
	vista.paint()
	img.blit_rect(vista.img, Rect2i(0, 0, 320, 139), Vector2i(90, 0))
	vista.img.flip_x()
	img.blit_rect(vista.img, Rect2i(230, 0, 90, 139), Vector2i.ZERO)
	img.blit_rect(vista.img, Rect2i(0, 0, 90, 139), Vector2i(410, 0))
	box(0, 139, SKY_WIDTH, 41, DARK[region])
	var veil := Image.create(SKY_WIDTH, 180, false, Image.FORMAT_RGBA8)
	veil.fill(Color("07102645"))
	img.blend_rect(veil, Rect2i(0, 0, SKY_WIDTH, 180), Vector2i.ZERO)


func ridge(region: int) -> void:
	var shade: int = DARK[region]
	var face: int = STONE[region]
	for x in range(-12, RIDGE_WIDTH + 34, 111):
		var y := rand(98, 126)
		match region:
			0:
				for i in 12:
					var h := rand(9, 32)
					var dx := x + rand(-15, 15)
					line(dx, y + 37, dx + rand(-13, 9), y - h, shade, 3)
					Trail._leaves(self, dx, y - h, rand(4, 15), shade)
			1:
				for i in 3:
					var top := y - rand(0, 42)
					box(x + i * 12, top, 11, 172 - top, shade)
					box(x + i * 12 - 1, top, 13, 2, face)
					for row in range(top + 4, 132, 11):
						box(x + i * 12 + 2, row, 2, 5, face)
						box(x + i * 12 + 7, row, 2, 5, face)
				chain(x - 30, 0, x + 22, y, shade, face)
			2:
				for i in range(-43, 44):
					var dy := roundi(0.037 * i * i)
					box(x + i, y - dy, 1, 156 - y + dy, shade)
					dot(x + i, y - dy, face)
				for dx in [-43, 43]:
					var top := y - 69
					box(x + dx - 3, top, 7, 74, shade)
					gem(x + dx, top, 7, 15, shade)
					gem(x + dx, top, 2, 9, face)
	for x in range(0, RIDGE_WIDTH, 7):
		oval(x, 153, rand(6, 15), rand(6, 27), shade)
	box(0, 153, RIDGE_WIDTH, 27, shade)


func terrain(layout: Layout, region: int) -> void:
	var shade: int = DARK[region]
	var stone: int = STONE[region]
	var tint: int = FOLIAGE[region]
	var rim: int = RIM[region]
	for rect in layout.floors:
		var x := rect.position.x
		var y := rect.position.y
		var w := rect.size.x
		box(x, y, w, 35, shade)
		for j in range(0, w, 13):
			var tile := mini(12, w - j)
			box(x + j, y + 1, tile, 9, stone)
			box(x + j, y + 11, tile, 7, blend(shade, stone, 0.6))
			box(x + j, y + 9, tile, 1, blend(shade, stone, 0.32))
			box(x + j, y + 5, mini(tile, rand(2, 7)), 1, tint)
		for i in w:
			box(x + i, y, 1, rand(2, 4), tint)
			dot(x + i, y, rim)
			if i % 13 == 0:
				dot(x + i, y, stone)
		for edge in [x, x + w - 1]:
			box(edge, y, 1, 12, tint)
			box(edge, y, 1, 5, rim)
		if region == 0:
			for xx in range(x + 17, x + w - 14, 41):
				for j in 6:
					line(xx + j, y - 1, xx + j * 2 - 3, y - rand(2, 7), tint)
				dot(xx + 3, y - 5, rim)
	# Optional route: slim, gold-capped pass-through ledges with readable ends.
	for step in layout.platforms:
		var x := step.position.x
		var y := step.position.y
		var w := step.size.x
		box(x - 1, y - 1, w + 2, 8, 0x0c1023)
		box(x, y, w, 5, stone)
		box(x, y, w, 1, 0xffe298)
		box(x, y + 1, w, 1, 0xc07943)
		for i in range(4, w - 3, 6):
			box(x + i, y + 3, 4, 1, tint)
		for i in [x + 3, x + w - 4]:
			gem(i, y + 5, 4, 6, 0x121024)
			gem(i, y + 4, 3, 5, 0xad5d39)
			gem(i, y + 3, 1, 3, 0xffda76)
			if region == 0:
				for j in range(y + 10, y + rand(14, 24), 3):
					box(i, j, 1, 3, 0x103341)
					box(i + (-1 if j % 2 else 0), j, 2, 2, tint)
			elif region == 1:
				chain(i, y + 10, i, y + 24, shade, tint)
			else:
				gem(i, y + 16, 2, 4, tint)
				gem(i, y + 16, 1, 3, rim)
		# A small upward chevron is visible even against a bright sky.
		var mid := step.get_center().x
		line(mid - 3, y + 7, mid, y + 4, 0x0c1023, 2)
		line(mid, y + 4, mid + 3, y + 7, 0x0c1023, 2)
		dot(mid, y + 4, 0xffc15b)
		dot(mid - 1, y + 5, 0xffc15b)
		dot(mid + 1, y + 5, 0xffc15b)
	for pos in layout.beacons:
		_post(pos.x, pos.y)
	Trail._shrine(self, Layout.BELL.x, Layout.BELL.y)
	for dx in [-27, 28]:
		gem(Layout.BELL.x + dx, Layout.BELL.y - 31, 4, 7, 0x331928)
		gem(Layout.BELL.x + dx, Layout.BELL.y - 31, 2, 5, rim)


func _post(x: int, y: int) -> void:
	box(x - 3, y - 19, 7, 19, 0x0c1224)
	box(x - 1, y - 16, 3, 15, 0x45455a)
	box(x - 5, y - 17, 11, 3, 0x151326)
	box(x - 4, y - 17, 9, 1, 0xdf8a4a)
	box(x - 4, y - 3, 9, 3, 0x252338)
	gem(x, y - 22, 5, 7, 0x140f25)
	gem(x, y - 22, 3, 5, 0x586075)
	gem(x, y - 22, 1, 3, 0xbc9784)
