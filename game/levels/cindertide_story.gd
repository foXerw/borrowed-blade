extends Node2D
## The deck, three shores, fleet, slip and temple use a single hero and a
## private terrain layer. Battles replace the camera, never the save owner.
signal revisit
const Sea=preload("res://run/cindertide_story.gd")
const C=Sea.Step
const Journal=preload("res://run/story.gd")
const Text=preload("res://ui/cindertide_text.gd")
const Words=preload("res://ui/words.gd")
const Duel=preload("res://levels/sparring.tscn")
const Room=preload("res://run/encounter.gd")
const CUTS=preload("res://combat/sparring.tres")
const WIDTH:=[835,835,835,320,690,468,583]
const ZONES:=["CT_HARBOR","CT_WIND","CT_DAM","CT_CHART","CT_GRAVE","CT_SIDE","ISLE3"]
const CODES:=["T01","T02","T03","SEA","T04","S02","T05"]
const LEDGES:=[
	[Rect2i(296,117,58,6),Rect2i(357,94,53,6),Rect2i(413,71,66,6)],
	[Rect2i(295,117,69,6),Rect2i(362,93,73,6),Rect2i(441,116,45,6)],
	[Rect2i(291,117,68,6),Rect2i(376,94,90,6),Rect2i(475,115,33,6)],
	[],[Rect2i(230,117,63,6),Rect2i(294,97,56,6)],[],
	[Rect2i(132,117,50,6),Rect2i(190,98,59,6)]]
const DURATION:={"sail":83,"drop":77,"flip":74,"ruler":54,"project":130,
	"bob":65,"probe":53,"pin":45,"ease":69,"tow":75,"tide":116,"home":72}
var journal: Journal
var sea: Sea
var s: Dictionary
var step: int:
	get: return s.step
var zone:=-1
var scroll:=0
var persist:=true
var pad:=false
var nav:=preload("res://ui/navigation.gd").new()
var ground: StaticBody2D
var clock:=0
var tick:=0
var save_flash:=0
var tip:=""
var tip_ticks:=0
var talk:=""
var page:=0
var movie:=""
var panel:=""
var selection:=0
var prev:=""
var charge:=0
var target_isle:=0
var line_id:=0
var held:=false
var brake:=0
var jump:=false
var mouse_go:=false
var mouse_jump:=false
var mouse_x:=0.0
var activity
@onready var world:=$World
@onready var back:=$World/Backdrop
@onready var hero:=$World/Player
@onready var guard:=$World/Guard
@onready var lens:=$World/Lens
@onready var sound:=$Sound
@onready var hud:=$Interface/HUD


func _ready() -> void:
	Words.install(persist)
	sea=journal.sea
	s=sea.state
	sound.volume=Words.preferences().sound if persist else 0
	hero.set_physics_process(false)
	hero.set_process_unhandled_input(false)
	hero.jumped.connect(sound.play.bind("dash",1.25))
	guard.reset(CUTS,Vector2.ZERO,true)
	Input.joy_connection_changed.connect(_connection)
	_resume()


func _save() -> void:
	journal.checkpoint()
	save_flash=68


func _zone() -> int:
	if s.side: return 5
	match step:
		C.CHART,C.OVERLAY: return 3
		C.WALL,C.WHEEL,C.TEMPLE: return 4
		C.ADMIRAL,C.HOLD,C.STAIRS: return 6
	return s.isles.back()


func _spawn() -> int:
	if s.side: return 55
	match step:
		C.CHART,C.OVERLAY: return 57
		C.LAND: return 161 if s.primed else 34
		C.WORK: return 245
		C.SECOND,C.FIGHT,C.REWARD: return 473 if s.stage%2 else 159
		C.INSPECT: return 595
		C.DOCK: return 707
		C.WALL,C.WHEEL: return 104
		C.TEMPLE: return 434
		C.ADMIRAL,C.HOLD: return 66
		C.STAIRS: return 325
	return 32


func _floor(r: Rect2i,passable: bool) -> void:
	var shape:=CollisionShape2D.new()
	shape.shape=RectangleShape2D.new()
	shape.shape.size=r.size
	shape.position=Vector2(r.position)+Vector2(r.size)*0.5
	shape.one_way_collision=passable
	ground.add_child(shape)


func _place(reset:=false) -> void:
	var next:=_zone()
	if next!=zone:
		zone=next
		if ground:
			ground.collision_layer=0
			ground.queue_free()
		ground=StaticBody2D.new()
		ground.collision_layer=64
		world.add_child(ground)
		_floor(Rect2i(0,139,WIDTH[zone],50),false)
		for plank in LEDGES[zone]: _floor(plank,true)
		back.set_tide_region([0,1,2,0,3,0,3][zone])
		reset=true
	if reset:
		hero.reset_at(Vector2(_spawn(),139))
		hero.get_node("Hero").combat_pose(0,0,null,0)
		_follow(true)
	hero.get_node("Hero").imprint=guard.echo_for(s.slot) if s.slot>=0 else null
	guard.visible=not s.side and step in [C.LAND,C.SECOND,C.TEMPLE]
	if guard.visible:
		var rival:=sea.encounter()
		guard.reset(CUTS,Vector2((225 if step==C.LAND else 551)+46,139),true)
		guard.configure(rival.style,false,rival.opening,s.tier)
	charge=0
	tip_ticks=0
	_stop()


func _resume() -> void:
	_place(true)
	if s.side:
		if sea.winch(): _say("winch")
		elif not s.ratchet and not s.anchors: _say("later" if step==C.STAIRS else "practice")
		return
	match step:
		C.CHART:
			if s.stage==0 and not s.briefed: _say("intro")
			else: _menu("chart")
		C.LAND:
			if not s.briefed: _say("coast"+str(zone))
		C.FIGHT,C.ADMIRAL: _battle()
		C.REWARD: _menu("reward")
		C.DOCK:
			if not s.briefed: _say("clue"+str(zone))
		C.TEMPLE:
			if not s.briefed: _say("knife")
		C.HOLD:
			if not s.briefed: _say("adrift")
		C.STAIRS:
			if not journal.river.state.is_empty(): _river()
			elif s.briefed: _menu("end")
			else: _say("safe")


func _stop() -> void:
	mouse_go=false
	mouse_jump=false
	jump=false
	hero.velocity=Vector2.ZERO
	hero.buffered=0
	hero.get_node("Hero").pose("IDLE",hero.facing,0,0)


func _tip(key: String) -> void:
	tip=key
	tip_ticks=100


func _menu(which: String) -> void:
	panel=which
	selection=0
	_stop()


func _say(key: String) -> void:
	talk=key
	page=0
	_stop()


func _next(skip: bool) -> void:
	page+=2
	sound.play("cue")
	if not skip and page<Text.PAGES[talk].size(): return
	var old:=talk
	talk=""
	page=0
	if old in ["intro","coast0","coast1","coast2","clue0","clue1","clue2","knife","adrift","below"]:
		s.briefed=true
		_save()
	match old:
		"intro": _menu("chart")
		"overlay":
			sea.project_chart()
			_save()
			_place()
		"clash": _begin_duel(false)
		"winch": _leave_slip()
		"below": _menu("end")


func _movie(name_: String) -> void:
	movie=name_
	tick=0
	_stop()
	sound.play("bell" if name_ in ["sail","project","tide","home"] else "heavy")


func _animate() -> void:
	if movie=="sail": hero.position.x=57+roundi(155*smoothstep(0,83,tick))
	if movie=="tide" and tick%34==0: sound.play("bell")
	if tick<DURATION[movie]: return
	var old:=movie
	movie=""
	match old:
		"sail":
			sea.land(target_isle)
			_save()
			_resume()
		"drop","flip","ruler":
			sea.work(zone)
			_save()
			_place()
		"home":
			sea.resupply(line_id==1)
			_save()
			_resume()
		"project": _say("overlay")
		"probe":
			sea.probe(line_id)
			_save()
			_say("wall" if line_id==0 else "wheel")
		"bob":
			_place(true)
			_tip("CT_BOB")
		"ease":
			_place()
			_say("knife")
		"tow":
			if sea.winch(): _say("winch")
		"tide":
			_place()
			_say("safe")


func wind_x() -> int:
	return (374 if step==C.WORK else 121)+roundi(48*sin(clock*0.039))


func flashing() -> bool:
	return clock%111<69


func _station() -> int:
	if zone==5: return 0 if hero.position.x<214 else 1
	return 0 if hero.position.x<292 else 1


func target() -> int:
	if zone==5:
		if sea.winch(): return 401
		return 120 if _station()==0 else 305
	match step:
		C.LAND:
			if s.primed: return 225
			return wind_x() if zone==1 else 111
		C.WORK:
			if zone==0: return 443
			if zone==1: return wind_x()
			return 420 if s.ruler else 322
		C.SECOND: return 551
		C.INSPECT: return 670
		C.DOCK: return 787
		C.OVERLAY: return 212
		C.WALL,C.WHEEL: return 197 if _station()==0 else 390
		C.TEMPLE: return 551
		C.HOLD: return 277
		C.STAIRS: return 513
	return 57


func goal() -> String:
	if zone==5:
		if sea.winch(): return "CT_POST"
		if s.anchors==3: return "CT_TAKE"
		if s.anchors>0: return "CT_HAND"
		return "CT_LEFT"
	match step:
		C.LAND: return "CT_BATTLE" if s.primed else ["CT_START","CT_EYE","CT_FLASH"][zone]
		C.WORK: return ["CT_LOWER","CT_FLIP","CT_B" if s.ruler else "CT_A"][zone]
		C.SECOND: return "CT_BATTLE2"
		C.INSPECT: return "CT_I"+str(zone)
		C.DOCK: return "CT_SHIP"
		C.OVERLAY: return "CT_PROJECT"
		C.WALL: return "CT_TRY" if s.probed!=3 else "CT_PIN"
		C.WHEEL: return "CT_EASE"
		C.TEMPLE: return "CT_FACE"
		C.HOLD: return "CT_OFF" if brake>=160 else "CT_HOLD"
		C.STAIRS: return "CT_BELOW"
	return "CT_TITLE"


func near() -> bool:
	if movie or brake or not hero.is_on_floor(): return false
	if step==C.LAND and not s.primed: return false
	if step==C.WORK:
		if zone==1: return false
		if zone==0 and hero.position.y>75: return false
		if zone==2 and hero.position.y>(98 if s.ruler else 121): return false
	return absf(hero.position.x-target())<=23


func _interact() -> void:
	if zone==5:
		line_id=_station()
		if sea.winch(): _leave_slip()
		else: _menu("anchor")
		return
	match step:
		C.LAND,C.SECOND: _menu("fight")
		C.WORK:
			if zone==0: _movie("drop")
			elif not flashing(): _tip("CT_WAIT")
			elif not s.ruler:
				s.ruler=true
				_save()
				sound.play("cue")
			else: _movie("ruler")
		C.INSPECT:
			sea.collect(zone)
			_save()
			_say("clue"+str(zone))
		C.DOCK: _menu("dock")
		C.OVERLAY: _movie("project")
		C.WALL,C.WHEEL:
			line_id=_station()
			_menu("cable")
		C.TEMPLE: _menu("gate")
		C.HOLD:
			brake=1
			held=true
			_stop()
			sound.play("heavy")
		C.STAIRS: _say("below")


func rows() -> Array:
	var options: Array=[]
	match panel:
		"chart":
			for island in sea.choices(): options.append("ISLE"+str(island))
			options.append("CT_LOG")
		"pause":
			options=["RESUME","CT_LOG","BUILD"]
			if s.side: options.append("CT_POST")
			options.append("HOME")
		"log":
			if journal.chapter.state.bell!=4 and not s.side and not movie and not brake and not talk:
				options.append("BT_SIDE")
			options.append("BACK")
		"items": return ["BACK"]
		"fight": return ["CALM","RELAY_RISK","BACK"] if step==C.SECOND else ["CT_BATTLE","BACK"]
		"retry": return ["LL_RETRY","LL_GUARD","HOME"]
		"reward":
			for id in sea.offers(): options.append("HEAL" if id==-1 else "R"+str(id))
		"dock":
			options=["DOCK_HP"]
			if s.slot==-1: options.append("DOCK_MOVE")
			options.append("BACK")
		"cable":
			options.append("CT_TEST")
			if s.probed==3: options.append("CT_PIN" if line_id==0 else "CT_EASE")
			if not sea.winch(): options.append("CT_SIDE")
			options.append("BACK")
		"anchor": return ["CT_FREE" if s.anchors & (1<<line_id) else "CT_HOOK","CT_POST","BACK"]
		"gate":
			options.append("CT_KING")
			if not sea.winch(): options.append("CT_SIDE")
			options.append("BACK")
		"end":
			options.append("RV_GO")
			options.append("CT_LOG")
			if not sea.winch(): options.append("CT_SIDE")
			options.append("HOME")
	return options


func _cancel() -> void:
	match panel:
		"log","items": _menu(prev)
		"chart","retry","end": _home()
		"reward": return
		_: _menu("")


func _choose() -> void:
	var action: String=rows()[selection]
	match action:
		"RESUME","BACK": _cancel()
		"HOME": _home()
		"RV_GO": _river()
		"CT_LOG","BUILD":
			prev=panel
			_menu("log" if action=="CT_LOG" else "items")
		"BT_SIDE":
			set_process_input(false)
			revisit.emit()
		"CT_BATTLE","CALM","RELAY_RISK": _begin_duel(action=="RELAY_RISK")
		"LL_RETRY","LL_GUARD": _battle(action=="LL_GUARD")
		"DOCK_HP","DOCK_MOVE":
			line_id=1 if action=="DOCK_MOVE" else 0
			_menu("")
			_movie("home")
		"CT_TEST":
			_menu("")
			_movie("probe")
		"CT_PIN","CT_EASE":
			_menu("")
			var ok:=sea.pull(line_id)
			_save()
			_movie(("pin" if line_id==0 else "ease") if ok else "bob")
		"CT_SIDE":
			_menu("")
			s.side=true
			_save()
			_resume()
		"CT_HOOK","CT_FREE":
			_menu("")
			var progress: int=s.ratchet
			var ok:=sea.anchor(line_id,action=="CT_HOOK")
			_save()
			if not ok: _tip("CT_SLIP")
			elif s.ratchet!=progress: _movie("tow")
			else: sound.play("heavy")
		"CT_POST":
			movie=""
			talk=""
			_leave_slip()
		"CT_KING":
			_menu("")
			_say("clash")
		_:
			if panel=="chart":
				target_isle=sea.choices()[selection]
				_menu("")
				_movie("sail")
			elif panel=="reward":
				sea.choose(sea.offers()[selection])
				_save()
				_menu("")
				_place(true)


func _river() -> void:
	if journal.river.start(s): _save()
	if journal.river.state.is_empty(): return
	_menu("")
	lens.enabled=false
	world.hide()
	hud.hide()
	activity=preload("res://levels/river.tscn").instantiate()
	activity.journal=journal
	activity.pad=pad
	activity.persist=persist
	activity.revisit.connect(_return_to_pier,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	add_child(activity)
	activity.set_process_input(false)
	activity.call_deferred("set_process_input",true)


func _return_to_pier() -> void:
	pad=activity.pad
	activity.queue_free()
	activity=null
	lens.enabled=true
	lens.make_current()
	world.show()
	hud.show()
	_menu("end")


func _leave_slip() -> void:
	s.side=false
	_menu("")
	_save()
	_resume()


func _home() -> void:
	set_process_input(false)
	get_tree().change_scene_to_file("res://levels/front.tscn")


func _begin_duel(pair: bool) -> void:
	if not sea.engage(pair): return
	_save()
	_battle()


func _battle(guarded:=false) -> void:
	_menu("")
	lens.enabled=false
	world.hide()
	hud.hide()
	var arena=Duel.instantiate()
	activity=arena
	arena.encounter=Room.new(sea.encounter(),guarded)
	arena.get_node("Interface/HUD").persist=persist
	arena.settled.connect(_settled,CONNECT_ONE_SHOT)
	arena.finished.connect(_finished,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	add_child(arena)
	arena.set_process_input(false)
	arena.call_deferred("set_process_input",true)
	arena.hud.pad=pad
	if not persist: arena.sound.volume=0
	if step==C.ADMIRAL:
		var evacuation=preload("res://art/evacuation.gd").new()
		arena.add_child(evacuation)
		arena.move_child(evacuation,1)


func _settled(won: bool) -> void:
	if not won: return
	var f=activity.fighter
	sea.won(f.health,f.stored.kind if f.stored else -1)
	_save()


func _finished() -> void:
	pad=activity.hud.pad
	sound.volume=activity.sound.volume
	var old=activity
	activity=null
	remove_child(old)
	old.queue_free()
	lens.enabled=true
	lens.make_current()
	world.show()
	hud.show()
	_place(true)
	if step==C.REWARD: _menu("reward")
	elif step==C.HOLD: _say("adrift")
	else: _menu("retry")


func _follow(snap:=false) -> void:
	var aim:=clampi(roundi(hero.position.x)-137,0,WIDTH[zone]-320)
	if zone==5 and not sea.winch():
		# Keep both tension lines in shot at either winch.
		aim=clampi(roundi(hero.position.x)-100,0,60)+clampi(roundi(hero.position.x)-330,0,88)
	scroll=aim if snap else roundi(move_toward(scroll,aim,5))
	lens.position.x=scroll+160
	back.position.x=scroll


func _charge() -> void:
	var close:=absf(hero.position.x-target())<25
	if zone==0: close=close and absf(hero.velocity.x)<2 and hero.is_on_floor()
	if zone==2: close=close and flashing() and hero.is_on_floor()
	var speed:=4 if zone==1 and (not hero.is_on_floor() or hero.position.y<120) else 2
	if close: charge=mini(100,charge+speed)
	elif zone==0: charge=0
	if charge<100: return
	if step==C.LAND:
		s.primed=true
		_save()
		charge=0
		sound.play("bell")
	else: _movie("flip")


func _release() -> void:
	held=false
	if brake>=160 and sea.release(true):
		brake=0
		_save()
		_movie("tide")
	elif brake>16:
		brake=0
		_tip("CT_EARLY")
		sound.play("heavy")


func _physics_process(dt: float) -> void:
	if activity: return
	hud.queue_redraw()
	$World/Props.queue_redraw()
	if panel: return
	clock+=1
	if talk: return
	tick+=1
	if movie:
		_animate()
		return
	save_flash=maxi(0,save_flash-1)
	tip_ticks=maxi(0,tip_ticks-1)
	if brake:
		if brake<160:
			brake+=1
			if brake in [46,95,160]: sound.play("bell",0.85+brake/375.0)
		return
	var axis:=Input.get_axis("move_left","move_right")
	if mouse_go:
		var dx: float=mouse_x+scroll-hero.position.x
		axis=signf(dx) if absf(dx)>4 else 0.0
	hero.step(dt,axis,jump,mouse_jump or Input.is_action_pressed("jump"))
	jump=false
	var stop: int=WIDTH[zone]-14
	if zone<3:
		match step:
			C.LAND: stop=249 if s.primed else 188
			C.WORK: stop=499
			C.SECOND: stop=575
			C.INSPECT: stop=692
	if zone==6 and step==C.HOLD: stop=303
	hero.position.x=clampf(hero.position.x,14,stop)
	if (step==C.LAND and not s.primed) or (step==C.WORK and zone==1): _charge()
	_follow()


func _pause() -> void:
	if activity or panel: return
	held=false
	_menu("pause")
	sound.stop()


func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready(): _pause()


func _connection(_device: int,connected: bool) -> void:
	if not connected and Input.get_connected_joypads().is_empty():
		pad=false
		_pause()


func _input(event: InputEvent) -> void:
	if activity: return
	if event is InputEventMouseMotion:
		mouse_x=event.position.x
		if panel and event.relative.length_squared()>0:
			var i: int=hud.pick(event.position)
			if i>=0:
				selection=i
				pad=false
		return
	var click: bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT
	if brake and held and (event.is_action_released("ui_accept") or (click and not event.pressed)):
		_release()
		return
	if event is InputEventMouseButton and not event.pressed:
		if click: mouse_go=false
		else: mouse_jump=false
		return
	if event.is_echo() or not nav.accepts(event): return
	pad=event is InputEventJoypadButton or event is InputEventJoypadMotion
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
				_choose()
			elif hud.MENU.has_point(event.position): _cancel()
		elif accept: _choose()
		elif cancel: _cancel()
		elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			var down:=event.is_action_pressed("ui_down") or event.is_action_pressed("ui_right")
			selection=posmod(selection+(1 if down else -1),rows().size())
			sound.play("cue")
		return
	if (click and hud.MENU.has_point(event.position)) or (pad and event.is_action_pressed("options")):
		_pause()
		return
	if talk:
		if hud.review_line(event,click): return
		if click or accept or cancel: _next(cancel or (click and event.position.x>232 and event.position.y>=155))
		return
	if cancel:
		_pause()
		return
	if movie: return
	if brake:
		if accept or click: _release()
		return
	if click:
		mouse_x=event.position.x
		if near() and (event.position.y>=155 or absf(mouse_x+scroll-hero.position.x)<46): _interact()
		else: mouse_go=true
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		jump=true
		mouse_jump=true
	elif accept and near(): _interact()
	elif event.is_action_pressed("jump"): jump=true
