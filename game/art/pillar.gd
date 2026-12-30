extends RefCounted
## Rectangles come directly from the locked attack or return-cast footprint.
const Rune = preload("res://art/resonance.gd")
const PLUM := Color("602e96")
const ORCHID := Color("af5fff")
const GLASS := Color("ffdfff")


static func mark(c: Node2D, zone: Rect2, progress: float, gold: bool, returned := false) -> void:
	var x := roundi(zone.get_center().x)
	var floor_y := roundi(zone.end.y)
	var rise := roundi(zone.size.y)
	var width := roundi(zone.size.x)
	var left := roundi(zone.position.x)
	var top := floor_y - rise
	var tone := Rune.SUN if gold else (Rune.ICE if returned else Rune.VIOLET)
	c.draw_rect(zone, Color(PLUM, 0.18 + progress * 0.11))
	c.draw_rect(Rect2(left, floor_y - 3, width, 3), PLUM)
	var fill := roundi(width * progress * 0.5)
	c.draw_rect(Rect2(x - fill, floor_y - 3, fill * 2, 2), tone)
	for side in [-1, 1]:
		var edge := left if side < 0 else left + width - 1
		c.draw_rect(Rect2(edge, top, 1, rise), Color(tone, 0.52))
		c.draw_rect(Rect2(edge, floor_y - 10, 1, 10), tone)
		for i in 4:
			var y := floor_y - (int(progress * 35) + i * 17) % 68 - 5
			c.draw_rect(Rect2(edge - 1, y, 3, 3), tone)
		Rune.star(c, Vector2(edge, top), 3 if gold else 2, tone)
	# A diamond descends to the center; the footprint never follows the target.
	var tip := Vector2(x, top + roundi(15.0 * progress))
	for i in range(-6, 7):
		var half := 3 - absf(i * 0.5)
		c.draw_rect(Rect2(tip.x - floori(half), tip.y + i, floori(half) * 2 + 1, 1), tone)
	c.draw_rect(Rect2(tip.x, tip.y - 3, 1, 7), Rune.LIGHT)
	if gold:
		c.draw_rect(Rect2(left, floor_y - 4, width, 1), Rune.LIGHT)


static func burst(c: Node2D, zone: Rect2, age: int, fade := 1.0, returned := false) -> void:
	if fade <= 0.0:
		return
	var x := roundi(zone.get_center().x)
	var bottom := roundi(zone.end.y)
	var top := roundi(zone.position.y)
	var height := bottom - top
	var half := roundi(zone.size.x * 0.5)
	var tone := Rune.ICE if returned else Rune.VIOLET
	c.draw_rect(zone, Color(ORCHID, 0.46 * fade))
	for side in [-1, 1]:
		var edge: int = x + side * half
		c.draw_rect(Rect2(edge - (1 if side == 1 else 0), top, 1, height), Color(tone, fade))
		for i in 5:
			var dx := 3 + (i * 7 + 3) % (half - 3)
			var u := (i * 17 + age * 6) % (height - 8)
			var p := Vector2(x + side * dx, bottom - u - 4)
			c.draw_rect(Rect2(p.x, p.y - 4, 1, 7), Color(GLASS if i % 2 else tone, fade))
			if i == 3:
				Rune.star(c, p, 3, Color(tone, fade))
	var inner := maxi(1, 7 - age)
	for band in 3:
		var w := maxi(2, inner + 4 - band * 3)
		var color: Color = [Rune.VIOLET, GLASS, Color.WHITE][band]
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(x - w, top), Vector2(x + w, top), Vector2(x + w - 1, bottom - 12),
			Vector2(x + w + 3, bottom), Vector2(x - w - 3, bottom), Vector2(x - w + 1, bottom - 12),
		]), Color(color, fade))
	Rune.star(c, Vector2(x, top), maxi(2, 8 - age), Color(GLASS, fade))
	c.draw_rect(Rect2(x - half, bottom - 2, 2 * half, 2), Color(tone, fade))
