extends "res://ui/cindertide_story.gd"
const City=preload("res://run/citadel.gd")
const HEAD:={"setup":"KC_TITLE","reward":"REWARD","pause":"MENU","items":"BUILD",
	"fight":"FD_FIGHT","retry":"LOSE","shift":"KC_PICK","confirm":"KC_PICK","archive":"KC_WON",
	"again":"KC_AGAIN","sides":"KC_RECALL","skip":"KC_SKIP"}
const PLACES:=["KC_TABLE","KC_MODELS","KC_STEPS","KC_BOSS","KC_PICK","KC_HOME","KC_ROAD","KC_DAWN"]


func _marks(bits: int,n: int,x: int,y: int) -> void:
	for i in n:
		var px:=x+14*i
		draw_rect(Rect2(px-5,y-5,11,11),EDGE)
		draw_rect(Rect2(px-4,y-4,9,9),INK)
		if bits & (1<<i): Rune.star(self,Vector2(px,y),4,TEAL)


func _panel() -> void:
	var s: Dictionary=game.s
	var panel: String=game.panel
	var focus: int=game.selection
	draw_rect(Rect2(0,0,320,180),Color("090c228c"))
	draw_rect(Rect2(12,10,296,161),EDGE)
	draw_rect(Rect2(13,11,294,159),INK)
	draw_rect(Rect2(21,12,278,1),GOLD)
	_center(tr(HEAD[panel]),160,16,GOLD)
	var info:=tr(PLACES[game.zone])
	var hint:=tr(game.goal())
	var note:=_key("accept")+" "+tr("CONFIRM")+"    "+_key("back")+" "+tr("BACK")
	match panel:
		"items":
			var ids: Array=game.city.items()
			_center(tr("O"+str(s.style))+"   "+tr("LEVEL")%s.tier,160,33,TEAL)
			for i in ids.size():
				_label(tr("R"+str(ids[i])),23,50+i*15,GOLD)
				_label(tr("D"+str(ids[i])),91,50+i*15)
			if not ids: _center("-",160,82)
			_buttons()
			_back()
			return
		"setup":
			info=tr("KC_SETUP")
			hint=tr("OD"+str(s.style))
		"reward":
			info=tr("RUN_HP")%s.hp+"    "+tr("BUILD")+"  %d / 6"%game.city.items().size()
			if focus==2: hint=tr("HEAL_DESC")
			else:
				var ids: Array=City.OFFERS[s.picks.size()][focus]
				hint=tr("D"+str(ids[0]))
				note=tr("D"+str(ids[1]))
		"fight":
			info=tr(game.goal())
			hint=tr("KC_TO_GATE" if game.step==City.Step.GATE else "KC_FOOT")
		"retry": hint=tr("LL_COVER" if game.selection==1 else "LL_FREE")
		"confirm":
			info=tr(City.END_KEYS[game.choice])
			hint=tr("KC_COST"+str(game.choice))
			note=tr("KC_NOTE"+str(game.choice))
		"shift":
			hint=tr("KC_WAIT" if game.action=="STONE" else "KA_"+game.action)
		"sides":
			info=tr("KC_NONEED" if game.gear()==7 else "KC_VISIT")
			hint=tr("KC_CANCEL")
		"again","archive":
			info=tr("KC_BOOK")+"       "
			hint=""
		"skip": hint=tr("KC_RISK")
		"pause": hint=tr("RUN_HP")%s.hp+"    "+tr("LEVEL")%s.tier
	_center(info,160,33,TEAL)
	_buttons()
	if panel in ["again","archive"]: _marks(s.seen,3,208,38)
	if panel=="sides":
		for i in 3:
			var done: bool=(game.gear() & (1<<i))!=0
			_label(tr("KC_READY" if done else "KC_MISSING"),219,53+17*i,TEAL if done else GOLD)
	_center(hint,160,134 if game.rows().size()>4 else 120,TEAL)
	_center(note,160,150)
	_back()


func _guide() -> void:
	var s: Dictionary=game.s
	var title: String=game.STAGES[game.zone]+"   "+tr(game.goal())
	draw_rect(Rect2(4,3,font.width(title)+14,17),INK)
	draw_rect(Rect2(4,3,2,17),GOLD)
	_label(title,11,6,GOLD)
	if game.zone in [1,4]: _marks(s.tried if game.zone==1 else game.gear(),3,225,11)
	elif game.zone==0: _marks(game.kitchen.loose if game.kitchen.step>=City.A.UNPLUG else (1<<game.kitchen.lit_tables())-1,3,225,11)
	elif game.zone==2: _marks((1<<s.messages)-1,4,212,11)
	elif s.ending>=0: _center("%d / %d"%[s.beat+1,City.EPISODES[s.ending].size()],238,6,GOLD)
	var hint:=_key("move")+" "+tr("MOVE")+"    "+_key("jump")+" "+tr("JUMP")
	if game.zone in [1,4]:
		var id: int=game.station()
		hint=tr("KC_TRY" if game.zone==1 else "KC_WALK")
		if id in [0,1,2] and game.near():
			hint=tr("KC_COST"+str(id))
			if id==2 and game.gear()!=7:
				for i in 3:
					if not (game.gear() & (1<<i)):
						hint=tr(game.PAIR_NAMES[i])+"   "+tr("KC_MISSING")
						break
	if game.near():
		var label:=_key("accept")+"  "+tr(game.goal())
		var half:=ceili(font.width(label)*0.5)+6
		var x:=clampi(roundi(game.hero.position.x)-game.scroll,half+3,317-half)
		var y:=maxi(24,roundi(game.hero.position.y)-56)
		draw_rect(Rect2(x-half,y,half*2,17),INK)
		draw_rect(Rect2(x-half,y+16,half*2,1),TEAL)
		_center(label,x,y+3,TEAL)
	elif game.zone not in [1,4]:
		_center("<<<" if game.hero.position.x>game.target() else ">>>",298,164,GOLD)
	if game.tip_ticks>0: hint=tr(game.tip)
	_center(hint,160,164)
	if game.save_flash>0:
		draw_rect(Rect2(4,22,60,15),INK)
		_center(tr("LL_CHECK"),34,24,TEAL)


func _draw() -> void:
	if not game.is_node_ready(): return
	if game.panel: _panel()
	else:
		draw_rect(Rect2(0,158,320,22),INK)
		draw_rect(Rect2(0,158,320,1),EDGE)
		if game.talk: _dialogue(96 if game.zone==2 and game.hero.position.y<=104 else 0)
		elif game.movie:
			var msg:=tr(game.goal())
			if game.movie=="MODEL": msg=tr("KC_COST"+str(game.test_id))
			elif game.movie=="SPOONS": msg="   %d / 12"%clampi(1+floori((game.tick-38)/9.0),0,12)
			elif game.movie=="DROP": msg=tr("KC_WORK")
			_center(msg,160,164,GOLD)
		else: _guide()
		draw_rect(MENU,INK)
		_center(tr("MENU"),298,5,IVORY)
	if game.journal.problem!=OK:
		draw_rect(Rect2(0,157,320,23),INK)
		_center(tr("LL_ERROR"),160,163,GOLD)
