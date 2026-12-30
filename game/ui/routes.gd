extends Node2D
## One logical layout for pointer hit testing, keyboard highlights and gamepad focus.
const Type = preload("res://ui/pixel_type.gd")
const Rune = preload("res://art/resonance.gd")
const Journey = preload("res://run/journey.gd")
const Bells = preload("res://run/bells.gd")
const INK := Color("070e20ee")
const GOLD := Color("ffc361")
const ICE := Color("74f5df")
const IVORY := Color("fff3d3")
const RED := Color("ff7863")
const QUIET := Color("94adbf")
const FRAME := Color("465371")
const ICONS := [
	[4,21,14,31,14,21,4],[16,14,1,30,5,2,4],[4,14,10,10,31,0,4],
	[2,6,13,21,23,14,4],[1,3,6,12,26,12,16],[4,14,31,10,14,4,4],
	[4,5,14,31,14,20,4],[10,31,31,31,14,4,0],[7,15,26,20,24,8,16],
	[1,3,7,15,22,8,16],[17,31,29,21,14,14,4],[10,4,17,14,0,17,14]]
var font := Type.new()
var overflows := []
@onready var host := get_parent()


func rect(i: int) -> Rect2:
	match host.page:
		"ARM": return Rect2(15,35+i*22,290,20)
		"LOBBY": return Rect2(19,38+i*21,128,19)
		"ROUTE": return Rect2((89 if host.choices.size() == 1 else 12 + 153*i),42,143,79)
		"REWARD": return Rect2(28,41+(4-host.choices.size())*10+i*21,264,19)
		"BOOK","RESULT","RECORDS","RING":
			return Rect2(160-48*host.choices.size()+i*96,134,94,20)
	return Rect2(31+i*131,98,127,23)


func _write(s: String, mid: int, y: int, ink := IVORY, limit := 316) -> void:
	var w := font.width(s)
	if (w > limit or mid - w * 0.5 < -1 or mid + w * 0.5 > 321 or y > 169) and not overflows.has(s):
		overflows.append(s)
		push_error("Text exceeds its bounds: " + s)
	var x := mid - int(w*0.5)
	font.write(self,s,x+1,y+1,Color("060a19"))
	font.write(self,s,x,y,ink)


func _box(b: Rect2, hot := false, tone := GOLD) -> void:
	var edge := tone if hot else FRAME
	draw_rect(b, Color("352038f8") if hot else INK)
	draw_rect(b, edge, false, 1)
	for x in [b.position.x,b.end.x-1]:
		for y in [b.position.y,b.end.y-1]:
			draw_rect(Rect2(x-1,y-1,3,3),edge if hot else QUIET)
			draw_rect(Rect2(x,y,1,1),IVORY if hot else INK)


func _icon(id: int, pos: Vector2, col: Color, scale_px := 1) -> void:
	for row in 7:
		for x in 5:
			if ICONS[id][row] & (16 >> x):
				var point := Vector2(x-2,row-3)*scale_px + pos
				draw_rect(Rect2(point,Vector2.ONE*scale_px),col.lightened((6-row)*0.06))


func _caption(text: String) -> void:
	_box(Rect2(16,5,288,24))
	_write(text,160,11,GOLD,275)


func _banner(r: Dictionary) -> void:
	_box(Rect2(7,5,306,30))
	_write(tr("RUN_HP") % r.hp,34,9,ICE,51)
	_write(tr(["SLOT","RUSH","QUAKE"][r.slot+1]),34,21,QUIET if r.slot < 0 else GOLD,53)
	_write(tr("ARENA_" + str(int(r.stage / 2.0))),160,9,IVORY,104)
	for i in 7:
		var x := 100 + 20*i
		if i < 6:
			draw_rect(Rect2(x,27,20,1),FRAME)
		Rune.star(self,Vector2(x,27),4 if i == r.stage else 2,GOLD if i == r.stage else ICE if i < r.stage else FRAME)
	_write(tr("LEVEL") % r.tier,275,9,GOLD,70)
	_write(tr("SEED") % r.seed,275,21,QUIET,70)


func _options() -> void:
	for i in host.choices.size():
		var b := rect(i)
		var hot: bool = i == host.cursor
		_box(b,hot)
		var cmd: String = host.choices[i]
		var label := tr("LEVEL") % host.tier if cmd == "LEVEL" else tr(cmd)
		if cmd == "LEVEL":
			label = "< " + label + " >"
		_write(label,int(b.get_center().x),int(b.get_center().y)-5,GOLD if hot else IVORY,int(b.size.x-4))
		if hot:
			Rune.star(self, Vector2(b.position.x+5,b.get_center().y),2,GOLD)


func _draw() -> void:
	var trip: Journey = host.trip
	var r := trip.run
	draw_rect(Rect2(0,0,320,180),Color("060e21a9"))
	draw_rect(Rect2(0,160,320,20),INK)
	_write(tr("PAD_ACCEPT" if host.pad else "KB_ACCEPT")+" "+tr("CONFIRM"),49,165,IVORY,94)
	_write(tr("PAD_DASH" if host.pad else "KB_MENU")+" "+tr("BACK"),275,165,QUIET,78)
	if trip.problem != OK:
		_write(tr("READ_ONLY" if trip.problem == ERR_UNAVAILABLE else "SAVE_FAILED"),160,165,RED,118)
	elif trip.recovered:
		_write(tr("RESTORED"),160,165,GOLD,118)
	elif host.page in ["ROUTE","CROSS","REWARD","FALLEN"]:
		_write(tr("HELP_RUN") % [r.lives,r.stars],160,165,ICE,130)
	if host.page in ["ROUTE","REWARD","CROSS","FALLEN"]:
		_banner(r)
	match host.page:
		"ARM": _arm(trip)
		"RING": _ring(trip)
		"LOBBY": _lobby(trip)
		"ROUTE": _route(trip)
		"REWARD": _reward()
		"RESULT": _result(trip.result)
		"RECORDS","BOOK": _archive(trip.profile)
		_:
			_box(Rect2(24,50,272,43))
			if host.page == "BROKEN":
				_caption(tr("BAD_SAVE"))
				_write(tr("RESCUE"),160,66,RED)
			elif host.page == "OVERWRITE":
				_caption(tr("RUN_TITLE"))
				_write(tr("OVERWRITE"),160,66,RED)
			elif host.page == "CROSS":
				var award := tr("PATH_SCORE") if trip.gift() == -1 else tr("TAKE_MOVE") % tr("RUSH" if trip.gift() == 0 else "QUAKE")
				_write(tr("QUEST") + "   " + award,160,55,ICE,264)
				for i in 3:
					var take: bool = trip.pattern() & (1<<i) != 0
					_write(tr("PATH_TAKE" if take else "PATH_LEAVE"),93 + i*67,74,GOLD if take else IVORY)
				var tip := "PATH_FINAL" if r.stage == Journey.LAST else "PATH_HELP"
				if r.bell == 8:
					tip = "TRAIL_LIMIT"
				draw_rect(Rect2(13,126,294,32),INK)
				_write(tr("PATH_TIP"),160,128,IVORY)
				_write(tr(tip),160,142,GOLD)
			elif host.page == "FALLEN":
				_write(tr("FALLEN"),160,55,RED)
				_write(tr("BOSS_PAY") if r.stage == Journey.LAST else tr("LIVES") % r.lives,160,74,GOLD)
			_options()


func _lobby(trip: Journey) -> void:
	_caption(tr("RUN_TITLE"))
	_options()
	_box(Rect2(157,38,145,102))
	var action: String = host.choices[host.cursor]
	var code: int = host.choice_code(action)
	_write(tr("SEED") % code,230,45,GOLD,135)
	var tier: int = trip.run.tier if action == "RESUME" else host.tier
	if action == "RUN_LAST":
		tier = trip.profile.last_tier
	_write(tr("LEVEL") % tier,230,64,ICE)
	for i in Journey.TIERS:
		var ink := GOLD if i <= tier else FRAME if i <= trip.profile.unlocked else Color("25273a")
		Rune.star(self,Vector2(190+i*20,85),4,ink)
	if trip.problem != OK:
		_write(tr("NO_WRITE"),159,144,RED)
	else:
		_write(tr("RUN_STATS") % [mini(999,trip.profile.played),mini(999,trip.profile.won),mini(99999,trip.profile.best)],159,144,IVORY)
	if action == "RESUME":
		_write(tr("RUN_FOES") % (trip.run.stage+1),230,100,IVORY)
		_write(tr("RUN_HP") % trip.run.hp,230,118,ICE)
	else:
		_write(tr("BELLS_DONE") % Bells.count_seals(trip.profile.marks),230,100,IVORY,140)
		_write(tr("T"+str(trip.profile.last_bell)) if action == "RUN_LAST" else tr("ARENA_0"),230,118,ICE)


func _route(trip: Journey) -> void:
	for i in host.choices.size():
		var b := rect(i)
		var hot: bool = i == host.cursor
		var spec := trip.opponent(host.choices[i] == "RISK")
		var x := int(b.get_center().x)
		var ink := ICE if not spec.elite and spec.style != 2 else RED
		_box(b,hot,ink)
		_write(tr(host.choices[i]),x,48,ink,132)
		for d in [-1,1]:
			Rune.star(self,Vector2(x+50*d,53),4 if hot else 2,ink)
		_write(tr("ENEMY_"+str(spec.style)) if spec.style != 2 else tr("RUN_TITLE"),x,65,IVORY,137)
		_write(tr("HP_DESC") % [spec.hp,spec.damage + 3*int(spec.sigil == 1)],x,82,QUIET,137)
		_write(tr("OPEN") % tr("QUAKE" if spec.opening else "RUSH"),x,100,GOLD,135)
	draw_rect(Rect2(9,125,302,32), INK)
	var text := "BOSS_PAY" if trip.run.stage == Journey.LAST else "SAFE_PAY" if host.cursor == 0 else "HARD_PAY"
	if trip.run.stage < Journey.LAST:
		if trip.run.bell == 4:
			text = "SAFE_RUN"
		elif trip.run.bell == 7:
			text = "SOLO_RUN"
	_write(tr(text),160,127,GOLD,296)
	var hint: String = ["FLOW", "STOW", "ARMOR"][trip.run.stage % 3]
	if trip.run.bell == 0:
		_write(tr(hint) if trip.run.stage < 3 else tr(Journey.SIGILS[trip.sigil()]),160,143,IVORY,296)
	else:
		var goal := tr("TARGET") % [Bells.progress(trip.run),Bells.TARGET[trip.run.bell]]
		_write(tr("T"+str(trip.run.bell))+"    "+goal,160,143,IVORY,296)


func _reward() -> void:
	for i in host.choices.size():
		var b := rect(i)
		var hot: bool = i == host.cursor
		var id: int = host.choices[i]
		var tone := ICE if id < 0 else GOLD
		_box(b,hot,tone)
		var y := int(b.position.y)+4
		_icon(id if id >= 0 else 7,Vector2(40,y+5),tone)
		if id < -1:
			_write(tr("RUSH" if id == -2 else "QUAKE"),78,y,tone)
			_write(tr("GAIN_MOVE"),198,y,IVORY)
		else:
			_write(tr("R"+str(id) if id >= 0 else "HEAL"),78,y,tone,64)
			_write(tr("D"+str(id) if id >= 0 else "HEAL_DESC"),198,y,IVORY,182)
	draw_rect(Rect2(18,129,284,27),INK)
	_write(tr("REWARD"),160,130,GOLD)
	_write(tr(Journey.SIGILS[host.trip.sigil()]),160,144,QUIET,274)


func _result(result: Dictionary) -> void:
	_caption(tr(("STAMP" if result.first else "FINISH") if result.rang else "SEAL_MISS" if result.victory else "FALLEN"))
	_box(Rect2(19,35,282,91))
	_write(tr("SEED") % result.seed + "   " + tr("LEVEL") % result.tier,160,41,ICE)
	_write(tr("SCORE_RUN") % [result.score,result.stars],160,58,GOLD)
	_write(tr("STAT") % [result.perfect,result.casts,result.risks],160,74,IVORY)
	for i in result.items.size():
		_icon(result.items[i],Vector2(159 - (result.items.size()-1)*10 + i*20,97),GOLD,2)
	if result.unlocked:
		_write(tr("GAIN") % (result.tier+1),160,111,ICE)
	else:
		var goal := tr("TARGET") % [Bells.progress(result,result.victory),Bells.TARGET[result.bell]]
		_write(tr("T"+str(result.bell))+"   "+tr("O"+str(result.oath))+"   "+goal,160,111,ICE,278)
	_options()


func _archive(p: Dictionary) -> void:
	var count := 0
	for i in 12:
		count += int((p.catalog & (1 << i)) != 0)
	_box(Rect2(16,34,288,94))
	if host.page == "RECORDS":
		_caption(tr("RUN_STATS") % [mini(999,p.played),mini(999,p.won),mini(99999,p.best)])
		if p.history.is_empty():
			_write(tr("NO_HISTORY"),160,74,QUIET)
		for i in mini(5,p.history.size()):
			var h: Dictionary = p.history[i]
			var y := 40 + i*17
			_write(tr("SEED") % h.seed,60,y,GOLD)
			_write(tr("LEVEL") % h.tier,133,y,QUIET)
			_write(tr("RUN_FOES") % h.cleared,198,y,ICE if h.cleared == 7 else IVORY)
			_write(str(h.score),264,y,IVORY)
	else:
		_caption(tr("ARCHIVE") % count)
		for i in 12:
			var pos := Vector2(38 + 22*i,53)
			if i == host.book:
				_box(Rect2(pos-Vector2(9,11),Vector2(20,24)),true)
			_icon(i,pos,GOLD if p.catalog & (1 << i) else FRAME,2)
		var known: bool = (p.catalog & (1 << host.book)) != 0
		_write(tr("R"+str(host.book)),160,78,GOLD)
		_write(tr("D"+str(host.book) if known else "UNKNOWN"),160,102,IVORY)
	_options()


func _arm(trip: Journey) -> void:
	var bell: int = host.bell
	var chosen: int = host.cursor if host.cursor < 3 else host.oath
	_caption(tr("OATH")+"   "+tr("LEVEL") % host.tier+"   "+tr("SEED") % host.code)
	for i in 4:
		var b := rect(i)
		var hot: bool = i == host.cursor
		var tone := GOLD if hot else IVORY
		_box(b,hot)
		var y := int(b.position.y)+5
		if i == 3:
			_write(tr("BELLS")+"   "+tr("BELL_NO") % bell_number(bell)+"   "+tr("T"+str(bell)),160,y,ICE,272)
		else:
			_icon([4,6,2][i],Vector2(28,y+5),tone)
			_write(tr("O"+str(i)),66,y,tone,62)
			_write(tr("OD"+str(i)),199,y,IVORY,190)
			if trip.profile.marks & Bells.medal(bell,i):
				Rune.star(self,Vector2(295,y+5),3,ICE)
	draw_rect(Rect2(14,124,292,33),INK)
	var help := tr("OH"+str(chosen)) if host.cursor < 3 else tr("Q"+str(bell))
	_write(help,160,126,GOLD,285)
	_write(tr(Journey.SIGILS[host.code % 4]),160,142,IVORY,285)


func bell_number(id: int) -> int:
	return id + 1


func _ring(trip: Journey) -> void:
	var id: int = host.book
	var marks: int = trip.profile.marks
	_caption(tr("BELLS") + "    " + tr("BELLS_DONE") % Bells.count_seals(marks))
	_box(Rect2(12,34,296,94))
	for i in 12:
		var x := 28+i*24
		var y := 44
		var lit := (marks & (7 << (i*3))) != 0
		var body := GOLD if i == id else ICE if lit else FRAME
		if i == id:
			_box(Rect2(x-10,y-7,21,29),true)
		draw_rect(Rect2(x-1,y-3,3,3),body)
		for j in 9:
			var half := mini(6,3 + int(j/3.0))
			draw_rect(Rect2(x-half,y+j,half*2+1,1),body)
			draw_rect(Rect2(x-half+1,y+j,2,1),body.lightened(0.35))
		draw_rect(Rect2(x-7,y+9,15,2),body)
		draw_rect(Rect2(x-1,y+11,3,2),body)
		for oath in 3:
			var filled := (marks & Bells.medal(i,oath)) != 0
			draw_rect(Rect2(x-6+oath*5,y+16,3,3),GOLD if filled else FRAME)
	_write(tr("BELL_NO")%bell_number(id)+"   "+tr("T"+str(id)),160,70,GOLD)
	_write(tr("Q"+str(id)),160,85,IVORY,280)
	_write(tr("M"+str(id)),160,99,QUIET,280)
	if id == 11 and trip.profile.unlocked < 4:
		_write(tr("TIER4"),160,114,RED)
	else:
		for i in 3:
			var filled := (marks & Bells.medal(id,i)) != 0
			_write(tr("O"+str(i)),73+87*i,114,ICE if filled else QUIET)
	_options()
