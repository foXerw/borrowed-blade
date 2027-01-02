extends Node2D
## Lastlight. The journal records permanent milestones. Movement, props and
## the camera are reconstructed at the nearest safe position on each load.
const Journal = preload("res://run/story.gd")
const S = Journal.Step
const Words = preload("res://ui/words.gd")
const Text = preload("res://ui/lastlight_text.gd")
const Bindings = preload("res://run/bindings.gd")
const Duel = preload("res://levels/sparring.tscn")
const Lesson = preload("res://run/encounter.gd")
const CUTS = preload("res://combat/sparring.tres")
const GOALS := ["PICK","OUT","TRY","CROSS","MOVE","TOUCH","LIGHT","TAKE","BLADE",
	"FIGHT","FIGHT","TAG","LATCH","WRITE","GO","END"]
const TARGET := [187,268,337,629,718,683,862,998,1085,1170,1170,1207,1276,1350,1470,1470]
const SPAWN := [131,184,30,369,685,703,699,859,1008,1073,1158,1175,1210,1290,1374,1466]
const PANELS := {
	"load":["RESUME","LL_NEW","HOME"], "reset":["BACK","CONFIRM"],
	"pause":["RESUME","LL_NEW","HOME"], "retry":["LL_RETRY","LL_GUARD","HOME"],
	"style":["O0","O1","O2"], "end":["BT_KEEP","LL_NEW","HOME"],
	"broken":["HOME","LL_REPAIR"], "unreadable":["HOME"]
}
var journal: Journal
var prefix := Journal.PREFIX
var from_shelf := false
var persist := true
var nav := preload("res://ui/navigation.gd").new()
var panel := ""
var previous := ""
var selection := 0
var pad := false
var talk := ""
var page := 0
var movie := ""
var age := 0
var clock := 0
var scroll := 0
var mark_ticks := 0
var panel_clock := 0
var save_flash := 0
var warmup := 0
var cuts := 0
var echo := 0
var jumped := false
var mouse_walk := false
var mouse_jump := false
var mouse_x := 0.0
var locked := false
var shake := 1
var arena
var tower
var scene_step: int:
	get: return journal.step
@onready var world := $World
@onready var hero := $World/Player
@onready var ground := $World/Ground
@onready var lens := $World/Lens
@onready var hud := $Interface/HUD
@onready var sound := $Sound


func _ready() -> void:
	Words.install(persist)
	if not Bindings.installed:
		Bindings.install("user://bindings" if persist else "")
	shake = Words.preferences().shake if persist else 1
	pad = not Input.get_connected_joypads().is_empty()
	sound.volume = Words.preferences().sound if persist else 1
	journal = Journal.new(prefix)
	$World/Sentry.reset(CUTS,Vector2(1210,139),true)
	hero.set_physics_process(false)
	hero.set_process_unhandled_input(false)
	hero.jumped.connect(sound.play.bind("dash",1.35))
	Input.joy_connection_changed.connect(_connection)
	_build()
	_place()
	if journal.problem != OK:
		_menu("broken" if journal.problem == ERR_FILE_CORRUPT else "unreadable")
	elif scene_step == S.DONE:
		_menu("end")
		if from_shelf: _choose()
	elif journal.generation:
		if from_shelf: _continue()
		else: _menu("load")
	else:
		_begin()


func _build() -> void:
	# The street and shop occupy separate physics layers. Combat uses layer 1.
	ground.collision_layer = 8
	hero.collision_mask = 8
	for r in [Rect2(0,139,442,42),Rect2(442,155,80,30),Rect2(466,139,32,6),
			Rect2(522,139,998,42),Rect2(100,123,24,16),Rect2(787,119,31,5),
			Rect2(834,99,43,5),Rect2(900,80,45,5),Rect2(964,103,32,5)]:
		_block(ground,r,r.position.x >= 787 or r.position.x == 466)
	$World/Shop.collision_layer = 16
	_block($World/Shop,Rect2(0,139,320,46),false)
	_block($World/Shop,Rect2(224,131,21,8),true)


func _block(parent: StaticBody2D, rect: Rect2, thin: bool) -> void:
	var block := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	block.shape = shape
	block.position = rect.get_center()
	block.one_way_collision = thin
	parent.add_child(block)


func _place() -> void:
	_clear()
	hero.collision_mask = 16 if scene_step < S.STREET else 8
	hero.reset_at(Vector2(SPAWN[scene_step],139))
	hero.get_node("Hero").combat_pose(0,0,null,0,journal.has_sword())
	if journal.slot >= 0:
		hero.get_node("Hero").imprint = CUTS.rush if journal.slot == 0 else CUTS.quake
	_camera(true)


func _begin() -> void:
	journal.begin()
	clock = 0
	age = 0
	cuts = 0
	echo = 0
	save_flash = 0
	talk = ""
	movie = ""
	_menu("")
	_place()
	_say("supper")


func _continue() -> void:
	_menu("")
	match scene_step:
		S.HOME: _say("supper")
		S.TABLE: _say("fallen")
		S.HAND: _say("count")
		S.TRACE: _say("shadow")
		S.SWORD: _say("note")
		S.BATTLE: _fight()
		S.TAG: _say("cast" if journal.method == 2 else "plain")
		S.LETTER: _say("latch")
		S.LEAVE: _say("letter")


func _clear() -> void:
	jumped = false
	mouse_walk = false
	mouse_jump = false
	warmup = 0
	hero.buffered = 0
	hero.velocity = Vector2.ZERO
	hero.get_node("Hero").pose("IDLE",hero.facing,0,0)


func _menu(name_: String) -> void:
	panel = name_
	hud.preview.visible = panel == "style"
	panel_clock = 0
	selection = 0
	_clear()


func options() -> Array:
	if from_shelf and panel in ["pause","end"]:
		return [PANELS[panel][0],"BK_TITLE","HOME"]
	return PANELS[panel]


func _choose() -> void:
	var item: String = options()[selection]
	match item:
		"BK_TITLE":
			locked = true
			get_tree().change_scene_to_file("res://levels/lamp_shelf.tscn")
		"BT_KEEP":
			locked = true
			world.hide()
			hud.hide()
			lens.enabled = false
			sound.stop()
			set_process_input(false)
			set_physics_process(false)
			tower = load("res://levels/belltower.tscn").instantiate()
			tower.journal = journal
			tower.persist = persist
			tower.pad = pad
			add_child.call_deferred(tower)
		"RESUME":
			if panel == "load": _continue()
			else: _menu("")
		"LL_NEW","LL_REPAIR":
			previous = panel
			_menu("reset")
		"BACK": _menu(previous)
		"CONFIRM":
			if previous == "broken":
				if journal.store.archive_damaged() != OK:
					_menu("unreadable")
					return
				journal = Journal.new(prefix)
			_begin()
		"LL_RETRY","LL_GUARD":
			_menu("")
			_fight(item=="LL_GUARD")
		"O0","O1","O2":
			journal.leave(selection)
			sound.play("bell")
			_menu("")
			_movie("depart")
		"HOME": _home()


func _home() -> void:
	locked = true
	get_tree().change_scene_to_file("res://levels/front.tscn")


func _say(key: String) -> void:
	_clear()
	talk = key
	page = 0
	age = 0


func _next(skip: bool) -> void:
	if talk.is_empty():
		return
	page += 2
	if not skip and page < Text.PAGES[talk].size():
		sound.play("cue",1.16)
		return
	var ended := talk
	talk = ""
	page = 0
	match ended:
		"late": _movie("fall")
		"sword":
			_step()
			hero.get_node("Hero").combat_pose(0,0,null,0)
		_: sound.play("cue",0.94)


func _movie(key: String) -> void:
	_clear()
	movie = key
	age = 0


func _step() -> void:
	journal.advance()
	save_flash = 65
	sound.play("cue")


func focus() -> String:
	var x: float = hero.position.x
	if not hero.is_on_floor() and hero.position.y < 126:
		return ""
	if scene_step < S.STREET and absf(x-226)<15:
		return "DOOR"
	if scene_step == S.STREET and absf(x-192)<29:
		return "TARGET"
	if scene_step == S.STREET and absf(x-261)<20:
		return "CHILD"
	if scene_step == S.BRIDGE or scene_step >= S.DONE:
		return ""
	if absf(x-TARGET[scene_step]) <= 22:
		return GOALS[scene_step]
	return ""


func _interact(action: String) -> void:
	match action:
		"DOOR": _say("mark")
		"TARGET": _swing()
		"CHILD":
			echo = 85
			sound.play("swipe")
		"PICK": _movie("nut")
		"OUT":
			_step()
			_place()
		"TRY":
			_step()
			_say("bridge")
		"MOVE": _movie("table")
		"TOUCH": _movie("hand")
		"LIGHT":
			_step()
			sound.play("capture")
		"TAKE":
			_step()
			_say("note")
		"BLADE": _movie("throw")
		"FIGHT":
			_step()
			_fight()
		"TAG":
			_step()
			sound.play("capture")
		"LATCH": _movie("open")
		"WRITE":
			_step()
			_say("letter")
		"GO": _menu("style")


func _swing() -> void:
	if warmup > 9:
		return
	cuts = (cuts + 1) % 3 if warmup else 0
	warmup = 24
	sound.play("swipe",1.05+cuts*0.1)
	if scene_step == S.STREET and absf(hero.position.x-192)<34:
		hero.facing = 1 if hero.position.x < 192 else -1
		mark_ticks = 16
		echo = 85
		sound.play("strike")


func _movie_tick() -> void:
	match movie:
		"depart":
			hero.get_node("Hero").pose("RUN",1,72,1.0/60)
			hero.position.x += 1.3
			if age >= 78:
				movie = ""
				_menu("end")
		"nut":
			if age >= 38:
				movie = ""
				_step()
				_say("lamp")
		"fall":
			if age == 1: sound.play("break")
			if age >= 20 and age <= 47:
				hero.position.x = lerpf(629,685,smoothstep(20,47,age))
				hero.position.y = 139-roundi(19*sin(PI*(age-20)/27.0))
				hero.get_node("Hero").pose("FALL",1,0,1.0/60)
			if age == 44:
				sound.play("bell",0.65)
				sound.play("heavy")
			if age >= 88:
				movie = ""
				_step()
				_place()
				_say("fallen")
		"table","hand","throw","open":
			if age == 12: sound.play("swipe" if movie in ["throw","hand"] else "heavy")
			if age < 46: return
			var finished := movie
			movie = ""
			if finished == "throw":
				_say("sword")
				return
			_step()
			_say({"table":"count","hand":"shadow","open":"latch"}[finished])


func _fight(guarded:=false) -> void:
	_clear()
	world.hide()
	hud.hide()
	lens.enabled = false
	sound.stop()
	arena = Duel.instantiate()
	arena.get_node("Court").stage = preload("res://art/story_court.gd").new("village",world)
	arena.encounter = Lesson.new({"lesson":true,"region":0,"style":0,"tier":0,
		"stage":0,"opening":0,"slot":-1,"hp":40,"damage":12,"life":100,"items":[],
		"sigil":-1,"elite":false},guarded)
	arena.get_node("Interface/HUD").persist = persist
	arena.settled.connect(_settled,CONNECT_ONE_SHOT)
	arena.finished.connect(_return_from_fight,CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	add_child(arena)
	arena.hud.pad = pad
	arena.set_process_input(false)
	arena.call_deferred("set_process_input",true)


func _settled(won: bool) -> void:
	if won:
		var held = arena.fighter.stored
		journal.victory(-1 if held == null else held.kind, arena.counters > 0)


func _return_from_fight() -> void:
	pad = arena.hud.pad
	shake = arena.shake
	sound.volume = arena.sound.volume
	remove_child(arena)
	arena.queue_free()
	arena = null
	world.show()
	hud.show()
	lens.enabled = true
	_place()
	if scene_step == S.BATTLE:
		_menu("retry")
	else:
		save_flash = 65
		_say("cast" if journal.method == 2 else "plain")


func _camera(snap := false) -> void:
	var target := 0 if scene_step < S.STREET else clampi(roundi(hero.position.x)-135,0,1200)
	scroll = target if snap else roundi(move_toward(scroll,target,4))
	lens.position.x = 160 + scroll
	if movie == "fall" and age in range(44,54) and shake:
		lens.position.y = 90 + (2 if age%2 else -2)
	else:
		lens.position.y = 90


func _physics_process(dt: float) -> void:
	if arena or locked:
		return
	$World/Sentry.visible = scene_step in [S.SWORD,S.ARMED]
	if $World/Sentry.visible:
		$World/Sentry.position.y = 139 - roundi(2*sin(clock*0.08))
	hud.queue_redraw()
	world.queue_redraw()
	if panel:
		panel_clock += 1
		if panel == "style": hud.show_style(selection,panel_clock)
		return
	clock += 1
	age += 1
	mark_ticks = maxi(0,mark_ticks-1)
	echo = maxi(0,echo-1)
	save_flash = maxi(0,save_flash-1)
	if scene_step in [S.TABLE,S.HAND,S.TRACE] and clock % 54 in [12,19]:
		sound.play("strike",0.69)
	if movie:
		_movie_tick()
	elif not talk or talk=="supper":
		_walk(dt)
	_camera()


func _walk(dt: float) -> void:
	var axis := Input.get_axis(&"move_left",&"move_right")
	if mouse_walk:
		var dx: float = mouse_x - (hero.position.x-scroll)
		axis = signf(dx) if absf(dx)>5 else 0.0
	hero.step(dt,axis,jumped,Input.is_action_pressed("jump") or mouse_jump)
	jumped = false
	var left := 16 if scene_step < S.TABLE else 655
	var limit := 303 if scene_step < S.STREET else 1510
	match scene_step:
		S.STREET: limit = 351
		S.TABLE,S.HAND: limit = 746
		S.TRACE: limit = 895
		S.SLIP: limit = 1025
		S.SWORD: limit = 1110
		S.ARMED: limit = 1182
		S.TAG,S.LATCH: limit = 1271
	hero.position.x = clampf(hero.position.x,left,limit)
	if scene_step == S.BRIDGE and hero.position.x >= 629 and hero.is_on_floor():
		hero.reset_at(Vector2(629,139))
		hero.get_node("Hero").pose("IDLE",-1,0,dt)
		_say("late")
	if warmup > 0:
		warmup -= 1
		var sprite = hero.get_node("Hero")
		sprite.pose("CUT",hero.facing,0,dt)
		sprite.combat_pose(cuts,24-warmup,CUTS.cuts[cuts],0,journal.has_sword())


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_pause()


func _connection(_device: int, connected: bool) -> void:
	if not connected and Input.get_connected_joypads().is_empty():
		pad = false
		_pause()


func _pause() -> void:
	if not arena and not panel and not locked:
		sound.stop()
		_menu("pause")


func _input(event: InputEvent) -> void:
	if locked or arena:
		return
	if event is InputEventMouseMotion:
		mouse_x = event.position.x
		if panel:
			var hit: int = hud.pick(event.position)
			if hit >= 0 and hit != selection:
				selection = hit
				panel_clock = 0
		return
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventMouseButton and not event.pressed:
		if click: mouse_walk = false
		if event.button_index == MOUSE_BUTTON_RIGHT: mouse_jump = false
		return
	if not nav.accepts(event) or event.is_echo():
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		pad = true
	elif event is InputEventMouseButton or event is InputEventKey:
		pad = false
	if event.is_action_pressed("language"):
		Words.toggle_locale(persist)
		return
	var back := event.is_action_pressed("ui_cancel") or event.is_action_pressed("options")
	var accept := event.is_action_pressed("ui_accept")
	if panel:
		if click:
			var hit: int = hud.pick(event.position)
			if hit >= 0:
				selection = hit
				_choose()
		elif back:
			match panel:
				"reset": _menu(previous)
				"style","pause": _menu("")
				_: _home()
		elif accept:
			_choose()
		elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
			selection = posmod(selection + (1 if event.is_action_pressed("ui_down") else -1),options().size())
			panel_clock = 0
			sound.play("cue")
		return
	if click and hud.MENU.has_point(event.position):
		_pause()
		return
	if event is InputEventJoypadButton and event.is_action_pressed("options"):
		_pause()
		return
	if talk:
		if hud.review_line(event,click): return
		if back or (click and event.position.x > 235 and event.position.y > 155):
			_next(true)
		elif accept or click:
			_next(false)
		elif talk == "supper" and event.is_action_pressed("slash"):
			_swing()
		return
	if back:
		_pause()
		return
	if movie:
		return
	var action := focus()
	if click:
		mouse_x = event.position.x
		if action and (event.position.y > 154 or absf(mouse_x+scroll-hero.position.x)<42):
			_interact(action)
		elif event.position.y > 154:
			_swing()
		else:
			mouse_walk = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		jumped = true
		mouse_jump = true
	elif accept and action:
		_interact(action)
	elif event.is_action_pressed("jump"):
		jumped = true
	elif event.is_action_pressed("slash"):
		_swing()
