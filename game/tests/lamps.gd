extends "lastlight.gd"
## The story saves here are disposable. No player preferences or ordinary
## game saves are read by the scripted inputs.
const Room=preload("res://run/encounter.gd")
const Speaker=preload("res://art/speakers.gd")
const Rules=preload("res://combat/sparring.tres")
const Fighter=preload("res://combat/swordsman.gd")
const Chapters=[Text,preload("res://ui/belltower_text.gd"),preload("res://ui/cindertide_text.gd"),
	preload("res://ui/river_text.gd"),preload("res://ui/foundry_text.gd"),preload("res://ui/citadel_text.gd")]
var pages:=0


func photo(label: String) -> void:
	if not capture or shots.has(label): return
	shots[label]=true
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	img.resize(1280,720,Image.INTERPOLATE_NEAREST)
	test(img.save_png("user://m18-"+label+".png")==OK,"save "+label)


func _pages() -> void:
	var font:=Type.new()
	var used:={}
	var faces:=Speaker.new(38,46)
	for chapter in Chapters:
		for sequence in chapter.PAGES.values():
			test(sequence.size()%2==0,"paired lines")
			for n in range(0,sequence.size(),2):
				pages+=1
				var key: String=sequence[n]
				test(Speaker.CAST.has(key),"speaker "+key)
				if not Speaker.CAST.has(key): continue
				used[key]=true
				var role: String=Speaker.CAST[key]
				var closed:=187-role.length()*17
				var img:=faces.portrait(key,closed)
				test(img.get_size()==Vector2(38,46) and img==faces.portrait(key,closed),"cached "+role)
				if role in Speaker.COLORS or role=="li":
					test(img!=faces.portrait(key,closed+6),"blink "+role)
				for locale in ["zh_CN","en"]:
					TranslationServer.set_locale(locale)
					var title:=tr("LL_"+key)
					var speech:=tr("LL_"+sequence[n+1])
					test(not title.begins_with("LL_") and not speech.begins_with("LL_"),"translation")
					test(51+font.width(title)<250-ceili(sequence.size()*4.5),"name "+title)
					test(speech.split("|").size()<=2,"line count")
					for row in speech.split("|"): test(font.width(row)<=263,"speech "+row)
	test(used.size()==Speaker.CAST.size(),"all aliases used")
	TranslationServer.set_locale("zh_CN")


func _rules() -> void:
	for tier in 5:
		var spec:={"hp":160,"damage":14,"items":[],"tier":tier,"sigil":-1,"elite":false}
		var run:=Room.new(spec,true)
		test(not run.guarded and run.prepare(Rules).perfect_ticks==5,"adventure unchanged")
		spec.story=true
		var normal:=Room.new(spec)
		var guarded:=Room.new(spec,true)
		var baseline:=normal.prepare(Rules)
		var aid:=guarded.prepare(Rules)
		test(guarded.guarded and not normal.guarded and not spec.has("guarded"),"one attempt")
		test(aid.perfect_ticks==7 and baseline.perfect_ticks==5,"two extra frames")
		test(aid.rush.tell_ticks==baseline.rush.tell_ticks and aid.foe_damage==baseline.foe_damage,"pace and damage")
		spec.items=[1]
		test(Room.new(spec,true).prepare(Rules).perfect_ticks==9,"stack with keen ear")
	test(Rules.perfect_ticks==5,"resource isolation")


func _defences() -> void:
	# Set up one exact contact at 1 HP with a stored move and Last Stand.
	var room:={"story":true,"region":0,"stage":1,"style":0,"tier":4,"elite":false,
		"hp":140,"damage":20,"items":[10],"slot":1,"sigil":-1,"opening":0,"life":1}
	var d=preload("res://levels/sparring.tscn").instantiate()
	d.encounter=Room.new(room,true)
	d.get_node("Interface/HUD").persist=false
	root.add_child(d)
	d.sound.volume=0
	d.set_physics_process(false)
	var f: Fighter=d.fighter
	var w: Warden=d.foe
	var held=f.stored
	w.position.x=d.hero.position.x+21
	w.enter(Warden.Mode.TELL)
	w.enter(Warden.Mode.LUNGE)
	f.mode=Fighter.Mode.DASH
	f.frame=0
	d._resolve()
	test(d.perfects==1 and d.lamps==2 and f.stored==held,"perfect before lamps")
	f.mode=Fighter.Mode.FREE
	for i in 2:
		w.spent=false
		f.protection=0
		d._resolve()
		test(d.lamps==1-i and f.health==1 and f.stored==held,"lamp before Last Stand")
		w.spent=false
		d._resolve()
		test(d.lamps==1-i and f.stored==held,"protected contact costs nothing")
	w.spent=false
	f.protection=0
	d._resolve()
	test(f.stored==null and f.health==1 and d.injuries==0,"Last Stand next")
	w.spent=false
	f.protection=0
	d._resolve()
	test(f.health==0 and d.injuries==1,"no permanent protection")
	d.queue_free()


func _conversation() -> void:
	await _open()
	test(game.talk=="supper" and not game.page,"first line")
	var gen: int=game.journal.generation
	tap(KEY_UP)
	test(game.page==0,"stop at start")
	await photo("sang")
	mouse(40,167,true)
	mouse(40,167,false)
	test(game.page==2,"no invisible back button on first line")
	await photo("li")
	tap(KEY_F2)
	test(game.page==2 and TranslationServer.get_locale()=="en","same line")
	await photo("english")
	tap(KEY_UP)
	test(game.page==0,"keyboard back")
	button(JOY_BUTTON_A)
	button(JOY_BUTTON_DPAD_UP)
	test(game.page==0,"pad back")
	tap(KEY_ENTER)
	mouse(40,167,true)
	mouse(40,167,false)
	test(game.page==0 and game.talk=="supper","pointer back")
	test(game.journal.generation==gen,"reading never writes")
	tap(KEY_F2)
	tap(KEY_ESCAPE)
	test(game.talk=="","skip still works")


func _fall() -> void:
	var arena=game.arena
	arena.fighter.health=1
	arena.sound.volume=0
	key(KEY_D,true)
	await tick(14)
	key(KEY_D,false)
	for i in 1550:
		if not game.arena: break
		await tick()
	test(not game.arena and game.panel=="retry","retry after loss")


func _chain() -> void:
	var d=game.arena
	var f: Fighter=d.fighter
	d.set_physics_process(false)
	f.reset(Vector2(139,139))
	d.foe.reset(d.rules,Vector2(160,139),true)
	d.foe.enter(Warden.Mode.CHASE)
	tap(KEY_J)
	var stage:=0
	for i in 86:
		if f.mode==Fighter.Mode.CUT and f.index==stage and f.frame==f.move.windup-2:
			tap(KEY_J)
			stage+=1
		d._physics_process(1.0/60)
		if f.mode==Fighter.Mode.CUT and f.index==2: break
	test(stage==2 and f.index==2,"sound-time taps chain through hitstop")
	test(d.hud.loss[1]>d.foe.health,"recent damage visible")
	d.set_paused(true)
	var old: Array=d.hud.loss.duplicate()
	for i in 28: d._physics_process(1.0/60)
	test(d.hud.loss==old and not f.slash_queue,"pause holds bars and clears buffer")
	d.restart()
	test(d.hud.loss==[0,0,0] and d.lamps==0,"reset clears trails")
	d.set_physics_process(true)


func _retry() -> void:
	var old:=Journal.new(prefix)
	old.begin()
	for i in S.BATTLE: old.advance()
	await _open()
	tap(KEY_ENTER)
	await tick(5)
	var rev: int=game.journal.generation
	test(game.arena.lamps==0,"standard first attempt")
	await _chain()
	await _fall()
	if failed: return
	tap(KEY_DOWN)
	test(game.PANELS.retry[game.selection]=="LL_GUARD","explicit selection")
	await photo("retry")
	tap(KEY_ENTER)
	await tick(5)
	var a=game.arena
	a.sound.volume=0
	test(a.lamps==2 and a.rules.perfect_ticks==10 and a.rules.i_frames==10,"cap")
	test(a.get_node("Court").stage.scene=="village","bridge view")
	await photo("bridge")
	key(KEY_D,true)
	await tick(14)
	key(KEY_D,false)
	var n:=2
	for i in 1100:
		if a.foe.gold() and n==2: await photo("window")
		if a.lamps<n:
			n-=1
			test(a.lamps==n and a.injuries==0 and a.fighter.health==100,"one lamp per contact")
			await photo("ward")
		if a.injuries: break
		await tick()
	test(n==0 and a.injuries==1 and a.fighter.health==88,"third contact takes damage")
	test(a.hud.loss[0]==100 and a.rules.foe_damage==12,"health trail")
	test(Journal.new(prefix).generation==rev,"no extra save")
	await _open()
	tap(KEY_ENTER)
	await tick(5)
	test(game.arena.lamps==0 and game.arena.rules.perfect_ticks==8,"aid cleared on reload")
	await _duel(true)
	_verify(S.TAG)


func _run() -> void:
	prefix="user://testing/lamps-%d"%OS.get_process_id()
	Keys.install("")
	Words.install(false)
	capture="--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	Journal.new(prefix).store.clear()
	_pages()
	_rules()
	_defences()
	await tick(3)
	await _conversation()
	await _retry()
	game.queue_free()
	await tick(4)
	Journal.new(prefix).store.clear()
	OS.delay_msec(110)
	print("M18: %d checks / %d failures. %d pages, %d shots."%[count,failed,pages,shots.size()])
	quit(1 if failed else 0)
