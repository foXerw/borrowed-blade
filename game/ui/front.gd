extends Node2D
const Words = preload("res://ui/words.gd")
const PixelType = preload("res://ui/pixel_type.gd")
const Navigation = preload("res://ui/navigation.gd")
const Rune = preload("res://art/resonance.gd")
const Duel = preload("res://levels/sparring.tscn")
const WOOD := "res://levels/cinderwood.tscn"
const ITEMS := ["STORY", "TIDE", "EXPLORE", "PRACTICE", "TRIALS", "RECORDS", "CONTROLS", "EXIT"]
const Bindings = preload("res://run/bindings.gd")
const ARENAS := ["ARENA_0", "ARENA_1", "ARENA_2", "ARENA_3", "RELAY", "STAGE", "BACK"]
const NIGHT := Color("080d20ef")
const GOLD := Color("ffc358")
const ICE := Color("88f9e6")
const IVORY := Color("fff7d4")
const CX := 228
const LANG_BUTTON := Rect2(263, 159, 55, 20)
var font := PixelType.new()
var nav := Navigation.new()
var pad := false
var persist := true
var selected := 0
var picking := false
var elapsed := 0.0
var leaving := false


func _ready() -> void:
	Words.install()
	$Court.set_theme_index(0)
	if not Bindings.installed:
		Bindings.install("user://bindings" if persist else "")
	$Sound.volume = Words.preferences().sound
	pad = not Input.get_connected_joypads().is_empty()


func _process(dt: float) -> void:
	elapsed += dt
	queue_redraw()


func _rows() -> Array:
	return ARENAS if picking else ITEMS


func _row_y(index: int) -> int:
	return 55 + _height() * index


func _height() -> int:
	return 14 if picking else 13


func _select(index: int) -> void:
	if selected != index:
		selected = index
		$Sound.play("cue", 0.85 + index*0.06)
		if picking:
			if _rows()[index] == "RELAY":
				$Court.set_tide_region(0)
			else:
				$Court.set_theme_index(index if index < 4 else 0)
		elif ITEMS[index] == "TIDE":
			$Court.set_tide_region(0)
		else:
			$Court.set_theme_index(0)


func _back() -> void:
	selected = ITEMS.find("PRACTICE") if picking else ITEMS.size() - 1
	picking = false
	$Court.set_theme_index(0)


func _activate() -> void:
	match _rows()[selected]:
		"STORY":
			leaving = true
			get_tree().change_scene_to_file("res://levels/lamp_shelf.tscn")
		"TIDE", "EXPLORE", "RECORDS":
			preload("res://run/expedition.gd").at_sea = _rows()[selected] == "TIDE"
			preload("res://run/expedition.gd").records = _rows()[selected] == "RECORDS"
			leaving = true
			get_tree().change_scene_to_file("res://levels/expedition.tscn")
		"PRACTICE":
			picking = true
			$Court.set_theme_index(0)
			selected = 0
			$Sound.play("release")
		"TRIALS":
			leaving = true
			get_tree().change_scene_to_file("res://levels/trials.tscn")
		"BACK": _back()
		"EXIT": get_tree().quit()
		"CONTROLS":
			leaving = true
			get_tree().change_scene_to_file("res://levels/controls.tscn")
		"STAGE":
			leaving = true
			get_tree().change_scene_to_file(WOOD)
		"RELAY":
			preload("res://levels/sparring.gd").next_relay = true
			leaving = true
			get_tree().change_scene_to_packed(Duel)
		_:
			preload("res://levels/sparring.gd").next_theme = selected
			leaving = true
			get_tree().change_scene_to_packed(Duel)


func _input(event: InputEvent) -> void:
	if leaving or not nav.accepts(event):
		return
	if event is InputEventMouse or event is InputEventKey:
		pad = false
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		pad = true
	if event is InputEventMouse:
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if click and LANG_BUTTON.has_point(event.position):
			Words.toggle_locale(persist)
		for i in _rows().size():
			if Rect2(CX-67, _row_y(i), 134, _height()).has_point(event.position):
				_select(i)
				if click:
					_activate()
				return
	elif event.is_action_pressed(&"language"):
		Words.toggle_locale(persist)
	elif event.is_action_pressed(&"ui_down"):
		_select((selected + 1) % _rows().size())
	elif event.is_action_pressed(&"ui_up"):
		_select(posmod(selected - 1, _rows().size()))
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"options"):
		_back()
	elif event.is_action_pressed(&"ui_accept") or (event is InputEventKey and event.is_action_pressed(&"slash")):
		_activate()


func _center(s: String, x: int, y: int, ink: Color) -> void:
	var left := x - int(font.width(s) * 0.5)
	font.write(self, s, left + 1, y + 1, NIGHT)
	font.write(self, s, left, y, ink)


func _logo() -> void:
	var title := tr("TITLE")
	var x := CX - font.width(title)
	var y := 14
	for d in [Vector2(-2,0),Vector2(-1,3),Vector2(1,4),Vector2(0,-1),Vector2(2,0),Vector2(0,2),Vector2.ZERO]:
		draw_set_transform(Vector2(x,y)+d,0,Vector2(2,2))
		font.write(self,title,0,0,Color("88312c") if d == Vector2(0,2) else NIGHT)
		if d == Vector2.ZERO:
			font.write(self,title,0,0,IVORY)
			var left := 0
			for ch in title:
				var tex: Texture2D = font.glyphs[ch]
				for i in range(5,11):
					draw_texture_rect_region(tex,Rect2(left,i,tex.get_width(),1),Rect2(0,i,tex.get_width(),1),IVORY.lerp(Color("ffa635"),(i-4)/6.0))
				left += tex.get_width()+1
	draw_set_transform(Vector2.ZERO)
	for sign_x in [-1,1]:
		draw_rect(Rect2(CX+sign_x*62-12,47,24,1),GOLD)
		Rune.star(self,Vector2(CX + sign_x*50,47),2,GOLD)
	draw_rect(Rect2(CX-46,40,92,15),Color("080d20bf"))
	_center(tr("SUBTITLE"),CX,42,IVORY)
	Rune.star(self,Vector2(CX+59,14),2+roundi(sin(elapsed*2)*2),IVORY)


func _draw() -> void:
	_logo()
	var items := _rows()
	for i in items.size():
		var y := _row_y(i)
		var active := selected == i
		var c := GOLD if active else Color("475876")
		var back := Color("352134f5") if active else NIGHT
		var height := _height()
		draw_rect(Rect2(CX-64, y+1, 128, height),back)
		for s in [-1,1]:
			for j in int(height/2.0):
				draw_rect(Rect2(CX+s*(64+j), y+1+j, 1, height-2*j),back)
			draw_rect(Rect2(CX-64,y+1 if s == -1 else y+height,128,1),c.darkened(0.3))
			if items[i] in ["STORY","RELAY","TRIALS"]:
				draw_rect(Rect2(CX+s*62-1,y+3,2,height-4),ICE)
			if active:
				Rune.star(self,Vector2(CX+s*(56+roundi(2*sin(5*elapsed))),y+9),3,GOLD)
		_center(tr("CHIME_LOG" if items[i] == "RECORDS" else items[i]),CX,y+2,GOLD if active else IVORY)
	draw_rect(Rect2(145,160,170,17), NIGHT)
	_center(tr("PAD_ACCEPT" if pad else "KB_ACCEPT") + "  " + tr("CONFIRM"), 190, 163, IVORY)
	_center(tr("PAD_LANG" if pad else "KB_LANG") + " " + tr("LANG"), 288, 163, ICE)
