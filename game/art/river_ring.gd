extends Node2D
const Vista=preload("res://art/reed_bank.gd")
const Rival=preload("res://actors/warden/river_foe.gd")
const Echo=preload("res://combat/echo_move.gd")
const Fighter=preload("res://combat/swordsman.gd")
const DARK:=Color("19152d")
const GOLD:=Color("ffe285")
const MINT:=Color("79ffdf")
const RED:=Color("ff6846")
@onready var game=get_parent()
@onready var w: Rival=get_node("../Warden")


func _process(_dt: float) -> void:
	queue_redraw()


func box(x: int,y: int,a: int,b: int,c: Color) -> void:
	draw_rect(Rect2(x,y,a,b),c)


func _axle(t: int) -> void:
	var flip:=w.work>=Rival.Work.AXLE or (w.work==Rival.Work.PREVIEW and w.frame>30)
	var h:=roundi(9*sin(PI*w.frame/30)) if w.work==Rival.Work.PREVIEW and w.frame<30 else 0
	for j in 3:
		var x:=j*105+3
		box(x,139-h,103,8,DARK)
		for k in range(x+1,x+102,4): box(k,139-h,3,5,MINT if flip else GOLD)
		for y in [140-h,143-h]: box(x,y,103,1,Color("5a4444"))
	for i in range(0,330,13):
		var x:=posmod(i-floori(t/3.0),330)
		draw_line(Vector2(x,146),Vector2(x-7,156),Color("60d8d2"),2)
	var freed:=w.work==Rival.Work.FREE
	box(50,131+mini(20,w.frame) if freed else 131,220,5,DARK)
	for i in 2:
		var x: int=Rival.POSTS[i]
		var loose: bool=bool(w.loose & 1<<i)
		var y:=128 if loose else 124
		var ink:=MINT if loose else GOLD
		box(x-13,134,26,5,MINT if w.work==Rival.Work.BASKET and i==w.plate else Color("ac5a44"))
		if w.cut & 1<<i: continue
		if loose:
			draw_line(Vector2(x,130),Vector2(146+i*28,132),ink,2)
			box(143+i*28,129,6,6,ink)
		else:
			for j in 3: box(x-10+j*8,y-3,5,16,Color("ab4744"))
		draw_circle(Vector2(x,y),8,DARK)
		draw_arc(Vector2(x,y),6,0,TAU,12,ink,3)
		if w.missed>=2 and not loose:
			for off in [-6,5]:
				box(x+off,108,5,7,GOLD)
				box(x+off,117,5,2,GOLD)
	draw_line(Vector2(0,77),Vector2(320,77),DARK,3)
	var bx:=160
	if w.work>=Rival.Work.BASKET:
		bx=Rival.POSTS[w.plate]
		if w.orbit: bx+=roundi((160-bx)*(1-cos(TAU*w.orbit/90.0)))
	var by:=89-roundi(9*sin(TAU*w.orbit/90.0))
	box(bx-1,76,2,by-73,GOLD)
	box(bx-16,by,32,10,DARK)
	for j in 3:
		box(bx-12+j*9,by-5,7,9,GOLD)
		box(bx-10+j*9,by-3,2,5,RED)
		box(bx-14,by+j*3,28,2,Color("db8646"))
	if w.work==Rival.Work.BASKET:
		for yy in range(103,133,5): box(bx,yy,2,3,MINT)


func _draw() -> void:
	if not game.is_node_ready(): return
	var t: int=game.spar_ticks
	Vista.sky(self,0,t,w.role==Rival.Style.NET)
	box(-4,139,328,18,DARK)
	box(-4,139,328,3,GOLD)
	if w.is_boss():
		_axle(t)
	elif w.role!=Rival.Style.NET:
		for x in [4,94,210,286]: Vista.reeds(self,x,139,t)
	if w.role and (w.state==Rival.Mode.TELL or w.state==Rival.Mode.LUNGE or w.work==Rival.Work.PREVIEW):
		var r:=w.danger()
		var ink:=GOLD if w.gold() else RED
		if w.work==Rival.Work.PREVIEW: ink=MINT
		draw_rect(r,Color(ink,0.32))
		box(roundi(r.position.x),136,roundi(r.size.x),2,Color.WHITE)
		for x in range(roundi(r.position.x),roundi(r.end.x),7):
			box(x,roundi(r.position.y),4,2,ink)
		if w.shuttle:
			var px:=r.end.x if w.facing>0 else r.position.x
			draw_circle(Vector2(px,134),5,ink)
			draw_line(Vector2(w.position.x,123),Vector2(px,134),GOLD,1)
	var f: Fighter=game.fighter
	if f.mode!=Fighter.Mode.CAST: return
	var b:=f.hit_box()
	if b.has_area() and f.casting.kind==Echo.Kind.SNIP:
		var p:=b.get_center()
		draw_line(f.body.position-Vector2(0,12),p,MINT,2)
		draw_arc(p,10,-2,2,12,Color.WHITE,3)
		draw_arc(p,7,1,6,12,MINT,2)
	elif b.has_area() and f.casting.kind==Echo.Kind.LIFT:
		var d: int=f.body.facing
		for i in 7:
			var a:=f.body.position+Vector2(6*d*i,-i*i)
			draw_line(a,a+Vector2(5*d,-2*i),MINT,5)
			draw_line(a,a+Vector2(5*d,-2*i),Color.WHITE,2)
