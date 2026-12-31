extends RefCounted
## Independent silhouettes. The M4 steel mask and axe never appear in tide fights.
const Warden = preload("res://actors/warden/warden.gd")
const Cels = preload("res://art/actor_pixels.gd")
const Art = preload("res://actors/warden/tide_cels.gd")
const Fx = preload("res://actors/warden/tide_fx.gd")
const Rune = preload("res://art/resonance.gd")
const Mode = Warden.Mode
const Style = Warden.Pattern.Style
const STEP := [0, 2, 3, 1, 0, -2, -3, -1]
var _art := Art.bake()


func render(c: Node2D, w: Warden) -> void:
	var f := w.frame
	if w.state == Mode.DEAD and f > 13:
		return
	var ink := Color(5.5, 4.5, 3.5) if w.flash > 0 else Color.WHITE
	if w.state == Mode.DEAD:
		ink.a = clampf(float(14 - f) / 11.0, 0, 1)
	if w.state == Mode.CROWN:
		Fx.crossing(c, w)
	if w.state == Mode.LUNGE:
		Fx.warn(c, w)
	var airborne := w.airborne()
	var at := Vector2(0, -w.tide.lift if airborne else 0)
	var dir := w.facing
	if w.tide.reversed and w.state in [Mode.TELL, Mode.LUNGE, Mode.REST]:
		dir = -dir
	c.draw_set_transform(at, 0, Vector2(dir, 1))
	var step: int = STEP[(f / 2) % 8] if w.state == Mode.CHASE else 0
	var posture := Vector2(0, roundi(sin(f * 0.15)))
	match w.state:
		Mode.STUN: posture = Vector2(-4, -1) if f < 5 else Vector2(-2, 2)
		Mode.TELL:
			posture = Vector2(-3, 2) if w.technique.skim() else Vector2(0, -1 if airborne else 4)
		Mode.LUNGE: posture = Vector2(3, 1 if w.technique.skim() else 3)
		Mode.DEAD: posture = Vector2(0, mini(f, 6))
	match w.pattern.style:
		Style.ROOK: _rook(c, w, posture, step, ink)
		Style.HOUND: _hound(c, w, posture, step, ink)
		Style.ADMIRAL: _admiral(c, w, posture, ink)
	if w.state == Mode.DEAD:
		return
	if w.pattern.elite and not w.is_boss():
		Rune.star(c, posture + Vector2(-6, -18), 3, Rune.SUN)
	if w.pattern.plate:
		var s := posture + Vector2(5, -11)
		c.draw_circle(s, 5, Fx.INK)
		c.draw_arc(s, 4, 0, TAU, 14, Rune.ICE, 1)
		Rune.star(c, s, 2, Fx.FOAM)
	if w.pattern.link_ready:
		for side in [-1, 1]:
			Rune.star(c, Vector2(side * 9, -36), 3, Fx.EMBER)
	c.draw_set_transform(Vector2.ZERO)
	if w.state == Mode.TELL:
		Fx.warn(c, w)
	elif w.tide.wake and w.state in [Mode.REST, Mode.CHASE]:
		Fx.wake(c, w)


func _rook(c: Node2D, w: Warden, p: Vector2, step: int, ink: Color) -> void:
	var flap := w.airborne() or w.state == Mode.LUNGE or (w.state == Mode.TELL and w.frame >= 8)
	var mantle: Texture2D = _art.spread if flap else _art.wing
	var origin := Vector2(-3, -35) if flap else Vector2(-3, -21)
	Cels.mantle(c, mantle, origin + p, w.frame * 0.21, -0.08 if flap else 0.0, ink)
	for side in [-1, 1]:
		var high := 3 if w.airborne() else maxi(0, side * step)
		var boot := Vector2(side * (4 + step) - 3, -7 - high)
		c.draw_texture(_art.talon, boot, ink.darkened(0.20) if side < 0 else ink)
	c.draw_texture(_art.coat, p + Vector2(-8, -19), ink)
	c.draw_texture(_art.rook, p + Vector2(-9, -35), ink)
	var wrist := p + Vector2(8, -11)
	c.draw_line(p + Vector2(1, -15), wrist, Fx.INK * ink, 5)
	c.draw_line(p + Vector2(1, -15), wrist, Color("287786") * ink, 3)
	c.draw_rect(Rect2(wrist - Vector2(2, 2), Vector2(4, 4)), Rune.SUN * ink)
	if w.state not in [Mode.LUNGE, Mode.TELL, Mode.DEAD]:
		Fx.disc(c, wrist + Vector2(6, 0), w.frame * 0.08, 6, Fx.BLUE)


func _hound(c: Node2D, w: Warden, p: Vector2, step: int, ink: Color) -> void:
	var crouch := w.state in [Mode.TELL, Mode.LUNGE] and not w.airborne()
	var body := p + Vector2(-3, -2)
	var joint := body + Vector2(-10, -12)
	for i in 7:
		var tail := Vector2(-2 * i - 12, -12 - roundi(0.31 * i * i + 2 * sin(i * 0.5 + w.frame * 0.17)))
		var tip := body + tail
		c.draw_line(joint, tip, Fx.INK * ink, 5)
		c.draw_line(joint, tip, (Fx.EMBER if i == 6 else Color("be723d")) * ink, 2)
		joint = tip
	for side in [-1, 1]:
		var lift := 3 if w.airborne() else maxi(0, -side * step)
		var foot := Vector2(side * (9 + step) - 5, -8 - lift)
		c.draw_texture(_art.paw, foot, ink)
		c.draw_texture(_art.paw, Vector2(4 * side - 5, -9 - maxi(0, side * step)), ink.darkened(0.35))
	c.draw_texture(_art.shell, body + Vector2(-13, -19), ink)
	var hook := body + Vector2(-6, -28 if crouch else -31)
	for i in 7:
		var link := body + Vector2(-10 + i * 2, -13 + roundi(3.0 * sin(i * 0.6)))
		c.draw_rect(Rect2(link, Vector2(3, 3)), Fx.INK * ink)
		c.draw_rect(Rect2(link, Vector2(2, 1)), Rune.SUN * ink)
	c.draw_texture(_art.anchor, hook + Vector2(-9, 0), ink)
	var head := body + Vector2(4 + (3 if crouch else 0), -20 if crouch else -22)
	c.draw_texture(_art.hound, head, ink)
	if w.state == Mode.TELL and w.technique.crash():
		for i in 4:
			var n := (i * 5 + w.frame) % 13
			var pos := head + Vector2(14 + i * 2, 13 - n)
			c.draw_rect(Rect2(pos, Vector2(1, 2)), Rune.SUN if i == 2 else Fx.EMBER)


func _admiral(c: Node2D, w: Warden, p: Vector2, ink: Color) -> void:
	var f := w.frame
	var raging := w.phase == 2
	var high := w.airborne()
	var rise := Vector2(0, -3 if raging else -1)
	var mast := p + Vector2(-10, -46) + rise
	for side in [-1, 1]:
		var post := p + Vector2(side * 15, -19)
		var end := post + Vector2(side * 6, -17 if raging else -12)
		c.draw_line(post, end, Fx.INK * ink, 4)
		c.draw_line(post, end, Color("f19943") * ink, 2)
		for i in 4:
			var point := end + Vector2(side * (1 + i), -i * 2 + roundi(1.0 + sin(f * 0.35 + i)))
			c.draw_circle(point, 3 if i < 2 else 2, (Fx.BLUE if raging else Fx.EMBER) * ink)
		Rune.star(c, end + Vector2(0, -4), 2, Fx.FOAM * ink)
	c.draw_line(mast + Vector2(-3, 1), p + Vector2(-5, -9), Fx.INK * ink, 4)
	Cels.mantle(c, _art.sail, mast, f * 0.15, -0.18 if high else 0.04, ink)
	if raging:
		var ghost := p + Vector2(12, -47 + roundi(2 * sin(f * 0.22)))
		c.draw_texture(_art.spirit, ghost, ink)
		var eye := p + Vector2(0, -24)
		c.draw_arc(eye, 22, 0, TAU, 46, Color("30b8d4aa") * ink, 1)
		for i in 8:
			var a := i * TAU / 8 + f * 0.024
			var v := Vector2.from_angle(a)
			c.draw_line(eye + v * 18, eye + v * 23, Rune.ICE * ink, 1)
	var hull := p + Vector2(-16, -23) + rise
	c.draw_texture(_art.collar, p + Vector2(-12, -30) + rise, ink)
	c.draw_texture(_art.hull, hull, ink)
	var hood := p + Vector2(-10, -42) + rise
	c.draw_texture(_art.admiral, hood, ink)
	if raging:
		Rune.star(c, hood + Vector2(11, 7), 4, Rune.ICE * ink)
	if w.state != Mode.DEAD:
		var anchor := p + Vector2(10, -28 if high else -24)
		c.draw_texture(_art.anchor, anchor, ink)
		for i in range(-3, 4):
			var base := Vector2(i * 5, -2 - roundi(sin(f * 0.23 + i * 1.6)))
			var peak := base + Vector2(3, -2 - abs(i))
			c.draw_line(base, peak, Fx.BLUE if raging else Color("3986a0"), 2)
			c.draw_rect(Rect2(peak, Vector2(2, 1)), Fx.FOAM)
