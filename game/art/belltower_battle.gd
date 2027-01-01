extends Node2D
## Shift tags fall away with Hedor's crown. Keep the combat silhouettes clear.
var elapsed:=0
@onready var arena:=get_parent()


func _physics_process(_dt: float) -> void:
	if arena.foe.phase==2 and not arena.paused and elapsed<94:
		elapsed+=1
		queue_redraw()


func _draw() -> void:
	for i in 12:
		var x:=22+i*25
		var fall:=maxi(0,elapsed-i*3)
		var y:=mini(136,41+(i*13)%20+int(fall*fall*0.06))
		var length:=maxi(0,y-2-int(fall*4.0))
		draw_rect(Rect2(x,0,2,length),Color("331624"))
		if fall>0 and y<136: x+=roundi(sin(fall*0.11+i)*7)
		if y==136:
			draw_rect(Rect2(x-4,y,10,2),Color("cc8657"))
		else:
			draw_rect(Rect2(x-4,y-2,10,14),Color("361631"))
			draw_rect(Rect2(x-3,y-1,8,12),Color("dc9152"))
			draw_rect(Rect2(x,y+1,2,8),Color("742943"))
			draw_rect(Rect2(x-2,y+4,6,1),Color("742943"))
