extends Node2D

const Words = preload("res://ui/words.gd")
const PixelType = preload("res://ui/pixel_type.gd")
const CREAM := Color("fff6d3")
const GOLD := Color("ffbd62")
const TEXT := Color("c3deda")
const PANEL := Color("081225df")
const CONTROLS := ["MOVE", "JUMP", "RETRY", "LANG", "DEBUG"]
const POINTER_ACTIONS := {
	"JUMP": &"jump", "RETRY": &"restart", "LANG": &"language", "DEBUG": &"debug_panel",
}
var font := PixelType.new()
var pad := false
var complete := false
var debug := false
var _stats := PackedStringArray()
var _pointer: StringName


func _ready() -> void:
	Words.install()
	Input.joy_connection_changed.connect(_on_joy_changed)


func _on_joy_changed(_device: int, connected: bool) -> void:
	if not connected and Input.get_connected_joypads().is_empty():
		pad = false
		queue_redraw()


func _input(event: InputEvent) -> void:
	if (event is InputEventKey and event.is_action_pressed(&"options")) or (event.is_action_pressed(&"ui_cancel") and not event.is_action_pressed(&"jump")) or (event is InputEventJoypadButton and event.is_action_pressed(&"drill")) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Rect2(245,7,69,19).has_point(event.position)):
		if not _pointer.is_empty():
			_set_pointer(&"")
		get_tree().change_scene_to_file("res://levels/front.tscn")
		return
	var before := pad
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var action := _action_at(event.position)
			pad = false
			if not action.is_empty():
				_set_pointer(action)
				get_viewport().set_input_as_handled()
		elif not _pointer.is_empty():
			_set_pointer(&"")
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed:
		pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.3):
		pad = true
	if before != pad:
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not _pointer.is_empty():
		_set_pointer(&"")


func _set_pointer(action: StringName) -> void:
	var edge := InputEventAction.new()
	edge.pressed = not action.is_empty()
	edge.action = action if edge.pressed else _pointer
	_pointer = action
	Input.parse_input_event(edge)
	queue_redraw()


func _action_at(point: Vector2) -> StringName:
	var x := 8
	var gap := _gap()
	for name_key in CONTROLS:
		var w := control_width(name_key)
		if Rect2(x, 162, w, 16).has_point(point):
			if name_key == "MOVE":
				return &"move_left" if point.x < x + 12 else &"move_right"
			return POINTER_ACTIONS[name_key]
		x += w + gap
	return &""


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"language"):
		Words.toggle_locale(get_tree().current_scene == get_parent().get_parent())
		queue_redraw()
	if Input.is_action_just_pressed(&"debug_panel"):
		debug = not debug
		queue_redraw()


func set_complete(value: bool) -> void:
	complete = value
	queue_redraw()


func update_status(hero: CharacterBody2D, falls: int) -> void:
	if debug:
		_stats = PackedStringArray([
			tr("PERF") % [Engine.get_frames_per_second(), hero.position.x, hero.position.y],
			tr("SPEED") % [hero.velocity.x, hero.velocity.y, mini(falls, 999)],
			tr("TICKS") % [hero.grace, hero.buffered, tr(hero.State.keys()[hero.state])],
		])
		queue_redraw()


func _key(action: String) -> String:
	if action in ["MOVE","JUMP"]:
		var custom := preload("res://run/bindings.gd").label(action.to_lower(),pad)
		if not custom.is_empty():
			return custom
	return tr(("PAD_" if pad else "KB_") + action)


func control_width(action: String) -> int:
	return font.width(_key(action)) + 11 + font.width(tr(action))


func _gap() -> int:
	var total := 0
	for action in CONTROLS:
		total += control_width(action)
	return int((304 - total) / 4.0)


func _control(action: String, x: int) -> void:
	var key := _key(action)
	var w := font.width(key) + 7
	draw_rect(Rect2(x, 165, w, 12), Color("664735"))
	var active: bool = _pointer in [&"move_left", &"move_right"] if action == "MOVE" else _pointer == POINTER_ACTIONS[action]
	draw_rect(Rect2(x, 164, w, 11), CREAM if active else GOLD)
	font.write(self, key, x + 3, 164, Color("131b2c"))
	font.write(self, tr(action), x + w + 4, 164, TEXT)


func _draw() -> void:
	draw_rect(Rect2(243, 7, 71, 19), PANEL)
	font.write(self, tr(("PAD_DRILL" if _key("JUMP") == "B" else "PAD_DASH") if pad else "KB_MENU") + " " + tr("HOME"), 246, 11, TEXT)
	var title := tr("GOAL" if complete else "STAGE")
	var length := font.width(title)
	draw_rect(Rect2(6, 7, length + 28, 19), PANEL)
	draw_rect(Rect2(25, 25, length + 6, 1), Color("996641"))
	for i in 8:
		draw_rect(Rect2(16 - i, 9 + i, i * 2 + 1, 15 - 2 * i), GOLD)
	for i in 7:
		draw_rect(Rect2(16 - i, 10 + i, i * 2 + 1, 13 - 2 * i), PANEL)
	draw_rect(Rect2(14, 14, 5, 5), GOLD)
	draw_rect(Rect2(13, 19, 7, 1), CREAM)
	draw_rect(Rect2(16, 12, 1, 9), CREAM)
	font.write(self, title, 28, 11, GOLD if complete else CREAM)
	draw_rect(Rect2(0, 161, 320, 19), Color("060b1ce6"))
	var gap := _gap()
	var x := 8
	for action in CONTROLS:
		_control(action, x)
		x += control_width(action) + gap
	if debug:
		draw_rect(Rect2(6, 30, 146, 43), PANEL)
		for i in _stats.size():
			font.write(self, _stats[i], 12, 32 + i * 13, CREAM)
