extends SceneTree
## Runs from the project and as a standalone external probe against the shipped
## EXE. All mutations use a private prefix beneath user://testing/.
const Village = preload("res://levels/lastlight.tscn")
const Chapter = preload("res://run/belltower.gd")
const Sea = preload("res://run/cindertide_story.gd")
const C = Sea.Step
const M = Chapter.Mark
const Fighter = preload("res://combat/swordsman.gd")
const OldText = preload("res://ui/lastlight_text.gd")
const Journal = preload("res://run/story.gd")
const S = Journal.Step
const Warden = preload("res://actors/warden/warden.gd")
const Keys = preload("res://run/bindings.gd")
const Type = preload("res://ui/pixel_type.gd")
const Words = preload("res://ui/words.gd")
const Text = preload("res://ui/river_text.gd")
var prefix := "user://testing/river-%d" % OS.get_process_id()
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
const Rival=preload("res://actors/warden/river_foe.gd")
const Work=Rival.Work
var tower
var coast
var early:=true
var returned:=false
var got:=[]
var both:=false
var manual:=false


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
	test(img.save_png("user://m15-"+label+".png")==OK,"save "+label)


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
	old.checkpoint()
	test(old.problem==OK,"v3 stairs fixture")


func _open() -> void:
	if is_instance_valid(village):
		village.queue_free()
		await tick(4)
	village=Village.instantiate()
	village.persist=false
	village.prefix=prefix
	root.add_child(village)
	current_scene=village
	await tick(4)
	test(village.panel=="end","departure in prologue")
	tap(KEY_ENTER)
	await tick(5)
	tower=village.tower
	if tower.panel=="end":
		test(tower.rows()[0]=="CT_GO","M13 continue")
		tap(KEY_ENTER)
		await tick(4)
	coast=tower.activity
	if coast.panel=="end":
		test(coast.rows()[0]=="RV_GO","chapter 3 entrance")
		tap(KEY_ENTER)
		await tick(5)
	game=coast.activity
	test(game!=null,"river mounted")
	if game.panel=="pause": tap(KEY_ESCAPE)
	await tick(3)


func _verify() -> void:
	var disk:=Journal.new(prefix)
	test(game.journal.problem==OK and disk.problem==OK and disk.river.state==game.s,"disk "+str(game.s))
	test(River.valid(game.s,disk.sea.state),"valid "+str(game.step))
	test(disk.chapter.state.hp==31 and disk.sea.state.step==C.STAIRS,"previous chapters")
	test(game.hud.overflows.is_empty(),"layout "+str(game.hud.overflows))


func _skip() -> void:
	if game.talk: tap(KEY_ESCAPE)
	await tick(3)


func _movie() -> void:
	for i in 185:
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


func _battle() -> void:
	var a=game.activity
	if a==null:
		test(false,"no arena for "+str(game.step))
		return
	fights+=1
	var axis:=0
	var f: Fighter=a.fighter
	var w: Rival=a.foe
	var nine:=w.is_boss()
	var saw_preview:=false
	var clock:=0
	var used:=false
	while game.activity and clock<5000:
		if a.paused: a.set_paused(false)
		var x: float=a.hero.position.x
		var dx:=w.position.x-x
		var dir:=0
		var attack:=false
		var cast:=false
		var dodge:=true
		if w.health and f.health:
			if f.stored and f.stored.kind not in got: got.append(f.stored.kind)
			if not nine:
				if w.state==Warden.Mode.WATCH or absf(dx)>24:
					dir=int(signf(dx))
				if early:
					cast=f.stored!=null
					if w.gold(): dir=0
				else:
					dodge=false
					attack=absf(dx)<29
			elif w.work==Work.DUEL:
				if absf(dx)>19: dir=int(signf(dx))
				if early and not f.stored and w.gold(): dir=0
				else: attack=absf(dx)<29
				if early and w.state==Warden.Mode.TELL and w.frame==18: await photo("shears")
			elif w.work==Work.BASKET:
				if not returned and early:
					if w.loops: returned=true
					var wrong: int=w.POSTS[1-w.plate]
					if not returned: dir=int(signf(wrong-x)) if absf(wrong-x)>5 else 0
				if returned or not early:
					var p: int=w.POSTS[w.plate]
					dir=int(signf(p-x)) if absf(p-x)>5 else 0
				if w.frame==23: await photo("basket")
			elif w.work==Work.PREVIEW:
				saw_preview=true
				test(not w.hit_box().has_area(),"preview safe")
			elif not early:
				if w.work==Work.TIRED:
					manual=true
					var p: int=w.POSTS[0 if not w.cut else 1]
					dir=int(signf(p-x)) if absf(p-x)>6 else 0
					attack=absf(p-x)<13
				else:
					if absf(dx)>19: dir=int(signf(dx))
					attack=absf(dx)<30
			else:
				var p: int=54 if not (w.loose&1) else 266
				if w.loose==3:
					p=160
					if absf(x-p)<2 and not used:
						cast=f.stored!=null
						if cast and f.mode==Fighter.Mode.FREE: used=true
				if w.loose!=3 and w.locked and absf(w.aim-p)<26:
					p=160
				dir=int(signf(p-x)) if absf(p-x)>1 else 0
				if w.loose==3 and w.cut==0 and w.frame==5: await photo("ties")
				if w.cut==3: both=true
		if dir!=axis:
			if axis: key(KEY_D if axis>0 else KEY_A,false)
			axis=dir
			if axis: key(KEY_D if axis>0 else KEY_A,true)
		if dodge and w.gold() and f.can_evade_within(1) and not f.dash_queue and w.danger().intersects(f.hurt_box()):
			tap(KEY_K)
		elif attack and clock%4==0: tap(KEY_J)
		elif cast and not f.counter_queue: tap(KEY_L)
		if nine and w.cut==3 and early and used: both=true
		clock+=1
		await tick()
	if axis: key(KEY_D if axis>0 else KEY_A,false)
	if game.activity:
		print("battle timeout ",w.role," ",w.work," ",w.loose," ",w.cut," ",w.health," ",a.hero.position," held ",f.stored)
	test(not game.activity and game.panel!="retry","won battle "+str(fights)+" at "+str(game.step)+" "+game.panel)
	if nine: test(saw_preview,"flipped mat")
	await tick(5)


func _bank() -> void:
	await photo("bank")
	await _skip()
	if early:
		await _walk(709)
		test(game.hero.position.x>731,"shallow returns to post")
		await _open()
		await _skip()
	await _use(398,[749,640,532])
	if failed: return
	await _pick("CT_BATTLE")
	if early:
		key(KEY_D,true)
		await tick(20)
		key(KEY_D,false)
		for i in 2300:
			if not game.activity: break
			await tick()
		test(game.panel=="retry","death")
		_verify()
		await _pick("LL_RETRY")
	await _battle()
	if failed: return
	_verify()
	await _use(201)
	await _movie()
	await photo("home")
	await _skip()
	await _use(80)
	await _movie()
	test(game.talk=="cart","meet cart")
	await _skip()


func _cart() -> void:
	await _walk(906)
	await photo("cart")
	key(KEY_A,true)
	await tick(104)
	key(KEY_A,false)
	await tick(245)
	test(game.cart.x==870,"wheel rolls back")
	await _walk(906)
	await _walk(670)
	test(game.s.stop==Stop.FIRST,"first block "+str(game.hero.position)+" "+str(game.cart.x))
	if failed: return
	_verify()
	await _use(670)
	await _skip()
	test(game.s.stop==Stop.HELPING,"join")
	await _open()
	await _walk(422)
	test(game.s.stop==Stop.SECOND,"second block")
	_verify()
	await photo("help")
	await _walk(316)
	test(game.s.stop==Stop.HELD,"handoff")
	await _skip()
	await _use(185,[237])
	if failed: return
	test(game.s.stop==Stop.OPEN,"latch")
	_verify()
	await _open()
	await tick(240)
	await _skip()
	test(game.step==R.FORK,"parked")
	_verify()
	await _use(65)


func _rope() -> void:
	await _pick("RV_SIDE")
	await _skip()
	for n in 5:
		if n==2:
			tap(KEY_ESCAPE)
			await tick(3)
			await _pick("RV_LEAVE")
			if early: await _use(65)
			await _pick("RV_SIDE")
			test(game.s.knots==2,"rope after exit")
		await _use(game.TRIALS[n])
		if n==1:
			await _pick("RV_TIGHT")
			await _movie()
			test(game.s.knots==1,"wrong spacer")
			await _use(261)
		if n==4:
			await _pick("RV_DROP")
			await _movie()
			test(game.s.knots==4,"unsafe handoff")
			await photo("shed")
			await _use(345)
		await _pick(["RV_SOAK","RV_PALM","RV_DRY","RV_SOAK","RV_SWAP"][n])
		await _movie()
		_verify()
		test(game.s.knots==n+1,"test "+str(n))
		if n==3: await _open()
		if failed: return
	await _skip()
	test(not game.s.side and game.s.knots==5,"knot delivered")
	if early: await _use(65)
	test("RV_SIDE" not in game.rows(),"no duplicate knot")


func _cabin() -> void:
	await _pick("RV_SHIP")
	await _use(603)
	await _pick("CT_BATTLE")
	await _battle()
	if failed: return
	await _use(470,[512])
	await _use(320)
	_verify()
	if early:
		await _use(210,[250])
		test(game.s.duck,"wooden duck")
		await _open()
	await _use(113)
	await tick(76)
	await photo("hull")
	await _movie()
	test(game.talk==("duck" if early else "pip"),"gift")
	await _skip()
	await _use(42)
	await _skip()
	_verify()


func _camp() -> void:
	for j in 3:
		await _use(177)
		if j==0:
			await _use(335)
			await _pick("CT_BATTLE")
			await _battle()
			if failed: return
		await _use(game.DOORS[j],[160] if j==1 else [])
		await _movie()
		test(game.s.homes==j and game.step==R.RETURN,"must return")
		_verify()
		if j==1: await _open()
		await _use(440)
		await _skip()
		test(game.s.homes==j+1,"checked")
		_verify()
		if failed: return
	await _use(406)
	await _movie()
	_verify()
	await _open()
	await _use(406)
	await _movie()
	await _skip()
	await photo("camp")
	_verify()
	test(game.step==R.GATE and game.s.bowls==2,"two bowls")
	await _use(74)
	await _pick("RV_DUEL")
	await _skip()
	await _battle()
	if failed: return
	await _movie()
	await photo("cloth")
	await _skip()
	_verify()
	test(game.step==R.END and game.panel=="end","cloth")
	await _open()
	test(game.panel=="end","resume after ending")
	if not early: await _rope()
	await _pick("RV_LOG")
	await _pick("BACK")
	await _pick("RV_PIER")
	await tick(5)
	test(coast.panel=="end" and "CT_SIDE" in coast.rows(),"return raft")
	game=coast
	await _pick("CT_SIDE")
	await _skip()
	tap(KEY_ESCAPE)
	await tick(4)
	await _pick("CT_POST")
	game=coast.activity
	test(game.panel=="end" and game.s.knots==5,"return from slip")
	_verify()
	await _pick("RV_PIER")
	await tick(5)
	game=coast
	await _pick("CT_LOG")
	await _pick("BT_SIDE")
	await tick(5)
	test(tower.zone==5 and not tower.activity,"tower well")
	tap(KEY_ESCAPE)
	await tick(4)
	tap(KEY_ENTER)
	await tick(6)
	coast=tower.activity
	game=coast.activity
	test(game.panel=="end" and game.s.knots==5,"return from well")
	_verify()


func _rules() -> void:
	var w:=Rival.new()
	var book=preload("res://combat/sparring.tres").duplicate(true)
	w.reset(book,Vector2(150,139),false)
	for role in [6,7]:
		w.configure(role,false,0,0)
		var move:=w.echo_for(role-1)
		var values: Array=[36,5,7,25,44,34] if role==6 else [42,6,16,34,72,37]
		test([move.tell_ticks,move.windup,move.active,move.duration,move.reach,move.damage]==values,"move rules")
		w.enter(Warden.Mode.CHASE)
		w.step(1.0/60,Vector2(190,139))
		var zone:=w.danger()
		for frame in move.tell_ticks-1:
			w.step(1.0/60,Vector2(114,139))
			test(w.danger()==zone and not w.hit_box().has_area(),"frozen tell")
		w.step(1.0/60,Vector2(114,139))
		test(w.hit_box()==zone,"active footprint")
		if role==7:
			test(move.return_box(13).get_center().x==72,"outward turnaround")
			test(move.return_box(21).get_center().x==-16,"past caster")
	w.configure(8,false,0,0)
	w.take_hit(book.rush,1)
	w.health=2
	w.take_hit(book.rush,1)
	test(w.work==Work.BASKET and not w.hit_box().has_area(),"disarmed on threshold")
	for i in 1800: w.step(1.0/60,Vector2(160,139))
	test(w.work==Work.BASKET and not w.hurt_box().has_area(),"basket has no timeout")
	w.work=Work.AXLE
	w.aim=160
	for i in 2: w._loosen()
	test(w.missed==2 and w.loose==0,"hint after two misses")
	test(not w.unpin(Rect2(0,0,320,180),true),"outer wraps first")
	w.free()


func _run() -> void:
	_rules()
	Keys.install("")
	Words.install(false)
	capture="--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var font:=Type.new()
	for pair in Text.LINES.values():
		for line in pair:
			for row in line.split("|"):
				test(font.width(row)<=273,"width "+row)
				for c in row: test(font.glyphs.has(c),"glyph "+c)
	for seq in Text.PAGES.values():
		for suffix in seq: test(Text.LINES.has("LL_"+suffix) or OldText.LINES.has("LL_"+suffix),"speaker "+suffix)
	for path in [true,false]:
		early=path
		TranslationServer.set_locale("zh_CN" if early else "en")
		_seed()
		await _open()
		test(game.talk=="bank","third chapter")
		mouse(34,163,true)
		mouse(34,163,false)
		await tick(2)
		test(game.page==2,"mouse dialogue")
		tap(KEY_F2)
		tap(KEY_F2)
		if not early: await photo("bank-en")
		await _bank()
		if failed: break
		await _cart()
		if failed: break
		button(JOY_BUTTON_DPAD_DOWN)
		button(JOY_BUTTON_DPAD_UP)
		if early: await _rope()
		if failed: break
		await _cabin()
		if failed: break
		await _camp()
		if failed: break
		for field in ["homes","bowls","stop","boards","knots","slot","hp","step"]:
			var bad: Dictionary=game.s.duplicate(true)
			bad[field]=0 if field in ["homes","bowls","stop","boards"] else 999
			test(not River.valid(bad,coast.s),"reject "+field)
		village.queue_free()
		await tick(5)
	test(5 in got and 6 in got,"both captures "+str(got))
	test(both and manual and returned,"hub / ordinary slash / loop "+str([both,manual,returned]))
	test(fights==8,"two full runs")
	var again:=Journal.new(prefix)
	again.begin()
	test(Journal.new(prefix).river.state.is_empty(),"new story clears river")
	again.store.clear()
	await tick(6)
	OS.delay_msec(110)
	print("M15: %d checks / %d failures. %d battles."%[count,failed,fights])
	quit(1 if failed else 0)
