extends Node2D
## Focus is local to the duel, so HUD, sparks and the transfer effect keep moving.
const EchoMove = preload("res://combat/echo_move.gd")
const ICE := Color("6effec")
const SUN := Color("ffca60")
const SKY := Color("59cfff")
const CORAL := Color("ff7258")
const VIOLET := Color("d08bff")
const LIGHT := Color("fff9d2")
const INK := Color("0b2034")
var age := 60
var origin := Vector2.ZERO
var source := Vector2.ZERO
var skill: EchoMove
var fresh := false


func reset() -> void:
	age = 60
	skill = null
	queue_redraw()


func capture(hero_at: Vector2, foe_at: Vector2, what: EchoMove, acquired: bool) -> void:
	age = 0
	origin = hero_at - Vector2(0, 14)
	source = foe_at - Vector2(0, 34)
	skill = what
	fresh = acquired
	queue_redraw()


func step() -> void:
	if age < 40:
		age += 1
		queue_redraw()


static func star(c: CanvasItem, at: Vector2, size: int, ink: Color) -> void:
	var p := at.round()
	c.draw_rect(Rect2(p - Vector2(size, 0), Vector2(size * 2 + 1, 1)), ink)
	c.draw_rect(Rect2(p - Vector2(0, size), Vector2(1, size * 2 + 1)), ink)
	if size >= 4:
		c.draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), ink)


static func color_for(what: EchoMove) -> Color:
	if what.kind == EchoMove.Kind.HAMMER: return Color("ff994d")
	if what.kind == EchoMove.Kind.LIFT: return Color("7eedff")
	if what.kind == EchoMove.Kind.SNIP: return Color("ffb7d3")
	if what.skim():
		return SKY
	if what.crash():
		return CORAL
	return VIOLET if what.pillar() else SUN if what.radial() else ICE


static func seal(c: CanvasItem, p: Vector2, what: EchoMove, ink: Color) -> void:
	p = p.round()
	for i in range(-8, 9):
		var r := 8 - absi(i)
		c.draw_rect(Rect2(p.x - r, p.y + i, 2 * r + 1, 1), INK)
		c.draw_rect(Rect2(p.x - r, p.y + i, 1, 1), ink)
		c.draw_rect(Rect2(p.x + r, p.y + i, 1, 1), ink)
	if what == null:
		star(c, p, 2, ink)
	elif what.kind == EchoMove.Kind.HAMMER:
		c.draw_rect(Rect2(p+Vector2(-3,-4),Vector2(7,4)),ink)
		c.draw_rect(Rect2(p+Vector2(-1,0),Vector2(2,5)),ink)
	elif what.kind == EchoMove.Kind.LIFT:
		c.draw_line(p+Vector2(-3,3),p+Vector2(2,-4),ink,2)
		c.draw_line(p+Vector2(2,-4),p+Vector2(3,0),ink)
		c.draw_line(p+Vector2(2,-4),p+Vector2(-2,-2),ink)
	elif what.kind == EchoMove.Kind.SNIP:
		for side in [-1,1]:
			c.draw_line(p+Vector2(-3,3*side),p+Vector2(4,-3*side),ink)
			c.draw_rect(Rect2(p+Vector2(-3,side*3-1),Vector2(2,2)),ink)
	elif what.skim():
		for i in range(-5,6):
			var x := 2 - int(i*i*0.2)
			c.draw_rect(Rect2(p.x+x-2,p.y+i,3,1),ink)
			c.draw_rect(Rect2(p.x+x,p.y+i,1,1),LIGHT)
	elif what.crash():
		c.draw_rect(Rect2(p.x-1,p.y-5,3,8),LIGHT)
		c.draw_rect(Rect2(p.x-3,p.y-3,7,1),ink)
		for i in 5:
			for side in [-1,1]:
				c.draw_rect(Rect2(p.x+side*i-1,p.y+4-i,2,2),ink)
	elif what.pillar():
		# Bell, flared rim and clapper. Distinct even when the gold window overrides hue.
		c.draw_rect(Rect2(p + Vector2(-1, -5), Vector2(3, 2)), ink)
		c.draw_rect(Rect2(p + Vector2(-2, -3), Vector2(5, 4)), ink)
		c.draw_rect(Rect2(p + Vector2(-3, 1), Vector2(7, 1)), ink)
		c.draw_rect(Rect2(p + Vector2(-4, 2), Vector2(9, 1)), LIGHT)
		c.draw_rect(Rect2(p + Vector2(-1, 4), Vector2(3, 1)), LIGHT)
		c.draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 3)), LIGHT)
	elif what.radial():
		for i in range(-2, 3):
			var h := 7 - 3 * absi(i)
			c.draw_rect(Rect2(p.x + 2 * i, p.y + 2 - h, 1, h + 1), ink)
		c.draw_rect(Rect2(p.x - 2, p.y + 4, 5, 1), LIGHT)
	else:
		for i in range(-3, 4):
			c.draw_rect(Rect2(p.x + i, p.y - i, 2, 1), LIGHT)
			if i < 2:
				c.draw_rect(Rect2(p.x + i, p.y + 3 - i, 1, 1), ink)


func _draw() -> void:
	if age >= 38 or not skill:
		return
	var k := minf(1.0, age / 23.0)
	var fade := 1.0 - k
	var radius := 11.0 + 40.0 * (1 - pow(1 - k, 3))
	var ink := color_for(skill)
	draw_rect(Rect2(-5, -5, 330, 190), Color(0.01, 0.05, 0.15, fade * 0.68))
	for side in [-1, 1]:
		for i in 10:
			var dx := (i * 73 + age * 7) % 109
			var y := 37 + (i * 43) % 100
			var p := Vector2(160 + side * (185 - dx), y)
			draw_line(p, p + Vector2(34 * side, 0), Color(ink, 0.43 * fade), 1)
	if fade > 0:
		draw_arc(origin, radius, 0, TAU, 52, Color(ink, fade), 2)
		draw_arc(origin, radius + 3, 0, TAU, 52, Color(LIGHT, fade * 0.72), 1)
		for i in 12:
			var a := i * TAU / 12.0 + k * 0.8
			var d := Vector2.from_angle(a)
			var end := origin + d * (radius + 4 + 13 * (i % 3))
			draw_line(origin + d * (radius - 4), end, Color(ink, fade), 1)
			star(self, end, 3 if i % 2 else 1, Color(LIGHT, fade))
	if fresh and age < 24:
		var to: Vector2 = get_parent().hero.position - Vector2(0, 34)
		for j in range(6, -1, -1):
			var t := clampf((age - j) / 19.0, 0, 1)
			var point := source.lerp(to, t) - Vector2(0, 24 * sin(t * PI))
			if j == 0:
				seal(self, point, skill, ink)
			else:
				star(self, point, 1, Color(ink, 1.0 - j * 0.12))
