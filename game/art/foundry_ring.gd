extends Node2D
const Works=preload("res://art/foundry_works.gd")
const Local=preload("res://actors/warden/foundry_foe.gd")
const Fighter=preload("res://combat/swordsman.gd")
const Rune=preload("res://art/resonance.gd")
const M=Local.Mode
const K=Local.K
const GOLD:=Works.EDGE
const RED:=Works.RED
const MINT:=Works.JADE
@onready var w: Local=$"../Warden"
@onready var game=get_parent()


func _process(_dt: float) -> void:
	queue_redraw()


func _threshold(t: int) -> void:
	Works.threshold(self,160,t)
	Works.deck(self,58,139,204)
	for i in 2:
		var x: int=w.BLOCKS[i]
		var d:=1 if i else -1
		for j in 20:
			var y:=139+floori(j*0.68)
			var k:=160+(102+j*3)*d
			draw_rect(Rect2(k-2,y,4,25),Works.NIGHT)
			draw_rect(Rect2(k-2,y,4,2),GOLD)
		Works.block(self,x,139,w.exposed==i)
		if w.unbound() and not (w.released & (1<<i)):
			var visible_clasp:=w.exposed==i
			var p:=Vector2(x,112 if visible_clasp else 126)
			if visible_clasp:
				draw_line(Vector2(160,120),p,MINT,2)
				draw_circle(p,11,Works.NIGHT)
				Rune.star(self,p,6,Works.LIT)
			draw_arc(p,8,0,TAU,16,MINT if visible_clasp else RED,3)
			if w.misses>=2: Rune.star(self,Vector2(x,94),4,GOLD)
	if w.misses>=2: Works.palm(self,Vector2(w.previous,117),Color("a8626b"),true,true)


func _mark() -> void:
	if w.state not in [M.TELL,M.LUNGE]: return
	var box:=w.danger()
	var ink:=Works.LIT if w.gold() else RED
	var strike:=w.state==M.LUNGE
	draw_rect(box,Color(ink,0.43 if strike else 0.19))
	draw_rect(box,ink,false,1)
	for x in range(roundi(box.position.x),roundi(box.end.x),6):
		draw_rect(Rect2(x,134,3,4),ink)
	if w.technique.kind==K.HAMMER:
		var p:=Vector2(w.locked_at,96)
		draw_line(p-Vector2(0,7),p+Vector2(0,43),ink,1)
		for i in 4:
			var px:=w.locked_at+(i-1.5)*9
			draw_rect(Rect2(px-2,90,5,4),ink)
		if strike:
			for i in range(-5,6):
				draw_rect(Rect2(w.locked_at+i*6,134-abs(i)*w.frame,3,3),GOLD)
	elif w.is_boss(): Works.palm(self,Vector2(w.locked_at,124),ink,true,true)


func _cast(f: Fighter) -> void:
	if f.mode!=Fighter.Mode.CAST: return
	var m:=f.casting
	var b:=f.hit_box()
	match m.kind:
		K.HAMMER:
			var y:=lerpf(67,126,smoothstep(3,9,f.frame))
			if f.frame>=15: return
			var p:=Vector2(m.target.x,y)
			draw_rect(Rect2(p.x-22,136,44,3),MINT)
			draw_line(p,p-Vector2(0,28),GOLD,5)
			Works.mallet(self,p,1,true)
			if b.has_area(): draw_rect(b,Color("f8d47060"))
		K.SNIP:
			if b.has_area():
				draw_line(f.body.position-Vector2(0,15),b.get_center(),MINT,2)
				draw_arc(b.get_center(),9,-2,3,12,Color.WHITE,3)
		K.LIFT:
			if b.has_area(): draw_line(f.body.position,b.position+Vector2(b.size.x if f.body.facing>0 else 0,0),MINT,6)


func _draw() -> void:
	if not game.is_node_ready(): return
	var t: int=game.spar_ticks
	if not game.encounter.spec.has("scenery"):
		Works.room(self,0,t,game.encounter.spec.stage>=2)
		if w.is_boss(): _threshold(t)
		else: Works.deck(self,0,139,320)
	_mark()
	_cast(game.fighter)
