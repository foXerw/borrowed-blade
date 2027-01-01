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
const Text = preload("res://ui/foundry_text.gd")
var prefix := "user://testing/foundry-%d" % OS.get_process_id()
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
var hammered:=false
var caught:=0
var cleared:=0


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
	test(img.save_png("user://m16-"+label+".png")==OK,"save "+label)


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
	r.knots=0 if early else 5
	old.checkpoint()
	test(old.problem==OK,"v4 door fixture")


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
	river=coast.activity
	if river.panel=="end":
		test(river.rows()[0]=="FD_GO","foundry entry")
		tap(KEY_ENTER)
		await tick(6)
	game=river.activity
	test(game!=null,"chapter mounted")
	if game.panel=="pause": tap(KEY_ESCAPE)
	await tick(3)


func _verify() -> void:
	var disk:=Journal.new(prefix)
	test(disk.problem==OK and game.journal.problem==OK and disk.foundry.state==game.s,"disk "+str(game.s))
	test(Forge.valid(game.s,disk.river.state),"checkpoint "+str(game.step))
	test(disk.river.state.hp==51 and disk.river.state.bowls==2,"v4 inventory intact")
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


func _fight() -> void:
	await _use(game.target())
	await _pick("FD_FIGHT")
	await _skip()
	if not game.activity:
		test(false,"missing battle at "+str(game.step))
		return
	if early and not fights:
		key(KEY_D,true)
		await tick(22)
		key(KEY_D,false)
		for i in 2300:
			if not game.activity: break
			await tick()
		test(game.panel=="retry","defeat and retry")
		_verify()
		await _pick("LL_RETRY")
		await _open()
		test(game.activity!=null,"fight on reload")
	var a=game.activity
	var f: Fighter=a.fighter
	var w: Rival=a.foe
	var axis:=0
	var saw_pressure:=false
	fights+=1
	for frame in 4100:
		if not game.activity: break
		if a.paused: a.set_paused(false)
		var dir:=0
		var attack:=false
		var release:=false
		var dx: float=w.position.x-a.hero.position.x
		if w.health and f.health:
			if w.unbound():
				saw_pressure=true
				var pos: float=a.hero.position.x
				var i:=0 if not (w.released&1) else 1
				var dest: float=w.BLOCKS[i]
				if w.exposed>=0:
					dest=w.BLOCKS[w.exposed]
					if absf(pos-dest)<12:
						attack=true
				elif w.state in [Warden.Mode.TELL,Warden.Mode.LUNGE] and w.side>=0:
					dest=24 if i==0 else 296
				dir=int(signf(dest-pos)) if absf(pos-dest)>3 else 0
				if w.exposed>=0 and w.frame==20: await photo("band")
				if w.state==Warden.Mode.TELL and w.frame==22: await photo("palm")
			else:
				dir=int(signf(dx)) if absf(dx)>20 else 0
				if w.state==Warden.Mode.TELL and w.frame==13:
					await photo(["doll","smith","shadow"][w.role-9])
				if early and w.is_boss() and not f.stored:
					attack=false
				elif early and w.role==Rival.Role.COPY and f.stored:
					release=absf(dx)<36
				elif early and w.role==Rival.Role.SMITH and f.stored==null:
					attack=false
				else: attack=absf(dx)<30
				if early and w.gold(): dir=0
			if early and f.stored and f.stored.kind==K.HAMMER: hammered=true
		if axis!=dir:
			if axis: key(KEY_D if axis>0 else KEY_A,false)
			axis=dir
			if axis: key(KEY_D if axis>0 else KEY_A,true)
		if early and not w.unbound() and w.gold() and f.can_evade_within(1) and not f.dash_queue and w.danger().intersects(f.hurt_box()):
			tap(KEY_K)
		elif release and not f.counter_queue: tap(KEY_L)
		elif attack and frame%4==0: tap(KEY_J)
		await tick()
	if axis: key(KEY_D if axis>0 else KEY_A,false)
	if game.activity:
		print("timeout ",w.role," ",w.state," ",w.exposed," ",w.released," ",w.health," ",a.hero.position," ",f.health," ",f.stored)
	test(not game.activity and game.panel!="retry","won at "+str(game.step)+" "+game.panel)
	if not early: test(game.s.slot==-1,"no borrowing required")
	if saw_pressure: cleared+=1
	await tick(5)
	_verify()
	if not saw_pressure: await _reward()


func _reward() -> void:
	if game.step in Forge.LAMPS: await _use(Forge.LAMPS[game.step])
	var n: int=game.s.picks.size()
	test(game.panel=="reward" and game.forge.offering(),"pick at "+str(game.step))
	if game.panel!="reward": return
	if n==0:
		tap(KEY_ESCAPE)
		test(game.panel=="pause","pause before reward")
		await _pick("RESUME")
		await _open()
		test(game.panel=="reward","saved before granting")
		await photo("reward")
	var hp: int=game.s.hp
	var row:=n%2 if early else 2
	await _pick(game.rows()[row])
	test(not game.forge.pick(0) and game.s.picks.size()==n+1,"claimed once")
	test(game.forge.items().size()==(n+1 if early else 0),"rebuild loadout")
	test(game.s.hp==(hp if early else mini(100,hp+28)),"optional heal")
	_verify()
	if n in [0,5]:
		await _open()
		test(not game.panel and not game.forge.offering(),"cannot farm")
		if n==5:
			tap(KEY_ESCAPE)
			await _pick("BUILD")
			await photo("items")
			tap(KEY_ESCAPE)
			tap(KEY_ESCAPE)


func _visible() -> bool:
	var x: float=game.hero.position.x-game.scroll
	return 12<=x and x<=308


func _lesson() -> void:
	test(game.panel=="setup" and game.s.slot==river.s.slot and game.forge.items().is_empty(),"start loadout")
	await photo("setup")
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	test(game.s.style==2,"cycle technique")
	tap(KEY_RIGHT)
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	test(game.s.tier==4,"cycle tier")
	tap(KEY_RIGHT)
	await _pick("FD_GO")
	test(game.talk=="intro" and game.s.hp==100,"M15 to M16")
	mouse(40,161,true)
	mouse(40,161,false)
	await tick(3)
	test(game.page==2,"mouse")
	tap(KEY_F2)
	tap(KEY_F2)
	await photo("entry" if early else "entry-en")
	await _skip()
	for id in ([0,1] if early else [1,0]):
		await _use(game.BENCHES[id])
		await tick(75)
		await photo("model" if id==0 else "stuck")
		await _movie()
		_verify()
		if game.step==F.LESSON: await _open()
	test(game.s.seen==3 and game.lesson.leaves==[3,2] and game.lesson.strokes==[1,17],"muted contrast")
	await _skip()
	await _fight()
	if failed: return
	await _walk(584 if early else 27)
	test(_visible(),"turn back to pin")
	await _use(290)
	await _movie()
	test(game.lesson.exit_open() and game.step==F.ARCH,"third beat")
	await _skip()
	await _use(568)
	await _use(165,[123])
	await _movie()
	await photo("ruler")
	await _use(313)
	test(game.talk=="papers","orders")
	await _skip()
	await _fight()
	if failed: return
	await _use(537)
	await _skip()
	test(game.forge.has_orders(),"rubbings")
	_verify()
	await _open()
	await _use(626)


func _pit() -> void:
	await _use(172)
	await _skip()
	await _movie()
	await photo("line")
	await _skip()
	await _reward()
	await _use(467)
	await _movie()
	await _fight()
	if failed: return
	await _fight()
	if failed: return
	if early: test(game.s.slot==K.HAMMER,"carried hammer for pin")
	for j in ([0,1] if early else [1,0]):
		var x: int=game.CHAINS[j]
		await _use(x)
		await _pick("FD_STRIKE" if early and j==0 else "FD_WHEEL")
		await _movie()
		test(game.s.weights[j]==Forge.Weight.FREE,"free")
		await _use(x)
		await _pick("FD_HANG")
		await _movie()
		test(game.s.weights[j]==Forge.Weight.FREE,"cannot hang before support")
		await _use(x)
		await _pick("FD_HOLD")
		await _movie()
		_verify()
		await _open()
		test(game.s.weights[j]==Forge.Weight.HELD,"held across save")
		await _use(x)
		await _pick("FD_HANG")
		await _movie()
		_verify()
	test(game.step==F.CAGE and game.s.used==early,"both chains")
	await photo("pair")
	await _walk(811 if early else 31)
	test(_visible(),"walk past counterweights")
	await _use(625)
	await tick(88)
	await photo("cage")
	await _movie()
	await _skip()


func _return_road() -> void:
	await _use(190,[146])
	test(game.press,"hold pawl")
	await _walk(270)
	await _movie()
	test(game.talk=="claw","rebound")
	await _skip()
	await _reward()
	await _use(366)
	await _skip()
	await _use(462)
	button(JOY_BUTTON_DPAD_DOWN)
	button(JOY_BUTTON_DPAD_UP)
	await _pick("FD_READ" if early else "FD_KEEP")
	if early:
		await photo("letter")
		await _skip()
	test(game.s.read==early and game.step==F.PUSH,"optional letter")
	_verify()
	await _open()
	await _walk(737)
	test(game.step==F.DOOR and game.s.hp==100,"block against door")
	if failed: return
	await _fight()
	if failed: return
	test(game.step==F.HAND,"no bar")
	await _open()
	var held: int=game.s.slot
	test((held>=0)==early,"hand with full or empty slot")
	var sprite=game.hero.get_node("Hero")
	test(not sprite._combat and not sprite.imprint,"sheathe the blade even with a stored move")
	await _walk(138)
	await photo("hand")
	for k in [KEY_J,KEY_K,KEY_L]: tap(k)
	await tick(45)
	test(game.near() and game.step==F.HAND and game.s.slot==held,"no damage at threshold")
	tap(KEY_ESCAPE)
	await tick(9)
	test(not game.near() and not game.panel,"back off")
	await _walk(138)
	button(JOY_BUTTON_A)
	await tick(65)
	await photo("catch")
	await tick(113)
	await photo("bowls")
	await _movie()
	test(game.taps==3 and game.talk=="message","three voluntary taps")
	caught+=1
	await _skip()
	await _use(182)
	await _movie()
	await _skip()
	test(game.forge.has_nail() and game.s.slot==held,"sample separate from move")
	await _use(380)
	await _movie()
	await _skip()
	test(game.panel=="end","freight lift")
	_verify()
	await _open()
	test(game.panel=="end","city restored")
	await _pick("FD_RECORD")
	await photo("kit")
	await _pick("BACK")
	await _pick("FD_RIVER")
	await tick(4)
	game=river
	test(game.panel=="end","chapter three revisit")
	if early:
		await _pick("RV_SIDE")
		await _skip()
		tap(KEY_ESCAPE)
		await tick(3)
		await _pick("RV_LEAVE")
	else: await _pick("FD_GO")
	game=river.activity
	test(game.panel=="end","return from river")
	_verify()


func _combat_checks() -> void:
	var w:=Rival.new()
	var rules=preload("res://combat/sparring.tres").duplicate(true)
	w.reset(rules,Vector2(160,139),false)
	var hero=preload("res://actors/player/player.tscn").instantiate()
	var f:=Fighter.new(hero,rules)
	for id in K.values():
		w.configure(Rival.Role.COPY,false,id,0)
		w.enter(Warden.Mode.CHASE)
		w.step(1.0/60,Vector2(189,139))
		var danger:=w.danger()
		var face:=w.facing
		test(w.technique.kind==id,"observe "+str(id))
		w.observe((id+1)%K.size())
		for n in 120:
			w.step(1.0/60,Vector2(140,139))
			if w.state==Warden.Mode.TELL and w.pair.remaining==1: break
		test(w.pair.remaining==1 and w.facing==face and w.technique.kind==id and w.danger()==danger,"same replay "+str(id))
	w.configure(Rival.Role.SMITH,false,-1,0)
	var move:=w.echo_for(K.HAMMER)
	test([move.tell_ticks,move.windup,move.active,move.duration,move.reach,move.damage]==[46,9,6,30,22,44],"hammer timing")
	for d in [-1,1]:
		for x in [16,160,304]:
			hero.position=Vector2(x,139)
			f.mode=Fighter.Mode.FREE
			f.stored=move
			test(not f.capture(rules.rush) and f.stored==move,"keep hammer")
			f._cast(x+d*15)
			var center:=clampi(x+d*26,32,288)
			hero.position.x+=d*13
			for n in 30:
				f.frame=n
				if n>=9 and n<15: test(f.hit_box()==Rect2(center-22,97,44,42),"locked hammer footprint")
				else: test(not f.hit_box().has_area(),"hammer inactive")
			test(not f.stored and move.target==Vector2(0,139),"hammer consumed on whiff")
	w.configure(Rival.Role.SHADOW,false,-1,0)
	w.health=1
	w.take_hit(rules.rush,1)
	test(w.unbound() and not w.hurt_box().has_area() and not w.hit_box().has_area(),"disarm")
	for n in 2:
		w._aim(Vector2(160,139))
		w._contact()
	test(w.misses==2 and w.exposed<0,"two missed pushes")
	for i in [1,0]:
		var p:=Vector2(w.BLOCKS[i],139)
		w._aim(p)
		w._contact()
		var hit:=w.fastener()
		for n in w.OPEN_TICKS+8: w.step(1.0/60,p)
		test(not w.remove_band(hit),"late strike")
		w._aim(p)
		w._contact()
		f.stored=move
		hero.position=p-Vector2(26,0)
		f._cast(p.x)
		f.frame=10
		test(w.remove_band(f.hit_box()) and not w.remove_band(f.hit_box()),"cast releases exactly once")
	test(w.released==3 and w.health==0 and w.spent,"no final attack")
	hero.free()
	w.free()


func _run() -> void:
	_combat_checks()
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
	for route in [true,false]:
		early=route
		TranslationServer.set_locale("zh_CN" if early else "en")
		_seed()
		await _open()
		await _lesson()
		if failed: break
		await _pit()
		if failed: break
		await _return_road()
		if failed: break
		for name_ in ["seen","weights","slot","read","tier","hp","step","echo","picks","prepared"]:
			var bad: Dictionary=game.s.duplicate(true)
			bad[name_]=[3,1] if name_=="weights" else 999
			test(not Forge.valid(bad,river.s),"reject invalid "+name_)
		for ids in [[0,0,3,2,6,10],[1,0,3,2,6],[1,0,3,2,6,10,10]]:
			var wrong: Dictionary=game.s.duplicate(true)
			wrong.picks=ids
			test(not Forge.valid(wrong,river.s),"reject invalid reward order")
		village.queue_free()
		await tick(5)
	test(fights==10 and caught==2 and cleared==2 and hammered,"two complete routes")
	var fresh:=Journal.new(prefix)
	fresh.begin()
	test(Journal.new(prefix).foundry.state.is_empty(),"new game clears chapter")
	fresh.store.clear()
	await tick(6)
	OS.delay_msec(100)
	print("M16: %d checks / %d failures. %d battles."%[count,failed,fights])
	quit(1 if failed else 0)
