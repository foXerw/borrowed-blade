extends RefCounted
## The horizon moves more slowly than the bank. Cloth, reeds and water all
## point upstream. Reuse the same silhouettes on both sides of a duel.
const DARK:=Color("14152d")
const MOSS:=Color("226568")
const LIT:=Color("ffdfa0")


static func sky(c: Node2D,x: int,t: int,inside:=false) -> void:
	c.draw_rect(Rect2(x-5,-18,330,200),DARK)
	for j in 24:
		var col:=Color("382f5f").lerp(Color("ec8360"),j/23.0)
		if j>14: col=col.lerp(LIT,(j-14)/10.0)
		c.draw_rect(Rect2(x-5,j*5,330,5),col)
	var sun:=Vector2(x+84+floori(x*0.08),74)
	for i in 4: c.draw_circle(sun,40-i*6,Color("ffbd6431") if i<3 else LIT)
	for i in 20:
		var q:=Vector2(x+(i*77+1000-floori(t/15.0)-floori(x*0.15))%373-35,20+i*31%57)
		c.draw_rect(Rect2(q,Vector2(23+13*(i%4),1+i%3)),Color("ffc67e74"))
		c.draw_rect(Rect2(q+Vector2(14,-3),Vector2(30,3)),Color("ffc67e40"))
	for i in range(-10,340,4):
		var k:=i+x*0.25
		var y:=roundi(87+sin(k*0.044)*8+cos(k*0.085)*4+sin(k*0.18)*2)
		c.draw_rect(Rect2(x+i,y,4,116-y),Color("864661"))
	for i in 9:
		var a:=x+(i*53+450-floori(x*0.39))%450-48
		var y:=91+i*17%14
		c.draw_rect(Rect2(a,y,37,115-y),Color("4b3452"))
		for j in 6: c.draw_rect(Rect2(a-7+j*3,y-j*2,51-j*6,2),Color("46334e"))
		c.draw_rect(Rect2(a+26,y-21,5,15),Color("46334e"))
		for j in 3: c.draw_rect(Rect2(a+4+j*8,y+3,3,5),Color("f79357") if (i+j)%3==0 else DARK)
	c.draw_rect(Rect2(x-5,110,330,57),Color("204263"))
	for i in 72:
		var px:=x+posmod(i*29-floori(t/4.0),344)-22
		c.draw_rect(Rect2(px,110+i*11%46,4+i%17,1),Color("d27865") if absf(px-sun.x)<23 else MOSS)
	if inside:
		for y in range(0,95,9):
			c.draw_rect(Rect2(x-5,y,330,9),Color("281b36"))
			c.draw_rect(Rect2(x-5,y+1,330,7),Color("442239" if y%2 else "4e293b"))
		for j in range(-1,7):
			var a:=x+j*75-posmod(x,75)
			c.draw_line(Vector2(a,0),Vector2(a+18,108),DARK,12)
			c.draw_line(Vector2(a+6,0),Vector2(a+24,108),Color("904044"),2)
			c.draw_circle(Vector2(a+43,53),17,DARK)
			c.draw_circle(Vector2(a+43,53),14,Color("b76b52"))
			c.draw_circle(Vector2(a+43,53),12,Color("489598"))
			c.draw_rect(Rect2(a+32,50,22,3),Color("8ddbd1"))
			c.draw_rect(Rect2(a+36,60,12,1),LIT)
		c.draw_rect(Rect2(x-5,94,330,45),Color("281c33"))
	else:
		for i in range(x-8,x+350,7):
			var h:=8+posmod(i*31,17)
			c.draw_line(Vector2(i,137),Vector2(i-11,137-h),MOSS,3)


static func reeds(c: Node2D,x: int,y: int,t: int,n:=8) -> void:
	for i in n:
		var p:=Vector2(x+i*4,y)
		var h:=13+(i*37+x)%24
		var b:=p+Vector2(-roundf(h*0.46+sin(t*0.05+i)*2),-h)
		c.draw_line(p,b,MOSS if i%2 else Color("102843"),2)
		c.draw_line(p.lerp(b,0.35),p+Vector2(-17,-15),Color("328780"),2)
		c.draw_line(b,b+Vector2(-7,-7),Color("cd9070"),4)
		c.draw_line(b-Vector2(1,2),b-Vector2(8,8),LIT if i%3 else Color("fff7da"),3)
