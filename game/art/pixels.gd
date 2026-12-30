extends RefCounted
## Integer-only raster tools for drawing the prototype art once at load time.
var img: Image
var rng := RandomNumberGenerator.new()
var _colors := {}


func _init(w: int, h: int, art_seed := 0) -> void:
	img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	rng.seed = art_seed


func rand(a: int, b: int) -> int:
	return rng.randi_range(a, b)


func ink(rgb: int) -> Color:
	if not _colors.has(rgb):
		_colors[rgb] = Color.hex((rgb << 8) | 255)
	return _colors[rgb]


func dot(x: int, y: int, rgb: int) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, ink(rgb))


func box(x: int, y: int, w: int, h: int, rgb: int) -> void:
	img.fill_rect(Rect2i(x, y, w, h), ink(rgb))


func line(x: int, y: int, end_x: int, end_y: int, rgb: int, thickness := 1) -> void:
	var steps := maxi(1, maxi(absi(end_x - x), absi(end_y - y)))
	for i in range(steps + 1):
		var t := float(i) / steps
		box(roundi(lerpf(x, end_x, t)), roundi(lerpf(y, end_y, t)), thickness, thickness, rgb)


func oval(x: int, y: int, rx: int, ry: int, rgb: int) -> void:
	for j in range(-ry, ry + 1):
		var half := roundi(rx * sqrt(1.0 - pow(float(j) / ry, 2.0)))
		box(x - half, y + j, 2 * half + 1, 1, rgb)


func tex() -> ImageTexture:
	return ImageTexture.create_from_image(img)
