extends Node2D
## Insert as a child and listen for the two mutually exclusive exit signals.
const Layout = preload("res://art/path_layout.gd")
const Words = preload("res://ui/words.gd")
const VOID_Y := 188
const CHIME_TICKS := 22

signal completed(stars: int)
signal abandoned

var layout_seed := 0
var region := 0
# Optional contract. Bit zero is the first fork. Zero preserves free exploration.
var target_mask := 0
var gift := 0
var matched := false
var layout: Layout
var collected: Array[bool] = [false, false, false]
var falls := 0
var beacon := 0
var finished := false
var _chime := 0
var _respawn := 0
var _return_notice := 0
var _jump_edge := false
var _mouse_action := &""
var _mouse_jump := false
var _pointer_x := 0.0

@onready var hero := $Player
@onready var camera := $Camera
@onready var landscape := $Landscape
@onready var hud := $Interface/HUD
@onready var sound := $Sound


func _ready() -> void:
	Words.install()
	sound.volume = Words.preferences().sound
	region = clampi(region, 0, 2)
	if target_mask < 1 or target_mask > 6:
		target_mask = 0
	layout = Layout.new(layout_seed, region)
	for floor_rect in layout.floors:
		_block(floor_rect)
	for platform in layout.platforms:
		_block(platform, true)
	_block(Rect2i(-10, -40, 20, 260))
	_block(Rect2i(Layout.WIDTH - 10, -40, 20, 260))
	# Drive the same M1 movement step, including jump buffer and coyote time.
	# Local mouse state cannot leave an input action pressed in the next room.
	hero.set_physics_process(false)
	hero.set_process_unhandled_input(false)
	hero.jumped.connect(_jumped)
	hero.landed.connect(_landed)
	hero.reset_at(Layout.START)
	camera.snap_home()
	camera.make_current()
	landscape.build(layout, region, collected)
	hud.setup(layout, region, collected, target_mask, gift)
	Input.joy_connection_changed.connect(_connection)


func _block(rect: Rect2i, one_way := false) -> void:
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	collider.one_way_collision = one_way
	collider.position = Vector2(rect.position) + Vector2(rect.size) * 0.5
	$Terrain.add_child(collider)


func _jumped() -> void:
	landscape.dust(hero.position, 4)


func _landed(speed: float) -> void:
	landscape.dust(hero.position, 8 if speed > 180 else 4)


func _connection(_device: int, connected: bool) -> void:
	if not connected and Input.get_connected_joypads().is_empty():
		hud.pad = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_action = &""
		_mouse_jump = false
		_jump_edge = false


func _input(event: InputEvent) -> void:
	if finished:
		return
	if event.is_action_pressed(&"options"):
		_leave()
		return
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.32):
		hud.pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		hud.pad = false
	if event.is_action_pressed(&"jump"):
		_jump_edge = true
	if event is InputEventMouseMotion:
		_pointer_x = event.position.x
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_mouse_action = hud.hit(event.position) if event.pressed else &""
			_pointer_x = event.position.x
			if _mouse_action == &"home":
				_leave()
				return
			if _mouse_action == &"jump":
				_jump_edge = true
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_jump = event.pressed
			_jump_edge = _jump_edge or _mouse_jump
		get_viewport().set_input_as_handled()


func _leave() -> void:
	finished = true
	get_viewport().set_input_as_handled()
	sound.stop()
	abandoned.emit()


func _axis() -> float:
	match _mouse_action:
		&"left": return -1.0
		&"right": return 1.0
		&"follow":
			var dx: float = _pointer_x + landscape.scroll - hero.position.x
			return clampf(dx * 0.1, -1.0, 1.0) if absf(dx) > 3.0 else 0.0
	return Input.get_axis(&"move_left", &"move_right")


func _physics_process(delta: float) -> void:
	if finished:
		if _chime > 0:
			_chime -= 1
			if matched and _chime == CHIME_TICKS - 7:
				sound.play("cue", 1.23)
				landscape.burst(Vector2(Layout.BELL) - Vector2(0, 49))
			if _chime == 0:
				completed.emit(collected.count(true))
		return
	if _respawn > 0:
		_respawn -= 1
	else:
		var held := Input.is_action_pressed(&"jump") or _mouse_jump or _mouse_action == &"jump"
		hero.step(delta, _axis(), _jump_edge or Input.is_action_just_pressed(&"jump"), held)
		_jump_edge = false
		if hero.position.y > VOID_Y:
			_return_to_light()
		else:
			_visit()
	camera.follow(hero.position.x, hero.velocity.x, Layout.WIDTH, delta)
	landscape.scroll = int(camera.position.x) - 160
	hud.sync(hero.position, _return_notice > 0, finished, matched)
	_return_notice = maxi(0, _return_notice - 1)


func _return_to_light() -> void:
	falls += 1
	_respawn = 11
	_return_notice = 48
	hero.reset_at(layout.beacons[beacon])
	landscape.burst(hero.position - Vector2(0, 10))
	sound.play("dash", 0.76)


func _visit() -> void:
	var pos: Vector2 = hero.position
	if pos.y <= Layout.FLOOR + 1:
		for i in layout.beacons.size():
			if absf(layout.beacons[i].x - pos.x) <= 12:
				beacon = i
				landscape.lit = beacon
	if hero.is_on_floor() and absf(pos.y - Layout.FLOOR) < 1:
		if absf(pos.x - Layout.BELL.x) <= 16:
			finished = true
			var actual := 0
			for i in collected.size():
				if collected[i]:
					actual |= 1 << i
			matched = target_mask != 0 and actual == target_mask
			_chime = CHIME_TICKS
			landscape.ring()
			sound.play("capture", 1.48)
	for i in collected.size():
		if collected[i]:
			continue
		var to_star := pos - Vector2(layout.stars[i])
		if absf(to_star.x) <= 12 and to_star.y >= -5 and to_star.y <= 27:
			collected[i] = true
			landscape.burst(layout.stars[i])
			hud.pickup(i)
			sound.play("capture", 0.9 + 0.16 * collected.count(true))
