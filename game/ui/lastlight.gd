extends Node2D
const Type = preload("res://ui/pixel_type.gd")
const Keys = preload("res://run/bindings.gd")
const S = preload("res://run/story.gd").Step
const MENU := Rect2(277,1,42,19)
const INK := Color("0d1126f5")
const EDGE := Color("8c5953")
const GOLD := Color("ffbf60")
const IVORY := Color("fff4cf")
const TEAL := Color("78edd8")
const Rune = preload("res://art/resonance.gd")
var font := Type.new()
@onready var game := get_parent().get_parent()
@onready var preview := $Preview


func show_style(style: int,ticks: int) -> void:
	var k := ticks % 100
	var mode := "IDLE"
	var frame := 0
	var cut := 0
	var x := 38
	if style==0 and k in range(8,60):
		mode = "CUT"
		cut = mini(2,int((k-8)/15.0))
		frame = k-8-cut*15
	elif style==1:
		x += mini(18,k)
		if k<18:
			mode = "GALE"
			frame = k
		elif k<44:
			mode = "DRAW"
			cut = 1
			frame = k-18
	elif style==2 and k in range(8,51):
		mode = "BRACE"
		preview.parry_pose(k<30,k>=30)
	preview.position = Vector2(x,105)
	preview.pose(mode,1,0,1.0/60)
	preview.combat_pose(cut,frame,game.CUTS.cuts[cut],0)


func _label(text: String,x: int,y: int,color := IVORY) -> void:
	font.write(self,text,x+1,y+1,INK)
	font.write(self,text,x,y,color)


func _center(text: String,x: int,y: int,color := IVORY) -> void:
	_label(text,x-int(font.width(text)/2.0),y,color)


func _key(action: StringName) -> String:
	if action=="accept":
		return "A" if game.pad else "ENTER"
	if action=="back":
		return "B" if game.pad else "ESC"
	var mapped := Keys.label(action,game.pad)
	if mapped: return mapped
	return tr(("PAD_" if game.pad else "KB_")+{"jump":"JUMP","move":"MOVE","slash":"CUT"}[action])


const Speaker=preload("res://art/speakers.gd")
const PREV:=Rect2(0,159,101,21)
var miniature:=Speaker.new(38,46)


func review_line(event: InputEvent, click: bool) -> bool:
	# On the first page there is no PREV label. The whole strip still advances.
	if not event.is_action_pressed("ui_up") and not (game.page>0 and click and PREV.has_point(event.position)): return false
	if game.page>0:
		game.page-=2
		game.sound.play("cue",0.85)
	return true


func _dialogue(offset:=0) -> void:
	var lines: Array = game.Text.PAGES[game.talk]
	var key: String=lines[game.page]
	var speech := tr("LL_"+lines[game.page+1]).split("|")
	var pages:=floori(lines.size()*0.5)
	var current:=floori(game.page*0.5)
	var tone:=TEAL if Speaker.CAST[key]=="li" else GOLD
	draw_set_transform(Vector2(0,offset))
	draw_rect(Rect2(5,5,312,57),Color("08091eaf"))
	draw_rect(Rect2(4,4,312,56),EDGE)
	draw_rect(Rect2(5,5,310,54),INK)
	draw_rect(Rect2(5,58,310,1),tone)
	draw_rect(Rect2(8,8,40,48),tone.darkened(0.37))
	draw_texture(miniature.portrait(key,game.clock),Vector2(9,9))
	_label(tr("LL_"+key),51,9,tone)
	draw_rect(Rect2(51,22,258,1),Color("423047"))
	for i in pages:
		var x:=254-9*(pages-i)
		if i==current: Rune.star(self,Vector2(x,14),3,tone)
		else: draw_rect(Rect2(x-1,13,3,3),tone if i<current else Color("66586d"))
	for i in speech.size(): _label(speech[i],51,26+14*i)
	draw_set_transform(Vector2.ZERO)
	if current>0: _center("UP  "+tr("LL_PREV"),53,164)
	_center(_key("accept")+"  "+tr("LL_OK"),159,164,TEAL)
	_center(_key("back")+"  "+tr("LL_SKIP"),269,164)


func pick(p: Vector2) -> int:
	if not game.panel: return -1
	for i in game.PANELS[game.panel].size():
		if Rect2(70,62+i*19,180,18).has_point(p): return i
	return -1


func _panel() -> void:
	draw_rect(Rect2(0,0,320,180),Color("090c22aa"))
	draw_rect(Rect2(16,15,288,150),EDGE)
	draw_rect(Rect2(17,16,286,148),INK)
	draw_rect(Rect2(22,20,276,1),GOLD)
	var panel: String = game.panel
	var title := {"load":"LL_TITLE","reset":"LL_RESET","pause":"MENU","retry":"LOSE",
		"style":"OATH","end":"LL_END","broken":"BAD_SAVE","unreadable":"LL_READ"}
	if panel=="end" and not game.journal.chapter.state.is_empty():
		title.end="BT_LOAD"
		if not game.journal.sea.state.is_empty(): title.end="CT_LOAD"
		if _at_river(): title.end="RV_LOAD"
		if _at_foundry(): title.end="FD_LOAD"
		if _at_city(): title.end="KC_LOAD"
	_center(tr(title[panel]),160,28,GOLD)
	var n: int = game.scene_step
	var info := "P0%d   "%game.journal.segment()+tr("LL_"+game.GOALS[n])
	if panel=="end":
		var tower = game.journal.chapter
		if tower.state.is_empty():
			info = tr("LL_NEXT")
		else:
			info = tr("BT_BELL" if tower.state.well else "BT_GOAL"+str(tower.state.mark))
			if not tower.state.well and not game.journal.sea.state.is_empty():
				info = tr("CT_TITLE")+"   "+str(game.journal.sea.evidence().size())+" / 3"
				if _at_river(): info=tr("RV_TITLE")+"   "+str(game.journal.river.state.homes)+" / 3"
				if _at_foundry(): info=tr("FD_TITLE")
				if _at_city(): info=tr("KC_TITLE")
	elif panel=="style": info = tr("LL_GO")
	elif panel in ["broken","unreadable","reset"]: info = tr("LL_VILLAGE")
	_center(info,160,44,TEAL)
	var items: Array = game.PANELS[panel]
	for i in items.size():
		var y := 62+i*19
		var selected: bool = i==game.selection
		draw_rect(Rect2(70,y,180,18),Color("66353c") if selected else Color("19233a"))
		if selected:
			for x in [81,239]: Rune.star(self,Vector2(x,y+8),3,GOLD)
		_center(tr(items[i]),160,y+3,GOLD if selected else IVORY)
	if panel=="style":
		_center(tr("OD"+str(game.selection)),160,124,TEAL)
		_center(tr("OH"+str(game.selection)),160,141)
	elif panel=="end":
		var progress: Dictionary = game.journal.chapter.state
		if not game.journal.sea.state.is_empty() and not progress.well: progress=game.journal.sea.state
		if _at_river(): progress=game.journal.river.state
		if _at_foundry(): progress=game.journal.foundry.state
		if _at_city(): progress=game.journal.city.state
		if progress.is_empty():
			_center(tr("LL_FULL")+"   /   "+tr("O"+str(game.journal.style)),160,124,GOLD)
		else:
			_center(tr("RUN_HP")%progress.hp+"   /   "+tr("O"+str(progress.style)),160,124,TEAL)
	elif panel in ["load","pause"]:
		_inventory(124)
	elif panel=="retry": _center(tr("LL_COVER" if game.selection==1 else "LL_FREE"),160,125)
	if panel!="style":
		var note := _key("accept")+"  "+tr("CONFIRM")+"    "+tr("PAD_LANG" if game.pad else "KB_LANG")+"  "+tr("LANG")
		if game.journal.recovered: note = tr("LL_SAVED")
		if game.journal.problem!=OK: note = tr("LL_ERROR")
		_center(note,160,145,IVORY if game.journal.problem==OK else GOLD)


func _at_city() -> bool:
	return _at_foundry() and not game.journal.city.state.is_empty()


func _at_foundry() -> bool:
	return _at_river() and not game.journal.river.state.side and not game.journal.foundry.state.is_empty()


func _at_river() -> bool:
	return not game.journal.river.state.is_empty() and not game.journal.sea.state.side and not game.journal.chapter.state.well


func _inventory(y: int) -> void:
	var journal = game.journal
	for i in 3:
		var item: String = ["LL_PAPER","LL_EMPTY","LL_PLATE"][i]
		var owned: bool = [journal.has_slip(),journal.has_sword(),journal.has_tag()][i]
		_center(tr(item),74+i*86,y,TEAL if owned else Color("8891a8"))


func _guide() -> void:
	var step: int = game.scene_step
	var goal: String = game.GOALS[step]
	var title := "P0%d  "%game.journal.segment()+tr("LL_"+goal)
	draw_rect(Rect2(4,3,font.width(title)+18,17),INK)
	draw_rect(Rect2(4,3,2,17),GOLD)
	_label(title,12,6,GOLD)
	if game.save_flash>0 or game.journal.problem!=OK:
		var msg := tr("LL_CHECK") if game.journal.problem==OK else tr("NO_WRITE")
		var y := 24 if font.width(msg)+font.width(title)>228 else 6
		draw_rect(Rect2(266-font.width(msg),y-2,font.width(msg)+8,16),INK)
		_label(msg,270-font.width(msg),y,TEAL)
	var action: String = game.focus()
	if action:
		var label := _key("accept")+"  "+tr("LL_"+action)
		var w := font.width(label)+18
		var x := clampi(roundi(game.hero.position.x)-game.scroll,int(w*0.5)+4,315-int(w*0.5))
		var y := roundi(game.hero.position.y)-58
		draw_rect(Rect2(x-int(w*0.5),y,w,17),INK)
		draw_rect(Rect2(x-int(w*0.5),y+16,w,1),TEAL)
		_center(label,x,y+3,TEAL)
		Rune.star(self,Vector2(x,y+21),2,TEAL)
		var pause := "START" if game.pad else "ESC"
		_center(_key("move")+" "+tr("MOVE")+"     "+_key("slash")+" "+tr("CUT")+"     "+pause+" "+tr("MENU"),160,164,IVORY)
	elif step==S.SLIP:
		_center(tr("LL_ROOF")+"    "+_key("jump")+" "+tr("JUMP"),160,164)
	elif game.echo:
		_center(_key("slash")+"   "+tr("LL_PRACTICE"),160,164,GOLD)
	else:
		var left: bool = game.hero.position.x > game.TARGET[step]
		var walk := _key("move")+" "+tr("MOVE")
		var jump := _key("jump")+" "+tr("JUMP")
		var cut := _key("slash")+" "+tr("CUT")
		_label(walk,10,164)
		_center(jump,122,164)
		_center(cut,209,164)
		_center("<<<" if left else ">>>",289,164,GOLD)


func _draw() -> void:
	if not game.is_node_ready(): return
	if game.panel:
		_panel()
		return
	if game.movie=="depart":
		draw_rect(Rect2(0,0,320,180),Color(0.04,0.05,0.12,smoothstep(34,78,game.age)))
		_center(tr("LL_NEXT"),160,35,GOLD)
		return
	draw_rect(Rect2(0,159,320,21),INK)
	draw_rect(Rect2(0,158,320,1),EDGE)
	if game.talk:
		_dialogue()
	elif not game.movie:
		_guide()
	else:
		_center(tr("LL_FALL" if game.movie=="fall" else "LL_VILLAGE"),160,164,GOLD)
	draw_rect(MENU,INK)
	_center(tr("MENU"),298,5,IVORY)
