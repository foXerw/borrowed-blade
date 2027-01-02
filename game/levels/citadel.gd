extends "res://levels/chapter_walk.gd"
const City=preload("res://run/citadel.gd")
const Text=preload("res://ui/citadel_text.gd")
const S=City.Step
const A=City.A
const DESKS:=[134,358,582]
const PLUGS:=[654,714,774]
const LEVERS:=[132,310,488]
const WIDTH:=[868,680,814,404,680,548,828,658]
const STAGES:=["K01","K02","K03","K04","K05","E01","E02","E03"]
const WATCH:=[215,312,412,503]
const PAIR_NAMES:=["KC_BELL","KC_WINCH","KC_KNOT"]
const ACTIONS:=["KNOCK","ANSWER","PAGE","PAGE","SMITH","PAGE","UNPLUG","WRITE","LEAVE"]
const EVENTS:={"ANSWER":72,"DROP":70,"MODEL":140,"PUSH":87,"CLIMB":105,"SPOONS":173,
	"SIGN":65,"LEFT":42,"HELP":94,"OPEN":112,"PULL":67,"TOWN":69,"SHOP":72,"SQUARE":81,
	"DUCK":84,"ROW":129,"PLANK":57,"CHILD":123,"CUT":77,"RING":58,"TAKE":71,
	"LOOSE":59,"STONE":96,"NEXT":64,"WAKE":57,"DOOR":119}
const AFTER:={"HEDOR":130,"SATTIN":272,"DEEDS":406}
const WALK:={"SIGN":96,"LEFT":262,"HELP":262,"OPEN":473,
	"PULL":93,"TOWN":207,"SHOP":341,"SQUARE":470,"DUCK":627,"ROW":513,"PLANK":671,"CHILD":757,
	"CUT":96,"RING":177,"TAKE":269,"LOOSE":358,"STONE":431,"NEXT":515,"WAKE":483,"DOOR":584}
var city: City
var kitchen: City.Kitchen
var previous:=""
var test_id:=-1
var choice:=-1
var closing:=""
var origin:=0.0
var action: String:
	get: return closing if closing else city.moment()


func _ready() -> void:
	city=journal.city
	kitchen=city.kitchen
	_enter_chapter(city.state)


func gear() -> int:
	return City.gear(journal.chapter.state,journal.sea.state,journal.river.state)


func _zone() -> int:
	if s.ending>=0: return 5+s.ending
	if step<=S.SMITH: return 0
	if step==S.GALLERY: return 1
	if step<=S.FALL: return 2
	if step<=S.SPOONS: return 3
	return 4


func _spawn() -> int:
	if s.return_x>=0: return s.return_x
	if s.ending>=0: return maxi(30,target()-78)
	match step:
		S.TABLES,S.SMITH: return maxi(36,[44,44,86,193,408,530,598,730,766][kitchen.step])
		S.GALLERY: return LEVERS[s.post] if s.tried else 62
		S.SIGNALS: return WATCH[s.messages]-52
		S.UPPER,S.RELAY: return 518
		S.STAFF: return 643
		S.FALL: return 340
		S.CHOOSE,S.REPLAY: return LEVERS[s.post]
	return 42


func height_at(x: float) -> int:
	if zone!=2: return 139
	return 139-clampi(floori((x-66)/52),0,12)*5


func _place(reset:=false) -> void:
	var next:=_zone()
	if zone!=next:
		zone=next
		if ground:
			ground.collision_layer=0
			ground.queue_free()
		ground=StaticBody2D.new()
		ground.collision_layer=256
		world.add_child(ground)
		if zone==2:
			_floor(Rect2i(0,139,118,50),false)
			for i in range(1,13):
				_floor(Rect2i(66+i*52,139-5*i,52 if i<12 else 160,7),true)
		else: _floor(Rect2i(0,139,WIDTH[zone],50),false)
		reset=true
	if reset:
		var x:=_spawn()
		hero.reset_at(Vector2(x,height_at(x)))
		_follow(true)
	var armed: bool=step<S.SPOONS
	hero.get_node("Hero").combat_pose(0,0,null,0,armed)
	hero.get_node("Hero").imprint=guard.echo_for(s.slot) if armed and s.slot>=0 else null
	guard.visible=zone==0 and kitchen.step==A.GUARD
	if guard.visible:
		guard.reset(CUTS,Vector2(572,139),true)
		guard.configure(10,false,-1,s.tier)
	_stop()


func _resume() -> void:
	_place(true)
	if step==S.SETUP: _menu("setup")
	elif step in City.FIGHTS: _battle()
	elif city.offering(): _menu("reward")
	elif step==S.TABLES and kitchen.step==A.ANSWER: _movie("ANSWER")
	elif step==S.SPOONS: _movie("SPOONS")
	elif s.ending>=0: _say(action)
	elif step==S.CHOOSE and s.seen and s.return_x<0: _menu("archive")


func _commit() -> void:
	s.table=kitchen.snapshot()
	_save()


func _go(mark: int,scene:="") -> void:
	s.return_x=-1
	s.step=mark
	_commit()
	_place()
	if scene: _say(scene)
	elif city.offering(): _menu("reward")


func _next(skip: bool) -> void:
	page+=2
	sound.play("cue")
	if not skip and page<Text.PAGES[talk].size(): return
	var old:=talk
	talk=""
	page=0
	match old:
		"INTRO","CHART","TOP": _menu("reward")
		"DEBTS": _movie("DROP")
		"ORSEN": _movie("PUSH")
		"HANDS": _go(S.CHOOSE,"WAYS")
		"FINAL":
			closing=""
			_place(true)
			_menu("archive")


func _movie(name_: String) -> void:
	movie=name_
	tick=0
	origin=hero.position.x
	_stop()
	sound.play("bell" if name_ in ["ANSWER","RING","NEXT"] else "anchor")


func progress() -> float:
	if closing: return 1.0
	return smoothstep(0.0,EVENTS.get(movie,1),tick)


func _animate() -> void:
	var t:=progress()
	match movie:
		"ANSWER":
			if tick==45: sound.play("bell",1.29)
		"PUSH","CLIMB":
			hero.position.x=lerpf(origin,340 if movie=="PUSH" else 748,t)
			hero.position.y=height_at(hero.position.x)-roundi(sin(PI*t)*26)
			_follow()
		"SPOONS":
			if tick>=38 and tick<=137 and (tick-38)%9==0: sound.play("bell",0.85+tick/320.0)
		"DOOR","OPEN","CHILD":
			if tick in [41,63,92]: sound.play("bell" if tick<92 else "heavy",1.25)
	if tick<EVENTS[movie]: return
	var old:=movie
	movie=""
	match old:
		"ANSWER":
			kitchen.reply()
			_commit()
			_say("REPLY")
		"DROP": _say("OLD")
		"MODEL":
			if step==S.GALLERY and city.simulate(test_id,gear()): _commit()
			_say("PATH"+str(test_id))
		"PUSH":
			_go(S.FALL,"BACKUP")
		"CLIMB":
			s.hp=100
			_go(S.GATE,"TOP")
		"SPOONS": _say("HANDS")
		_: _advance_morning()


func _advance_morning() -> void:
	if s.beat+1>=City.EPISODES[s.ending].size():
		_record()
		return
	s.beat+=1
	_commit()
	if action=="HEDOR": _place(true)
	_say(action)


func _record(skipped:=false) -> void:
	if not skipped: closing=action
	movie=""
	talk=""
	if not city.finish_ending(): return
	_commit()
	if skipped: _place(true)
	_say("FINAL")


func _closest(points: Array,mask:=0) -> int:
	var best:=-1
	var gap:=INF
	for i in points.size():
		if mask & (1<<i): continue
		var d:=absf(hero.position.x-points[i])
		if d<gap:
			best=i
			gap=d
	return best


func station() -> int:
	# Ferry and stair door are usable separately from the three handles.
	if hero.position.x<81: return -1
	if step==S.GALLERY and hero.position.x>552: return 3
	return _closest(LEVERS)


func target() -> int:
	if s.ending>=0: return AFTER.get(action,WALK.get(action,160))
	match step:
		S.SETUP: return 71
		S.TABLES,S.SMITH:
			match kitchen.step:
				A.KNOCK,A.ANSWER: return 72
				A.READ_FIRST,A.READ_SECOND,A.READ_LAST: return DESKS[kitchen.lit_tables()]
				A.GUARD: return 530
				A.UNPLUG: return PLUGS[_closest(PLUGS,kitchen.loose)]
				A.INSCRIBE: return 782
				_: return 834
		S.GALLERY,S.CHOOSE:
			var id:=station()
			if id<0: return 38
			if id==3: return 612
			return LEVERS[id]
		S.LOWER,S.FROST: return 145
		S.SIGNALS: return WATCH[s.messages]
		S.UPPER,S.RELAY: return 606
		S.STAFF: return 739
		S.FALL: return 388
		S.GATE,S.CROWN: return 282
	return 160


func goal() -> String:
	if s.ending>=0: return "KA_"+action
	match step:
		S.TABLES,S.SMITH: return "KA_"+ACTIONS[kitchen.step]
		S.GALLERY,S.CHOOSE:
			var id:=station()
			if id<0: return "KC_FERRY" if step==S.GALLERY else "KC_RECALL"
			if id==3: return "KC_MAP"
			return City.END_KEYS[id]
		S.LOWER,S.FROST: return "KC_FROST"
		S.SIGNALS: return "KC_REPLY"+str(s.messages)
		S.UPPER,S.RELAY: return "KC_PAIR"
		S.STAFF: return "KC_ORSEN"
		S.FALL: return "KC_LADDER"
		S.GATE,S.CROWN: return "KC_BOSS"
	return "KC_TITLE"


func near() -> bool:
	return not movie and not talk and step not in City.FIGHTS and hero.is_on_floor() and absf(hero.position.x-target())<=19 and hero.position.y<=height_at(target())+6


func _interact() -> void:
	if s.ending>=0:
		if action in AFTER: _advance_morning()
		elif action in ["RING","TAKE","LOOSE","STONE","NEXT"]: _menu("shift")
		else: _movie(action)
		return
	match step:
		S.TABLES:
			match kitchen.step:
				A.KNOCK:
					kitchen.knock()
					_movie("ANSWER")
				A.READ_FIRST,A.READ_SECOND,A.READ_LAST:
					var n:=kitchen.lit_tables()
					kitchen.read_bundle(n)
					_place()
					_say("TABLE"+str(n))
				A.GUARD:
					_menu("fight")
					return
				A.UNPLUG:
					if kitchen.pull(_closest(PLUGS,kitchen.loose)):
						sound.play("heavy")
						_tip("KC_LOOSE")
				A.INSCRIBE:
					kitchen.inscribe()
					_say("DEBTS")
				A.EXIT:
					_go(S.GALLERY,"CHART")
					return
			_commit()
		S.GALLERY,S.CHOOSE:
			choice=station()
			previous=""
			if choice==-1: _menu("sides")
			elif choice==3:
				if s.tried&3==3: _go(S.LOWER,"PLANS")
				else: _tip("KC_BOTH")
			elif not City.available(choice,gear()): _menu("sides")
			elif step==S.GALLERY:
				test_id=choice
				_movie("MODEL")
			else: _menu("confirm")
		S.LOWER,S.UPPER,S.GATE: _menu("fight")
		S.SIGNALS:
			var n: int=s.messages
			s.messages+=1
			_go(S.UPPER if s.messages==4 else S.SIGNALS,"CALL"+str(n))
		S.STAFF: _say("ORSEN")
		S.FALL: _movie("CLIMB")


func rows() -> Array:
	match panel:
		"setup": return ["KC_GO","O"+str(s.style),"LEVEL","HOME"]
		"reward":
			var out: Array=[]
			for pair in City.OFFERS[s.picks.size()]:
				out.append(tr("R"+str(pair[0]))+"   +   "+tr("R"+str(pair[1])))
			return out+["HEAL"]
		"fight": return ["FD_FIGHT","BACK"]
		"retry": return ["LL_RETRY","LL_GUARD","KC_RETURN" if step==S.REPLAY else "HOME"]
		"pause":
			var out:=["RESUME","BUILD"]
			if s.ending>=0: out.append("KC_SKIP")
			elif step in [S.GALLERY,S.CHOOSE] and not movie and not talk and not city.offering():
				out.append("KC_FERRY" if step==S.GALLERY else "KC_RECALL")
				if s.seen: out.append("KC_BOOK")
			out.append("HOME")
			return out
		"sides": return PAIR_NAMES+["BACK"]
		"confirm": return ["KC_ACCEPT","KC_PREVIEW","BACK"]
		"shift": return ["KA_RING","KA_TAKE","KA_LOOSE"] if action in ["RING","TAKE","LOOSE"] else ["KA_NEXT","KA_WAIT"]
		"archive": return ["KC_RETURN","KC_RECALL","KC_REPLAY","KC_AGAIN","HOME"]
		"again":
			var out: Array=[]
			for i in 3:
				if s.seen & (1<<i): out.append(City.END_NAMES[i])
			return out+["BACK"]
		"skip": return ["BACK","KC_SKIP"]
	return ["BACK"]


func _adjust_row(direction: int) -> bool:
	if panel!="setup" or selection not in [1,2]: return false
	if selection==1: s.style=posmod(s.style+direction,3)
	else: s.tier=posmod(s.tier+direction,5)
	sound.play("cue")
	return true


func _cancel() -> void:
	match panel:
		"setup","retry": _home()
		"reward": _menu("pause")
		"items","skip": _menu("pause")
		"again": _menu("archive")
		"sides": _menu(previous)
		"pause":
			if city.offering() and not talk: _menu("reward")
			else: _menu("")
		_: _menu("")


func _visit(index: int) -> void:
	if gear() & (1<<index):
		sound.play("cue")
		return
	match index:
		0:
			if not journal.chapter.return_to_well(): return
		1: journal.sea.state.side=true
		2: journal.river.state.side=true
	s.post=_closest(LEVERS)
	s.return_x=roundi(hero.position.x)
	_commit()
	set_process_input(false)
	journal.visit_side.emit()


func _choose() -> void:
	if _adjust_row(1): return
	var key: String=rows()[selection]
	if key in ["BACK","RESUME"]:
		_cancel()
		return
	if panel=="reward":
		if city.pick(selection):
			_commit()
			_menu("")
		return
	if panel=="sides":
		_visit(selection)
		return
	var source:=panel
	_menu("")
	if source=="shift":
		if key==("KA_WAIT" if action=="STONE" else "KA_"+action):
			_movie(action)
		else: _tip("KC_WRONG")
		return
	if source=="again":
		choice=City.END_NAMES.find(key)
		key="KC_ACCEPT"
	match key:
		"KC_GO": _go(S.TABLES,"INTRO")
		"HOME": _home()
		"BUILD": _menu("items")
		"KC_SKIP":
			if source=="skip": _record(true)
			else: _menu("skip")
		"KC_RETURN":
			if step==S.REPLAY: _go(S.CHOOSE)
		"KC_FERRY","KC_RECALL":
			previous=source
			_menu("sides")
		"KC_BOOK": _menu("archive")
		"KC_AGAIN": _menu("again")
		"KC_PREVIEW":
			test_id=choice
			_movie("MODEL")
		"KC_ACCEPT":
			if city.begin_ending(choice,gear()):
				_commit()
				_place(true)
				_say(action)
		"LL_RETRY","LL_GUARD": _battle(key=="LL_GUARD")
		"FD_FIGHT","KC_REPLAY":
			if city.engage():
				_commit()
				_battle()


func _battle(guarded:=false) -> void:
	var path: String="sparring"
	if step==S.SMITH: path="foundry_duel"
	elif step in [S.CROWN,S.REPLAY]: path="crown_duel"
	var room:=city.encounter()
	if room.stage<3: room.scenery=["kitchen","lower","upper"][room.stage]
	_start_duel(load("res://levels/"+path+".tscn"),room,guarded)


func _settled(won: bool) -> void:
	if not won: return
	var f=activity.fighter
	if city.victory(f.health,f.stored.kind if f.stored else -1): _commit()


func _finished() -> void:
	_restore_world()
	if step in City.FIGHTS: _menu("retry")
	else: _resume()


func _follow(snap:=false) -> void:
	var aim:=clampi(roundi(hero.position.x)-147,0,WIDTH[zone]-320)
	scroll=aim if snap else roundi(move_toward(scroll,aim,7))
	lens.position.x=scroll+160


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
	var axis:=Input.get_axis("move_left","move_right")
	if mouse_go:
		var dx: float=mouse_x+scroll-hero.position.x
		axis=signf(dx) if absf(dx)>4 else 0.0
	var at: int=height_at(hero.position.x)
	var climb: bool=zone==2 and hero.is_on_floor() and not jump
	hero.step(dt,axis,jump,mouse_jump or Input.is_action_pressed("jump"))
	jump=false
	var limit: int=WIDTH[zone]-14
	if zone==2 or step==S.GATE or (zone==0 and kitchen.step<=A.GUARD): limit=target()+30
	hero.position.x=clampf(hero.position.x,14,limit)
	if zone==2:
		var h:=height_at(hero.position.x)
		if (climb and h<at) or hero.position.y>h+7: hero.position.y=h
	_follow()
