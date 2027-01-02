extends "res://ui/cindertide_story.gd"
const T=preload("res://run/river.gd").Test
const HEAD:={"fight":"CT_BATTLE","pause":"MENU","log":"RV_LOG","gate":"RV_GATE",
	"retry":"LOSE","fork":"RV_FORK","end":"RV_CLEAR","rope":"RV_SIDE"}


func _panel() -> void:
	var s: Dictionary=game.s
	var panel: String=game.panel
	draw_rect(Rect2(0,0,320,180),Color("090c2277"))
	draw_rect(Rect2(13,10,294,159),EDGE)
	draw_rect(Rect2(14,11,292,157),INK)
	_center(tr(HEAD[panel]),160,16,GOLD)
	var info: String=game.CODES[game.zone]+"   "+tr("RV_Z"+str(game.zone))
	var hint:=tr(game.goal())
	match panel:
		"log":
			_center(tr("RV_LIST")+"   %d / 3"%s.homes,160,34)
			for j in 3:
				_label(tr("RV_LANE"+str(j)),60,51+17*j,TEAL if j<s.homes else IVORY)
				_label(tr("RV_SAFE" if j<s.homes else "RV_WAIT"),210,51+17*j,GOLD)
			_center(tr("RV_DRYKEY" if s.knots==T.DONE else "RV_MISSING"),160,96,TEAL)
			_buttons()
			_back()
			return
		"retry": hint=tr("LL_COVER" if game.selection==1 else "LL_FREE")
		"fight": hint=tr(["RV_TIP","RV_NET","RV_WELL"][[0,3,5].find(game.zone)])
		"rope":
			info=tr(game.goal())
			hint=tr("RV_BUNDLES")+"   %d / 12"%(maxi(0,s.knots-2)*4)
		"gate": hint=tr("RV_HILT")
		"end":
			info=tr("RV_NEXT")
			hint=tr("RV_DRYKEY" if s.knots==T.DONE else "RV_MISSING")
	_center(info,160,33,TEAL)
	_buttons()
	_center(hint,160,135 if game.rows().size()>4 else 127,TEAL)
	_center(_key("accept")+" "+tr("CONFIRM")+"    "+_key("back")+" "+tr("BACK"),160,148)
	_back()


func _guide() -> void:
	var goal:=tr(game.goal())
	var title: String=game.CODES[game.zone]+"  "+goal
	draw_rect(Rect2(4,3,font.width(title)+14,17),INK)
	draw_rect(Rect2(4,3,2,17),GOLD)
	_label(title,11,6,GOLD)
	var msg:=tr("LL_CHECK") if game.save_flash>0 else tr("RUN_HP")%game.s.hp
	var y:=25 if font.width(title)+font.width(msg)>235 else 6
	draw_rect(Rect2(262-font.width(msg),y-2,font.width(msg)+10,16),INK)
	_label(msg,267-font.width(msg),y,TEAL)
	var help:=_key("move")+" "+tr("MOVE")+"    "+_key("jump")+" "+tr("JUMP")
	if game.zone==1 and game.s.stop<=3: help=_key("move")+"   "+tr("RV_LEFT")
	if game.zone==2: help=tr("RV_BUNDLES")+"   %d / 12"%(maxi(0,game.s.knots-2)*4)
	if game.zone==4: help=tr("RV_LIST")+"   %d / 3"%game.s.homes
	if game.near():
		var label:=_key("accept")+"  "+goal
		var half:=ceili(font.width(label)*0.5)+6
		var x:=clampi(roundi(game.hero.position.x)-game.scroll,half+3,317-half)
		y=maxi(24,roundi(game.hero.position.y)-56)
		draw_rect(Rect2(x-half,y,half*2,17),INK)
		draw_rect(Rect2(x-half,y+16,half*2,1),TEAL)
		_center(label,x,y+3,TEAL)
	else:
		if game.zone==1 and game.s.stop<=3 and game.hero.position.x>=game.cart.x+19:
			_center("<<<",298,164,GOLD)
		else: _center("<<<" if game.hero.position.x>game.target() else ">>>",298,164,GOLD)
	if game.tip_ticks>0: help=tr(game.tip)
	_center(help,150,164)


func _draw() -> void:
	if not game.is_node_ready(): return
	if game.panel: _panel()
	else:
		draw_rect(Rect2(0,158,320,22),INK)
		draw_rect(Rect2(0,158,320,1),EDGE)
		if game.talk: _dialogue()
		elif game.movie:
			_center(tr("RV_"+game.movie.to_upper()),160,164,GOLD)
		else: _guide()
		draw_rect(MENU,INK)
		_center(tr("MENU"),298,5,IVORY)
	if game.journal.problem!=OK:
		draw_rect(Rect2(0,157,320,23),INK)
		_center(tr("LL_ERROR"),160,163,GOLD)
