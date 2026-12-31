extends Node2D
## All armor sets share the Warden's combat timing, telegraph and silhouette anchors.
const Blade = preload("res://art/blade.gd")
const Pillar = preload("res://art/pillar.gd")
const Rune = preload("res://art/resonance.gd")
const Cels = preload("res://art/actor_pixels.gd")
const Warden = preload("res://actors/warden/warden.gd")
const TideArt = preload("res://actors/warden/tide_art.gd")
enum Livery { GATE, FROST, BELL }

const PALETTE := {
	"#": 0x100c20, "d": 0x291932, "s": 0x54405f, "l": 0x91829a,
	"y": 0xffdb81, "g": 0xdb9048, "o": 0x915036, "w": 0xfffbc9,
	"v": 0x501636, "b": 0x9d193b, "r": 0xe53532, "a": 0xff7939,
	"E": 0xff4023, "Y": 0xff973c,
}
const TRIMS := [
	{},
	{"v": 0x192349, "b": 0x334e91, "r": 0x4d87bd, "a": 0x8ccce3,
		"s": 0x405278, "l": 0x7184b4, "o": 0x647297, "g": 0x8ab3d5, "y": 0xd5e6ff},
	{"v": 0x3b113d, "b": 0x851462, "r": 0xc03870, "a": 0xf87569,
		"s": 0x5a344e, "l": 0xbc7864, "o": 0xb7512e, "g": 0xf28a34, "y": 0xffda6c},
]
const ART := {
	"mask": [
		".......#######.....",
		".....##ogywygo##...",
		"...##oggygogyggo#..",
		"..#slogggoyooggo#..",
		".#dslsoogywygooos#.",
		".#dssooogyyygoggs#.",
		".#dsgooo#ogo#ooos#.",
		"..#so####ogo####d#.",
		"..#dg#EEE###EEE#g#.",
		"..#so##wYY#YYw#oo#.",
		"...#og##YE#EY##go#.",
		"...#dogo#####ogo#..",
		"....#dog#gog#go#...",
		"......#o#gog#o#....",
		".......##ogo##.....",
		".........#o#.......",
		"..........#........",
	],
	"horns": [
		".#.......................#.",
		".#y#...................#y#.",
		".#yg#.................#gy#.",
		".#ogy#...............#ygo#.",
		".#ogyyo#...........#oyygo#.",
		"..#ogggg#.........#ggggo#..",
		"..##oogoo#.......#oogo##...",
		"...#sooog#.......#gooos#...",
		"...#llsg#.........#gsll#...",
		"....#so#...........#os#....",
		".....##.............##.....",
	],
	"wings": [
		"....#.................#....",
		"....#y#.............#y#....",
		".#..#yy#...........#yy#..#.",
		".#g##gyg#.........#gyg##g#.",
		"..#ygogyg#.......#gygogy#..",
		"..#oygoyg#.......#gyogyo#..",
		"...#ogyyg#.......#gyygo#...",
		"...#lgogy#.......#ygogl#...",
		"....#lgo#.........#ogl#....",
		".....#oy#.........#yo#.....",
		"......##...........##......",
	],
	"crown": [
		".............y.............",
		".......y....#w#....y.......",
		".y....#g#..#gyg#..#g#....y.",
		".#g#..#go#.#yoy#.#og#..#g#.",
		".#yg#.#gyg#yogoy#gyg#.#gy#.",
		"..#og##ogyggoyoggygo##go#..",
		"..#gog#ogygggygggygo#gog#..",
		"...#oyg#oooogygoooo#gyo#...",
		"....#ggoyygggggggyyogg#....",
		".....#oygggggygggggyo#.....",
		"......#odddgggggdddo#......",
		".......##...#o#...##.......",
	],
	"mail": [
		"..#################..",
		".#bgyrraarrrrrrragb#.",
		"#grrrbrraarrbbrrrrag#",
		"#orrbbbrbrrbbvbbbroo#",
		"#gvvbgobbbbbboggvvoo#",
		"#sogoslo###boggoossd#",
		"#dsslsoygddygolslss#.",
		".#dsslsoygggolsldd#..",
		".##dsssdoyyodsssdd#..",
		"..#odssd#og#ddsdo#...",
		"..#ygoodd##ddoogy#...",
		"..#oggyygyygyyggo#...",
		"..#sdddg#og#gdssd#...",
		".#dssdg#rbbr#gslsd#..",
		".#soog#brrbb#goooo#..",
		"#dsyg#bbrbbvb#gyssd#.",
		"#ooog#rbbvvvb#goooo#.",
		".###..#bvvbb#..####..",
		".......#vgv#.........",
		"........#y#..........",
	],
	"paw": [
		"....###.....",
		"..##gyyg##..",
		".#gggosggy#.",
		"#gyoldssogy#",
		"#gos###dsoo#",
		"#so##EE##go#",
		"#dog#og##od#",
		".#syg##ogo#.",
		".#osggygo#..",
		"..#go#yo#...",
		"...##.##....",
	],
	"boot": [
		".#######...",
		"#dsslsso#..",
		"#dsslgo#...",
		"#dooogo#...",
		"#ogyyyg#...",
		"#dssdsso#..",
		".#dsddsgo#.",
		".#dsssllyo#",
		"#dddssooos#",
		"###########",
	],
	"fist": [
		"..####...",
		".#oggyg#.",
		"#oygosoo#",
		"#goosssg#",
		"#dso#o#o#",
		".#og#g#g#",
		"..######.",
	],
	"plate": [
		"...www...",
		"wwwdddwww",
		"wdddwdddw",
		"wddwwwddw",
		".wddwddw.",
		".wddwddw.",
		"..wdddw..",
		"...wdw...",
		"....w....",
	],
	"badge": [
		"y.........y",
		"gy.......yg",
		".gy..w..yg.",
		"..g.ygy.g..",
		"...ogwgo...",
		"....ogo....",
		".....o.....",
	],
	"cloak": [
		"..................######",
		"...............###yrraar",
		".............##gyarrabrr",
		"..........###gyrarbbrbbb",
		"........##ayarrbbbrrbbvb",
		"......##aarrrrbbbrbbvvvb",
		".....#aarrbbbbbbrbbvvbvb",
		"....#rgrrbbbbbbrrbvvvbbv",
		"...#rrrbbvvbbbrrbbvvvbbv",
		"...#gabbvvvbbbgbbvvvbovv",
		"..#gbbbvvvbbbrbbvvbbovv#",
		"..#gbbvvvbbbrrbbvbbovv#.",
		".#gbbv#vvbbrrbbvvbovv#..",
		".#obv#vbbbrbbvvvbvv##...",
		"#obv##vbvbbvv#vvv##.....",
		"#vv#..#vbvv##v#v#.......",
		"#v#..#vbv##...##........",
		"##...#vv#...............",
		"....###.................",
	],
	# Weapon heads are drawn along +X with their sockets at (10, 7).
	"axe": [
		"..........#..........",
		".........#y#.........",
		"........#gyg#........",
		"......##ggogg##......",
		".....#ogsoossgo#.....",
		"....#gosssgsssoo#....",
		"....#sddsgygsddso#...",
		"....#dsdgywygddss#...",
		"....#dsddgygddss#....",
		"...#ddssddgdsslld#...",
		"..#dslllsdddllsssd#..",
		".#sllssddsssssddsog#.",
		"#sssdvbbbdddbbbvdsso#",
		"#gsvbaaaabbaaaabvsgo#",
		"#ygoraYYYYYYYYYYrogy#",
		".#yyggaaYYYYYaaagyy#.",
		"..##yygggggggggyy##..",
		"....##yyyyyyyyy##....",
		"......#########......",
	],
	"glaive": [
		".......#.............",
		"......#y##...........",
		"......#yyg###........",
		".......#gyyyg####....",
		"......#soogyygggy###.",
		".....#gsssogygyyygyg#",
		"....#goyogssooogyy#..",
		"....#oywygdsssoooog#.",
		"....#doygosdslsssgy#.",
		"...#dsdogsssllssgyg#.",
		"..#osdsssssllssogyg#.",
		".#gssssslllssogyyo#..",
		".#gssllsssssogyyo#...",
		"#yddsddddddogyyg#....",
		"#gYYEEEEEEEYYyg#.....",
		"#ogyyyygggyygo#......",
		".###gyyyygo##........",
		"....######...........",
	],
	"bell": [
		"......y.......y......",
		"......#y##.##y#......",
		"......#ggyyygg#......",
		".....##oogogoo##.....",
		"...##gyyyyyyyyyyg##..",
		"..#oggggggYgggggggo#.",
		"..#gsooooywyoooosog#.",
		"..#yoovvgywygvvooy#..",
		"..#gsvbvogygovbvsg#..",
		"..#gsbbr#ogo#rbbsg#..",
		"..#godbrb###brbdog#..",
		".#ysgoooogygoooogsy#.",
		".#goggyyygwgyyyggog#.",
		"#ygoggooogggoooggogy#",
		"#ogYYYYYYYYYYYYYYYgo#",
		"#gyyyyyyyyyyyyyyyyyg#",
		".#ggggggggggggggggg#.",
		"..#######ygy#######..",
		".........###.........",
	],
}
# Soles are x/lift pairs. A heavy, short stride at the default 45 px/s.
const WALK := [
	Vector4i(-8, 0, 8, 0), Vector4i(-7, 2, 7, 0),
	Vector4i(-4, 4, 5, 0), Vector4i(-2, 2, 3, 0),
	Vector4i(-2, 0, 2, 0), Vector4i(-4, 0, 3, 2),
	Vector4i(-5, 0, 5, 4), Vector4i(-7, 0, 7, 2),
]
# Weapon frames use grip x, grip y, degrees from the forward horizontal.
const GRIP := Vector3(13, -13, -53)
const SWEEP := [
	Vector3(16, -14, -18), Vector3(16, -14, -10),
	Vector3(15, -14, -4), Vector3(14, -13, 0),
	Vector3(13, -13, 4), Vector3(12, -13, 5), Vector3(11, -13, 5),
]
@onready var actor: Warden = get_parent()
var _art: Dictionary
var _style := -1
var _crest: Texture2D
var _head: Texture2D
var _metal: Color
var _rim: Color
var _tide_art: TideArt


func _ready() -> void:
	if _style < 0:
		set_variant(Livery.GATE)


func set_variant(id: int) -> void:
	if id >= Warden.Pattern.Style.ROOK and id <= Warden.Pattern.Style.ADMIRAL:
		if _tide_art == null:
			_tide_art = TideArt.new()
		_style = id
		queue_redraw()
		return
	if id == _style or id < 0 or id >= TRIMS.size():
		return
	_style = id
	var palette := PALETTE.merged(TRIMS[id], true)
	_art = Cels.bake(ART, palette)
	_crest = [_art.horns, _art.wings, _art.crown][id]
	_head = [_art.axe, _art.glaive, _art.bell][id]
	_metal = Color.hex((palette.o << 8) | 255)
	_rim = Color.hex((palette.y << 8) | 255)
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func box(x: int, y: int, w: int, h: int, col: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(col))


func _seal(progress: float) -> void:
	var at := Vector2(0, -58 if actor.keeper else -54)
	var tone := Rune.VIOLET if actor.technique.pillar() else Color("ff6950")
	var ink := Rune.SUN if actor.gold() else tone
	var radius := 10 + roundi((1.0 - progress) * 10)
	draw_arc(at, radius, -PI / 2, TAU * progress - PI / 2, 42, ink, 1)
	Rune.seal(self, at, actor.technique, ink)
	if actor.gold():
		draw_arc(at, 11, 0, TAU, 40, Rune.LIGHT, 2)
		for edge in [-1, 1]:
			Rune.star(self, at + Vector2(edge * 15, 0), 4, Rune.SUN)
			box(edge * 23 - 4, int(at.y), 9, 1, "fff2a0")


func _warning() -> void:
	if actor.state not in [Warden.Mode.TELL, Warden.Mode.LUNGE]:
		return
	var f := actor.frame
	var charging := actor.state == Warden.Mode.TELL
	var k := clampf(float(f) / actor.technique.tell_ticks, 0, 1) if charging else 1.0
	var zone := actor.danger()
	zone.position -= actor.position
	if charging:
		_seal(k)
	if actor.technique.pillar():
		if charging:
			Pillar.mark(self, zone, k, actor.gold())
		else:
			Pillar.burst(self, zone, f)
		return
	var dir := actor.facing
	var radial := actor.technique.radial()
	var x := roundi(zone.position.x)
	var w := int(zone.size.x)
	var fill := roundi(w * k)
	box(x, -2, w, 3, "9c283a")
	var left := (x if dir > 0 else x + w - fill)
	if radial:
		left = x + int((w - fill) * 0.5)
		box(x, -6, 2, 7, "ffe793")
	box(left, -2, fill, 2, "ffeb84" if actor.gold() else "ff8331")
	box(x if dir < 0 and not radial else x + w - 2, -6, 2, 7, "ffe793")
	for i in range(5, w, 8):
		box(x + i, -4, 2, 1, "f55640")
	if actor.gold():
		box(x, -3, w, 1, "fff7bc")
	elif not charging and radial:
		for i in range(3, w, 7):
			var h := maxi(1, 15 - (i * 11 % 7) - f * 2)
			box(x + i, -h, 3, h, "fa4f23")
			box(x + i, -h, 1, h, "ffe391")


func _anticipation() -> float:
	return clampf((actor.frame + 1.0) / maxf(1.0, actor.technique.tell_ticks * 0.48), 0.0, 1.0)


func _recover() -> float:
	return smoothstep(0.17, 0.92, float(actor.frame) / maxi(1, actor.rest_ticks()))


func _retreating() -> bool:
	return actor.state == Warden.Mode.CHASE and actor.pattern != null and actor.pattern.retreating


func _stride() -> Vector4i:
	if _retreating():
		return WALK[posmod(-actor.frame, WALK.size())]
	return WALK[(actor.frame / 3) % WALK.size()]


func _neck() -> Vector2:
	var f := actor.frame
	match actor.state:
		Warden.Mode.CHASE:
			var feet := _stride()
			return Vector2(-2 if _retreating() else 1, 1 - (feet.y + feet.w) * 0.5)
		Warden.Mode.TELL:
			if actor.technique.pillar():
				return Vector2(-1, -2) * _anticipation()
			var target := Vector2(0, -1) if actor.technique.radial() else Vector2(-4, 3)
			return target * _anticipation() + Vector2(0, 1 if actor.gold() else 0)
		Warden.Mode.LUNGE:
			if actor.technique.pillar():
				return Vector2(2, 3)
			return Vector2(3, 5) if actor.technique.radial() else Vector2(6, 2 if f < 2 else 4)
		Warden.Mode.CROWN:
			return Vector2(-1, 4 if f < 10 else -2)
		Warden.Mode.REST:
			return Vector2(4, 4) * (1.0 - _recover())
		Warden.Mode.STUN:
			return Vector2(-5, -1) if f < 5 else Vector2(-2, 3)
		Warden.Mode.DEAD:
			return Vector2(-4, mini(10, f))
	return Vector2(0, roundi(0.8 * sin(f * 0.08)))


func _remaining_reach() -> float:
	# The danger zone stays anchored while the Warden steps into the sweep.
	var zone := actor.danger()
	return zone.end.x - actor.position.x if actor.facing > 0 else actor.position.x - zone.position.x


func _weapon(shift: int) -> Vector3:
	if _retreating():
		return Vector3(10, -16 + shift, -35)
	var f := actor.frame
	var quake := actor.technique.radial()
	match actor.state:
		Warden.Mode.TELL:
			if actor.technique.pillar():
				return GRIP.lerp(Vector3(14, -26, -6), _anticipation())
			# A sweep chambers behind the mask. A quake lifts vertically in front.
			var ready := Vector3(17, -24, -73) if quake else Vector3(-13, -19, -129)
			var raised := GRIP.lerp(ready, _anticipation())
			if actor.gold():
				raised += Vector3(1, -2, -3)
			return raised
		Warden.Mode.LUNGE:
			if quake or actor.technique.pillar():
				return Vector3(11, -12, 1)
			var pose: Vector3 = SWEEP[mini(f, SWEEP.size() - 1)]
			pose.x = minf(pose.x, _remaining_reach() - 26.0)
			return pose
		Warden.Mode.REST:
			return Vector3(11, -12, 1).lerp(GRIP, _recover())
		Warden.Mode.STUN, Warden.Mode.DEAD, Warden.Mode.CROWN:
			return Vector3(8, -12, -2)
	return GRIP + Vector3(0, shift, shift * 1.5)


func _draw_weapon(grip: Vector3, ink: Color) -> void:
	var p := Vector2(grip.x, grip.y).round()
	var angle := deg_to_rad(grip.z)
	var towards := Vector2.from_angle(angle)
	var end := (p + towards * 16).round()
	var haft := (p - towards * 8).round()
	var face := Vector2(actor.facing, 1)
	draw_line(haft, end, Color("170f24") * ink, 5)
	draw_line(haft, end, _metal * ink, 3)
	draw_line(haft, end, _rim * ink, 1)
	draw_rect(Rect2(haft - Vector2(1, 1), Vector2(3, 3)), _rim * ink)
	draw_set_transform(end * face, actor.facing * angle, face)
	draw_texture(_head, Vector2(-10, -7), ink)
	if actor.armored():
		draw_line(Vector2(-8, 8), Vector2(7, 8), Rune.LIGHT, 2)
	if actor.gold():
		Rune.star(self, Vector2(0, 7), 7, Rune.LIGHT)
	elif actor.pattern != null and actor.pattern.link_ready:
		# Twin embers on the weapon give advance notice of the elite follow-up.
		for side in [-1, 1]:
			Rune.star(self, Vector2(side * 6, 7), 3, Color("ff7044"))
	draw_set_transform(Vector2.ZERO, 0, face)
	draw_texture(_art.fist, p + Vector2(-4, -3), ink)


func _eclipse(progress: float) -> void:
	var center := Vector2(0, -24)
	var radius := roundi(21 * progress)
	if radius < 2:
		return
	draw_circle(center, radius, Color("3a164c78"))
	draw_arc(center, radius, -PI, 0.0, 48, Color("e098ffb0"), 1)
	for i in 9:
		var angle := -PI + (i + 0.5) * PI / 9.0
		var n := Vector2.from_angle(angle)
		var point := center + n * radius
		draw_line(point.round(), (point + n * (3 + (i % 2) * 3)).round(), Rune.VIOLET, 1)
	if actor.state == Warden.Mode.CROWN:
		for i in 13:
			var n := Vector2.from_angle(TAU * i / 13.0)
			var reach := 10 + actor.frame * 1.25 + (i * 11) % 8
			var p := center + n * reach
			if p.y < -4:
				Rune.star(self, p, 1 + i % 3, Color(Rune.VIOLET, 1.0 - actor.frame / 40.0))


func _crown(head: Vector2, progress: float, ink: Color) -> void:
	var gap := roundi(progress * 3)
	var at := head + Vector2(-13, -42 - gap)
	draw_texture_rect_region(_crest, Rect2(at - Vector2(gap, 0), Vector2(13, 12)), Rect2(0, 0, 13, 12), ink)
	draw_texture_rect_region(_crest, Rect2(at + Vector2(14 + gap, 0), Vector2(13, 12)), Rect2(14, 0, 13, 12), ink)
	Rune.star(self, head + Vector2(0, -39 - gap), gap + 1, Rune.VIOLET)


func _draw() -> void:
	if actor.tide != null and _tide_art != null:
		_tide_art.render(self, actor)
		return
	var mode := actor.state
	var f := actor.frame
	var dead := mode == Warden.Mode.DEAD
	if actor.technique == null or (dead and f > 13):
		return
	var crown := 0.0
	if actor.phase == 2 and not dead:
		crown = smoothstep(0.0, 24.0, f) if mode == Warden.Mode.CROWN else 1.0
		_eclipse(crown)
	_warning()
	draw_set_transform(Vector2.ZERO, 0, Vector2(actor.facing, 1))
	var head := _neck().round()
	var body := (head * 0.6).round()
	var grip := _weapon(int(head.y))
	var hand := Vector2(grip.x, grip.y).round()
	var ink := Color(6, 4, 3) if actor.flash > 0 else Color.WHITE
	if dead:
		ink.a = clampf((14.0 - f) / 9.0, 0.0, 1.0)
	var slope := 0.17
	var feet := Vector4i(-6, 0, 5, 0)
	if mode == Warden.Mode.CHASE:
		feet = _stride()
		slope = 0.12 if _retreating() else -0.08
	elif mode == Warden.Mode.CROWN:
		slope = -0.28
	elif mode == Warden.Mode.LUNGE and not actor.technique.pillar():
		slope = -0.26
		feet = Vector4i(-7, 0, 8, 0)
		var quake := actor.technique.radial()
		var radius := 24.0 if quake else _remaining_reach() - hand.x
		var start := -1.36 if quake else -2.15
		Blade.ribbon(self, hand, radius, start + f * 0.18, deg_to_rad(grip.z), Color("ff572d"), 11)
	elif mode == Warden.Mode.TELL:
		feet = Vector4i(-7, 0, 7, 0)
		slope = -0.08 if actor.technique.radial() else -0.16
	Cels.mantle(self, _art.cloak, body + Vector2(-4, -24), f * 0.14, slope, ink)
	draw_texture(_art.boot, Vector2(feet.x - 5, -10 - feet.y), ink.darkened(0.24))
	draw_texture(_art.boot, Vector2(feet.z - 5, -10 - feet.w), ink)
	var shoulder := body + Vector2(7 if hand.x >= 0 else -7, -21)
	draw_line(shoulder, hand, Color("160e25") * ink, 8)
	draw_line(shoulder, hand, Color("705374") * ink, 5)
	draw_texture(_art.mail, body + Vector2(-10, -24), ink)
	var brace := body + Vector2(-10, -13)
	if mode == Warden.Mode.LUNGE:
		brace += Vector2(-3, -2)
	elif mode == Warden.Mode.TELL:
		brace += Vector2(3, -1)
	draw_texture(_art.fist, brace + Vector2(-4, -3), ink)
	draw_texture(_art.paw, body + Vector2(-16, -25), ink)
	draw_texture(_art.mask, head + Vector2(-9, -36), ink)
	var height := 42 if _style == Livery.BELL else 39
	if crown > 0.0:
		_crown(head, crown, ink)
	else:
		draw_texture(_crest, head + Vector2(-13, -height), ink)
	_draw_weapon(grip, ink)
	if actor.pattern != null and not dead:
		if actor.pattern.elite and not actor.keeper:
			draw_texture(_art.badge, head + Vector2(-4, -39), ink)
		if actor.pattern.plate:
			draw_texture(_art.plate, body + Vector2(-4, -17), Color("adfcff"))
