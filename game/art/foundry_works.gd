extends RefCounted
## Shared machinery in the walking rooms and their playable arenas.
const NIGHT:=Color("110e25")
const BRONZE:=Color("a35038")
const RED:=Color("ff6335")
const EDGE:=Color("f7af56")
const LIT:=Color("fff1a1")
const JADE:=Color("68fce1")
const STEEL:=Color("294161")


static func cog(c: Node2D,p: Vector2,r: int,a: float,lit:=true) -> void:
	var metal:=BRONZE if lit else Color("45304b")
	var rim:=EDGE if lit else Color("714253")
	var n:=16 if r>=30 else 10
	for j in n:
		var v:=Vector2.from_angle(a+TAU*j/n)
		c.draw_line((p+v*(r-5)).round(),(p+v*(r+3)).round(),metal,roundi(r*0.22)+1)
		if j%2==0:
			c.draw_line(p,(p+v*(r-2)).round(),NIGHT,7)
			c.draw_line(p,(p+v*(r-2)).round(),metal,4)
	c.draw_arc(p,r-4,0,TAU,40,NIGHT,9)
	c.draw_arc(p,r-4,0,TAU,40,metal,6)
	c.draw_arc(p,r-3,0,TAU,40,rim,1)
	c.draw_circle(p,8,NIGHT)
	c.draw_circle(p,6,rim)
	c.draw_circle(p,3,metal)


static func chain(c: Node2D,x: int,top: int,bottom: int,shift:=0) -> void:
	c.draw_rect(Rect2(x-3,top,7,bottom-top),NIGHT)
	for y in range(top-7+posmod(shift,8),bottom-4,8):
		c.draw_rect(Rect2(x-2,y,5,6),BRONZE)
		c.draw_rect(Rect2(x-1,y+1,3,4),NIGHT)
		c.draw_rect(Rect2(x,y+3,1,6),EDGE)


static func room(c: Node2D,s: int,t: int,deep: bool) -> void:
	c.draw_rect(Rect2(s-10,-14,340,210),NIGHT)
	var hue:=Color("195960") if deep else Color("703049")
	var heat:=Color("53d6bf") if deep else RED
	for j in 16:
		c.draw_rect(Rect2(s-10,j*9,340,9),NIGHT.lerp(hue,j/15.0))
	for k in range(-1,5):
		var x:=s+99*k-posmod(floori(s*0.32),99)
		c.draw_rect(Rect2(x,0,18,140),Color("241b35"))
		c.draw_rect(Rect2(x+15,0,2,132),hue)
		for j in 9:
			c.draw_rect(Rect2(x+19+j*3,28-j*3,80-j*6,6),Color("2e1e3a"))
		for j in 3:
			var a:=x+37+j*15
			c.draw_rect(Rect2(a-3,41,13,92),NIGHT)
			for n in 9:
				c.draw_rect(Rect2(a,44+n*10,7,9),hue.lerp(heat,n*0.11))
			c.draw_rect(Rect2(a+3,83,1,49),heat)
	for j in 3:
		var x:=s+182*j-posmod(floori(s*0.51),182)
		cog(c,Vector2(x+35,48),36,t*0.008,false)
		cog(c,Vector2(x+91,62),21,-t*0.014,false)
		chain(c,x+10,0,125,int(t/7.0))
	c.draw_rect(Rect2(s-6,115,332,24),Color("24182c"))
	for j in range(-1,26):
		var x:=s+j*14-posmod(floori(s*0.75),14)
		var h:=5+roundi(3*sin(t*0.048+j*6.71))
		c.draw_rect(Rect2(x,138-h,11,h),heat)
		c.draw_rect(Rect2(x+1,139-h,5,h-1),LIT)
	for i in 44:
		var y:=130-posmod(i*29+floori(t/2.0),95)
		var px:=s+posmod(11+i*47+roundi(sin(y*0.06+i)*6)-floori(s*0.8),320)
		c.draw_rect(Rect2(px,y,1+i%2,2),heat if i%3 else LIT)


static func deck(c: Node2D,x: int,y: int,width: int) -> void:
	c.draw_rect(Rect2(x,y,width,45),NIGHT)
	c.draw_rect(Rect2(x,y,width,3),EDGE)
	c.draw_rect(Rect2(x,y+4,width,6),BRONZE)
	for j in range(x,x+width,19):
		c.draw_rect(Rect2(j,y,3,10),NIGHT)
		c.draw_rect(Rect2(j+5,y+5,3,2),LIT)
		c.draw_rect(Rect2(j+6,y+8,9,1),Color("713543"))


static func threshold(c: Node2D,x: int,t: int) -> void:
	# Same 46 pixel door, the two old height marks and the newer mint one.
	c.draw_rect(Rect2(x-38,28,76,111),NIGHT)
	c.draw_rect(Rect2(x-32,44,64,95),BRONZE)
	c.draw_rect(Rect2(x-23,48,46,91),Color("542139"))
	for j in 5:
		c.draw_rect(Rect2(x-22+j*9,49,7,89),Color("833638"))
	for side in [-1,1]:
		var k: int=x+side*31
		c.draw_rect(Rect2(k-4,44,9,95),NIGHT)
		c.draw_rect(Rect2(k-2,46,5,93),Color("713144"))
		c.draw_rect(Rect2(k-3,47,1,89),EDGE)
		for j in 5:
			c.draw_rect(Rect2(k-2,56+j*16,3,2),BRONZE)
		c.draw_line(Vector2(x+side*60,48),Vector2(x,16),NIGHT,9)
		c.draw_line(Vector2(x+side*60,46),Vector2(x,14),EDGE,2)
		c.draw_rect(Rect2(x-54,43,108,7),NIGHT)
		c.draw_rect(Rect2(x-48,48,96,2),EDGE)
		var px: int=x+side*46
		c.draw_rect(Rect2(px-1,50,2,16),BRONZE)
		for i in 5:
			c.draw_circle(Vector2(px,73),19-3*i,Color("ff72201b"))
		c.draw_rect(Rect2(px-6,66,12,14),RED)
		c.draw_rect(Rect2(px-3,65,6,16),LIT)
		c.draw_rect(Rect2(px-1,81,2,7),RED)
	for j in [57,86,121]: c.draw_rect(Rect2(x-23,j,46,4),NIGHT)
	c.draw_circle(Vector2(x+11,107),3,EDGE)
	c.draw_rect(Rect2(x-40,104,20,1),JADE)
	c.draw_rect(Rect2(x-40,110,14,1),EDGE)
	c.draw_rect(Rect2(x-40,123,11,1),EDGE)
	c.draw_rect(Rect2(x-23,135,46,4),LIT if t%80<42 else EDGE)


static func block(c: Node2D,x: int,y: int,lit:=false) -> void:
	c.draw_rect(Rect2(x-15,y-15,30,15),NIGHT)
	c.draw_rect(Rect2(x-13,y-13,26,11),BRONZE)
	for j in 3: c.draw_rect(Rect2(x-12,y-12+j*4,24,1),EDGE)
	for side in [-1,1]: c.draw_rect(Rect2(x+side*8-1,y-14,3,14),STEEL)
	c.draw_rect(Rect2(x-14,y-15,28,2),JADE if lit else LIT)


static func palm(c: Node2D,p: Vector2,tint: Color,open: bool,half:=false) -> void:
	var x:=roundi(p.x)
	var y:=roundi(p.y)
	c.draw_rect(Rect2(x-9,y-9,19,16),NIGHT)
	c.draw_rect(Rect2(x-8,y-8,17,13),tint)
	for j in 4:
		var h: int=[7,11,9,6][j] if open else 2
		if half and j==3: h=3
		var k:=x-8+j*5
		c.draw_rect(Rect2(k-1,y-8-h,6,h+3),NIGHT)
		c.draw_rect(Rect2(k,y-7-h,4,h+2),tint)
		c.draw_rect(Rect2(k,y-7-h,3,2),LIT)
	c.draw_line(p+Vector2(-6,-1),p+Vector2(-13,-9),NIGHT,7)
	c.draw_line(p+Vector2(-6,-1),p+Vector2(-13,-9),tint,4)
	c.draw_rect(Rect2(x-4,y-3,10,2),tint.darkened(0.32))
	c.draw_rect(Rect2(x-8,y+5,17,3),EDGE)


static func mallet(c: Node2D,p: Vector2,dir: int,hot: bool) -> void:
	c.draw_rect(Rect2(p-Vector2(14,11),Vector2(29,24)),NIGHT)
	c.draw_rect(Rect2(p-Vector2(12,9),Vector2(25,18)),BRONZE)
	c.draw_rect(Rect2(p-Vector2(9,8),Vector2(19,14)),STEEL)
	c.draw_rect(Rect2(p-Vector2(5,4),Vector2(11,7)),NIGHT)
	c.draw_rect(Rect2(p+Vector2(-12,7),Vector2(25,3)),LIT if hot else EDGE)
	c.draw_rect(Rect2(p+Vector2(-11*dir-1,-7),Vector2(3,15)),EDGE)
	c.draw_rect(Rect2(p-Vector2(3,2),Vector2(7,3)),JADE if hot else RED)
