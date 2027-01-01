extends RefCounted
## Both enemies can be struck. Only the leader may aim or attack. Their turns
## and movement share the arena clock, including hitstop and gold slowdown.
const Warden = preload("res://actors/warden/warden.gd")
const Mode = Warden.Mode
const Rules = preload("res://combat/rules.gd")
const PASS_TICKS := 20
const BACK_POST := Vector2(280,139)
var units: Array[Warden] = []
var lead: Warden
var reserve: Warden
var pass_in := 0
var flash := 0


func _init(first: Warden) -> void:
	var second := first.duplicate(Node.DUPLICATE_SCRIPTS) as Warden
	second.name = "Partner"
	first.get_parent().add_child(second)
	first.get_parent().move_child(second,first.get_index())
	units = [first,second]
	for actor in units:
		actor.swing.connect(_swing)


func reset(book: Rules, partner: Dictionary) -> void:
	lead = units[0]
	reserve = units[1]
	pass_in = 0
	flash = 0
	var other := book.duplicate(true) as Rules
	other.foe_hp = partner.hp
	reserve.reset(other,BACK_POST,true)
	reserve.configure(partner.style,true,partner.opening,lead.pattern.tier)
	reserve.enter(Mode.STANDBY)
	for actor in units:
		actor.show()
	_present()


func _present() -> void:
	# Keep the active actor and its attack marks in front of the reserve,
	# behind the hero. Never alter collision positions for presentation.
	if lead.get_index() < reserve.get_index():
		lead.get_parent().move_child(reserve,lead.get_index())
	lead.modulate = Color.WHITE
	reserve.modulate = Color("c3c8e0")


func _swing() -> void:
	if reserve.health == 0:
		return
	# Replace solo double strikes with a pass. Even a last-tick dodge must
	# recharge before the next gold cue, including the fastest modified rush.
	lead.pattern.link_ready = false
	var book := lead.rules
	pass_in = maxi(PASS_TICKS,book.recharge + book.perfect_ticks + 2 - book.rush.tell_ticks)


func _pass() -> void:
	var old := lead
	lead = reserve
	reserve = old
	pass_in = 0
	flash = 18
	_present()
	if old.health:
		if old.tide:
			old.tide.interrupt()
		if old.state != Mode.STUN:
			old.enter(Mode.STANDBY)
	if lead.state == Mode.STANDBY:
		lead.enter(Mode.CHASE if old.health else Mode.REST)


func knocked_out() -> void:
	pass_in = 0
	if lead.health == 0 and reserve.health > 0:
		_pass()


func step(dt: float, target: Vector2) -> void:
	flash = maxi(0,flash-1)
	if pass_in > 0:
		pass_in -= 1
		if pass_in == 0:
			_pass()
	reserve.step(dt,target)
	if reserve.state == Mode.CHASE:
		reserve.enter(Mode.STANDBY)
	if reserve.state == Mode.STANDBY and lead.state != Mode.WATCH:
		_space(dt,target.x)
	# A very short recovery at high tiers cannot start a second warning
	# while a handoff is pending.
	if pass_in > 0 and lead.state == Mode.CHASE:
		return
	lead.step(dt,target)


func _space(dt: float, hero_x: float) -> void:
	var side := 1 if reserve.position.x >= hero_x else -1
	var goal := clampf(hero_x + side * 74,25,295)
	var offset := 48 if reserve.position.x >= lead.position.x else -48
	if (goal-lead.position.x)*signi(offset) < 44:
		goal = clampf(lead.position.x + offset,25,295)
		if absf(goal - lead.position.x) < 30:
			goal = clampf(lead.position.x - offset,25,295)
	reserve.sidestepping = absf(goal-reserve.position.x) > 1
	reserve.position.x = move_toward(reserve.position.x,goal,dt*57)
	reserve.facing = 1 if hero_x > reserve.position.x else -1
