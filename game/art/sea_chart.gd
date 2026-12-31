extends RefCounted
## Silhouettes in the charts imitate the landmarks in the actual arenas.
const Rune = preload("res://art/resonance.gd")
const COLORS := [Color("6ceaff"), Color("ffcc69"), Color("ff8066")]
const SHADE := Color("192339")
const PALE := Color("fff3d5")


static func island(c: Node2D, origin: Vector2, id: int, lit: bool) -> void:
	c.draw_set_transform(origin)
	var tint: Color = COLORS[id]
	var rock := Color("383955").lerp(tint,0.15)
	var sea := Color("1b3052").lerp(tint,0.26)
	for y in range(-17,7):
		var w := floori(sqrt(169.0 - (y+5)*(y+5)))
		c.draw_rect(Rect2(-w,y,w*2+1,1),Color(tint,0.22 if lit else 0.1))
	for s in [-1,1]:
		for n in 11:
			var x: int = int(n*0.75)+15 if id == 1 else 12-n
			c.draw_rect(Rect2(x*s-2,6-n,6,3),rock)
			c.draw_rect(Rect2(x*s,6-n,2,1),sea)
	for i in range(3):
		c.draw_rect(Rect2(-27+i*6,7+i*2,54-i*12,1),sea)
		c.draw_rect(Rect2(-16+i*4,7+i*2,8+i,1),tint)
	match id:
		0:
			c.draw_rect(Rect2(-5,-11,9,17),SHADE)
			c.draw_rect(Rect2(-4,-8,3,13),tint)
			c.draw_rect(Rect2(-6,-13,11,4),rock)
			c.draw_rect(Rect2(-3,-15,5,4),PALE)
			c.draw_rect(Rect2(-5,-16,9,1),tint)
			for i in 4:
				c.draw_rect(Rect2(i-5,-17-i,10-i*2,1),rock)
			Rune.star(c,Vector2(0,-13),5,PALE)
			for x in range(7,28):
				c.draw_rect(Rect2(x,-13+int(x*0.12),1,1+int(x*0.18)),Color(tint,1-x/30.0))
		1:
			for n in 4:
				var a := n*PI/2-0.45
				var axis := Vector2.from_angle(a)
				for i in range(2,12):
					var p := (Vector2(0,-8)+axis*i).round()
					c.draw_rect(Rect2(p.x,p.y,2,3),tint)
					c.draw_rect(Rect2(p.x-1,p.y,1,1),PALE)
			c.draw_rect(Rect2(-2,-8,5,14),rock)
			Rune.star(c,Vector2(0,-8),4,PALE)
		2:
			for n in range(-2,3):
				var h := 17-5*absi(n)
				c.draw_rect(Rect2(n*7-3,6-h,6,h),rock)
				c.draw_rect(Rect2(n*7-3,6-h,2,h),tint)
				c.draw_rect(Rect2(n*7-4,6-h,8,1),PALE)
			Rune.star(c,Vector2(0,-16),5,tint)
	if lit:
		for s in [-1,1]:
			Rune.star(c,Vector2(32*s,-4),3,tint)
	c.draw_set_transform(Vector2.ZERO)
