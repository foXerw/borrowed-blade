extends RefCounted
## Adventure-only changes. Never mutate the shared training resources.
const Relics = preload("res://run/relics.gd")
const Fighter = preload("res://combat/swordsman.gd")
const Rules = preload("res://combat/rules.gd")
const Strike = preload("res://combat/strike.gd")
const Kind = preload("res://combat/echo_move.gd").Kind
var charms: Relics
var spec: Dictionary
var guarded := false


func _init(room: Dictionary, with_lamps := false) -> void:
	spec = room
	# A retry aid belongs to this attempt only, never to a save or a seeded run.
	guarded = with_lamps and (room.get("story",false) or room.get("lesson",false))
	charms = Relics.new(room.items,room.get("tide",false))


func prepare(template: Rules) -> Rules:
	var rules := template.duplicate(true) as Rules
	rules.foe_hp = spec.hp
	rules.foe_damage = spec.damage
	rules.recover = 35 - spec.tier * 3 - (5 if spec.elite else 0)
	var pace: int = spec.tier * 2 + int(spec.elite) * 2
	match spec.sigil:
		0:
			rules.rush.damage += 8
			rules.quake.damage += 8
			rules.cuts[2].damage -= 4
		1: rules.foe_damage += 3
		2:
			rules.recharge -= 8
			pace += 5
		3:
			rules.rush.damage -= 6
			rules.quake.damage -= 6
	rules.rush.tell_ticks -= pace
	rules.quake.tell_ticks -= pace
	if spec.get("lesson",false):
		rules.rush.tell_ticks = 54
		rules.recover = 51
		rules.perfect_ticks = 8
	preload("res://run/bells.gd").modify(rules,spec.get("bell",0))
	charms.prepare(rules)
	if guarded:
		rules.perfect_ticks = mini(rules.i_frames, rules.perfect_ticks + 2)
	return rules


func start(f: Fighter, foe: Node2D) -> void:
	f.oath = spec.get("oath",0)
	foe.configure(spec.style, spec.elite, spec.opening, spec.tier)
	f.health = spec.life
	if spec.slot >= 0:
		f.stored = foe.echo_for(spec.slot)
		# The citadel stairs reuse ordinary guards, even with a story move in hand.
		if not f.stored and spec.get("story",false) and spec.slot in [Kind.LIFT,Kind.SNIP,Kind.HAMMER]:
			f.stored = preload("res://combat/story_moves.gd").make(spec.slot,f.rules.rush,foe.position.y)
		f.body.get_node("Hero").imprint = f.stored
	charms.enter(f)


func contact(f: Fighter) -> Strike:
	var held := f.stored != null
	var hit := charms.strike(f)
	if f.mode == Fighter.Mode.CUT:
		if spec.sigil == 1 and f.index == 2:
			f.health = mini(f.rules.max_hp,f.health+2)
		if spec.sigil == 3 and held:
			hit = hit.duplicate() as Strike
			hit.damage += 3
	return hit
