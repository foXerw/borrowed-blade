extends Node2D
## One cached 320 × 180 plate per visited region; only light, weather and
## contact shadows are redrawn. The title screen can use this without actors.
const Grove = preload("res://art/world_grove.gd")
const Foundry = preload("res://art/world_foundry.gd")
const Chapel = preload("res://art/world_chapel.gd")
const Throne = preload("res://art/world_throne.gd")
const THEMES := [Grove, Foundry, Chapel, Throne]
const TIDE_THEMES := [
	preload("res://art/tide_harbor.gd"),
	preload("res://art/tide_wind.gd"),
	preload("res://art/tide_dam.gd"),
	preload("res://art/tide_starfall.gd"),
]
const FLOOR := 139
const LIGHT_RADIUS := 24
const StoryCourt=preload("res://art/story_court.gd")
var stage: StoryCourt

var hero: CharacterBody2D
var foe: Node2D
var partner: Node2D
var _theme := 0
var _plates: Dictionary[int, Texture2D] = {}
var _light: Texture2D
var _time := 0.0


func _ready() -> void:
	var size := LIGHT_RADIUS * 2 + 1
	var light := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for x in size:
		for y in size:
			var d := Vector2(x - LIGHT_RADIUS, y - LIGHT_RADIUS).length() / LIGHT_RADIUS
			light.set_pixel(x, y, Color(1, 1, 1, pow(maxf(0, 1 - d), 1.8)))
	_light = ImageTexture.create_from_image(light)
	if not stage: _show_plate()


func set_theme_index(index: int) -> void:
	_theme = clampi(index, 0, THEMES.size() - 1)
	_show_plate()


# Separate entrance for the expedition. Existing indices and the default
# forest stay unchanged, including callers that select a plate before _ready.
func set_tide_region(index: int) -> void:
	_theme = THEMES.size() + clampi(index, 0, TIDE_THEMES.size() - 1)
	_show_plate()


func _show_plate() -> void:
	if stage or not is_node_ready():
		return
	if not _plates.has(_theme):
		var art: Script = THEMES[_theme] if _theme < THEMES.size() else TIDE_THEMES[_theme - THEMES.size()]
		var plate = art.new(320, 180, 814)
		plate.paint()
		_plates[_theme] = plate.tex()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if stage:
		stage.paint(self,get_parent().spar_ticks,_light)
	else:
		draw_texture(_plates[_theme], Vector2.ZERO)
		match _theme:
			0:
				_fireflies()
			1:
				_molten_steel()
			2:
				_shards()
			3:
				_ashes()
			_:
				TIDE_THEMES[_theme - THEMES.size()].animate(self, _light, _time)
	for actor in [hero, foe, partner]:
		if is_instance_valid(actor) and actor.visible:
			var w := clampi(roundi(13 - (FLOOR - actor.position.y) * 0.18), 4, 13)
			var x := roundi(actor.position.x)
			draw_rect(Rect2(x - w, FLOOR - 1, w * 2, 2), Color("070816ae"))
			draw_rect(Rect2(x - w + 3, FLOOR - 2, w * 2 - 6, 1), Color("07081672"))


func _halo(at: Vector2, color: Color, alpha: float) -> void:
	color.a = alpha
	draw_texture(_light, at - Vector2.ONE * LIGHT_RADIUS, color)


func _fireflies() -> void:
	for bell in Grove.BELLS:
		var pulse := sin(_time * 2.3 + bell.x)
		_halo(bell, Color("ffca53"), 0.25 + pulse * 0.13)
		draw_rect(Rect2(bell.x + roundi(pulse), bell.y + 7, 1, 3), Color("e77838"))
	for i in 32:
		var t := _time * (0.7 + (i % 5) * 0.11) + i * 3.1
		var x := (i * 107) % 316 + roundi(7 * cos(t))
		var y := (i * 47) % 77 + 43 + roundi(4 * sin(t * 1.3))
		var pulse := 0.52 + 0.48 * sin(2 * t)
		if pulse > 0.72:
			draw_rect(Rect2(x - 1, y - 1, 3, 3), Color("fbe56725"))
		draw_rect(Rect2(x, y, 1, 1), Color(1, 0.95, 0.52, pulse))
	for i in 9:
		var x := 128 + (i * 13) % 40 + roundi(4 * sin(_time * 1.3 + i))
		draw_rect(Rect2(x, 106 + i * 2, 4 + i % 5, 1), Color(0.65, 0.83, 0.76, 0.14 + 0.12 * sin(i + _time * 2)))


func _molten_steel() -> void:
	for lip in Foundry.FLOW:
		var w := 8 if lip.x == 160 else 3
		_halo(lip, Color("ffbd41"), 0.22 + sin(_time * 7 + lip.x) * 0.08)
		for i in 7:
			var t := fmod(_time * (23 + i * 2) + i * 15, 19.0)
			var x: int = lip.x + ((i * 5) % (2 * w)) - w
			draw_rect(Rect2(x, lip.y + roundi(t), 1, 3 + i % 3), Color("fff18a80"))
	for i in 34:
		var age := fmod(_time * (12 + i % 9) + i * 9, 56)
		var x := 160 + (i * 43) % 205 - 102 + roundi(sin(_time * 2 + i) * 7)
		draw_rect(Rect2(x, 97 - roundi(age), 1, 1 + i % 2), Color(1, 0.65, 0.19, 1 - age / 56))
	for x in range(20, 321, 40):
		_halo(Vector2(x, 156), Color("ff4822"), 0.12 + sin(_time * 4 + x) * 0.06)


func _shards() -> void:
	_halo(Chapel.ROSE, Color("fff6e2"), 0.3 + sin(_time * 2) * 0.2)
	for i in 6:
		var d := Vector2.from_angle(TAU * i / 6 + _time * 0.31)
		var at := Vector2(Chapel.ROSE) + (d * 35).round()
		draw_rect(Rect2(at, Vector2.ONE), Color("ffeedf"))
	for i in 31:
		var age := fmod(_time * (5 + i % 6) + i * 33, 99)
		var x := (i * 61) % 320 + roundi(sin(i + _time) * 4)
		var y := 126 - roundi(age)
		var a := sin(PI * age / 99)
		if i % 4 == 0:
			draw_rect(Rect2(x, y - 3, 1, 7), Color(0.84, 0.81, 1, 0.72 * a))
			draw_rect(Rect2(x - 1, y - 1, 3, 3), Color(0.74, 0.89, 1, 0.64 * a))
		draw_rect(Rect2(x, y, 1, 1), Color(1, 0.95, 0.91, a))


func _ashes() -> void:
	_halo(Vector2(160, 58), Color("ff5c40"), 0.27 + 0.18 * sin(_time * 2.8))
	for i in 46:
		var age := fmod(_time * (7 + i % 9) + i * 19, 92)
		var x := roundi(fposmod(i * 83 - _time * 18 + 3 * sin(i + _time), 320))
		var y := 121 - roundi(age)
		var a := sin(PI * age / 92)
		if i % 3 == 0:
			draw_rect(Rect2(x, y, 3, 1), Color(0.09, 0.04, 0.09, a))
			draw_rect(Rect2(x + 2, y + 1, 2, 1), Color(0.19, 0.05, 0.12, a))
		else:
			draw_rect(Rect2(x, y, 1, 1), Color(1, 0.54, 0.31, a))
