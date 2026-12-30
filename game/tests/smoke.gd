extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/smoke.gd.
## A graphical run can add -- --capture to save nearest-neighbor screenshots in user://.
const Scene = preload("res://levels/cinderwood.tscn")
const Hero = preload("res://actors/player/player.gd")
const Words = preload("res://ui/words.gd")
var level
var hero
var failures := 0
var checks := 0
var capture := false


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func tick(count := 1) -> void:
	for i in count:
		await physics_frame


func snapshot(label: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		check(img.get_size() == Vector2i(320, 180), "logical viewport at " + label)
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
		check(img.save_png("user://" + label + ".png") == OK, "save " + label)


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func button(index: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func stick(value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	level = Scene.instantiate()
	root.add_child(level)
	hero = level.hero
	await tick(4)
	print("Scene ready (ms since engine initialization): ", Time.get_ticks_msec())
	check(hero.state == Hero.State.IDLE and hero.is_on_floor(), "spawn grounded")
	check(root.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT, "viewport mode")
	check(root.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_INTEGER, "integer scaling")
	check(Engine.physics_ticks_per_second == 60, "60 Hz")
	await snapshot("entry")
	await _ui()
	await _input()
	await _pointer()
	await _jumps()
	await _world()
	print("M1: %d checks / %d failures" % [checks, failures])
	if capture:
		print("Screenshots: ", OS.get_user_data_dir())
	quit(1 if failures else 0)


func _ui() -> void:
	var ui = level.hud
	for pair in Words.STRINGS.values():
		for label in pair:
			for ch in label.replace("%d", "0123456789-").replace("%s", ""):
				check(ui.font.glyphs.has(ch), "font coverage " + ch)
	for locale in ["zh_CN", "en"]:
		TranslationServer.set_locale(locale)
		for is_pad in [false, true]:
			ui.pad = is_pad
			var w := 0
			for action in ui.CONTROLS:
				w += ui.control_width(action)
			check(w <= 284, "HUD clearances %s / pad=%s" % [locale, is_pad])
			check(ui.font.width(ui.tr("GOAL")) < 260, "goal banner")
	TranslationServer.set_locale("zh_CN")
	key(KEY_F2, true)
	key(KEY_F3, true)
	await tick(3)
	check(ui.debug and ui.tr("JUMP") == "JUMP", "F2, F3, English")
	await snapshot("debug")
	key(KEY_F2, false)
	key(KEY_F3, false)
	button(JOY_BUTTON_BACK, true)
	button(JOY_BUTTON_START, true)
	await tick(3)
	check(not ui.debug and ui.tr("JUMP") == "跳跃" and ui.pad, "Back, Start, Chinese")
	button(JOY_BUTTON_BACK, false)
	button(JOY_BUTTON_START, false)


func _input() -> void:
	key(KEY_A, true)
	await tick(12)
	check(hero.velocity.x == -95 and hero.state == Hero.State.RUN, "A run")
	key(KEY_A, false)
	await tick(6)
	check(hero.velocity.x == 0, "stop within 6 ticks")
	key(KEY_RIGHT, true)
	await tick(10)
	check(hero.velocity.x > 0, "right arrow")
	key(KEY_RIGHT, false)
	await tick(6)
	stick(0.15)
	await tick(5)
	check(is_zero_approx(hero.velocity.x), "deadzone")
	stick(0.70)
	await tick(10)
	check(hero.velocity.x > 0 and hero.velocity.x < 95, "analog motion")
	stick(0)
	button(JOY_BUTTON_DPAD_LEFT, true)
	await tick(13)
	check(hero.velocity.x == -95, "pad left")
	button(JOY_BUTTON_DPAD_LEFT, false)
	button(JOY_BUTTON_A, true)
	await tick(4)
	check(hero.state == Hero.State.RISE, "pad jump")
	button(JOY_BUTTON_A, false)
	button(JOY_BUTTON_Y, true)
	await tick(3)
	check(hero.position.distance_to(level.START) < 1, "pad reset")
	button(JOY_BUTTON_Y, false)
	await snapshot("pad")


func mouse(x: int, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = Vector2(x, 170)
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	root.push_input(event, true)
	Input.flush_buffered_events()


func _pointer() -> void:
	key(KEY_R, true)
	await tick(2)
	key(KEY_R, false)
	mouse(25, true)
	await tick(9)
	check(hero.velocity.x == 95, "mouse movement")
	mouse(25, false)
	await tick(6)
	check(hero.velocity.x == 0, "mouse release")
	mouse(84, true)
	await tick(3)
	check(hero.state == Hero.State.RISE, "mouse jump")
	mouse(84, false)
	mouse(165, true)
	await tick(3)
	mouse(165, false)
	check(hero.position.distance_to(level.START) < 1, "mouse retry")
	mouse(220, true)
	await tick(3)
	mouse(220, false)
	check(level.hud.tr("MOVE") == "MOVE", "mouse language switch")
	TranslationServer.set_locale("zh_CN")
	level.hud.queue_redraw()


func _jump_height(hold: int) -> float:
	level.restart()
	await tick(3)
	var start: float = hero.position.y
	var top := start
	key(KEY_SPACE, true)
	for i in 47:
		if i == hold:
			key(KEY_SPACE, false)
		await tick()
		top = minf(top, hero.position.y)
	check(hero.is_on_floor(), "land after jump")
	return start - top


func _jumps() -> void:
	var short := await _jump_height(3)
	var high := await _jump_height(26)
	print("Height: tap %.2f px, hold %.2f px" % [short, high])
	check(short > 8 and short < 23 and high > 39 and high < 44, "variable jump")
	key(KEY_SPACE, true)
	await tick(10)
	key(KEY_SPACE, false)
	await tick(1)
	key(KEY_SPACE, true)
	await tick(2)
	check(hero.velocity.y > -100, "no double jump")
	key(KEY_SPACE, false)
	for delay in [5, 6, 7]:
		hero.reset_at(Vector2(140, 142))
		await tick(3)
		key(KEY_D, true)
		await tick(1)
		for i in 14:
			if not hero.is_on_floor():
				break
			await tick()
		key(KEY_D, false)
		check(not hero.is_on_floor(), "walk off ledge")
		await tick(delay - 1)
		key(KEY_SPACE, true)
		await tick()
		check((hero.velocity.y < 0) == (delay <= 6), "grace tick %d" % delay)
		key(KEY_SPACE, false)
		await tick(2)
	for drop in [12, 20, 26]:
		hero.reset_at(Vector2(60, 142 - drop))
		hero.velocity.y = 200
		key(KEY_SPACE, true)
		await tick(9)
		check((hero.velocity.y < 0) == (drop <= 20), "buffer at drop %d" % drop)
		key(KEY_SPACE, false)
		await tick(2)


func _world() -> void:
	level.restart()
	key(KEY_LEFT, true)
	await tick(66)
	check(absf(hero.position.x - 15.0) < 0.2, "left boundary")
	key(KEY_LEFT, false)
	hero.reset_at(Vector2(241, 160))
	await tick(27)
	check(level.falls == 1 and hero.position.distance_to(level.START) < 1, "void reset")
	key(KEY_R, true)
	await tick(3)
	key(KEY_R, false)
	check(level.falls == 0 and not level.finished, "keyboard retry")
	key(KEY_D, true)
	var jumps := 0
	var landed := 0
	var max_step := 0.0
	for t in 660:
		if jumps < level.LEDGES.size() - 1:
			var ledge: Rect2i = level.LEDGES[jumps]
			if hero.is_on_floor() and hero.position.x >= ledge.end.x - 10:
				key(KEY_SPACE, true)
				jumps += 1
		if hero.velocity.y > 0 and Input.is_action_pressed(&"jump"):
			key(KEY_SPACE, false)
		var previous: float = level.camera.position.x
		await tick()
		max_step = maxf(max_step, absf(level.camera.position.x - previous))
		if hero.is_on_floor() and absf(hero.position.y - level.LEDGES[jumps].position.y) < 1:
			landed = jumps
		if t == 193:
			await snapshot("trail")
		if level.falls > 0 or level.finished:
			break
	key(KEY_SPACE, false)
	print("Route: ", jumps, " jumps / last platform ", landed + 1, " / x=", hero.position.x)
	check(jumps == 8 and landed == 8 and level.finished and level.falls == 0, "route to bell")
	check(max_step <= 3.0, "smooth tracking")
	await snapshot("arrival")
	await tick(46)
	check(absf(hero.position.x - (level.WIDTH - 15.0)) < 0.2, "right boundary")
	check(level.camera.position.x == level.WIDTH - 160, "camera clamp")
	key(KEY_D, false)
	await snapshot("shrine")
	level.restart()
	await tick(3)
	check(not level.hud.complete and level.camera.position.x == 160, "camera and bell reset")
