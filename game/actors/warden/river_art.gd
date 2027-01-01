extends "res://actors/warden/warden_art.gd"
const Rival=preload("res://actors/warden/river_foe.gd")
@onready var reed: Rival=get_parent()


func _stick(a: Vector2,b: Vector2,tint: Color,n: int) -> void:
	draw_line(a,b,Color("110e24"),n+2)
	draw_line(a,b,tint,n)


func _draw() -> void:
	if not reed.role:
		super._draw()
		return
	var w:=reed
	var boss:=w.is_boss()
	var moving:=w.state==Warden.Mode.CHASE
	var hit:=w.state==Warden.Mode.LUNGE
	var tell:=w.state==Warden.Mode.TELL
	var split:=w.work==Rival.Work.FREE
	var bend:=3 if hit or w.work==Rival.Work.TIRED else 0
	var step:=roundi(3*sin(w.frame*0.35)) if moving else 0
	var c:=Color("ffe384") if w.gold() else Color("ff724f") if tell or hit else Color("a3f8e6")
	var coat: String="fff9c6" if w.flash else ("a23b45" if boss else "256574")
	draw_set_transform(Vector2.ZERO,0,Vector2(w.facing,1))
	for side in [-1,1]:
		_stick(Vector2(side*4,-12),Vector2(side*(6+step),-2),Color("413251"),5)
		box(side*(6+step)-3,-3,8,3,"130e25")
		box(side*(6+step)-2,-3,6,1,"d87c50")
	draw_set_transform(Vector2(0,bend),0,Vector2(w.facing,1))
	for j in 14:
		var k:=6+floori(j*0.35)
		box(-k-2,j-22,k*2+4,3,"161025")
		box(-k,j-22,2*k,1,"ffad54" if j in [8,12] else coat)
		box(-k+1,j-22,4,1,"502447")
	if boss:
		box(-8,-34,15,14,"1a1630")
		box(-12,-36,9,9,"928499")
		box(-11,-35,7,5,"faf0ce")
		box(-7,-33,12,9,"ce7655")
		box(-4,-31,10,6,"ffbf7a")
		box(-8,-35,14,5,"ede4cb")
		box(-8,-32,7,7,"8c8199")
		box(-8,-33,14,1,"f3bc51")
		box(3,-29,3,2,"1c1022")
		box(4,-26,3,1,"8a464a")
		box(-5,-24,11,3,"134556")
		for i in 4: box(-9-i,-25+3*i,4,4,"d6bab4")
	elif w.role==Rival.Style.POLE:
		for i in range(-13,11,3):
			_stick(Vector2(-3,-23),Vector2(i-4,-9+abs(i)%4),Color("ad6139" if i%2 else "da9655"),3)
		box(-5,-31,14,11,"140f29")
		box(2,-26,7,2,"fff2b3")
		for j in 6: box(-2*j-3,-36+j,6+4*j,2,"efbb65" if j<5 else "543032")
		box(-15,-30,29,1,"ffe49c")
	else:
		for j in 10:
			box(-j,-39+j,2*j+2,2,"d78649")
			box(-j,-22-j,j*2+2,2,"ffce76")
		for j in [-4,3]: box(j,-31,4,3,"161227")
		box(-1,-36,2,14,"793b48")
		for j in 3: box(-13+j*3,-26,1,19,"92ccc7")
	var hand:=Vector2(8+(6 if hit else 0),-15)
	_stick(Vector2(1,-18),hand,Color("f8aa64"),4)
	if boss and not w.shuttle:
		for side in [-1,1]:
			var a:=hand+Vector2(-2,-side*6)
			var spread:=1 if hit else (13 if tell else 7)
			var length:=58 if tell or hit else 26
			if w.state==Warden.Mode.WATCH and w.frame>0:
				length=59
				spread=roundi(15-13*smoothstep(1,36,w.frame))
			if w.work==Rival.Work.PREVIEW:
				spread=roundi(13*(1.0-smoothstep(28,59,w.frame)))
			var b:=hand+Vector2(length,side*spread)
			if w.work in [Rival.Work.AXLE,Rival.Work.PREVIEW]: b=Vector2(28*side,-spread)
			if split: b=Vector2(side*41,12)
			draw_arc(a,5,0,TAU,12,Color("ffa345"),2)
			var pivot:=hand+Vector2(9,0)
			_stick(a+Vector2(5,0),pivot,Color("d97437"),2)
			_stick(pivot,b,c,4)
			draw_line(pivot-Vector2(0,2),b,Color("fffddb"),1)
		draw_circle(hand+Vector2(9,0),4,Color("a54744"))
		draw_circle(hand+Vector2(9,0),2,Color("ffdd75"))
	elif w.shuttle:
		var p:=Vector2(88 if hit else 21,0 if hit else -11)
		_stick(hand,p,c,2)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-10,0),p+Vector2(0,-5),p+Vector2(10,0),p+Vector2(0,5)]),Color("ffb449"))
		draw_line(p-Vector2(6,0),p+Vector2(6,0),Color("7d2a40"),2)
	else:
		var p:=Vector2(52,0) if hit else Vector2(32,-32 if tell else -6)
		_stick(hand-(p-hand)*0.78,p,Color("d79f5a"),3)
		for side in [-1,1]: _stick(p,p+Vector2(7,side*4),c,2)
	draw_set_transform(Vector2.ZERO)
