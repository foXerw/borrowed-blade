extends RefCounted
## Only story actors may restore the additional moves. Each return cast
## gets the current room's timing, never a mutable object from the save.
const EchoMove=preload("res://combat/echo_move.gd")


static func make(kind: int,template: EchoMove,ground: float) -> EchoMove:
	var skill:=template.duplicate() as EchoMove
	skill.kind=kind as EchoMove.Kind
	skill.step_speed=0
	skill.target.y=ground
	if kind==EchoMove.Kind.HAMMER:
		skill.tell_ticks=46
		skill.threat_px=22
		skill.windup=9
		skill.active=6
		skill.duration=30
		skill.damage=44
		skill.reach=22
		return skill
	var lift:=kind==EchoMove.Kind.LIFT
	skill.tell_ticks=36 if lift else 42
	skill.threat_px=57 if lift else 94
	skill.windup=5 if lift else 6
	skill.active=7 if lift else 16
	skill.duration=25 if lift else 34
	skill.damage=34 if lift else 37
	skill.reach=44 if lift else 72
	return skill
