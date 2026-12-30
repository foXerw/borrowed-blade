extends SceneTree
## Self-contained external release probe. Uses only a throwaway profile.
const Front = preload("res://levels/front.tscn")
const Expedition = preload("res://levels/expedition.tscn")
const Journey = preload("res://run/journey.gd")
const Bindings = preload("res://run/bindings.gd")
const Warden = preload("res://actors/warden/warden.gd")
const Fighter = preload("res://combat/swordsman.gd")
var failures := 0
var checks := 0
var route
var t := 0
var first := 0
var longest := 0
var probe := "user://testing/pack%d" % OS.get_process_id()
var trail := false
var fights := 0
var samples := PackedFloat64Array()
var previous := 0
var first_draw := 0
var pending_at := 0
var transition_ms := 0


func _sample() -> void:
	var now := Time.get_ticks_usec()
	if not first_draw:
		first_draw = Time.get_ticks_msec()
	if pending_at:
		transition_ms = maxi(transition_ms,Time.get_ticks_msec()-pending_at)
		pending_at = 0
	if is_instance_valid(route) and route.page == "FIGHT" and route.chamber.foe.state != Warden.Mode.WATCH:
		if previous:
			samples.append((now-previous)*0.001)
		previous = now
	else:
		previous = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, detail: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ",detail)


func _step(n: int) -> void:
	for i in n:
		await physics_frame


func _key(key: Key,down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tap(key: Key) -> void:
	_key(key,true)
	_key(key,false)


func _run() -> void:
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(_sample)
	Bindings.install("")
	var title := Front.instantiate()
	title.persist = false
	root.add_child(title)
	await _step(4)
	_check(title.ITEMS.has("EXPLORE"),"shipped title")
	first = Time.get_ticks_msec()
	title.queue_free()
	await _step(2)
	route = Expedition.instantiate()
	route.trip = Journey.new(probe)
	route.trip.store.clear()
	route.trip = Journey.new(probe)
	root.add_child(route)
	route.fresh = 457312
	await _step(5)
	for page in ["LOBBY","ARM","ROUTE"]:
		_check(route.page == page,"expected %s observed %s, lock %d" % [page,route.page,route.lock])
		_tap(KEY_ENTER)
		await _step(5)
	_check(route.page == "FIGHT" and route.trip.problem == OK,"save first room")
	route.queue_free()
	await _step(2)
	route = Expedition.instantiate()
	route.trip = Journey.new(probe)
	root.add_child(route)
	await _step(6)
	_check(route.choices[0] == "RESUME","fresh scene resume")
	_tap(KEY_ENTER)
	await _step(5)
	for i in 38:
		if route.page == "RESULT":
			break
		if route.page == "FIGHT":
			fights += 1
			await _duel(route.chamber)
		elif route.page == "TRAIL":
			_check(route.chamber.target_mask > 0, "shipped procedural room")
			trail = true
			await _road(route.chamber)
		else:
			if route.page == "ROUTE" and route.trip.run.stage in [1,3,5]:
				_tap(KEY_RIGHT)
			if route.page == "CROSS" and trail:
				_tap(KEY_RIGHT)
			var start := Time.get_ticks_msec()
			pending_at = start
			_tap(KEY_ENTER)
			await _step(2)
			longest = maxi(longest,Time.get_ticks_msec()-start)
		await _step(5)
	var saved := Journey.new(probe)
	_check(saved.problem == OK and saved.profile.won == 1 and saved.profile.marks == 1, "shipped run persists seal")
	_check(route.page == "RESULT" and trail and fights == 7, "all rooms")
	saved.store.clear()
	route.get_node("Sound").stop()
	await _step(2)
	if samples.size() > 100:
		samples.sort()
		print("Graphical title ms ",first_draw," max menu to draw ms ",transition_ms)
		print("Battle %d samples, %.2f fps, p95 %.2f ms, max %.2f ms" % [
			samples.size(),1000.0*samples.size()/samples_sum(),samples[int(samples.size()*0.95)],samples[-1]])
	OS.delay_msec(120)
	print("Release: %d checks / %d failures" % [checks,failures]," fights ",fights," frames ",t," title ms ",first," max transition ms ",longest)
	quit(1 if failures else 0)


func samples_sum() -> float:
	var total := 0.0
	for value in samples:
		total += value
	return total


func _duel(arena: Node2D) -> void:
	arena.assist = true
	for i in 2500:
		if route.page != "FIGHT" or not is_instance_valid(arena):
			break
		if arena.paused:
			arena.set_paused(false)
		var foe: Warden = arena.foe
		var f: Fighter = arena.fighter
		var dx: float = foe.position.x-arena.hero.position.x
		_key(KEY_A,false)
		_key(KEY_D,false)
		if foe.health and f.health:
			if f.stored and not f.counter_queue:
				_tap(KEY_L)
			elif foe.gold() and f.mode == Fighter.Mode.FREE and not f.dash_queue:
				_key(KEY_D if dx > 0 else KEY_A,true)
				_tap(KEY_K)
			elif f.mode == Fighter.Mode.FREE and absf(dx) > 28:
				_key(KEY_D if dx > 0 else KEY_A,true)
		await physics_frame
		t += 1
	_key(KEY_A,false)
	_key(KEY_D,false)
	_check(route.page != "FIGHT","room exit")


func _road(path: Node2D) -> void:
	_key(KEY_D,true)
	var jumps := 0
	var jumping := false
	for i in 780:
		if route.page != "TRAIL" or not is_instance_valid(path):
			break
		if jumping and path.hero.velocity.y >= 0:
			jumping = false
			_key(KEY_SPACE,false)
		if jumps < path.layout.floors.size()-1 and path.hero.is_on_floor() and path.hero.position.x >= path.layout.floors[jumps].end.x - 11:
			jumps += 1
			jumping = true
			_key(KEY_SPACE,true)
		await physics_frame
	_key(KEY_D,false)
	_key(KEY_SPACE,false)
	_check(route.page == "ROUTE","reach bell")
