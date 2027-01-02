extends "res://levels/chapter_walk.gd"
const Forge=preload("res://run/foundry.gd")
const Lesson=preload("res://run/foundry_lesson.gd")
const F=Forge.Step
const W=Forge.Weight
const Text=preload("res://ui/foundry_text.gd")
const Duel=preload("res://levels/foundry_duel.tscn")
const WIDTH:=[618,677,543,831,851,320,320,451]
const CODES:=["F01","F02","F03","F03","F04","F05","F05","F05"]
const BENCHES:=[120,290]
const CHAINS:=[507,743]
const DOCK:=718
const DURATION:={"model":95,"stuck":198,"pin":62,"align":112,"map":133,"down":134,
	"slip":48,"jack":49,"wheel":65,"hit":42,"lift":172,"bounce":73,"catch":99,
	"bowls":195,"nail":56,"city":117}
const TARGET:={F.DOLL:428,F.PIN:290,F.ARCH:568,F.RULER:165,F.PAPERS:313,F.SMITH:409,
	F.BAND:537,F.SHAFT:626,F.CRADLE:172,F.LADDER:467,F.LOWER:164,F.DEEP:367,F.CAGE:625,
	F.PAWL:190,F.MAIL:366,F.BENCH:462,F.DOOR:780,F.HAND:138,F.NAIL:182,F.ASCEND:380}
const GOALS:={F.DOLL:"ENEMY_9",F.PIN:"FD_PIN",F.ARCH:"FD_ARCH",F.RULER:"FD_RULER",
	F.PAPERS:"FD_PAPERS",F.SMITH:"ENEMY_10",F.BAND:"FD_BAND",F.SHAFT:"FD_SHAFT",
	F.CRADLE:"FD_MAP",F.LADDER:"FD_DOWN",F.LOWER:"ENEMY_9",F.DEEP:"ENEMY_10",
	F.CAGE:"FD_LIFT",F.MAIL:"FD_MAIL",F.BENCH:"FD_BENCH",F.PUSH:"FD_PUSH",
	F.DOOR:"FD_DOOR",F.HAND:"FD_HAND",F.NAIL:"FD_NAIL",F.ASCEND:"FD_CITY"}
var forge: Forge
var lesson:=Lesson.new()
var station:=0
var previous:=""
var press:=false
var block:=559.0
var taps:=0


func _ready() -> void:
	forge=journal.foundry
	_enter_chapter(forge.state)


func _rebuild() -> void:
	lesson=Lesson.new()
	for j in 2:
		if s.seen & (1<<j):
			for n in (3 if j==0 else 18): lesson.beat(j as Lesson.Bench)
	lesson.cleared=step>=F.PIN
	if step>F.PIN: lesson.pull_pin()
	lesson.changed.connect(_cue)


func _cue(bench: int,beat: int) -> void:
	if beat==Lesson.Beat.PRESS: sound.play("heavy",0.87 if bench else 1.0)
	else: sound.play("bell",0.89 if not beat else 1.34)


func _spawn() -> float:
	match step:
		F.LESSON: return 48 if not s.seen else (161 if s.seen==1 else 246)
		F.DOLL: return 336
		F.PIN: return 397
		F.ARCH: return 306
		F.PAPERS: return 200
		F.SMITH: return 317
		F.BAND: return 461
		F.SHAFT: return 546
		F.LADDER: return 218
		F.DEEP: return 239
		F.WEIGHTS:
			for i in 2:
				if s.weights[i] in [W.HELD,W.FREE]: return CHAINS[i]
			return 625 if s.weights.has(W.HUNG) else 421
		F.CAGE: return 565
		F.MAIL: return 263
		F.BENCH: return 373
		F.PUSH: return 471
		F.DOOR: return 684
		F.HAND: return 71
		F.BOWLS: return 38
		F.NAIL: return 103
		F.ASCEND: return 214
		F.END: return 374
	return 46


func _place(reset:=false) -> void:
	var next:=forge.chamber()
	if zone!=next:
		zone=next
		if ground:
			ground.collision_layer=0
			ground.queue_free()
		ground=StaticBody2D.new()
		ground.collision_layer=256
		world.add_child(ground)
		_floor(Rect2i(0,139,WIDTH[zone],54),false)
		if zone==1: _floor(Rect2i(124,115,84,6),true)
		if zone==4: _floor(Rect2i(145,114,98,6),true)
		reset=true
	if reset:
		block=DOCK if step>=F.DOOR else 559
		hero.reset_at(Vector2(_spawn(),139))
		hero.get_node("Hero").combat_pose(0,0,null,0,step!=F.HAND)
		_follow(true)
	hero.visible=zone!=6
	hero.get_node("Hero").imprint=guard.echo_for(s.slot) if s.slot>=0 and step!=F.HAND else null
	guard.visible=step in Forge.ENTRY or step==F.HAND
	if guard.visible:
		var style: int=11 if step==F.HAND else Forge.ENEMIES[Forge.ENTRY.find(step)]
		guard.reset(CUTS,Vector2(target()+45,139),true)
		guard.configure(style,false,s.echo,s.tier)
		if step==F.HAND:
			guard.phase=2
			guard.released=3
			guard.position.x=175
		elif step==F.DOOR: guard.position.x=811
	tip_ticks=0
	_stop()


func _resume() -> void:
	_rebuild()
	_place(true)
	if not s.prepared: _menu("setup")
	elif _reward_due(): _menu("reward")
	elif step in Forge.FIGHTS: _battle()
	elif step==F.LESSON and not s.seen: _say("intro")
	elif step==F.HAND: _tip("FD_NO_SWORD")
	elif step==F.BOWLS: _movie("bowls")
	elif step==F.END:
		if journal.city.state.is_empty(): _menu("end")
		else: _citadel()


func _advance(mark: int) -> void:
	s.step=mark
	_save()
	_place()


func _next(skip: bool) -> void:
	page+=2
	sound.play("cue")
	if not skip and page<Text.PAGES[talk].size(): return
	var old:=talk
	talk=""
	page=0
	match old:
		"papers": _advance(F.SMITH)
		"band": _advance(F.SHAFT)
		"offer": _movie("map")
		"refuse": _advance(F.LADDER)
		"claw": _advance(F.MAIL)
		"mail": _advance(F.BENCH)
		"letter":
			s.read=true
			_advance(F.PUSH)
		"face": _battle_start()
		"message": _advance(F.NAIL)
		"promise":
			_advance(F.END)
			_menu("end")


func _movie(name_: String) -> void:
	movie=name_
	tick=0
	_stop()
	if movie in ["lift","city","down"]: hero.position.x=scroll+160
	if name_ in ["model","stuck","pin","bowls"]: return
	sound.play("heavy" if name_ in ["jack","slip","bounce","hit","catch"] else "anchor")


func _animate() -> void:
	match movie:
		"model":
			if tick in [1,31,61]: lesson.beat(Lesson.Bench.MODEL)
		"stuck":
			if tick==1 or (tick>=16 and tick<=176 and tick%10==6): lesson.beat(Lesson.Bench.PINNED)
		"pin":
			if tick==29: lesson.pull_pin()
		"bowls":
			if tick in [76,110,144]:
				taps+=1
				sound.play("bell",1.25)
		"align","lift","down","city":
			if tick%33==1: sound.play("anchor",0.8+tick/390.0)
		"bounce":
			if tick==36: sound.play("heavy")
		"catch":
			hero.position.x=lerpf(138,144,smoothstep(1,64,tick))
			if tick==55: sound.play("break")
		"hit":
			if tick==24: sound.play("impact")
	if tick<DURATION[movie]: return
	var old:=movie
	movie=""
	match old:
		"model","stuck":
			if forge.observe(station):
				_save()
				_place()
				if step==F.DOLL: _say("seventeen")
		"pin":
			if lesson.exit_open():
				_advance(F.ARCH)
				_say("third")
		"align": _advance(F.PAPERS)
		"map": _say("refuse")
		"down": _advance(F.LOWER)
		"slip": _tip("FD_FIRST")
		"jack","hit","wheel":
			if step==F.CAGE: _tip("FD_EVEN")
		"lift":
			_advance(F.PAWL)
			_say("back")
		"bounce": _say("claw")
		"catch":
			_advance(F.BOWLS)
			_movie("bowls")
		"bowls": _say("message")
		"nail":
			_advance(F.ASCEND)
			_say("six")
		"city": _say("promise")


func _bench() -> int:
	if s.seen!=0: return 1 if s.seen==1 else 0
	return 0 if hero.position.x<205 else 1


func _chain() -> int:
	if s.weights[0]==W.HUNG: return 1
	if s.weights[1]==W.HUNG: return 0
	return 0 if hero.position.x<625 else 1


func _reward_due() -> bool:
	return step not in Forge.LAMPS and forge.offering()


func target() -> int:
	if step in Forge.LAMPS and forge.offering(): return Forge.LAMPS[step]
	match step:
		F.LESSON: return BENCHES[_bench()]
		F.WEIGHTS: return CHAINS[_chain()]
		F.PUSH: return roundi(block)-17
	return TARGET.get(step,160)


func goal() -> String:
	if forge.offering(): return "REWARD"
	match step:
		F.LESSON: return "FD_MODEL" if _bench()==0 else "FD_STUCK"
		F.WEIGHTS: return ["FD_RUST","FD_HOLD","FD_HANG"][s.weights[_chain()]]
		F.PAWL: return "FD_RELEASE" if press else "FD_PAWL"
	return GOALS.get(step,"FD_TITLE")


func near() -> bool:
	if movie or step in [F.PUSH,F.END,F.BOWLS] or step in Forge.FIGHTS: return false
	if not hero.is_on_floor() or absf(hero.position.x-target())>19: return false
	if step==F.PAWL: return not press and hero.position.y<117
	if step==F.RULER: return hero.position.y<119
	return true


func _interact() -> void:
	if forge.offering():
		_menu("reward")
		return
	if step in Forge.ENTRY:
		_menu("fight")
		return
	match step:
		F.LESSON:
			station=_bench()
			_movie("model" if station==0 else "stuck")
		F.PIN: _movie("pin")
		F.ARCH: _advance(F.RULER)
		F.RULER: _movie("align")
		F.PAPERS: _say("papers")
		F.BAND: _say("band")
		F.SHAFT: _advance(F.CRADLE)
		F.CRADLE: _say("offer")
		F.LADDER: _movie("down")
		F.WEIGHTS:
			station=_chain()
			_menu("weight")
		F.CAGE: _movie("lift")
		F.PAWL:
			press=true
			sound.play("heavy")
		F.MAIL: _say("mail")
		F.BENCH: _menu("letter")
		F.HAND: _movie("catch")
		F.NAIL: _movie("nail")
		F.ASCEND: _movie("city")


func rows() -> Array:
	match panel:
		"setup": return ["FD_GO","O"+str(s.style),"LEVEL","FD_RIVER"]
		"items": return ["BACK"]
		"reward":
			var pair: Array=Forge.PAIRS[s.picks.size()]
			return ["R"+str(pair[0]),"R"+str(pair[1]),"HEAL"]
		"fight": return ["FD_FIGHT","BACK"]
		"retry": return ["LL_RETRY","LL_GUARD","HOME"]
		"pause": return ["RESUME","BUILD","FD_RECORD","FD_RIVER","HOME"]
		"log": return ["BACK"]
		"letter": return ["FD_READ","FD_KEEP","BACK"]
		"end": return ["KC_GO","FD_RECORD","BUILD","FD_RIVER","HOME"]
		"weight":
			match s.weights[station]:
				W.RUST:
					if s.slot==Forge.Echo.Kind.HAMMER: return ["FD_STRIKE","FD_WHEEL","BACK"]
					return ["FD_WHEEL","BACK"]
				W.FREE: return ["FD_HOLD","FD_HANG","BACK"]
				W.HELD: return ["FD_HANG","BACK"]
	return ["BACK"]


func _cancel() -> void:
	if panel in ["end","retry"]: _home()
	elif panel=="setup": _return_river()
	elif panel in ["log","items"]: _menu(previous)
	elif panel=="reward" and _reward_due(): _menu("pause")
	elif _reward_due(): _menu("reward")
	else: _menu("")


func _return_river() -> void:
	set_process_input(false)
	revisit.emit()


func _adjust_row(direction: int) -> bool:
	if panel!="setup" or selection not in [1,2]: return false
	if selection==1: s.style=posmod(s.style+direction,3)
	else: s.tier=posmod(s.tier+direction,5)
	sound.play("cue")
	return true


func _back_away() -> bool:
	if step!=F.HAND or not near(): return false
	hero.reset_at(Vector2(85,139))
	_tip("FD_NO_SWORD")
	return true


func _choose() -> void:
	if _adjust_row(1): return
	if panel=="reward":
		if forge.pick(selection):
			_save()
			_menu("")
		return
	var action: String=rows()[selection]
	if action in ["BACK","RESUME"]:
		_cancel()
		return
	previous=panel
	_menu("")
	match action:
		"FD_GO":
			s.prepared=true
			_save()
			_say("intro")
		"HOME": _home()
		"BUILD": _menu("items")
		"FD_RECORD": _menu("log")
		"FD_RIVER": _return_river()
		"KC_GO": _citadel()
		"FD_READ": _say("letter")
		"FD_KEEP": _advance(F.PUSH)
		"LL_RETRY","LL_GUARD": _battle(action=="LL_GUARD")
		"FD_FIGHT":
			if step==F.DOOR: _say("face")
			else: _battle_start()
		"FD_WHEEL","FD_HOLD","FD_HANG","FD_STRIKE":
			if not forge.adjust(station,action):
				_movie("slip")
				return
			if action=="FD_STRIKE": hero.get_node("Hero").imprint=null
			_save()
			_movie("wheel" if action=="FD_WHEEL" else "hit" if action=="FD_STRIKE" else "jack")


func _citadel() -> void:
	if journal.city.start(s): _save()
	if journal.city.state.is_empty(): return
	_menu("")
	lens.enabled=false
	world.hide()
	hud.hide()
	activity=load("res://levels/citadel.tscn").instantiate()
	activity.journal=journal
	activity.pad=pad
	activity.persist=persist
	add_child(activity)
	activity.set_process_input(false)
	activity.call_deferred("set_process_input",true)


func _battle_start() -> void:
	s.step=Forge.FIGHTS[Forge.ENTRY.find(step)]
	_save()
	_battle()


func _battle(guarded:=false) -> void:
	_start_duel(Duel,forge.encounter(),guarded)


func _settled(won: bool) -> void:
	if not won: return
	var fighter=activity.fighter
	forge.won(fighter.health,fighter.stored.kind if fighter.stored else -1,activity.foe.last_seen)
	_save()


func _finished() -> void:
	_restore_world()
	if step in Forge.FIGHTS: _menu("retry")
	else: _resume()


func _follow(snap:=false) -> void:
	var aim:=clampi(roundi(hero.position.x)-135,0,WIDTH[zone]-320)
	if step in [F.CAGE,F.WEIGHTS]:
		# Keep both chains in view while working, then follow to either wall.
		aim=clampi(465,roundi(hero.position.x)-268,roundi(hero.position.x)-52)
		aim=clampi(aim,0,WIDTH[zone]-320)
	scroll=aim if snap else roundi(move_toward(scroll,aim,5))
	lens.position.x=scroll+160


func _shove(dt: float,axis: float) -> void:
	var gap: float=block-hero.position.x
	if gap<10 or gap>23 or not hero.is_on_floor() or axis<=0: return
	var last:=block
	block=minf(DOCK,block+dt*58)
	if int(block/25)!=int(last/25): sound.play("heavy",0.72)
	hero.position.x=minf(hero.position.x,block-17)
	if block==DOCK:
		s.hp=100
		_advance(F.DOOR)
		_tip("FD_READY")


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
	hero.step(dt,axis,jump,mouse_jump or Input.is_action_pressed("jump"))
	jump=false
	var limit: int=WIDTH[zone]-14
	if step in Forge.ENTRY: limit=target()+14
	if step==F.HAND: limit=148
	hero.position.x=clampf(hero.position.x,14,limit)
	if step==F.PUSH: _shove(dt,axis)
	if step==F.PAWL and press and (absf(hero.position.x-190)>48 or not hero.is_on_floor()):
		press=false
		_movie("bounce")
	if step==F.HAND and near(): hero.facing=1
	_follow()
