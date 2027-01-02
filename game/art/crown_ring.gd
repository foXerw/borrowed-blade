extends "res://art/foundry_ring.gd"
const King=preload("res://actors/warden/orsen.gd")
const Vista=preload("res://art/city_vista.gd")
@onready var king: King=$"../Warden"


func _draw() -> void:
	if not game.is_node_ready(): return
	var t: int=game.spar_ticks
	Vista.sky(self,0,t)
	Works.deck(self,0,139,320)
	for i in 3:
		var x: int=King.POSTS[i]
		var gone: bool=king.released & (1<<i)!=0
		for j in 4:
			var a: int=x-17+j*11
			draw_line(Vector2(a,0),Vector2(a,35+j*6 if gone else 111),Works.NIGHT,3)
			draw_line(Vector2(a,0),Vector2(a,35+j*6 if gone else 111),Works.BRONZE)
		if king.phase<3:
			var lit: bool=king.state in [M.TELL,M.LUNGE] and (floori(king.turn/2.0)%3==i if king.phase==1 else i==0)
			var p:=Vector2(x,80+roundi(3*sin(t*0.06+i)))
			Works.palm(self,p,MINT if lit else Works.BRONZE,true)
			if lit: Rune.seal(self,p,king.technique,Works.NIGHT)
		else:
			var open:=king.exposed==i
			var eligible: bool=not gone and (i==0 or king.released!=0)
			Works.block(self,x,139,open)
			if not gone:
				var col:=MINT if open else GOLD if eligible else Works.STEEL
				draw_rect(Rect2(x-6,108 if open else 119,12,19),col)
				draw_arc(Vector2(x,108 if open else 120),10,0,TAU,16,col,3)
				if eligible: Rune.star(self,Vector2(x,89),5,col)
			if open: draw_rect(king.fastener(),MINT,false,2)
	Works.cog(self,Vector2(160,59),21,t*0.018,king.health>0)
	for i in 5: draw_rect(Rect2(143+8*i,47-3*(i%2),4,15),GOLD)
	draw_rect(Rect2(141,60,40,4),RED)
	if king.shoe: draw_rect(Rect2(king.shoe-15,136,30,3),MINT)
	if king.state in [M.TELL,M.LUNGE]:
		var area:=king.danger()
		var col:=GOLD if king.gold() else RED
		draw_rect(area,Color(col,0.42 if king.state==M.LUNGE else 0.16))
		draw_rect(area,col,false,1)
		for x in range(int(area.position.x),int(area.end.x),7): draw_rect(Rect2(x,136,4,3),col)
		var p:=Vector2(area.get_center().x,96)
		if king.technique.kind==K.HAMMER: Works.mallet(self,p,1,king.gold())
		else: Rune.seal(self,p,king.technique,col)
	_cast(game.fighter)
