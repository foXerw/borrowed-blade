extends "res://art/cindertide_story.gd"
const Vista=preload("res://art/city_vista.gd")
const Works=preload("res://art/foundry_works.gd")
const K=preload("res://run/citadel.gd")
const ROSE:=Color("ce4d54")
const ROYAL:=Color("412443")
var sign_type:=preload("res://ui/pixel_type.gd").new()


func _spoon(x: int,y: int,tilt: float,lit: bool) -> void:
	draw_set_transform(Vector2(x,y),tilt)
	box(-2,0,5,25,INK)
	box(-1,1,2,22,GOLD if lit else BRASS)
	draw_circle(Vector2(0,25),6,INK)
	draw_circle(Vector2(0,25),4,LIGHT if lit else BRASS)
	box(-2,24,3,2,IVORY)
	draw_set_transform(Vector2.ZERO)


func _kitchen() -> void:
	var k=game.kitchen
	var t: int=game.clock
	for x in range(0,920,56):
		box(x,0,56,140,MID)
		box(x+1,10,52,112,ROYAL)
		box(x+6,22,43,62,INK)
		for j in 6:
			box(x+9+j*6,28,4,49,Color("913e3c") if j%2 else Color("642d41"))
		box(x,83,57,5,BRASS)
		for j in 4: box(x+7+j*12,91,6,36,WOOD)
		if x%112==0:
			box(x,0,5,139,INK)
			lantern(x+1,45)
	for i in 3:
		var center: int=game.DESKS[i]
		for j in 4:
			var x:=center-66+j*44
			var reply: bool=i==0 and j==0 and game.movie=="ANSWER"
			var angle:=0.04*sin(t*0.03+x)
			if reply and game.tick>=40: angle=sin(game.tick*0.36)*0.41
			box(x-2,0,4,36,INK)
			_spoon(x,35,angle,k.lit_tables()>i or reply)
			if reply and game.tick>=44: point(x+11,63)
			_plank(x-10,124,20)
			for d in [-1,1]: box(x+d*7-1,130,3,9,BRASS)
			for coin in 3:
				box(x-7,101-3*coin,14,3,BRASS)
				box(x-6,101-3*coin,10,1,LIGHT)
		_plank(center-93,104,186)
		for d in [-1,1]: box(center+77*d,109,6,30,WOOD)
		box(center-13,86,28,17,INK)
		box(center-12,87,26,15,PARCH)
		for j in 3: box(center-9,89+j*4,14,1,WOOD)
		box(center+6,96,6,5,TEAL if k.lit_tables()>i else RED)
		lantern(center,73,k.lit_tables()>i)
		var x: int=game.PLUGS[i]
		var loose: bool=k.loose & (1<<i)!=0
		var y:=122 if loose else 84
		_line(Vector2(center,103),Vector2(x,y),not loose,GOLD if not loose else WOOD)
		if i==0: box(64,103,16,7,BRASS)
	for i in 3:
		var x: int=game.PLUGS[i]
		var free: bool=k.loose & (1<<i)!=0
		Works.cog(self,Vector2(x,55),26,t*0.01,not free)
		box(x-12,78,25,52,INK)
		box(x-4,82,9,43,WOOD)
		box(x-9,120 if free else 84,19,8,TEAL if free else GOLD)
		if not free and k.step==K.A.UNPLUG: point(x,69)
	if game.movie=="DROP":
		for i in 12:
			var h:=roundi(141*smoothstep(i*3,33+i*3,game.tick))
			box(648+13*i,h,10,12,RED)
			box(651+13*i,h+2,3,7,GOLD)


func _village(x: int,y: int) -> void:
	for i in 4:
		var a:=x-49+i*30
		var h:=17+7*(i%2)
		box(a-11,y-h,24,h,INK)
		box(a-9,y-h,20,h-1,WOOD)
		Vista.roof(self,a,y-h-11,16,MID)
		for d in [-1,1]: box(a+d*5-2,y-h+5,4,6,LIGHT)
	box(x-65,y,130,3,GOLD)


func _gallery(real: bool) -> void:
	var t: int=game.clock
	var mask: int=game.gear()
	_boat(7,141,62)
	lantern(37,81)
	for i in 3:
		var x: int=game.LEVERS[i]
		var demo: bool=game.movie=="MODEL" and game.test_id==i
		var valid:=i<2 or mask==7
		var active: bool=real or game.s.tried & (1<<i)!=0
		var tint:=TEAL if active and valid else GOLD if valid else ROSE
		if not real:
			box(x-76,29,153,85,INK)
			box(x-73,32,147,79,Color("1d3455"))
			for j in 5: box(x-70,38+j*13,141,1,BLUE)
		_village(x,99)
		var flood:=0
		if demo: flood=roundi(smoothstep(9,80,game.tick)*[2,44,20][i])
		var edge:=x-64
		for j in 4:
			var depth:=flood if i!=2 or j<2 else 1
			box(edge+32*j,99-depth,32,depth+4,Color(JADE,0.69))
			box(edge+32*j,99-depth,32,2,CYAN)
			box(edge+32*j+posmod(int(t/3.0)+7*j,22),100-depth,9,1,IVORY)
		if i==2:
			for j in 3:
				var a:=x-32+j*32
				draw_arc(Vector2(a,42),10,0,TAU,12,TEAL if mask & (1<<j) else RED,2)
				if mask & (1<<j): Rune.star(self,Vector2(a,42),4,LIGHT)
				else: bar(Vector2(a-4,46),Vector2(a+4,38),RED,2)
			for j in [-1,1]:
				var offset:=roundi(18*sin(t*0.1)) if demo else 0
				person(x+j*(38+offset),113,3 if j==1 else 2,-j)
		elif i==0:
			person(x+36,112,2,-1,6)
			Works.cog(self,Vector2(x+47,100),11,0.7)
		else: _boat(x-33,104-flood,51)
		_plank(x-59,112,118)
		Works.block(self,x,139,active)
		var tilt:=roundi(20*game.progress()) if demo else 0
		bar(Vector2(x,128),Vector2(x-9+tilt,94),INK,6)
		bar(Vector2(x,128),Vector2(x-9+tilt,94),BRASS,3)
		draw_circle(Vector2(x-9+tilt,94),5,tint)
		if not real and not active and valid: point(x,57)
	if not real: _scroll_map(611,98,3)


func _stairs() -> void:
	for j in 12:
		var x:=118+j*52
		var y:=134-j*5
		box(x,y,52 if j<11 else 145,98,INK)
		_plank(x,y,52 if j<11 else 145)
		box(x+12,y+8,7,22,WOOD)
		box(x+13,y+9,4,16,BRASS)
		Works.cog(self,Vector2(x+29,y+42),21,game.clock*0.006*(1 if j%2 else -1),false)
		box(x+5,y+21,43,2,WOOD)
		box(x+28,y+9,2,10,GOLD)
	for i in 4:
		var x: int=game.WATCH[i]
		var y: int=game.height_at(x)
		_rope(x+6,0,y-37)
		lantern(x+6,y-32,i<game.s.messages)
		if i<game.s.messages: Rune.star(self,Vector2(x+6,y-44),4,TEAL)
	if game.step>=K.Step.FALL or game.movie=="PUSH":
		for a in [375,402]: box(a,32,5,102,WOOD)
		for j in 9: box(375,34+12*j,32,3,GOLD)
	Vista.sovereign(self,769,79,-1,true,false,1.0 if game.movie=="PUSH" else 0.0)


func _gate() -> void:
	var t: int=game.clock
	for j in 12:
		var x:=51+j*27
		var a:=clampf((game.tick-38-j*9)/24.0,0,1) if game.movie=="SPOONS" else 1.0 if game.step==K.Step.SPOONS else 0.0
		var h:=roundi(a*a*76)
		box(x,0,3,37-roundi(24*a),INK)
		_spoon(x,36+h,sin(t*0.05)*0.04+a*0.76,a>0)
	Works.cog(self,Vector2(248,89),42,t*0.014)
	Works.cog(self,Vector2(175,107),29,-t*0.021)
	Vista.sovereign(self,322,139,-1,game.step!=K.Step.SPOONS,false,0)
	box(201,119,125,5,INK)
	box(202,120,121,2,GOLD)
	if game.step==K.Step.SPOONS:
		box(244,104,5,28,TEAL)
		Works.palm(self,Vector2(294,100),PARCH,true)


func _doorway(x: int,t: float) -> void:
	var w:=roundi(48*(1-t))
	for d in [-1,1]:
		box(x+27*d-3,56,7,83,INK)
		box(x+27*d-2,59,4,80,BRASS)
		lantern(x+d*44,85)
	Vista.roof(self,x,31,44,MID)
	box(x-24,61,48,77,LIGHT)
	box(x-24,61,w,77,WOOD)
	if w>5:
		for j in range(0,w,8): box(x-24+j,61,2,77,BRASS)
		box(x-30+w,104,6,4,GOLD)
	for i in 3: box(x-33,118-i*8,11,1,TEAL)
	if t>0.72: person(x+2,139,1,-1,6)


func _credits() -> void:
	var x: int=game.target()
	box(game.scroll,0,320,139,Color("291b37b0"))
	match game.action:
		"HEDOR":
			for j in 12:
				var a:=x-66+12*j
				box(a,47,10,58,IVORY)
				for n in 4: box(a+2,52+n*7,6,2,WOOD)
				box(a+2,92,6,7,RED if j<1+int(game.clock/15.0)%12 else GOLD)
			person(x+34,139,2,-1,7)
			lantern(x-81,84)
		"SATTIN":
			_boat(x-76,138,157)
			for a in [x-52,x+62]: box(a,70,4,55,WOOD)
			box(x-61,67,134,14,MID)
			for i in range(0,129,7): box(x-59+i,78,4,2,PARCH)
			_sattin(x+36,130,-1)
		"DEEDS":
			for j in 12: person(x-104+18*j,107,j%4,1 if j<6 else -1)
			Vista.sovereign(self,x+49,139,-1,false,false,0)
			person(x+19,139,0,-1,6)
			box(x+24,113,18,17,PARCH)
			box(x+32,117,6,5,RED)


func _morning() -> void:
	var name_: String=game.action
	if name_ in game.AFTER:
		_credits()
		return
	var finished: bool=not game.closing.is_empty()
	var t: float=game.progress() if game.movie or finished else 0.0
	match game.zone-5:
		0:
			for x in [75,483]:
				Works.cog(self,Vector2(x-30,91),29,game.clock*0.012)
				Works.chain(self,x-32,0,143)
			Works.block(self,96,139,true)
			box(90,80,13,42,PARCH)
			for j in 12: box(91+j%3*4,84+floori(j/3.0)*7,3,4,RED)
			var w:=t if name_=="HELP" else 1.0 if name_=="OPEN" else 0.05*t
			_doorway(262,w)
			person(303,139,0,-1,7)
			if name_=="OPEN":
				_doorway(473,t)
				person(518,139,3,-1,6)
				if t>0.6:
					box(363,70,75,23,INK)
					box(365,72,71,19,WOOD)
					sign_type.write(self,"今天休息",377,76,LIGHT)
		1:
			var n: int=10 if finished else game.s.beat
			var h:=roundi(122-14*minf(n+t,4))
			for x in [148,296,444,592,740]: _village(x,109)
			_doorway(347,0.0)
			box(game.scroll,h,320,153-h,Color("0e4165b3"))
			for j in 13:
				var a: int=posmod(j*71+int(game.clock/4.0),320)+game.scroll
				box(a,h+3+(13*j)%27,16,1,CYAN if j%2 else JADE)
			box(game.scroll,h,320,2,CYAN)
			box(game.scroll,h+2,320,1,LIGHT)
			box(461,51,6,75,BRASS)
			for j in 3: box(458,58+j*10,12,2,LIGHT)
			if n>4: _boat(483+roundi(83*t) if name_=="ROW" else 566,116,90)
			if n<=4:
				person(643,139,1,-1)
				person(660,139,3,-1,7)
				person(684,139,0,-1)
				for d in [611,629]:
					box(d,108,11,6,TEAL)
					box(d+2,106,8,2,LIGHT)
			else:
				var len_: int=99 if name_=="CHILD" else roundi(t*99) if name_=="PLANK" else 0
				if len_>0:
					_plank(635,131,len_)
					for i in range(0,len_,13): box(635+i,131,4,1,TEAL)
				if name_=="CHILD":
					var u:=smoothstep(20,86,game.tick) if game.movie or finished else 0.0
					person(799-roundi(78*u),139-roundi(31*sin(PI*u)),1,-1,5)
		2:
			if name_ in ["WAKE","DOOR"]:
				_doorway(584,t if name_=="DOOR" else 0.0)
				person(443,131,0)
				box(420,119,52,20,WOOD)
				box(416,119,56,12,JADE)
				lantern(481,92)
				return
			_village(103,88)
			Vista.water(self,game.scroll,123 if name_=="CUT" else 82,320,game.clock)
			for i in 3:
				var x: int=[177,269,358][i]
				var lit: bool=game.s.beat>i+1
				Works.chain(self,x,0,101,roundi(12*t))
				lantern(x,53,lit)
				if i==1:
					for d in [-1,1]: Works.cog(self,Vector2(x+d*16,88),16,d*2.1*t,lit)
				elif i==0:
					box(x-12,68,24,22,BRASS)
					box(x-16,89,32,4,GOLD)
					draw_circle(Vector2(x+roundi(11*sin(PI*t)),96),5,IVORY)
				else: draw_arc(Vector2(x,91),11,0,TAU*(0.38 if lit else 1.0),17,GOLD,3)
			_sattin(308,139,-1)
			person(463,139-roundi(t*6),3,-1,6)
			if name_=="STONE": draw_circle(Vector2(460+roundi(t*24),125+roundi(t*10)),3,IVORY)


func _draw() -> void:
	if not game.is_node_ready(): return
	var z: int=game.zone
	Vista.sky(self,game.scroll,game.clock,z>=5)
	match z:
		0: _kitchen()
		1,4: _gallery(z==4)
		2: _stairs()
		3: _gate()
		_: _morning()
	if z!=2: Works.deck(self,game.scroll,139,320)
	if game.movie or game.panel or game.talk: return
	if z in [1,4]:
		if z==1 and game.s.tried&3==3: point(612,71)
		for i in 3:
			if z==4 or not game.s.tried & (1<<i): point(game.LEVERS[i],73)
	else: point(game.target(),game.height_at(game.target())-43)
