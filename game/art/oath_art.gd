extends RefCounted
## Local-space action cues. Clocked by combat frames, including pause and hitstop.
const Blade = preload("res://art/blade.gd")
const Rune = preload("res://art/resonance.gd")
const GALE := Color("9affbf")
const BRASS := Color("ffc258")
const SPENT := Color("70799a")


static func gale(c: Node2D, tick: int) -> void:
	# The paired wakes mark the window for a draw cut.
	for i in 2:
		var x := -11 - i * 6 - tick % 3
		var y := -4 - i * 4
		c.draw_rect(Rect2(x - 8, y, 9, 1), GALE)
		c.draw_rect(Rect2(x, y - 1, 3, 1), Rune.LIGHT)
		c.draw_rect(Rect2(x + 2, y - 2, 2, 1), GALE)


static func draw_cut(c: Node2D, tick: int, move: Resource) -> void:
	var age: int = tick - move.windup
	if age < 0:
		Rune.star(c, Vector2(7, -9), 2 + tick, GALE)
	elif age < move.active + 3:
		for i in 5:
			var p := Vector2(5 + i * 4 + age, -3 - age * (1 + i % 2))
			c.draw_line(p, p + Vector2(3, -2), Color(GALE, 1.0 - age * 0.12), 1)


static func brace(c: Node2D, ready: bool, caught: bool) -> void:
	var tone := Rune.LIGHT if caught else (BRASS if ready else SPENT)
	var pivot := Vector2(5, -8)
	var angle := -1.26 if ready or caught else -0.42
	Blade.sword(c, pivot, angle, 21 if ready or caught else 9, tone)
	if not ready and not caught:
		return
	# Two sides of a bell-shaped guard frame the planted knight.
	for side in [-1, 1]:
		var p := Vector2(0, -31)
		for v: Vector2 in [Vector2(10, -27), Vector2(13, -21), Vector2(14, -10), Vector2(17, -6)]:
			var q := Vector2(side * v.x, v.y)
			c.draw_line(p, q, Color(tone, 0.84), 1)
			p = q
		c.draw_rect(Rect2(p.x - 3, p.y, 7, 1), tone)
		Rune.star(c, Vector2(side * 14, -19), 4 if caught else 2, Rune.ICE if caught else BRASS)
	if caught:
		Rune.star(c, Vector2(10, -27), 6, Rune.LIGHT)
