extends Node2D
## Soles at (0, 0). The sword, run cycle, cloth and eyes share the simulation clock.
const Pixels = preload("res://art/pixels.gd")
const Cels = preload("res://art/actor_pixels.gd")
const Blade = preload("res://art/blade.gd")
const EchoArt = preload("res://art/counter.gd")
const OathArt = preload("res://art/oath_art.gd")
const PALETTE := {
	"#": 0x110e25, "d": 0x263052, "s": 0x526491, "m": 0x82adcb,
	"l": 0xc1e8ed, "w": 0xfffce3, "o": 0xff9c2c, "y": 0xffda64,
	"r": 0xf34125, "b": 0xad1b35, "v": 0x611839, "c": 0x48fff1,
}
const ART := {
	"helm": [
		"......#####......",
		"....##llwwll#....",
		"...#smllwwlml#...",
		"..#smllwlmmllm#..",
		".#dsmllmlmmmlms#.",
		".#dssmmmdmmyoooo#",
		".#dsooyyywwyyyyo#",
		".#soywod#########",
		".#doyom##cw###cw#",
		"..#dsml##cc###cc#",
		"..#dsmlm########.",
		"...##smlwwllmm#..",
		".....###ssssd#...",
	],
	"plume": [
		".....#####...",
		"...##oyyyro#.",
		"..#ooyorror#.",
		".#rrb###roy#.",
		"#rb#...#ywy#.",
		"##.....#oo##.",
	],
	"stream": [
		".........###...",
		"...######oyy#..",
		".##brrrooyory#.",
		"#bb##rrbb#roy#.",
		"##..#bb#.#ywy#.",
		"....###..#oo##.",
	],
	"fall": [
		".##.......",
		"#rr##.....",
		".#rro##...",
		"..#brooy#.",
		"..#brroy#.",
		"...###ro#.",
		".....#yw#.",
		".....#oo#.",
	],
	"coat": [
		"...######....",
		"..#roooor##..",
		".#rbrrrooyr#.",
		"#vbrrbbbbro#.",
		"#dvbbvdsmy#..",
		"#ssd#dmlmd#..",
		"#dsd#dsmdd#..",
		".#d#yyoyyd#..",
		".#sd#ddd#s#..",
		"#ssm#vdmms#..",
		"####...###...",
	],
	"arm": [
		"..###..",
		".#lwm#.",
		"#mlmsd#",
		"#sssd#.",
		".#oyy#.",
		".#dsd#.",
		"..###..",
	],
	"boot": [
		".####..",
		"#dsml#.",
		"#doyy#.",
		"#dssdm#",
		"#ddssm#",
		"#######",
	],
	"guard": [
		"..........##.",
		"........##w#.",
		".....#.#wlmc#",
		"....#y#wlm##.",
		"..###yycm#...",
		".#sm#oyyo#...",
		"#dsmy##oy#...",
		"#dds#..##....",
		".###.........",
	],
	"scarf": [
		"...........######",
		"........###oooyyo",
		"#.....##rooyyooor",
		"##...#rrooorrrrbb",
		"#r###rrrbbbbbbvv#",
		".#rrrbbvvbvvv##..",
		"..#bvv###vvb#....",
		"...###..#bb#.....",
		".......#vb#......",
		"......####.......",
	],
	"ribbon": [
		"....#...........#####....",
		"....##.......###roooy####",
		".....#bb#####rooyyyoooyyo",
		"..###brrrooooyooorrrrroor",
		"#broooooyyoorrrbbbvvbrrrb",
		".##brrrrrrrbbvvv####vvbbb",
		"...#bbvvvbbb###.....###vv",
		"..#vvv#..#bv#..........##",
		".####...#v#..............",
	],
}
# Left sole x/lift, right sole x/lift. Eight contact, passing and flight cels.
const STRIDE := [
	Vector4i(-5, 1, 4, 0), Vector4i(-5, 4, 1, 0),
	Vector4i(-2, 4, -1, 0), Vector4i(3, 3, -4, 1),
	Vector4i(4, 0, -5, 1), Vector4i(1, 0, -5, 4),
	Vector4i(-1, 0, -2, 4), Vector4i(-4, 1, 3, 3),
]
# Neck x/y, near arm x/y. Key poses are indexed by startup, impact and follow-through.
const CUTS := [
	[Vector4i(-2, 1, -2, -3), Vector4i(3, 1, -6, 0), Vector4i(4, 2, -5, 1)],
	[Vector4i(-1, 3, -4, 1), Vector4i(2, 0, -7, -1), Vector4i(1, -1, -2, -3)],
	[Vector4i(-3, -2, -1, -4), Vector4i(4, 2, -4, 0), Vector4i(5, 4, -6, -1)],
]
const READY := Vector4i(0, 0, -4, 0)
var _art: Dictionary
var _frames := 0.0
var _mode := "IDLE"
var _clock := 0.0
var _drape := 0.30
var _swing := 0.0
var _combat := false
var _cut := 0
var _tick := 0
var _move: Resource
var _protect := 0
var imprint: Resource
var _parrying := false
var _caught := false


static func dash_echo() -> Texture2D:
	# The effect pool places the top-left of the dash cel at (-7, -22).
	var p := Pixels.new(22, 22)
	var glow := {}
	for key in PALETTE:
		glow[key] = 0x5ffff2 if key == "#" else 0x299fcd
	Cels.paint(p, ART.boot, glow, Vector2i(8, 16))
	Cels.paint(p, ART.coat, glow, Vector2i(4, 11))
	Cels.paint(p, ART.helm, glow, Vector2i(4, 3))
	Cels.paint(p, ART.stream, glow, Vector2i(0, -1))
	return p.tex()


func _ready() -> void:
	_art = Cels.bake(ART, PALETTE)


func reset_pose() -> void:
	imprint = null
	_parrying = false
	_caught = false
	_protect = 0
	_frames = 0.0
	_clock = 0.0
	_swing = 0.0
	_drape = 0.30
	_mode = "IDLE"
	scale.x = 1
	queue_redraw()


func combat_pose(cut: int, frame: int, move: Resource, protection: int, armed := true) -> void:
	_combat = armed
	_cut = cut
	_tick = frame
	_move = move
	_protect = protection
	queue_redraw()


func parry_pose(ready_to_catch: bool, caught: bool) -> void:
	_parrying = ready_to_catch
	_caught = caught
	queue_redraw()


func pose(mode: String, facing: int, speed: float, delta: float) -> void:
	_clock += delta
	_frames = fmod(_frames + absf(speed) * delta / 4, 8) if mode == "RUN" else 0.0
	# Simulate the tail on combat ticks so impact stops also stop the cloth.
	var target := 0.30
	match mode:
		"FALL": target = -0.56
		"RISE": target = 0.50
		"LAND", "DASH", "GALE", "CAST": target = -0.22
		"RUN", "CUT", "DRAW": target = -0.04
		"DOWN": target = 0.0
	var dt := minf(1.0 / 30.0, delta)
	_swing += ((target - _drape) * 310.0 - _swing * 24.0) * dt
	_drape += _swing * dt
	_mode = mode
	scale.x = facing
	queue_redraw()


func _stance() -> Vector4i:
	var n := int(_frames)
	match _mode:
		"RUN":
			var arm: int = [-7, -6, -4, -2, -1, -2, -4, -6][n]
			return Vector4i(2, -1 if n % 4 >= 2 else 0, arm, -1 if n % 4 == 0 else 0)
		"LAND": return Vector4i(2, 3, -4, 0)
		"RISE": return Vector4i(1, -1, -6, 2)
		"FALL": return Vector4i(1, 0, -7, -3)
		"HURT": return Vector4i(-4, -1, -3, -1) if _tick < 6 else Vector4i(-2, 2, -4, 0)
		"DOWN": return Vector4i(-5, 7, -5, -1)
		"BRACE": return Vector4i(-1, 1, -1, -1) if _parrying or _caught else Vector4i(2, 4, -3, 0)
		"DASH", "GALE":
			if _tick < 2:
				return Vector4i(2, 4, -6, -1)
			if _tick >= 12:
				return Vector4i(3, 2, -4, -1)
			return Vector4i(5, 5, -8, -3)
		"CUT", "DRAW", "CAST":
			var age: int = _tick - _move.windup
			if age < _move.active + 2:
				if _mode == "CAST":
					if age < 0:
						return Vector4i(-3, -1, 0, -3)
					return Vector4i(2, 3, -5, -2) if _move.radial() else Vector4i(5, 2, -8, -1)
				return CUTS[_cut][0 if age < 0 else (1 if age < 2 else 2)]
			if age < _move.active + 8:
				return Vector4i(2, 1, -5, 0)
			return READY
	var bob := 1 if sin(_clock * 3.0) < 0 else 0
	return Vector4i(0, bob, -4, 0)


func _feet() -> Vector4i:
	match _mode:
		"RUN": return STRIDE[int(_frames)]
		"RISE": return Vector4i(-4, 0, 3, 4)
		"FALL": return Vector4i(-5, 3, 3, 0)
		"LAND": return Vector4i(-4, 0, 3, 0)
		"DASH", "GALE": return Vector4i(-7, 1, 4, 0)
		"BRACE": return Vector4i(-5, 0, 3, 0)
		"CUT", "DRAW", "CAST":
			if _tick < _move.windup:
				return Vector4i(-4, 0, 2, 1)
			if _tick < _move.windup + _move.active + 5:
				return Vector4i(-6, 0, 5, 0)
		"DOWN": return Vector4i(-1, 0, 4, 0)
	return Vector4i(-3, 0, 2, 0)


func _draw() -> void:
	var stance := _stance()
	var bob := stance.y
	var neck := Vector2(stance.x, bob)
	var waist := Vector2(roundi(stance.x * 0.6), roundi(bob * 0.6))
	var dash := _mode in ["DASH", "GALE"]
	var extended := dash or _mode in ["CAST", "RUN", "CUT", "DRAW"]
	var ink := Color.WHITE
	if _protect > 0:
		ink = Color(6, 4, 3) if _tick < 5 and _mode == "HURT" else Color(1, 0.8, 0.9, 0.60 if _protect % 6 < 3 else 1.0)
	elif dash:
		ink = Color(0.5, 1.5, 1.8, 0.94)
	var cloth: Texture2D = _art.ribbon if extended else _art.scarf
	Cels.mantle(self, cloth, waist + Vector2(-2, -16), _clock * 9, _drape, ink)
	var feet := _feet()
	draw_line(waist + Vector2(-2, -8), Vector2(feet.x, -4 - feet.y), Color("17152c") * ink, 5)
	draw_line(waist + Vector2(2, -8), Vector2(feet.z, -4 - feet.w), Color("191630") * ink, 4)
	draw_texture(_art.boot, Vector2(feet.x - 3, -6 - feet.y), ink.darkened(0.28))
	draw_texture(_art.boot, Vector2(feet.z - 3, -6 - feet.w), ink)
	if _combat and _mode not in ["DOWN", "HURT"]:
		draw_line(waist + Vector2(2, -11), Vector2(6, -10 + bob), Color("17152c") * ink, 5)
	draw_texture(_art.coat, waist + Vector2(-6, -15), ink)
	draw_texture(_art.arm, waist + Vector2(stance.z - 3, -12 + stance.w), ink)
	draw_texture(_art.helm, neck + Vector2(-8, -26), ink)
	if _mode in ["HURT", "DOWN"] or (_mode == "IDLE" and fmod(_clock, 3.7) > 3.58):
		draw_rect(Rect2(neck + Vector2(1, -18), Vector2(7, 1)), Color("110e25") * ink)
	if _mode == "FALL":
		draw_texture(_art.fall, neck + Vector2(-6, -32), ink)
	elif extended or sin(_clock * 4.5) < -0.4:
		draw_texture(_art.stream, neck + Vector2(-11, -30), ink)
	else:
		draw_texture(_art.plume, neck + Vector2(-9, -30), ink)
	if _mode == "GALE":
		OathArt.gale(self, _tick)
	if _mode == "BRACE":
		OathArt.brace(self, _parrying, _caught)
	elif _mode == "CAST":
		EchoArt.cast(self, _move, _tick)
	elif _mode in ["CUT", "DRAW"]:
		Blade.hero(self, _cut, _tick, _move, bob)
		if _mode == "DRAW":
			OathArt.draw_cut(self, _tick, _move)
	elif imprint != null and _mode not in ["HURT", "DOWN"]:
		EchoArt.armed(self, imprint, _clock, bob, dash)
	elif _combat and _mode not in ["HURT", "DOWN"]:
		if dash:
			Blade.sword(self, Vector2(5, -9 + bob), -2.95, 12, Color("44dcf7"))
		else:
			draw_texture(_art.guard, waist + Vector2(3, -15), ink)
