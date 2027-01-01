extends RefCounted
## Draw in the player's local facing space. Ground crests share the combat radius.
const Blade = preload("res://art/blade.gd")
const Rune = preload("res://art/resonance.gd")
const EchoMove = preload("res://combat/echo_move.gd")
const Pillar = preload("res://art/pillar.gd")
const WHITE := Color("ffffdd")
const AQUA := Color("53ffe3")
const BLUE := Color("20afe0")
const AMBER := Color("ffb238")


static func armed(c: Node2D, what: EchoMove, clock: float, bob: int, dash: bool) -> void:
	var ink := Rune.color_for(what)
	var pivot := Vector2(5, -9 + bob)
	var a := -2.98 if dash else -0.79 + 0.04 * sin(clock * 4)
	var tip := pivot + Vector2.from_angle(a) * 17
	c.draw_line(pivot, tip, Color(ink, 0.20), 8)
	Blade.sword(c, pivot, a, 17, ink, what.radial())
	Rune.star(c, tip, 2 if sin(clock * 8) < 0 else 4, WHITE)
	for i in 4:
		var u := fmod(clock * 1.4 + i * 0.25, 1.0)
		var at := pivot.lerp(tip, u) + Vector2(3 * sin(i + clock * 4), -u * 8.0)
		c.draw_rect(Rect2(at.round(), Vector2.ONE), ink)


static func cast(c: Node2D, what: EchoMove, tick: int) -> void:
	var age := tick - what.windup
	if what.pillar():
		_pillar(c, age, what)
		return
	var hue := Rune.color_for(what)
	var pivot := Vector2(7, -11)
	if age < 0:
		var k := float(tick + 1) / what.windup
		var end := pivot + Vector2.from_angle(-2.05) * (20 + 8 * k)
		Blade.sword(c, pivot, -2.05, 20 + 8 * k, hue, true)
		for i in 8:
			var d := Vector2.from_angle(i * TAU / 8 + k)
			c.draw_line(end + d * 3, end + d * (17 - k * 11), hue, 1)
		Rune.star(c, end, 3 + int(5 * k), WHITE)
		return
	var fade := clampf(1.0 - float(age - what.active + 1) / 7.0, 0, 1)
	if what.kind in [EchoMove.Kind.LIFT,EchoMove.Kind.SNIP,EchoMove.Kind.HAMMER]:
		# The arena draws the moving shuttle, wave and locked hammer in world
		# space. The hand follows the move without a second rush-shaped trace.
		var u := clampf(float(age+1)/what.active,0,1)
		var angle := lerpf(0.45,-1.26,u) if what.kind==EchoMove.Kind.LIFT else lerpf(-1.25,0.5,u)
		Blade.sword(c,pivot,angle,7+12*fade,hue,true)
	elif what.skim() or what.crash():
		_sea(c,what,tick,fade)
		Blade.sword(c,pivot,0.44 - (1-fade),7+18*fade,hue,what.crash())
	elif what.radial():
		_quake(c, age, what, fade)
		Blade.sword(c, pivot, 0.60 - 1.2 * (1 - fade), 5 + 14 * fade, AMBER, true)
	else:
		_rush(c, age, what, fade)
		Blade.sword(c, pivot, -0.10 - (1 - fade) * 0.65, 5 + 36 * fade, AQUA, true)


static func _pillar(c: Node2D, age: int, what: EchoMove) -> void:
	# Frame is relative to the arena. Account for the hero's mirrored canvas and jump.
	var frame := (c.get_parent() as Node2D).transform * c.transform
	var zone := EchoMove.column(frame.affine_inverse() * what.target, what.reach)
	var pivot := Vector2(7, -11)
	if age < 0:
		var k := 1.0 + (age + 1.0) / what.windup
		Pillar.mark(c, zone, k, false, true)
		Blade.sword(c, pivot, -1.40, 16 + k * 9, Rune.VIOLET, true)
		Rune.star(c, pivot + Vector2(4, -16 - k * 9), 4, Rune.LIGHT)
	else:
		var fade := clampf(1.0 - float(age - what.active + 1) / 6.0, 0, 1)
		Pillar.burst(c, zone, age, fade, true)
		Blade.sword(c, pivot, 0.40 - (1.0 - fade), 5 + 16 * fade, Rune.VIOLET, true)


static func _rush(c: Node2D, age: int, what: EchoMove, fade: float) -> void:
	if fade <= 0:
		return
	var reach := float(what.reach)
	var center := Vector2(2, -13)
	var tip := Vector2(reach, -17)
	for i in 8:
		var h := -31 + i * 4
		var start := -12 - ((i * 11 + age * 4) % 28)
		c.draw_line(Vector2(start, h), Vector2(-6, h), Color(AQUA, fade * 0.73), 1)
	for band in 3:
		var half := 12 - band * 4
		var end := tip - Vector2(band * 2, 0)
		var tone: Color = [Color(BLUE, 0.65), AQUA, WHITE][band]
		tone.a *= fade
		c.draw_colored_polygon(PackedVector2Array([Vector2(7, -15 - half),
				end - Vector2(14, half * 0.5), end + Vector2(5, 0),
				end + Vector2(-14, half * 0.5), Vector2(7, -15 + half), center + Vector2(12, -2)]), tone)
	var a := -0.17 + minf(age, 7) * 0.065
	Blade.ribbon(c, center, reach - 1, -1.02 * fade, a, Color(AQUA, 0.75 * fade), 7)
	Blade.ribbon(c, center, reach - 4, 0.63 * fade + 0.32, a, Color(BLUE, 0.8 * fade), 6)
	Rune.star(c, tip, ceili(9 * fade), WHITE)


static func _quake(c: Node2D, age: int, what: EchoMove, fade: float) -> void:
	if fade <= 0:
		return
	var r := what.wave_radius(what.windup + age)
	for side in [-1, 1]:
		c.draw_line(Vector2(0, -2), Vector2(side * r, -2), Color(AMBER, fade), 3)
		for x in range(5, r, 9):
			var h := maxi(2, 24 - int((r - x) * 0.36) - ((x * 13) % 6))
			h = maxi(3, roundi(h * fade))
			var tip := Vector2(side * (x + 4), -h)
			var base := Vector2(side * x, -2)
			c.draw_colored_polygon(PackedVector2Array([base - Vector2(5, 0),
					tip, base + Vector2(5, 0)]), Color(AMBER, fade * 0.7))
			c.draw_line(base, tip, Color(WHITE, fade), 2)
			if x % 2:
				Rune.star(c, tip + Vector2(0, -5), 2, AQUA)
		var end := Vector2(side * r, -4)
		c.draw_line(end, end - Vector2(side * 12, 27 * fade), Color(AQUA, fade), 3)
		c.draw_line(end, end - Vector2(side * 20, 18 * fade), Color(WHITE, fade), 1)
		Rune.star(c, end, 4, WHITE)


static func _sea(c: Node2D, what: EchoMove, tick: int, fade: float) -> void:
	if fade <= 0:
		return
	var frame := (c.get_parent() as Node2D).transform * c.transform
	var area := (frame.affine_inverse() * what.return_box(tick)).abs()
	var base := Vector2(area.get_center().x,area.end.y).round()
	var ink := Color(Rune.color_for(what),fade)
	var core := Color(WHITE,fade)
	var age := tick-what.windup
	if what.skim():
		# Crescent edge follows the same advancing collider even during a jump.
		var side := what.flight * signi(roundi(frame.x.x))
		for i in range(-23,24):
			var x := base.x + side * (10-roundi(i*i*0.04))
			var y := base.y-24+i
			var tail := 4+roundi((24-absi(i))*0.89)
			c.draw_rect(Rect2(x-(tail if side>0 else 0),y,tail,1),Color(BLUE,fade*0.33))
			c.draw_rect(Rect2(x-(6 if side>0 else 0),y,6,1),ink)
			c.draw_rect(Rect2(x-1,y,2,1),core)
			if (i+age)%7 == 0:
				c.draw_rect(Rect2(x-31*side-3,y,10,1),ink)
		Rune.star(c,base+Vector2(side*7,-24),5,core)
	else:
		var r := roundi(area.size.x/2)
		var drop := maxi(0,50-12*age)
		var head := base-Vector2(0,drop+8)
		c.draw_rect(Rect2(head.x-6,base.y-58,13,58-drop),Color(Rune.CORAL,fade*0.4))
		c.draw_rect(Rect2(head.x-2,base.y-58,5,58-drop),core)
		for d in [-1,1]:
			c.draw_line(head,head+Vector2(10*d,-9),ink,5)
			c.draw_line(head,head+Vector2(10*d,-9),core,2)
			for i in range(2,r,5):
				var h := roundi((6+((i*7)%12))*fade)
				var start := base+Vector2(i*d,0)
				c.draw_line(start,start+Vector2(4*d,-h),ink,4)
			var edge := base+Vector2(d*r,-3)
			c.draw_line(base,edge,core,3)
			Rune.star(c,edge,5,core)
			c.draw_line(edge,edge+Vector2(d*5,-13),ink,2)
		Rune.star(c,head,8,core)
