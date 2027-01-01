extends "res://ui/duel.gd"
const Local=preload("res://actors/warden/foundry_foe.gd")


func _life(right: bool,health: int,full: int) -> void:
	var w: Local=arena.foe
	if not right or not w.unbound():
		super._life(right,health,full)
		return
	draw_rect(Rect2(188,3,128,25),INK)
	_center(tr("FD_BANDS"),229,10,GOLD)
	for i in 2:
		var p:=Vector2(275+i*24,15)
		if w.released & (1<<i):
			Rune.star(self,p,4,MINT)
		else:
			draw_arc(p,7,0,TAU,16,GOLD if w.exposed==i else RED,3)
			draw_rect(Rect2(p-Vector2(1,5),Vector2(3,10)),IVORY)


func _feedback() -> void:
	var w: Local=arena.foe
	if w.gold() and w.danger().intersects(arena.fighter.hurt_box()) and arena.fighter.can_evade_within(w.technique.tell_ticks-w.frame):
		super._feedback()
		return
	if arena.message_ticks>0 and w.state!=Warden.Mode.CROWN and not w.unbound():
		super._feedback()
		return
	var key: String
	if w.unbound():
		if w.exposed>=0: key="FD_SLASH"
		elif w.misses>=2: key="FD_MARK"
		elif w.released: key="FD_OTHER"
		else: key="FD_LURE"
	elif w.role==Local.Role.COPY:
		key="FD_TWICE"
		if w.state in [Warden.Mode.TELL,Warden.Mode.LUNGE] or w.pair.remaining>0:
			var line:=tr(w.technique.label())+"  "+str(maxi(1,w.pair.remaining))+" / 2"
			draw_rect(Rect2(94,32,132,22),INK)
			Rune.seal(self,Vector2(107,43),w.technique,Rune.color_for(w.technique))
			_center(line,170,38,MINT)
	elif w.is_boss(): key="FD_PUSH_HINT"
	else: key="FD_LOCK"
	if w.state==Warden.Mode.REST and not w.unbound() and not w.pair.remaining: return
	var msg:=tr(key)
	var half:=ceili(font.width(msg)*0.5)+6
	draw_rect(Rect2(160-half,57,half*2,17),INK)
	_center(msg,160,60,GOLD)
