extends "res://levels/chapter_walk.gd"
## A shared camp between three out-and-back lanes. Only story checkpoints
## cross scenes. Feet, the wheel and moving props are reconstructed locally.
const River=preload("res://run/river.gd")
const R=River.Step
const Cart=River.Cart
const Stop=Cart.Stop
const T=River.Test
const Text=preload("res://ui/river_text.gd")
const Duel=preload("res://levels/river_duel.tscn")
const WIDTH:=[860,992,464,704,554,488,606]
const CODES:=["R01","R02","S03","R03","R04","R04","R05"]
const CHANNELS:=[720,611,503]
const BOARDS:=[470,320,113]
const SHELVES:=[Rect2i(424,115,82,6),Rect2i(175,115,78,6)]
const TRIALS:=[360,261,167,88,345,393]
const DOORS:=[63,119,185]
const DURATION:={"hatch":92,"raft":93,"pass":54,"snag":51,"print":145,"light":68,"bowl":46,"part":142}
var cart:=Cart.new()
var river: River


func _ready() -> void:
	river=journal.river
	_enter_chapter(river.state)


func _zone() -> int:
	if s.side: return 2
	if step<=R.RAFT: return 0
	if step<=R.FORK: return 1
	if step<=R.EXIT: return 3
	if step in [R.TENT,R.MEAL,R.GATE]: return 4
	if step<=R.RETURN: return 5
	return 6


func _spawn() -> int:
	if s.side: return 410
	match step:
		R.CART: return 797 if not s.stop else (316 if s.stop>=Stop.HELD else roundi(cart.x)+26)
		R.FORK: return 130
		R.HATCH: return 365
		R.RAFT: return 201
		R.BOARDS: return [528,417,302][s.boards]
		R.EXIT: return 117
		R.TENT,R.MEAL,R.GATE: return 348
		R.LAMP: return 313 if s.homes==0 else 441
		R.RETURN: return DOORS[s.homes]
		R.OPEN,R.END: return 365
	return WIDTH[zone]-40


func _terrain() -> void:
	if zone==1:
		# Use the same height function for the walkable bank and the wheels.
		var road:=CollisionPolygon2D.new()
		var p:=PackedVector2Array()
		for x in range(0,993,8): p.append(Vector2(x,Cart.road_height(x)))
		p.append(Vector2(992,192))
		p.append(Vector2(0,192))
		road.polygon=p
		ground.add_child(road)
		_floor(Rect2i(145,64,98,6),true)
		return
	_floor(Rect2i(0,139,WIDTH[zone],50),false)
	if zone==3:
		for r in SHELVES: _floor(r,true)
	if zone==5: _floor(Rect2i(86,115,71,6),true)


func _place(reset:=false) -> void:
	var next:=_zone()
	if next!=zone:
		zone=next
		if ground:
			ground.collision_layer=0
			ground.queue_free()
		ground=StaticBody2D.new()
		ground.collision_layer=128
		world.add_child(ground)
		_terrain()
		reset=true
	if reset:
		cart.restore(s.stop)
		var x:=_spawn()
		hero.reset_at(Vector2(x,Cart.road_height(x)-1 if zone==1 else 139))
		hero.facing=-1
		hero.get_node("Hero").combat_pose(0,0,null,0)
		_follow(true)
	hero.get_node("Hero").imprint=guard.echo_for(s.slot) if s.slot>=0 else null
	guard.visible=not s.side and step in [R.BANK,R.HULL,R.ALLEY,R.GATE]
	if zone==6:
		guard.visible=true
		guard.reset(CUTS,Vector2(263,139),true)
		guard.configure(8,false,0,s.tier)
		guard.facing=-1
	elif guard.visible:
		var id: int=[R.BANK,R.HULL,R.ALLEY,R.GATE].find(step)
		guard.reset(CUTS,Vector2(target()-47,139),true)
		guard.configure([6,7,0,8][id],false,0,s.tier)
		guard.facing=1
	tip_ticks=0
	_stop()


func _resume() -> void:
	_place(true)
	if s.side:
		if s.knots==0: _say("shed" if step==R.FORK else "later")
		if s.knots==T.DONE: _say("done")
		return
	if step in River.FIGHTS: _battle()
	elif step==R.BANK: _say("bank")
	elif step==R.CART and s.stop==0: _say("cart")
	elif step==R.TENT and s.homes==0: _say("promise")
	elif step==R.OPEN: _movie("part")
	elif step==R.END:
		if journal.foundry.state.is_empty(): _menu("end")
		else: _foundry()


func _next(skip: bool) -> void:
	page+=2
	sound.play("cue")
	if not skip and page<Text.PAGES[talk].size(): return
	var old:=talk
	talk=""
	page=0
	match old:
		"done": _side(false)
		"challenge": _engage()
		"end":
			_checkpoint(R.END)
			_menu("end")


func _checkpoint(mark: int,reset:=false) -> void:
	s.step=mark
	_save()
	_place(reset)


func _movie(kind: String) -> void:
	movie=kind
	tick=0
	_stop()
	sound.play("heavy" if kind in ["snag","hatch"] else "bell")


func _animate() -> void:
	if movie=="raft": hero.position.x=maxf(7,hero.position.x-0.8)
	if movie in ["print","part"] and tick%37==0: sound.play("bell",0.72+tick/300.0)
	if movie=="hatch": lens.position.y=90-roundi(10*sin(PI*tick/92.0))
	if movie=="part":
		scroll=66+roundi(31*smoothstep(50,140,tick))
		lens.position.x=scroll+160
		guard.frame=tick
	if tick<DURATION[movie]: return
	var old:=movie
	movie=""
	match old:
		"hatch":
			_checkpoint(R.RAFT)
			_say("home")
		"raft":
			s.step=R.CART
			_save()
			_resume()
		"pass":
			if s.knots==T.DONE: _say("done")
		"snag": _tip("RV_TRAPPED")
		"print": _say("duck" if s.duck else "pip")
		"light": _checkpoint(R.RETURN)
		"bowl":
			s.bowls+=1
			if s.bowls==2:
				s.hp=100
				_checkpoint(R.GATE)
				_say("meal")
			else: _save()
		"part": _say("end")


func _duck() -> bool:
	return step==R.BOARDS and s.boards==2 and not s.duck and hero.position.y<120 and absf(hero.position.x-210)<36


func target() -> int:
	if s.side: return TRIALS[s.knots]
	match step:
		R.BANK: return 398
		R.HATCH: return 201
		R.RAFT: return 80
		R.CART:
			if s.stop==Stop.HELD: return 185
			return roundi(cart.x)+24
		R.FORK: return 65
		R.HULL: return 603
		R.BOARDS: return 210 if _duck() else BOARDS[s.boards]
		R.EXIT: return 42
		R.TENT: return 177
		R.ALLEY: return 335
		R.LAMP: return DOORS[s.homes]
		R.RETURN: return 440
		R.MEAL: return 406
		R.GATE: return 74
		R.OPEN,R.END: return 160
	return 320


func goal() -> String:
	if s.side: return ["RV_GLOVE","RV_GAP","RV_DRY","RV_WET","RV_HAND","RV_LEAVE"][s.knots]
	match step:
		R.BANK: return "RV_JUMP" if hero.position.x>483 else "ENEMY_6"
		R.HATCH: return "RV_HATCH"
		R.RAFT: return "RV_RAFT"
		R.CART:
			if not s.stop and hero.position.x>=cart.x+19: return "RV_LEFT"
			return ["RV_PUSH","RV_JOIN","RV_TWO","RV_THIRD","RV_LATCH","RV_ROLL"][s.stop]
		R.FORK: return "RV_FORK"
		R.HULL: return "ENEMY_7"
		R.BOARDS: return "RV_DUCK" if _duck() else ["RV_HIGH","RV_LOW","RV_SIX"][s.boards]
		R.EXIT: return "RV_EXIT"
		R.TENT: return "RV_LANE"+str(s.homes)
		R.ALLEY: return "RV_WELL"
		R.LAMP: return "RV_LIT"+str(s.homes)
		R.RETURN: return "RV_PLATE"+str(s.homes)
		R.MEAL: return "RV_BOWL"+str(s.bowls)
		R.GATE: return "RV_GATE"
	return "RV_TITLE"


func near() -> bool:
	if movie or not hero.is_on_floor() or absf(hero.position.x-target())>20: return false
	if step==R.CART:
		return s.stop==Stop.FIRST or (s.stop==Stop.HELD and hero.position.y<70 and absf(hero.position.x-185)<=16)
	if step==R.BOARDS and not s.boards: return hero.position.y<120
	if step==R.LAMP and s.homes==1: return hero.position.y<120
	return true


func _interact() -> void:
	if s.side:
		if s.knots==T.DONE: _side(false)
		else: _menu("rope")
		return
	match step:
		R.BANK,R.HULL,R.ALLEY: _menu("fight")
		R.HATCH: _movie("hatch")
		R.RAFT: _movie("raft")
		R.CART:
			if cart.join_worker(): _say("help")
			elif cart.lift_latch(hero.position.x,hero.position.y<70): sound.play("anchor")
			_cart_save()
		R.FORK: _menu("fork")
		R.BOARDS:
			if _duck():
				s.duck=true
				sound.play("bell")
				_save()
				_tip("RV_DUCK")
			else:
				s.boards+=1
				sound.play("heavy")
				if s.boards==3:
					_checkpoint(R.EXIT)
					_movie("print")
				else:
					_save()
					if s.boards==2: _tip("RV_HIGH_DUCK")
		R.EXIT:
			s.step=R.TENT
			_save()
			_resume()
		R.TENT: _checkpoint(R.ALLEY if not s.homes else R.LAMP)
		R.LAMP: _movie("light")
		R.RETURN:
			if river.check_plate():
				_save()
				_place(true)
				_say("arrive"+str(s.homes))
		R.MEAL: _movie("bowl")
		R.GATE: _menu("gate")


func rows() -> Array:
	var options: Array=[]
	match panel:
		"pause":
			options=["RESUME","RV_LOG"]
			if s.side: options.append("RV_LEAVE")
			options.append("HOME")
		"log": return ["BACK"]
		"fight": return ["CT_BATTLE","BACK"]
		"retry": return ["LL_RETRY","LL_GUARD","HOME"]
		"rope":
			match s.knots:
				T.GLOVE: options=["RV_SOAK"]
				T.SPACE: options=["RV_TIGHT","RV_PALM"]
				T.DRY,T.WET: options=["RV_DRY","RV_SOAK"]
				T.PASS: options=["RV_DROP","RV_SWAP"]
			options.append_array(["RV_LEAVE","BACK"])
		"fork","gate","end":
			if panel=="end": options.append("FD_GO")
			else: options.append("RV_SHIP" if panel=="fork" else "RV_DUEL")
			if s.knots!=T.DONE: options.append("RV_SIDE")
			if panel=="end": options.append_array(["RV_PIER","RV_LOG","HOME"])
			else: options.append("BACK")
	return options


var previous:=""


func _cancel() -> void:
	if panel=="log": _menu(previous)
	elif panel in ["retry","end"]: _home()
	else: _menu("")


func _choose() -> void:
	var action: String=rows()[selection]
	var source:=panel
	_menu("")
	match action:
		"HOME": _home()
		"BACK":
			if source=="log": _menu(previous)
		"LL_RETRY","LL_GUARD": _battle(action=="LL_GUARD")
		"RV_LOG":
			previous=source
			_menu("log")
		"RV_PIER":
			set_process_input(false)
			revisit.emit()
		"RV_SIDE": _side(true)
		"RV_LEAVE": _side(false)
		"FD_GO": _foundry()
		"RV_SHIP": _checkpoint(R.HULL)
		"RV_DUEL": _say("challenge")
		"CT_BATTLE": _engage()
		_:
			if source!="rope": return
			if river.test_rope(action):
				_save()
				_movie("snag" if s.knots==T.SPACE else "pass")
			else: _movie("snag")


func _side(value: bool) -> void:
	s.side=value
	movie=""
	talk=""
	_save()
	_resume()


func _engage() -> void:
	s.step=River.FIGHTS[[R.BANK,R.HULL,R.ALLEY,R.GATE].find(step)]
	_save()
	_battle()


func _foundry() -> void:
	if journal.foundry.start(s): _save()
	if journal.foundry.state.is_empty(): return
	_menu("")
	lens.enabled=false
	world.hide()
	hud.hide()
	activity=preload("res://levels/foundry.tscn").instantiate()
	activity.journal=journal
	activity.pad=pad
	activity.persist=persist
	activity.revisit.connect(_from_lift,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	add_child(activity)
	activity.set_process_input(false)
	activity.call_deferred("set_process_input",true)


func _from_lift() -> void:
	pad=activity.pad
	activity.queue_free()
	activity=null
	lens.enabled=true
	lens.make_current()
	world.show()
	hud.show()
	_menu("end")


func _battle(guarded:=false) -> void:
	_start_duel(Duel,river.encounter(journal.sea.state.items),guarded)


func _settled(won: bool) -> void:
	if not won: return
	var f=activity.fighter
	river.won(f.health,f.stored.kind if f.stored else -1)
	_save()


func _finished() -> void:
	_restore_world()
	_place(true)
	if step in River.FIGHTS: _menu("retry")
	elif step==R.OPEN: _movie("part")


func _follow(snap:=false) -> void:
	var aim:=clampi(roundi(hero.position.x)-182,0,WIDTH[zone]-320)
	if zone==6: aim=66 if step==R.OPEN else 97
	scroll=aim if snap else roundi(move_toward(scroll,aim,5))
	lens.position.x=scroll+160


func _cart_save() -> void:
	if s.stop==cart.stop: return
	s.stop=cart.stop
	sound.play("bell")
	if s.stop==Stop.PARKED:
		_checkpoint(R.FORK)
		_say("fork")
	else:
		_save()
		if s.stop==Stop.HELD: _say("handoff")


func _drive(dt: float,axis: float) -> void:
	var old:=cart.x
	hero.position.x=cart.tick(dt,hero.position,axis,hero.is_on_floor())
	if int(old/35)!=int(cart.x/35) and old>cart.x: sound.play("bell",1.13)
	_cart_save()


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
	var left:=14
	match step:
		R.BANK,R.HULL,R.ALLEY: left=target()-19
		R.CART:
			if s.stop in [Stop.FIRST,Stop.HELPING,Stop.SECOND]: left=roundi(cart.x)+19
			_drive(dt,axis)
	hero.position.x=clampf(hero.position.x,left,WIDTH[zone]-14)
	if step==R.BANK and hero.position.y>135.0 and hero.is_on_floor():
		for x in CHANNELS:
			if absf(hero.position.x-x)<13:
				hero.reset_at(Vector2(x+36,139))
				_stop()
				_tip("RV_SHALLOW")
				sound.play("tide")
	_follow()
