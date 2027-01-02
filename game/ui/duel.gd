extends Node2D
const Words = preload("res://ui/words.gd")
const Type = preload("res://ui/pixel_type.gd")
const Knight = preload("res://combat/swordsman.gd")
const Warden = preload("res://actors/warden/warden.gd")
const Rune = preload("res://art/resonance.gd")
signal leave_trial
const ROWS := ["RESUME", "SHAKE", "SOUND", "ASSIST", "DRILL", "LANG", "DEBUG", "RETRY", "HOME"]
const ADVENTURE := ["RESUME", "SHAKE", "SOUND", "ASSIST", "BUILD", "LANG", "DEBUG", "HOME"]
var rows := ROWS
var listing := false
var heal_left := 0
var healed := 0
const FAMILY_INK := [Color("6ceaff"),Color("ffcc69"),Color("ff8066")]
var weave_flash := 0
var weave_family := 0
var sets := false
const BAR := ["MOVE", "JUMP", "CUT", "DASH", "COUNTER", "MENU"]
const ACTIONS := [&"move_right", &"jump", &"slash", &"evade", &"counter", &"options"]
const Bindings = preload("res://run/bindings.gd")
const OPTIONS_RECT := Rect2(84, 27, 152, 135)
const INK := Color("080f22ed")
const IVORY := Color("fff4ce")
const GOLD := Color("f8b458")
const MINT := Color("79f3dd")
const RED := Color("fa6a51")
const SETTINGS := "user://m2.cfg"
var font := Type.new()
var pad := false
var arena
var selected := 0
var _pointer: StringName
var _config := ConfigFile.new()
var persist := true
var nav := preload("res://ui/navigation.gd").new()
## Player, first enemy and relay partner. A handoff never swaps the bars.
var loss := [0,0,0]
var linger := [0,0,0]


func reset_bars() -> void:
	loss.fill(0)
	linger.fill(0)


func damage(actor: Node2D, prior: int) -> void:
	var slot:=0 if actor==arena.hero else 1
	if slot and arena.relay and actor==arena.relay.units[1]: slot=2
	loss[slot]=maxi(loss[slot],prior)
	linger[slot]=13


func advance_bars() -> void:
	for i in 3:
		if linger[i]>0: linger[i]-=1
		else: loss[i]=maxi(0,loss[i]-maxi(1,ceili(loss[i]*0.06)))


func _trail(slot: int, x: int, pixels: int, hp: int, full: int, right:=false) -> void:
	if loss[slot]<=hp: return
	var size:=ceili(float(pixels)*mini(loss[slot],full)/full)
	var start:=x+pixels-size if right else x
	draw_rect(Rect2(start,19,size,5),IVORY if linger[slot]>9 else GOLD)


func setup(parent: Node2D) -> void:
	arena = parent
	if not Bindings.installed:
		Bindings.install("user://bindings" if persist else "")
	if parent.in_adventure():
		rows = ADVENTURE
		if parent.encounter.spec.has("trial"):
			rows = ["RESUME","SHAKE","SOUND","ASSIST","LANG","DEBUG","ET_LEAVE"]
		elif parent.encounter.spec.get("lesson",false):
			rows = ["RESUME","SHAKE","SOUND","ASSIST","LANG","DEBUG","HOME"]
	Words.install(persist)
	if persist and FileAccess.file_exists(SETTINGS) and _config.load(SETTINGS) == OK:
		var prefs := Words.preferences(_config)
		arena.shake = prefs.shake
		arena.sound.volume = prefs.sound
		arena.assist = prefs.assist
	Input.joy_connection_changed.connect(_connection)


func _connection(_device: int, connected: bool) -> void:
	if not connected and Input.get_connected_joypads().is_empty():
		pad = false
		arena.set_paused(true)


func _option(key: String, direction := 1) -> void:
	match key:
		"MENU":
			selected = 0
			arena.set_paused(not arena.paused)
		"RESUME": arena.set_paused(false)
		"RETRY": arena.restart()
		"BUILD":
			listing = true
			sets = false
		"ET_LEAVE":
			_release()
			leave_trial.emit()
		"HOME":
			_release()
			get_tree().change_scene_to_file("res://levels/front.tscn")
		"DEBUG": arena.debug = not arena.debug
		"ASSIST":
			arena.assist = not arena.assist
			arena._notice(&"ASSIST", 52)
		"DRILL": arena.cycle_drill()
		"SHAKE": arena.shake = posmod(arena.shake + direction, 3)
		"SOUND":
			arena.sound.stop()
			arena.sound.volume = posmod(arena.sound.volume + direction, 3)
			arena.sound.play("swipe")
		"LANG": TranslationServer.set_locale("en" if TranslationServer.get_locale() == "zh_CN" else "zh_CN")
	if persist and key in ["SHAKE", "SOUND", "LANG", "ASSIST"]:
		_config.set_value("duel", "assist", arena.assist)
		_config.set_value("duel", "shake", arena.shake)
		_config.set_value("duel", "sound", arena.sound.volume)
		_config.set_value("duel", "lang", TranslationServer.get_locale())
		if _config.save(SETTINGS) != OK:
			push_warning("Could not save sparring preferences")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release()


func _release() -> void:
	if not _pointer.is_empty():
		Input.action_release(_pointer)
		_pointer = &""


func _exit_tree() -> void:
	_release()


func heal(amount: int) -> void:
	heal_left = 52
	healed = amount


func _click(point: Vector2) -> void:
	var x := 5
	var gap := bar_gap()
	for i in BAR.size():
		var w := _width(BAR[i])
		if Rect2(x, 161, w, 19).has_point(point):
			if BAR[i] != "MENU" and (arena.fighter.health <= 0 or arena.foe.health <= 0):
				return
			if BAR[i] == "COUNTER":
				arena.request_counter()
			elif BAR[i] == "MENU":
				_option(BAR[i])
			else:
				_pointer = &"move_left" if i == 0 and point.x < x + 12 else ACTIONS[i]
				Input.action_press(_pointer)
				arena.fighter.press(_pointer)
			return
		x += w + gap


func handle(event: InputEvent) -> bool:
	if listing:
		if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
			if arena.field and (event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"ui_left") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
				sets = not sets
			else:
				listing = false
		return true
	if arena.paused and not nav.accepts(event):
		return true
	if event is InputEventMouseMotion:
		if arena.paused and _inside(event.position):
			selected = int((event.position.y - OPTIONS_RECT.position.y) / 15)
		return false
	if event is InputEventMouseButton:
		pad = false
		if not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_release()
		if arena.paused:
			if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _inside(event.position):
				_option(rows[int((event.position.y - OPTIONS_RECT.position.y) / 15)])
			return true
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if not arena.debug and Rect2(6, 34, 85, 20).has_point(event.position):
				arena.request_counter()
				return true
			if not arena.in_adventure() and arena.foe.state == Warden.Mode.WATCH and Rect2(227, 34, 87, 20).has_point(event.position):
				arena.cycle_drill()
				return true
		if event.button_index == MOUSE_BUTTON_LEFT and event.position.y >= 161:
			if event.pressed:
				_click(event.position)
			return true
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.3):
		pad = true
	elif event is InputEventKey and event.pressed:
		pad = false
	if event.is_action_pressed(&"options"):
		_release()
		_option("MENU")
		return true
	if event.is_action_pressed(&"language"):
		_option("LANG")
	if event.is_action_pressed(&"assist"):
		_option("ASSIST")
	if event is InputEventKey and event.is_action_pressed(&"debug_panel"):
		_option("DEBUG")
	if event.is_action_pressed(&"shake"):
		_option("SHAKE")
	if event.is_action_pressed(&"sound"):
		_option("SOUND")
	if arena.paused:
		if event.is_action_pressed(&"ui_down"):
			selected = (selected + 1) % rows.size()
		elif event.is_action_pressed(&"ui_up"):
			selected = posmod(selected - 1, rows.size())
		elif event.is_action_pressed(&"ui_accept"):
			_option(rows[selected])
		elif event.is_action_pressed(&"ui_cancel"):
			_option("RESUME")
		elif selected in [1, 2] and (event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right")):
			_option(rows[selected], -1 if event.is_action_pressed(&"ui_left") else 1)
		return true
	return false


func _label(s: String, x: int, y: int, col := IVORY) -> void:
	font.write(self, s, x, y, col)


func _inside(point: Vector2) -> bool:
	return OPTIONS_RECT.has_point(point) and point.y < 27 + 15 * rows.size()


func _center(s: String, x: int, y: int, col := IVORY) -> void:
	_label(s, x - int(font.width(s) / 2.0), y, col)


func _key(action: String) -> String:
	var i := BAR.find(action)
	if i >= 0 and i <= 4:
		var custom := Bindings.label(&"move" if i == 0 else ACTIONS[i],pad)
		if not custom.is_empty():
			return custom
	if action == "JUMP" and not pad and _compact_hints():
		return tr("KB_SPACE")
	return tr(("PAD_" if pad else "KB_") + action)


func _compact_hints() -> bool:
	for cmd in [&"move",&"slash",&"evade",&"counter"]:
		if not Bindings.label(cmd,false).is_empty():
			return true
	return false


func _width(action: String) -> int:
	return font.width(_key(action)) + 9 + font.width(tr(action))


func bar_gap() -> int:
	var w := 0
	for action in BAR:
		w += _width(action)
	return floori((310 - w) / 5.0)


func _bar() -> void:
	draw_rect(Rect2(0, 161, 320, 19), INK)
	var gap := bar_gap()
	var x := 5
	for action in BAR:
		var key := _key(action)
		var w := font.width(key) + 6
		var key_ink := MINT if action == "DASH" else GOLD
		if action == "COUNTER":
			key_ink = IVORY if arena.fighter.stored else Color("8295a4")
		draw_rect(Rect2(x, 166, w, 11), key_ink.darkened(0.54))
		draw_rect(Rect2(x, 164, w, 11), key_ink)
		draw_rect(Rect2(x + 1, 164, w - 2, 1), key_ink.lightened(0.4))
		_label(key, x + 3, 164, INK)
		_label(tr(action), x + w + 3, 165, IVORY)
		x += _width(action) + gap


func _life(right: bool, health: int, full: int) -> void:
	var edge := 311 if right else 9
	var x := 191 if right else 9
	var tint := RED if right else MINT
	var name_text := tr("FOE" if right else "HERO")
	if right and arena.encounter:
		name_text = tr("ENEMY_" + str(arena.encounter.spec.style))
		if arena.foe.keeper:
			name_text = tr("BOSS_NAME")
	var hp := tr("HP") % health
	var side := -1 if right else 1
	var tail := edge + side * 120
	for j in 5:
		var cut := 4 - j
		draw_rect(Rect2(x - 4 + cut, 3 + j, 128 - cut * 2, 24 - j * 2), INK)
	for i in 2:
		var px := tail + side * (i + 1)
		draw_rect(Rect2(px, 8 + i, 1, 7 - 2 * i), Color("966037"))
	draw_rect(Rect2(x + 3, 3, 114, 1), Color("85603f"))
	draw_rect(Rect2(edge + (0 if right else -2), 9, 2, 6), GOLD)
	_label(name_text, edge - font.width(name_text) if right else edge, 6)
	_label(hp, x if right else x + 120 - font.width(hp), 6, tint)
	draw_rect(Rect2(x, 19, 120, 5), Color("3d253c"))
	_trail(1 if right else 0,x,120,health,full,right)
	var w := ceili(120.0 * health / full)
	var start := edge - w if right else edge
	draw_rect(Rect2(start, 19, w, 5), Color("b32a41") if right else Color("158d88"))
	draw_rect(Rect2(start, 19, w, 3), tint)
	draw_rect(Rect2(start, 19, w, 1), tint.lightened(0.65))
	for i in range(1, 5):
		draw_rect(Rect2(x + 24 * i, 19, 1, 5), INK)
	if right and arena.foe.is_boss():
		var phase: int = arena.foe.phase
		var grade := GOLD if phase == 1 else Rune.VIOLET
		Rune.star(self,Vector2(251,21),3,grade)
		for n in 2:
			draw_rect(Rect2(251+n*30,27,28,2),grade if n < phase else Color("403149"))


func _pair_life() -> void:
	# The two strips never change places. Gold marks the only foe that can
	# attack, both here and above the matching actor in the arena.
	draw_rect(Rect2(187,3,128,25),INK)
	for i in 2:
		var actor: Warden = arena.relay.units[i]
		var active: bool = actor == arena.foe and actor.health > 0
		var x := 190 + 63*i
		var ink := GOLD if active else Color("8ea5c3") if actor.health else Color("586077")
		var name_text := tr("PAIR_"+str(actor.pattern.style))
		_label(name_text,x,6,ink)
		var hp := str(actor.health)
		_label(hp,x+59-font.width(hp),6,IVORY if actor.health else ink)
		draw_rect(Rect2(x,19,59,5),Color("452839"))
		_trail(i+1,x,59,actor.health,actor.rules.foe_hp)
		var fill := ceili(59.0*actor.health/actor.rules.foe_hp)
		draw_rect(Rect2(x,19,fill,5),RED if active else Color("aa5260"))
		draw_rect(Rect2(x,19,fill,1),ink)
		if active:
			draw_rect(Rect2(x,26,59,1),ink)
			if actor.state not in [Warden.Mode.WATCH,Warden.Mode.TELL,Warden.Mode.LUNGE,Warden.Mode.STUN]:
				draw_set_transform(-arena.get_node("Camera").offset)
				var at := actor.position - Vector2(0,47 + roundi(arena.relay.flash * 0.35))
				for s in [-1,1]:
					var tip := at+Vector2(s*4,-3)
					draw_line(at,tip,INK,4)
					draw_line(at,tip,GOLD,2)
				draw_set_transform(Vector2.ZERO)


func _panel() -> void:
	draw_rect(Rect2(0, 0, 320, 180), Color("060b19af"))
	if listing and sets:
		_sets()
		return
	if listing:
		draw_rect(Rect2(12, 14, 296, 152), INK)
		_center(tr("BUILD"),160,21,GOLD)
		var spec: Dictionary = arena.encounter.spec
		if spec.items.is_empty():
			_center(tr("NO_RELICS"),160,68,IVORY)
		for i in spec.items.size():
			var suffix := str(spec.items[i])
			_label(tr("R" + suffix),18,39+i*17,GOLD)
			_label(tr("D" + suffix),83,39+i*17,IVORY)
		if arena.field:
			_center(tr("PAD_ACCEPT" if pad else "KB_ACCEPT")+"  "+tr("TO_SETS"),160,147,MINT)
		elif spec.get("story",false):
			_center(tr("O"+str(spec.oath)),160,147,MINT)
		else:
			_center(tr(["PULSE","HUNGER","STORM","SILENCE"][spec.sigil]),160,147,MINT)
		return
	draw_rect(Rect2(78, 9, 164, 162), GOLD)
	draw_rect(Rect2(79, 10, 162, 160), Color("0c192e"))
	_center(tr("MENU"), 160, 12, GOLD)
	for i in rows.size():
		var key: String = rows[i]
		var y := 29 + i * 15
		if selected == i:
			draw_rect(Rect2(84, y - 2, 152, 15), Color("294456"))
			draw_rect(Rect2(84, y - 2, 2, 15), GOLD)
		_label(tr(key), 94, y, GOLD if selected == i else IVORY)
		var value := ""
		if key in ["SHAKE", "SOUND"]:
			var amount: int = arena.shake if key == "SHAKE" else arena.sound.volume
			value = str(amount) if amount else tr("OFF")
		elif key == "DEBUG":
			value = tr("ON" if arena.debug else "OFF")
		elif key == "ASSIST":
			value = tr("ON" if arena.assist else "OFF")
		elif key == "DRILL":
			value = tr("ISLE"+str(arena.theme_index)) if arena.practice_pair else tr(Warden.Drill.keys()[arena.foe.drill])
		if not value.is_empty():
			_label(value, 219 - font.width(value), y, MINT)


func _debug() -> void:
	var f: Knight = arena.fighter
	var w: Warden = arena.foe
	var inv := f.invulnerability_left()
	draw_rect(Rect2(5, 36, 151, 52), INK)
	_label(tr("TECH") % [Engine.get_frames_per_second(), inv, arena.freeze], 9, 37)
	_label(tr("TIMING") % [mini(f.frame, 999), f.index + 1 if f.mode == Knight.Mode.CUT else 0, f.cooldown], 9, 49)
	_label(tr("DAMAGE") % [arena.total, arena.dps()], 9, 61)
	var gold := maxi(0, w.technique.tell_ticks - w.frame) if w.gold() else 0
	_label(tr("TIMING_M3") % [gold, arena.perfects, arena.counters], 9, 73, MINT)
	draw_set_transform(-arena.get_node("Camera").offset)
	for rect in [f.hurt_box(), w.hurt_box()]:
		draw_rect(rect, MINT, false, 1)
	if arena.relay and arena.relay.reserve.health:
		draw_rect(arena.relay.reserve.hurt_box(), MINT, false, 1)
	for rect in [f.hit_box(), w.hit_box()]:
		if rect.has_area():
			draw_rect(rect, Color("ff553852"))
			draw_rect(rect, RED, false, 1)
	draw_set_transform(Vector2.ZERO)


func _imprint(f: Knight) -> void:
	var skill := f.stored
	var ink := Color("8b9eaf")
	if skill:
		ink = Rune.color_for(skill)
	var label := tr(skill.label() if skill else &"SLOT")
	var w := font.width(label)
	var key := _key("COUNTER")
	var hint := font.width(key) + 11 if skill else 0
	draw_rect(Rect2(6, 34, 30 + w + hint, 20), INK)
	Rune.seal(self, Vector2(17, 44), skill, ink)
	_label(label, 31, 39, ink)
	if skill:
		draw_rect(Rect2(35 + w, 39, hint - 5, 11), ink)
		_label(key, 38 + w, 39, INK)
		draw_rect(Rect2(8, 53, 26 + w + hint, 1), ink)
	if arena.in_adventure():
		var primed: int = arena.encounter.charms.primed()
		if heal_left or primed >= 0:
			var buff := tr("HP_GAIN") % healed if heal_left else tr("R"+str(primed))
			draw_rect(Rect2(5,56,12+font.width(buff),15),INK)
			_label(buff,11,58,MINT)
	elif arena.foe.state == Warden.Mode.WATCH:
		var mode := tr("ISLE"+str(arena.theme_index)) if arena.practice_pair else tr(Warden.Drill.keys()[arena.foe.drill])
		var tab := _key("DRILL")
		var left := 304 - font.width(mode) - font.width(tab)
		draw_rect(Rect2(left - 5, 34, 319 - left, 20), INK)
		_label(tab, left, 39, GOLD)
		_label(mode, 309 - font.width(mode), 39, IVORY)


func _feedback() -> void:
	var line := ""
	var ink := GOLD
	if arena.foe.gold() and arena.fighter.can_evade_within(arena.foe.technique.tell_ticks - arena.foe.frame) and arena.foe.danger().intersects(arena.fighter.hurt_box()):
		line = tr("NOW") % _key("DASH")
	elif arena.foe.state == Warden.Mode.CROWN:
		ink = Rune.VIOLET
		line = tr("TIDE_PHASE" if arena.field else "CROWN")
	elif arena.message_ticks > 0:
		line = tr(arena.message)
		if arena.message == &"PERFECT":
			line = line % _key("COUNTER")
		if arena.message == &"CASTING":
			line = line % tr(arena.last_move)
		if arena.message == &"ASSIST":
			line += " " + tr("ON" if arena.assist else "OFF")
		if arena.message in [&"PERFECT", &"COUNTER_HIT", &"CASTING"]:
			ink = MINT
	elif arena.foe.state == Warden.Mode.WATCH:
		line = tr("STARTER") % [_key("CUT"), _key("DASH")] if arena.encounter else tr("TEACH") % _key("DASH")
	if line.is_empty():
		return
	var half := int(font.width(line) / 2.0) + 9
	var y := 76 if arena.foe.state == Warden.Mode.WATCH else 40
	if arena.foe.state == Warden.Mode.WATCH and arena.relay:
		line = tr("RELAY_HINT")
		half = int(font.width(line) / 2.0) + 9
	elif arena.foe.state == Warden.Mode.WATCH and arena.field and arena.encounter.spec.style >= 3:
		line = tr("TIDE_HINT"+str(arena.encounter.spec.style))
		half = int(font.width(line) / 2.0) + 9
	elif arena.foe.state == Warden.Mode.WATCH and arena.foe.keeper:
		line = tr("BOSS_HINT")
		half = int(font.width(line) / 2.0) + 9
	draw_rect(Rect2(160 - half, y - 4, 2 * half + 1, 19), INK)
	_center(line, 160, y, ink)
	for side in [-1, 1]:
		Rune.star(self, Vector2(160 + side * half, y + 5), 3, ink)


func _telegraph() -> void:
	var w: Warden = arena.foe
	if w.state != Warden.Mode.TELL:
		return
	var area := w.danger()
	draw_set_transform(-arena.get_node("Camera").offset)
	var ink := GOLD if w.gold() else Rune.VIOLET if w.technique.pillar() else RED
	for sign_x in [-1, 1]:
		var x := roundi(clampf(area.position.x if sign_x < 0 else area.end.x, 5, 314))
		for j in 4:
			var near: int = x - sign_x * j
			draw_rect(Rect2(near - 1, 138 + j, 3, 7 - j), INK)
		for j in 4:
			draw_rect(Rect2(x - sign_x * j, 139 + j, 1, 5 - j), ink)
	draw_rect(Rect2(area.position.x, 145, area.size.x, 1), INK)
	for x in range(int(area.position.x), int(area.end.x), 4):
		draw_rect(Rect2(x, 145, 2, 1), ink)
	# Timing ticks meet at the locked impact point as the gold window opens.
	var middle:=clampi(roundi(area.get_center().x),14,306)
	var span:=clampi(roundi(area.size.x*0.45),8,42)
	var warning:=maxi(1,w.technique.tell_ticks-w.rules.perfect_ticks)
	var gap:=roundi(span*clampf(1.0-float(w.frame)/warning,0,1))
	for side in [-1,1]:
		var px:=clampi(middle+side*gap,4,315)
		draw_rect(Rect2(px-2,143,5,4),INK)
		draw_rect(Rect2(px-1,144,3,2),ink)
	if w.gold(): Rune.star(self,Vector2(middle,145),4,GOLD)
	draw_set_transform(Vector2.ZERO)


func _footwork(f: Knight) -> void:
	if f.health<=0 or arena.foe.health<=0 or not f.cooldown: return
	var x:=clampi(roundi(arena.hero.position.x-arena.get_node("Camera").offset.x),14,306)
	var ready:=clampi(10-floori(10.0*f.cooldown/f.rules.recharge),0,10)
	draw_rect(Rect2(x-12,150,25,5),INK)
	for side in [-1,1]:
		draw_rect(Rect2(x+(1 if side>0 else -10),152,10,1),Color("534562"))
		draw_rect(Rect2(x+(1 if side>0 else -ready),151,ready,2),MINT)
	if f.dash_queue: Rune.star(self,Vector2(x,152),2,IVORY)


func _lamps() -> void:
	for i in 2:
		var x:=144+32*i
		var lit: bool=i<arena.lamps
		draw_rect(Rect2(x-5,24,11,9),INK)
		draw_rect(Rect2(x-3,25,7,6),GOLD if lit else Color("504357"))
		draw_rect(Rect2(x-1,26,3,4),IVORY if lit else INK)
		draw_rect(Rect2(x,31,1,2),GOLD if lit else INK)


func _draw() -> void:
	if not arena:
		return
	var f: Knight = arena.fighter
	_telegraph()
	_life(false, f.health, f.rules.max_hp)
	if arena.relay:
		_pair_life()
	else:
		_life(true, arena.foe.health, f.rules.foe_hp)
	draw_rect(Rect2(9, 27, 58, 3), INK)
	var w := roundi(58 * (1.0 - float(f.cooldown) / f.rules.recharge))
	draw_rect(Rect2(9, 27, w, 2), GOLD if f.cooldown else MINT)
	draw_rect(Rect2(135, 7, 50, 18), INK)
	if arena.in_adventure():
		var title := tr("LL_GATE") if arena.encounter.spec.get("lesson",false) else tr("RUN_FOES") % (arena.encounter.spec.stage + 1)
		var trial: bool = arena.encounter.spec.has("trial")
		if trial:
			var n: int = arena.encounter.spec.trial
			title = "%d / 5" % n if n else tr("ET_SOLO")
			var elapsed: int = arena.encounter.spec.elapsed + arena.spar_ticks
			draw_rect(Rect2(135,3,50,25),INK)
			_center("%.2fS" % (elapsed/60.0),160,15,MINT)
		elif arena.encounter.spec.has("count"):
			title = "%d / %d" % [arena.encounter.spec.stage + 1,arena.encounter.spec.count]
		_center(title, 160, 4 if trial else 10, GOLD)
		if not arena.paused:
			heal_left = maxi(0,heal_left-1)
	else:
		_center(tr("SCORE") % mini(999, arena.wins), 160, 10, GOLD)
	_bar()
	if not arena.debug:
		_footwork(f)
		if arena.encounter and arena.encounter.guarded: _lamps()
		_imprint(f)
		if arena.field:
			_tide_hud()
		if f.health > 0 and arena.foe.health > 0:
			_feedback()
	if arena.streak > 1 and arena.streak_left > 0:
		var combo := tr("CHAIN") % arena.streak
		draw_rect(Rect2(309 - font.width(combo) - 6, 32, font.width(combo) + 9, 17), INK)
		_label(combo, 309 - font.width(combo), 35, GOLD)
	if f.health == 0 or arena.foe.health == 0:
		draw_rect(Rect2(119, 51, 82, 23), INK)
		_center(tr("LOSE" if f.health == 0 else "WIN"), 160, 57, GOLD)
	if arena.debug:
		_debug()
	if arena.paused:
		_panel()


func _sets() -> void:
	draw_rect(Rect2(6,4,308,172),INK)
	var weave = arena.encounter.charms.weave
	for group in 3:
		var n: int = weave.counts_by_family[group]
		var y := 10 + group*47
		var col: Color = FAMILY_INK[group]
		draw_rect(Rect2(18,y+5,284,1),Color(col,0.36))
		draw_rect(Rect2(98,y-2,124,15),INK)
		_center(tr("FAM"+str(group))+"  "+str(n)+"/4",160,y,col)
		for step in [2,4]:
			var row: String = tr("SET"+str(group)+str(step))
			_center(str(step)+"  "+row,160,y+step*7,IVORY if n >= step else Color("91a4b9"))
	_center(tr("PAD_DASH" if pad else "KB_MENU")+"  "+tr("BACK"),160,156,GOLD)


func _tide_hud() -> void:
	var weave = arena.encounter.charms.weave
	# Secondary feedback stays below the borrowed move, away from the gold cue.
	var line := ""
	var ink := MINT
	if weave_flash > 0:
		if not arena.paused:
			weave_flash -= 1
		line = tr("FAM"+str(weave_family))
		ink = FAMILY_INK[weave_family]
	elif weave.reprisal:
		line = tr("REVENGE")
		ink = FAMILY_INK[2]
	else:
		for i in 3:
			if weave.primed(i):
				line = tr("PRIME"+str(i))
				ink = FAMILY_INK[i]
				break
	if not line.is_empty():
		draw_rect(Rect2(5,73,12+font.width(line),15),INK)
		_label(line,11,75,ink)
	if arena.field.ready_charge:
		var label := tr("FIELD_FULL")
		draw_rect(Rect2(303-font.width(label),54,12+font.width(label),15),INK)
		_label(label,309-font.width(label),56,MINT)
	for i in 3:
		for j in 4:
			var col: Color = FAMILY_INK[i] if j < weave.counts_by_family[i] else Color("35415a")
			draw_rect(Rect2(74+i*19+j*4,27,3,3),col)
