extends "res://art/lastlight.gd"
## All positions are in chapter space. Moving details share the collision
## geometry and the sequence clock with the interactions they illustrate.
const M=preload("res://run/belltower.gd").Mark
const WOOD:=Color("723e42")
const MID:=Color("35233a")
const ICE:=Color("9b89ff")
const LIGHT:=Color("fff1a1")


func _ready() -> void:
	game=get_parent().get_parent()
	_make_people()


func _progress(kind: String,frames: int) -> float:
	return smoothstep(0,frames,game.tick) if game.movie==kind else 0.0


func _rope(x: int,y: int,h: int,tint:=BRASS) -> void:
	box(x-2,y,5,h,INK)
	box(x-1,y,3,h,tint)
	for i in range(y,y+h-2,6):
		box(x-1,i,2,2,LIGHT)
		box(x+1,i+2,1,1,MID)


func _plank(x: int,y: int,w: int) -> void:
	box(x-1,y,w+2,7,INK)
	box(x,y,w,3,WOOD)
	box(x,y,w,1,GOLD)
	for i in range(x+2,x+w-3,9):
		box(i,y+1,2,4,BRASS)
		box(i,y+1,1,1,IVORY)
	for i in [x+1,x+w-5]:
		box(i,y+5,4,4,INK)
		box(i,y+4,3,2,BRASS)


func _wheel(x: int,y: int,r: int,t: float) -> void:
	var p:=Vector2(x,y)
	for i in 8:
		var v:=Vector2.from_angle(t+i*PI/4)
		bar(p,p+v*(r+3),INK,5)
		bar(p,p+v*(r+2),BRASS,2)
	draw_circle(p,r,INK,false,5)
	draw_circle(p,r,GOLD,false,2)
	draw_circle(p,5,INK)
	draw_circle(p,3,BRASS)
	box(x-1,y-1,2,2,IVORY)


func _lunch(x: int,y: int,i: int) -> void:
	box(x-6,y-9,13,9,INK)
	box(x-5,y-8,11,5,WOOD if i%3 else Color("275166"))
	box(x-5,y-7,10,2,BRASS if i%3 else TEAL)
	box(x-5,y-2,11,1,GOLD)
	box(x-1,y-9,2,7,IVORY)
	box(x-3,y-10,2,2,RED)
	box(x+1,y-11,3,2,RED)


func _grove() -> void:
	for x in [53,149,250,421,537,566]:
		box(x-4,32,9,107,INK)
		box(x-2,33,4,105,WOOD)
		box(x-3,35,1,104,BRASS)
		for y in [67,95,132]:
			box(x-5,y,11,5,INK)
			box(x-4,y+1,9,2,BRASS)
	_plank(39,78,125)
	for i in 12:
		_lunch(65+(i%6)*14,96+int(i/6.0)*13,i)
	for y in [96,109]: _plank(51,y,101)
	lantern(72,67)
	lantern(127,67)
	for x in [235,407]:
		var raised: bool=game.step>(M.GATE if x==235 else M.TREE)
		_rope(x,0,49)
		lantern(x,53,raised)
		if not raised:
			for i in 5: _rope(x-18+i*9,61,26)
		else:
			person(x+29,139,2,-1,roundi(4+3*sin(game.clock*0.15)),true)
			_rope(x+16,92,47)
			box(x+12,124,10,3,IVORY)
	_plank(523,32,59)
	_wheel(552,35,10,4*_progress("basket",64))
	var drop:=1.0 if game.step>M.BASKET else _progress("basket",64)
	var bottom:=70+roundi(drop*62)
	for x in [533,571]: _rope(x,36,bottom-36)
	for i in 3: _lunch(538+14*i,bottom-7,i)
	_plank(529,bottom-8,47)
	box(531,bottom-2,43,3,Color("80788c"))
	person(600,139,3,-1,5)


func _forge() -> void:
	box(24,62,176,76,INK)
	for i in 12:
		var x:=31+i*14
		var y:=105+roundi(sin(game.clock*0.06+i*0.5)*7)
		box(x-6,y-14,13,11,Color("236080"))
		box(x-5,y-14,10,1,TEAL)
		for k in [-4,3]:
			box(x+k,y,3,139-y,WOOD)
			box(x+k,y,1,139-y,BRASS)
			box(x+k-1,y-4,6,4,GOLD)
			box(x+k-1,y-6,1,3,LIGHT)
	for x in range(24,201,9):
		box(x,62,2,76,MID)
		box(x,63,1,75,Color("493445"))
	for y in range(64,139,12): box(23,y,177,2,MID)
	_plank(20,57,184)
	for x in [243,355,467]:
		var low:=roundi(29*pow(maxf(sin(game.clock*0.052+x),0),2))
		_rope(x,0,49+low)
		box(x-17,42+low,35,19,INK)
		box(x-14,44+low,28,12,WOOD)
		box(x-14,45+low,27,2,BRASS)
		box(x-16,58+low,32,2,GOLD)
	var rise:=1.0 if game.step>M.WHEEL else _progress("lift",62)
	_wheel(535,123,12,rise*PI)
	for x in [531,579]:
		_rope(x,0,135)
		_wheel(x,49,9,rise*4)
	_plank(531,136-roundi(43*rise),50)
	box(625,75,51,64,INK)
	box(628,78,45,39,WOOD)
	box(630,80,41,34,IVORY)
	box(649,80,2,34,BRASS)
	for i in 12:
		var x:=633+int(i/6.0)*21
		var y:=83+(i%6)*5
		box(x,y,9,1,WOOD)
		box(x+10,y-1,3,3,RED)
		_shuffle_stamp(x,y)
	person(675,139,1,-1,5)


func _shuffle_stamp(x: int,y: int) -> void:
	box(x+10,y,2,1,BRASS)
	box(x+2,y+1,3,1,BRASS)


func _chapel() -> void:
	draw_set_transform(Vector2(144,43),PI)
	_bell(0,0)
	draw_set_transform(Vector2.ZERO)
	_rope(144,0,40)
	if game.beam_time:
		var x: int=game.marker_x
		var locked: bool=game.beam_time<=12
		box(x-18,28,37,111,Color("9c58ff54"))
		for dx in [-18,18]: box(x+dx,28,1,111,ICE)
		box(x-1,30,3,109,IVORY if locked else ICE)
		if locked: box(x-9,34,19,105,Color("fff2d6cc"))
		for i in 3: box(x-16,138-i*3,33,1,ICE)
	elif game.step>M.BEAM:
		for i in 12: box(112+i*6,79,2,5,IVORY)
	for x in [244,328,406,490,553,590,676]:
		var h: int=55+(x%31)
		_rope(x,0,h)
		lantern(x,h,game.step>M.BEAM)
	_rope(572,0,79)
	_rope(572,104,35)
	if game.step>M.SPLICE or game.movie=="rope":
		_rope(572,76,31,RED)
		box(566,88,13,7,INK)
		box(567,89,11,4,GOLD)
	else:
		for dx in [-5,0,4]:
			bar(Vector2(572,79),Vector2(572+dx,87),GOLD)
			bar(Vector2(572,104),Vector2(572-dx,99),GOLD)
	person(608,139,1,-1,5)
	if game.step==M.FORK:
		_rope(744,0,139)
		for i in 3: lantern(680+i*17,79,i!=1)
		_plank(703,129,72)


func _well() -> void:
	box(0,0,320,139,Color("07091d7d"))
	for side in [0,276]:
		for y in range(0,139,14):
			box(side,y,44,13,INK)
			box(side+1,y,42,2,Color("554562"))
			box(side+14+(y%4)*6,y,2,14,MID)
		_rope(side+22,0,139)
	for i in 3: lantern(97+i*25,56,i!=1)
	_plank(84,41,80)
	_bell(204,89)
	var state: int=game.s.bell
	var drop:=1.0 if state>=2 else _progress("clapper",45)
	if state>=1:
		var x:=roundi(143+61*drop)
		var y:=roundi(128-34*drop)
		draw_circle(Vector2(x,y),6,INK)
		draw_circle(Vector2(x,y),4,GOLD)
		box(x-2,y-2,2,2,IVORY)
	_rope(204,0,55)
	_rope(216,90,49)
	if state==3:
		var p:=maxf(0,(game.wait-4)/86.0)
		var x:=216+roundi(83*p)
		var y:=120-roundi(sin(PI*p)*39)
		bar(Vector2(216,120),Vector2(x,y),TEAL,2)
		bar(Vector2(x,y),Vector2(320,94),TEAL,2)
		draw_texture(halo,Vector2(x-24,y-24),TEAL)
		Rune.star(self,Vector2(x,y),5,IVORY)
	person(246-roundi(_progress("caught",45)*19),139,1,-1,7)


func _escort() -> void:
	var step: int=game.step
	var gates: int=clampi(step-M.DOUBLE_BACK,0,3)
	var slide:=_progress("bridge",64) if step>M.AHEAD else 0.0
	for x in range(12,790,36):
		box(x-2,117,6,22,INK)
		box(x-2,117,5,2,GOLD)
		bar(Vector2(x,119),Vector2(x+17,125),BRASS,2)
		bar(Vector2(x+17,125),Vector2(x+36,119),BRASS,2)
	for i in 3:
		var x: int=[241,451,625][i]
		var latch: int=[139,389,563][i]
		var raised:=1.0 if i<gates else (slide if i==gates else 0.0)
		var bottom:=roundi(111-raised*55)
		for dx in [-20,20]:
			box(x+dx,0,6,139,INK)
			box(x+dx,0,1,139,BRASS)
		for dx in range(-15,20,8): _rope(x+dx,0,bottom)
		_plank(x-24,bottom,53)
		lantern(x+34,81,raised>=0.85)
		bar(Vector2(latch,116),Vector2(x,45),INK,4)
		bar(Vector2(latch,116),Vector2(x,45),BRASS,2)
		_wheel(latch,120,10,raised*PI)
	for i in 5:
		var x: int=[110,366,543,736][gates]
		if gates<3: x=roundi(lerpf(x,[366,543,736][gates],slide))
		x-=i*20
		if game.movie=="handoff":
			x+=roundi(_progress("handoff",64)*(6 if i==0 else 45))
		var y:=139-absi(roundi(2*sin(game.clock*0.27+i)*sin(slide*PI)))
		person(x,y,[3,1,2,3,2][i],1,7)
		lantern(x+11,y-11)
	if gates==3:
		_rope(751,0,139)
		lantern(751,66,true)
		if game.movie=="handoff":
			box(747,122,8,4,IVORY)
			bar(Vector2(739,126),Vector2(751,124),BRASS,4)


func _throne() -> void:
	for i in 12:
		var x:=251+i*13
		var end:=67+(i*11)%37
		if game.step<=M.THREADS:
			if game.step==M.THREADS:
				end=134
				box(x-4,end-2,9,3,IVORY)
			else:
				_rope(x,0,end)
				box(x-4,end,9,13,INK)
				box(x-3,end+1,7,11,GOLD)
				box(x-2,end+4,5,2,RED)
				box(x,end+3,1,7,BRASS)
	if game.step>M.KING:
		person(383,139,1,-1,3)
		person(487,139,3,-1,roundi(6+3*sin(game.clock*0.12)))
		if game.talk=="names" and game.page>=4:
			lantern(365,107+roundi(2*sin(game.clock*0.2)),true)
	_rope(434,0,66)
	_bell(434,75)
	_rope(434,76,63,RED)
	if game.step>=M.CALL:
		for i in 6:
			box(426,90+4*i,17,2,IVORY)
	if game.step==M.MAP or game.movie=="chart":
		var x:=555-roundi(16*_progress("chart",45))
		_plank(x-22,127,45)
		box(x-16,99,33,24,INK)
		box(x-14,101,29,20,IVORY)
		for i in 12: box(x-12+i*2,110+roundi(sin(i*0.8)*4),2,2,WOOD)
		Rune.star(self,Vector2(x+10,108),4,RED)
	if game.movie=="dawn" or game.talk=="dawn":
		_dawn()


func _dawn() -> void:
	var p:=1.0 if game.talk=="dawn" else _progress("dawn",160)
	var left: int=game.scroll
	box(left,0,320,139,Color(1,0.56,0.17,0.33*p))
	# The first twelve threads end on the hill. The thirteenth runs to sea.
	for i in 12:
		var x:=left+18+i*15
		var h:=roundi((78+sin(i*0.7)*16)*smoothstep(0.34,0.9,p))
		bar(Vector2(left+70+i*7,0),Vector2(x,h),Color("201632bf"),2)
		box(x-1,h,3,3,RED)
	for i in 12:
		var x:=left-85-i*17+roundi(p*264)
		var y:=125-roundi((x-left)*0.22)
		person(x,y,2+i%2,1,6)
		lantern(x+11,y-10)
	person(left+240,138,0,1,roundi(7+3*sin(game.clock*0.13)),true)
	for i in 3:
		bar(Vector2(left+253,124+i),Vector2(left+320,68+i),INK,2)
	for i in 7: box(left+257+i*9,119-8*i,2,2,RED)


func _pier() -> void:
	var p:=_progress("ship",90)
	var x:=215+roundi(p*65)
	var y:=128+roundi(2*sin(game.clock*0.07))
	box(x-70,y,145,12,INK)
	for i in 8: box(x-69+i*3,y+i,140-i*6,1,WOOD)
	_plank(x-72,y-3,145)
	_rope(x+26,27,y-30)
	for i in range(0,68):
		var w:=12+int(i*0.8)+roundi(8*sin(i*0.046))
		box(x+22-w,42+i,w,1,Color("f4c68b") if i%15 else BRASS)
		box(x+22-w,42+i,4,1,RED)
	Rune.star(self,Vector2(x+3,84),10,BRASS)
	for i in 17: box(x+27+i,30+roundi(2*sin(game.clock*0.12-i*0.25)),1,8,RED)
	for i in 13: box(x-88+(i*13+int(game.clock/3.0))%160,y+10+i%5,11,1,TEAL)
	person(85,139,1,1,7)
	person(116,139,3,1,6)


func _draw() -> void:
	if not game.is_node_ready(): return
	match game.zone:
		0: _grove()
		1: _forge()
		2: _chapel()
		3: _escort()
		4: _throne()
		5: _well()
		6: _pier()
	for r in game.PLATFORMS[game.zone]:
		_plank(r.position.x,r.position.y,r.size.x)
	if game.step in game.Chapter.TRAILS and game.zone<3:
		var mask: int=game.chapter.pattern()
		for i in 3: lantern(game.target()-18+18*i,92,(mask & (1<<i))!=0)
	if not game.movie and not game.talk and not game.panel and not game.beam_time and not game.wait:
		point(game.target(),56 if game.step==M.TREE else (104 if not game.near() else 97))
