extends Node2D
const King=preload("res://actors/warden/orsen.gd")
const Vista=preload("res://art/city_vista.gd")
@onready var w: King=get_parent()


func set_variant(_style: int) -> void:
	pass


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	var reach:=0.0
	if w.technique.kind==King.K.RUSH and w.phase==1:
		if w.state==King.Mode.LUNGE: reach=1
		elif w.state==King.Mode.REST: reach=1-smoothstep(0,13,w.frame)
	Vista.sovereign(self,0,0,w.facing,w.phase<3,w.flash>0 or w.gold(),reach)
	if w.phase==2 and w.hurt_box().has_area():
		draw_circle(Vector2(0,-21),6,Vista.NIGHT)
		draw_circle(Vector2(0,-21),4,Vista.WAVE)
		draw_line(Vector2(-6,-21),Vector2(6,-21),Vista.LIGHT,2)
	if w.phase==3:
		draw_rect(Rect2(-29,-11,58,6),Vista.NIGHT)
		draw_rect(Rect2(-28,-10,56,3),Vista.GOLD)
		if not (w.released & 1):
			var tint:=Vista.WAVE if w.exposed==0 else Vista.GOLD
			var p:=Vector2(0,-29 if w.exposed==0 else -16)
			draw_rect(Rect2(-5,p.y,10,-p.y-3),tint)
			draw_circle(p,11,Vista.NIGHT)
			draw_arc(p,9,0,TAU,16,tint,3)
			if w.exposed==0:
				draw_line(p-Vector2(5,0),p+Vector2(5,0),Vista.LIGHT,2)
				draw_line(p-Vector2(0,6),p+Vector2(0,6),Vista.LIGHT,2)
