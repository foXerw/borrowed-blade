extends SceneTree
## End-to-end routes with actual movement input, platform contacts and no warps.
const Scene = preload("res://levels/pilgrimage.tscn")
const Layout = preload("res://art/path_layout.gd")
const Words = preload("res://ui/words.gd")
const Bindings = preload("res://run/bindings.gd")
var level
var checks := 0
var failures := 0
var results: Array[int] = []
var cancelled := 0
var capture := false


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + detail)


func _start(value: int, region: int, target := 0, gift := 0) -> void:
	results.clear()
	cancelled = 0
	level = Scene.instantiate()
	level.layout_seed = value
	level.region = region
	level.target_mask = target
	level.gift = gift
	level.completed.connect(func(stars: int): results.append(stars))
	level.abandoned.connect(func(): cancelled += 1)
	root.add_child(level)
	level.sound.volume = 0
	for i in 4:
		await physics_frame


func _stop() -> void:
	level.sound.stop()
	level.queue_free()
	await process_frame
	await process_frame


func _input_event(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _press(code: Key, pad: JoyButton, pressed: bool, gamepad: bool) -> void:
	if gamepad:
		var button := InputEventJoypadButton.new()
		button.button_index = pad
		button.pressed = pressed
		_input_event(button)
	else:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = pressed
		_input_event(key)


func _mouse(index: MouseButton, x: int, y: int, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.position = Vector2(x, y)
	click.button_index = index
	click.pressed = pressed
	root.push_input(click, true)
	Input.flush_buffered_events()


func _snapshot(label: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		check(img.get_size() == Vector2i(320, 180), "viewport: " + label)
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
		check(img.save_png("user://" + label + ".png") == OK, "save " + label)


func _layouts() -> void:
	var orders := {}
	for seed_value in 36:
		var a := Layout.new(seed_value, seed_value % 3)
		var b := Layout.new(seed_value, seed_value % 3)
		orders[str(a.forks)] = true
		check(a.floors == b.floors and a.platforms == b.platforms and a.stars == b.stars, "seed stability")
		check(a.stars.size() == 3 and a.floors.size() >= 4, "three forks")
		for i in a.floors.size() - 1:
			var gap := a.floors[i + 1].position.x - a.floors[i].end.x
			check(gap >= 20 and gap <= 34, "lower gap")
		for lamp in a.beacons:
			var supported := false
			for rect in a.floors:
				if lamp.x >= rect.position.x + 15 and lamp.x < rect.end.x - 15:
					supported = true
			check(supported, "beacon on safe ground")
	check(orders.size() > 12, "layout variety")


func _takeoffs(route: int) -> Array[int]:
	var points: Array[int] = []
	var path: Layout = level.layout
	var step_index := 0
	var floor_index := 0
	for i in path.forks.size():
		var fork: Dictionary = Layout.FORKS[path.forks[i]]
		if route & (1 << i):
			points.append(path.platforms[step_index].position.x - 32)
			for j in fork.steps.size():
				points.append(path.platforms[step_index + j].end.x - 8)
		else:
			for j in fork.gaps.size():
				points.append(path.floors[floor_index + j].end.x - 11)
		step_index += fork.steps.size()
		floor_index += fork.gaps.size()
	return points


func _route(value: int, region: int, route: int, gamepad: bool, target := 0, gift := 0) -> void:
	await _start(value, region, target, gift)
	var path: Layout = level.layout
	var hero = level.hero
	var points := _takeoffs(route)
	var expected: Array[bool] = []
	var success := target > 0 and route == target
	for i in 3:
		expected.append((route & (1 << i)) != 0)
		check(level.hud.target_status(i) == 0, "no precompleted targets")
	var next := 0
	var jumping := false
	var took_route := ""
	var label := "seed=%d region=%d route=%d target=%d pad=%s forks=%s" % [value, region, route, target, gamepad, path.forks]
	_press(KEY_D, JOY_BUTTON_DPAD_RIGHT, true, gamepad)
	for t in 760:
		if jumping and hero.velocity.y >= 0:
			_press(KEY_SPACE, JOY_BUTTON_A, false, gamepad)
			jumping = false
		if next < points.size() and hero.is_on_floor() and hero.position.x >= points[next]:
			_press(KEY_SPACE, JOY_BUTTON_A, true, gamepad)
			took_route += str(hero.position.round())
			jumping = true
			next += 1
		await physics_frame
		if t == 88 and route == 7 and not target:
			await _snapshot("trail-region-" + str(region))
		if target == 5 and t == 228:
			await _snapshot("trail-contract")
		if t == 570 and target and DisplayServer.get_name() == "headless":
			# Exercise only the two arrival sounds on the dummy audio driver.
			level.sound.volume = 1
		if level.falls or level.finished:
			break
	_press(KEY_D, JOY_BUTTON_DPAD_RIGHT, false, gamepad)
	_press(KEY_SPACE, JOY_BUTTON_A, false, gamepad)
	if target == 5 and success:
		await _snapshot("trail-contract-arrival")
	for i in 39:
		await physics_frame
	check(level.finished and level.falls == 0, "bell reached: " + label + " " + took_route)
	check(results == [expected.count(true)] and cancelled == 0, "single settlement: " + label + " actual=" + str(results))
	check(level.collected == expected, "exact pickup positions " + label)
	check(level.matched == success, "position-sensitive contract " + label)
	if target > 0:
		for i in 3:
			var correct := ((route ^ target) & (1 << i)) == 0
			check(level.hud.target_status(i) == (1 if correct else -1), "target feedback " + label)
		if DisplayServer.get_name() == "headless":
			var second = level.sound.voices[1].stream
			check(second == (level.sound.sounds["cue"] if success else null), "success chime " + label)
	check(next == points.size(), "all jumps executed")
	check(level.hud.pad == gamepad, "correct input prompts")
	check(level.camera.position.x == Layout.WIDTH - 160, "camera ends at shrine")
	await _stop()


func _recovery() -> void:
	await _start(410, 1, 5, 0)
	var points := _takeoffs(7)
	var next := 0
	var jumping := false
	_press(KEY_D, JOY_BUTTON_DPAD_RIGHT, true, false)
	for i in 420:
		if jumping and level.hero.velocity.y >= 0:
			_press(KEY_SPACE, JOY_BUTTON_A, false, false)
			jumping = false
		if next < points.size() and points[next] < Layout.SPAN and level.hero.is_on_floor() and level.hero.position.x >= points[next]:
			_press(KEY_SPACE, JOY_BUTTON_A, true, false)
			jumping = true
			next += 1
		await physics_frame
		if level.falls:
			break
	_press(KEY_D, JOY_BUTTON_DPAD_RIGHT, false, false)
	_press(KEY_SPACE, JOY_BUTTON_A, false, false)
	check(level.falls == 1 and level.beacon > 0, "nearby beacon")
	check(level.hero.position.distance_to(level.layout.beacons[level.beacon]) < 1, "recovery point")
	check(level.collected == [true, false, false], "star retained after pit")
	check(level.hud.target_status(0) == 1, "target progress retained")
	for i in 16:
		await physics_frame
	check(level.hero.is_on_floor(), "playable within 16 ticks")
	_press(KEY_ESCAPE, JOY_BUTTON_START, true, false)
	_press(KEY_ESCAPE, JOY_BUTTON_START, false, false)
	_press(KEY_ESCAPE, JOY_BUTTON_START, true, true)
	_press(KEY_ESCAPE, JOY_BUTTON_START, false, true)
	await physics_frame
	check(cancelled == 1 and results.is_empty(), "single abandon")
	await _stop()


func _controls() -> void:
	await _start(10, 2)
	_mouse(MOUSE_BUTTON_LEFT, 295, 95, true)
	for i in 12:
		await physics_frame
	check(level.hero.velocity.x == 95, "mouse follow")
	_mouse(MOUSE_BUTTON_RIGHT, 295, 95, true)
	for i in 5:
		await physics_frame
	check(level.hero.velocity.y < 0, "mouse jump")
	_mouse(MOUSE_BUTTON_RIGHT, 295, 95, false)
	_mouse(MOUSE_BUTTON_LEFT, 295, 95, false)
	_mouse(MOUSE_BUTTON_LEFT, 255, 170, true)
	_mouse(MOUSE_BUTTON_LEFT, 255, 170, false)
	check(cancelled == 1, "mouse leave")
	await _stop()
	await _start(9, 0)
	_press(KEY_ESCAPE, JOY_BUTTON_START, true, true)
	_press(KEY_ESCAPE, JOY_BUTTON_START, false, true)
	check(cancelled == 1, "start leaves")
	await _stop()


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	Words.install()
	TranslationServer.set_locale("en")
	_layouts()
	for i in 5:
		await _route(32 + i, i % 3, 7, i % 2 == 0)
		await _route(32 + i, i % 3, 0, i % 2 != 0)
	await _contracts()
	await _recovery()
	await _controls()
	await _bindings()
	print("Pilgrimage: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _contracts() -> void:
	var font = preload("res://ui/pixel_type.gd").new()
	var widths := {"PATH_TAKE": 30, "PATH_LEAVE": 30, "PATH_MATCH": 169,
			"PATH_SCORE": 39, "RUSH": 39, "QUAKE": 39}
	for key in widths:
		check(Words.STRINGS.has(key), "contract translation " + key)
		if not Words.STRINGS.has(key):
			continue
		for label in Words.STRINGS[key]:
			check(font.width(label) <= widths[key], "HUD clearance " + key)
	for target in range(1, 7):
		TranslationServer.set_locale("en" if target % 2 == 0 else "zh_CN")
		await _route(32 + target, target % 3, target, target % 2 == 1, target, target % 3 - 1)
	# Equal star count, wrong positions. Extra and missing stars never match.
	await _route(21, 0, 2, true, 1)
	await _route(23, 1, 7, false, 3)
	await _route(25, 2, 0, true, 6)


func _bindings() -> void:
	# Keep remaps in this test process only.
	Bindings.install("")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	Bindings.bind(&"move_right", Bindings.Device.KEYBOARD, key)
	key.physical_keycode = KEY_W
	Bindings.bind(&"jump", Bindings.Device.KEYBOARD, key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_RIGHT_STICK
	Bindings.bind(&"jump", Bindings.Device.PAD, pad)
	await _start(334, 1, 3, 0)
	_press(KEY_F, JOY_BUTTON_A, true, false)
	for i in 9:
		await physics_frame
	check(level.hero.velocity.x == 95 and level.hud.key_label("MOVE") == "A F", "remapped movement")
	_press(KEY_F, JOY_BUTTON_A, false, false)
	_press(KEY_W, JOY_BUTTON_A, true, false)
	await physics_frame
	check(level.hero.velocity.y < 0 and level.hud.key_label("JUMP") == "W", "remapped keyboard jump")
	_press(KEY_W, JOY_BUTTON_A, false, false)
	for i in 42:
		await physics_frame
	_press(KEY_SPACE, JOY_BUTTON_RIGHT_STICK, true, true)
	await physics_frame
	check(level.hero.velocity.y < 0 and level.hud.key_label("JUMP") == "RS", "remapped pad jump")
	check(level.hud.key_label("MOVE") == level.hud.tr("PAD_MOVE"), "fixed stick label")
	_press(KEY_SPACE, JOY_BUTTON_RIGHT_STICK, false, true)
	await _stop()
	Bindings.reset()
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_MIDDLE
	Bindings.bind(&"jump", Bindings.Device.MOUSE, mouse)
	await _start(65, 0)
	_mouse(MOUSE_BUTTON_MIDDLE, 180, 90, true)
	await physics_frame
	check(level.hero.velocity.y < 0 and level.hud.key_label("JUMP") == "M3", "remapped mouse jump")
	_mouse(MOUSE_BUTTON_MIDDLE, 180, 90, false)
	await _stop()
	Bindings.reset()
