extends SceneTree
## Standalone input-driven probe, also run as an external --script against the
## unpacked release EXE. No editor-only scenes or tester scripts are imported.
const Board = preload("res://levels/expedition.tscn")
const Front = preload("res://levels/front.tscn")
const Journey = preload("res://run/journey.gd")
const Fighter = preload("res://combat/swordsman.gd")
const Warden = preload("res://actors/warden/warden.gd")
const Weave = preload("res://run/weave.gd")
const Bells = preload("res://run/bells.gd")
var checks := 0
var failures := 0
var shots := {}
var capture := false
var board
var trip: Journey
var fights := 0
var pairs := 0
var ticks := 0
var boss_frames := 0
var saw_return := false
var samples: Array[float] = []
var prev := 0
var frames := 0
var first_ms := 0
var loading := 0
var worst := 0
var matrix := false
var path := "user://testing/tide-%d" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		print("FAIL: ",label)
		failures += 1


func _tick(count := 1) -> void:
	for i in count:
		await physics_frame


func _snapshot(label: String) -> void:
	if not capture or shots.has(label):
		return
	shots[label] = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(1280,720,Image.INTERPOLATE_NEAREST)
	_check(img.save_png("user://m9-"+label+".png") == OK,"screenshot")


func _sample() -> void:
	var now := Time.get_ticks_usec()
	if first_ms == 0:
		first_ms = Time.get_ticks_msec()
	if loading:
		worst = maxi(worst,Time.get_ticks_msec()-loading)
		loading = 0
	if is_instance_valid(board) and board.page == "FIGHT" and board.chamber.foe.state != Warden.Mode.WATCH:
		if prev:
			samples.append((now-prev)*0.001)
		prev = now
	else:
		prev = 0


func _key(key: Key,down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tap(key: Key) -> void:
	_key(key,true)
	_key(key,false)


func _board() -> void:
	board = Board.instantiate()
	board.trip = trip
	root.add_child(board)
	board.get_node("Sound").volume = 0
	await _tick(5)


func _run() -> void:
	matrix = "--matrix" in OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless":
		capture = "--capture" in OS.get_cmdline_user_args()
		RenderingServer.frame_post_draw.connect(_sample)
	preload("res://run/bindings.gd").install("")
	preload("res://ui/words.gd").install(false)
	TranslationServer.set_locale("zh_CN")
	if matrix:
		trip = Journey.new("",true)
		trip.profile.unlocked = 4
		await _board()
		for id in 12:
			for style in 3:
				trip.begin(602100+id*24+style*4,4 if id == 11 else 0,style,id)
				board._advance()
				await _tick(5)
				await _play(id)
				if board.page != "RESULT":
					return _end()
		_check(Bells.count_seals(trip.profile.marks) == 36,"all tide orders")
	else:
		var title = Front.instantiate()
		title.persist = false
		root.add_child(title)
		await _tick(9)
		_check(title.ITEMS[title.selected] == "STORY","title defaults to prologue")
		for step in title.ITEMS.find("TIDE"):
			_tap(KEY_DOWN)
		_check(title.ITEMS[title.selected] == "TIDE","tide still on title")
		await _snapshot("title")
		title.queue_free()
		await _tick(2)
		trip = Journey.new(path,true)
		trip.store.clear()
		trip = Journey.new(path,true)
		await _board()
		board.fresh = 602100
		for page in ["LOBBY","ARM","CHART","ROUTE"]:
			_check(board.page == page,"expected "+page+" got "+board.page)
			await _snapshot(page.to_lower())
			_tap(KEY_ENTER)
			await _tick(6)
		_check(board.page == "FIGHT" and trip.problem == OK,"save entrance")
		board.queue_free()
		await _tick(3)
		trip = Journey.new(path,true)
		await _board()
		_check(board.choices[0] == "RESUME","resume entry")
		_tap(KEY_ENTER)
		await _tick(6)
		await _play(0)
		var saved := Journey.new(path,true)
		_check(saved.problem == OK and saved.profile.marks == 1 and saved.profile.won == 1,"seal and win persisted")
		saved.store.clear()
		_check(fights == 7 and boss_frames > 0,"seven battles")
		_check(pairs == 3,"three elite pairs in a new voyage")
	_check(board.ui.overflows.is_empty(),"layout")
	_end()


func _end() -> void:
	if not samples.is_empty():
		var total := 0.0
		for t in samples:
			total += t
		samples.sort()
		print("First draw ms ",first_ms," menu to draw max ",worst)
		print("Combat %d intervals, %.2f fps, p95 %.2f ms, max %.2f ms" % [
			samples.size(),samples.size()*1000.0/total,samples[int(samples.size()*0.95)],samples[-1]])
	print("Tide seals ",Bells.count_seals(trip.profile.marks)," fights ",fights," ticks ",ticks," boss ",boss_frames," return ",saw_return)
	print("Cindertide: %d checks / %d failures" % [checks,failures])
	OS.delay_msec(120)
	quit(1 if failures else 0)


func _reward(id: int) -> int:
	if id == 7:
		return 0
	if id == 1 and trip.run.hp < 70 and -1 in board.choices:
		return board.choices.find(-1)
	if id == 5:
		var build := Weave.counts(trip.run.items)
		var best := 0
		for j in board.choices.size():
			if board.choices[j] >= 0 and build[Weave.family(board.choices[j])] > build[Weave.family(board.choices[best])]:
				best = j
		return best
	if id == 6:
		var counts := Weave.counts(trip.run.items)
		for i in board.choices.size():
			var rid: int = board.choices[i]
			if rid >= 0 and counts[Weave.family(rid)] < 2:
				return i
		if -4 in board.choices:
			return board.choices.find(-4)
	return 0


func _play(id: int) -> void:
	var before := ticks
	for step in 48:
		if board.page == "RESULT":
			break
		_check(trip.problem == OK and Journey.valid(trip.profile),"valid "+board.page)
		var stage: int = trip.run.stage
		if board.page == "FIGHT":
			await _battle(board.chamber,id)
			if board.page == "FIGHT":
				return
		else:
			var index := 0
			match board.page:
				"CHART","FALLEN": pass
				"ROUTE":
					if stage%2 == 1 and board.choices.size() > 1:
						index = 1
				"REWARD":
					index = _reward(id)
					if stage == 1:
						await _snapshot("reward")
				"DOCK":
					await _snapshot("dock")
				_:
					_check(false,"unexpected page "+board.page)
					return
			for i in index:
				_tap(KEY_DOWN)
			loading = Time.get_ticks_msec()
			_tap(KEY_ENTER)
		await _tick(6)
	if board.page != "RESULT":
		_check(false,"unresolved room "+board.page)
		return
	var r := trip.result
	print("Order ",id+1," / ",r.oath," steps ",ticks-before," clear ",r.victory," goal ",Bells.progress(r,r.victory),"/",Bells.target(r)," surges ",r.surges," items ",r.items)
	_check(r.rang and r.first,"claim seal %d x %d" % [id+1,r.oath])
	await _snapshot("result")


func _battle(arena: Node2D, id: int) -> void:
	fights += 1
	if arena.relay:
		pairs += 1
	arena.sound.volume = 0
	arena.set_paused(false)
	arena.assist = true
	var frame := 0
	var axis := 0
	var stage: int = trip.run.stage
	while frame < 3500 and board.page == "FIGHT" and is_instance_valid(arena):
		if arena.paused:
			arena.set_paused(false)
		var foe: Warden = arena.foe
		var f: Fighter = arena.fighter
		var dx: float = foe.position.x-arena.hero.position.x
		var attack: bool = id == 1 and (int(trip.run.get("finishers",8)) + arena.finishers) < 8
		var dir := 0
		if foe.health and f.health:
			if foe.state == Warden.Mode.WATCH or (f.mode == Fighter.Mode.FREE and absf(dx)>25 and
					(attack or foe.state != Warden.Mode.TELL or foe.tide == null)):
				dir = int(signf(dx))
			if foe.gold() and not attack:
				dir = 0
		if dir != axis:
			if axis:
				_key(KEY_D if axis > 0 else KEY_A,false)
			axis = dir
			if axis:
				_key(KEY_D if axis > 0 else KEY_A,true)
		if foe.health and f.health:
			if foe.tide and foe.tide.reversed:
				saw_return = true
			if foe.gold() and f.can_evade_within(1) and not f.dash_queue and foe.danger().intersects(f.hurt_box()):
				_tap(KEY_K)
			elif attack:
				if absf(dx) < 30 and frame%4 == 0:
					_tap(KEY_J)
			elif f.stored and not f.counter_queue:
				_tap(KEY_L)
			if capture:
				if arena.relay and foe.gold() and arena.relay.reserve.health:
					await _snapshot("pair"+str(arena.field.region))
				if foe.state == Warden.Mode.TELL and foe.frame == 14:
					await _snapshot("enemy"+str(arena.encounter.spec.style))
				if foe.state == Warden.Mode.TELL and foe.phase == 2 and foe.frame == 12:
					await _snapshot("admiral")
				if foe.state == Warden.Mode.TELL and foe.frame == 8:
					await _snapshot("area"+str(arena.field.region))
				if f.mode == Fighter.Mode.CAST and f.frame == f.move.windup+4:
					await _snapshot("cast"+str(f.casting.kind))
		frame += 1
		await _tick()
	if axis:
		_key(KEY_D if axis > 0 else KEY_A,false)
	ticks += frame
	if stage == 6:
		boss_frames += frame
	_check(board.page != "FIGHT","timeout stage "+str(stage))
