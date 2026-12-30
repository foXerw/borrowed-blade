extends Node2D
## Deterministic order: accept commands, move both fighters, resolve contacts, present.
const Fighter = preload("res://combat/swordsman.gd")
const Rules = preload("res://combat/rules.gd")
const Warden = preload("res://actors/warden/warden.gd")
const START := Vector2(91, 139)
const POST := Vector2(227, 139)

@export var rules: Rules
@onready var hero := $Player
@onready var foe: Warden = $Warden
@onready var hud := $Interface/HUD
@onready var fx := $Impact
@onready var sound := $Sound
var fighter: Fighter
var freeze := 0
var streak := 0
var streak_left := 0
var total := 0
var spar_ticks := 0
var wins := 0
var paused := false
var shake := 1
var debug := false


func _ready() -> void:
	fighter = Fighter.new(hero, rules)
	fighter.swoosh.connect(_swing)
	fighter.afterimage.connect(fx.echo)
	fighter.dashed.connect(sound.play.bind("dash"))
	fighter.dashed.connect(_footfall.bind(8))
	hero.jumped.connect(_footfall.bind(4))
	hero.landed.connect(_landed)
	foe.warn.connect(sound.play.bind("warn"))
	foe.swing.connect(sound.play.bind("swipe", 0.65))
	$Court.hero = hero
	$Court.foe = foe
	hud.setup(self)
	restart()


func _swing(index: int) -> void:
	sound.play("swipe", [1.12, 1.38, 0.74][index])


func _footfall(count: int) -> void:
	if hero.position.y > 137:
		fx.dust(hero.position, count)


func _landed(speed: float) -> void:
	_footfall(9 if speed > 180 else 5)


func restart(reset_count := true) -> void:
	paused = false
	fighter.reset(START)
	if reset_count:
		wins = 0
	foe.reset(rules, POST, true)
	foe.show()
	freeze = 0
	streak = 0
	streak_left = 0
	total = 0
	spar_ticks = 0
	fx.clear()
	sound.stop()
	$Camera.offset = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and fighter != null and is_node_ready():
		set_paused(true)


func set_paused(value: bool) -> void:
	paused = value
	fighter.clear_inputs()
	if paused:
		sound.stop()
		$Camera.offset = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if fighter == null or hud.handle(event) or paused:
		return
	if event.is_action_pressed(&"restart"):
		restart()
		return
	if fighter.mode == Fighter.Mode.DOWN or foe.state == Warden.Mode.DEAD:
		return
	for action in [&"slash", &"evade", &"jump"]:
		if event.is_action_pressed(action):
			fighter.press(action)


func _physics_process(dt: float) -> void:
	hud.queue_redraw()
	if paused:
		return
	$Camera.offset = fx.step(dt, shake)
	if foe.state != Warden.Mode.WATCH and foe.state != Warden.Mode.DEAD and fighter.mode != Fighter.Mode.DOWN:
		spar_ticks += 1
	if freeze > 0:
		freeze -= 1
		return
	var axis := Input.get_axis(&"move_left", &"move_right")
	if foe.state == Warden.Mode.WATCH and (axis or fighter.slash_queue or fighter.dash_queue or fighter.jump_queue):
		foe.enter(Warden.Mode.CHASE)
	fighter.step(dt, axis, Input.is_action_pressed(&"jump"), foe.position.x)
	if fighter.mode == Fighter.Mode.DOWN:
		if fighter.frame >= 90:
			restart(false)
		return
	foe.step(dt, hero.position)
	if foe.state == Warden.Mode.DEAD:
		if foe.frame == 12:
			fx.burst(foe.position - Vector2(0, 15), -foe.facing, 0, 2)
			sound.play("break")
			foe.hide()
		if foe.frame >= 100:
			restart(false)
		return
	if streak_left > 0:
		streak_left -= 1
	else:
		streak = 0
	_separate()
	_resolve()


func _separate() -> void:
	if fighter.mode == Fighter.Mode.DASH or hero.position.y < 118:
		return
	var dx: float = hero.position.x - foe.position.x
	if absf(dx) < 15 and foe.state != Warden.Mode.LUNGE:
		var side := 1 if dx >= 0 else -1
		hero.position.x = clampf(foe.position.x + side * 15, 15, 305)
		foe.position.x = hero.position.x - side * 15


func _resolve() -> void:
	var box := fighter.hit_box()
	if not fighter.connected and box.has_area() and box.intersects(foe.hurt_box()):
		fighter.connected = true
		var amount := foe.take_hit(fighter.move, hero.facing)
		freeze = fighter.move.freeze
		streak += 1
		streak_left = 48
		total += amount
		var at := foe.position - Vector2(hero.facing * 7, 14)
		fx.burst(at, hero.facing, amount, fighter.index)
		sound.play("heavy" if fighter.index == 2 else "strike", 1.16 if fighter.index == 1 else 1.0)
		if foe.health == 0:
			wins += 1
			fighter.clear_inputs()
			return
	if foe.state != Warden.Mode.LUNGE or foe.spent or not foe.hit_box().intersects(fighter.hurt_box()):
		return
	if fighter.invulnerable():
		return
	foe.spent = true
	fighter.take_hit(foe.facing)
	freeze = maxi(freeze, 4)
	streak = 0
	streak_left = 0
	fx.burst(hero.position - Vector2(0, 15), foe.facing, rules.foe_damage, 1, true)
	sound.play("hurt")


func dps() -> int:
	return roundi(total * 60.0 / maxi(1, spar_ticks))
