extends Node2D
## Hand-pixelled layers use the same anchor at the soles for every frame.
const Pixels = preload("res://art/pixels.gd")
const PALETTE := {
	"#": 0x100f24, "d": 0x263049, "s": 0x526184, "m": 0x89afc5,
	"l": 0xceebec, "w": 0xfff9dc, "o": 0xff993a, "y": 0xffdc62,
	"r": 0xd94728, "b": 0x8d2930, "c": 0x42c9bd,
}
const HELM := [
	"....####........",
	"...#ryyo##......",
	"..#ro##ryo#.....",
	".#b#..#ooo#.....",
	".##.###yy####...",
	"...#slwwwwllm#..",
	"..#smlwwllwllm#.",
	"..#smlllmmlmlm#.",
	".#dsmlmmmmlmlms#",
	".#ssmlyyyyyyyyo#",
	".#dsoyo#########",
	"..#soyo##cw##cw#",
	"..#dmsm##cl##cl#",
	"...#dmlm#######.",
	"....#dsmmlllm#..",
	".....########...",
]
const BODY := [
	"..##rrrrroo###.",
	".#rooyyyooorr#.",
	".#dbrrrrrrbb#..",
	".#ds#ddmmld#...",
	"#mlm#ssmlyds#..",
	"#dss#dsmydds#..",
	".##ooyoyyo##...",
	"..#smd#dms#....",
]
const STRIDE := [[-1, 1], [-3, 2], [-4, 3], [-2, 1], [0, 0], [2, -3], [3, -4], [1, -2]]
var _head: Texture2D
var _body: Texture2D
var _frames := 0.0
var _mode := "IDLE"
var _clock := 0.0


func _ready() -> void:
	_head = _stamp(HELM)
	_body = _stamp(BODY)


func _stamp(rows: Array) -> Texture2D:
	var p := Pixels.new(16, rows.size())
	for y in rows.size():
		for x in rows[y].length():
			var k: String = rows[y][x]
			if k != ".":
				p.dot(x, y, PALETTE[k])
	return p.tex()


func reset_pose() -> void:
	_frames = 0.0
	_clock = 0.0
	_mode = "IDLE"
	scale.x = 1
	queue_redraw()


func pose(mode: String, facing: int, speed: float, delta: float) -> void:
	_clock += delta
	if mode == "RUN":
		_frames = fmod(_frames + absf(speed) * delta / 5, 8)
	else:
		_frames = 0
	_mode = mode
	scale.x = facing
	queue_redraw()


func _rect(x: int, y: int, w: int, h: int, k: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color.hex((PALETTE[k] << 8) | 255))


func _boot(x: int, up: int) -> void:
	_rect(x - 2, -6 - up, 5, 6, "#")
	_rect(x - 1, -5 - up, 3, 3, "s")
	_rect(x, -4 - up, 2, 1, "o")
	_rect(x + 1, -3 - up, 3, 3, "#")
	_rect(x + 1, -3 - up, 2, 2, "d")


func _draw() -> void:
	var running := _mode == "RUN"
	var air := _mode in ["RISE", "FALL"]
	var n := int(_frames)
	var bob := 1 if sin(_clock * 3.0) > 0.0 else 0
	if running:
		bob = -1 if n in [1, 2, 5, 6] else 0
	elif _mode == "LAND":
		bob = 3
	elif air:
		bob = -1
	var lean := 2 if running else 0
	# Pointed scarf, with a warm edge and an independently fluttering end.
	for i in range(14 if running or air else 10):
		var wave := sin(_clock * 10 - i * 0.52) * i * 0.14
		var lift := -0.46 if _mode == "FALL" else (0.13 if running else 0.65)
		var y := -13 + bob + roundi(wave + lift * i)
		var x := -4 - i + lean
		var size := maxi(1, 7 - int(i * 0.48))
		_rect(x, y - 1, 1, size + 3, "#")
		_rect(x, y, 1, size + 1, "b")
		_rect(x, y, 1, size, "r")
		_rect(x, y, 1, 1, "o")
	if air:
		_boot(-5, 2 if _mode == "RISE" else 0)
		_boot(3, 0 if _mode == "RISE" else 2)
	elif running:
		_boot(-1 + STRIDE[n][0], 2 if n in [2, 3, 4] else 0)
		_boot(1 + STRIDE[n][1], 2 if n in [6, 7, 0] else 0)
	else:
		_boot(-3, 0)
		_boot(2, 0)
	draw_texture(_body, Vector2(-7 + lean, -13 + bob))
	draw_texture(_head, Vector2(-8 + lean, -27 + bob))
	_rect(4 + lean, -10 + bob, 2, 2, "y")
