extends Node2D
const Local=preload("res://actors/warden/foundry_foe.gd")
const Works=preload("res://art/foundry_works.gd")
const M=Local.Mode
const Rune=preload("res://art/resonance.gd")
const INK:=Works.NIGHT
const GOLD:=Works.EDGE
const FIRE:=Works.RED
const MINT:=Works.JADE
const PALE:=Works.LIT
const DARK:=Color("472238")
const BLUE:=Color("237189")
@onready var w: Local=get_parent()


func set_variant(_id: int) -> void:
	pass


func _process(_dt: float) -> void:
	queue_redraw()


func box(x: int,y: int,a: int,b: int,ink: Color) -> void:
	draw_rect(Rect2(x,y,a,b),ink)


func joint(a: Vector2,b: Vector2,ink: Color,n:=5) -> void:
	draw_line(a.round(),b.round(),INK,n+3)
	draw_line(a.round(),b.round(),ink,n)
	draw_circle(b.round(),n*0.61,INK)
	draw_circle(b.round(),n*0.38,GOLD)


func _mask(y: int,tone: Color) -> void:
	box(-7,y-8,15,13,INK)
	box(-6,y-7,13,10,tone)
	box(-3,y-4,11,4,INK)
	box(1,y-3,6,2,MINT)
	box(-4,y+1,9,2,DARK)
	box(-7,y-6,2,6,GOLD)


func _mimic(metal: Color,stride: int,snap: int) -> void:
	for d in [-1,1]:
		joint(Vector2(0,-13),Vector2(d*6,-9),DARK)
		joint(Vector2(d*6,-9),Vector2(d*(7+stride),-2),metal,3)
		box(d*(7+stride)-2,-3,8,3,INK)
	box(-10,-25,20,14,INK)
	box(-8,-23,16,10,metal)
	box(-5,-22,11,7,DARK)
	for j in 3: box(-4+j*4,-21,2,5,GOLD if j<2 else MINT)
	_mask(-30,metal)
	for j in [-1,1]:
		box(j*9-1,-39,3,14,INK)
		box(j*9,-38,1,9,GOLD)
		box(j*9-2,-40,5,5,FIRE)
	box(-8,-38,17,3,INK)
	box(-6,-38,13,2,GOLD)
	joint(Vector2(-9,-20),Vector2(-12,-11),metal)
	var p:=Vector2(14+snap,-20)
	joint(Vector2(7,-21),p,metal)
	joint(p,p+Vector2(5,-6),GOLD,3)
	for d in [-1,1]: box(int(p.x)+4,-25+d*4,7,2,MINT)
	if w.state in [M.TELL,M.LUNGE]: Rune.seal(self,Vector2(0,-53),w.technique,Rune.color_for(w.technique))


func _smith(metal: Color,stride: int) -> void:
	for d in [-1,1]:
		var x: int=d*(7+stride)
		box(x-3,-12,8,12,INK)
		box(x-2,-7,6,4,metal)
		box(x-2,-4,9,2,DARK)
	for i in 17:
		var k:=10+floori(i*0.26)
		box(-k-2,i-26,4+2*k,3,INK)
		box(-k,i-26,2*k,1,Color("943737") if i<15 else GOLD)
		box(-7,i-26,14,1,DARK)
		box(-7,i-26,2,1,metal)
	box(-5,-18,10,2,GOLD)
	_mask(-31,metal)
	box(-11,-39,21,4,INK)
	box(-8,-41,12,4,metal)
	box(-4,-42,8,2,GOLD)
	var head:=Vector2(21,-15)
	if w.state==M.TELL:
		head=Vector2(15,-43-8*smoothstep(0,12,w.frame))
	elif w.state==M.LUNGE: head=Vector2((w.locked_at-w.position.x)*w.facing,-12)
	elif w.state==M.REST: head.y-=roundi(7*(1-smoothstep(0,26,w.frame)))
	joint(Vector2(-9,-23),Vector2(5,-16),metal,8)
	joint(Vector2(6,-24),head,GOLD,4)
	Works.mallet(self,head,1,w.state in [M.LUNGE,M.TELL])


func _sang(metal: Color) -> void:
	var spirit:=w.unbound()
	var coat:=Color("2b8183") if spirit else DARK
	if w.state==M.DEAD:
		for i in 22:
			var k:=Vector2((i*31)%55-26,-w.frame*0.58-(i*7)%33)
			if w.frame+i<63: Rune.star(self,k,1+i%3,MINT)
		return
	for i in 28:
		var r:=8+floori(i*0.22)
		box(-r-2,i-31,2*r+4,3,INK)
		box(-r,i-31,2*r,1,coat if i%9 else metal)
		box(-r+1,i-31,3,1,BLUE)
	box(-10,-44,18,18,INK)
	box(-8,-42,15,14,Color("9d4b40") if not spirit else Color("b88a66"))
	box(-4,-37,12,7,PALE)
	box(2,-35,5,2,INK)
	box(-9,-44,17,6,Color("4c3e63"))
	box(-13,-46,11,10,INK)
	box(-12,-45,9,6,Color("735066"))
	box(-14,-42,20,2,GOLD)
	box(-15,-43,3,4,FIRE)
	if not spirit:
		box(-11,-30,23,18,INK)
		box(-10,-29,21,15,metal)
		box(-8,-26,17,10,DARK)
		box(-6,-24,12,6,Works.BRONZE)
		box(-3,-22,7,2,PALE)
	else:
		for d in [-1,1]:
			var i:=0 if d*w.facing<0 else 1
			if not w.released & (1<<i): draw_arc(Vector2(0,-21),13,-1.5+(PI if d<0 else 0.0),1.5+(PI if d<0 else 0.0),10,FIRE,4)
	# At the threshold the scene animates this arm down onto the beam.
	if spirit and w.released==3: return
	var p:=Vector2(22,-16)
	if w.state==M.TELL: p=Vector2(13,-39 if w.technique.kind==w.K.HAMMER else -17)
	elif w.state==M.LUNGE or (w.state==M.REST and w.exposed>=0):
		p=Vector2(absf(w.locked_at-w.position.x) if spirit or w.technique.kind==w.K.HAMMER else 63,-11)
	joint(Vector2(6,-23),p,BLUE if spirit else metal,7)
	Works.palm(self,p,MINT if spirit else metal,true,true)


func _draw() -> void:
	var step:=roundi(sin(w.frame*0.31)*3) if w.walking() else 0
	var metal:=PALE if w.flash or w.gold() else Works.BRONZE
	draw_set_transform(Vector2.ZERO,0,Vector2(w.facing,1))
	if w.role==Local.Role.COPY: _mimic(metal,step,19 if w.state==M.LUNGE else 0)
	elif w.role==Local.Role.SMITH: _smith(metal,step)
	else: _sang(metal)
	draw_set_transform(Vector2.ZERO)
