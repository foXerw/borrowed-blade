extends "lastlight.gd"
const Trials = preload("res://run/trials.gd")
const Hall = preload("res://levels/trials.tscn")
const Fighter = preload("res://combat/swordsman.gd")
const Work = preload("res://actors/warden/river_foe.gd").Work
const King = preload("res://actors/warden/orsen.gd")
const Fixture = preload("gate_fixture.gd")
var records: String
var carried := 0
var matrix := false


func photo(label: String) -> void:
	if not capture or shots.has(label): return
	shots[label] = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(1280,720,Image.INTERPOLATE_NEAREST)
	test(img.save_png("user://m19-"+label+".png")==OK,"save "+label)


func _gallery() -> void:
	if is_instance_valid(game):
		game.queue_free()
		await tick(4)
	game = Hall.instantiate()
	game.persist = false
	game.prefix = prefix
	game.records = records
	root.add_child(game)
	current_scene = game
	await tick(4)


func _check_unlocks() -> void:
	var j := Journal.new(prefix)
	var states := [j.chapter.state,j.sea.state,j.river.state,j.foundry.state,j.city.state]
	var battles := [Journal.Tower.Mark.KING,Journal.Sea.Step.ADMIRAL,Journal.River.Step.NINE,
		Journal.Foundry.Step.SHADOW,Journal.Citadel.Step.CROWN]
	for n in 5:
		states[n]["step" if n else "mark"] = battles[n]
	for n in 5:
		var state: Dictionary = states[n]
		var k := "step" if n else "mark"
		test(Trials.progress(j)==n,"before victory "+str(n))
		state[k] += 1
		test(Trials.progress(j)==n+1,"after victory "+str(n))
	j.city.state.step = Journal.Citadel.Step.REPLAY
	test(Trials.progress(j)==5,"replaying a cleared gate")
	var run := Trials.new(prefix,records)
	for tier in 5:
		for style in 3:
			for index in 7:
				run.tier = tier
				run.oath = style
				run.choice = index
				test(run.begin(),"available")
				var room := run.room()
				test(room.tier==tier and room.oath==style and room.items.is_empty(),"clean room")
				test(room.style==[0,2,5,8,11,12,2][index] and room.slot==-1 and room.life==100,"correct combat")
				test(room.get("tide",false)==(index==2),"tide rules")


func _check_text() -> void:
	var font := Type.new()
	for pair in preload("res://ui/trial_text.gd").LINES.values():
		for line in pair:
			var s: String = line.replace("%d","4")
			test(font.width(s)<=296,"fits "+s)
			for c in s: test(font.glyphs.has(c),"glyph "+c)


func _click(x: int,y: int) -> void:
	mouse(x,y,true)
	mouse(x,y,false)


func _check_scores() -> void:
	var path := records+"-recovery"
	var first := Trials.new(prefix,path)
	first.store.clear()
	var second := Trials.new(prefix,path)
	first.ticks = 800
	first.hits = 3
	first._record()
	second.ticks = 810
	second.hits = 1
	second._record()
	test(second.best(0)=={"ticks":800,"hits":1},"independent bests across windows")
	first.ticks = 750
	first._record()
	test(first.best(0)=={"ticks":750,"hits":1},"keep lower hit count")
	var gen := first.store.generation
	second._record()
	test(second.store.generation==gen,"do not write on a tie or slower time")
	for bad in [{-1:{"ticks":2,"hits":0}},{105:{}},{0:{"ticks":2,"hits":-1}},
			{0:{"ticks":0,"hits":0}},{0:{"ticks":1.5,"hits":0}},{0:null}]:
		test(not Trials._valid({"version":1,"scores":bad}),"bad score rejected")
	for suffix in Trials.Store.SLOTS:
		var file := FileAccess.open(path+suffix,FileAccess.WRITE)
		file.store_8(0)
		file.close()
		if suffix==Trials.Store.SLOTS[0]:
			var recovered := Trials.new(prefix,path)
			test(recovered.store.recovered and recovered.best(0).ticks==800,"one damaged slot")
	first._record()
	test(not first.saved and first.store.last_error==ERR_FILE_CORRUPT,"keep damaged records")
	test(FileAccess.get_file_as_bytes(path+Trials.Store.SLOTS[0]).size()==1,"no overwrite")
	first.store.clear()


func _warmup() -> void:
	game = Title.instantiate()
	game.persist = false
	root.add_child(game)
	current_scene = game
	await tick(3)
	for i in game.ITEMS.find("TRIALS"): tap(KEY_DOWN)
	await tick(3)
	await photo("title")
	tap(KEY_ENTER)
	await tick(6)
	game = current_scene
	test(game.scene_file_path=="res://levels/trials.tscn","reachable from title")
	tap(KEY_ESCAPE)
	await tick(5)
	game = current_scene
	test(game.scene_file_path=="res://levels/front.tscn","back to title")
	await _gallery()
	test(game.run.unlocked==0 and game.run.choice==0,"fresh profile")
	await photo("locked")
	for i in 6:
		tap(KEY_RIGHT)
		tap(KEY_ENTER)
		test(not game.activity and game.run.choice==i+1,"locked without spoilers")
		await tick()
	_click(25,48)
	_click(91,145)
	tap(KEY_DOWN)
	button(JOY_BUTTON_DPAD_LEFT)
	test(game.run.choice==0 and game.run.tier==1 and game.run.oath==2,"mixed controls")
	button(JOY_BUTTON_A)
	await tick(5)
	var a = game.activity
	test(a and not a.encounter.guarded and not a.lamps and a.fighter.oath==2,"no lamps")
	if a.paused: tap(KEY_ESCAPE)
	tap(KEY_J)
	await tick(14)
	tap(KEY_ESCAPE)
	var past: int = a.spar_ticks
	await tick(10)
	test(a.paused and past>0 and a.spar_ticks==past,"timer pauses")
	tap(KEY_UP)
	tap(KEY_ENTER)
	await tick(4)
	test(not game.activity and not game.result and game.run.store.generation==0,"withdraw")
	_click(253,145)
	await _win(0)
	test(game.run.store.generation==1 and game.run.best(0).ticks>0,"first score")
	await photo("warden")
	tap(KEY_ENTER)
	await tick(4)
	test(game.activity.fighter.health==100 and not game.run.splits,"clean retry")
	tap(KEY_ESCAPE)
	tap(KEY_UP)
	tap(KEY_ENTER)
	await tick(4)
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	test(not game.run.best(0),"tier isolated")
	tap(KEY_RIGHT)
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	test(not game.run.best(0),"oath isolated")
	tap(KEY_LEFT)
	test(game.run.best(0).ticks>0,"return to record")
	test(not Journal.new(prefix).generation,"no story created")


func _win(index: int) -> void:
	if not game.activity:
		test(false,"no fight "+str(index))
		return
	var a = game.activity
	var w = a.foe
	var f: Fighter = a.fighter
	var axis := 0
	var stages := 0
	var relay: bool = game.run.choice==Trials.CIRCUIT
	test(a.encounter.spec.trial==(index if relay else 0),"counter")
	test(a.encounter.spec.elapsed==game.run.ticks,"clock carries only active bouts")
	test((a.field!=null)==(index==2),"tide field")
	test(f.health==game.run.life and (f.stored.kind if f.stored else -1)==game.run.held,"transfer")
	if f.stored: carried += 1
	for frame in 5800:
		if not game.activity: break
		if a.paused: tap(KEY_ESCAPE)
		var pos: float = a.hero.position.x
		var dx: float = w.position.x-pos
		var dir := 0
		var attack := false
		var cast := false
		if f.health and w.health:
			stages |= 1 << (w.phase-1)
			dir = int(signf(dx)) if absf(dx)>19 else 0
			attack = absf(dx)<30
			if index in [1,2]:
				attack = false
				dir = 0
				if f.mode==Fighter.Mode.FREE and absf(dx)>25 and not w.gold():
					if w.state!=Warden.Mode.TELL or (not w.tide and not w.technique.pillar()):
						dir = int(signf(dx))
				cast = f.stored!=null
			elif index==3 and w.work!=Work.DUEL:
				attack = false
				dir = 0
				if w.work==Work.BASKET:
					dx = w.POSTS[w.plate]-pos
					dir = int(signf(dx)) if absf(dx)>5 else 0
				elif w.work==Work.TIRED:
					dx = w.POSTS[0 if not w.cut else 1]-pos
					dir = int(signf(dx)) if absf(dx)>6 else 0
					attack = absf(dx)<13
				elif w.work!=Work.PREVIEW:
					dir = int(signf(dx)) if absf(dx)>19 else 0
					attack = absf(dx)<30
			elif index in [4,5] and w.unbound():
				var target: int = w.next_post() if index==5 else (0 if not (w.released & 1) else 1)
				var posts: Array = King.POSTS if index==5 else w.BLOCKS
				var dest: float = posts[target]
				attack = false
				if w.exposed>=0:
					dest = posts[w.exposed]
					attack = absf(pos-dest)<12
				elif w.state in [Warden.Mode.TELL,Warden.Mode.LUNGE]:
					if index==5: dest = clampf(w.locked_at+(-56 if w.locked_at>160 else 56),16,304)
					elif w.side>=0: dest = 24 if target==0 else 296
				dir = int(signf(dest-pos)) if absf(dest-pos)>3 else 0
			elif index==5:
				if w.phase==2: attack = attack and w.hurt_box().has_area()
				if w.state==Warden.Mode.TELL and w.frame>10:
					attack = false
					if w.technique.pillar() or w.technique.kind==King.K.HAMMER:
						dir = 1 if w.locked_at<160 else -1
					elif absf(dx)<60: dir = -int(signf(dx))
			if w.state==Warden.Mode.TELL and w.frame==15 and relay: await photo("duel"+str(index))
		if axis!=dir:
			if axis: key(KEY_D if axis>0 else KEY_A,false)
			axis = dir
			if axis: key(KEY_D if axis>0 else KEY_A,true)
		if not matrix and index==1 and a.injuries<2:
			await tick()
			continue
		if w.gold() and f.can_evade_within(1) and not f.dash_queue and w.danger().intersects(f.hurt_box()):
			tap(KEY_K)
		elif cast and not f.counter_queue: tap(KEY_L)
		elif attack and frame%4==0: tap(KEY_J)
		await tick()
	if axis: key(KEY_D if axis>0 else KEY_A,false)
	if game.activity: print("timeout ",index," phase ",w.phase," hp ",w.health," life ",f.health," pos ",a.hero.position)
	test(not game.activity and game.result and game.run.won,"win "+str(index))
	if index==5: test(stages==7,"three phases")
	await tick(4)


func _circuit() -> void:
	var j := Fixture.complete(prefix,test,[1,0,2],7)
	var before := j.store.read_snapshot()
	var gen := j.generation
	_check_unlocks()
	await _gallery()
	test(game.run.unlocked==5 and game.run.choice==5,"opened all five")
	tap(KEY_RIGHT)
	await tick(3)
	await photo("hall")
	tap(KEY_F2)
	await tick(3)
	await photo("en")
	tap(KEY_F2)
	tap(KEY_ENTER)
	await tick(5)
	if game.activity.paused: tap(KEY_ESCAPE)
	tap(KEY_J)
	for t in 2600:
		if not game.activity: break
		if game.activity.paused: tap(KEY_ESCAPE)
		await tick()
	test(game.result and not game.run.won and game.run.best(6).is_empty(),"loss never scores")
	if failed: return
	for i in range(1,6):
		tap(KEY_ENTER)
		test(game.run.splits.size()==i-1,"restart or continue")
		await _win(i)
		print("fight ",i," remaining ",game.run.life," held ",game.run.held," hits ",game.run.hits)
		if failed: return
		if i<5: test(game.run.continuing() and not game.run.best(6),"no partial scores")
		if i==1: test(game.run.life==91 and game.run.hits==2,"two Hedor hits then 25 HP recovery")
		if i==2: test(game.run.life==100,"healing capped")
		if i==3: await photo("split")
	await photo("clear")
	test(carried>0,"at least one carried move")
	var result: Dictionary = game.run.best(6)
	test(result.ticks==game.run.ticks and result.hits==game.run.hits,"whole run")
	test(not game.run.best(1),"no single credit")
	tap(KEY_ENTER)
	await tick(5)
	test(game.activity.encounter.spec.style==2 and game.run.life==100 and game.run.held==-1,"restart at Hedor")
	await _gallery()
	test(game.run.best(6)==result and not game.run.best(0),"persisted across scenes")
	test(j.store.read_snapshot()==before and j.store.generation==gen,"story unchanged")
	tap(KEY_LEFT)
	tap(KEY_ENTER)
	await _win(4)
	test(game.run.best(4).size()==2,"separate solo")
	_click(214,162)
	test(not game.result and game.run.choice==4,"back to selected portrait")


func _matrix() -> void:
	Fixture.complete(prefix,test,[0,1,2],7)
	await _gallery()
	tap(KEY_RIGHT)
	for tier in 5:
		for style in 3:
			test(game.run.tier==tier and game.run.oath==style,"selected trial")
			for index in range(1,6):
				tap(KEY_ENTER)
				await _win(index)
				if failed:
					print("failed at ",tier," ",style," ",index," hits ",game.run.hits)
					return
			test(game.run.best(6).ticks==game.run.ticks,"gauntlet saved")
			print("Gauntlet ",tier," / ",style," ticks ",game.run.ticks," hits ",game.run.hits)
			tap(KEY_ESCAPE)
			tap(KEY_UP)
			tap(KEY_RIGHT)
			tap(KEY_DOWN)
		tap(KEY_DOWN)
		tap(KEY_RIGHT)
		tap(KEY_UP)
	test(Trials.new(prefix,records).scores.size()==15,"all combinations on disk")


func _run() -> void:
	prefix = "user://testing/trial-story-%d" % OS.get_process_id()
	records = prefix+"-records"
	Keys.install("")
	Words.install(false)
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	Journal.new(prefix).store.clear()
	Trials.new(prefix,records).store.clear()
	_check_text()
	_check_scores()
	matrix = "--matrix" in OS.get_cmdline_user_args()
	if matrix:
		await _matrix()
	else:
		if not failed: await _warmup()
		if not failed: await _circuit()
	if is_instance_valid(game): game.queue_free()
	await tick(4)
	Trials.new(prefix,records).store.clear()
	Journal.new(prefix).store.clear()
	OS.delay_msec(110)
	print("M19: %d checks / %d failures. %d shots." % [count,failed,shots.size()])
	quit(1 if failed else 0)
