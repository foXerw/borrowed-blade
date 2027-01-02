extends Node2D
## Three active stories. Switching views never starts a game or writes a save.
const Slots = preload("res://run/story_slots.gd")
const Book = preload("res://run/keepsakes.gd")
const Text = preload("res://ui/keepsake_text.gd")
const Words = preload("res://ui/words.gd")
const Keys = preload("res://run/bindings.gd")
const Village = preload("res://levels/lastlight.tscn")
const Print = preload("res://art/keepsake_sky.gd")
const Rune = preload("res://art/resonance.gd")
const INK := Color("09112b")
const SHADE := Color("0b1229ef")
const EDGE := Color("485676")
const PALE := Color("b2c6df")
const GOLD := Color("ffca62")
const CREAM := Color("fff2c8")
const MINT := Color("82f5de")
const RED := Color("ff8c72")
const TONES := [GOLD,MINT,Color("ff9485")]
const BACK := Rect2(3,0,77,20)
const LANG := Rect2(240,0,77,20)
const SOURCE := Rect2(19,47,282,56)
enum Screen { SHELF, COPY, STORE, ARCHIVE, DIARY }
var screen := Screen.SHELF
var persist := true
var prefix := Slots.Journal.PREFIX
var slots: Slots
var books: Array[Book] = []
var selected := 0
var action := 0
var targets: Array[int] = []
var archive_index := 0
var example: Slots.Journal
var preview: Book
var notice := ""
var fade := 0.0
var page := 0
var age := 0.0
var nav := preload("res://ui/navigation.gd").new()
var font := preload("res://ui/pixel_type.gd").new()
var face := preload("res://art/speakers.gd").new(38,46)
var prints: Dictionary
var pad := false
var story
var leaving := false


func _ready() -> void:
	Words.install(persist)
	if not Keys.installed: Keys.install("user://bindings" if persist else "")
	pad = not Input.get_connected_joypads().is_empty()
	$Sound.volume = Words.preferences().sound if persist else 0
	slots = Slots.new(prefix)
	selected = slots.recent
	_refresh()


func _refresh() -> void:
	books.clear()
	targets.clear()
	for i in Slots.COUNT:
		books.append(Book.new(slots.lamps[i]))
		if slots.empty(i): targets.append(i)
	screen = Screen.SHELF
	action = 0
	notice = ""


func choices() -> Array:
	if screen==Screen.STORE: return ["BK_CANCEL","BK_PUT"]
	if screen==Screen.ARCHIVE: return ["BK_CANCEL","BK_GET"]
	if screen==Screen.COPY:
		var items := [tr("BK_CANCEL")]
		for i in targets: items.append(tr("BK_LAMP") % (i+1))
		return items
	if slots.lamps[selected].problem!=OK: return ["BK_BROKEN"]
	if slots.empty(selected):
		return ["BK_NEW","BK_TAKE"] if slots.history else ["BK_NEW"]
	return ["RESUME","BK_NOTES","BK_COPY","BK_PUT"]


func _tell(key: String) -> void:
	notice = key
	fade = 3.2
	$Sound.play("warn" if key in ["BK_FAIL","BK_CHANGED","BK_FULL"] else "cue")


func _after(err: Error, message: String) -> void:
	slots.reload()
	_refresh()
	if err==OK: _tell(message)
	else: _tell("BK_CHANGED" if err==ERR_BUSY else "BK_FAIL")


func _start() -> void:
	if not slots.unchanged(selected):
		_after(ERR_BUSY,"")
		return
	leaving = true
	$Sound.stop()
	set_process_input(false)
	set_process(false)
	queue_redraw()
	story = Village.instantiate()
	story.prefix = Slots.path(prefix,selected)
	story.persist = persist
	story.from_shelf = true
	add_child.call_deferred(story)


func _back() -> void:
	notice = ""
	if screen==Screen.SHELF:
		leaving = true
		get_tree().change_scene_to_file("res://levels/front.tscn")
	else:
		screen = Screen.SHELF
		action = 0
		$Sound.play("cue")


func _archive(index: int) -> void:
	archive_index = posmod(index,slots.history.size())
	example = slots.archived(slots.history[archive_index])
	preview = Book.new(example)
	action = 0


func _activate() -> void:
	if screen==Screen.DIARY:
		_turn(1,false)
		return
	if screen!=Screen.SHELF and action==0:
		_back()
		return
	notice = ""
	match screen:
		Screen.COPY:
			var target := targets[action-1]
			var err := slots.copy_into(slots.lamps[selected],target)
			if err==OK: selected = target
			_after(err,"BK_OK")
		Screen.STORE:
			_after(slots.shelve(selected),"BK_STORED")
		Screen.ARCHIVE:
			_after(slots.copy_into(example,selected),"BK_BACK")
		Screen.SHELF:
			match choices()[action]:
				"BK_NEW","RESUME","BK_BROKEN": _start()
				"BK_NOTES":
					if books[selected].pages.is_empty():
						_tell("BK_NONE")
						return
					screen = Screen.DIARY
					page = books[selected].pages.size()-1
					$Sound.play("release")
				"BK_COPY":
					if targets.is_empty():
						_tell("BK_FULL")
						return
					screen = Screen.COPY
					action = 1
				"BK_PUT":
					screen = Screen.STORE
					action = 0
				"BK_TAKE":
					screen = Screen.ARCHIVE
					_archive(0)


func _turn(direction: int, chapter: bool) -> void:
	var pages := books[selected].pages
	var start := Book.group(pages[page])
	for i in pages.size():
		page = posmod(page+direction,pages.size())
		if not chapter or Book.group(pages[page])!=start: break
	$Sound.play("cue",0.8+page*0.012)


func _move(x: int,y: int) -> void:
	notice = ""
	if screen==Screen.DIARY:
		_turn(y if y else x,y!=0)
		return
	if y and screen==Screen.SHELF:
		selected = posmod(selected+y,Slots.COUNT)
		action = 0
	elif y and screen==Screen.ARCHIVE:
		_archive(archive_index+y)
	else:
		action = posmod(action+(x if x else y),choices().size())
	$Sound.play("cue",0.9+selected*0.1)


func _button_rect(index: int, count: int) -> Rect2:
	var step := int(304.0/count)
	return Rect2(9+index*step,141,step-3,19)


func _page_x(i: int) -> int:
	return 12+i*8+4*Book.group(books[selected].pages[i])


func _click(point: Vector2) -> void:
	if BACK.has_point(point):
		_back()
	elif LANG.has_point(point):
		Words.toggle_locale(persist)
	elif screen==Screen.DIARY:
		if point.y>=90 and point.y<105:
			for i in books[selected].pages.size():
				if absf(point.x-_page_x(i))<5:
					page = i
					$Sound.play("cue")
					return
		elif point.y>20: _turn(-1 if point.x<160 else 1,false)
	elif screen==Screen.ARCHIVE and SOURCE.has_point(point):
		_move(0,-1 if point.x<160 else 1)
	elif screen==Screen.SHELF and point.y>=22 and point.y<139:
		_move(0,int((point.y-22)/39.0)-selected)
	else:
		var count := choices().size()
		for i in count:
			if _button_rect(i,count).has_point(point):
				action = i
				_activate()
				return


func _input(event: InputEvent) -> void:
	if leaving or not nav.accepts(event) or event.is_echo(): return
	if event is InputEventMouseButton:
		pad = false
		if event.pressed:
			match event.button_index:
				MOUSE_BUTTON_LEFT: _click(event.position)
				MOUSE_BUTTON_RIGHT: _back()
				MOUSE_BUTTON_WHEEL_UP: _wheel(-1)
				MOUSE_BUTTON_WHEEL_DOWN: _wheel(1)
		return
	if event is InputEventMouse: return
	pad = event is InputEventJoypadButton or event is InputEventJoypadMotion
	var x := int(event.is_action_pressed(&"ui_right"))-int(event.is_action_pressed(&"ui_left"))
	var y := int(event.is_action_pressed(&"ui_down"))-int(event.is_action_pressed(&"ui_up"))
	if event.is_action_pressed(&"language"): Words.toggle_locale(persist)
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"options"): _back()
	elif event.is_action_pressed(&"ui_accept") or (event is InputEventKey and event.is_action_pressed(&"slash")): _activate()
	elif x or y: _move(x,y)


func _wheel(direction: int) -> void:
	if screen==Screen.DIARY: _turn(direction,false)
	else: _move(0,direction)


func _process(dt: float) -> void:
	age += dt
	fade = maxf(0.0,fade-dt)
	if not fade: notice = ""
	queue_redraw()


func _text(s: String,x: int,y: int,tint:=CREAM,center:=true) -> void:
	if center: x -= int(font.width(s)*0.5)
	font.write(self,s,x+1,y+1,INK)
	font.write(self,s,x,y,tint)


func _image(id: int) -> Texture2D:
	if not prints.has(id):
		prints[id] = Print.new(320,96,91+id).print_scene(id)
	return prints[id]


func _header(title: String) -> void:
	draw_rect(Rect2(0,0,320,20),SHADE)
	_text(("B" if pad else "ESC")+" "+tr("BACK"),41,4,PALE)
	_text(tr("PAD_LANG" if pad else "KB_LANG")+" "+tr("LANG"),279,4,MINT)
	for x in [105,215]: Rune.star(self,Vector2(x,10),3,GOLD)
	_text(title,160,4,GOLD)


func _lantern() -> void:
	var tint: Color = TONES[selected]
	var x := 40+roundi(sin(age*1.9)*2)
	var y := 68+roundi(cos(age*1.5)*2)
	for r in range(43,22,-4):
		draw_circle(Vector2(x,y),r,Color(tint,0.06))
	draw_rect(Rect2(x-1,0,3,y),INK)
	for sign_y in [-1,1]:
		draw_rect(Rect2(x-6,y+sign_y*28-3,13,7),INK)
		draw_rect(Rect2(x-4,y+sign_y*28-2,9,4),GOLD.darkened(0.3))
	for j in 45:
		var half := 22-int(pow(absf(j-22)/22.0,2.2)*8)
		var yy := y-22+j
		draw_rect(Rect2(x-half-2,yy,half*2+5,1),INK)
		draw_rect(Rect2(x-half,yy,half*2+1,1),tint.darkened(0.51))
		draw_rect(Rect2(x-half+3,yy,half*2-7,1),tint.darkened(0.21))
		draw_rect(Rect2(x-half+6,yy,half*2-14,1),tint)
		if j%4==1: draw_rect(Rect2(x-half,yy,half*2+1,1),Color("642c3b70"))
		for side in [-1,1]: draw_rect(Rect2(x+side*roundi(half*0.57),yy,1,1),Color("5b253785"))
	for sign_y in [-1,1]:
		draw_rect(Rect2(x-15,y+sign_y*23-2,31,5),INK)
		draw_rect(Rect2(x-13,y+sign_y*23-1,27,2),Color("a65339"))
		draw_rect(Rect2(x-8,y+sign_y*23-1,12,1),GOLD)
	for j in 27:
		var half := 13-absi(j-13)
		draw_rect(Rect2(x-half,y-13+j,2*half+1,1),INK)
	_text("0"+str(selected+1),x,y-5,GOLD)
	for j in 5:
		var sway := roundi(sin(age*2+j*0.4)*2)
		draw_rect(Rect2(x-4+2*j+sway,y+32,2,16-j%3*2),tint.darkened(0.12*j))
	draw_rect(Rect2(x-5,y+32,11,3),INK)
	draw_rect(Rect2(x-4,y+32,9,1),GOLD)
	Rune.star(self,Vector2(x-12,y-14),3+roundi(sin(age*3)),CREAM)


func _summary(j: Slots.Journal,b: Book) -> String:
	if j.problem!=OK: return tr("LL_READ")
	if not j.generation: return tr("BK_EMPTY")
	return b.code+"  "+tr(b.place)


func _parts(b: Book) -> String:
	return tr("BK_PARTS") % [b.main,b.sides,b.endings]


func _shelf() -> void:
	_lantern()
	for i in Slots.COUNT:
		var j := slots.lamps[i]
		var b := books[i]
		var y := 23+i*39
		var active := i==selected
		var tint: Color = TONES[i]
		draw_rect(Rect2(77,y+2,237,36),INK)
		draw_rect(Rect2(75,y,237,36),Color("40273bf5") if active else SHADE)
		draw_rect(Rect2(75,y,237,36),tint if active else EDGE,false)
		draw_rect(Rect2(76,y+1,3,34),tint if active else EDGE)
		_text("0"+str(i+1),91,y+4,tint)
		_text(_summary(j,b),105,y+4,tint if active else CREAM,false)
		var sub := tr("BK_HELP") if active else ""
		if j.problem!=OK: sub = tr("LL_REPAIR" if j.problem==ERR_FILE_CORRUPT else "LL_READ")
		elif j.generation: sub = _parts(b)
		if j.recovered: sub = tr("LL_SAVED")
		_text(sub,105,y+20,RED if j.problem else PALE,false)
		if active: Rune.star(self,Vector2(91,y+25),3+roundi(sin(age*4)),tint)
		for k in b.endings: Rune.star(self,Vector2(303-k*8,y+9),2,GOLD)


func _panel() -> void:
	var history := screen==Screen.ARCHIVE
	var b := preview if history else books[selected]
	var j := example if history else slots.lamps[selected]
	var title := tr("BK_OLD") % [archive_index+1,slots.history.size()] if history else tr("BK_ASK" if screen==Screen.STORE else "BK_DEST") % (selected+1)
	draw_rect(Rect2(6,23,308,114),SHADE)
	_text(title,160,29,GOLD)
	draw_rect(SOURCE,Color("1b2941"))
	draw_rect(SOURCE,EDGE,false)
	_text(_summary(j,b),160,51 if history else 55,MINT)
	if j.problem==OK and j.generation: _text(_parts(b),160,68 if history else 78)
	var info := tr("BK_SAFE") if screen==Screen.STORE else tr("BK_CHOOSE")
	if history:
		var unix := String(slots.history[archive_index]).left(10).to_int()
		var date := Time.get_datetime_dict_from_unix_time(unix)
		var stamp := "%04d-%02d-%02d  %02d.%02d.%02d UTC" % [date.year,date.month,date.day,date.hour,date.minute,date.second]
		_text(stamp,160,85,PALE)
		info = tr("BK_TO") % (selected+1)
		_text("<",31,70,GOLD)
		_text(">",289,70,GOLD)
	_text(info,160,113,PALE)


func _commands() -> void:
	var items := choices()
	for i in items.size():
		var r := _button_rect(i,items.size())
		var active := action==i
		var key: String = items[i]
		var tint := RED if key=="BK_PUT" else GOLD
		draw_rect(r,Color("573145") if active else SHADE)
		draw_rect(r,tint if active else EDGE,false)
		var title := key if screen==Screen.COPY else tr(key)
		_text(title,roundi(r.get_center().x),145,tint if active else CREAM)
	var help := tr("BK_BROWSE" if screen==Screen.ARCHIVE else "BK_NAV")
	if screen in [Screen.STORE,Screen.COPY]: help = tr("BK_LAMP") % (selected+1)
	var tip := help+"   "+tr("PAD_ACCEPT" if pad else "KB_ACCEPT")+" "+tr("CONFIRM")
	if notice: tip = tr(notice)
	draw_rect(Rect2(0,162,320,18),SHADE)
	_text(tip,160,165,MINT if notice else PALE)


func _book() -> void:
	var pages := books[selected].pages
	var id := pages[page]
	draw_rect(Rect2(0,0,320,180),INK)
	draw_texture(_image(Book.landscape(id)),Vector2.ZERO)
	for i in 9:
		var p := Vector2(12+i*36+roundi(sin(age+i)*5),68-int(age*7+i*31)%46)
		Rune.star(self,p,1+roundi(sin(age*2+i)),GOLD)
	_header(tr("BK_LOG"))
	var caption := Book.label(id)+"  "+tr(Book.PLACES[id])
	draw_rect(Rect2(7,70,font.width(caption)+14,17),SHADE)
	_text(caption,14,73,CREAM,false)
	draw_rect(Rect2(256,70,57,17),SHADE)
	_text("%02d / %02d" % [page+1,pages.size()],284,73,GOLD)
	draw_rect(Rect2(9,97,301,1),EDGE)
	for i in pages.size():
		var x := _page_x(i)
		draw_rect(Rect2(x-1,96,3,3),MINT if pages[i]>=28 else PALE)
		if i==page: Rune.star(self,Vector2(x,97),4,GOLD)
	draw_rect(Rect2(6,104,308,51),Color("21213a"))
	draw_rect(Rect2(6,104,308,1),EDGE)
	draw_texture(face.portrait("PIP",int(age*60)),Vector2(9,107))
	var lang := int(TranslationServer.get_locale()=="en")
	var lines: PackedStringArray = Text.PAGES[id][lang].split("|")
	_text(lines[0],180,114,CREAM)
	_text(lines[1],180,133,CREAM)
	_text("< "+tr("BK_BEFORE"),31,162,GOLD)
	_text(tr("BK_PAGE"),160,162,PALE)
	_text(tr("BK_AFTER")+" >",289,162,GOLD)


func _draw() -> void:
	if leaving or not slots: return
	if screen==Screen.DIARY:
		_book()
		return
	draw_texture_rect(_image(0),Rect2(-68,-12,640,192),false)
	draw_rect(Rect2(0,0,320,180),Color("0d123265"))
	_header(tr("BK_TITLE"))
	if screen==Screen.SHELF: _shelf()
	else: _panel()
	_commands()
