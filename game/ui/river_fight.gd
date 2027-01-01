extends "res://ui/duel.gd"
const Rival=preload("res://actors/warden/river_foe.gd")


func _life(right: bool,health: int,full: int) -> void:
	var w: Rival=arena.foe
	super._life(right,0 if right and w.work==Rival.Work.TIRED else health,full)


func _feedback() -> void:
	var w: Rival=arena.foe
	if w.role==0:
		super._feedback()
		return
	if w.gold() or (arena.message_ticks>0 and not w.protected_work()):
		super._feedback()
		return
	var key: String
	match w.work:
		Rival.Work.BASKET: key="RV_LOOP" if w.orbit else "RV_BASKET"
		Rival.Work.PREVIEW: key="RV_TURN"
		Rival.Work.TIRED: key="RV_CUT"
		Rival.Work.AXLE:
			if w.loose==3: key="RV_CUT"
			elif w.missed>=2: key="RV_FEET"
			elif w.loose!=w.cut: key="RV_ONE"
			else: key="RV_LURE"
		_:
			if w.state!=Warden.Mode.WATCH and w.state!=Warden.Mode.TELL: return
			key="RV_NET" if w.shuttle else ("RV_HILT" if w.is_boss() else "RV_TIP")
	var line:=tr(key)
	var half:=ceili(font.width(line)*0.5)+5
	draw_rect(Rect2(160-half,57,2*half,17),INK)
	_center(line,160,60,GOLD)
