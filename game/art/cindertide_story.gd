extends "res://art/belltower.gd"
## The three clues share a silhouette. In the lantern projection the holes
## in the sail sit over the stamps and a blue line crosses the home mark.
const C=preload("res://run/cindertide_story.gd").Step
const BLUE:=Color("245078")
const CYAN:=Color("54dedd")
const JADE:=Color("277f8e")
const PARCH:=Color("ffda93")
const FIRE:=Color("ff783c")
const SKY:=Color("7cd4f3")


func _water(x: int,y: int,w: int) -> void:
	box(x,y,w,159-y,Color("102c50"))
	for j in 6:
		for i in range(0,w,26):
			var k: int=(i+int(game.clock/(3.0+j))+j*7)%w
			box(x+k,y+j*3,mini(w-k,8+(k%8)),1,JADE if j>1 else CYAN)
	for j in 3: box(x,y+j*5,w,1,Color("3fcacc33"))


func _line(a: Vector2,b: Vector2,tight: bool,tint:=IVORY) -> void:
	var c:=(a+b)*0.5+Vector2(0,0 if tight else 20)
	for ink in [INK,tint if tight else BRASS]:
		bar(a,c,ink,4 if ink==INK else 2)
		bar(c,b,ink,4 if ink==INK else 2)


func _boat(x: int,y: int,w: int,tint:=BRASS) -> void:
	for j in 16:
		var edge:=int(j*0.91)
		box(x-w+edge,y+j,w*2-edge*2,1,INK)
		if j>1 and j<14: box(x-w+edge+3,y+j,2*w-edge*2-6,1,tint if j%4 else WOOD)
	for k in range(x-w+18,x+w-14,13):
		box(k,y+6,5,4,INK)
		box(k+1,y+6,2,2,GOLD)
	box(x-w-2,y,2*w+4,2,PARCH)


func _sail(x: int,y: int,w: int,h: int,tint: Color,holes:=false) -> void:
	box(x-2,y-10,5,h+18,INK)
	box(x,y-9,2,h+15,WOOD)
	for i in h:
		var k:=float(i)/h
		var d:=roundi(0.75*w+w*0.22*sin(k*PI)+2*sin(game.clock*0.045+k*7))
		box(x+3,y+i,d,1,INK)
		box(x+4,y+i,d-2,1,tint if i%14 else tint.darkened(0.25))
		box(x+d-2,y+i,4,1,BRASS)
	if holes:
		for k in range(3):
			var p:=Vector2(x+10+k*11,y+17+abs(1-k)*14)
			draw_circle(p,5,WOOD)
			draw_circle(p,3,INK)
			Rune.star(self,p,3,GOLD)


func _flame(x: int,y: int,n: int) -> void:
	draw_texture(halo,Vector2(x-24,y-28),FIRE)
	for i in n:
		var height:=roundi(8+7*sin(i*0.78+game.clock*0.15))+i%4
		box(x+i*3,y-height,4,height,RED)
		box(x+i*3+1,y-height+3,3,maxi(1,height-3),GOLD)
		box(x+i*3-2,y-12-(game.clock+5*i)%17,2,2,FIRE)


func _scroll_map(x: int,y: int,mask: int) -> void:
	box(x-43,y-25,86,51,INK)
	box(x-40,y-22,80,45,PARCH)
	for side in [-42,37]:
		box(x+side,y-26,5,52,WOOD)
		box(x+side+1,y-25,2,50,GOLD)
	if mask & 1:
		for j in 8:
			box(x-32,y-17+j*5,56-j%3*7,1,WOOD)
			box(x+24,y-18+j*5,5,3,RED)
	if mask & 2:
		for j in 3:
			var p:=Vector2(x-24+21*j,y-10+abs(1-j)*17)
			draw_circle(p,7,BRASS)
			draw_circle(p,5,GOLD)
			Rune.star(self,p,4,IVORY)
	if mask & 4:
		for i in 33: box(x-33+i*2,y+roundi(sin(i*0.43)*3),2,3,JADE)
		box(x-5,y-1,9,8,RED)
		bar(Vector2(x-8,y-1),Vector2(x,y-7),INK,2)
		bar(Vector2(x,y-7),Vector2(x+7,y-1),INK,2)


func _sattin(x: int,y: int,face: int,cut:=0.0) -> void:
	# White plumes, amber brim and sea-green collar echo the combat sprite.
	person(x,y,3,face,7)
	draw_set_transform(Vector2(x,y),0,Vector2(face,1))
	for i in 8:
		box(-12-i,-24-roundi(sin(i*0.42)*4),3,5,RED)
		box(-11-i,-25-roundi(sin(i*0.42)*4),2,2,FIRE)
	box(-10,-26,19,3,GOLD)
	box(-7,-29,13,3,INK)
	box(-4,-28,9,2,BLUE)
	box(-9,-17,11,4,JADE)
	box(-7,-17,9,1,TEAL)
	Rune.star(self,Vector2(2,-26),4,LIGHT)
	var grip:=Vector2(10,-14)
	var tip:=grip+Vector2.from_angle(lerpf(-1.36,0.87,cut))*21
	bar(grip,tip,INK,5)
	bar(grip,tip,IVORY,3)
	bar(grip+Vector2(-4,0),grip+Vector2(4,0),GOLD,2)
	draw_set_transform(Vector2.ZERO)


func _deck() -> void:
	_water(0,118,320)
	if game.step==C.OVERLAY:
		_plank(0,139,320)
		_rope(209,0,39)
		lantern(209,43)
		var progress:=1.0 if game.talk=="overlay" else _progress("project",120)
		if progress>0:
			for i in 5:
				bar(Vector2(209,48),Vector2(164+i*22,105),Color("ffdd773e"),10)
			_scroll_map(209,92,7 if progress>0.66 else (3 if progress>0.33 else 1))
			draw_texture(halo,Vector2(185,69),Color("ffe4a480"))
		else:
			for i in 3: _scroll_map(62+96*i,92,1<<i)
		return
	var dx:=roundi(155*_progress("sail",83))
	_sail(173,44,65,58,IVORY,true)
	_flame(186,85,13)
	_boat(205,103,58,WOOD)
	_sail(252,63,49,47,PARCH)
	for j in 6:
		var x:=261+j%3*10
		var y:=79+int(j/3.0)*14
		box(x,y,5,5,RED)
		for k in 3: box(x+k*2,y-3,1,4,RED)
	_boat(272,113,46,JADE)
	_boat(61+dx,137,74)
	_sail(6+dx,63,32,60,Color("abdfdb"))
	lantern(107+dx,105)
	_sattin(157,103,-1,0.22)


func _beacon(x: int,y: int,lit: bool) -> void:
	var tint:=TEAL if lit else MID
	box(x-23,y-3,46,4,INK)
	box(x-21,y-2,42,2,tint)
	for d in [-23,23]:
		box(x+d-2,y-8,5,8,INK)
		box(x+d-1,y-7,3,5,tint)
	if lit: draw_texture(halo,Vector2(x-24,y-30),CYAN)


func _port() -> void:
	for x in [304,368,434,513]:
		box(x-3,41,6,98,INK)
		box(x-2,42,2,97,BRASS)
		bar(Vector2(x,72),Vector2(x+37,103),WOOD,4)
	_plank(290,37,248)
	var lowered: float=1.0 if game.step in [C.SECOND,C.INSPECT,C.DOCK] else _progress("drop",77)
	for x in [478,529]:
		_rope(x,36,34+roundi(lowered*54))
		_wheel(x,37,8,lowered*4)
	_boat(503,69+roundi(lowered*54),38,RED)
	_wheel(441,59,10,lowered*PI)
	_rope(111,0,68)
	lantern(111,71,game.s.primed or game.step!=C.LAND)
	_beacon(111,139,true)


func _gap() -> void:
	var flip:=1.0 if game.step in [C.SECOND,C.INSPECT,C.DOCK] else _progress("flip",74)
	_sail(395,23,8+roundi(56*absf(2*flip-1)),66,IVORY,flip>0.5)
	for i in 3: _rope(270+108*i,0,44+i*11)
	if game.step in [C.LAND,C.WORK] and not game.s.primed:
		var x: int=game.wind_x()
		for i in 7:
			var t: float=game.clock*0.08+i*0.8
			var y:=130-i*9
			draw_arc(Vector2(x,y),14+i,0.1+t,3.6+t,11,Color("80fce69f"),1)
			box(x+roundi(21*sin(t)),y,4,2,IVORY)
		_beacon(x,139,true)
	for j in 9:
		box(252+(game.clock*2+j*29)%272,54+j*9,12,1,Color("b2effa80"))


func _dam() -> void:
	_beacon(111,139,game.flashing())
	for i in 2:
		var x:=322+i*98
		var y:=117-i*23
		var fixed: bool=(game.s.ruler and i==0) or game.step in [C.SECOND,C.INSPECT,C.DOCK]
		var height:=53 if fixed else 47+roundi(10*sin(game.clock*0.045+i*2))
		box(x-10,24,20,115,INK)
		box(x-7,27,14,111,BLUE)
		box(x-5,139-height,10,height,JADE)
		box(x-5,139-height,10,2,TEAL)
		for j in range(36,134,6): box(x-7,j,4 if j%12 else 9,1,PARCH)
		if fixed: box(x-14,84,29,3,TEAL)
		_beacon(x,y,game.flashing() or fixed)
	for i in 10:
		var x:=574+i*8
		bar(Vector2(x,139),Vector2(x+11,123+i%5),JADE,2)


func _shore() -> void:
	var z: int=game.zone
	match z:
		0: _port()
		1: _gap()
		2: _dam()
	for r in game.LEDGES[z]:
		_plank(r.position.x,r.position.y,r.size.x)
		if z==2: _beacon(r.get_center().x,r.position.y,game.flashing())
	_plank(631,122,85)
	_scroll_map(670,94,1<<z)
	person(713,139,[3,2,0][z],-1,5)
	var dx:=roundi(_progress("home",72)*70)
	_water(724,129,111)
	_sail(759+dx,61,37,62,Color("acf1e2"))
	_boat(784+dx,136,57)
	lantern(822+dx,115)
	for i in 3:
		var x:=27+i*19
		_rope(x,0,58)
		lantern(x,59,i in game.sea.evidence())


func _anchor(x: int,y: int,lit: bool) -> void:
	var ink:=TEAL if lit else GOLD
	draw_circle(Vector2(x,y-13),5,INK)
	draw_circle(Vector2(x,y-13),3,ink,false,2)
	box(x-3,y-9,7,18,INK)
	box(x-1,y-10,3,17,ink)
	box(x-8,y-6,17,2,ink)
	for d in [-1,1]:
		bar(Vector2(x,y+8),Vector2(x+d*11,y+1),INK,6)
		bar(Vector2(x,y+8),Vector2(x+d*11,y+1),ink,3)
		box(x+d*11-2,y-3,5,6,ink)


func _fleet() -> void:
	var lift:=roundi(23*sin(PI*_progress("bob",65)))
	_water(0,117-lift,690)
	var pull:=roundi(13*sin(PI*_progress("probe",53)))
	for j in 4:
		var x:=66+j*60+(pull if game.line_id==0 else 0)
		var y:=101+j%2*12
		_sail(x-27,y-45,31,39,Color("964045"),false)
		_boat(x,y,45,WOOD)
		_line(Vector2(x-10,y),Vector2(x+20,y-54),true)
	_plank(0,139,690)
	_line(Vector2(185,116),Vector2(110,77),game.step!=C.WALL or pull>0)
	_wheel(197,118,15,_progress("pin",45)*3)
	_wheel(390,83,33,(pull*0.084 if game.line_id else 0.0)+_progress("ease",69)*0.74)
	_line(Vector2(390,82),Vector2(403,132),true)
	_line(Vector2(390,82),Vector2(455,113-pull if game.line_id==1 else 113),false)
	_anchor(390,119,game.step==C.TEMPLE)
	for j in 2:
		var x:=197+j*193
		_rope(x,0,36)
		lantern(x,40,game.s.probed & (1<<j)!=0)
		if game.s.probed & (1<<j): box(x-13,135,27,3,TEAL)
	_rope(455,0,111,IVORY)
	draw_circle(Vector2(455,115),8,INK)
	draw_circle(Vector2(455,115),6,RED)
	box(449,112,13,4,IVORY)
	if game.step==C.TEMPLE:
		for i in 3: lantern(498+i*21,60)
		_sattin(508,139,-1,0.28)
		bar(Vector2(512,113),Vector2(510,135),LIGHT,3)
	for r in game.LEDGES[4]: _plank(r.position.x,r.position.y,r.size.x)


func _slip() -> void:
	_water(0,99,468)
	_plank(0,139,468)
	for x in [120,305]:
		_rope(x,0,62)
		_wheel(x,60,10,game.s.ratchet*PI/2.0)
	var turn: float=game.s.ratchet
	if game.movie=="tow": turn-=1-_progress("tow",75)
	var x:=168+roundi(turn*24)
	var y:=87+roundi(3*sin(game.clock*0.045))
	draw_set_transform(Vector2(x,y),0.09*(turn-2))
	_boat(0,0,58)
	_anchor(0,-12,true)
	draw_set_transform(Vector2.ZERO)
	for i in 2:
		var post:=120+i*185
		var fixed: bool=(game.s.anchors & (1<<i))!=0
		_line(Vector2(post,64),Vector2(x-35+i*70,y),fixed)
		_line(Vector2(post,67),Vector2(post+4,111),fixed)
		_anchor(post,122,fixed)
		lantern(post-27,69,fixed)
		if i<game.s.ratchet: Rune.star(self,Vector2(198+16*i,39),5,GOLD)
	person(368,139,3,-1,6)
	if game.sea.winch():
		_plank(383,128,60)
		for j in 2: _wheel(397+j*22,116,9,0)


func _temple() -> void:
	var out: bool=game.step==C.STAIRS
	var t: float=1.0 if out else game.brake/160.0
	var down:=_progress("tide",116) if game.movie=="tide" else (1.0 if out else 0.0)
	_water(0,91+roundi(50*down),583)
	var x:=202+roundi(t*102)
	var y:=84+roundi(50*down)
	_sail(x-32,y-49,40,42,Color("d84e3e"))
	_boat(x,y,47,RED)
	var ferry:=335+roundi(90*smoothstep(0.33,1,t))
	_line(Vector2(x+31,y+8),Vector2(ferry-28,y+13),t>0.32)
	_boat(ferry,y+7,36,JADE)
	for i in 3:
		_rope(241+29*i,0,35)
		# Two ferries already escaped during the duel. Only the third is stuck.
		lantern(241+29*i,37,i==2 and t<1.0)
	if t<0.28:
		_line(Vector2(x-15,y),Vector2(186,136),true)
		_anchor(186,123,false)
	elif t<0.41:
		for i in 7: Rune.star(self,Vector2(191+i*4,81+i%3*6),2,IVORY)
	_plank(0,139,583)
	_wheel(277,118,19,down*PI*0.33)
	_sattin(221,139,-1,smoothstep(0.18,0.33,t))
	if out:
		for j in 5:
			var h:=roundi((1-down)*27)
			_plank(399+j*28,100+j*8+h,28)
		box(509,71,9,68,INK)
		box(480,80,67,39,WOOD)
		box(482,82,63,34,PARCH)
		for j in 3: box(490+j*13,89,8,2,BRASS)
		for i in 46: box(490+i,103+roundi(sin(i*0.33)*3),1,3,BLUE)
		Rune.star(self,Vector2(514,104),5,RED)


func _draw() -> void:
	if not game.is_node_ready(): return
	match game.zone:
		0,1,2: _shore()
		3: _deck()
		4: _fleet()
		5: _slip()
		6: _temple()
	if game.movie or game.talk or game.panel or game.brake: return
	if game.zone==4 and game.step!=C.TEMPLE:
		for j in 2:
			if game.s.probed==3 or not (game.s.probed & 1<<j): point(197+j*193,92)
	elif game.zone==5 and not game.sea.winch():
		point(120,94)
		point(305,94)
	else:
		var y:=104
		if game.step==C.WORK: y=[51,74,70 if game.s.ruler else 95][game.zone]
		point(game.target(),y)
