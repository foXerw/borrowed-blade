extends RefCounted
## The slash is a tapered fan. Its leading edge follows the wrist to the strike radius.
const STEEL := Color("171d35")
const EDGE := Color("fffada")
const GOLD := Color("ffb34a")


static func ribbon(c: Node2D, center: Vector2, radius: float, a: float, b: float, tint: Color, weight: float) -> void:
	if absf(b - a) < 0.02:
		return
	var colors := [Color(tint, 0.18), Color(tint, 0.56), tint, EDGE]
	for band in 4:
		var verts := PackedVector2Array()
		var inner := PackedVector2Array()
		for j in 21:
			var t := j / 20.0
			var n := Vector2.from_angle(lerpf(a, b, t))
			var w := weight * (1.0 - band * 0.29) * sin(t * 1.9)
			var r := radius * (0.78 + 0.22 * t) - 1.0 * band
			verts.append(center + n * r)
			inner.append(center + n * (r - w - 0.3))
		inner.reverse()
		verts.append_array(inner)
		c.draw_colored_polygon(verts, colors[band])


static func sword(c: Node2D, pivot: Vector2, angle: float, length: float, tint: Color, heavy := false) -> void:
	var d := Vector2.from_angle(angle)
	var n := Vector2(-d.y, d.x)
	var guard := pivot + d * 4
	var tip := pivot + d * length
	var width := 3 if heavy else 2
	c.draw_line(pivot - d * 4, guard, STEEL, 4)
	c.draw_line(pivot - d * 4, pivot, GOLD, 2)
	c.draw_line(guard - n * 4, guard + n * 4, STEEL, 3)
	c.draw_line(guard - n * 4, guard + n * 4, GOLD, 2)
	if length > 5:
		var shoulder := tip - d * minf(5.0, (length - 4) * 0.42)
		var points := PackedVector2Array([guard - n * width, shoulder - n * width,
				tip, shoulder + n * width, guard + n * width])
		c.draw_colored_polygon(points, tint)
		c.draw_line(guard, tip, EDGE, 2)
		c.draw_line(guard - n * width, shoulder - n * width, tint.lightened(0.55), 1)
	c.draw_rect(Rect2(guard.round() - Vector2.ONE, Vector2(3, 3)), GOLD)
	c.draw_rect(Rect2(guard.round(), Vector2.ONE), EDGE)
	c.draw_rect(Rect2(pivot.round() - Vector2(2, 2), Vector2(5, 5)), STEEL)
	c.draw_rect(Rect2(pivot.round() - Vector2.ONE, Vector2(3, 3)), Color("64769a"))
	c.draw_rect(Rect2(pivot.round() - Vector2.ONE, Vector2(3, 1)), Color("c5edee"))
	c.draw_rect(Rect2(pivot.round() - Vector2(1, 0), Vector2(1, 2)), GOLD)


static func hero(c: Node2D, cut: int, frame: int, move: Resource, bob: int) -> void:
	var tint: Color = [Color("59ddf7"), Color("7bffe0"), Color("ffad34")][cut]
	var start: float = [-1.55, 0.85, -2.25][cut]
	var end: float = [0.65, -1.3, 0.62][cut]
	var age: int = frame - move.windup
	# The soles are at local y=0. Stop the downswing there, even with a deep crouch.
	var center := Vector2(4, -12 + bob)
	if cut == 1 and age > 0:
		center.x += clampi(mini(age * 2, move.active + 6 - age), 0, 4)
	elif cut == 0 and age < 0:
		center.x += 2
	var radius := maxf(7.0, move.reach - center.x)
	var floor_angle := asin(clampf((-center.y - 0.5) / radius, 0.0, 1.0))
	start = minf(start, floor_angle)
	end = minf(end, floor_angle)
	# The first active frame must already cross a target at torso height.
	var t := clampf(float(age) / maxi(1, move.active - 1), 0, 1)
	var contact: float = [-0.18, -0.08, -0.14][cut]
	var a := lerpf(contact, end, 1 - pow(1.0 - t, 2))
	var length := radius - 2.0
	if age < 0:
		var ready: float = float(frame + 1) / move.windup
		a = lerpf(-0.68, start, ready)
		if cut == 2:
			center += Vector2(-9, -2) * ready
		length *= 0.42 + 0.58 * ready
	elif age < move.active + 5:
		var fade := clampf((age - move.active + 1) / 5.0, 0, 1)
		var tail := lerpf(start, end, fade)
		ribbon(c, center, radius, tail, a, tint, 14 if cut == 2 else 10)
		if cut == 2:
			ribbon(c, center, radius + 2, tail, a - 0.3, Color("ff733550"), 2)
			var spark: int = age - move.active + 2
			if spark >= 0:
				var land := center + Vector2.from_angle(end) * radius
				for i in 4:
					var v := Vector2(i - 1.5, -1 - i % 3)
					var p := land + v * spark + Vector2(0, spark * spark * 0.18)
					if p.y < 0.0:
						c.draw_line(p.round(), (p + v).round(), EDGE if spark < 2 else tint, 1)
	if age >= move.active:
		length = maxf(5, length * (1 - (age - move.active) * 0.10))
		a = lerpf(end, -0.5, clampf((age - move.active - 2) / 8.0, 0, 1))
	sword(c, center + Vector2.from_angle(a) * 2, a, length, tint, cut == 2)
