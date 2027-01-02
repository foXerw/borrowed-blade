extends "res://ui/duel.gd"
const King=preload("res://actors/warden/orsen.gd")


func _life(right: bool,health: int,full: int) -> void:
	var w: King=arena.foe
	if not right or w.phase<3:
		super._life(right,health,full)
		return
	draw_rect(Rect2(188,3,128,25),INK)
	_center(tr("KC_PINS"),218,10,GOLD)
	for i in 3:
		var p:=Vector2([280,254,306][i],15)
		if w.released & (1<<i): Rune.star(self,p,5,MINT)
		else:
			draw_arc(p,7,0,TAU,16,MINT if w.exposed==i else GOLD if w.released or i==0 else RED,2)
			draw_rect(Rect2(p-Vector2(1,4),Vector2(3,9)),IVORY)


func _feedback() -> void:
	var w: King=arena.foe
	if w.gold() and w.danger().intersects(arena.fighter.hurt_box()):
		super._feedback()
		return
	var line:=tr("KC_CYCLE")
	if w.phase==2:
		line=tr("KC_BARE") if w.hurt_box().has_area() else tr("KC_ECHO")+"  "+tr(w.technique.label())+("  2/2" if w.repeat else "  1/2")
	if w.phase==3:
		line=tr("KC_HIT" if w.exposed>=0 else "KC_SIDES" if w.released else "KC_MIDDLE")
	var half:=ceili(font.width(line)*0.5)+5
	draw_rect(Rect2(160-half,32,half*2,16),INK)
	_center(line,160,35,MINT if w.exposed>=0 or (w.phase==2 and w.hurt_box().has_area()) else GOLD)
