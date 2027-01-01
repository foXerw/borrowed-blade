extends "res://tests/combat.gd"
## Room selection, shared attack clock, two-body contact and one settlement.
const Journey = preload("res://run/journey.gd")
const Encounter = preload("res://run/encounter.gd")
const Voyage = preload("res://run/voyage.gd")
const Mode = Warden.Mode
const Front = preload("res://levels/front.tscn")
var outcomes: Array[bool] = []


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	Words.install(false)
	preload("res://run/bindings.gd").install("")
	_routes()
	await _practice()
	await _contacts()
	await _turns()
	await _falls()
	OS.delay_msec(120)
	print("Tag duel: %d checks / %d failures" % [checks,failures])
	quit(1 if failures else 0)


func _routes() -> void:
	var seen := {}
	for island in 3:
		for code in range(400,416):
			var run := Journey.new("",true)
			run.begin(code,1)
			run.sail(island)
			check(not run.opponent(true).has("partner"),"first room stays solo")
			run.enter(false)
			run.win(70,3,1,0)
			run.choose(-1)
			check(not run.opponent(false).has("partner"),"safe route stays solo")
			var spec := run.opponent(true)
			check(spec.style in Voyage.PAIRS[island] and spec.partner.style in Voyage.PAIRS[island] and spec.style != spec.partner.style,"island roster")
			seen[[island,spec.style]] = true
			run.enter(true)
			run.lose()
			run.retry()
			check(run.opponent(true) == spec and spec.slot == 3,"retry restores both opponents and carried skill")
			run.run.relays = 1
			check(not Journey.valid(run.profile),"reject invalid switch")
			run.run.erase("relays")
			var old := run.opponent(true)
			check(Journey.valid(run.profile) and not old.has("partner"),"M9 stays solo")
			check(old.hp == spec.hp+spec.partner.hp,"unchanged HP budget")
	check(seen.size() == 6,"both openers for all three islands")


func _practice() -> void:
	level = Front.instantiate()
	level.persist = false
	root.add_child(level)
	current_scene = level
	level.get_node("Sound").volume = 0
	await tick(4)
	for i in level.ITEMS.find("PRACTICE"):
		tap(KEY_DOWN)
	tap(KEY_ENTER)
	for i in level.ARENAS.find("RELAY"):
		tap(KEY_DOWN)
	await tick(3)
	await snapshot("m10-practice")
	tap(KEY_ENTER)
	await tick(7)
	level = current_scene
	level.sound.volume = 0
	level.set_paused(false)
	check(level.practice_pair and not level.in_adventure(),"title opens unsaved practice")
	for island in [0,1,2,0]:
		var team: Array = Voyage.PAIRS[island]
		check(level.foe.pattern.style == team[0] and level.relay.reserve.pattern.style == team[1],"practice pair")
		check(level.field.region == island and level.foe.state == Mode.WATCH,"practice field and start")
		await tick(2)
		await snapshot("m10-practice-"+str(island))
		if island == 1:
			button(JOY_BUTTON_LEFT_SHOULDER,true)
			button(JOY_BUTTON_LEFT_SHOULDER,false)
		else:
			tap(KEY_TAB)
	tap(KEY_J)
	await tick(12)
	tap(KEY_R)
	check(level.foe.state == Mode.WATCH and level.relay.reserve.health == 80,"restart resets both")
	tap(KEY_ESCAPE)
	tap(KEY_UP)
	tap(KEY_ENTER)
	await tick(6)
	check(current_scene.get_script() == preload("res://ui/front.gd"),"return to title")
	current_scene.queue_free()
	await tick(3)


func _room(island: int, first: int, kind: int, tier := 0) -> void:
	var spec := Voyage.pair(island,first,180)
	level = Duel.instantiate()
	level.assist = false
	spec.merge({"tide":true,"region":island,"stage":3,"tier":tier,"elite":true,
		"damage":12,"life":55,"items":[3,11],"slot":kind,"sigil":2,"bell":3})
	level.encounter = Encounter.new(spec)
	level.get_node("Interface/HUD").persist = false
	outcomes.clear()
	level.settled.connect(func(won: bool): outcomes.append(won))
	root.add_child(level)
	hero = level.hero
	f = level.fighter
	w = level.foe
	level.sound.volume = 0
	await tick(3)
	level.set_paused(false)


func _close() -> void:
	level.queue_free()
	await tick(3)


func _contacts() -> void:
	await _room(0,0,3)
	var back: Warden = level.relay.reserve
	level.field.ready_charge = true
	var damage := f.stored.damage
	tap(KEY_L)
	await tick(27)
	check(w.health == 90-damage-9 and back.health == 90-damage,"travelling cast hits each once")
	check(level.counters == 1 and level.streak == 1 and level.surges == 1,"one cast, combo and charge")
	check(f.health == 65 and f.stored == null and outcomes.is_empty(),"one heal and no early settlement")
	await snapshot("m10-double")
	level.restart()
	hero.position.x = 120
	w.position.x = 140
	back.position.x = 150
	w.health = 1
	back.health = 1
	f.stored = w.echo_for(1)
	tap(KEY_L)
	await tick(22)
	check(level.wins == 1 and outcomes == [true] and f.health == 70,"double KO settles and heals once")
	check(w.health == 0 and back.health == 0 and level.total == 2,"overkill capped per body")
	await tick(66)
	check(outcomes == [true] and not level.is_physics_processing(),"one victory after both fades")
	await _close()


func _turns() -> void:
	for island in 3:
		for first in 2:
			await _room(island,first,-1,4)
			var owners: Array[Warden] = []
			var last := -100
			var attacking := false
			key(KEY_D,true)
			await tick()
			key(KEY_D,false)
			for step in 640:
				await tick()
				var lead: Warden = level.foe
				var other: Warden = level.relay.reserve
				check(other.state == Mode.STANDBY and not other.gold() and not other.hit_box().has_area(),"one attacker")
				if lead.gold() and lead.frame == lead.technique.tell_ticks - f.rules.perfect_ticks:
					check(step-last >= f.rules.recharge and f.cooldown == 0,"dodge ready for next gold")
					if island == 0 and owners.is_empty():
						await snapshot("m10-gold-"+str(first))
					if lead.danger().intersects(f.hurt_box()):
						tap(KEY_K)
				if lead.state == Mode.LUNGE and not attacking:
					check(owners.is_empty() or lead != owners.back(),"no consecutive turns")
					last = step
					owners.append(lead)
					if owners.size() == 1:
						var left: int = level.relay.pass_in
						level.set_paused(true)
						await tick(5)
						check(left == level.relay.pass_in,"pause stops handoff")
						level.set_paused(false)
					if owners.size() == 3:
						break
				attacking = lead.state == Mode.LUNGE
			check(owners.size() == 3 and owners[0] == owners[2],"both leads alternate")
			check(f.stored != null and f.stored.kind == level.encounter.spec.opening,"first imprint survives tag")
			await _close()


func _falls() -> void:
	for kill_lead in [true,false]:
		await _room(0,0,3)
		var target: Warden = w if kill_lead else level.relay.reserve
		var survivor: Warden = level.relay.reserve if kill_lead else w
		target.position.x = hero.position.x+25
		target.health = 1
		tap(KEY_J)
		await tick(12)
		check(level.foe == survivor and survivor.health == 90 and target.health == 0,"promote only surviving unit")
		check(level.wins == 0 and outcomes.is_empty() and f.health == 55,"no mid-room settlement or win heal")
		check(f.stored != null and f.stored.kind == 3,"slash preserves imprint")
		f.health = 1
		await tick(240)
		check(outcomes == [false] and f.health == 0,"remaining enemy can defeat player")
		await _close()
