extends SceneTree
## End-to-end routes with actual movement input, platform contacts and no warps.
const Scene = preload("res://levels/pilgrimage.tscn")
const Layout = preload("res://art/path_layout.gd")
const Words = preload("res://ui/words.gd")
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


func _start(value: int, region: int) -> void:
	results.clear()
	cancelled = 0
	level = Scene.instantiate()
	level.layout_seed = value
	level.region = region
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


func _takeoffs(high: bool) -> Array[int]:
	var points: Array[int] = []
	var path: Layout = level.layout
	if not high:
		for i in path.floors.size() - 1:
			points.append(path.floors[i].end.x - 11)
		return points
	var step_index := 0
	for fork in path.forks:
		points.append(path.platforms[step_index].position.x - 32)
		for _step in Layout.FORKS[fork].steps:
			points.append(path.platforms[step_index].end.x - 8)
			step_index += 1
	return points


func _route(value: int, region: int, high: bool, gamepad: bool) -> void:
	await _start(value, region)
	var path: Layout = level.layout
	var hero = level.hero
	var points := _takeoffs(high)
	var next := 0
	var jumping := false
	var took_route := ""
	var label := "seed=%d region=%d high=%s pad=%s forks=%s" % [value, region, high, gamepad, path.forks]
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
		if t == 88 and high:
			await _snapshot("trail-region-" + str(region))
		if level.falls or level.finished:
			break
	_press(KEY_D, JOY_BUTTON_DPAD_RIGHT, false, gamepad)
	_press(KEY_SPACE, JOY_BUTTON_A, false, gamepad)
	for i in 39:
		await physics_frame
	check(level.finished and level.falls == 0, "bell reached: " + label + " " + took_route)
	check(results == [3 if high else 0] and cancelled == 0, "single settlement: " + label + " actual=" + str(results))
	check(next == points.size(), "all jumps executed")
	check(level.hud.pad == gamepad, "correct input prompts")
	check(level.camera.position.x == Layout.WIDTH - 160, "camera ends at shrine")
	await _stop()


func _recovery() -> void:
	await _start(410, 1)
	var points := _takeoffs(true)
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
		await _route(32 + i, i % 3, true, i % 2 == 0)
		await _route(32 + i, i % 3, false, i % 2 != 0)
	await _recovery()
	await _controls()
	print("Pilgrimage: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)
