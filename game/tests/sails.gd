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
const Text = preload("res://ui/cindertide_text.gd")
var prefix := "user://testing/sails-%d" % OS.get_process_id()
var game
var count := 0
var failed := 0
var capture := false
var shots := {}
var village
var fights:=0
var pairs:=0
var boss_frames:=0
var saw_return:=false
var ticks:=0
var tower
var all_pair:=true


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
	test(img.save_png("user://m14-"+label+".png")==OK,"save "+label)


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


func _battle(arena: Node2D) -> void:
	fights += 1
	if arena.relay:
		pairs += 1
	arena.sound.volume = 0
	arena.set_paused(false)
	arena.assist = true
	var frame := 0
	var axis := 0
	var stage: int = game.s.stage
	while frame < 3500 and game.activity!=null and is_instance_valid(arena):
		if arena.paused:
			arena.set_paused(false)
		var foe: Warden = arena.foe
		var f: Fighter = arena.fighter
		var dx: float = foe.position.x-arena.hero.position.x
		var attack:=false
		var dir := 0
		if foe.health and f.health:
			if foe.state == Warden.Mode.WATCH or (f.mode == Fighter.Mode.FREE and absf(dx)>25 and
					(attack or foe.state != Warden.Mode.TELL or foe.tide == null)):
				dir = int(signf(dx))
			if foe.gold() and not attack:
				dir = 0
		if dir != axis:
			if axis:
				key(KEY_D if axis > 0 else KEY_A,false)
			axis = dir
			if axis:
				key(KEY_D if axis > 0 else KEY_A,true)
		if foe.health and f.health:
			if foe.tide and foe.tide.reversed:
				saw_return = true
			if foe.gold() and f.can_evade_within(1) and not f.dash_queue and foe.danger().intersects(f.hurt_box()):
				tap(KEY_K)
			elif attack:
				if absf(dx) < 30 and frame%4 == 0:
					tap(KEY_J)
			elif f.stored and not f.counter_queue:
				tap(KEY_L)
			if capture:
				if arena.relay and foe.gold() and arena.relay.reserve.health: await photo("pair")
				if foe.state==Warden.Mode.TELL and foe.phase==2 and foe.frame==12: await photo("admiral")
		frame += 1
		await tick()
	if axis:
		key(KEY_D if axis > 0 else KEY_A,false)
	ticks += frame
	if stage == 6:
		boss_frames += frame
	test(not game.activity,"timeout stage "+str(stage))


func _seed() -> void:
	var existing:=Journal.new(prefix)
	existing.store.clear()
	var old:=Journal.new(prefix)
	old.begin()
	for i in S.BATTLE: old.advance()
	old.victory(1,false)
	for i in 3: old.advance()
	old.leave(0)
	old.start_tower(0,0)
	old.chapter.state.seed=75103
	old.chapter.state.mark=M.SAILED
	old.chapter.state.items=[1,4]
	old.chapter.state.hp=31
	old.checkpoint()
	test(old.problem==OK,"v2 departure fixture")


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
	game=tower.activity
	test(game!=null,"voyage mounted")
	if game.panel=="pause": tap(KEY_ESCAPE)
	await tick(3)


func _verify() -> void:
	var disk:=Journal.new(prefix)
	test(game.journal.problem==OK and disk.problem==OK and disk.sea.state==game.s,"disk "+str(game.step))
	test(Sea.valid(game.s,disk.chapter.state),"validation "+str(game.step))
	test(disk.chapter.state.hp==31 and disk.chapter.state.items==[1,4],"tower inventory preserved")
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
		for i in 360:
			if (x-game.hero.position.x)*dir<=3 or game.movie: break
			if j<hops.size() and game.hero.position.x>=hops[j] and game.hero.is_on_floor():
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


func _duel(pair: bool) -> void:
	await _use(551 if game.step==C.SECOND else 225)
	if pair:
		tap(KEY_DOWN)
		await tick(2)
		await photo("preview")
		test(game.hud.overflows.is_empty(),"pair preview fits")
		tap(KEY_F2)
		await tick(2)
		test(game.hud.overflows.is_empty(),"English pair preview fits")
		tap(KEY_F2)
	await _pick("RELAY_RISK" if pair else ("CALM" if game.step==C.SECOND else "CT_BATTLE"))
	if not game.activity:
		test(false,"missing arena")
		return
	_verify()
	if fights==0:
		var room: Dictionary=game.activity.encounter.spec
		await _open()
		test(game.activity.encounter.spec==room,"fight reloaded")
		game.activity.set_paused(false)
		key(KEY_D,true)
		await tick(15)
		key(KEY_D,false)
		for i in 2100:
			if not game.activity: break
			await tick()
		test(game.panel=="retry","defeat preserved room")
		await _pick("LL_RETRY")
	await _battle(game.activity)
	test(game.panel=="reward","reward due")
	if game.panel!="reward": return
	var options: Array=game.sea.offers()
	_verify()
	if fights==2:
		await _open()
		test(game.panel=="reward" and options==game.sea.offers(),"stable offers")
	var id: int=options[0]
	await _pick("R"+str(id))
	test(game.s.items.has(id),"claimed charm")
	_verify()


func _shore(isle: int) -> void:
	if isle==0 and all_pair:
		mouse(46,88,true)
		mouse(46,88,false)
		await tick(3)
	else: await _pick("ISLE"+str(isle))
	await _movie()
	test(game.zone==isle and game.talk=="coast"+str(isle),"local tutorial")
	test(game.guard.tide!=null,"local opponent silhouette")
	await _skip()
	await _walk(111)
	await photo("land"+str(isle))
	for i in 360:
		if game.s.primed: break
		await tick()
	test(game.s.primed,"lit first station")
	_verify()
	if failed: return
	await _duel(false)
	if failed: return
	test(game.step==C.WORK,"work")
	match isle:
		0:
			await _walk(443,[267,327,388])
			await photo("crane")
			test(game.near(),"crane climb "+str(game.hero.position))
			tap(KEY_ENTER)
		1:
			await _walk(374,[269])
			for j in 360:
				if game.movie: break
				await tick()
			test(game.movie=="flip","wind turns sail")
		2:
			await _walk(322,[264])
			while not game.flashing(): await tick()
			tap(KEY_ENTER)
			await tick(3)
			test(game.s.ruler,"near calibration")
			_verify()
			await _open()
			test(game.s.ruler,"ruler reloaded")
			await _walk(420,[265,344])
			while not game.flashing(): await tick()
			await photo("gauges")
			tap(KEY_ENTER)
	await tick(2)
	await _movie()
	test(game.step==C.SECOND,"work complete "+str(game.hero.position))
	if failed: return
	await photo("work"+str(isle))
	await _duel(all_pair)
	if failed: return
	test(game.step==C.INSPECT and isle not in game.sea.evidence(),"no early evidence")
	await _use(670)
	test(game.talk=="clue"+str(isle),"only local evidence")
	await photo("evidence"+str(isle))
	await _skip()
	test(isle in game.sea.evidence(),"claim evidence")
	await _use(787)
	await _pick("DOCK_HP")
	await _movie()
	_verify()


func _cable(x: int,action: String) -> void:
	await _use(x)
	await _pick(action)
	await _movie()
	await _skip()
	_verify()


func _anchor(x: int,action: String) -> void:
	await _use(x)
	await _pick(action)
	await _movie()
	_verify()


func _tow() -> void:
	test(game.zone==5 and game.s.side,"enter tow slip")
	await _skip()
	await _anchor(120,"CT_HOOK")
	await _anchor(120,"CT_FREE")
	test(game.s.anchors==0,"early release")
	await _anchor(120,"CT_HOOK")
	await _anchor(305,"CT_HOOK")
	await tick(9)
	await photo("tow")
	await _anchor(120,"CT_FREE")
	test(game.s.ratchet==1,"first ratchet")
	await _open()
	await _skip()
	test(game.s.anchors==2 and game.s.ratchet==1,"tow resumed")
	await _anchor(305,"CT_FREE")
	test(game.s.ratchet==1,"keep safe notch")
	await _anchor(120,"CT_HOOK")
	await _anchor(305,"CT_FREE")
	test(game.talk=="winch" and game.sea.winch(),"earned winch")
	await _skip()
	test(not game.s.side,"back to deck")
	_verify()


func _fleet() -> void:
	test(game.zone==3 and game.step==C.OVERLAY,"three clues on deck")
	await _use(212)
	await tick(95)
	await photo("projection")
	await _movie()
	test(game.talk=="overlay","interpret chart")
	await _skip()
	await _cable(390,"CT_TEST")
	await _cable(197,"CT_TEST")
	test(game.s.probed==3,"both tested")
	await _cable(390,"CT_EASE")
	test(game.step==C.WALL,"buoy reset")
	await photo("fleet")
	await _cable(197,"CT_PIN")
	test(game.step==C.WHEEL,"wall secured")
	await _open()
	test(game.step==C.WHEEL,"wall held after reload")
	await _cable(390,"CT_EASE")
	test(game.step==C.TEMPLE,"temple open")
	if all_pair:
		await _use(551)
		await _pick("CT_SIDE")
		await _tow()
		test(game.step==C.TEMPLE,"temple retained")
	await _use(551)
	await _pick("CT_KING")
	await _skip()
	if not game.activity:
		test(false,"temple fight")
		return
	await _battle(game.activity)
	test(game.step==C.HOLD and game.talk=="adrift","saved before cutting")
	await photo("sattin")
	_verify()
	await _open()
	await _skip()
	await _walk(277)
	key(KEY_ENTER,true)
	await tick(36)
	key(KEY_ENTER,false)
	await tick(5)
	test(game.brake==0 and game.step==C.HOLD,"early release")
	if all_pair: tap(KEY_ENTER)
	else: key(KEY_ENTER,true)
	await tick(66)
	await photo("ferry")
	if all_pair:
		tap(KEY_ESCAPE)
		var frame: int=game.brake
		await tick(8)
		test(frame==game.brake and game.panel=="pause","freeze during rescue")
		tap(KEY_ESCAPE)
	await tick(105)
	test(game.brake==160 and game.step==C.HOLD,"wait for player")
	if all_pair: tap(KEY_ENTER)
	else: key(KEY_ENTER,false)
	await tick(4)
	await _movie()
	await _skip()
	test(game.step==C.STAIRS,"water fell")
	await _use(513)
	await photo("river")
	await _skip()
	test(game.panel=="end","second chapter complete")
	_verify()
	await _open()
	test(game.panel=="end","completed chapter restored")
	if not all_pair:
		await _pick("CT_SIDE")
		await _tow()
	test(game.panel=="end" and "CT_SIDE" not in game.rows(),"winch once")
	await _pick("CT_LOG")
	await photo("proof")
	await _pick("BT_SIDE")
	await tick(4)
	test(tower.zone==5 and not tower.activity,"previous chapter well")
	tap(KEY_ESCAPE)
	await tick(4)
	test(tower.panel=="end","leave well")
	tap(KEY_ENTER)
	await tick(4)
	game=tower.activity
	test(game.panel=="end" and game.sea.winch(),"previous chapter round trip")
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
				for c in row: test(font.glyphs.has(c),"glyph "+c)
	for seq in Text.PAGES.values():
		for suffix in seq: test(Text.LINES.has("LL_"+suffix) or OldText.LINES.has("LL_"+suffix),"speaker "+suffix)
	for route in [[0,1,2],[2,0,1]]:
		if failed: break
		all_pair=route[0]==0
		TranslationServer.set_locale("zh_CN" if all_pair else "en")
		_seed()
		await _open()
		test(game.talk=="intro" and game.s.style==0 and game.s.hp==100 and game.s.slot==1,"tower carry")
		await photo("intro")
		await _skip()
		await photo("chart" if all_pair else "chart-en")
		test(game.panel=="chart","chart")
		button(JOY_BUTTON_DPAD_DOWN)
		button(JOY_BUTTON_DPAD_UP)
		await _pick("CT_LOG")
		await _pick("BACK")
		for id in route:
			if failed: break
			await _shore(id)
		if not failed: await _fleet()
		if failed: break
		test(game.sea.evidence()==route,"chart order")
		var bad: Dictionary=game.s.duplicate(true)
		bad.isles=[2,2,1]
		test(not Sea.valid(bad,tower.s),"duplicate coast")
		bad=game.s.duplicate(true)
		bad.stage=2
		test(not Sea.valid(bad,tower.s),"impossible ending")
		village.queue_free()
		await tick(4)
	test(fights==14 and pairs==3 and boss_frames>0,"two full runs")
	var restart:=Journal.new(prefix)
	restart.begin()
	test(Journal.new(prefix).sea.state.is_empty() and Journal.new(prefix).chapter.state.is_empty(),"confirmed restart clears both chapters")
	restart.store.clear()
	await tick(4)
	OS.delay_msec(115)
	print("M14: %d checks / %d failures. %d battles, %d pairs."%[count,failed,fights,pairs])
	quit(1 if failed else 0)
