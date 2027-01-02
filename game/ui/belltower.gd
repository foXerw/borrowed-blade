extends "res://ui/lastlight.gd"

const HEADING := {"start":"BT_TITLE","pause":"MENU","items":"BUILD","retry":"LOSE",
	"fight":"ROUTE","reward":"REWARD","cross":"CROSS","well":"BT_ONLY",
	"fork":"ROUTE","end":"BT_CLEAR","map":"BT_MAP"}


func pick(p: Vector2) -> int:
	for i in game.rows().size():
		if Rect2(49,51+18*i,222,17).has_point(p): return i
	return -1


func _pattern() -> String:
	var lamps := PackedStringArray()
	for i in 3:
		lamps.append(tr("PATH_TAKE" if game.chapter.pattern() & (1<<i) else "PATH_LEAVE"))
	return "    ".join(lamps)


func _status() -> String:
	var s: Dictionary=game.s
	var held:=tr(["RUSH","QUAKE","PILLAR"][s.slot]) if s.slot>=0 else "-"
	return tr("RUN_HP")%s.hp+"    "+tr("O"+str(s.style))+"    "+tr("SLOT")+" "+held


func _panel() -> void:
	draw_rect(Rect2(0,0,320,180),Color("090c228c"))
	draw_rect(Rect2(12,9,296,161),EDGE)
	draw_rect(Rect2(13,10,294,159),INK)
	draw_rect(Rect2(18,14,284,1),GOLD)
	var tag: String=game.panel
	var choices: Array=game.rows()
	var sel: int=game.selection
	var title:=tr(HEADING[tag])
	var info:=tr("BT_ENTER")
	var hint:=_key("accept")+"   "+tr("CONFIRM")
	var note: String=""
	var s: Dictionary=game.s
	if tag!="start":
		info=game.STAGES[game.zone]+"   "+tr(game.goal())
		note=_status()
	match tag:
		"start":
			hint=tr("OD"+str(game.style))
			note=tr("OH"+str(game.style))
		"fight":
			var boss: bool=game.step==game.M.KING
			var room: Dictionary=game.chapter.encounter(sel==1)
			title=tr(game.ZONES[game.zone])+"    "+tr("ENEMY_"+str(room.style))
			info=tr("RUN_HP")%room.hp+"    /    "+tr("PILLAR" if boss else ("RUSH" if room.opening==0 else "QUAKE"))
			hint=tr("BOSS_HINT" if boss else ("BT_ELITE" if sel==1 else "BT_HEAL"))
		"retry":
			hint=tr("LL_COVER" if sel==1 else "LL_FREE")
		"reward":
			var id: int=game.chapter.offers()[sel]
			hint=tr("HEAL_DESC" if id<0 else "D"+str(id))
		"well","cross":
			info=_pattern()
			hint=tr("BT_HELP")
			if tag=="well": note=tr("BT_WRONG" if game.tip=="BT_WRONG" else "BT_BELL")
			else: note=tr("BT_NEXT_HP")
		"fork","end":
			hint=tr("BT_FIXED" if s.bell==4 else "BT_ABSENT")
			if tag=="end":
				info=tr("BT_NEXT")
				note=tr("PATH_MATCH")+"  %d / 3      "%s.pacts+tr("T5")+" %d / 9"%s.stars
				if sel==0 and game.journal.sea.state.is_empty(): hint=tr("CT_NEW")
		"pause": hint=tr("LEVEL")%s.tier+"   /   "+tr(game.ZONES[game.zone])
		"map":
			_map()
			hint=tr("BT_FIXED" if s.bell==4 else "BT_ABSENT")
		"items":
			for i in s.items.size():
				var id: int=s.items[i]
				_label(tr("R"+str(id)),29,73+13*i,GOLD)
				_label(tr("D"+str(id)),95,73+13*i)
			hint=""
			if s.items.is_empty(): hint="-"
	if game.journal.problem!=OK: note=tr("LL_ERROR")
	_center(title,160,19,GOLD)
	_center(info,160,34,TEAL)
	for i in choices.size():
		var y:=51+18*i
		var caption:=tr(choices[i])
		if choices[i]=="CT_GO" and not game.journal.sea.state.is_empty(): caption=tr("BT_KEEP")
		if choices[i]=="LEVEL": caption=caption%game.tier
		if tag=="start" and i in [1,2]: caption="<  "+caption+"  >"
		draw_rect(Rect2(49,y,222,17),Color("66353c") if i==sel else Color("19233a"))
		if i==sel:
			for x in [60,260]: Rune.star(self,Vector2(x,y+8),3,GOLD)
		_center(caption,160,y+3,GOLD if i==sel else IVORY)
	_center(hint,160,127,TEAL)
	_center(note,160,150,GOLD if game.journal.problem!=OK else IVORY)


func _map() -> void:
	var nodes:=[Vector2(45,85),Vector2(102,85),Vector2(159,85),Vector2(216,85),Vector2(273,85),Vector2(159,111)]
	var here: int=mini(game.zone,4) if game.zone!=5 else 5
	for edge in [[0,1],[1,2],[2,3],[3,4],[2,5]]:
		draw_line(nodes[edge[0]],nodes[edge[1]],EDGE,2)
	for i in nodes.size():
		var pos: Vector2=nodes[i]
		var done: bool=game.s.bell==4 if i==5 else i<game.chapter.main_zone() or game.step==game.M.SAILED
		var tint:=GOLD if i==here else (TEAL if done else Color("8e8094"))
		draw_rect(Rect2(pos-Vector2(16,8),Vector2(32,17)),INK)
		draw_rect(Rect2(pos-Vector2(16,8),Vector2(32,17)),tint,false)
		_center(game.STAGES[i],int(pos.x),int(pos.y)-5,tint)


func _guide() -> void:
	var title: String=game.STAGES[game.zone]+"  "+tr(game.goal())
	draw_rect(Rect2(4,3,font.width(title)+16,17),INK)
	draw_rect(Rect2(4,3,2,17),GOLD)
	_label(title,12,6,GOLD)
	var status:=tr("RUN_HP")%game.s.hp
	if game.save_flash>0: status=tr("LL_CHECK")
	if game.journal.problem!=OK: status=tr("NO_WRITE")
	var y:=24 if font.width(status)+font.width(title)>238 else 6
	draw_rect(Rect2(264-font.width(status),y-2,font.width(status)+10,16),INK)
	_label(status,269-font.width(status),y,TEAL)
	var ready_here: bool=game.near() and game.beam_time==0
	if ready_here:
		var label:=_key("accept")+"  "+tr(game.goal())
		var half:=ceili(font.width(label)*0.5)+8
		var x:=clampi(roundi(game.hero.position.x)-game.scroll,half+3,317-half)
		y=roundi(game.hero.position.y)-59
		draw_rect(Rect2(x-half,y,half*2,17),INK)
		draw_rect(Rect2(x-half,y+16,half*2,1),TEAL)
		_center(label,x,y+3,TEAL)
	var help:=_key("move")+" "+tr("MOVE")+"    "+_key("jump")+" "+tr("JUMP")+"    "+tr("BT_WALK")
	if game.step==game.M.WHEEL: help=tr("BT_WHEEL")
	if game.step==game.M.TREE and not ready_here: help=_key("jump")+"  "+tr("BT_UP")
	if game.tip_ticks>0: help=tr(game.tip)
	if game.wait: help=tr("BT_GLOW")
	_center(help,154,164,IVORY)
	if not ready_here and not game.wait and not game.beam_time:
		_center("<<<" if game.target()<game.hero.position.x else ">>>",298,164,GOLD)


func _draw() -> void:
	if not game.is_node_ready(): return
	if game.panel:
		_panel()
		return
	draw_rect(Rect2(0,159,320,21),INK)
	draw_rect(Rect2(0,158,320,1),EDGE)
	if game.talk: _dialogue()
	elif game.movie:
		var key: String="BT_GRAB" if game.movie=="bridge" else game.goal()
		_center(tr(key),160,164,GOLD)
	else: _guide()
	draw_rect(MENU,INK)
	_center(tr("MENU"),298,5,IVORY)
