extends "res://ui/lastlight.gd"

const MOVES:=["RUSH","QUAKE","PILLAR","SKIM","CRASH"]
const PINS:=[Vector2i(46,88),Vector2i(108,47),Vector2i(160,94)]
const LABELS:={"dock":"DOCK","pause":"MENU","items":"BUILD","log":"CT_LOG","gate":"CT_GRAVE",
	"fight":"ROUTE","reward":"REWARD","retry":"LOSE","anchor":"CT_FIX","cable":"CT_GRAVE","end":"CT_CLEAR"}
const SEA:=Color("103047")
const BLUE:=Color("285069")
const ORANGE:=Color("ec6942")
const DIM:=Color("9b99ae")
var overflows:=[]


func _center(text: String,x: int,y: int,color:=IVORY) -> void:
	var half:=ceili(font.width(text)*0.5)
	if x-half<0 or x+half>320:
		if text not in overflows: overflows.append(text)
	super._center(text,x,y,color)


func _rect(i: int) -> Rect2:
	match game.panel:
		"chart": return Rect2(193,38+i*21,109,19)
		"log": return Rect2(50,110+18*i,220,16)
		"items": return Rect2(50,144,220,16)
		_: return Rect2(50,50+17*i,220,16)


func pick(p: Vector2) -> int:
	if not game.panel: return -1
	if game.panel=="chart":
		for i in 3:
			if Vector2(PINS[i]).distance_to(p)<21: return game.sea.choices().find(i)
	for i in game.rows().size():
		if _rect(i).has_point(p): return i
	return -1


func _buttons() -> void:
	var options: Array=game.rows()
	for i in options.size():
		var r:=_rect(i)
		var selected: bool=i==game.selection
		var key: String=options[i]
		var caption:=tr(key)
		if key=="LEVEL": caption=caption%game.s.tier
		if game.panel=="setup" and i in [1,2]: caption="<   "+caption+"   >"
		if key=="DOCK_MOVE": caption=caption%tr(MOVES[game.sea.Voyage.PAIRS[game.zone][0]])
		draw_rect(r,Color("6d3541") if selected else Color("1a2943"))
		if selected:
			draw_rect(Rect2(r.position,Vector2(2,r.size.y)),GOLD)
			Rune.star(self,r.position+Vector2(10,floori(r.size.y/2)),3,GOLD)
		_center(caption,int(r.get_center().x),int(r.get_center().y)-5,GOLD if selected else IVORY)


func _chart() -> void:
	var sea=game.sea
	var options: Array=sea.choices()
	var island: int=options[game.selection] if game.selection<options.size() else -1
	_center(tr("CT_TITLE"),160,16,GOLD)
	draw_rect(Rect2(17,34,168,99),SEA)
	for i in 56:
		var x: int=22+(i*37)%154
		var y: int=40+(i*19)%86
		draw_line(Vector2(x,y),Vector2(x+4+i%5,y),BLUE)
	var boat:=Vector2i(92,112)
	for index in sea.evidence():
		_course(boat,PINS[index],TEAL)
		boat=PINS[index]
	if island>=0: _course(boat,PINS[island],GOLD)
	for i in 3:
		var p: Vector2i=PINS[i]
		var done: bool=i in sea.evidence()
		var tint:=TEAL if done else (GOLD if i==island else DIM)
		for j in 16:
			var w:=14-absi(j-8)+roundi(sin(i+0.7*j)*3)
			draw_rect(Rect2(p.x-w-2,p.y+j-8,2*w+4,2),BLUE)
			draw_rect(Rect2(p.x-w,p.y+j-9,2*w,1),Color("295865") if i!=island else Color("804442"))
		draw_line(p,p-Vector2i(0,13),tint,2)
		draw_rect(Rect2(p.x,p.y-13,8,5),tint)
		Rune.star(self,p,4,tint)
		draw_rect(Rect2(p.x-11,p.y+9,22,13),SEA)
		_center("T0"+str(i+1),p.x,p.y+10,tint)
	draw_rect(Rect2(boat.x-8,boat.y+3,16,4),IVORY)
	draw_rect(Rect2(boat.x-4,boat.y-4,4,6),ORANGE)
	_buttons()
	_center(tr("CT_LOG")+"   %d / 3"%sea.evidence().size(),248,122,TEAL)
	_center(tr("CHART_PERK")%tr("FAM"+str(island)) if island>=0 else tr("CT_CHART"),160,139,TEAL)
	_center(tr("FIELD"+str(island)) if island>=0 else _status(),160,155)
	_back()


func _course(a: Vector2i,b: Vector2i,tint: Color) -> void:
	var n:=maxi(1,roundi(Vector2(a).distance_to(b)/5))
	for j in n:
		var p:=Vector2(a).lerp(Vector2(b),float(j)/n).round()
		draw_rect(Rect2(p,Vector2(2,2)),tint)


func _status() -> String:
	var s: Dictionary=game.s
	return tr("RUN_HP")%s.hp+"   "+tr("O"+str(s.style))+"   "+tr("SLOT")+" "+(tr(MOVES[s.slot]) if s.slot>=0 else "-")


func _back() -> void:
	draw_rect(MENU,INK)
	_center(tr("HOME" if game.panel in ["chart","end","retry"] else "BACK"),298,5,IVORY)


func _log() -> void:
	var evidence: Array=game.sea.evidence()
	for i in 3:
		var y:=38+i*16
		var tint:=TEAL if i in evidence else DIM
		_label("T0"+str(i+1),33,y,tint)
		_label(tr("ISLE"+str(i)),66,y,tint)
		_label(tr("CT_E"+str(i)) if i in evidence else "-",178,y,tint)
	_center(tr("CT_TOW" if game.sea.winch() else "CT_MISS"),160,90,GOLD)


func _stats(e: Dictionary) -> String:
	return tr("PAIR_"+str(e.style))+" "+str(e.hp)+" "+tr(MOVES[e.opening])


func _panel() -> void:
	var panel: String=game.panel
	draw_rect(Rect2(0,0,320,180),Color("080d228c"))
	draw_rect(Rect2(10,9,300,162),EDGE)
	draw_rect(Rect2(11,10,298,160),INK)
	draw_rect(Rect2(16,11,288,1),GOLD)
	if panel=="chart":
		_chart()
		return
	var s: Dictionary=game.s
	var sel: int=game.selection
	var heading:=tr(LABELS[panel])
	var info: String=game.CODES[game.zone]+"   "+tr(game.ZONES[game.zone])
	var hint: String=""
	var note:=_status()
	match panel:
		"log":
			info=""
			_log()
		"items":
			info=note
			note=""
			for i in s.items.size():
				var id: int=s.items[i]
				_label(tr("R"+str(id)),28,53+14*i,GOLD)
				_label(tr("D"+str(id)),102,53+14*i)
			if s.items.is_empty(): _center("-",160,85,DIM)
		"fight":
			var room: Dictionary=game.sea.encounter(sel==1)
			if room.has("partner"):
				info=_stats(room)+"   /   "+_stats(room.partner)
				hint=tr("CT_LEAD")
			else:
				info=_stats(room)
				hint=tr("TIDE_HINT"+str(room.style)) if room.style>=3 else tr("SAFE_PAY")
			_center(tr("BT_ELITE" if room.has("partner") else "BT_HEAL"),160,110,GOLD)
			heading=tr("ISLE"+str(game.zone))+"   "+tr("ROUTE")
		"gate":
			info=tr("TIDE_HINT5")
			hint=tr("CT_TOW" if game.sea.winch() else "CT_MISS")
		"reward":
			var id: int=game.sea.offers()[sel]
			hint=tr("HEAL_DESC" if id<0 else "D"+str(id))
			if id>=0:
				var weave=preload("res://run/weave.gd")
				var f: int=weave.family(id)
				info=tr("FAM"+str(f))+"   %d / 4"%(weave.counts(s.items)[f]+1)
		"dock": hint=tr("CT_E"+str(game.zone))+"    %d / 3"%game.sea.evidence().size()
		"retry": hint=tr("LL_COVER" if sel==1 else "TIDE_HINT5" if game.zone==6 else "RELAY_HINT" if s.elite else "LL_FREE")
		"end":
			info=tr("CT_NEXT")
			hint=tr("CT_TOW" if game.sea.winch() else "CT_MISS")
		"cable":
			heading=tr("CT_WALL" if game.line_id==0 else "CT_WHEEL")
			info=tr(game.goal())
			hint=tr("CT_TOW" if game.sea.winch() else "CT_FIX")
		"anchor":
			info=tr("CT_LEFT" if game.line_id==0 else "CT_RIGHT")+"    %d / 2"%s.ratchet
			hint=tr("CT_LOOSE")
	_center(heading,160,17,GOLD)
	_center(info,160,33,TEAL)
	_buttons()
	if hint: _center(hint,160,129,TEAL)
	if note: _center(note,160,151)
	if panel!="reward": _back()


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
	if game.step==game.C.WORK and game.zone==1: help=tr("CT_WINDUP")
	if game.step==game.C.WORK and game.zone==2: help=tr("CT_WAIT")
	if game.zone==5: help=tr("CT_LOOSE")
	if game.step==game.C.HOLD: help=tr("CT_LOCK")
	if game.near():
		var label:=_key("accept")+"  "+goal
		if game.zone==4 and game.step!=game.C.TEMPLE:
			label=_key("accept")+"  "+tr("CT_WALL" if game._station()==0 else "CT_WHEEL")
		if game.zone==5 and not game.sea.winch():
			label=_key("accept")+"  "+tr("CT_LEFT" if game._station()==0 else "CT_RIGHT")
		var half:=ceili(font.width(label)*0.5)+6
		var x:=clampi(roundi(game.hero.position.x)-game.scroll,half+3,317-half)
		y=maxi(24,roundi(game.hero.position.y)-56)
		draw_rect(Rect2(x-half,y,half*2,17),INK)
		draw_rect(Rect2(x-half,y+16,half*2,1),TEAL)
		_center(label,x,y+3,TEAL)
	elif not game.brake:
		var x: int=game.target()
		if game.zone==4 and game.step!=game.C.TEMPLE:
			x=197 if (game.s.probed==2 or game.s.probed==3 and game.step==game.C.WALL) else 390
		if game.zone==5 and not game.sea.winch():
			x=120 if game.s.anchors in [0,2] or game.s.anchors==3 and game.s.ratchet==0 else 305
		_center("<<<" if game.hero.position.x>x else ">>>",298,164,GOLD)
	if game.tip_ticks>0: help=tr(game.tip)
	if game.brake: help=tr("CT_LOCK" if game.brake<160 else "CT_OFF")
	if game.charge:
		draw_rect(Rect2(105,146,110,7),INK)
		draw_rect(Rect2(110,148,game.charge,3),TEAL)
	_center(help,150,164,TEAL if game.brake else IVORY)


func _draw() -> void:
	if not game.is_node_ready(): return
	if game.panel: _panel()
	else:
		draw_rect(Rect2(0,158,320,22),INK)
		draw_rect(Rect2(0,158,320,1),EDGE)
		if game.talk: _dialogue()
		elif game.movie:
			_center(tr({"sail":"CT_SAIL","project":"CT_PROJECT","home":"CT_SHIP","bob":"CT_BOB",
				"tow":"CT_SIDE","pin":"CT_PIN","ease":"CT_EASE","tide":"CT_OFF"}.get(game.movie,game.goal())),160,164,GOLD)
		else: _guide()
		draw_rect(MENU,INK)
		_center(tr("MENU"),298,5,IVORY)
	if game.journal.problem!=OK:
		draw_rect(Rect2(0,157,320,23),INK)
		_center(tr("LL_ERROR"),160,163,GOLD)
