extends SceneTree
## Runs from the project and as a standalone external probe against the shipped
## EXE. All mutations use a private prefix beneath user://testing/.
const Village = preload("res://levels/lastlight.tscn")
const Chapter = preload("res://run/belltower.gd")
const M = Chapter.Mark
const Layout = preload("res://art/path_layout.gd")
const Fighter = preload("res://combat/swordsman.gd")
const OldText = preload("res://ui/lastlight_text.gd")
const Journal = preload("res://run/story.gd")
const S = Journal.Step
const Warden = preload("res://actors/warden/warden.gd")
const Keys = preload("res://run/bindings.gd")
const Type = preload("res://ui/pixel_type.gd")
const Words = preload("res://ui/words.gd")
const Text = preload("res://ui/belltower_text.gd")
var prefix := "user://testing/tower-%d" % OS.get_process_id()
var game
var count := 0
var failed := 0
var capture := false
var shots := {}
var village
var fights:=0
var crowned:=false
var paths:=0


func _initialize() -> void:
	call_deferred("_run")


func test(ok: bool, msg: String) -> void:
	count += 1
	if not ok:
		failed += 1
		printerr("FAIL: ",msg)


func tick(n := 1) -> void:
	for i in n:
		await physics_frame


func photo(label: String) -> void:
	if not capture or shots.has(label): return
	shots[label] = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(1280,720,Image.INTERPOLATE_NEAREST)
	test(img.save_png("user://m13-"+label+".png")==OK,"save "+label)


func key(code: Key,down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func tap(k: Key) -> void:
	key(k,true)
	key(k,false)


func button(k: JoyButton) -> void:
	for down in [true,false]:
		var e := InputEventJoypadButton.new()
		e.button_index = k
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func mouse(x: int,y: int,down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = Vector2(x,y)
	e.pressed = down
	root.push_input(e,true)
	Input.flush_buffered_events()


func _duel(arena: Node2D) -> void:
	fights += 1
	arena.sound.volume = 0
	arena.assist = true
	arena.set_paused(false)
	var left := false
	var right := false
	for t in 2700:
		if not game.activity or not is_instance_valid(arena):
			break
		var foe: Warden = arena.foe
		var fighter: Fighter = arena.fighter
		var dx: float = foe.position.x - arena.hero.position.x
		var close := absf(dx) < 27
		var axis := 0
		if foe.health > 0 and fighter.health > 0:
			if fighter.mode == Fighter.Mode.FREE and not close and not foe.gold():
				axis = int(signf(dx))
			if foe.state == Warden.Mode.TELL and foe.technique.pillar():
				axis = 0
		if left != (axis < 0):
			left = axis < 0
			key(KEY_A,left)
		if right != (axis > 0):
			right = axis > 0
			key(KEY_D,right)
		if foe.health > 0 and fighter.health > 0:
			if foe.gold() and fighter.can_evade_within(1) and not fighter.dash_queue and foe.danger().intersects(fighter.hurt_box()):
				tap(KEY_K)
			elif fighter.stored and not fighter.counter_queue:
				tap(KEY_L)
		if foe.phase==2 and not crowned:
			crowned=true
			await photo("crown")
		await tick()
	if left:
		key(KEY_A,false)
	if right:
		key(KEY_D,false)
	test(not game.activity,"fight ended")


func _path(path: Node2D, mask: int) -> void:
	var points: Array[int] = []
	var floor_index := 0
	var step_index := 0
	for i in 3:
		var fork: Dictionary = Layout.FORKS[path.layout.forks[i]]
		if mask & (1 << i):
			points.append(path.layout.platforms[step_index].position.x-32)
			for j in fork.steps.size():
				points.append(path.layout.platforms[step_index+j].end.x-8)
		else:
			for j in fork.gaps.size():
				points.append(path.layout.floors[floor_index+j].end.x-11)
		step_index += fork.steps.size()
		floor_index += fork.gaps.size()
	key(KEY_D,true)
	var index := 0
	var jumping := false
	for i in 740:
		if not game.activity or not is_instance_valid(path):
			break
		if jumping and path.hero.velocity.y >= 0:
			key(KEY_SPACE,false)
			jumping = false
		if index < points.size() and path.hero.is_on_floor() and path.hero.position.x >= points[index]:
			key(KEY_SPACE,true)
			jumping = true
			index += 1
		if capture and i == 136:
			await photo("trail")
		await tick()
	key(KEY_D,false)
	key(KEY_SPACE,false)
	paths+=1
	test(not game.activity,"trail completed")


func _open() -> void:
	if is_instance_valid(village):
		village.queue_free()
		await tick(3)
	village=Village.instantiate()
	village.persist=false
	village.prefix=prefix
	root.add_child(village)
	current_scene=village
	await tick(4)
	test(village.panel=="end","M12 ending opens chapter selection")
	tap(KEY_ENTER)
	await tick(4)
	game=village.tower
	if game.panel=="pause": tap(KEY_ESCAPE)


func _skip() -> void:
	if game.talk: tap(KEY_ESCAPE)
	await tick(3)


func _walk() -> void:
	await _skip()
	var dest: int=game.target()
	var dir:=signi(dest-roundi(game.hero.position.x))
	var k:=KEY_D if dir==1 else KEY_A
	if absf(dest-game.hero.position.x)>3:
		key(k,true)
		var jump_index:=0
		for i in 300:
			if game.movie or (dest-game.hero.position.x)*dir<=3: break
			if game.step==M.TREE and jump_index<2 and game.hero.is_on_floor() and game.hero.position.x>=[301,364][jump_index]:
				key(KEY_SPACE,false)
				key(KEY_SPACE,true)
				jump_index+=1
			await tick()
		key(k,false)
		key(KEY_SPACE,false)
		if game.step==M.TREE:
			await tick(25)
			await photo("canopy")
	await tick(5)
	if not game.movie:
		test(game.near(),"reach mark %d at %d from %s"%[game.step,dest,game.hero.position])


func _verify() -> void:
	var disk:=Journal.new(prefix)
	test(game.journal.problem==OK and disk.problem==OK and disk.chapter.state==game.s,"save at "+str(game.step))
	test(Chapter.valid(game.s),"chapter invariant")


func _fight(step: int) -> void:
	test(game.panel=="fight","fight preview")
	if step==M.TREE: tap(KEY_DOWN)
	tap(KEY_ENTER)
	await tick(3)
	if step==M.GATE:
		_verify()
		await _open()
		test(game.activity!=null and game.activity.fighter.stored!=null,"carry imprint and reload duel")
		game.activity.set_paused(false)
		key(KEY_D,true)
		await tick(18)
		key(KEY_D,false)
		for i in 2100:
			if not game.activity: break
			await tick()
		test(game.panel=="retry","knockout")
		_verify()
		tap(KEY_ENTER)
		await tick(4)
	if step==M.PLATE: test(game.activity.foe.pattern.plate,"armored guard")
	await _duel(game.activity)
	if step==M.KING:
		test(game.step==M.THREADS and crowned,"broken crown")
		return
	test(game.panel=="reward","reward after "+str(step))
	if game.panel!="reward": return
	_verify()
	var offers: Array=game.chapter.offers()
	test(offers.size()==(4 if step==M.TREE else 3),"reward size")
	if step==M.TREE:
		await _open()
		test(game.panel=="reward" and game.chapter.offers()==offers,"stable elite reward")
		await photo("reward")
	if step==M.HAMMER: tap(KEY_UP)
	tap(KEY_ENTER)
	await tick(3)


func _road(step: int) -> void:
	test(game.panel=="cross","road preview")
	tap(KEY_ENTER)
	await tick(3)
	if step==M.PATH_A:
		tap(KEY_ESCAPE)
		await tick(5)
		test(game.panel=="cross","abandon without reward")
		tap(KEY_ENTER)
		await tick(3)
	var mask: int=game.chapter.pattern() if step!=M.PATH_B else 0
	await _path(game.activity,mask)


func _story() -> void:
	await _open()
	test(game.panel=="start" and game.style==1,"legacy departure")
	if game.selection!=0:
		var motion:=InputEventMouseMotion.new()
		motion.position=Vector2(130,59)
		motion.relative=Vector2(0,-35)
		root.push_input(motion,true)
	await photo("start")
	button(JOY_BUTTON_DPAD_DOWN)
	button(JOY_BUTTON_DPAD_LEFT)
	test(game.style==0,"change technique")
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	test(game.tier==4,"tier cycle")
	tap(KEY_RIGHT)
	mouse(128,59,true)
	mouse(128,59,false)
	await tick(3)
	test(game.talk=="start" and game.s.slot==1,"enter chapter")
	await _skip()
	await photo("grove")
	for step in M.SAILED:
		if failed: return
		test(game.step==step,"expected %d got %d"%[step,game.step])
		_verify()
		await _walk()
		if step==M.HANDS: await photo("hands")
		if step==M.LEDGER: await photo("ledger")
		if step==M.KING: await photo("throne")
		if step==M.SHIP: await photo("pier")
		if not game.movie: tap(KEY_ENTER)
		await tick(3)
		if step in Chapter.FIGHTS:
			await _fight(step)
		elif step in Chapter.TRAILS:
			await _road(step)
		elif step==M.BEAM:
			await tick(87)
			test(game.step==step and game.tip=="BT_MISS","beam reset")
			await _walk()
			tap(KEY_ENTER)
			await tick(10)
			key(KEY_D,true)
			await tick(22)
			key(KEY_D,false)
			await photo("light")
			await tick(55)
		elif step in [M.FORK,M.SHIP]:
			test(game.panel=="fork","well available")
			tap(KEY_ENTER)
			await tick(3)
		if step==M.DOUBLE_BACK:
			await tick(17)
			tap(KEY_ESCAPE)
			var t: int=game.tick
			await tick(8)
			test(game.panel=="pause" and game.tick==t,"pause moving gate")
			tap(KEY_ESCAPE)
			await tick(8)
			await photo("escort")
		if step==M.CALL:
			await tick(136)
			await photo("dawn")
		for i in 200:
			if not game.movie: break
			await tick()
		await tick(3)
		if step==M.LEDGER:
			test(game.talk=="ledger","twelve forged signatures")
			tap(KEY_ENTER)
			await tick(2)
			await photo("pip")
		if step==M.THREADS:
			test(game.talk=="names","roll call")
			for i in 3: tap(KEY_ENTER)
			test(game.page==6,"Pip answers")
		test(game.step==step+1,"advance "+str(step))
		await _skip()
	test(game.panel=="end" and game.s.bell==0,"sail without side path")
	test(game.s.pacts==2 and game.s.stars==4,"two matched promises")
	test(game.s.items.size()==5,"five charms and one rest")
	_verify()
	await photo("end")


func _side() -> void:
	await _open()
	test(game.panel=="end","resume after boarding")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await tick(3)
	test(game.zone==5 and game.s.well,"back at the well")
	await photo("well")
	await _walk()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	await tick(3)
	await _path(game.activity,7)
	test(game.panel=="well" and game.s.bell==0,"wrong pattern resets only the well")
	tap(KEY_ENTER)
	await tick(3)
	await _path(game.activity,5)
	test(game.s.bell==1,"took clapper")
	_verify()
	tap(KEY_ESCAPE)
	await tick(2)
	test(game.panel=="end" and game.s.bell==1,"save side progress on leaving")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await tick(3)
	await _walk()
	tap(KEY_ENTER)
	await tick(52)
	test(game.s.bell==2,"clapper fitted")
	tap(KEY_ENTER)
	await tick(3)
	test(game.s.bell==3 and game.wait>0,"send answer")
	_verify()
	await _open()
	test(game.zone==5 and game.wait>0,"wait restored")
	await _walk()
	await tick(95)
	tap(KEY_ENTER)
	await tick(55)
	await _skip()
	test(game.panel=="end" and game.s.bell==4 and not game.s.well,"catch knot")
	_verify()
	test("BT_SIDE" not in game.rows(),"no double reward")
	await photo("complete")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await tick(4)
	test(game.panel=="map","show chapter map")
	await photo("map")
	tap(KEY_ESCAPE)
	test(game.panel=="end","return to completion")


func _low_routes() -> void:
	# Second save enters each physical trail by its checkpoint. Complete it
	# without taking a star and repair the line before the bridge this time.
	var other:=Journal.new(prefix)
	other.begin()
	for i in S.BATTLE: other.advance()
	other.victory(-1,true)
	for i in 3: other.advance()
	other.leave(2)
	other.start_tower(2,4)
	other.chapter.state.seed=453782
	for mark in Chapter.TRAILS:
		while other.chapter.state.mark<mark:
			if other.chapter.state.mark in Chapter.FIGHTS:
				other.chapter.engage(false)
				other.chapter.win(50,-1)
				other.chapter.choose(-1)
			else: other.chapter.forward()
		other.checkpoint()
		await _open()
		await _walk()
		tap(KEY_ENTER)
		tap(KEY_ENTER)
		await tick(3)
		await _path(game.activity,0)
		_verify()
		other=Journal.new(prefix)
		test(other.chapter.state.stars==0 and other.chapter.state.pacts==0 and other.chapter.state.slot==-1,"unlit route "+str(mark))
	test(game.step==M.FORK,"unlit routes reach bridge")
	await _walk()
	tap(KEY_ENTER)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await tick(3)
	test(game.zone==5 and game.hero.position.x<100,"well before bridge")
	await _walk()
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	await tick(3)
	await _path(game.activity,5)
	await _walk()
	tap(KEY_ENTER)
	await tick(55)
	tap(KEY_ENTER)
	await _skip()
	test(not game.near(),"cannot catch echo")
	await tick(94)
	tap(KEY_ENTER)
	await tick(53)
	test(game.talk=="answer" and game.zone==2 and game.s.bell==4,"early answer")
	await _skip()
	await _walk()
	tap(KEY_ENTER)
	test("BT_SIDE" not in game.rows(),"well closed after repair")
	tap(KEY_ENTER)
	await tick(3)
	test(game.step==M.AHEAD and game.s.bell==4,"line intact at bridge")
	_verify()
	tap(KEY_ESCAPE)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await tick(3)
	test(game.panel=="map","pause map")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	test(game.panel=="","resume map")
	var corrupt: Dictionary=game.s.duplicate(true)
	corrupt.well=true
	test(not Chapter.valid(corrupt),"block invalid well return")
	corrupt.well=false
	corrupt.items=[3,3]
	test(not Chapter.valid(corrupt),"reject duplicate charms")
	corrupt.items=[]
	corrupt.phase="reward"
	test(not Chapter.valid(corrupt),"reject impossible rewards")


func _run() -> void:
	Keys.install("")
	Words.install(false)
	capture="--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var font:=Type.new()
	for pair in Text.LINES.values():
		for line in pair:
			for row in line.split("|"):
				test(font.width(row)<=273,"subtitle width "+row)
				for c in row: test(font.glyphs.has(c),"glyph "+c)
	for sequence in Text.PAGES.values():
		for suffix in sequence:
			test(Text.LINES.has("LL_"+suffix) or OldText.LINES.has("LL_"+suffix),"script "+suffix)
	var temp:=Journal.new(prefix)
	temp.store.clear()
	var prev:=Journal.new(prefix)
	prev.begin()
	for i in S.BATTLE: prev.advance()
	prev.victory(1,false)
	for i in 3: prev.advance()
	prev.leave(1)
	test(prev.step==S.DONE and Journal.new(prefix).chapter.state.is_empty(),"v1 save fixture")
	await _story()
	if not failed: await _side()
	if not failed: await _low_routes()
	if is_instance_valid(village): village.queue_free()
	await tick(4)
	test(temp.store.clear()==OK,"clear test saves")
	OS.delay_msec(115)
	print("M13: %d checks / %d failures. %d victories, %d paths."%[count,failed,fights,paths])
	quit(1 if failed else 0)
