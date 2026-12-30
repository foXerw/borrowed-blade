extends SceneTree
## Wall-clock probe. Use normal windowed rendering without --fixed-fps.
const Scene = preload("res://levels/cinderwood.tscn")
var level
var next := 0
var samples := PackedFloat64Array()
var started := 0
var previous := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("A rendering device is required")
		quit(2)
		return
	level = Scene.instantiate()
	root.add_child(level)
	await RenderingServer.frame_post_draw
	print("First draw since engine initialization (ms): ", Time.get_ticks_msec())
	print("Device: ", RenderingServer.get_video_adapter_name(), " / ", DisplayServer.window_get_size())
	for i in 30:
		await RenderingServer.frame_post_draw
	Input.action_press(&"move_right")
	started = Time.get_ticks_usec()
	previous = started
	while samples.size() < 600 or previous - started < 10000000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append((now - previous) / 1000.0)
		previous = now
	var fps := samples.size() * 1000000.0 / (previous - started)
	samples.sort()
	print("%d frames: %.2f fps, median %.2f ms, p95 %.2f ms, max %.2f ms" % [
		samples.size(), fps, samples[int(samples.size() * 0.50)], samples[int(samples.size() * 0.95)], samples[-1]])
	print("Reached bell: ", level.finished, " / falls: ", level.falls)
	quit(0 if level.finished else 1)


func _physics_process(_delta: float) -> bool:
	if started and next < level.LEDGES.size() - 1 and level.hero.is_on_floor():
		if level.hero.position.x >= level.LEDGES[next].end.x - 10:
			var event := InputEventKey.new()
			event.physical_keycode = KEY_SPACE
			event.pressed = true
			Input.parse_input_event(event)
			next += 1
	elif started and level.hero.velocity.y > 0 and Input.is_action_pressed(&"jump"):
		var release := InputEventKey.new()
		release.physical_keycode = KEY_SPACE
		Input.parse_input_event(release)
	return false
