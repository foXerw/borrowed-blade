extends Node2D
## Deterministic order: accept commands, move both fighters, resolve contacts, present.
const Fighter = preload("res://combat/swordsman.gd")
const Rules = preload("res://combat/rules.gd")
const Warden = preload("res://actors/warden/warden.gd")
const EchoMove = preload("res://combat/echo_move.gd")
const Encounter = preload("res://run/encounter.gd")
signal settled(victory: bool)
signal finished
var encounter: Encounter
const START := Vector2(91, 139)
const POST := Vector2(227, 139)

@export var rules: Rules
var theme_index := 0
static var next_theme := -1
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
var assist := true
var focus := 0
var _guide_phase := 0
var message: StringName
var message_ticks := 0
var captures := 0
var counters := 0
var perfects := 0
var last_move := &""
var finishers := 0
var injuries := 0
const TideField = preload("res://art/tide_region.gd")
var field: TideField
var surges := 0


func _ready() -> void:
	if encounter:
		rules = encounter.prepare(rules)
		theme_index = encounter.spec.region
	if next_theme >= 0:
		theme_index = next_theme
		next_theme = -1
	fighter = Fighter.new(hero, rules)
	fighter.swoosh.connect(_swing)
	fighter.released.connect(_wind_counter)
	fighter.unleashed.connect(_release_counter)
	fighter.afterimage.connect(fx.echo)
	fighter.dashed.connect(sound.play.bind("dash"))
	fighter.dashed.connect(_footfall.bind(8))
	hero.jumped.connect(_footfall.bind(4))
	hero.landed.connect(_landed)
	foe.warn.connect(sound.play.bind("warn"))
	foe.swing.connect(_warden_swing)
	foe.phase_changed.connect(_crowning)
	$Court.hero = hero
	$Court.foe = foe
	if encounter and encounter.spec.get("tide",false):
		$Court.set_tide_region(theme_index)
		field = TideField.new()
		add_child(field)
		move_child(field,1)
		field.charged.connect(_charged)
		encounter.charms.weave.pulse.connect(_weave)
	elif theme_index != 0:
		$Court.set_theme_index(theme_index)
		foe.get_node("Art").set_variant([0, 0, 1, 2][theme_index])
	hud.setup(self)
	restart()


func _charged() -> void:
	sound.play("tide",1.4)
	fx.dust(hero.position,8)


func _weave(family: int) -> void:
	hud.weave_flash = 27
	hud.weave_family = family
	sound.play("tide",0.95+family*0.11)


func _swing(index: int) -> void:
	sound.play("swipe", [1.12, 1.38, 0.74][index])


func _warden_swing() -> void:
	if foe.technique.skim():
		sound.play("skim",0.91)
	elif foe.technique.crash():
		sound.play("anchor",0.82)
		fx.dust(Vector2(foe.danger().get_center().x,139),20)
	elif foe.technique.pillar():
		sound.play("bell", 0.96)
		fx.dust(Vector2(foe.danger().get_center().x,139),18)
	elif foe.technique.radial():
		sound.play("heavy", 0.72)
		fx.dust(foe.position, 18)
	else:
		sound.play("swipe", 0.65)


func _crowning() -> void:
	sound.play("bell",0.62)
	fx.dust(foe.position,24)
	focus = 0


func _wind_counter(skill: EchoMove) -> void:
	focus = 0
	last_move = skill.label()
	_notice(&"CASTING", 29)
	sound.play("release", 0.83 if skill.radial() else 1.1)


func _release_counter(skill: EchoMove) -> void:
	fx.dust(hero.position, 16)
	if skill.skim():
		sound.play("skim",1.33)
	elif skill.crash():
		sound.play("anchor",1.1)
	elif skill.pillar():
		sound.play("bell",1.36)
	elif skill.radial():
		sound.play("heavy", 0.76)
	else:
		sound.play("swipe", 0.85)


func _notice(key: StringName, ticks: int) -> void:
	message = key
	message_ticks = ticks


func request_counter() -> void:
	if fighter.health == 0 or foe.health == 0:
		return
	if fighter.stored != null:
		fighter.press(&"counter")
	elif fighter.mode != Fighter.Mode.CAST and fighter.health > 0 and foe.health > 0:
		_notice(&"NO_MOVE", 40)


func cycle_drill() -> void:
	if encounter:
		return
	foe.drill = (foe.drill + 1) % Warden.Drill.size()
	restart()
	_notice([&"ALTERNATE", &"RUSH", &"QUAKE"][foe.drill], 60)


func _footfall(count: int) -> void:
	if hero.position.y > 137:
		fx.dust(hero.position, count)


func _landed(speed: float) -> void:
	_footfall(9 if speed > 180 else 5)


func restart(reset_count := true) -> void:
	paused = false
	fighter.reset(START)
	finishers = 0
	injuries = 0
	surges = 0
	if field:
		field.setup(theme_index)
		hud.weave_flash = 0
	if reset_count:
		wins = 0
		captures = 0
		counters = 0
		perfects = 0
	foe.reset(rules, POST, true)
	if encounter:
		encounter.start(fighter,foe)
	foe.show()
	freeze = 0
	focus = 0
	_guide_phase = 0
	message_ticks = 0
	message = &""
	last_move = &""
	streak = 0
	streak_left = 0
	total = 0
	spar_ticks = 0
	fx.clear()
	$Resonance.reset()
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
	if not encounter and event.is_action_pressed(&"restart"):
		restart()
		return
	if event.is_action_pressed(&"drill"):
		cycle_drill()
		return
	if fighter.mode == Fighter.Mode.DOWN or foe.state == Warden.Mode.DEAD:
		return
	if event.is_action_pressed(&"counter"):
		request_counter()
		return
	for action in [&"slash", &"evade", &"jump"]:
		if event.is_action_pressed(action):
			fighter.press(action)


func _hold_tick() -> bool:
	# Slow only the combat clock. Input, particles, interface and audio stay live.
	if freeze > 0:
		freeze -= 1
		return true
	if focus > 0:
		if fighter.counter_queue:
			focus = 0
		else:
			focus -= 1
			return focus % 3 != 0
	if assist and foe.gold():
		_guide_phase = (_guide_phase + 1) % 3
		return _guide_phase != 0
	_guide_phase = 0
	return false


func _physics_process(dt: float) -> void:
	hud.queue_redraw()
	if paused:
		return
	$Camera.offset = fx.step(dt, shake)
	$Resonance.step()
	if foe.state != Warden.Mode.WATCH and foe.state != Warden.Mode.DEAD and fighter.mode != Fighter.Mode.DOWN:
		spar_ticks += 1
	message_ticks = maxi(0, message_ticks - 1)
	if _hold_tick():
		return
	var axis := Input.get_axis(&"move_left", &"move_right")
	if foe.state == Warden.Mode.WATCH and (axis or fighter.slash_queue or fighter.dash_queue or fighter.jump_queue or fighter.counter_queue):
		foe.enter(Warden.Mode.CHASE)
	if encounter and foe.state == Warden.Mode.DEAD:
		# Keep the secured imprint untouched throughout the victory animation.
		fighter.clear_inputs()
	fighter.step(dt, axis, Input.is_action_pressed(&"jump"), foe.position.x)
	if fighter.mode == Fighter.Mode.DOWN:
		if fighter.frame >= 72 and encounter:
			_complete()
		elif fighter.frame >= 90:
			restart(false)
		return
	var was_gold := foe.gold()
	foe.step(dt, hero.position)
	if foe.gold() and not was_gold:
		sound.play("cue")
	if foe.state == Warden.Mode.DEAD:
		if foe.frame == 12:
			fx.burst(foe.position - Vector2(0, 15), -foe.facing, 0, 2)
			sound.play("break")
			foe.hide()
		if foe.frame >= 64 and encounter:
			_complete()
		elif foe.frame >= 100:
			restart(false)
		return
	if streak_left > 0:
		streak_left -= 1
	else:
		streak = 0
	_separate()
	if field and foe.state != Warden.Mode.WATCH:
		field.tick(hero)
	_resolve()


func _complete() -> void:
	set_physics_process(false)
	set_process_input(false)
	hud._release()
	sound.stop()
	finished.emit()


func _separate() -> void:
	if foe.airborne() or fighter.mode == Fighter.Mode.DASH or hero.position.y < 118:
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
		var counter := fighter.mode == Fighter.Mode.CAST
		var direction := 1 if foe.position.x >= hero.position.x else -1
		var before := fighter.health
		var guarded := foe.armored()
		var hit := encounter.contact(fighter) if encounter else fighter.move
		if field and field.ready_charge:
			hit = hit.duplicate(true)
			hit.damage += field.take_bonus(counter)
			surges += 1
			fx.dust(foe.position,18)
		var amount := foe.take_hit(hit, direction, counter)
		if not counter and fighter.index == 2:
			finishers += 1
		if fighter.health > before:
			hud.heal(fighter.health - before)
		freeze = fighter.move.freeze
		streak += 1
		streak_left = 48
		total += amount
		var at := foe.position - Vector2(direction * 7, 14)
		fx.burst(at, direction, amount, 3 if counter else fighter.index)
		if counter:
			counters += 1
			_notice(&"BREAK" if encounter and guarded else &"COUNTER_HIT", 32)
			sound.play("impact", 0.84 if fighter.casting.radial() else 1.0)
		else:
			sound.play("heavy" if fighter.index == 2 else "strike", 1.16 if fighter.index == 1 else 1.0)
		if foe.health == 0:
			wins += 1
			if encounter:
				encounter.charms.win(fighter)
				settled.emit(true)
			else:
				fighter.stored = null
				hero.get_node("Hero").imprint = null
			fighter.clear_inputs()
			return
	if foe.state != Warden.Mode.LUNGE or foe.spent:
		return
	var danger := foe.hit_box()
	var precise := fighter.precision_open()
	# A dash can clear the entire hit area before the first active tick.
	# Only count its original footprint on that first tick, never on a later miss.
	var escaped := precise and foe.frame == 0 and danger.intersects(fighter.dash_origin)
	if not escaped and not danger.intersects(fighter.hurt_box()):
		return
	foe.spent = true
	if precise:
		_perfect()
		return
	if fighter.invulnerable():
		if fighter.mode == Fighter.Mode.DASH:
			_notice(&"EARLY", 35)
		return
	var knockback := foe.facing
	var shield: bool = field != null and encounter.charms.weave.primed(2)
	if encounter and encounter.charms.on_hurt(fighter):
		freeze = 6
		_notice(&"PRIME2" if shield else &"R10", 58)
		sound.play("capture")
		return
	if foe.technique.radial() or foe.technique.pillar() or foe.technique.crash():
		# A player can cross behind the warden while the shockwave winds up.
		knockback = 1 if hero.position.x >= danger.get_center().x else -1
	fighter.take_hit(knockback)
	injuries += 1
	if encounter and not fighter.health:
		settled.emit(false)
	freeze = maxi(freeze, 4)
	streak = 0
	streak_left = 0
	fx.burst(hero.position - Vector2(0, 15), knockback, rules.foe_damage, 1, true)
	sound.play("hurt")


func _perfect() -> void:
	var acquired := fighter.capture(foe.technique)
	if encounter:
		encounter.charms.on_perfect(fighter, acquired)
	perfects += 1
	if acquired:
		captures += 1
		hero.get_node("Hero").imprint = fighter.stored
	_notice(&"PERFECT" if acquired else &"KEPT", 58 if acquired else 39)
	freeze = rules.capture_freeze
	focus = rules.focus_ticks
	sound.play("capture", 1.0 if acquired else 0.81)
	$Resonance.capture(hero.position, foe.position, fighter.stored, acquired)


func dps() -> int:
	return roundi(total * 60.0 / maxi(1, spar_ticks))
