extends "res://art/pixels.gd"
## Shared 320 × 180 background art tools. No animation or game RNG during baking.
const FLOOR := 139


func blend(a: int, b: int, amount: float) -> int:
	return ink(a).lerp(ink(b), amount).to_rgba32() >> 8


func gradient(y: int, end: int, top: int, bottom: int) -> void:
	for row in range(y, end):
		var t := snappedf(float(row - y) / (end - y), 0.05)
		box(0, row, 320, 1, blend(top, bottom, t))


func glow(x: int, y: int, radius: int, col: int, strength: float) -> void:
	var tint := ink(col)
	for j in range(maxi(-radius, -y), mini(radius + 1, FLOOR - y)):
		var w := floori(sqrt(radius * radius - j * j))
		for i in range(maxi(-w, -x), mini(w + 1, 320 - x)):
			var d := sqrt(i * i + j * j) / radius
			var a := snappedf((1 - d) * (1 - d) * strength, 0.02)
			var base := img.get_pixel(x + i, y + j)
			img.set_pixel(x + i, y + j, base.lerp(tint, a))


# Lower contrast at eye level without flattening the focal point above the duel.
func haze(y: int, col: int, strength: float) -> void:
	var tint := ink(col)
	var layer := Image.create(320, FLOOR - y, false, Image.FORMAT_RGBA8)
	for j in FLOOR - y:
		tint.a = strength * smoothstep(0.0, 0.8, float(j) / (FLOOR - y))
		layer.fill_rect(Rect2i(0, j, 320, 1), tint)
	img.blend_rect(layer, Rect2i(0, 0, 320, FLOOR - y), Vector2i(0, y))


func stars(count: int, faint: int, bright: int) -> void:
	for i in count:
		var x := rand(0, 319)
		var y := rand(0, 85)
		if i % 16 == 0:
			box(x, y - 2, 1, 5, faint)
			box(x - 1, y, 3, 1, faint)
		dot(x, y, bright if i % 4 == 0 else faint)


func ring(x: int, y: int, r: int, col: int, gap := 0) -> void:
	# Reflect one octant to keep the structure perfectly symmetric at small radii.
	for i in range(floori(r * 0.70711) + 1):
		if gap > 0 and i % gap == 0:
			continue
		var j := roundi(sqrt(r * r - i * i))
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				dot(x + sx * i, y + sy * j, col)
				dot(x + sx * j, y + sy * i, col)


func gem(x: int, y: int, w: int, h: int, col: int) -> void:
	for j in range(-h, h + 1):
		var r := roundi(w * (1.0 - absf(float(j) / h)))
		box(x - r, y + j, r * 2 + 1, 1, col)


func chain(x: int, y: int, end_x: int, end_y: int, dark: int, light: int) -> void:
	var start := Vector2(x, y)
	var end := Vector2(end_x, end_y)
	var links := maxi(1, roundi(start.distance_to(end) / 7))
	for i in links:
		var a := Vector2i(start.lerp(end, float(i) / links).round())
		var b := Vector2i(start.lerp(end, (i + 0.7) / links).round())
		var c := Vector2i(start.lerp(end, (i + 1.0) / links).round())
		line(a.x - 1, a.y, b.x - 1, b.y, dark)
		line(a.x + 1, a.y, b.x + 1, b.y, dark)
		box(a.x - 1, a.y, 3, 1, dark)
		box(b.x - 1, b.y, 3, 1, dark)
		line(b.x, b.y - 1, c.x, c.y + 1, dark)
		dot(b.x + 1, b.y - 1, light)


# A shared, continuous contact edge at the physics floor. Chipped stone, brass
# fillets and inlaid lozenges repeat across the journey in the local palette.
func paving(shade: int, stone: int, edge: int, trim: int, jewel: int) -> void:
	box(0, FLOOR, 320, 180 - FLOOR, shade)
	var face := blend(shade, stone, 0.44)
	var bevel := blend(shade, stone, 0.72)
	var x := -8
	while x < 320:
		var w := rand(13, 28)
		box(x, FLOOR, w - 1, 6, stone)
		box(x, FLOOR, w - 1, 1, edge)
		box(x + 1, 140, w - 2, 1, blend(stone, edge, 0.37))
		box(x + 1, 144, w - 3, 1, bevel)
		box(x + 2, rand(141, 142), rand(1, 7), 1, bevel)
		box(x + w - 6, 143, rand(2, 4), 1, face)
		dot(x + w - 2, 139, stone)
		dot(x + w - 1, 139, bevel)
		if rand(0, 2) == 0:
			line(x + 2, 139, x + 4, 141, face)
			line(x + 4, 141, x + 3, 143, face)
		x += w
	for i in range(-20, 320, 20):
		box(i, 146, 19, 14, face)
		box(i + 1, 146, 17, 1, bevel)
		box(i + 2, 148, 15, 10, blend(face, shade, 0.35))
		box(i + 1, 161, 19, 14, blend(face, shade, 0.46))
	for i in range(0, 321, 40):
		box(i - 20, 153, 40, 1, blend(shade, trim, 0.49))
		gem(i, 153, 11, 7, shade)
		gem(i, 153, 9, 5, trim)
		gem(i, 153, 7, 4, shade)
		gem(i, 153, 2, 3, jewel)
		dot(i, 151, edge)
		for s in [-1, 1]:
			dot(i + s * 5, 153, trim)
			box(i + s * 12 - 1, 152, 3, 3, shade)
			dot(i + s * 12, 153, trim)
