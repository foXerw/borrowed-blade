extends "res://ui/cindertide_story.gd"
const F=preload("res://run/foundry.gd").Step
const HEAD:={"fight":"FD_FIGHT","pause":"MENU","log":"FD_RECORD","retry":"LOSE",
	"weight":"FD_Z3","letter":"FD_BENCH","end":"FD_CLEAR",
	"reward":"REWARD","items":"BUILD","setup":"FD_TITLE"}


func _panel() -> void:
	var s: Dictionary=game.s
	var panel: String=game.panel
	draw_rect(Rect2(0,0,320,180),Color("090c2277"))
	draw_rect(Rect2(13,10,294,159),EDGE)
	draw_rect(Rect2(14,11,292,157),INK)
	_center(tr(HEAD[panel]),160,16,GOLD)
	var info: String=game.CODES[game.zone]+"   "+tr("FD_Z"+str(game.zone))
	var hint:=tr(game.goal())
	match panel:
		"setup":
			info=tr("FD_START")
			hint=tr("OD"+str(s.style))
		"reward":
			var index: int=game.selection
			var pair: Array=game.forge.PAIRS[s.picks.size()]
			info=tr("RUN_HP")%s.hp+"     "+tr("BUILD")+"   %d / 6"%game.forge.items().size()
			hint=tr("HEAL_DESC" if index==2 else "D"+str(pair[index]))
		"items":
			var ids: Array=game.forge.items()
			_center(tr("O"+str(s.style))+"     "+tr("LEVEL")%s.tier,160,33,TEAL)
			for i in ids.size():
				_label(tr("R"+str(ids[i])),23,50+i*15,GOLD)
				_label(tr("D"+str(ids[i])),91,50+i*15)
			if not ids: _center("-",160,82)
			_buttons()
			_back()
			return
		"log":
			var collected: Array=[game.forge.has_orders(),game.step>=F.BENCH,game.forge.has_nail()]
			for i in 3:
				var y:=36+18*i
				_label(tr(["FD_COPIES","FD_NOTE","FD_SAMPLE"][i]),44,y)
				_label(tr("FD_YES" if collected[i] else "FD_MISS"),218,y,TEAL if collected[i] else DIM)
			var skill=game.guard.echo_for(s.slot) if s.slot>=0 else null
			_center(tr("RUN_HP")%s.hp+"   /   "+tr(skill.label() if skill else &"SLOT"),160,93,GOLD)
			_buttons()
			_back()
			return
		"retry": hint=tr("LL_COVER" if game.selection==1 else "LL_FREE")
		"weight":
			info=tr("FD_LEFT" if game.station==0 else "FD_RIGHT")
			hint=tr("FD_FIRST")
		"fight":
			info=tr(game.goal())
			hint=tr("FD_PUSH_HINT" if game.step==F.DOOR else "FD_LOCK" if game.step in [F.SMITH,F.DEEP] else "FD_TWICE")
		"letter": hint=tr("FD_POCKET")
		"end":
			info=tr("FD_NEXT")
			hint=tr("FD_HAS")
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
	if game.step==F.HAND: help=tr("FD_NO_SWORD")
	elif game.step==F.WEIGHTS: help=tr("FD_PAIR")+"   %d / 2"%game.s.weights.count(3)
	elif game.step==F.PUSH: help=tr("FD_RIGHT_PUSH")
	elif game.step==F.PAWL and game.press: help=tr("FD_WALK_OFF")
	if game.near():
		var label:=_key("accept")+"  "+goal
		var half:=ceili(font.width(label)*0.5)+6
		var x:=clampi(roundi(game.hero.position.x)-game.scroll,half+3,317-half)
		y=42 if game.step==F.HAND else maxi(24,roundi(game.hero.position.y)-56)
		draw_rect(Rect2(x-half,y,half*2,17),INK)
		draw_rect(Rect2(x-half,y+16,half*2,1),TEAL)
		_center(label,x,y+3,TEAL)
	elif game.step==F.PUSH and game.hero.position.x<game.block: _center(">>>",298,164,GOLD)
	elif not game.press: _center("<<<" if game.hero.position.x>game.target() else ">>>",298,164,GOLD)
	if game.tip_ticks>0: help=tr(game.tip)
	_center(help,150,164)


func _caption() -> void:
	var line:=tr("FD_"+game.movie.to_upper())
	if game.movie in ["model","stuck"]:
		line+="    %d / 3"%game.lesson.leaves[game.station]
		if game.station==1: line+="    %d / 17"%game.lesson.strokes[1]
	elif game.movie=="bowls": line+="    %d / 3"%game.taps
	_center(line,160,164,GOLD)


func _draw() -> void:
	if not game.is_node_ready(): return
	if game.panel: _panel()
	else:
		draw_rect(Rect2(0,158,320,22),INK)
		draw_rect(Rect2(0,158,320,1),EDGE)
		if game.talk: _dialogue()
		elif game.movie:
			_caption()
		else: _guide()
		draw_rect(MENU,INK)
		_center(tr("MENU"),298,5,IVORY)
	if game.journal.problem!=OK:
		draw_rect(Rect2(0,157,320,23),INK)
		_center(tr("LL_ERROR"),160,163,GOLD)
