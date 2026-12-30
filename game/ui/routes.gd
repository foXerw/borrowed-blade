extends Node2D
## One logical layout for pointer hit testing, keyboard highlights and gamepad focus.
const Type = preload("res://ui/pixel_type.gd")
const Rune = preload("res://art/resonance.gd")
const Journey = preload("res://run/journey.gd")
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
		"LOBBY": return Rect2(19,38+i*21,128,19)
		"ROUTE": return Rect2((89 if host.choices.size() == 1 else 12 + 153*i),42,143,79)
		"REWARD": return Rect2(28,41+(4-host.choices.size())*10+i*21,264,19)
		"BOOK","RESULT","RECORDS":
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
				_write(tr("CROSS"),160,55,ICE)
				_write(tr("PATH_FINAL" if r.stage == Journey.LAST else "PATH_HELP"),160,74,IVORY,267)
				_write(tr("PATH_TIP"),160,136,GOLD)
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
		_write(tr("ARENA_0"),230,100,IVORY,140)
		_write(tr("RUN_FOES") % 1,230,118,ICE)


func _route(trip: Journey) -> void:
	for i in host.choices.size():
		var b := rect(i)
		var hot: bool = i == host.cursor
		var spec := trip.opponent(i == 1)
		var x := int(b.get_center().x)
		var ink := ICE if i == 0 and spec.style != 2 else RED
		_box(b,hot,ink)
		_write(tr(host.choices[i]),x,48,ink,132)
		for d in [-1,1]:
			Rune.star(self,Vector2(x+50*d,53),4 if hot else 2,ink)
		_write(tr("ENEMY_"+str(spec.style)) if spec.style != 2 else tr("RUN_TITLE"),x,65,IVORY,137)
		_write(tr("HP_DESC") % [spec.hp,spec.damage + 3*int(spec.sigil == 1)],x,82,QUIET,137)
		_write(tr("OPEN") % tr("QUAKE" if spec.opening else "RUSH"),x,100,GOLD,135)
	draw_rect(Rect2(9,125,302,32), INK)
	var text := "BOSS_PAY" if trip.run.stage == Journey.LAST else "SAFE_PAY" if host.cursor == 0 else "HARD_PAY"
	_write(tr(text),160,127,GOLD,296)
	var hint: String = ["FLOW", "STOW", "ARMOR"][trip.run.stage % 3]
	_write(tr(hint) if trip.run.stage < 3 else tr(Journey.SIGILS[trip.sigil()]),160,143,IVORY,296)


func _reward() -> void:
	for i in host.choices.size():
		var b := rect(i)
		var hot: bool = i == host.cursor
		var id: int = host.choices[i]
		var tone := ICE if id < 0 else GOLD
		_box(b,hot,tone)
		var y := int(b.position.y)+4
		_icon(id if id >= 0 else 7,Vector2(40,y+5),tone)
		_write(tr("R"+str(id) if id >= 0 else "HEAL"),78,y,tone,64)
		_write(tr("D"+str(id) if id >= 0 else "HEAL_DESC"),198,y,IVORY,182)
	draw_rect(Rect2(18,129,284,27),INK)
	_write(tr("REWARD"),160,130,GOLD)
	_write(tr(Journey.SIGILS[host.trip.sigil()]),160,144,QUIET,274)


func _result(result: Dictionary) -> void:
	_caption(tr("FINISH" if result.victory else "FALLEN"))
	_box(Rect2(19,35,282,91))
	_write(tr("SEED") % result.seed + "   " + tr("LEVEL") % result.tier,160,41,ICE)
	_write(tr("SCORE_RUN") % [result.score,result.stars],160,58,GOLD)
	_write(tr("STAT") % [result.perfect,result.casts,result.risks],160,74,IVORY)
	for i in result.items.size():
		_icon(result.items[i],Vector2(159 - (result.items.size()-1)*10 + i*20,97),GOLD,2)
	if result.unlocked:
		_write(tr("GAIN") % (result.tier+1),160,111,ICE)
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
