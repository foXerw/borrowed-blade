extends RefCounted
## Keep the fight on the same street, at the third table, or on the stairs.
## Only the scenery scrolls. The collision edge stays at y = 139.
const Vista=preload("res://art/city_vista.gd")
const Works=preload("res://art/foundry_works.gd")
const NIGHT:=Color("141329")
const WINE:=Color("3b203c")
const DARK:=Color("281d3b")
const WOOD:=Color("67344b")
const COPPER:=Color("c06847")
const GOLD:=Color("ffc462")
const WICK:=Color("fff4af")
var street: Texture2D
var horizon: Texture2D
var scene: String


func _init(which: String, village: Node2D=null) -> void:
	scene=which
	if village:
		street=village.street
		horizon=village.horizon


func _lamp(c: Node2D,x: int,y: int,t: int,light: Texture2D,lit:=true) -> void:
	c.draw_rect(Rect2(x-1,0,3,y),NIGHT)
	c.draw_rect(Rect2(x,0,1,y),COPPER)
	var glow:=0.54+0.08*sin(t*0.09+x)
	if lit: c.draw_texture(light,Vector2(x-24,y-24),Color(1,0.48,0.17,glow))
	c.draw_rect(Rect2(x-6,y-9,13,18),NIGHT)
	c.draw_rect(Rect2(x-5,y-7,11,14),COPPER if lit else WOOD)
	c.draw_rect(Rect2(x-4,y-6,9,11),GOLD if lit else DARK)
	if lit: c.draw_rect(Rect2(x-2,y-5,4,10),WICK)
	for h in [-8,6]: c.draw_rect(Rect2(x-7,y+h,15,2),COPPER if lit else WOOD)
	c.draw_rect(Rect2(x-1,y+9,3,7),COPPER)


func _bridge(c: Node2D,t: int,light: Texture2D) -> void:
	c.draw_texture(horizon,Vector2(-286,0))
	c.draw_texture(street,Vector2(-1100,0))
	for i in 6:
		c.draw_rect(Rect2(158+i*6,73,5,66),NIGHT)
		c.draw_rect(Rect2(159+i*6,73,1,66),WOOD)
	c.draw_rect(Rect2(153,116,45,6),NIGHT)
	c.draw_rect(Rect2(153,117,45,2),COPPER)
	c.draw_rect(Rect2(172,115,9,8),GOLD)
	for x in [72,185,296]: _lamp(c,x,68 if x==72 else 53,t,light)
	for i in 20:
		var x:=posmod(i*97+floori(t*0.24),320)
		var y:=66+(i*37)%60+roundi(6*sin(t*0.026+i))
		c.draw_rect(Rect2(x,y,2,1),WICK if i%3 else GOLD)


func _table(c: Node2D,t: int,light: Texture2D) -> void:
	c.draw_rect(Rect2(0,0,320,140),WINE)
	for i in 6:
		var x:=i*56-8
		c.draw_rect(Rect2(x,18,47,71),NIGHT)
		for j in 6:
			c.draw_rect(Rect2(x+4+j*7,23,5,60),Color("8d3a41") if j%2 else Color("552940"))
		for j in 4:
			c.draw_rect(Rect2(x+5+j*12,92,7,48),WOOD)
		c.draw_rect(Rect2(x,83,56,3),COPPER)
	for x in [19,301]: _lamp(c,x,62,t,light)
	for i in 4:
		var x:=94+44*i
		c.draw_rect(Rect2(x-1,0,3,36),NIGHT)
		var basin:=Vector2(x+roundi(2*sin(i+t*0.034)),64)
		c.draw_line(Vector2(x,35),basin,NIGHT,5)
		c.draw_line(Vector2(x,35),basin,COPPER,2)
		c.draw_circle(basin,7,NIGHT)
		c.draw_circle(basin,5,COPPER)
		c.draw_rect(Rect2(basin.x-2,basin.y-3,3,2),WICK)
		for j in 3:
			c.draw_rect(Rect2(x-7,95+j*3,14,2),COPPER)
			c.draw_rect(Rect2(x-6,95+j*3,11,1),GOLD)
	c.draw_rect(Rect2(66,104,188,8),NIGHT)
	c.draw_rect(Rect2(66,104,188,2),COPPER)
	c.draw_rect(Rect2(146,88,29,16),Color("f4b968"))
	for i in 3: c.draw_rect(Rect2(149,91+i*4,14,1),WOOD)
	c.draw_rect(Rect2(165,97,6,5),Color("e54c3b"))
	c.draw_rect(Rect2(0,87,320,52),Color("100b2c70"))
	Works.deck(c,0,139,320)


func _stairs(c: Node2D,t: int,light: Texture2D) -> void:
	var high:=scene=="upper"
	Vista.sky(c,0,t)
	for i in 3:
		var x:=8+i*14
		var h:=101+i*12
		c.draw_rect(Rect2(x-8,h,14,139-h),NIGHT)
		c.draw_rect(Rect2(x-8,h,14,2),COPPER)
		c.draw_rect(Rect2(314-x,h,14,139-h),NIGHT)
		c.draw_rect(Rect2(314-x,h,14,2),COPPER)
	for i in 4:
		var x: int=[19,76,244,301][i]
		var h: int=[66,47,47,66][i]
		_lamp(c,x,h,t,light,high)
		for j in 14:
			var left:=x-j if high else x+j
			var y:=h+15+roundi(sin(t*0.08+j*0.32)*j*0.14)
			c.draw_rect(Rect2(left,y,1,6-floori(j/3.0)),Color("70d7cc") if high else COPPER)
	c.draw_rect(Rect2(0,96,320,43),Color("130f2c70"))
	Works.deck(c,0,139,320)
	for i in 7:
		Works.cog(c,Vector2(8+i*51,165),13,t*0.008*(1 if i%2 else -1),false)


func paint(c: Node2D,t: int,light: Texture2D) -> void:
	match scene:
		"village": _bridge(c,t,light)
		"kitchen": _table(c,t,light)
		"lower","upper": _stairs(c,t,light)
