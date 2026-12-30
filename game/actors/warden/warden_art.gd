extends Node2D
const Blade = preload("res://art/blade.gd")
const Rune = preload("res://art/resonance.gd")
const Pixels = preload("res://art/pixels.gd")
const Warden = preload("res://actors/warden/warden.gd")
const MASK := [
	"..G.................G..",
	".#Y#...............#Y#.",
	".#OG#....#####....#GO#.",
	".#rOG####oYYYw####GOr#.",
	"..#rOG#loGGYGGol#GOr#..",
	"..##rOYGlGYoYGlGYOro#..",
	"...#loYGlGYoYGlGYol#...",
	"..#sldoGGGoYoGGGodls#..",
	"..#slldoGGGGGGGodlls#..",
	"...#ssd##doYod##dss#...",
	"...#s#RRR##o##RRR#s#...",
	"...#d##RYY###YYR##d#...",
	"....#do##YRdRY##od#....",
	".....#roG#ooo#Gor#.....",
	"......##oG#Y#Go##......",
	"........#o#o#o#........",
	".........#o#o#.........",
	"..........###..........",
]
const PALETTE := {
	"#": 0x130e20, "d": 0x301c38, "s": 0x594562, "l": 0x8b7682,
	"Y": 0xffdf86, "G": 0xd69450, "o": 0x884434, "O": 0xff751e,
	"w": 0xfff8c5, "R": 0xff392b, "r": 0xa01b39,
}
@onready var actor: Warden = get_parent()
var _mask: Texture2D


func _ready() -> void:
	var p := Pixels.new(23, 18)
	for y in MASK.size():
		for x in MASK[y].length():
			var k: String = MASK[y][x]
			if k != ".":
				p.dot(x, y, PALETTE[k])
	_mask = p.tex()


func _process(_delta: float) -> void:
	queue_redraw()


func box(x: int, y: int, w: int, h: int, col: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(col))


func _draw() -> void:
	var mode := actor.state
	var f := actor.frame
	if mode == Warden.Mode.DEAD and f > 13:
		return
	var charging := mode == Warden.Mode.TELL
	var attacking := mode == Warden.Mode.LUNGE
	var broken := mode == Warden.Mode.STUN or mode == Warden.Mode.DEAD
	var dir := actor.facing
	var radial := actor.technique.radial()
	if charging or attacking:
		var zone := actor.danger()
		var x := int(zone.position.x - actor.position.x)
		var w := int(zone.size.x)
		var k := clampf(float(f) / actor.technique.tell_ticks, 0, 1) if charging else 1.0
		var fill := roundi(w * k)
		box(x, -2, w, 3, "9c283a")
		var left := (x if dir > 0 else x + w - fill)
		if radial:
			left = x + int((w - fill) * 0.5)
			box(x, -6, 2, 7, "ffe793")
		box(left, -2, fill, 2, "ffeb84" if actor.gold() else "ff8331")
		box(x if dir < 0 and not radial else x + w - 1, -6, 2, 7, "ffe793")
		for i in range(5, w, 8):
			box(x + i, -4, 2, 1, "f55640")
		if charging:
			var at := Vector2(0, -54)
			var ink := Rune.SUN if actor.gold() else Color("ff6950")
			var radius := 10 + roundi((1.0 - k) * 10)
			draw_arc(at, radius, -PI / 2, TAU * k - PI / 2, 42, ink, 1)
			Rune.seal(self, at, actor.technique, ink)
			if actor.gold():
				draw_arc(at, 11, 0, TAU, 40, Rune.LIGHT, 2)
				for edge in [-1, 1]:
					Rune.star(self, at + Vector2(edge * 15, 0), 4, Rune.SUN)
					box(edge * 23 - 4, -54, 9, 1, "fff2a0")
				box(x, -3, w, 1, "fff7bc")
		elif radial:
			for i in range(3, w, 7):
				var h := maxi(1, 15 - (i * 11 % 7) - f * 2)
				box(x + i, -h, 3, h, "fa4f23")
				box(x + i, -h, 1, h, "ffe391")
	draw_set_transform(Vector2.ZERO, 0, Vector2(dir, 1))
	var step := sin(f * 0.34) if mode == Warden.Mode.CHASE else 0.0
	var y := roundi(absf(step) * 2) if step else roundi(sin(f * 0.09))
	var lean := 0
	if charging:
		y = 3
		lean = -3
	elif attacking:
		y = 4
		lean = 5
	elif broken:
		y = 2 + (mini(10, f) if mode == Warden.Mode.DEAD else 0)
		lean = -4
	# Tattered mantle, greaves and segmented brass breastplate.
	for i in range(13):
		var h := -22 + roundi(i * 0.63 + 1.6 * sin(i * 0.6 + f * 0.18))
		box(-7 - i + lean, h + y, 2, 10 + i % 3, "481630")
		box(-7 - i + lean, h + y, 2, 6, "a11d38")
		box(-7 - i + lean, h + y, 2, 1, "f05a3a")
	for side in [-1, 1]:
		var x: int = side * 6 + roundi(side * step * 3)
		var up := maxi(0, roundi(-side * step * 3))
		box(x - 4, -9 - up, 9, 9, "110f23")
		box(x - 3, -9 - up, 7, 6, "514062")
		box(x - 3, -6 - up, 7, 1, "b56a45")
		box(x - 1, -3 - up, 5, 2, "322440")
	box(-9, -23 + y, 18, 17, "160f22")
	for i in 4:
		box(-7 + lean, -21 + y + i * 3, 15, 2, "53304a")
		box(-2 + lean, -21 + y + i * 3, 8, 1, "a25a43")
	box(-11 + lean, -24 + y, 23, 5, "a4313e")
	box(-12 + lean, -24 + y, 24, 2, "ec5c35")
	box(-11 + lean, -19 + y, 5, 7, "453351")
	box(-12 + lean, -14 + y, 7, 3, "cf8850")
	draw_texture(_mask, Vector2(-11 + lean, -37 + y))
	if actor.flash > 0:
		draw_texture(_mask, Vector2(-11 + lean, -37 + y), Color(5, 4, 3))
		box(-7 + lean, -20 + y, 15, 9, "ffeabd")
	var pivot := Vector2(9 + lean, -13 + y)
	var angle := -0.83
	if charging:
		var lift := minf(1.0, (f + 1) / 12.0)
		angle = lerpf(-0.8, -1.25 if radial else -2.12, lift)
		pivot += (Vector2(7, -13) if radial else Vector2(-17, -10)) * lift
		draw_line(Vector2(-7, -12), pivot, Color("5e3b55"), 5)
	elif attacking and radial:
		angle = 0.55
		pivot.y -= 4
		Blade.ribbon(self, pivot, 22, -1.4 + f * 0.22, angle, Color("ff6532"), 10)
	elif attacking:
		angle = lerpf(-0.16, 0.36, minf(1, f / 3.0))
		Blade.ribbon(self, pivot, 31 - f * 1.55, -2.0 + f * 0.19, angle, Color("ff382b"), 12)
	elif mode == Warden.Mode.REST:
		angle = lerpf(0.36, -0.83, minf(1, f / 25.0))
	elif broken:
		angle = 0.36
	var d := Vector2.from_angle(angle)
	var n := Vector2(-d.y, d.x)
	draw_line(pivot - d * 5, pivot + d * 19, Color("281831"), 5)
	draw_line(pivot - d * 5, pivot + d * 19, Color("da884e"), 2)
	var end := pivot + d * 16
	draw_colored_polygon(PackedVector2Array([end - d * 6 - n * 2, end + d * 5 - n * 3,
		end + d * 8 + n * 6, end + n * 9, end - d * 9 + n * 6]), Color("713546"))
	draw_line(end - d * 8 + n * 6, end + n * 8, Color("ff804e"), 3)
	draw_line(end + n * 8, end + d * 8 + n * 5, Color("ffc277"), 3)
	draw_line(end - d * 5, end + d * 3, Color("ff4727"), 3)
	if actor.armored():
		draw_line(end - d * 9 + n * 5, end + d * 8 + n * 5, Color("fffadb"), 4)
	if actor.gold():
		Rune.star(self, end + n * 5, 8, Rune.LIGHT)
	box(int(pivot.x) - 3, int(pivot.y) - 2, 6, 5, "e29b54")
