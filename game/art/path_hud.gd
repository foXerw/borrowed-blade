extends Node2D

const Type = preload("res://ui/pixel_type.gd")
const Layout = preload("res://art/path_layout.gd")
const GOLD := Color("ffbd62")
const IVORY := Color("fff5d3")
const MINT := Color("79f3dd")
const PANEL := Color("081225e8")
const CONTROLS := ["MOVE", "JUMP", "HOME"]
const MENU := Rect2(223, 160, 97, 20)
const MOVE := Rect2(0, 160, 89, 20)
const JUMP := Rect2(89, 160, 134, 20)
const TRACK := 169

var pad := false
var font := Type.new()
var _layout: Layout
var _region := 0
var _collected: Array[bool]
var _pos := Vector2.ZERO
var _message: String
var _flash := [0, 0, 0]


func setup(layout: Layout, region: int, collected: Array[bool]) -> void:
	_layout = layout
	_region = region
	_collected = collected
	pad = not Input.get_connected_joypads().is_empty()
	sync(Layout.START, false, false)


func pickup(index: int) -> void:
	_flash[index] = 18


func sync(pos: Vector2, returning: bool, finished: bool) -> void:
	_pos = pos
	_message = "ARENA_" + str(_region)
	if finished:
		_message = "GOAL"
	elif returning:
		_message = "PATH_RETURN"
	elif pos.x < 206:
		_message = "PATH_TIP"
	for i in _flash.size():
		_flash[i] = maxi(0, _flash[i] - 1)
	queue_redraw()


func hit(point: Vector2) -> StringName:
	if MENU.has_point(point):
		return &"home"
	if JUMP.has_point(point):
		return &"jump"
	if MOVE.has_point(point):
		return &"left" if point.x < MOVE.get_center().x else &"right"
	return &"follow"


func _star(x: int, y: int, index: int) -> void:
	var lit := _collected[index]
	var tint := IVORY if _flash[index] > 0 else GOLD if lit else Color("536481")
	for dy in range(-5, 6):
		var w := maxi(0, 5 - absi(dy) * 2)
		draw_rect(Rect2(x - w, y + dy, w * 2 + 1, 1), tint)
	draw_rect(Rect2(x - 1, y - 1, 3, 3), IVORY if lit else PANEL)


func _track() -> void:
	var along := clampf((_pos.x - Layout.START.x) / (Layout.BELL.x - Layout.START.x), 0, 1)
	var marker := roundi(along * TRACK)
	draw_rect(Rect2(75, 20, TRACK, 2), Color("344565"))
	draw_rect(Rect2(75, 20, marker, 2), MINT)
	for i in 3:
		var x := roundi(float(_layout.stars[i].x - Layout.START.x) / (Layout.BELL.x - Layout.START.x) * TRACK)
		draw_rect(Rect2(74 + x, 19, 3, 4), GOLD if _collected[i] else Color("785953"))
	draw_rect(Rect2(74 + marker, 18, 3, 6), IVORY)


func _control(action: String, cx: int) -> void:
	var key := tr(("PAD_" if pad else "KB_") + ("MENU" if action == "HOME" else action))
	var width := font.width(key) + 8
	var x := cx - floori((width + 5 + font.width(tr(action))) * 0.5)
	draw_rect(Rect2(x, 165, width, 12), Color("684835"))
	draw_rect(Rect2(x, 164, width, 11), GOLD)
	font.write(self, key, x + 4, 164, PANEL)
	font.write(self, tr(action), x + width + 5, 164, IVORY)


func _draw() -> void:
	if _layout == null:
		return
	draw_rect(Rect2(5, 4, 54, 19), PANEL)
	for i in 3:
		_star(15 + i * 17, 13, i)
	# Give the player headroom when jumping off an upper landing.
	if _pos.y >= 55:
		var msg := tr(_message)
		draw_rect(Rect2(69, 3, 181, 21), PANEL)
		font.write(self, msg, 160 - floori(font.width(msg) * 0.5), 6, IVORY)
		_track()
	draw_rect(Rect2(0, 160, 320, 20), PANEL)
	for i in 3:
		_control(CONTROLS[i], [44, 156, 272][i])
