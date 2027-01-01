extends "res://art/cindertide_story.gd"
const Vista=preload("res://art/reed_bank.gd")
const R=preload("res://run/river.gd").Step
const Cart=preload("res://run/reed_cart.gd")
const JADE_DARK:=Color("163747")


func _tent(x: int,y: int,w: int) -> void:
	var peak:=Vector2(x,y-82)
	for d in [-1,1]:
		bar(peak,Vector2(x+(w+19)*d,y),INK,3)
		bar(peak,Vector2(x+(w+19)*d,y),GOLD)
	for j in range(0,80,2):
		var a:=roundi(w*pow(j/80.0,0.76))
		var b:=maxi(0,j-36)
		box(x-a,y-80+j,a*2+1,2,INK)
		if a>b+2:
			box(x-a+2,y-80+j,a-b-2,2,PARCH if j%16 else BRASS)
			box(x+b,y-80+j,a-b-2,2,BRASS if j%16 else RED)
		if j%4==0: box(x+roundi(0.8*a),y-80+j,3,4,GOLD)
	box(x-3,y-89,6,10,INK)
	box(x-21,y-88,18,6,RED)
	lantern(x-19,y-32)


func _camp_bed(x: int,y: int) -> void:
	box(x-23,y-8,46,8,INK)
	box(x-21,y-7,43,5,GOLD)
	box(x-22,y-13,14,6,PARCH)
	draw_set_transform(Vector2(x+4,y-14),-PI/2)
	draw_texture(cast[0],Vector2(-7,-25))
	draw_set_transform(Vector2.ZERO)
	box(x-22,y-12,7,4,MID)
	box(x-21,y-12,6,1,GOLD)
	box(x-16,y-19,1,3,MID)
	box(x-10,y-20,25,13,JADE_DARK)
	box(x-9,y-19,23,9,JADE)
	box(x-8,y-19,21,2,TEAL)
	for i in [-6,10]: box(x+i,y-20,2,13,PARCH)
	var tap:=2 if game.zone==1 and game.cart.velocity<0 and int(game.cart.x)%35<12 else 0
	bar(Vector2(x-4,y-16),Vector2(x+7+tap,y-13),INK,5)
	bar(Vector2(x-4,y-16),Vector2(x+7+tap,y-13),TEAL,3)
	box(x+8+tap,y-14,4,3,PARCH)
	box(x+14,y-17,6,7,INK)
	box(x+15,y-16,4,4,GOLD)
	box(x+14,y-12,6,1,LIGHT)


func _bank() -> void:
	_plank(0,139,860)
	for x in [63,161,264,443,557,662,777,844]:
		Vista.reeds(self,x,139,game.clock,7)
	for x in game.CHANNELS:
		box(x-13,139,26,17,BLUE)
		_water(x-13,139,26)
		for side in [-1,1]:
			var px: int=x+side*18
			box(px-3,133,6,23,WOOD)
			box(px-4,132,8,3,GOLD)
			box(px-2,132,4,2,INK)
	for x in [408,560,785]:
		box(x,83,3,56,INK)
		lantern(x,87)
		bar(Vector2(x,81),Vector2(x-12,76),FIRE,3)
		bar(Vector2(x,81),Vector2(x-6,78),IVORY,2)
	var a:=1.0 if game.step==R.RAFT else _progress("hatch",80)
	box(104,0,190,61,WOOD)
	for j in range(107,293,19):
		box(j,0,16,64,INK)
		box(j,0,2,64,BRASS)
	box(108,24,182,44,MID)
	box(111,29,177,3,GOLD)
	box(133,47,133,17,BRASS)
	draw_circle(Vector2(201,47),34,INK)
	draw_arc(Vector2(201,47),29,0,PI,36,Color("805058"),6)
	box(195,66,16,6,BRASS)
	box(197,67,12,4,PARCH)
	draw_circle(Vector2(208,78),5,BRASS)
	box(206,74,4,2,GOLD)
	if a>0.5: point(208,86)
	box(118,64,8,75,WOOD)
	box(270,64,8,75,WOOD)
	for side in [-1,1]:
		var dx:=roundi(44*a)
		_plank(201+(dx if side>0 else -dx-46),80,46)
	_raft(roundi(game.hero.position.x) if game.movie=="raft" else 73,139)


func _raft(x: int,y: int) -> void:
	for j in 4: box(x-32+j,y+j*3,63,2,GOLD if j%2 else BRASS)
	for d in [-1,1]: box(x+20*d,y,3,13,INK)
	bar(Vector2(x-22,y),Vector2(x-36,y-49),WOOD,3)
	lantern(x-35,y-41)


func _slope() -> void:
	_tent(84,85,68)
	for x in range(0,992,4):
		var y:=roundi(Cart.road_height(x))
		box(x,y,4,167-y,JADE_DARK)
		box(x,y,4,14,WOOD if x%12 else MID)
		box(x,y,4,3,PARCH)
		if x%48==0: box(x,y+4,4,50,INK)
		if x%108==0 and x>360: Vista.reeds(self,x,y,game.clock,8)
	for x in [400,646,870]:
		var y:=roundi(Cart.road_height(x))
		box(x+13,y-10,8,11,INK)
		box(x+15,y-9,4,9,BRASS)
		box(x+15,y-9,4,2,LIGHT)
		box(x-34,y-69,3,69,INK)
		lantern(x-34,y-60)
	_plank(145,64,98)
	var high: bool=game.s.stop>=Cart.Stop.OPEN
	_rope(185,0,43 if high else 62)
	_rope(235,0,59)
	box(172,39 if high else 57,29,5,GOLD)
	var x:=roundi(game.cart.x)
	var y:=roundi(game.cart.height())
	if game.s.stop<Cart.Stop.HELPING: person(605,roundi(Cart.road_height(605)),3)
	if game.s.stop>=Cart.Stop.HELPING: person(x-34,y,3,-1,4)
	if game.s.stop>=Cart.Stop.HELD: person(x+30,y,2,-1,6)
	person(x-56,roundi(Cart.road_height(x-56)),1,1,6)
	_line(Vector2(x-53,y-12),Vector2(x-18,y-14),true)
	box(x-24,y-14,53,5,INK)
	box(x-24,y-14,53,2,GOLD)
	_camp_bed(x,y-12)
	for d in [-1,1]: _wheel(x+d*14,y-6,6,x/6.0)
	if game.cart.velocity<0 and x%35<12: point(x+18,y-35)


func _shed() -> void:
	_plank(0,139,464)
	for x in [28,214,433]:
		box(x-4,22,9,117,WOOD)
		lantern(x,64)
	box(12,26,441,11,INK)
	for i in range(15,448,8): box(i,26,6,4,PARCH)
	for j in 3:
		var x:=48+j*96
		var ok: bool=game.s.knots>=j+3
		_line(Vector2(x-3,39),Vector2(x+72,39),false)
		for i in 4:
			var px:=x+i*18
			_rope(px,54,14)
			box(px-5,67,10,13,INK)
			box(px-4,68,8,11,TEAL if ok else PARCH)
			box(px-7,71,4,6,TEAL if ok else BRASS)
			for f in 3: box(px-4+f*3,77,2,6,IVORY)
			if ok: Rune.star(self,Vector2(px,91),3,TEAL)
	_water(52,127,65)
	_plank(135,125,61)
	_plank(239,125,45)
	for j in 3: box(244+j*4,119-j*4,28,3,GOLD)
	person(319,139,3,1,7)
	person(392,139,2,-1,7)
	var locked: bool=game.movie=="snag" or game.s.knots==1
	var gap:=5 if locked else 18
	draw_arc(Vector2(355,123),gap,0,TAU,18,TEAL if game.s.knots==5 else GOLD,3)
	if game.s.knots>=2 and not locked: box(339,117,32,5,PARCH)
	if locked: box(351,115,8,14,RED)
	if game.movie=="pass": point(game.target(),91)


func _print(x: int,y: int,n: int,lit: bool) -> void:
	var ink:=PARCH if lit else Color("b8694b")
	box(x-7,y-6,15,10,ink)
	# n includes the thumb. The outer finger on the first print is broken.
	for j in n-1:
		var h:=11-absi(j-2)*2
		if n==5 and j==3: h=3
		box(x-6+j*3,y-6-h,2,h+1,ink)
	bar(Vector2(x-5,y),Vector2(x-12,y-8),ink,3)


func _hull() -> void:
	_plank(0,139,704)
	for r in game.SHELVES: _plank(r.position.x,r.position.y,r.size.x)
	for j in 3:
		var x: int=game.BOARDS[j]
		var y:=109 if j==0 else 133
		var lifted: bool=j<game.s.boards
		box(x-25,y-24,50,23,WOOD)
		_print(x,y-10,6 if j==2 else 5,lifted)
		if lifted: y-=35
		_plank(x-28,y,56)
	if not game.s.duck and game.s.boards<3:
		box(203,104,16,9,BRASS)
		box(202,104,14,6,GOLD)
		box(214,98,7,10,GOLD)
		box(220,101,4,3,FIRE)
		box(218,100,1,1,INK)
	person(56 if game.s.boards==3 else 523,139,1)
	if game.movie=="print" or game.talk in ["pip","duck"]:
		var t:=_progress("print",137) if game.movie else 1.0
		box(14,59,290,62,Color("273b51e0"))
		for i in 7:
			person(276-i*39,119,2,-1,12,true)
		var x:=284-roundi(t*229)
		draw_texture(halo,Vector2(x-24,60),GOLD)
		draw_texture_rect(cast[1],Rect2(x-7,85-absf(sin(t*6*PI))*7,13,20),false)
		_print(39,94,6,true)
		if game.page>=6: box(60,124,1,4,CYAN)


func _tent_scene() -> void:
	_plank(0,139,554)
	_tent(356,139,93)
	_tent(113,139,54)
	_camp_bed(444,139)
	person(320,139,1)
	for j in 3:
		var x:=186+36*j
		box(x-3,66,6,73,WOOD)
		box(x-11,76,22,17,INK)
		box(x-9,78,18,13,PARCH)
		for k in j+1: box(x-6+k*4,80,2,9,BRASS)
		lantern(x,65,j<game.s.homes)
		if j<game.s.homes:
			person(x-5,139,3 if j==0 else 2,1,3)
			person(x+11,139,j%3,-1,0)
	for i in game.s.bowls+int(game.movie=="bowl"):
		var x: int=365+16*i
		var y:=139
		if i==game.s.bowls: y-=roundi(11*(1-_progress("bowl",46)))
		draw_circle(Vector2(x,y-6),6,IVORY)
		box(x-7,y-6,14,4,JADE)
		box(x-5,y-2,10,2,TEAL)
	Vista.reeds(self,507,139,game.clock)


func _lane() -> void:
	_plank(0,139,488)
	var j: int=game.s.homes
	var x: int=game.DOORS[j]
	var y:=115 if j==1 else 139
	var lit: bool=game.step==R.RETURN or game.movie=="light"
	for i in range(0,485,89):
		box(i,69,77,70,Color("49304a"))
		for l in 3: box(i+10+l*17,85,13,24,Color("7e4144") if not lit else BRASS)
		for l in range(8): box(i-7+l*5,70-l*3,91-l*10,3,INK if l%2 else MID)
		for k in [4,70]: box(i+k,75,4,65,WOOD)
	_plank(86,115,71)
	if j==0:
		_wheel(238,74,18,game.clock/140.0)
		_rope(238,75,49)
		box(215,122,49,17,INK)
		box(213,119,53,5,BLUE)
	elif j==1: _boat(240,111,62)
	else:
		for i in range(4): lantern(215+i*23,90,lit)
	box(x,64,5,y-64,INK)
	lantern(x,y-43,lit)
	box(436,77,5,61,BRASS)
	lantern(438,78)
	if lit:
		for k in 3:
			var a:=roundi(lerpf(x+21.0,419.0,_progress("light",68))) if game.movie else clampi(roundi(game.hero.position.x-21),x,414)
			person(a-k*17,139,[3,1,2][k])
		box(roundi(game.hero.position.x)-7,92,14,11,PARCH)


func _cloth() -> void:
	_plank(0,139,606)
	var t:=_progress("part",107) if game.movie else 1.0
	box(119,4,110,135,INK)
	for j in 9:
		box(131+j*10,46,6,93,FIRE)
		box(131+j*10,91,3,48,GOLD)
	for d in [-1,1]:
		var x: int=173+roundi(51*t)*d
		box(x+(-55 if d<0 else 0),12,55,124,Color("923548"))
		for j in 4: box(x+d*(6+12*j),12,3,124,BRASS)
		box(x,12,3,123,GOLD)
	box(302,114,18,24,INK)
	bar(Vector2(310,121),Vector2(292,95),WOOD,6)
	box(284,92,16,5,RED)
	_raft(471,139)
	for j in 3:
		var px:=330+j*30
		box(px-6,92,13,12,PARCH)
		for k in j+1: box(px-4+k*3,94,2,7,BRASS)
		lantern(px,84,t>0.2+j*0.22)


func _draw() -> void:
	if not game.is_node_ready(): return
	Vista.sky(self,game.scroll,game.clock,game.zone==3)
	match game.zone:
		0: _bank()
		1: _slope()
		2: _shed()
		3: _hull()
		4: _tent_scene()
		5: _lane()
		6: _cloth()
	if game.movie or game.panel or game.talk or game.zone==6: return
	var x: int=game.target()
	var y:=101
	if game.zone==1:
		y=roundi(Cart.road_height(x))-37
		if game.s.stop==Cart.Stop.HELD: y=32
	if game.zone==2: y=91
	if game.zone==3 and x in [210,470]: y=78
	if game.zone==5 and x==119: y=72
	point(x,y)
