extends "res://tests/combat.gd"
## Temporary profile, independent of the player's live keyboard and settings files.
const Bindings = preload("res://run/bindings.gd")
const Controls = preload("res://levels/controls.tscn")
const K := Bindings.Device.KEYBOARD
const M := Bindings.Device.MOUSE
const P := Bindings.Device.PAD
var prefix := "user://qa-keys-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]


func _key_event(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


func _mouse_event(index: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = index
	e.pressed = true
	return e


func _pad_event(index: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = index
	e.pressed = true
	return e


func _pad(index: JoyButton) -> void:
	button(index, true)
	button(index, false)


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	Words.install(false)
	check(Bindings.install(prefix) == OK, "clean settings profile")
	_maps()
	_storage()
	_compact_hints()
	level = Controls.instantiate()
	level.config_path = prefix + ".cfg"
	root.add_child(level)
	await tick(6)
	await _grid()
	await _preferences()
	_widths()
	check(completed == 6, "all controls test groups returned")
	level.get_node("Sound").stop()
	OS.delay_msec(120)
	check(Bindings.reset() == "BIND_SAVED", "remove temporary bindings")
	check(DirAccess.remove_absolute(level.config_path) == OK, "remove temporary preferences")
	Bindings.install("")
	print("Controls: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _maps() -> void:
	for action in Bindings.ACTIONS:
		for pad in [false, true]:
			check(Bindings.label(action, pad).is_empty(), "use stock label by default")
	check(Bindings.bind(&"slash", K, _key_event(KEY_K)) == "BIND_CONFLICT", "swap keyboard conflict")
	check(Bindings.label(&"slash", false) == "K" and Bindings.label(&"evade", false) == "J", "swapped labels")
	key(KEY_J, true)
	check(Input.is_action_pressed(&"evade") and not Input.is_action_pressed(&"slash"), "remapped live action")
	key(KEY_J, false)
	check(_key_event(KEY_SHIFT).is_action_pressed(&"evade"), "fallback dodge stays live")
	check(Bindings.bind(&"move_left", K, _key_event(KEY_W)) == "BIND_SAVED", "move left remap")
	check(Bindings.label(&"move", false) == "W D", "combined movement label")
	check(_key_event(KEY_LEFT).is_action_pressed(&"move_left"), "fallback arrow stays live")
	check(_pad_event(JOY_BUTTON_DPAD_LEFT).is_action_pressed(&"move_left"), "fallback D-pad stays live")
	check(Bindings.bind(&"counter", M, _mouse_event(MOUSE_BUTTON_RIGHT)) == "BIND_CONFLICT", "swap mouse buttons")
	check(_mouse_event(MOUSE_BUTTON_MIDDLE).is_action_pressed(&"evade"), "mouse swap changes both actions")
	check(Bindings.label(&"counter", false) == "M2", "show alternate mouse hint")
	check(Bindings.bind(&"jump", M, _mouse_event(MOUSE_BUTTON_XBUTTON1)) == "BIND_SAVED", "side button")
	check(_mouse_event(MOUSE_BUTTON_XBUTTON1).is_action_pressed(&"jump"), "side button live")
	check(Bindings.bind(&"evade", P, _pad_event(JOY_BUTTON_A)) == "BIND_CONFLICT", "swap pad buttons")
	check(_pad_event(JOY_BUTTON_A).is_action_pressed(&"evade"), "pad swap live")
	check(_pad_event(JOY_BUTTON_A).is_action_pressed(&"ui_accept"), "fixed menu accept survives")
	check(_pad_event(JOY_BUTTON_B).is_action_pressed(&"ui_cancel"), "fixed menu cancel survives")
	check(Bindings.label(&"jump", true) == "B", "pad label")
	for code in [KEY_ENTER, KEY_ESCAPE, KEY_SHIFT, KEY_TAB, KEY_R, KEY_M, KEY_F2, KEY_LEFT]:
		check(Bindings.bind(&"slash", K, _key_event(code)) == "BIND_FIXED", "reserved keyboard")
	for code in [JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_START, JOY_BUTTON_BACK]:
		check(Bindings.bind(&"counter", P, _pad_event(code)) == "BIND_FIXED", "reserved pad")
	check(Bindings.bind(&"move_left", P, _pad_event(JOY_BUTTON_X)) == "BIND_FIXED", "preserve movement")
	check(Bindings.bind(&"jump", M, _key_event(KEY_U)) == "BIND_DENIED", "require selected device")
	completed += 1


func _storage() -> void:
	Bindings.install("")
	check(_key_event(KEY_J).is_action_pressed(&"slash"), "separate empty profile")
	check(Bindings.install(prefix) == OK and _key_event(KEY_J).is_action_pressed(&"evade"), "reload mappings")
	check(Bindings.label(&"jump", true) == "B", "restore pad label")
	check(DirAccess.make_dir_absolute(prefix + ".tmp") == OK, "block save")
	check(Bindings.bind(&"slash", K, _key_event(KEY_U)) == "SAVE_FAILED", "write failure reported")
	check(_key_event(KEY_K).is_action_pressed(&"slash"), "write failure preserves old map")
	check(DirAccess.remove_absolute(prefix + ".tmp") == OK, "unblock save")
	var bad := Bindings.DEFAULTS.duplicate(true)
	bad[K][0] = KEY_D
	var fixture := Bindings.Store.new(prefix)
	check(fixture.write({"version": 1, "codes": bad}) == OK, "invalid duplicate fixture")
	check(Bindings.install(prefix) == OK and Bindings.recovered, "damaged schema recovers from backup")
	check(Bindings.reset() == "BIND_SAVED", "clear both binding generations")
	check(Bindings.install(prefix) == OK and _key_event(KEY_K).is_action_pressed(&"evade"), "reset survives reload")
	check(not _mouse_event(MOUSE_BUTTON_XBUTTON1).is_action_pressed(&"jump"), "no residual side button")
	completed += 1


func _compact_hints() -> void:
	var arena := Duel.instantiate()
	var hud := arena.get_node("Interface/HUD")
	Bindings.bind(&"move_left", K, _key_event(KEY_SPACE))
	Bindings.bind(&"slash", M, _mouse_event(MOUSE_BUTTON_XBUTTON1))
	Bindings.bind(&"evade", M, _mouse_event(MOUSE_BUTTON_XBUTTON2))
	Bindings.bind(&"counter", M, _mouse_event(MOUSE_BUTTON_LEFT))
	Bindings.bind(&"jump", P, _pad_event(JOY_BUTTON_LEFT_STICK))
	Bindings.bind(&"slash", P, _pad_event(JOY_BUTTON_RIGHT_STICK))
	check(Bindings.label(&"move", false) == "SP D", "longest keyboard move label")
	for language in ["zh_CN", "en"]:
		TranslationServer.set_locale(language)
		for is_pad in [true, false]:
			hud.pad = is_pad
			check(hud.bar_gap() > 0, "remapped action bar fits")
			check(hud._key("CUT") == ("RS" if is_pad else "M4"), "HUD tracks custom attack")
			var line: String = hud.tr("PERFECT") % hud._key("COUNTER")
			check(hud.font.width(line) <= 118, "remapped prompt fits")
	TranslationServer.set_locale("zh_CN")
	arena.free()
	Bindings.reset()
	completed += 1


func _grid() -> void:
	level._select(2, 0)
	await snapshot("controls-grid")
	tap(KEY_ENTER)
	check(level.capturing, "capture mode")
	tap(KEY_R)
	check(level.capturing and level.notice == "BIND_FIXED", "reserved key keeps capture open")
	tap(KEY_U)
	check(not level.capturing and Bindings.label(&"jump", false) == "U", "keyboard remap")
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)
	check(not level.capturing and Bindings.label(&"jump", false) == "U", "cancel leaves map alone")
	click(MOUSE_BUTTON_LEFT, level._rect(3, M).get_center())
	click(MOUSE_BUTTON_RIGHT, Vector2(18, 12))
	check(not level.capturing and level.notice == "BIND_CONFLICT", "mouse remap from grid")
	click(MOUSE_BUTTON_LEFT, level._rect(5, P).get_center())
	_pad(JOY_BUTTON_RIGHT_STICK)
	check(not level.capturing and Bindings.label(&"counter", true) == "RS", "pad remap from grid")
	_pad(JOY_BUTTON_A)
	check(level.capturing, "pad opens capture")
	level._connection(0, false)
	check(not level.capturing and level.notice == "PAD_LOST", "disconnect ends capture")
	tap(KEY_ENTER)
	level._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not level.capturing, "focus loss ends capture")
	click(MOUSE_BUTTON_LEFT, level._rect(6, 0).get_center())
	check(level.resetting and not level.confirm, "reset requires explicit confirmation")
	await tick(2)
	await snapshot("controls-reset")
	tap(KEY_ESCAPE)
	check(not level.resetting and Bindings.label(&"jump", false) == "U", "cancel reset")
	tap(KEY_ENTER)
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(not level.resetting and Bindings.label(&"jump", false).is_empty(), "confirm reset")
	completed += 1


func _preferences() -> void:
	click(MOUSE_BUTTON_LEFT, level._rect(6, 1).get_center())
	check(level.prefs and level.row == 0, "preferences open")
	tap(KEY_LEFT)
	check(level.get_node("Sound").volume == 0, "mute")
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await tick(2)
	await snapshot("controls-options")
	var cfg := ConfigFile.new()
	check(cfg.load(level.config_path) == OK, "read back preference file")
	check(cfg.get_value("duel","sound") == 0 and cfg.get_value("duel","shake") == 2, "sound and shake saved")
	check(not cfg.get_value("duel","assist") and cfg.get_value("duel","lang") == "en", "assist and language saved")
	tap(KEY_ESCAPE)
	check(not level.prefs, "return to grid")
	await tick(2)
	await snapshot("controls-en")
	completed += 1


func _widths() -> void:
	for locale in ["zh_CN", "en"]:
		TranslationServer.set_locale(locale)
		for key in ["BIND_NAV", "BIND_PAD", "BIND_WAIT", "BIND_WAIT_PAD", "BIND_CONFLICT",
				"BIND_FIXED", "BIND_SAVED", "BIND_DENIED", "PAD_LOST", "PREF_NAV", "SAVE_FAILED"]:
			check(Words.STRINGS.has(key) and level.font.width(level.tr(key)) <= 312, "hint width " + key)
		for key in level.HEADERS:
			check(Words.STRINGS.has(key) and level.font.width(level.tr(key)) <= 60, "column width " + key)
		for key in level.BUTTONS:
			check(Words.STRINGS.has(key) and level.font.width(level.tr(key)) <= 86, "button width " + key)
		check(level.font.width(level.tr("BIND_DEFAULT")) <= 194, "reset dialog width")
	completed += 1
