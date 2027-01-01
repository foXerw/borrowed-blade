extends "res://actors/warden/warden.gd"
## River encounters are story-only. The guard at the well still uses the
## normal Warden brain, but can restore either river move from a checkpoint.
enum Style { POLE=6, NET, NINE }
enum Work { DUEL, BASKET, PREVIEW, AXLE, TIRED, FREE }
const POSTS := [54,266]
const MAT := 90
var role := 0
var work := Work.DUEL
var aim := 0.0
var shuttle := false
var loose := 0
var cut := 0
var missed := 0
var plate := 0
var loops := 0
var orbit := 0
var armed := false
var locked := false


func configure(style: int, elite: bool, opening: int, tier: int) -> void:
	super.configure(0,elite,opening,tier)
	role=style
	work=Work.DUEL
	shuttle=style==Style.NET
	loose=0
	cut=0
	missed=0
	loops=0
	orbit=0
	armed=false
	locked=false
	technique=_pending()


func is_boss() -> bool:
	return role==Style.NINE


func echo_for(kind: int) -> EchoMove:
	if kind not in [EchoMove.Kind.LIFT,EchoMove.Kind.SNIP]: return super.echo_for(kind)
	var skill:=rules.rush.duplicate() as EchoMove
	var lift:=kind==EchoMove.Kind.LIFT
	skill.kind=kind as EchoMove.Kind
	skill.tell_ticks=36 if lift else 42
	skill.threat_px=57 if lift else 94
	skill.windup=5 if lift else 6
	skill.active=7 if lift else 16
	skill.duration=25 if lift else 34
	skill.damage=34 if lift else 37
	skill.reach=44 if lift else 72
	skill.step_speed=0
	skill.target.y=position.y
	return skill


func _pending() -> EchoMove:
	if role==0: return super._pending()
	return echo_for(EchoMove.Kind.SNIP if shuttle or is_boss() else EchoMove.Kind.LIFT)


func protected_work() -> bool:
	return work in [Work.BASKET,Work.PREVIEW,Work.TIRED,Work.FREE]


func _rest_at_center() -> void:
	work=Work.TIRED
	loose=3
	spent=true
	enter(Mode.CROWN)


func hurt_box() -> Rect2:
	if protected_work(): return Rect2()
	return super.hurt_box()


func take_hit(move: Strike, direction: int, breaks_guard:=false) -> int:
	if not is_boss(): return super.take_hit(move,direction,breaks_guard)
	if protected_work(): return 0
	# A living seamstress. Even the last hit only rests her hands.
	var dealt:=mini(health-1,move.damage)
	health=maxi(1,health-dealt)
	flash=4
	if work==Work.DUEL and 2*health<=rules.foe_hp:
		phase=2
		plate=0 if _player_x>160 else 1
		work=Work.BASKET
		spent=true
		shuttle=false
		enter(Mode.CROWN)
		phase_changed.emit()
	elif health==1: _rest_at_center()
	return dealt


func danger() -> Rect2:
	if role==0: return super.danger()
	if work in [Work.BASKET,Work.TIRED,Work.FREE]: return Rect2()
	if work in [Work.AXLE,Work.PREVIEW]:
		return Rect2(aim-29,116,58,23)
	var gap:=12 if shuttle else (24 if is_boss() else 5)
	var reach:=94 if shuttle else (79 if is_boss() else 57)
	var tall:=9 if shuttle else 24
	return Rect2(_origin+(-reach if facing<0 else gap),139-tall,reach-gap,tall)


func _carry(target: Vector2) -> void:
	position.x=move_toward(position.x,POSTS[1-plate],3)
	var distance:=absf(target.x-POSTS[1-plate])
	if orbit>0:
		orbit-=1
		return
	if distance>24: armed=true
	if target.y<137: return
	if distance<16 and armed:
		armed=false
		loops+=1
		orbit=90
		warn.emit()
	elif absf(target.x-POSTS[plate])<=17 and position.x==POSTS[1-plate]:
		work=Work.PREVIEW
		aim=position.x
		facing=1 if plate==1 else -1
		enter(Mode.CROWN)
		swing.emit()


func _approach(dt: float,dx: float) -> void:
	if work==Work.AXLE:
		if not locked:
			aim=clampf(_player_x,26,294)
			locked=true
		facing=1 if aim>=position.x else -1
		position.x=move_toward(position.x,aim,dt*115)
		if position.x==aim: enter(Mode.TELL)
		return
	facing=1 if dx>0 else -1
	if shuttle and is_boss() and frame<=30:
		if frame%10<6: position.x=clampf(position.x-facing*1.8,24,296)
	elif absf(dx)>(78 if shuttle else 51):
		position.x+=facing*dt*61
	else: enter(Mode.TELL)


func _loosen() -> void:
	var before:=loose
	for i in 2:
		if absf(POSTS[i]-aim)<=32: loose|=1<<i
	missed=missed+1 if before==loose else 0


func step(dt: float,target: Vector2) -> void:
	if role==0 or state in [Mode.STUN,Mode.DEAD]:
		super.step(dt,target)
		return
	_player_x=target.x
	frame+=1
	flash=maxi(0,flash-1)
	match state:
		Mode.CROWN:
			if work==Work.BASKET: _carry(target)
			elif work==Work.TIRED: position.x=move_toward(position.x,160,3)
			elif work==Work.PREVIEW and frame>=MAT:
				work=Work.AXLE
				if health==1: _rest_at_center()
				else: enter(Mode.REST)
		Mode.CHASE: _approach(dt,target.x-position.x)
		Mode.TELL:
			if frame>=technique.tell_ticks:
				if work==Work.AXLE: _loosen()
				enter(Mode.LUNGE)
		Mode.LUNGE:
			if frame>=7: enter(Mode.REST)
		Mode.REST:
			if frame>=rules.recover+10:
				if is_boss() and work==Work.DUEL: shuttle=not shuttle
				locked=false
				enter(Mode.CHASE)
	queue_redraw()


## The free tails run to the hub. A returning shuttle can pull both tails
## there. No contact here goes through Encounter.contact or a charm hook.
func unpin(box: Rect2,snip: bool) -> bool:
	if work not in [Work.AXLE,Work.TIRED] or not box.has_area(): return false
	var before:=cut
	for i in 2:
		if not (loose & (1<<i)): continue
		var tie:=Rect2(POSTS[i]-10,119,20,20)
		if box.intersects(tie) or (snip and box.intersects(Rect2(143+28*i,117,6,22))):
			cut|=1<<i
	if cut==3:
		work=Work.FREE
		spent=true
		health=0
		enter(Mode.DEAD)
	return before!=cut
