extends "res://actors/warden/foundry_foe.gd"
## The three capstans are ordered by release priority, not screen x.
const POSTS:=[160,61,259]
const CYCLE:=[K.PILLAR,K.RUSH,K.SKIM,K.RUSH,K.LIFT,K.RUSH]
var turn:=0
var repeat:=false
var locked_kind:=K.QUAKE
var shoe:=0.0
var forced:=false


func configure(_style: int,elite: bool,_opening: int,tier: int) -> void:
	super.configure(Role.SHADOW,elite,-1,tier)
	turn=0
	repeat=false
	forced=false
	shoe=0
	locked_kind=K.QUAKE
	position.x=193


func unbound() -> bool:
	return phase==3


func _pending() -> EchoMove:
	if phase==1: return echo_for(CYCLE[turn%CYCLE.size()])
	if phase==2: return echo_for(locked_kind)
	return echo_for(K.HAMMER if turn%2==0 else K.PILLAR)


func hurt_box() -> Rect2:
	if phase==3 or state in [Mode.CROWN,Mode.DEAD]: return Rect2()
	if phase==2 and (state!=Mode.REST or repeat): return Rect2()
	return Rect2(position.x-15,92,30,47)


func take_hit(hit: Strike,_direction: int,_pierce:=false) -> int:
	if not hurt_box().has_area(): return 0
	var amount:=mini(health-1,hit.damage)
	health-=amount
	flash=5
	if 3*health<=(3-phase)*rules.foe_hp:
		phase+=1
		spent=true
		turn=0
		repeat=false
		shoe=0
		enter(Mode.CROWN)
		phase_changed.emit()
	return amount


func danger() -> Rect2:
	if phase!=3: return super.danger()
	if technique.pillar(): return EchoMove.column(Vector2(locked_at,139),technique.threat_px)
	return Rect2(locked_at-22,97,44,42)


func next_post() -> int:
	for i in 3:
		if not (released & (1<<i)): return i
	return -1


func aim(target: Vector2) -> void:
	if phase==2 and repeat:
		# Never read the new target when committing the second impression.
		enter(Mode.TELL)
		return
	facing=1 if target.x>position.x else -1
	locked_at=clampf(roundf(target.x),32,288)
	if phase==2: locked_kind=last_seen if last_seen>=0 else K.QUAKE
	if phase==3:
		side=-1
		for i in 3:
			if i and not released: break
			if not (released & (1<<i)) and absf(locked_at-POSTS[i])<=24:
				side=i
				locked_at=POSTS[i]
	enter(Mode.TELL)


func contact() -> void:
	if phase==2:
		repeat=not repeat
		shoe=position.x if repeat else 0.0
	if phase==3:
		exposed=side
		if exposed<0:
			misses+=1
			if misses>=2:
				forced=true
				exposed=next_post()
	enter(Mode.LUNGE)


func step(dt: float,target: Vector2) -> void:
	frame+=1
	flash=maxi(0,flash-1)
	_player_x=target.x
	match state:
		Mode.CHASE:
			if phase==1 and turn%2 and frame<=20 and absf(target.x-position.x)>38:
				position.x=move_toward(position.x,target.x,dt*88)
			else: aim(target)
		Mode.TELL:
			if frame>=technique.tell_ticks: contact()
		Mode.LUNGE:
			if frame>=7: enter(Mode.REST)
		Mode.CROWN:
			if phase==3: position.x=move_toward(position.x,160,2)
			if frame>=62: enter(Mode.CHASE)
		Mode.REST:
			var delay:=rules.recover+11
			if phase==2: delay=29 if repeat else 104
			if phase==3:
				if forced and exposed>=0: return
				delay=132 if exposed>=0 else 42
			if frame>=delay:
				if phase==3 and exposed>=0:
					misses+=1
					if misses>=2:
						forced=true
						return
				exposed=-1
				turn+=1
				enter(Mode.CHASE)
	queue_redraw()


func fastener() -> Rect2:
	if exposed<0: return Rect2()
	return Rect2(POSTS[exposed]-14,104,28,35)


func remove_band(box: Rect2) -> bool:
	if phase!=3 or exposed<0 or not box.intersects(fastener()): return false
	released|=1<<exposed
	exposed=-1
	forced=false
	misses=0
	spent=true
	if released==7:
		health=0
		enter(Mode.DEAD)
	else: enter(Mode.REST)
	return true
