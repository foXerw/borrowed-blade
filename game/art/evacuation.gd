extends Node2D
## These are the three ferries, not field charge. The last light stays on
## even after victory. Sattin can only free it once Li holds the brake.
@onready var arena:=get_parent()
var lit:=3


func _physics_process(_dt: float) -> void:
	var n:=3
	if arena.foe.health<=arena.rules.foe_hp*0.75: n=2
	if arena.foe.phase==2: n=1
	if n!=lit or not arena.foe.health:
		lit=n
		queue_redraw()


func _draw() -> void:
	for i in 3:
		var x:=139+i*21
		draw_line(Vector2(x,24),Vector2(x,44),Color("1a162d"),2)
		draw_rect(Rect2(x-6,36,13,15),Color("1c1832"))
		var on:=3-i<=lit
		draw_rect(Rect2(x-4,38,9,11),Color("ff8444") if on else Color("583449"))
		if on:
			draw_rect(Rect2(x-2,39,5,9),Color("fff2a2"))
			draw_circle(Vector2(x,43),11,Color("ffbb4933"))
	if arena.foe.health==0:
		var p: Vector2=arena.foe.position
		var t:=smoothstep(0,38,arena.foe.frame)
		p+=Vector2(-22*t,-20+17*t-16*sin(t*PI))
		draw_line(p,p+Vector2(16,-6),Color("ffefb8"),3)
		draw_line(p+Vector2(2,-6),p+Vector2(5,3),Color("ea9047"),3)
