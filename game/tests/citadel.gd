extends SceneTree
## Runs from the project and as a standalone external probe against the shipped
## EXE. All mutations use a private prefix beneath user://testing/.
const Village = preload("res://levels/lastlight.tscn")
const Chapter = preload("res://run/belltower.gd")
const Sea = preload("res://run/cindertide_story.gd")
const C = Sea.Step
const M = Chapter.Mark
const Fighter = preload("res://combat/swordsman.gd")
const Journal = preload("res://run/story.gd")
const S = Journal.Step
const Warden = preload("res://actors/warden/warden.gd")
const Keys = preload("res://run/bindings.gd")
const Type = preload("res://ui/pixel_type.gd")
const Words = preload("res://ui/words.gd")
const Text = preload("res://ui/citadel_text.gd")
var prefix := "user://testing/citadel-%d" % OS.get_process_id()
var game
var count := 0
var failed := 0
var capture := false
var shots := {}
var village
var fights:=0
const River=preload("res://run/river.gd")
const R=River.Step
const Stop=River.Cart.Stop
const Forge=preload("res://run/foundry.gd")
const F=Forge.Step
const Rival=preload("res://actors/warden/foundry_foe.gd")
const K=Rival.K
var tower
var coast
var river
var early:=true
var walk_only:=false
const Layout = preload("res://art/path_layout.gd")
const City=preload("res://run/citadel.gd")
const King=preload("res://actors/warden/orsen.gd")
const P=City.Step
var forge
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
	test(img.save_png("user://m18-"+label+".png")==OK,"save "+label)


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


func _seed() -> void:
	var existing:=Journal.new(prefix)
	existing.store.clear()
	var old:=Journal.new(prefix)
	old.begin()
	for i in S.BATTLE: old.advance()
	old.victory(-1,false)
	for i in 3: old.advance()
	old.leave(0)
	old.start_tower(0,0)
	old.chapter.state.seed=75103
	old.chapter.state.mark=M.SAILED
	old.chapter.state.items=[1,4]
	old.chapter.state.hp=31
	test(old.sea.embark(old.chapter.state),"voyage")
	var s:=old.sea.state
	s.isles=[0,1,2]
	s.stage=6
	s.step=C.STAIRS
	s.probed=3
	s.briefed=true
	s.items=[1,4] if early else []
	test(old.river.start(s),"v4 river")
	var r:=old.river.state
	r.step=R.END
	r.stop=Stop.PARKED
	r.boards=3
	r.bowls=2
	r.homes=3
	r.hp=51
	r.slot=K.SNIP if early else -1
	r.knots=0
	test(old.foundry.start(r),"M16")
	old.foundry.state.merge({"step":F.END,"prepared":true,"seen":3,"weights":[3,3],
		"slot":K.HAMMER if early else -1,"picks":[1,0,3,2,6,10]},true)
	old.checkpoint()
	test(old.problem==OK,"write foundry checkpoint")


func _open() -> void:
	if is_instance_valid(village):
		village.queue_free()
		await tick(5)
	village=Village.instantiate()
	village.persist=false
	village.prefix=prefix
	root.add_child(village)
	current_scene=village
	await tick(5)
	tap(KEY_ENTER)
	await tick(7)
	tower=village.tower
	_returned()
	if not game:
		game=forge
		test(game.panel=="end" and game.rows()[0]=="KC_GO","v5 arrival")
		tap(KEY_ENTER)
		await tick(6)
		game=forge.activity
	if game.panel=="pause": tap(KEY_ESCAPE)
	_verify()


func _returned() -> void:
	coast=tower.activity
	river=coast.activity
	forge=river.activity
	game=forge.activity


func _verify() -> void:
	var disk:=Journal.new(prefix)
	test(disk.problem==OK and game.journal.problem==OK and disk.city.state==game.s,"disk "+str(game.s))
	test(City.valid(game.s,disk.foundry.state,game.gear()),"cursor "+str(game.s))
	test(disk.foundry.state.picks==[1,0,3,2,6,10],"foundry preserved")
	test(game.hud.overflows.is_empty(),"layout "+str(game.hud.overflows))


func _skip() -> void:
	if game.talk: tap(KEY_ESCAPE)
	await tick(3)


func _movie() -> void:
	for i in 370:
		if not game.movie: break
		await tick()
	await tick(4)
	test(not game.movie,"movie finished")


func _pick(key_name: String) -> void:
	var options: Array=game.rows()
	var idx:=options.find(key_name)
	test(idx>=0,"find "+key_name+" in "+str(options))
	if idx<0: return
	for i in posmod(idx-game.selection,options.size()): tap(KEY_DOWN)
	tap(KEY_ENTER)
	await tick(3)


func _walk(x: int,hops: Array=[]) -> void:
	var dir:=signi(x-roundi(game.hero.position.x))
	var k:=KEY_D if dir>0 else KEY_A
	var j:=0
	if absf(game.hero.position.x-x)>3:
		key(k,true)
		for i in 700:
			if (x-game.hero.position.x)*dir<=3 or game.movie: break
			if j<hops.size() and (game.hero.position.x-hops[j])*dir>=0 and game.hero.is_on_floor():
				key(KEY_SPACE,false)
				key(KEY_SPACE,true)
				j+=1
			await tick()
		key(k,false)
		key(KEY_SPACE,false)
	await tick(26 if hops else 6)


func _use(x: int,hops: Array=[]) -> void:
	await _walk(x,hops)
	test(game.near(),"at %s for %d goal %s zone %d"%[game.hero.position,x,game.goal(),game.zone])
	tap(KEY_ENTER)
	await tick(3)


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



func _win() -> void:
	if not game.activity:
		test(false,"missing duel")
		return
	var a=game.activity
	var f: Fighter=a.fighter
	var axis:=0
	var stages:=0
	fights+=1
	for frame in 5800:
		if not game.activity: break
		if a.paused: a.set_paused(false)
		var w=a.foe
		var dir:=0
		var attack:=false
		var pos: float=a.hero.position.x
		var dx: float=w.position.x-pos
		if w.health and f.health:
			if capture and frame==35 and fights<4: await photo(["","table","lower","upper"][fights])
			if w is King: stages|=1<<(w.phase-1)
			if w is King and w.phase==3:
				var dest: float=King.POSTS[w.next_post()]
				if w.exposed>=0:
					dest=King.POSTS[w.exposed]
					attack=absf(pos-dest)<14
					if w.frame==17: await photo("pins")
				elif w.state in [Warden.Mode.TELL,Warden.Mode.LUNGE]:
					dest=clampf(w.locked_at+(-56 if w.locked_at>160 else 56),16,304)
				dir=int(signf(dest-pos)) if absf(dest-pos)>3 else 0
			else:
				dir=int(signf(dx)) if absf(dx)>19 else 0
				attack=absf(dx)<30
				if w is King:
					if w.phase==2: attack=attack and w.hurt_box().has_area()
					if w.state==Warden.Mode.TELL and w.frame==15: await photo("crown"+str(w.phase))
					if w.state==Warden.Mode.TELL and w.frame>10:
						attack=false
						if w.technique.pillar() or w.technique.kind==K.HAMMER:
							dir=1 if w.locked_at<160 else -1
						elif not early and absf(dx)<60: dir=-int(signf(dx))
				if a.relay and frame==80: await photo("relay")
		if axis!=dir:
			if axis: key(KEY_D if axis>0 else KEY_A,false)
			axis=dir
			if axis: key(KEY_D if axis>0 else KEY_A,true)
		if not walk_only and w.gold() and f.can_evade_within(1) and not f.dash_queue and w.danger().intersects(f.hurt_box()):
			tap(KEY_K)
		elif early and f.stored and not f.counter_queue and absf(dx)<35 and w.hurt_box().has_area(): tap(KEY_L)
		elif attack and frame%4==0: tap(KEY_J)
		await tick()
	if axis: key(KEY_D if axis>0 else KEY_A,false)
	if game.activity: print("timeout ",a.foe.phase," ",a.foe.health," ",f.health," ",a.hero.position)
	test(not game.activity and game.panel!="retry","won at "+str(game.step)+" "+game.panel)
	if stages: test(stages==7,"all three phases")
	await tick(5)
	_verify()


func _reward() -> void:
	await _skip()
	test(game.panel=="reward","reward available")
	if game.panel!="reward": return
	await _pick(game.rows()[0] if early else "HEAL")
	test(not game.city.pick(0),"one reward per post")
	_verify()


func _kitchen() -> void:
	await _open()
	await photo("setup")
	test(game.panel=="setup" and game.s.slot==(K.HAMMER if early else -1),"starter move")
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	test(game.s.style==2,"technique")
	tap(KEY_RIGHT)
	mouse(123,58,true)
	mouse(123,58,false)
	await tick(4)
	test(game.talk=="INTRO","start with mouse")
	tap(KEY_F2)
	tap(KEY_F2)
	await _reward()
	await _use(72)
	await tick(48)
	await photo("kitchen")
	await _movie()
	await _skip()
	for i in 2:
		await _use(game.DESKS[i])
		await _skip()
		_verify()
	await _use(530)
	await _pick("FD_FIGHT")
	await _open()
	await _win()
	if failed: return
	await _use(582)
	await _skip()
	for x in [714,774,654]:
		await _use(x)
		_verify()
		if x==714: await _open()
	await photo("plugs")
	await _use(782)
	await _skip()
	await _movie()
	await _skip()
	await _use(834)
	await _reward()
	test(game.step==P.GALLERY,"reached gallery")
	_verify()


func _side(id: int) -> void:
	await _use(38)
	test(game.panel=="sides","ferry")
	var cursor: int=game.step
	var ferry_x:=roundi(game.hero.position.x)
	await _pick(game.PAIR_NAMES[id])
	await tick(8)
	if id==0:
		game=tower
		test(game.s.well,"well entered")
		await _use(143)
		await _pick("BT_WELL0")
		await _path(game.activity,5)
		await tick(10)
		await _use(204)
		await _movie()
		await _use(204)
		await _skip()
		await tick(100)
		await _use(204)
		await _movie()
		await _skip()
	elif id==1:
		game=tower.activity
		await _skip()
		for pair in [[120,"CT_HOOK"],[305,"CT_HOOK"],[120,"CT_FREE"],[120,"CT_HOOK"],[305,"CT_FREE"]]:
			await _use(pair[0])
			await _pick(pair[1])
			await _movie()
		await _skip()
	else:
		game=tower.activity.activity
		await _skip()
		for n in 5:
			await _use(game.TRIALS[n])
			await _pick(["RV_SOAK","RV_PALM","RV_DRY","RV_SOAK","RV_SWAP"][n])
			await _movie()
		await _skip()
	await tick(10)
	_returned()
	test(game.step==cursor and game.gear() & (1<<id)!=0,"returned to same checkpoint")
	test(absf(game.hero.position.x-ferry_x)<2,"return to departure point")
	if game.panel=="archive": await _pick("KC_RETURN")
	_verify()


func _gates() -> void:
	await _use(612)
	test(game.step==P.GALLERY,"cannot leave without testing")
	await _use(488)
	test(game.panel=="sides","gate blocked")
	await photo("missing")
	await _pick("BACK")
	for id in [1,0]:
		await _use(game.LEVERS[id])
		await tick(94)
		await photo("model"+str(id))
		await _movie()
		await _skip()
		_verify()
	await _side(0)
	if failed: return
	await _side(1)
	if failed: return
	test(game.gear()==3 and game.s.tried==3,"saved two gates")
	await _use(612)
	await _skip()
	await _use(145)
	await _pick("FD_FIGHT")
	await _win()
	if failed: return
	for i in 4:
		await _use(game.WATCH[i])
		await _skip()
		if i==1: await _open()
		_verify()
	await photo("stairs")
	await _use(606)
	await _pick("FD_FIGHT")
	await _win()
	if failed: return
	await _use(739)
	await photo("orsen")
	tap(KEY_ENTER)
	tap(KEY_UP)
	test(game.talk=="ORSEN" and game.page==0,"review before the push")
	await _skip()
	await _movie()
	await _skip()
	await _use(388)
	await _movie()
	await _reward()
	await _open()
	test(game.step==P.GATE and game.city.items().size()==(6 if early else 0),"charms at gate")
	await _use(282)
	await _pick("FD_FIGHT")
	await _win()
	if failed: return
	await tick(116)
	await photo("spoons")
	await _movie()
	await _skip()
	await _skip()
	test(game.step==P.CHOOSE and game.s.seen==0,"saved before commitment")
	_verify()


func _morning(id: int) -> void:
	await _use(game.LEVERS[id])
	test(game.panel=="confirm","explicit choice")
	await _pick("KC_PREVIEW")
	await _movie()
	await _skip()
	await _use(game.LEVERS[id])
	tap(KEY_ESCAPE)
	await tick(80)
	test(game.s.ending==-1 and game.step==P.CHOOSE,"cancel returns to gate")
	await _use(game.LEVERS[id])
	await photo("choice"+str(id))
	button(JOY_BUTTON_A)
	await tick(4)
	test(game.s.ending==id,"start morning")
	await _open()
	for name_ in City.EPISODES[id]:
		test(game.action==name_,"beat "+name_)
		await _skip()
		await _use(game.target())
		if game.panel=="shift":
			if name_=="STONE":
				await _pick("KA_NEXT")
				test(game.action=="STONE" and not game.movie,"wait for worker")
				await _use(game.target())
			await _pick("KA_WAIT" if name_=="STONE" else "KA_"+name_)
		if game.movie:
			await tick(38)
			if name_ in ["OPEN","CHILD","DOOR","SHOP","TAKE"]: await photo(name_.to_lower())
			await _movie()
			if game.talk=="FINAL": await photo("sunrise"+str(id))
		elif game.action=="SATTIN": await photo("credits")
		_verify()
		if failed: return
		if name_ in ["LEFT","SQUARE","LOOSE"]: await _open()
	await _skip()
	test(game.panel=="archive" and game.s.seen & (1<<id)!=0 and game.s.ending==-1,"finish "+str(id))
	await photo("end"+str(id))
	await _pick("KC_RETURN")


func _guard_rematch() -> void:
	# Lose with ordinary inputs, then ask for help without replacing any ending.
	var before: Dictionary=game.s.duplicate(true)
	test(not game.activity.lamps,"normal rematch")
	key(KEY_D,true)
	await tick(12)
	key(KEY_D,false)
	for i in 3600:
		if not game.activity: break
		if game.activity.paused: game.activity.set_paused(false)
		await tick()
	test(not game.activity and game.panel=="retry","lost crown practice")
	if game.activity: return
	test(game.s==before and game.s.seen==7,"saved endings survive a loss")
	await _pick("LL_GUARD")
	test(game.activity and game.activity.lamps==2,"two lamps on crown")
	test(game.s==before,"retry leaves chapter inventory intact")
	_verify()


func _last() -> void:
	var snapshot: Dictionary=game.s.duplicate(true)
	test(not game.city.begin_ending(2,game.gear()),"no shift before all routes")
	await _morning(0)
	if failed: return
	await _morning(1)
	if failed: return
	await _side(2)
	if failed: return
	test(game.gear()==7,"optional equipment complete")
	await _morning(2)
	if failed: return
	await _open()
	test(game.s.seen==7 and game.panel=="archive","all three saved")
	await _pick("KC_AGAIN")
	await _pick("KC_HOME")
	await _skip()
	tap(KEY_ESCAPE)
	await _pick("KC_SKIP")
	await _pick("KC_SKIP")
	await _skip()
	test(game.s.seen==7,"skip and record")
	await _pick("KC_REPLAY")
	early=false
	if "--lamps" in OS.get_cmdline_user_args():
		await _guard_rematch()
		if failed: return
	await _win()
	test(game.s.seen==7 and game.step==P.CHOOSE,"practice boss")
	for k in ["hp","slot","picks","entry","messages","tried"]:
		test(game.s[k]==snapshot[k],"replay kept "+k)
	_verify()


func _run() -> void:
	Keys.install("")
	Words.install(false)
	capture="--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var font:=Type.new()
	for pair in Text.LINES.values():
		for line in pair:
			for row in line.split("|"):
				test(font.width(row)<=273,"width "+row)
				for ch in row: test(font.glyphs.has(ch),"glyph "+ch)
	for seq in Text.PAGES.values():
		for suffix in seq: test(Text.LINES.has("LL_"+suffix),"key "+suffix)
	var english: bool="--english" in OS.get_cmdline_user_args()
	walk_only="--walk-only" in OS.get_cmdline_user_args()
	early=not english and not walk_only
	TranslationServer.set_locale("en" if english else "zh_CN")
	if not failed:
		_seed()
		await _kitchen()
		if not failed: await _gates()
		if not failed: await _last()
		if not failed:
			test(fights==5 and paths==1,"four victories and boss rematch")
			var fresh:=Journal.new(prefix)
			fresh.begin()
			test(Journal.new(prefix).city.state.is_empty(),"new story resets endings")
			fresh.store.clear()
		village.queue_free()
	await tick(6)
	OS.delay_msec(100)
	print("M17: %d checks / %d failures. %d battles."%[count,failed,fights])
	quit(1 if failed else 0)
