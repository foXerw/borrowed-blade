extends RefCounted
## The same skyline links the trial gates, crown and all three mornings.
const W=preload("res://art/foundry_works.gd")
const NIGHT:=Color("14132e")
const INK:=Color("282043")
const GOLD:=Color("ffbf63")
const LIGHT:=Color("fff2b3")
const RUST:=Color("9c4947")
const DARK:=Color("243960")
const WAVE:=Color("48c7c7")


static func rect(c: CanvasItem,x: int,y: int,w: int,h: int,ink: Color) -> void:
	c.draw_rect(Rect2(x,y,w,h),ink)


static func roof(c: CanvasItem,x: int,y: int,r: int,ink: Color) -> void:
	for j in r:
		var h:=floori(j*0.63)
		rect(c,x-j,y+h,2*j+1,3,ink)
		for d in [-1,1]: rect(c,x+d*j,y+h,2,1,GOLD)


static func water(c: CanvasItem,x: int,y: int,w: int,t: int) -> void:
	if y>158: return
	rect(c,x,y,w,160-y,Color("133559"))
	for i in 4:
		var h:=y+i*4
		rect(c,x,h,w,3,Color("268897") if i<2 else Color("1d576e"))
		for j in range(0,w,32):
			var k:=posmod(j+int(t/(3.0+i))+i*11,w)
			rect(c,x+k,h,mini(9,w-k),1,LIGHT if i==0 else WAVE)


static func sky(c: CanvasItem,x: int,t: int,morning:=false) -> void:
	var colors:=["242048","4a3260","794367","b45961","ea805b","ffc176"]
	if morning: colors=["55799c","6597ae","9cc2bc","ffce93","ffb478","fd9664"]
	for j in 6: rect(c,x,26*j,320,27,Color(colors[j]))
	for i in 32:
		var k:=posmod(i*97-int(x*0.06),320)
		rect(c,x+k,(i*13)%64,1,1,LIGHT)
	var sun:=Vector2(x+233-int(x*0.04),54 if morning else 82)
	for i in 5: c.draw_circle(sun,44-4*i,Color("ffbe6a1a"))
	c.draw_circle(sun,23,LIGHT)
	for i in 12:
		var k:=posmod(74*i-int(x*0.16)+int(t/18.0),375)-50
		rect(c,x+k,29+posmod(i*17,62),13+i*3,1,Color("ffdeaf88"))
	for layer in 2:
		var ink:=Color("634465") if not layer else Color("383059")
		for i in 15:
			var k:=x+posmod(i*29-int(x*(0.17+layer*0.11)),420)-60
			var h:=85+layer*16+posmod(i*19,24)
			rect(c,k,h,31,50,ink)
			for j in 15: rect(c,k+15-j,h-9+floori(j*0.65),2*j+1,3,ink)
			for j in 3: rect(c,k+6+j*7,h+4,2,4,GOLD if (i+j)%3==0 else RUST)
	var a:=x+35-posmod(int(x*0.11),104)
	for tower in [a,a+298]:
		rect(c,tower-10,67,21,74,INK)
		for j in 2:
			roof(c,tower,43+j*21,20,INK)
			rect(c,tower-7,58+j*21,14,10,INK)
			rect(c,tower-4,61+j*21,8,7,GOLD)
		rect(c,tower,35,1,11,GOLD)
		rect(c,tower,35,8,4,RUST)
	water(c,x,130,320,t)


static func sovereign(c: CanvasItem,x: int,y: int,dir: int,staff: bool,glow: bool,reach: float) -> void:
	c.draw_set_transform(Vector2(x,y),0,Vector2(dir,1))
	var coat:=Color("90334a") if staff else Color("2a6571")
	for j in 30:
		var r:=9+floori(j*0.27)
		rect(c,-r-3,-32+j,2*r+4,3,NIGHT)
		rect(c,-r,-31+j,2*r,1,LIGHT if glow else coat)
		rect(c,-r,-31+j,3,1,GOLD)
		rect(c,1,-31+j,5,1,DARK)
	for d in [-1,1]:
		rect(c,d*9-4,-5,9,5,NIGHT)
		rect(c,d*9-3,-5,7,2,RUST)
	rect(c,-10,-48,20,19,NIGHT)
	rect(c,-8,-46,15,14,Color("c67a52"))
	rect(c,-10,-48,13,6,Color("8396a4"))
	rect(c,-10,-45,5,15,Color("d3b69b"))
	rect(c,0,-41,10,4,NIGHT)
	rect(c,5,-40,3,2,LIGHT)
	rect(c,-2,-34,10,5,Color("ead2b4"))
	rect(c,-13,-31,25,4,GOLD if staff else DARK)
	rect(c,-10,-16,21,4,NIGHT)
	rect(c,-1,-17,6,6,GOLD)
	if staff:
		for i in 5: rect(c,-10+i*5,-54-3*(i%2),3,10,GOLD)
		rect(c,-11,-49,24,3,RUST)
	var grip:=Vector2(13+roundi(reach*14),-23+roundi(reach*9))
	c.draw_line(Vector2(-3,-25),grip,NIGHT,9)
	c.draw_line(Vector2(-3,-25),grip,coat,6)
	if staff:
		var p:=Vector2(19,-58).lerp(Vector2(76,-13),reach).round()
		c.draw_line(grip-(p-grip)*0.49,p,NIGHT,6)
		c.draw_line(grip-(p-grip)*0.49,p,GOLD,3)
		c.draw_arc(p,7,0,TAU,16,GOLD,3)
		rect(c,int(p.x)-2,int(p.y)-2,5,5,WAVE)
	rect(c,int(grip.x)-3,int(grip.y)-3,7,6,LIGHT)
	c.draw_set_transform(Vector2.ZERO)
