extends SceneTree
## Runs from the project and as a standalone external probe against the shipped
## EXE. All mutations use a private prefix beneath user://testing/.
const Village = preload("res://levels/lastlight.tscn")
const Title = preload("res://levels/front.tscn")
const Journal = preload("res://run/story.gd")
const S = Journal.Step
const Warden = preload("res://actors/warden/warden.gd")
const Keys = preload("res://run/bindings.gd")
const Type = preload("res://ui/pixel_type.gd")
const Words = preload("res://ui/words.gd")
const Text = preload("res://ui/lastlight_text.gd")
var prefix := "user://testing/lastlight-%d" % OS.get_process_id()
var game
var count := 0
var failed := 0
var capture := false
var shots := {}
var motion_ticks := 0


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
	test(img.save_png("user://m12-"+label+".png")==OK,"save "+label)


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


func _open() -> void:
	if is_instance_valid(game):
		game.queue_free()
		await tick(3)
	game = Village.instantiate()
	game.persist = false
	game.prefix = prefix
	root.add_child(game)
	current_scene = game
	await tick(4)
	if game.panel == "pause": tap(KEY_ESCAPE)
	game.sound.volume = 0


func _verify(step: int) -> void:
	var fresh := Journal.new(prefix)
	test(fresh.problem==OK and fresh.step==step, "disk expected %d got %d" % [step,fresh.step])
	test(fresh.has_slip()==(step>=S.SWORD) and fresh.has_sword()==(step>=S.ARMED) and fresh.has_tag()==(step>=S.LATCH),"possessions %d"%step)


func _reload(step: int) -> void:
	_verify(step)
	var revision: int = game.journal.generation
	await _open()
	test(game.panel=="load","resume offered at %d"%step)
	tap(KEY_ENTER)
	await tick(3)
	test(game.journal.generation==revision and game.scene_step==step,"no repeat rewards on load")


func _walk(dest: int, jump_at := -1) -> void:
	var dir := 1 if game.hero.position.x<dest else -1
	var k := KEY_D if dir==1 else KEY_A
	key(k,true)
	for i in 240:
		if (dest-game.hero.position.x)*dir<=4 or game.talk: break
		if jump_at>=0 and game.hero.position.x>=jump_at:
			key(KEY_SPACE,true)
			jump_at = -1
		await tick()
		motion_ticks += 1
	key(KEY_SPACE,false)
	key(k,false)
	await tick(10)
	test(absf(game.hero.position.x-dest)<12,"reach %d, at %s, phase %d talk %s"%[dest,game.hero.position,game.scene_step,game.talk])


func _skip() -> void:
	if game.talk: tap(KEY_ESCAPE)


func _act(expected: String,n:=3) -> void:
	test(game.focus()==expected,"prompt %s got %s at %s" % [expected,game.focus(),game.hero.position])
	tap(KEY_ENTER)
	await tick(n)


func _travel() -> void:
	test(game.talk=="supper","opening")
	await photo("home")
	tap(KEY_ENTER)
	tap(KEY_F2)
	await tick(2)
	test(game.page==2 and TranslationServer.get_locale()=="en","translation preserves page")
	await photo("home-en")
	tap(KEY_F2)
	_skip()
	mouse(232,110,true)
	await tick(33)
	mouse(232,110,false)
	await tick(7)
	test(game.focus()=="PICK","pointer movement")
	button(JOY_BUTTON_A)
	await tick(4)
	test(game.movie=="nut" and game.hero.position.y>138,"A interacts without jumping")
	await tick(38)
	_skip()
	_verify(S.LAMP)
	await _walk(263,204)
	await _act("OUT")
	test(game.scene_step==S.STREET,"street")
	button(JOY_BUTTON_A)
	await tick(4)
	test(game.hero.position.y<135,"A jumps when free")
	await tick(45)
	await _walk(174,62)
	await photo("street")
	tap(KEY_J)
	await tick(5)
	test(game.echo>0 and game.mark_ticks>0,"children echo practice")
	await photo("straw")
	await _walk(335)
	await _act("TRY")
	_skip()
	await _walk(421)
	await _walk(480,425)
	await _walk(630,483)
	test(game.talk=="late","bridge")
	await photo("bridge")
	_skip()
	await tick(49)
	await photo("fall")
	await tick(46)
	test(game.talk=="fallen","pushed to safety")
	_skip()
	await _walk(718)
	await _act("MOVE",50)
	test(game.talk=="count","table moved")
	await photo("bell")
	_skip()
	await _walk(677)
	await _act("TOUCH",51)
	await photo("shadow")
	_skip()
	await _walk(863)
	await _act("LIGHT")
	await _walk(996)
	await _act("TAKE")
	tap(KEY_ENTER)
	await tick(4)
	await photo("note")
	await _reload(S.SWORD)
	_skip()
	await _walk(1073)
	await _act("BLADE",49)
	test(game.talk=="sword","sword toss")
	_skip()
	await _reload(S.ARMED)
	await _walk(1167)
	await photo("sentry")
	await _act("FIGHT")
	test(game.arena!=null and game.arena.foe.state==Warden.Mode.WATCH,"skip does not trigger fight")


func _duel(cast: bool) -> void:
	var duel = game.arena
	if not duel:
		test(false,"missing guard")
		return
	duel.sound.volume = 0
	test(duel.foe.health==40 and duel.fighter.health==100 and duel.foe.technique.tell_ticks==54,"gentle first rush")
	await photo("lesson")
	key(KEY_D,true)
	await tick(13)
	key(KEY_D,false)
	var dodge := false
	var sent := false
	var left := false
	var right := false
	for i in 900:
		if not game.arena: break
		var dx: float = duel.foe.position.x-duel.hero.position.x
		if duel.foe.health>0:
			if cast and not dodge and duel.foe.gold():
				await photo("gold")
				tap(KEY_K)
				dodge = true
			if cast and duel.fighter.stored and not sent:
				tap(KEY_L)
				sent = true
			if not cast or duel.counters:
				var l: bool = dx < -22
				var r: bool = dx > 22
				if l!=left: key(KEY_A,l)
				if r!=right: key(KEY_D,r)
				left = l
				right = r
				if absf(dx)<=28 and i%5==0: tap(KEY_J)
		await tick()
	key(KEY_A,false)
	key(KEY_D,false)
	test(game.arena==null and game.scene_step==S.TAG,"gate won "+str(cast))
	test(game.journal.method==(2 if cast else 1),"correct strategy "+str(cast))


func _finish() -> void:
	_skip()
	await _walk(1204)
	await _act("TAG")
	await _walk(1263)
	await _act("LATCH",48)
	test(game.talk=="latch","bell question")
	_skip()
	await _walk(1350)
	await _act("WRITE")
	test(game.talk=="letter","bowls and note")
	_skip()
	await _walk(1464)
	await _act("GO")
	test(game.panel=="style","technique offered")
	await tick(17)
	test(game.hud.preview.visible,"technique demonstration")
	tap(KEY_UP)
	await tick(32)
	test(game.selection==2 and game.hud.preview._mode=="BRACE","Still Bell preview")
	tap(KEY_ESCAPE)
	test(game.panel=="" and game.scene_step==S.LEAVE,"cancel keeps exit available")
	await _act("GO")
	tap(KEY_DOWN)
	await tick(3)
	await photo("technique")
	tap(KEY_ENTER)
	await tick(81)
	test(game.panel=="end" and game.journal.style==1,"left with Gale")
	await photo("end")
	_verify(S.DONE)
	await _open()
	test(game.panel=="end" and game.journal.style==1,"ending reloaded")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)
	test(game.panel=="end" and Journal.new(prefix).step==S.DONE,"cancel restart")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await tick(3)
	_verify(S.HOME)
	test(game.talk=="supper" and not game.hero.get_node("Hero")._combat,"restart removes the sword from the sprite")
	test(game.journal.slot==-1 and game.journal.style==0,"restart clears imprint and technique")


func _branches() -> void:
	var j := Journal.new(prefix)
	j.begin()
	for i in S.TRACE: j.advance()
	await _open()
	tap(KEY_ENTER)
	_skip()
	await tick(4)
	await _walk(800,767)
	await tick(25)
	test(roundi(game.hero.position.y)==119,"lower awning")
	await _walk(854,808)
	await tick(20)
	test(roundi(game.hero.position.y)==99,"light accessible from rooftop")
	await _act("LIGHT")
	await _walk(916,868)
	await tick(22)
	test(roundi(game.hero.position.y)==80,"upper path")
	await photo("rooftop")
	await _walk(998)
	await tick(32)
	await _act("TAKE")
	_verify(S.SWORD)
	button(JOY_BUTTON_START)
	var t: int = game.clock
	await tick(7)
	test(game.panel=="pause" and game.clock==t,"pause freezes the shadow")
	button(JOY_BUTTON_START)
	test(game.panel=="" and game.talk=="note","dialogue survives pause")
	_skip()
	var saved := Journal.new(prefix)
	var race := Journal.new(prefix)
	saved.advance()
	race.begin()
	test(race.problem==ERR_BUSY,"stale story cannot replace progress")
	_verify(S.ARMED)
	saved.advance()
	saved.victory(1,false)
	var revision := saved.generation
	saved.victory(-1,true)
	test(saved.generation==revision and Journal.new(prefix).slot==1,"one victory keeps its imprint")
	for i in 3: saved.advance()
	saved.leave(2)
	test(Journal.new(prefix).style==2 and saved.slot==1,"chapter handoff keeps slot and style")
	var newest: String = prefix + saved.store.SLOTS[saved.store._active]
	var file := FileAccess.open(newest,FileAccess.WRITE)
	file.store_8(0)
	file.close()
	var fallback := Journal.new(prefix)
	test(fallback.recovered and fallback.step==S.LEAVE,"one damaged generation rolls back")
	for slot in fallback.store.SLOTS:
		file = FileAccess.open(prefix+slot,FileAccess.WRITE)
		file.store_8(0)
		file.close()
	await _open()
	test(game.panel=="broken","both damaged generations require a decision")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)
	test(Journal.new(prefix).problem==ERR_FILE_CORRUPT,"no silent data loss on cancel")
	test(fallback.store.clear()==OK,"clear bad test slots")


func _run() -> void:
	Keys.install("")
	Words.install(false)
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var font := Type.new()
	for pair in Text.LINES.values():
		for line in pair:
			for row in line.split("|"):
				test(font.width(row)<=273,"subtitle width "+row)
				for c in row:
					test(font.glyphs.has(c),"glyph "+c)
	for sequence in Text.PAGES.values():
		for suffix in sequence: test(Text.LINES.has("LL_"+suffix),"script "+suffix)
	var title = Title.instantiate()
	title.persist = false
	root.add_child(title)
	await tick(6)
	await photo("title")
	test(title.ITEMS[title.selected]=="STORY","title")
	title.queue_free()
	await tick(3)
	var tmp := Journal.new(prefix)
	tmp.store.clear()
	await _open()
	await _travel()
	if game.arena:
		await _reload(S.BATTLE)
		test(game.arena!=null,"reload battle")
		var d = game.arena
		d.fighter.health = 1
		key(KEY_D,true)
		await tick(12)
		key(KEY_D,false)
		var seen := 0
		for i in 1350:
			if not game.arena: break
			if d.injuries>seen:
				seen = d.injuries
				if seen<=2: test(d.fighter.health==1,"first two hits protected")
			await tick()
		test(seen==3 and game.panel=="retry","third hit lethal and retry")
		tap(KEY_ENTER)
		await tick(3)
		await _duel(false)
		if game.scene_step==S.TAG:
			await _reload(S.TAG)
			await _finish()
	var other := Journal.new(prefix)
	other.begin()
	for i in S.BATTLE: other.advance()
	await _open()
	tap(KEY_ENTER)
	await tick(4)
	await _duel(true)
	_verify(S.TAG)
	await _branches()
	test(other.store.clear()==OK,"clear test profile")
	game.queue_free()
	await tick(4)
	OS.delay_msec(115)
	print("M12: %d checks / %d failures. Movement ticks %d"%[count,failed,motion_ticks])
	quit(1 if failed else 0)
