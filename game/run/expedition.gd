extends Node2D
## Screen coordinator. Re-entering a battle always starts at its saved doorway.
const Journey = preload("res://run/journey.gd")
const Bells = preload("res://run/bells.gd")
const Duel = preload("res://levels/sparring.tscn")
const Encounter = preload("res://run/encounter.gd")
const Words = preload("res://ui/words.gd")
const Voyage = preload("res://run/voyage.gd")
static var records := false
static var at_sea := false
var trip: Journey
var chamber: Node2D
var choices := []
var page := ""
var cursor := 0
var tier := 0
var code := 0
var fresh := 0
var daily := 0
var book := 0
var oath := 0
var bell := 0
var inspecting := false
var lock := 0
var pad := false
var nav := preload("res://ui/navigation.gd").new()
@onready var ui := $Routes


func _ready() -> void:
	Words.install()
	var bindings = preload("res://run/bindings.gd")
	if not bindings.installed:
		bindings.install("" if trip else "user://bindings")
	$Sound.volume = Words.preferences().sound
	pad = not Input.get_connected_joypads().is_empty()
	if not trip:
		trip = Journey.new("user://tide" if at_sea else "user://chime",at_sea)
	at_sea = false
	tier = trip.run.tier if not trip.run.is_empty() else 0
	fresh = randi_range(1,999999)
	daily = 1 + (Time.get_date_string_from_system(true).hash() % 999999)
	if records:
		_show("RECORDS")
	elif trip.problem == ERR_FILE_CORRUPT:
		_show("BROKEN")
	else:
		_show("LOBBY")
	records = false


func _physics_process(_dt: float) -> void:
	lock = maxi(0,lock-1)


func _show(where: String) -> void:
	nav = preload("res://ui/navigation.gd").new()
	page = where
	choices = []
	cursor = 0
	# A cold renderer can draw one frame across several input ticks.
	# The lobby accepts its first command immediately.
	lock = 0 if where == "LOBBY" else 2
	$World.visible = true
	$World.set_process(true)
	ui.visible = true
	var r := trip.run
	if trip.tide:
		$World.set_tide_region(trip.region() if not r.is_empty() else 0)
	match where:
		"CHART":
			choices = Voyage.open_isles(r)
		"DOCK":
			choices = Voyage.dock_choices(r)
			if r.hp >= Bells.life_cap(r.bell) and choices.size() > 1:
				choices.erase("DOCK_HP")
		"ARM":
			choices = ["O0","O1","O2","BELLS"]
			cursor = oath
		"RING":
			choices = ["PREV","BACK" if inspecting else "CONFIRM","NEXT"]
			cursor = 1
		"BROKEN": choices = ["BACK","ERASE"]
		"LOBBY":
			if not r.is_empty():
				choices.append("RESUME")
			choices.append_array(["RUN_NEW","RUN_DAILY"])
			if trip.profile.last > 0:
				choices.append("RUN_LAST")
			choices.append("LEVEL")
			if trip.tide:
				choices.append("TIDE_LOG")
		"OVERWRITE":
			choices = ["BACK","REPLACE"]
			if not trip.tide:
				$World.set_theme_index(3)
		"ROUTE":
			if not trip.tide:
				$World.set_theme_index(trip.region())
			choices = ["ENEMY_5" if trip.tide else "ENEMY_2"] if r.stage == Journey.LAST else ["CALM","RISK"]
			if r.bell == 4 and r.stage < Journey.LAST:
				choices = ["RISK"]
		"REWARD":
			$Sound.play("capture",1.16)
			choices.assign(trip.offers())
			if r.hp < Bells.life_cap(r.bell) or r.bell == 7:
				choices.append(-1)
			if trip.tide and r.rolls > 0 and not r.redrawn and r.bell != 7:
				choices.append(-4)
		"CROSS": choices = ["PATH_GO","SKIP"]
		"FALLEN": choices = ["AGAIN","END_RUN"]
		"RESULT":
			$Sound.play("capture" if trip.result.victory else "break")
			choices = ["RUN_NEW", "RUN_LAST", "HOME"]
		"RECORDS": choices = ["BOOK","BELLS","HOME"]
		"BOOK": choices = ["PREV","NEXT","BACK"]
	ui.queue_redraw()


func _start() -> void:
	trip.begin(code,tier,oath,bell)
	_advance()


func _advance() -> void:
	if chamber:
		chamber.queue_free()
		chamber = null
	if trip.run.is_empty():
		_show("RESULT")
		return
	var room: String = trip.run.room
	if not trip.tide:
		$World.set_theme_index(trip.region())
	if room not in ["FIGHT","TRAIL"]:
		_show(room)
		return
	page = room
	ui.visible = false
	$World.visible = false
	$World.set_process(false)
	if room == "FIGHT":
		chamber = Duel.instantiate()
		chamber.encounter = Encounter.new(trip.opponent(trip.run.elite))
		chamber.settled.connect(_settle)
		chamber.finished.connect(_advance, CONNECT_DEFERRED)
		chamber.get_node("Interface/HUD").pad = pad
	else:
		var scene := load("res://levels/pilgrimage.tscn") as PackedScene
		chamber = scene.instantiate()
		chamber.layout_seed = trip.roll(39)
		chamber.region = trip.region() - 1
		chamber.target_mask = trip.pattern()
		chamber.gift = trip.gift()
		chamber.completed.connect(_arrive, CONNECT_DEFERRED)
		chamber.abandoned.connect(_home, CONNECT_DEFERRED)
	add_child(chamber)


func _settle(victory: bool) -> void:
	$Sound.volume = chamber.sound.volume
	pad = chamber.hud.pad
	if victory:
		var stored = chamber.fighter.stored
		trip.win(chamber.fighter.health, stored.kind if stored else -1, chamber.perfects,
			chamber.counters, chamber.finishers, chamber.injuries == 0, chamber.surges)
	else:
		trip.lose()


func _arrive(stars: int) -> void:
	trip.arrive(stars, chamber != null and chamber.matched)
	_advance()


func _home() -> void:
	get_tree().change_scene_to_file("res://levels/front.tscn")


func _back() -> void:
	if page == "RECORDS" and trip.tide:
		_show("LOBBY")
	elif page == "RING":
		_show("RECORDS" if inspecting else "ARM")
	elif page == "BOOK":
		_show("RECORDS")
	elif page == "OVERWRITE":
		_show("ARM")
	elif page == "ARM":
		_show("LOBBY")
	else:
		_home()


func choice_code(action: String) -> int:
	match action:
		"RUN_LAST": return trip.profile.last
		"RUN_DAILY": return daily
		"RESUME": return trip.run.seed
	return fresh


func _activate() -> void:
	var action = choices[cursor]
	$Sound.play("cue",1.3)
	if page == "CHART":
		trip.sail(action)
		_advance()
		return
	if page == "DOCK":
		trip.provision(action)
		_advance()
		return
	if page == "REWARD":
		if action == -4:
			trip.redraw()
			_show("REWARD")
			return
		trip.choose(action)
		_advance()
		return
	match action:
		"TIDE_LOG": _show("RECORDS")
		"HOME": _home()
		"ERASE":
			trip.problem = trip.store.archive_damaged()
			if trip.problem == OK:
				_show("LOBBY")
			else:
				ui.queue_redraw()
		"BACK": _back()
		"RESUME": _advance()
		"RUN_NEW","RUN_DAILY","RUN_LAST":
			if page == "RESULT" and action == "RUN_NEW":
				fresh = randi_range(1,999999)
				_show("LOBBY")
				return
			code = choice_code(action)
			bell = 0
			oath = 0
			if action == "RUN_LAST":
				tier = trip.profile.last_tier
				bell = trip.profile.last_bell
				oath = trip.profile.last_oath
			_show("ARM")
		"O0","O1","O2":
			oath = cursor
			if trip.run.is_empty():
				_start()
			else:
				_show("OVERWRITE")
		"REPLACE":
			trip.finish(false)
			_start()
		"LEVEL": _level(1)
		"CALM","RISK","ENEMY_2","ENEMY_5":
			trip.enter(action == "RISK")
			_advance()
		"PATH_GO":
			trip.explore()
			_advance()
		"SKIP": _arrive(0)
		"AGAIN":
			trip.retry()
			_advance()
		"END_RUN":
			trip.finish(false)
			_advance()
		"BOOK":
			book = 0
			_show("BOOK")
		"BELLS":
			inspecting = page == "RECORDS"
			book = bell
			_show("RING")
		"CONFIRM":
			if book != 11 or trip.profile.unlocked == 4:
				bell = book
				if bell == 11:
					tier = 4
				_show("ARM")
		"NEXT","PREV":
			book = posmod(book + (1 if action == "NEXT" else -1), 12)
			if page == "RING":
				cursor = 1
			ui.queue_redraw()


func _level(direction: int) -> void:
	tier = posmod(tier + direction,trip.profile.unlocked + 1)
	ui.queue_redraw()


func _select(index: int) -> void:
	if cursor != index:
		cursor = index
		if page == "CHART":
			$World.set_tide_region(choices[cursor])
		$Sound.play("cue",0.9)
		ui.queue_redraw()


func _input(event: InputEvent) -> void:
	if chamber or lock or not nav.accepts(event):
		return
	var old := pad
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	if old != pad:
		ui.queue_redraw()
	if event is InputEventMouse:
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if click and event.position.y >= 160 and event.position.x >= 244:
			_back()
			return
		for i in choices.size():
			if ui.rect(i).has_point(event.position):
				_select(i)
				if click:
					_activate()
				return
	elif event.is_action_pressed(&"language"):
		Words.toggle_locale()
		ui.queue_redraw()
	elif event.is_action_pressed(&"options") or event.is_action_pressed(&"ui_cancel"):
		_back()
	elif event.is_action_pressed(&"ui_accept") or (event is InputEventKey and event.is_action_pressed(&"slash")):
		_activate()
	else:
		var vertical := int(event.is_action_pressed(&"ui_down")) - int(event.is_action_pressed(&"ui_up"))
		var horizontal := int(event.is_action_pressed(&"ui_right")) - int(event.is_action_pressed(&"ui_left"))
		if horizontal and page == "LOBBY" and choices[cursor] not in ["RESUME","RUN_LAST","TIDE_LOG"]:
			_level(horizontal)
		elif horizontal and page in ["BOOK","RING"]:
			book = posmod(book + horizontal,12)
			if page == "RING":
				cursor = 1
			ui.queue_redraw()
		elif vertical or horizontal:
			_select(posmod(cursor + vertical + horizontal,choices.size()))
