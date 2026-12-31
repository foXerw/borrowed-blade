extends RefCounted
## Threat marks and moving strikes are derived from the Warden's measured footprint.
const Rune = preload("res://art/resonance.gd")
const Warden = preload("res://actors/warden/warden.gd")
const BLUE := Color("60efff")
const EMBER := Color("ff7953")
const INK := Color("110f28")
const FOAM := Color("fffae7")


static func disc(c: Node2D, at: Vector2, angle: float, radius: int, tone: Color) -> void:
	for side in [0.0, PI]:
		var a: float = angle + side
		c.draw_arc(at, radius, a, a + 2.25, 12, INK, 5)
		c.draw_arc(at, radius, a, a + 2.25, 12, tone, 3)
		c.draw_arc(at, radius + 1, a, a + 1.7, 10, FOAM, 1)
		c.draw_line(at, at + Vector2.from_angle(a) * radius, tone, 2)
	Rune.star(c, at, 2, FOAM)


static func warn(c: Node2D, w: Warden) -> void:
	var attack := w.state == Warden.Mode.LUNGE
	if not attack and w.state != Warden.Mode.TELL:
		return
	var zone := w.danger()
	zone.position -= w.position
	var skim := w.technique.skim()
	var tone := BLUE if skim else EMBER
	if attack:
		if skim:
			var at := zone.get_center() - Vector2(0, 1)
			# Keep the whole edge legible even when the wheel is edge-on.
			c.draw_rect(Rect2(zone.position.x, -2, zone.size.x, 2), Color(BLUE, 0.68))
			var tip_x := zone.end.x - 2 if w.facing > 0 else zone.position.x
			c.draw_rect(Rect2(tip_x, -5, 2, 5), FOAM)
			for i in 3:
				var p := at + Vector2(-w.facing * 7, i * 4 - 3)
				c.draw_line(p, p - Vector2(w.facing * (12 + i * 4), 0), Color(BLUE, 0.55), 1)
			disc(c, at, w.frame * w.facing * 0.81, 7, tone)
		else:
			_impact(c, zone, w.frame)
		return
	var k := float(w.frame) / w.technique.tell_ticks
	var glow := Rune.SUN if w.gold() else tone
	var center := zone.get_center().x
	var width := roundi(zone.size.x)
	var x := roundi(zone.position.x)
	var fill := roundi(width * k)
	c.draw_rect(Rect2(x, -3, width, 3), INK)
	if skim:
		var left := x if w.facing > 0 else x + width - fill
		c.draw_rect(Rect2(left, -3, fill, 2), glow)
		# A spectral return originates on the opposite shore. The arrows show
		# the follow-through beyond the solid contact marker.
		for i in 4:
			var tip := Vector2(center + w.facing * (19 + i * 10), -4)
			for side in [-1, 1]:
				c.draw_line(tip - Vector2(w.facing * 3, side * 2), tip, Color(glow, 0.88), 1)
		var from := Vector2(13 * w.facing, -21)
		if w.tide.reversed:
			from.x = clampf(w.tide.mark - w.facing * 72, 10, 310) - w.position.x
		var p := from.lerp(Vector2(center, -7), k * k)
		p.y -= 14 * sin(k * PI)
		disc(c, p.round(), w.frame * 0.37, 5, glow)
	else:
		c.draw_rect(Rect2(roundi(center - fill * 0.5), -3, fill, 2), glow)
		c.draw_rect(zone, Color(EMBER, 0.12))
		for i in 3:
			var y := -27 + i * 7 + (w.frame % 7)
			for side in [-1, 1]:
				c.draw_line(Vector2(center + side * 4, y - 3), Vector2(center, y), glow, 1)
	for edge in [x, x + width - 2]:
		c.draw_rect(Rect2(edge, -9, 2, 9), glow)
	var at := Vector2(0, -55 if not w.is_boss() else -62)
	# Hold the glyph over the landing point during a leap, clear of the moving body.
	if w.airborne():
		at = Vector2(center, -77)
	var r := 10 + roundi(8 * (1.0 - k))
	c.draw_arc(at, r, -PI * 0.5, TAU * k - PI * 0.5, 36, glow, 1)
	Rune.seal(c, at, w.technique, glow)
	if w.gold():
		c.draw_arc(at, 11, 0, TAU, 36, Rune.LIGHT, 2)
		for side in [-1, 1]:
			Rune.star(c, at + Vector2(side * 15, 0), 4, Rune.SUN)
		c.draw_rect(Rect2(x, -4, width, 1), Rune.LIGHT)


static func _impact(c: Node2D, zone: Rect2, frame: int) -> void:
	var left := int(zone.position.x)
	var width := int(zone.size.x)
	c.draw_rect(Rect2(left, -3, width, 3), EMBER)
	c.draw_rect(Rect2(left, -2, width, 1), FOAM)
	for i in range(3, width, 5):
		var h := maxi(2, int(zone.size.y) - frame * 2 - (i * 7 % 6))
		var p := Vector2(left + i, -h)
		c.draw_line(Vector2(left + i, -2), p, Color("b72545"), 4)
		c.draw_line(Vector2(left + i, -2), p, EMBER, 2)
		c.draw_rect(Rect2(p, Vector2(1, 2)), FOAM)


static func wake(c: Node2D, w: Warden) -> void:
	var x := roundi(w.tide.mark - w.position.x)
	var dir := w.tide.wake_dir
	var half := w.tide.skim.threat_px
	c.draw_rect(Rect2(x - half, -2, half * 2, 2), BLUE)
	for i in 3:
		var p := Vector2(x - dir * 5 + i * dir * 5, -7)
		for side in [-1, 1]:
			c.draw_line(p, p - Vector2(dir * 3, side * 2), FOAM, 1)


static func crossing(c: Node2D, w: Warden) -> void:
	var k := float(w.frame) / Warden.Tide.CROSS_TICKS
	var sign_x := signf(w.tide.landing - w.tide.start)
	var mark := Vector2(w.tide.landing - w.position.x, -2)
	c.draw_line(mark - Vector2(20, 0), mark + Vector2(20, 0), BLUE, 2)
	for j in 15:
		var wave := (w.frame * 3 + j * 17) % 46
		var root := Vector2(-sign_x * j * 6, -4 - wave)
		c.draw_line(root, root + Vector2(-sign_x * 8, 0), Color(BLUE, (1 - k) * 0.75), 1)
		if j % 3 == 0:
			Rune.star(c, root, 2, Rune.SUN)
	c.draw_arc(mark, 17 + 3 * sin(k * PI), PI, TAU, 28, Color(BLUE, k), 1)
