extends Node2D

const Type = preload("res://ui/pixel_type.gd")
const Layout = preload("res://art/path_layout.gd")
const Bindings = preload("res://run/bindings.gd")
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
var _target := 0
var _gift := 0
var story_reward := ""
var _show_targets := false


func setup(layout: Layout, region: int, collected: Array[bool], target := 0, gift := 0) -> void:
	_layout = layout
	_region = region
	_collected = collected
	_target = target
	_gift = gift
	pad = not Input.get_connected_joypads().is_empty()
	sync(Layout.START, false, false)


func pickup(index: int) -> void:
	_flash[index] = 18


func sync(pos: Vector2, returning: bool, finished: bool, matched := false) -> void:
	_pos = pos
	_show_targets = _target != 0 and not finished and not returning
	_message = "ARENA_" + str(_region)
	if finished:
		_message = "PATH_MATCH" if matched else "GOAL"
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


# Passing an uncollected star can be corrected by backtracking. Keep checking
# the real pickup flags so an extra star always supersedes an earlier check.
func target_status(index: int) -> int:
	if _target == 0:
		return 0
	var take := (_target & (1 << index)) != 0
	if _collected[index]:
		return 1 if take else -1
	if _pos.x > _layout.stars[index].x + 12:
		return -1 if take else 1
	return 0


func _targets() -> void:
	for i in 3:
		var x := 74 + 58 * i
		var take := (_target & (1 << i)) != 0
		var status := target_status(i)
		var tint := MINT if status > 0 else Color("ff8364") if status < 0 else IVORY
		# Direction is always visible, independently of status or colour.
		for j in 4:
			draw_rect(Rect2(x + 3 - j, 10 + (j - 2 if take else 2 - j), 2 * j + 1, 1), GOLD if take else IVORY)
		var label := tr("PATH_TAKE" if take else "PATH_LEAVE")
		font.write(self, label, x + 26 - floori(font.width(label) * 0.5), 5, tint)
		if status == 0:
			draw_rect(Rect2(x + 45, 10, 5, 1), Color("8193a8"))
		elif status < 0:
			for j in 5:
				draw_rect(Rect2(x + 45 + j, 8 + j, 1, 1), tint)
				draw_rect(Rect2(x + 49 - j, 8 + j, 1, 1), tint)
		else:
			for j in 7:
				draw_rect(Rect2(x + 44 + j, 12 - absi(j - 2), 1, 2), tint)


func _reward() -> void:
	draw_rect(Rect2(255, 4, 60, 19), PANEL)
	var label := tr("PATH_SCORE" if _gift < 0 else "RUSH" if _gift == 0 else "QUAKE")
	if story_reward: label=tr(story_reward)
	var x := 260
	# Parcel with a cross-shaped ribbon and two loops.
	draw_rect(Rect2(x + 1, 11, 9, 7), GOLD)
	draw_rect(Rect2(x, 9, 11, 3), IVORY)
	draw_rect(Rect2(x + 5, 8, 1, 10), Color("a44932"))
	draw_rect(Rect2(x + 2, 7, 2, 2), GOLD)
	draw_rect(Rect2(x + 7, 7, 2, 2), GOLD)
	font.write(self, label, 292 - floori(font.width(label) * 0.5), 8, GOLD)


func key_label(action: String) -> String:
	var custom := ""
	match action:
		"MOVE": custom = Bindings.label(&"move", pad)
		"JUMP": custom = Bindings.label(&"jump", pad)
	if not custom.is_empty():
		return custom
	return tr(("PAD_" if pad else "KB_") + ("MENU" if action == "HOME" else action))


func _control(action: String, cx: int) -> void:
	var key := key_label(action)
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
		draw_rect(Rect2(69, 3, 181, 21), PANEL)
		if _show_targets:
			_targets()
		else:
			var msg := tr(_message)
			font.write(self, msg, 160 - floori(font.width(msg) * 0.5), 6, IVORY)
		_track()
	if _target != 0:
		_reward()
	draw_rect(Rect2(0, 160, 320, 20), PANEL)
	for i in 3:
		_control(CONTROLS[i], [44, 156, 272][i])
