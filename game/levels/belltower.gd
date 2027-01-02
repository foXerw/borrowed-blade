extends Node2D
## One exploration scene joins the seven arenas, the three bell roads and
## the optional answering line. Only the journal owns the persistent cursor.
const Chapter = preload("res://run/belltower.gd")
const M = Chapter.Mark
const Text = preload("res://ui/belltower_text.gd")
const Words = preload("res://ui/words.gd")
const Journal = preload("res://run/story.gd")
const Duel = preload("res://levels/sparring.tscn")
const Lesson = preload("res://run/encounter.gd")
const Trail = preload("res://levels/pilgrimage.tscn")
const CUTS = preload("res://combat/sparring.tres")
const Warden = preload("res://actors/warden/warden.gd")
const ACT := [104,235,407,552,703, 116,239,407,535,638,735, 144,281,448,572,708,744,
	306,139,389,563,715, 236,327,434,555, 215,262]
const LIMIT := [770,800,804,788,623,320,320]
const ZONES := ["ARENA_0","ARENA_1","ARENA_2","BT_BRIDGE","ARENA_3","BT_BELL","BT_PIER"]
const STAGES := ["B01","B02","B03","B04","B05","S01","B05"]
const INTRO := {M.MEALS:"start",M.GATE:"meals",M.TREE:"knot",M.PATH_A:"basket",
	M.HAMMER:"water",M.PATH_B:"ledger",M.BEAM:"voice",M.FROST:"beam",
	M.PATH_C:"tie",M.DOUBLE_BACK:"alone",M.KING:"accuse",M.CALL:"names",
	M.MAP:"dawn",M.SHIP:"chart",M.SAILED:"sail"}
const PLATFORMS := [
	[Rect2i(145,116,56,6),Rect2i(209,95,62,6),Rect2i(330,117,48,6),Rect2i(389,95,52,6),Rect2i(461,117,40,6)],
	[Rect2i(488,116,39,5),Rect2i(531,93,50,5),Rect2i(596,116,44,5)],
	[Rect2i(88,116,34,6),Rect2i(129,96,41,6),Rect2i(301,117,48,6)],
	[Rect2i(154,116,62,5),Rect2i(223,94,73,5),Rect2i(450,116,69,6)],
	[Rect2i(67,115,48,5),Rect2i(131,96,74,5)],[],[]]
var journal: Journal
var chapter: Chapter
var s: Dictionary
var persist := true
var pad := false
var zone := -1
var scroll := 0
var clock := 0
var tick := 0
var save_flash := 0
var talk := ""
var page := 0
var panel := ""
var map_origin := ""
var selection := 0
var tier := 0
var style := 0
var nav := preload("res://ui/navigation.gd").new()
var activity
var ground: StaticBody2D
var jump := false
var mouse_go := false
var mouse_jump := false
var mouse_x := 0.0
var cut := 0
var movie := ""
var marker_x := 0
var beam_time := 0
var wait := 0
var tip := ""
var tip_ticks := 0
var step: int:
	get: return s.mark if not s.is_empty() else M.MEALS
@onready var world := $World
@onready var hero := $World/Player
@onready var lens := $World/Lens
@onready var hud := $Interface/HUD
@onready var sound := $Sound
@onready var guard := $World/Guard
@onready var back := $World/Backdrop


func _ready() -> void:
	Words.install(persist)
	if not journal: journal=Journal.new()
	chapter=journal.chapter
	journal.visit_side.connect(_from_citadel,CONNECT_DEFERRED)
	style=journal.style
	sound.volume=Words.preferences().sound if persist else 0
	hero.set_physics_process(false)
	hero.set_process_unhandled_input(false)
	hero.jumped.connect(sound.play.bind("dash",1.3))
	Input.joy_connection_changed.connect(_connection)
	guard.reset(CUTS,Vector2.ZERO,true)
	if chapter.state.is_empty():
		_room(0,36)
		_menu("start")
	else:
		s=chapter.state
		_resume()


func _resume() -> void:
	_arrive(true)
	if s.phase=="fight":
		_battle()
	elif s.phase=="reward":
		_menu("reward")
	elif s.well:
		if s.bell==3: wait=68
	elif step==M.SAILED:
		if journal.sea.state.is_empty(): _menu("end")
		else: _voyage()
	elif INTRO.has(step):
		_say(INTRO[step])


func _room(index: int,at: int) -> void:
	if index!=zone:
		zone=index
		if ground:
			ground.collision_layer=0
			ground.queue_free()
		ground=StaticBody2D.new()
		ground.collision_layer=32
		world.add_child(ground)
		_floor(Rect2i(0,139,LIMIT[index],49),false)
		for plank in PLATFORMS[index]: _floor(plank,true)
		if zone==6: back.set_tide_region(0)
		else: back.set_theme_index([0,1,2,0,3,2][index])
	hero.collision_mask=32
	hero.reset_at(Vector2(at,139))
	hero.get_node("Hero").combat_pose(0,0,null,0)
	_follow(true)


func _floor(rect: Rect2i, one_way: bool) -> void:
	var collider:=CollisionShape2D.new()
	collider.shape=RectangleShape2D.new()
	collider.shape.size=rect.size
	collider.position=Vector2(rect.get_center())
	collider.one_way_collision=one_way
	ground.add_child(collider)


func _arrive(reset := false) -> void:
	var new_zone:=chapter.zone()
	if reset or zone!=new_zone:
		var x: int=36 if step in [M.MEALS,M.HANDS,M.BEAM,M.AHEAD,M.KING,M.SHIP] else maxi(24,ACT[step]-71)
		if s.well: x=50
		if step==M.DOUBLE_BACK: x=302
		if step==M.FORK and not s.well: x=627
		_room(new_zone,x)
	guard.visible=step in Chapter.FIGHTS and not s.well
	if guard.visible:
		var actor: int=Chapter.ACTORS[Chapter.FIGHTS.find(step)]
		guard.position=Vector2(433,95) if step==M.TREE else Vector2(ACT[step]+37,139)
		guard.get_node("Art").set_variant(actor)
	var sprite=hero.get_node("Hero")
	sprite.imprint=guard.echo_for(s.slot) if s.slot>=0 else null
	beam_time=0
	tick=0
	_tip("",0)
	_stop()


func _save() -> void:
	journal.checkpoint()
	save_flash=60


func _advance() -> void:
	chapter.forward()
	_save()
	_arrive()
	if INTRO.has(step): _say(INTRO[step])
	else: sound.play("cue")


func _stop() -> void:
	jump=false
	mouse_go=false
	mouse_jump=false
	cut=0
	hero.velocity=Vector2.ZERO
	hero.buffered=0
	hero.get_node("Hero").pose("IDLE",hero.facing,0,0)


func _menu(name_: String) -> void:
	panel=name_
	selection=0
	_stop()


func _say(key: String) -> void:
	talk=key
	page=0
	_stop()


func _next(skip: bool) -> void:
	page+=2
	if skip or page>=Text.PAGES[talk].size():
		talk=""
		page=0
		if step==M.SAILED and not s.well: _pier_exit()
	sound.play("cue",1.07)


func _tip(key: String,duration:=95) -> void:
	tip=key
	tip_ticks=duration


func goal() -> String:
	if zone==5: return "BT_WELL"+str(s.bell)
	return "BT_GOAL"+str(step)


func target() -> int:
	if zone==5: return [143,204,204,204][s.bell]
	return ACT[step]


func near() -> bool:
	if not hero.is_on_floor() or movie or wait>0: return false
	if step==M.TREE and hero.position.y>100: return false
	if step==M.WHEEL and hero.position.y<100: return true
	return absf(hero.position.x-target())<=23


func rows() -> Array:
	match panel:
		"start": return ["BT_ROUTE","O"+str(style),"LEVEL","HOME"]
		"pause": return ["RESUME","BT_SOLO","BUILD","HOME"] if s.well and not movie and not talk else ["RESUME","BT_MAP","BUILD","HOME"]
		"items","map": return ["BACK"]
		"fight": return ["BOSS_NAME","BACK"] if step==M.KING else ["CALM","RISK","BACK"]
		"retry": return ["LL_RETRY","LL_GUARD","HOME"]
		"reward":
			var choices: Array=[]
			for id in chapter.offers():
				choices.append("HEAL" if id==-1 else "R"+str(id))
			return choices
		"cross": return ["CROSS","BACK"]
		"fork":
			var forward: String="BT_BRIDGE" if step==M.FORK else "BT_RIVER"
			return [forward,"BT_SIDE","BACK"] if s.bell<4 else [forward,"BACK"]
		"well": return ["BT_REPEAT" if tip=="BT_WRONG" else "BT_WELL0","BT_SOLO"]
		"end": return ["CT_GO","BT_SIDE","BT_MAP","HOME"] if s.bell<4 else ["CT_GO","BT_MAP","HOME"]
	return []


func _cancel() -> void:
	match panel:
		"pause","fight","cross","fork","well": _menu("")
		"items": _menu("pause")
		"map": _menu(map_origin)
		"reward": return
		_: _home()


func _home() -> void:
	set_process_input(false)
	get_tree().change_scene_to_file("res://levels/front.tscn")


func _option(dir:=1) -> void:
	if selection==1: style=posmod(style+dir,3)
	if selection==2: tier=posmod(tier+dir,5)
	sound.play("cue")


func _select() -> void:
	var key: String=rows()[selection]
	match key:
		"HOME": _home()
		"CT_GO": _voyage()
		"RESUME","BACK": _cancel()
		"BUILD": _menu("items")
		"BT_MAP":
			map_origin=panel
			_menu("map")
		"BT_ROUTE":
			journal.start_tower(style,tier)
			s=chapter.state
			_menu("")
			_resume()
		"CALM","RISK","BOSS_NAME":
			chapter.engage(key=="RISK")
			_save()
			_battle()
		"LL_RETRY","LL_GUARD": _battle(key=="LL_GUARD")
		"CROSS","BT_REPEAT","BT_WELL0": _trail()
		"BT_SIDE":
			if not chapter.return_to_well(): return
			_menu("")
			_save()
			_arrive(true)
			if s.bell==3: wait=68
		"BT_SOLO": _leave_well()
		"BT_BRIDGE":
			_menu("")
			_advance()
		"BT_RIVER":
			_menu("")
			_movie("ship")
		_:
			if panel=="reward":
				chapter.choose(chapter.offers()[selection])
				_save()
				_menu("")
				_arrive()
				if step==M.TREE: _say("knot")
			elif panel=="start": _option()


func _leave_well() -> void:
	_menu("")
	wait=0
	s.well=false
	_save()
	_arrive(true)
	if step==M.SAILED: _pier_exit()


func _pier_exit() -> void:
	if journal.city.state.is_empty(): _menu("end")
	else: _voyage()


func _from_citadel() -> void:
	# Reuse the original playable routes, including their existing checkpoints.
	if not activity or journal.city.state.is_empty(): return
	_restore()
	_resume()


func _interact() -> void:
	if s.well:
		match s.bell:
			0: _menu("well")
			1: _movie("clapper")
			2:
				chapter.signal_bell()
				_save()
				wait=90
				_say("echo")
			3: _movie("caught")
		return
	if step in Chapter.FIGHTS:
		_menu("fight")
	elif step in Chapter.TRAILS:
		_menu("cross")
	else:
		match step:
			M.BASKET: _movie("basket")
			M.WHEEL: _movie("lift")
			M.BEAM: _aim()
			M.SPLICE: _movie("rope")
			M.FORK,M.SHIP: _menu("fork")
			M.AHEAD,M.DOUBLE_BACK,M.SECOND,M.THIRD: _movie("bridge")
			M.RELEASE: _movie("handoff")
			M.CALL: _movie("dawn")
			M.MAP: _movie("chart")
			_: _advance()


func _aim() -> void:
	if beam_time: return
	marker_x=roundi(hero.position.x)
	beam_time=81
	_tip("BT_HIT",80)
	sound.play("warn")


func _movie(name_: String) -> void:
	movie=name_
	tick=0
	if name_=="lift" and hero.position.y>100: hero.position.x=554
	_stop()
	sound.play("bell" if name_ in ["dawn","caught","clapper"] else "heavy")


func _animate() -> void:
	var duration: int={"bridge":64,"handoff":64,"basket":64,"dawn":174,"ship":90,"lift":62}.get(movie,45)
	if movie=="dawn" and tick in [42,88]: sound.play("bell",0.8 if tick==42 else 1.1)
	if tick<duration: return
	var old:=movie
	movie=""
	if old=="ship": hero.reset_at(Vector2(274,139))
	if old in ["clapper","caught"]:
		chapter.signal_bell()
		_save()
		if old=="caught":
			_arrive(true)
			_say("later" if step in [M.SHIP,M.SAILED] else "answer")
		else: _tip("BT_WELL2")
	elif old=="handoff":
		_advance()
	elif old=="bridge" and step==M.THIRD:
		_advance()
		_say("hand")
	else: _advance()


func _launch(node: Node2D) -> void:
	_menu("")
	lens.enabled=false
	world.hide()
	hud.hide()
	activity=node
	add_child(node)
	node.set_process_input(false)
	node.call_deferred("set_process_input",true)


func _voyage() -> void:
	if journal.sea.state.is_empty():
		if not journal.sea.embark(s): return
		_save()
	var voyage=load("res://levels/cindertide_story.tscn").instantiate()
	voyage.journal=journal
	voyage.pad=pad
	voyage.persist=persist
	voyage.revisit.connect(_pier_return,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	_launch(voyage)


func _pier_return() -> void:
	pad=activity.pad
	_restore()
	if chapter.return_to_well():
		_save()
		_arrive(true)
		if s.bell==3: wait=68
	else: _menu("end")


func _battle(guarded:=false) -> void:
	var duel=Duel.instantiate()
	duel.encounter=Lesson.new(chapter.encounter(s.hard),guarded)
	duel.get_node("Interface/HUD").persist=persist
	duel.settled.connect(_settled,CONNECT_ONE_SHOT)
	duel.finished.connect(_fight_done,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	_launch(duel)
	if step==M.PLATE: duel.foe.pattern.plate=true
	if step==M.KING:
		var cords=preload("res://art/belltower_battle.gd").new()
		duel.add_child(cords)
		duel.move_child(cords,1)
	duel.hud.pad=pad
	if not persist: duel.sound.volume=0


func _settled(won: bool) -> void:
	if won:
		var f=activity.fighter
		chapter.win(f.health,f.stored.kind if f.stored else -1)
		_save()


func _restore() -> void:
	var old=activity
	activity=null
	remove_child(old)
	old.queue_free()
	lens.enabled=true
	lens.make_current()
	world.show()
	hud.show()
	_stop()


func _fight_done() -> void:
	pad=activity.hud.pad
	sound.volume=activity.sound.volume
	_restore()
	_arrive()
	match s.phase:
		"reward": _menu("reward")
		"fight": _menu("retry")
		_: sound.play("break")


func _trail() -> void:
	var road=Trail.instantiate()
	road.layout_seed=s.seed+step
	road.region=2 if s.well else zone
	road.target_mask=chapter.pattern()
	road.gift=-1 if s.well or s.slot!=-1 else zone%2
	road.completed.connect(_path_done,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	road.abandoned.connect(_path_back,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	_launch(road)
	if s.well: road.hud.story_reward="BT_PART"
	elif s.slot>=0: road.hud.story_reward="BT_PACT"
	road.hud.pad=pad
	if not persist: road.sound.volume=0


func _path_back() -> void:
	_restore()
	_menu("well" if s.well else "cross")


func _path_done(stars: int) -> void:
	var hit: bool=activity.matched
	chapter.trail_result(stars,hit)
	_restore()
	_save()
	_arrive()
	if s.well:
		if hit: _tip("BT_MATCH")
		else:
			_tip("BT_WRONG")
			_menu("well")
	elif INTRO.has(step): _say(INTRO[step])
	elif hit: _tip("PATH_MATCH")


func _follow(snap := false) -> void:
	var aim:=clampi(roundi(hero.position.x)-140,0,LIMIT[zone]-320)
	scroll=aim if snap else roundi(move_toward(scroll,aim,5))
	lens.position.x=scroll+160
	back.position.x=scroll


func _physics_process(dt: float) -> void:
	if activity: return
	hud.queue_redraw()
	$World/Props.queue_redraw()
	if panel: return
	clock+=1
	if talk: return
	tick+=1
	if movie:
		if movie=="lift" and hero.position.y>93:
			hero.position.y=136-roundi(43*smoothstep(0,62,tick))
		if movie=="ship":
			hero.position.x=lerpf(215,279,smoothstep(0,90,tick))
			hero.position.y=124+roundi(2*sin(clock*0.07))
		_animate()
		return
	save_flash=maxi(0,save_flash-1)
	tip_ticks=maxi(0,tip_ticks-1)
	if wait>0:
		wait-=1
		if not wait: sound.play("bell",1.35)
	if beam_time>0:
		beam_time-=1
		if beam_time==12: sound.play("bell")
		if beam_time==0:
			if absf(hero.position.x-marker_x)>18:
				_advance()
				return
			else:
				_tip("BT_MISS")
				hero.reset_at(Vector2(96,139))
	var axis:=Input.get_axis("move_left","move_right")
	if mouse_go:
		var dx: float=mouse_x+scroll-hero.position.x
		axis=signf(dx) if absf(dx)>4 else 0.0
	hero.step(dt,axis,jump,mouse_jump or Input.is_action_pressed("jump"))
	jump=false
	var stop: int=LIMIT[zone]-14
	if zone!=5:
		stop=mini(stop,ACT[step]+24)
		if step==M.DOUBLE_BACK: stop=321
		if step==M.BEAM: stop=228
	hero.position.x=clampf(hero.position.x,14,stop)
	if cut:
		cut-=1
		var sprite=hero.get_node("Hero")
		sprite.pose("CUT",hero.facing,0,dt)
		sprite.combat_pose(0,21-cut,CUTS.cuts[0],0)
	if step==M.AHEAD and hero.position.x>=304 and not s.well: _movie("bridge")
	if step==M.WHEEL and hero.is_on_floor() and hero.position.y<100: _movie("lift")
	_follow()


func _connection(_id: int, connected: bool) -> void:
	if not connected and Input.get_connected_joypads().is_empty():
		pad=false
		_pause()


func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready(): _pause()


func _pause() -> void:
	if activity or panel: return
	_menu("pause")
	sound.stop()


func _input(event: InputEvent) -> void:
	if activity: return
	if event is InputEventMouseMotion:
		mouse_x=event.position.x
		if panel and event.relative.length_squared()>0:
			var row: int=hud.pick(event.position)
			if row>=0:
				pad=false
				selection=row
		return
	var click: bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT
	if event is InputEventMouseButton and not event.pressed:
		if click: mouse_go=false
		else: mouse_jump=false
		return
	if event.is_echo() or not nav.accepts(event): return
	pad=event is InputEventJoypadMotion or event is InputEventJoypadButton
	if event.is_action_pressed("language"):
		Words.toggle_locale(persist)
		return
	var accept:=event.is_action_pressed("ui_accept")
	var cancel:=event.is_action_pressed("ui_cancel") or event.is_action_pressed("options")
	if panel:
		if click:
			var row: int=hud.pick(event.position)
			if row>=0:
				selection=row
				if panel=="start" and selection in [1,2] and event.position.x<130: _option(-1)
				else: _select()
		elif accept: _select()
		elif cancel: _cancel()
		elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
			selection=posmod(selection+(1 if event.is_action_pressed("ui_down") else -1),rows().size())
			sound.play("cue")
		elif panel=="start" and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
			_option(-1 if event.is_action_pressed("ui_left") else 1)
		return
	if (click and hud.MENU.has_point(event.position)) or (pad and event.is_action_pressed("options")):
		_pause()
		return
	if talk:
		if hud.review_line(event,click): return
		if accept or click or cancel: _next(cancel or (click and event.position.x>235 and event.position.y>155))
		return
	if cancel:
		if zone==5 and not movie: _leave_well()
		else: _pause()
		return
	if movie: return
	if click:
		mouse_x=event.position.x
		if near() and (event.position.y>=155 or absf(mouse_x+scroll-hero.position.x)<46):
			_interact()
		else: mouse_go=true
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		mouse_jump=true
		jump=true
	elif accept and near(): _interact()
	elif event.is_action_pressed("jump"): jump=true
	elif event.is_action_pressed("slash") and not cut:
		cut=21
		sound.play("swipe")
