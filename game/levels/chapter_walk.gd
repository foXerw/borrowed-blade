@abstract
extends Node2D
## Shared exploration controls and duel lifetime. Only the mounted scene
## consumes input. Each chapter owns its own terrain and story transitions.
signal revisit
const Journal=preload("res://run/story.gd")
const Words=preload("res://ui/words.gd")
const Room=preload("res://run/encounter.gd")
const CUTS=preload("res://combat/sparring.tres")
var journal: Journal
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


@abstract func _resume() -> void
@abstract func _next(skip: bool) -> void
@abstract func _settled(won: bool) -> void
@abstract func _finished() -> void
@abstract func _cancel() -> void
@abstract func _choose() -> void
@abstract func _interact() -> void
@abstract func near() -> bool
@abstract func rows() -> Array


func _enter_chapter(state: Dictionary) -> void:
	Words.install(persist)
	s=state
	hero.floor_snap_length=5.0
	back.hide()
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


func _floor(r: Rect2i,passable: bool) -> void:
	var shape:=CollisionShape2D.new()
	shape.shape=RectangleShape2D.new()
	shape.shape.size=r.size
	shape.position=Vector2(r.position)+Vector2(r.size)*0.5
	shape.one_way_collision=passable
	ground.add_child(shape)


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


func _home() -> void:
	set_process_input(false)
	get_tree().change_scene_to_file("res://levels/front.tscn")


func _start_duel(scene: PackedScene,spec: Dictionary,guarded:=false) -> void:
	_menu("")
	lens.enabled=false
	world.hide()
	hud.hide()
	var arena=scene.instantiate()
	if spec.has("scenery"):
		arena.get_node("Court").stage=preload("res://art/story_court.gd").new(spec.scenery)
	activity=arena
	arena.encounter=Room.new(spec,guarded)
	arena.get_node("Interface/HUD").persist=persist
	arena.settled.connect(_settled,CONNECT_ONE_SHOT)
	arena.finished.connect(_finished,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	add_child(arena)
	arena.set_process_input(false)
	arena.call_deferred("set_process_input",true)
	arena.hud.pad=pad
	if not persist: arena.sound.volume=0


func _restore_world() -> void:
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


func _back_away() -> bool:
	return false


func _adjust_row(_direction: int) -> bool:
	return false


func _pause() -> void:
	if activity or panel: return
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
		elif event.is_action_pressed("ui_left") and _adjust_row(-1): return
		elif event.is_action_pressed("ui_right") and _adjust_row(1): return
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
		if _back_away(): return
		_pause()
		return
	if movie: return
	if click:
		mouse_x=event.position.x
		if near() and (event.position.y>=155 or absf(mouse_x+scroll-hero.position.x)<46): _interact()
		else: mouse_go=true
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		jump=true
		mouse_jump=true
	elif accept and near(): _interact()
	elif event.is_action_pressed("jump"): jump=true
