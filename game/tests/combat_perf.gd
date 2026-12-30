extends SceneTree
## Real-time combat loop. No --fixed-fps, no artificial sleep or frame skipping.
const Duel = preload("res://levels/sparring.tscn")
const Warden = preload("res://actors/warden/warden.gd")
const Knight = preload("res://combat/swordsman.gd")
var arena
var armed := false
var samples := PackedFloat64Array()
var dashes := 0
var hits := 0
var attempt_dodge := true
var prev_damage := 0
var borrow := false
var rushes := 0
var quakes := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("A rendering device is required")
		quit(2)
		return
	arena = Duel.instantiate()
	borrow = "--borrow" in OS.get_cmdline_user_args()
	arena.get_node("Interface/HUD").persist = false
	root.add_child(arena)
	await RenderingServer.frame_post_draw
	print("First draw ms: ", Time.get_ticks_msec())
	print("Device: ", RenderingServer.get_video_adapter_name(), " / ", DisplayServer.window_get_size())
	for i in 30:
		await RenderingServer.frame_post_draw
	armed = true
	var start := Time.get_ticks_usec()
	var prev := start
	while prev - start < 15000000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append((now - prev) / 1000.0)
		prev = now
	var fps := samples.size() * 1000000.0 / (prev - start)
	samples.sort()
	print("%d frames: %.2f fps, median %.2f ms, p95 %.2f ms, max %.2f ms" % [
		samples.size(), fps, samples[int(samples.size() * 0.50)], samples[int(samples.size() * 0.95)], samples[-1]])
	print("Dashes: ", dashes, " hits: ", hits, " rounds won: ", arena.wins)
	if borrow:
		print("Perfect: ", arena.perfects, " charged: ", arena.captures, " landed: ", arena.counters,
			" / rush: ", rushes, " quake: ", quakes)
	armed = false
	arena.sound.stop()
	for i in 8:
		await RenderingServer.frame_post_draw
	if borrow:
		quit(0 if arena.counters >= 6 and rushes and quakes and arena.wins >= 2 else 1)
	else:
		quit(0 if hits >= 12 and dashes >= 2 and arena.wins >= 2 else 1)


func _physics_process(_dt: float) -> bool:
	if not armed:
		return false
	var w: Warden = arena.foe
	var f: Knight = arena.fighter
	if arena.total > prev_damage:
		hits += 1
	prev_damage = arena.total
	Input.action_release(&"move_right")
	Input.action_release(&"move_left")
	if w.state == Warden.Mode.DEAD:
		attempt_dodge = true
		return false
	var dx: float = w.position.x - arena.hero.position.x
	if borrow:
		if f.stored:
			if arena.focus <= 12 and f.counter_queue == 0:
				if f.stored.radial():
					quakes += 1
				else:
					rushes += 1
				arena.request_counter()
		elif w.gold() and f.mode == Knight.Mode.FREE and not f.dash_queue:
			Input.action_press(&"move_right" if dx > 0 else &"move_left")
			f.press(&"evade")
			dashes += 1
		elif f.mode == Knight.Mode.FREE and absf(dx) > 32:
			Input.action_press(&"move_right" if dx > 0 else &"move_left")
		return false
	if attempt_dodge and w.state == Warden.Mode.TELL and w.frame >= 27:
		f.press(&"evade")
		attempt_dodge = false
		dashes += 1
	elif absf(dx) > 30:
		Input.action_press(&"move_right" if dx > 0 else &"move_left")
	elif not attempt_dodge and (f.mode == Knight.Mode.FREE or (
			f.mode == Knight.Mode.CUT and f.index < 2 and f.frame == 8)):
		f.press(&"slash")
	return false
