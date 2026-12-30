extends Node2D
## Menu navigation is fixed so remapping a combat action cannot lock the player out.
const Bindings = preload("res://run/bindings.gd")
const Words = preload("res://ui/words.gd")
const PixelType = preload("res://ui/pixel_type.gd")
const Navigation = preload("res://ui/navigation.gd")
const Rune = preload("res://art/resonance.gd")
const NAMES := ["GO_LEFT", "GO_RIGHT", "JUMP", "CUT", "DASH", "COUNTER"]
const HEADERS := ["KEYBOARD", "MOUSE", "GAMEPAD"]
const BUTTONS := ["RESET_KEYS", "PREFS", "BACK"]
const PREFS := ["SOUND", "SHAKE", "ASSIST", "LANGUAGE", "BACK"]
const PANEL := Color("0b1328f5")
const SHADOW := Color("060c1dec")
const LINE := Color("43516a")
const IVORY := Color("fff7db")
const GOLD := Color("ffc358")
const ICE := Color("85f3df")
const FOCUS := Color("463048")
var font := PixelType.new()
var nav := Navigation.new()
var config_path := Words.SETTINGS
var cfg := ConfigFile.new()
var row := 2
var col := 0
var pad := false
var prefs := false
var capturing := false
var resetting := false
var confirm := false
var notice := ""
var notice_time := 0.0
var leaving := false


func _ready() -> void:
	Words.install()
	if not Bindings.installed:
		Bindings.install()
	if not config_path.is_empty() and FileAccess.file_exists(config_path):
		if cfg.load(config_path) != OK:
			cfg.clear()
			_note("SAVE_FAILED")
	for option in ["sound", "shake"]:
		var value = cfg.get_value("duel", option, 1)
		cfg.set_value("duel", option, clampi(value, 0, 2) if value is int else 1)
	var assist = cfg.get_value("duel", "assist", true)
	cfg.set_value("duel", "assist", assist if assist is bool else true)
	$Sound.volume = cfg.get_value("duel", "sound")
	pad = not Input.get_connected_joypads().is_empty()
	col = Bindings.Device.PAD if pad else Bindings.Device.KEYBOARD
	Input.joy_connection_changed.connect(_connection)
	if Bindings.problem != OK:
		_note("SAVE_FAILED")
	elif Bindings.recovered:
		_note("RESTORED")


func _note(key: String) -> void:
	notice = key
	notice_time = 2.0
	queue_redraw()


func _process(dt: float) -> void:
	if notice_time > 0.0:
		notice_time -= dt
		if notice_time <= 0:
			notice = ""
			queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_cancel_pending()


func _cancel_pending() -> void:
	capturing = false
	resetting = false
	confirm = false
	notice = ""
	nav = Navigation.new()
	queue_redraw()


func _connection(_device: int, connected: bool) -> void:
	if not connected:
		pad = not Input.get_connected_joypads().is_empty()
		_cancel_pending()
		_note("PAD_LOST")


func _save_options() -> Error:
	if config_path.is_empty():
		return OK
	var tmp := config_path + ".tmp"
	var err := cfg.save(tmp)
	if err != OK:
		return err
	return DirAccess.rename_absolute(tmp, config_path)


func _adjust(index: int, delta: int) -> void:
	var name_key: String = ["sound", "shake", "assist", "lang"][index]
	var old = cfg.get_value("duel", name_key, TranslationServer.get_locale())
	var value
	match name_key:
		"sound", "shake": value = posmod(int(old) + delta, 3)
		"assist": value = not old
		"lang": value = "en" if TranslationServer.get_locale() == "zh_CN" else "zh_CN"
	cfg.set_value("duel", name_key, value)
	if _save_options() != OK:
		cfg.set_value("duel", name_key, old)
		_note("SAVE_FAILED")
		return
	if name_key == "lang":
		TranslationServer.set_locale(value)
	elif name_key == "sound":
		$Sound.stop()
		$Sound.volume = value
	$Sound.play("cue")
	_note("BIND_SAVED")


func _back() -> void:
	if resetting or capturing:
		_cancel_pending()
	elif prefs:
		prefs = false
		_select(NAMES.size(), 1)
	else:
		leaving = true
		get_tree().change_scene_to_file("res://levels/front.tscn")


func _select(y: int, x: int) -> void:
	if row == y and col == x:
		return
	row = y
	col = x
	notice = ""
	$Sound.play("cue", 0.9)
	queue_redraw()


func _navigate(dx: int, dy: int) -> void:
	if resetting:
		confirm = not confirm
		queue_redraw()
		return
	if prefs:
		if dy:
			_select(posmod(row + dy, PREFS.size()), 0)
		elif dx and row < PREFS.size() - 1:
			_adjust(row, dx)
		return
	var y := posmod(row + dy, NAMES.size() + 1)
	var x := posmod(col + dx, BUTTONS.size())
	if y < NAMES.size() and not Bindings.editable(y, x):
		x = 0
	_select(y, x)


func _activate() -> void:
	notice = ""
	if resetting:
		if confirm:
			_note(Bindings.reset())
		resetting = false
		confirm = false
	elif prefs:
		if row == PREFS.size() - 1:
			_back()
		else:
			_adjust(row, 1)
	elif row < NAMES.size():
		capturing = true
		$Sound.play("release")
	else:
		match col:
			0:
				resetting = true
				confirm = false
			1:
				prefs = true
				_select(0, 0)
			2: _back()
	queue_redraw()


func _capture(event: InputEvent) -> void:
	if event.is_action_pressed(&"options") or (col != Bindings.Device.PAD and event.is_action_pressed(&"ui_cancel")):
		_cancel_pending()
		return
	var status := Bindings.bind(Bindings.ACTIONS[row], col, event)
	if status not in ["BIND_DENIED", "BIND_FIXED"]:
		capturing = false
		$Sound.play("capture")
	_note(status)


func _rect(y: int, x: int) -> Rect2:
	if resetting:
		return Rect2(72 + x * 92, 91, 84, 19)
	if prefs:
		return Rect2(53, 34 + y * 23, 214, 20)
	if y == NAMES.size():
		return Rect2(23 + x * 92, 132, 90, 18)
	return Rect2(105 + x * 64, 39 + y * 15, 62, 14)


func _point(at: Vector2, click: bool) -> void:
	if resetting:
		for x in 2:
			if _rect(0, x).has_point(at):
				confirm = x == 1
				queue_redraw()
				if click:
					_activate()
				return
		return
	for y in (PREFS.size() if prefs else NAMES.size() + 1):
		for x in (1 if prefs else HEADERS.size()):
			if not _rect(y, x).has_point(at):
				continue
			if not prefs and y < NAMES.size() and not Bindings.editable(y, x):
				if click:
					_note("BIND_FIXED")
				return
			_select(y, x)
			if click:
				if prefs and y < PREFS.size() - 1 and at.x < 160:
					_adjust(y, -1)
				else:
					_activate()
			return


func _input(event: InputEvent) -> void:
	if leaving or event.is_echo():
		return
	if capturing:
		if event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
			_capture(event)
		return
	if not nav.accepts(event):
		return
	var using_pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if using_pad != pad:
		pad = using_pad
		queue_redraw()
	if event is InputEventMouse:
		if event is InputEventMouseMotion:
			_point(event.position, false)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_point(event.position, true)
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"options"):
		_back()
	elif event.is_action_pressed(&"ui_accept"):
		_activate()
	elif not resetting and event.is_action_pressed(&"language"):
		_adjust(3, 1)
	else:
		var dx := int(event.is_action_pressed(&"ui_right")) - int(event.is_action_pressed(&"ui_left"))
		var dy := int(event.is_action_pressed(&"ui_down")) - int(event.is_action_pressed(&"ui_up"))
		if dx or dy:
			_navigate(dx, dy)


func _center(label: String, x: int, y: int, ink: Color) -> void:
	font.write(self, label, x - int(font.width(label) / 2.0), y, ink)


func _button(box: Rect2, label: String, active: bool, ink := IVORY) -> void:
	draw_rect(box, FOCUS if active else SHADOW)
	if active:
		draw_rect(box, GOLD, false, 1)
	var center := box.get_center()
	_center(label, int(center.x), int(center.y) - 5, GOLD if active else ink)


func _grid() -> void:
	_center(tr("KEYS"), 62, 24, ICE)
	for x in HEADERS.size():
		_center(tr(HEADERS[x]), 136 + x * 64, 24, ICE)
	for y in NAMES.size():
		if row == y:
			draw_rect(Rect2(23, 39 + y * 15, 80, 14), FOCUS)
			draw_rect(Rect2(23, 39 + y * 15, 2, 14), GOLD)
		_center(tr(NAMES[y]), 62, 41 + y * 15, GOLD if row == y else IVORY)
		for x in HEADERS.size():
			var active := row == y and col == x
			var label := Bindings.display(y, x)
			if capturing and active:
				label = "---"
			_button(_rect(y, x), label, active, IVORY if Bindings.editable(y, x) else LINE)
	for x in BUTTONS.size():
		_button(_rect(NAMES.size(), x), tr(BUTTONS[x]), row == NAMES.size() and col == x, ICE)


func _options() -> void:
	for i in PREFS.size():
		var box := _rect(i, 0)
		if i == PREFS.size() - 1:
			_button(box, tr(PREFS[i]), row == i, ICE)
			continue
		var value := ""
		if i < 2:
			var n: int = cfg.get_value("duel", "sound" if i == 0 else "shake")
			value = str(n) if n else tr("OFF")
		elif i == 2:
			value = tr("ON" if cfg.get_value("duel", "assist") else "OFF")
		else:
			value = Words.STRINGS.LANG[1 if TranslationServer.get_locale() == "zh_CN" else 0]
		_button(box, "", row == i)
		var y := int(box.position.y) + 5
		_center(tr(PREFS[i]), 115, y, IVORY)
		_center(value, 213, y, ICE)
		for side in [-1, 1]:
			for j in 4:
				draw_rect(Rect2(160 + side * (99 - j), y + 5 - j, 1, 1 + 2 * j), GOLD if row == i else LINE)


func _hint() -> String:
	if not notice.is_empty():
		return notice
	if capturing:
		return "BIND_WAIT_PAD" if col == Bindings.Device.PAD else "BIND_WAIT"
	if prefs:
		return "PREF_NAV"
	return "BIND_PAD" if pad else "BIND_NAV"


func _draw() -> void:
	draw_rect(Rect2(0, 0, 320, 180), Color("06091b88"))
	draw_rect(Rect2(16, 2, 288, 153), PANEL)
	draw_rect(Rect2(16, 2, 288, 153), LINE, false, 1)
	for side in [-1, 1]:
		draw_rect(Rect2(160 + side * 94 - 38, 13, 76, 1), LINE)
		Rune.star(self, Vector2(160 + side * 56, 13), 3, GOLD)
	_center(tr("PREFS" if prefs else "CONTROLS"), 160, 8, GOLD)
	if prefs:
		_options()
	else:
		_grid()
	draw_rect(Rect2(0, 158, 320, 22), SHADOW)
	_center(tr(_hint()), 160, 164, ICE if notice.is_empty() else GOLD)
	if resetting:
		draw_rect(Rect2(0, 0, 320, 180), Color("020718af"))
		draw_rect(Rect2(58, 55, 204, 67), PANEL)
		draw_rect(Rect2(58, 55, 204, 67), GOLD, false, 1)
		_center(tr("BIND_DEFAULT"), 160, 66, IVORY)
		_button(_rect(0, 0), tr("BACK"), not confirm)
		_button(_rect(0, 1), tr("CONFIRM"), confirm)
