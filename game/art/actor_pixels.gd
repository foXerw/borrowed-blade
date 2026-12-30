extends RefCounted
## Original actor cels are palette indexed, on a one-character-per-pixel grid.
const Pixels = preload("res://art/pixels.gd")


static func paint(p: Pixels, rows: Array, palette: Dictionary, at := Vector2i.ZERO) -> void:
	for y in rows.size():
		var line: String = rows[y]
		for x in line.length():
			var key := line[x]
			if key != ".":
				p.dot(at.x + x, at.y + y, palette[key])


static func bake(cels: Dictionary, palette: Dictionary) -> Dictionary:
	var result := {}
	for key in cels:
		var rows: Array = cels[key]
		var width := 0
		for line in rows:
			width = maxi(width, line.length())
		var p := Pixels.new(width, rows.size())
		paint(p, rows, palette)
		result[key] = p.tex()
	return result


## The clasp stays pinned. Each column farther down the cloth lags the previous one.
static func mantle(c: Node2D, cloth: Texture2D, clasp: Vector2, phase: float, slope: float, ink: Color) -> void:
	var width := cloth.get_width()
	var size := Vector2(1, cloth.get_height())
	for col in width:
		var wave := sin(phase - col * 0.32) * 0.10
		var offset := Vector2(-col, roundi((slope + wave) * col))
		var source := Rect2(Vector2(width - 1 - col, 0), size)
		c.draw_texture_rect_region(cloth, Rect2(clasp + offset, size), source, ink)
