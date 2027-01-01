extends "res://art/river.gd"
## The same twelve beams, lift and ladder are visible on both journeys.
const Works=preload("res://art/foundry_works.gd")
const F=preload("res://run/foundry.gd").Step
const W=preload("res://run/foundry.gd").Weight


func _panel_plate(x: int,y: int,width: int,h: int) -> void:
	box(x-3,y-3,width+6,h+6,INK)
	box(x-1,y-1,width+2,h+2,BRASS)
	box(x+1,y+1,width-2,h-2,MID)
	for a in [x+3,x+width-4]:
		for b in [y+3,y+h-4]:
			box(a-1,b-1,3,3,INK)
			box(a-1,b-1,2,2,GOLD)


func _classroom() -> void:
	for i in 2:
		var x: int=game.BENCHES[i]
		var leaves: int=game.lesson.leaves[i]
		_panel_plate(x-53,31,106,94)
		for j in 3:
			var px:=x-28+j*28
			var ink:=TEAL if j<leaves else WOOD
			draw_circle(Vector2(px,46),10,INK)
			for d in [-1,1]:
				bar(Vector2(px,53),Vector2(px+6*d,42),ink,3)
			if j<leaves:
				draw_texture(halo,Vector2(px-24,22),JADE)
				box(px,39,1,13,IVORY)
		Works.cog(self,Vector2(x+20,92),23,-game.clock*0.013,leaves==3)
		var pulse:=0.0
		if game.movie=="stuck" and i==1: pulse=absf(sin((game.tick-1)*PI/10))
		elif game.movie=="model" and i==0: pulse=sin(PI*clampf((game.tick-30)/29.0,0,1))
		var p:=Vector2(x-12,88+roundi(13*pulse))
		bar(Vector2(x+22,91),p,INK,12)
		bar(Vector2(x+22,91),p,BRASS,8)
		var angle:=PI*0.5 if not leaves else -0.6 if leaves==1 else 0.0
		draw_set_transform(p,angle)
		Works.palm(self,Vector2.ZERO,TEAL if leaves==3 else PARCH,leaves==3)
		draw_set_transform(Vector2.ZERO)
		if i==1 and game.lesson.pin:
			box(x,65,4,35,INK)
			box(x+1,65,2,35,RED)
			box(x-3,66,10,3,LIGHT)
		for n in 17:
			box(x-41+5*n,112,3,6,GOLD if n<game.lesson.strokes[i] else INK)
		for d in [-1,1]: box(x+d*43,126,6,13,WOOD)
	Works.threshold(self,568,game.clock)
	lantern(390,67)
	lantern(26,71)


func _engraver() -> void:
	_panel_plate(56,27,204,83)
	var f:=1.0 if game.step>F.RULER else _progress("align",95)
	_plank(124,115,84)
	for i in 26: box(70+i*7,98,1,8 if i%5==0 else 4,PARCH)
	box(77,69,27,6,BRASS)
	box(98,54,6,37,GOLD)
	box(96,67,10,9,TEAL)
	for j in 12:
		var x:=107+j*11
		var y:=67+roundi((1-f)*(22 if j%2 else -22))
		box(x-1,y-1,12,13,INK)
		box(x,y,10,10,JADE if f<1 else CYAN)
		box(x,y+2,10,3,IVORY)
		box(x+2,y+7,8,2,BLUE)
		bar(Vector2(x,y+9),Vector2(x+8,y+1),TEAL,1)
	if f==1:
		bar(Vector2(237,72),Vector2(248,72),IVORY,3)
		point(244,72)
	for j in 2:
		var x:=267+j*56
		_panel_plate(x,42,48,76)
		box(x+4,47,40,64,PARCH)
		for k in 5:
			box(x+10,53+k*5,24+(k%3)*3,2,BRASS if k==0 else WOOD)
		if j==0:
			box(x+18,95,15,8,BRASS)
			for k in 6: box(x+14+4*k,84+abs(k-2),2,15,BRASS)
		else:
			box(x+21,82,17,20,RED)
			box(x+26,85,6,14,PARCH)
			box(x+23,91,12,3,PARCH)
	_panel_plate(491,27,89,98)
	box(530,56,12,61,JADE)
	box(520,52,32,9,TEAL)
	box(527,73,18,19,INK)
	for j in 3: box(518,73+7*j,36,6,RED if j==1 else BRASS)
	box(532,73,9,20,GOLD)
	if game.step==F.SHAFT: lantern(627,86)


func _cage(x: int,y: int) -> void:
	for d in [-1,1]:
		Works.chain(self,x+34*d,-10,y-54,int(game.clock/5.0))
		box(x+34*d-3,y-64,7,66,INK)
		box(x+34*d-2,y-62,4,64,BRASS)
		box(x+34*d-1,y-62,1,63,GOLD)
	box(x-35,y-62,70,60,Color("20162cee"))
	for k in 7: box(x-28+k*9,y-60,2,59,WOOD)
	_plank(x-41,y-65,82)
	_plank(x-41,y,82)
	lantern(x,y-54)


func _rack() -> void:
	_panel_plate(54,26,258,99)
	var progress:=1.0 if game.step>F.CRADLE or game.talk=="refuse" else _progress("map",112)
	for j in 12:
		var x:=82+j*18
		var y:=43+12*(j%2)
		var lit:=progress>(j+0.5)/14
		bar(Vector2(172,97),Vector2(x,y),GOLD if lit else INK)
		box(x-6,y-8,13,18,INK)
		box(x-5,y-7,11,16,RED if lit else WOOD)
		box(x-2,y-4,5,9,LIGHT if lit else MID)
	box(136,107,72,9,INK)
	box(137,108,70,3,GOLD)
	if game.movie=="map" or game.talk=="refuse":
		box(161,80,21,6,TEAL)
		box(170,72,4,34,IVORY)
		Works.palm(self,Vector2(253,94),PARCH,true)
		if progress>0.85: point(247,94)
	for x in [445,487]:
		box(x,16,6,140,WOOD)
		box(x,16,2,140,GOLD)
	for j in 10: box(448,21+j*13,41,4,BRASS)
	Works.cog(self,Vector2(390,42),45,0.16)
	lantern(422,87,game.step==F.LADDER)


func _pit() -> void:
	for j in 4: Works.chain(self,49+123*j,0,137)
	Works.cog(self,Vector2(280,85),41,game.clock*0.004,false)
	for i in 2:
		var x: int=game.CHAINS[i]
		var state: int=game.s.weights[i]
		var y:=54 if state>=W.HELD else 77
		if game.station==i and game.movie=="slip": y-=roundi(18*sin(PI*game.tick/48.0))
		var rot: float=_progress("wheel",65)*TAU if game.station==i else 0.0
		Works.chain(self,x,0,y+5,roundi(rot*6))
		Works.cog(self,Vector2(x-31,91),19,rot,state>W.RUST)
		_panel_plate(x-21,y,42,33)
		for j in 4: box(x-16,y+5+j*6,32,3,TEAL if state==W.HUNG else WOOD)
		if state<W.FREE: box(x-28,75,55,5,FIRE)
		if state>=W.HELD: _plank(x-28,y+34,56)
		lantern(x+31,69,state==W.HUNG)
		if game.movie=="hit" and game.station==i:
			Works.mallet(self,Vector2(x,36+roundi(28*smoothstep(1,24,game.tick))),1,true)
			if game.tick>23: point(x-16,75)
	_cage(625,139)
	for i in 12:
		var x:=548+i*14
		box(x,26,11,6,TEAL if game.s.weights[int(i/6.0)]==W.HUNG else WOOD)


func _walkway() -> void:
	_cage(51,139)
	Works.cog(self,Vector2(190,146),42,0.16)
	_plank(145,114,98)
	box(187,82,7,33,INK)
	var a:=15 if game.press else 0
	if game.movie=="bounce":
		a=roundi(15*(1-smoothstep(9,35,game.tick))+8*sin(game.tick*0.31)*(1-smoothstep(35,73,game.tick)))
	bar(Vector2(170,108),Vector2(211,77+a),INK,10)
	bar(Vector2(170,108),Vector2(211,77+a),GOLD,6)
	if game.movie=="bounce" and game.tick>=35: point(210,77)
	for i in 12:
		var x:=94+20*i
		box(x,0,11,51,INK)
		box(x+2,7,6,33,JADE)
		box(x,44,11,6,TEAL)
	_plank(82,50,256)
	bar(Vector2(309,58),Vector2(431,85),PARCH,2)
	lantern(346,73)
	person(396,139,1,-1,8)
	if game.step<=F.BENCH:
		box(375,117,16,11,INK)
		box(376,118,14,9,PARCH)
		box(381,121,4,4,RED)
	for x in [434,486]: box(x,123,6,16,WOOD)
	_plank(427,121,72)
	Works.block(self,roundi(game.block),139,game.step==F.DOOR)
	Works.threshold(self,790,game.clock)


func _hand() -> void:
	Works.threshold(self,160,game.clock)
	for x in [78,242]: Works.block(self,x,139,true)
	var t:=_progress("catch",90)
	var y:=93+roundi(t*27)
	bar(Vector2(220,121),Vector2(152,129),INK,9)
	bar(Vector2(220,121),Vector2(152,129),GOLD,4)
	bar(Vector2(175,116),Vector2(155,y),JADE,7)
	Works.palm(self,Vector2(155,y),TEAL,true,true)
	if t>0.25:
		bar(Vector2(game.hero.position.x,124),Vector2(150,y+6),PARCH,5)
		draw_arc(Vector2(161,114+22*t),10,0,PI,10,BRASS,3)


func _camp() -> void:
	Vista.sky(self,0,game.clock)
	Works.deck(self,0,139,320)
	_tent(147,139,94)
	for j in 3: lantern(228+j*28,85)
	var t:=1.0 if game.talk else _progress("bowls",69)
	var bob:=0
	if game.movie=="bowls":
		for n in [76,110,144]:
			var dt:=absi(game.tick-n)
			if dt<9: bob=9-dt
	person(127,139,0,1,4)
	person(214,139,1,-1,6)
	_plank(145,131,57)
	for x in [161,185]:
		draw_circle(Vector2(x,124),7,IVORY)
		box(x-8,123,16,6,JADE)
		box(x-7,122,14,2,TEAL)
	var p:=Vector2(134+11*t,97+12*t)
	bar(Vector2(128,126),p,INK,8)
	bar(Vector2(128,126),p,JADE,5)
	draw_circle(p,3,PARCH)
	for j in 2: bar(p+Vector2(-3,j*2),Vector2(163,113+j+bob),GOLD)
	if bob>5: Rune.star(self,Vector2(162,119),6,LIGHT)
	for j in game.taps: Rune.star(self,Vector2(152+j*15,83),3,TEAL)
	if game.talk and game.page>=2:
		for j in 3: point(232+j*27,101)


func _freight() -> void:
	_cage(380,139)
	Works.cog(self,Vector2(193,86),43,0.16)
	var out: bool=game.step>=F.ASCEND
	if out:
		bar(Vector2(243,24),Vector2(191,77),INK,14)
		bar(Vector2(243,24),Vector2(191,77),BLUE,9)
		Works.palm(self,Vector2(191,85),PARCH,true)
		box(201,73,3,13,GOLD)
	else:
		var x:=182-roundi(26*_progress("nail",56))
		box(x-2,82,5,35,INK)
		box(x-1,82,3,34,GOLD)
		box(x-7,82,15,4,TEAL)
	bar(Vector2(87,107),Vector2(234,96),INK,9)
	bar(Vector2(87,107),Vector2(234,96),BRASS,5)


func _ride() -> void:
	var up: bool=game.movie!="down"
	var t:=_progress(game.movie,game.DURATION[game.movie])
	var h:=roundi(370*t)*(1 if up else -1)
	var x: int=game.scroll
	box(x,0,320,159,INK)
	for j in 8:
		var y:=posmod(j*68+h,544)-64
		if y>180: continue
		box(x,y,320,16,MID)
		box(x,y+1,320,2,BRASS)
		for k in 4: box(x+9+k*82,y+6,4,4,GOLD)
	for k in [-1,1]:
		var px: int=x+160+k*129
		Works.chain(self,px,0,163,h)
		Works.cog(self,Vector2(px,80),32,h*0.024)
	if up:
		_cage(x+160,139)
		for j in 12:
			var y:=25+j*9
			box(x+22,y,58,5,BRASS)
			box(x+240,y,58,5,BRASS)
			box(x+67,y,8,4,TEAL if game.tick>j*10 else GOLD)
	else:
		for px in [x+135,x+181]: box(px,0,5,159,BRASS)
		for j in 13: box(x+135,j*13+posmod(h,13),48,3,GOLD)


func _draw() -> void:
	if not game.is_node_ready(): return
	if game.movie in ["lift","city","down"]:
		_ride()
		return
	Works.room(self,game.scroll,game.clock,game.zone>=2)
	Works.deck(self,0,139,game.WIDTH[game.zone])
	match game.zone:
		0: _classroom()
		1: _engraver()
		2: _rack()
		3: _pit()
		4: _walkway()
		5: _hand()
		6: _camp()
		7: _freight()
	if game.movie or game.panel or game.talk: return
	if game.step==F.LESSON:
		for i in 2:
			if not game.s.seen & (1<<i): point(game.BENCHES[i],25)
	elif game.step==F.WEIGHTS:
		for i in 2:
			if game.s.weights[i]!=W.HUNG: point(game.CHAINS[i],42)
	else:
		point(game.target(),68 if game.step in [F.PAWL,F.HAND,F.PIN] else 99)
