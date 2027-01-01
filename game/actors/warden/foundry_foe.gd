extends "res://actors/warden/warden.gd"
const Lesson=preload("res://run/foundry_lesson.gd")
const Moves=preload("res://combat/story_moves.gd")
const K=EchoMove.Kind
enum Role { COPY=9, SMITH, SHADOW }
const BLOCKS:=[78,242]
const OPEN_TICKS:=110
var role:=Role.COPY
var pair:=Lesson.CopyPair.new()
var hammer:=false
var locked_at:=0.0
var side:=-1
var exposed:=-1
var released:=0
var misses:=0
var previous:=160.0
var last_seen:=-1


func configure(style: int,elite: bool,opening: int,tier: int) -> void:
	super.configure(0,elite,0,tier)
	role=style as Role
	hammer=role==Role.SMITH
	pair=Lesson.CopyPair.new()
	last_seen=-1
	observe(opening)
	exposed=-1
	side=-1
	released=0
	misses=0
	if is_boss(): position.x=160
	technique=_pending()


func observe(kind: int) -> void:
	if kind not in K.values(): return
	last_seen=kind
	pair.observe(kind)


func echo_for(kind: int) -> EchoMove:
	if kind in [K.LIFT,K.SNIP,K.HAMMER]: return Moves.make(kind,rules.rush,139)
	return super.echo_for(kind)


func _pending() -> EchoMove:
	if role==Role.COPY: return echo_for(pair.kind)
	return echo_for(K.HAMMER if hammer else K.RUSH)


func is_boss() -> bool:
	return role==Role.SHADOW


func unbound() -> bool:
	return is_boss() and phase==2


func hurt_box() -> Rect2:
	if unbound(): return Rect2()
	if is_boss(): return Rect2(145,100,30,39)
	return super.hurt_box()


func take_hit(hit: Strike,direction: int,breaks_guard:=false) -> int:
	if not is_boss(): return super.take_hit(hit,direction,breaks_guard)
	if unbound(): return 0
	var amount:=mini(health,hit.damage)
	health-=amount
	flash=4
	if not health:
		# A positive sentinel keeps the shared duel alive for both fasteners.
		health=1
		phase=2
		spent=true
		hammer=false
		enter(Mode.CROWN)
		phase_changed.emit()
	return amount


func danger() -> Rect2:
	var x:=_origin
	if unbound():
		var edge:=clampf(locked_at+facing*15,12,308)
		return Rect2(minf(x,edge),118,absf(x-edge),21)
	match technique.kind:
		K.HAMMER: return Rect2(locked_at-22,99,44,40)
		K.QUAKE: return Rect2(x-62,122,124,17)
		K.PILLAR: return EchoMove.column(Vector2(locked_at,139),technique.threat_px)
		K.CRASH: return Rect2(locked_at-30,104,60,35)
		K.SKIM,K.SNIP: return Rect2(x-(95 if facing<0 else 0),126,95,13)
		K.LIFT: return Rect2(x-(57 if facing<0 else 0),101,57,38)
	var length:=78 if is_boss() else 54
	return Rect2(x-(length if facing<0 else 0),115,length,24)


func _aim(target: Vector2) -> void:
	locked_at=clampf(roundf(target.x),32,288)
	side=-1
	if unbound():
		for i in 2:
			if absf(locked_at-BLOCKS[i])<=23 and not (released & (1<<i)):
				side=i
				locked_at=BLOCKS[i]
	enter(Mode.TELL)


func _approach(target: Vector2,dt: float) -> void:
	var dx:=target.x-position.x
	if role==Role.COPY and pair.remaining:
		facing=pair.facing
		enter(Mode.TELL)
		return
	facing=1 if dx>0 else -1
	if is_boss() or absf(dx)<(64 if hammer else 46):
		if role==Role.COPY: pair.wind_up(facing)
		_aim(target)
	else:
		position.x=clampf(position.x+facing*dt*69,24,296)


func _contact() -> void:
	if unbound():
		previous=locked_at
		exposed=side
		misses=misses+1 if side<0 else 0
	elif role==Role.COPY: pair.swing()
	elif is_boss(): hammer=not hammer
	enter(Mode.LUNGE)


func step(dt: float,target: Vector2) -> void:
	if state in [Mode.STUN,Mode.DEAD]:
		super.step(dt,target)
		return
	frame+=1
	flash=maxi(0,flash-1)
	_player_x=target.x
	match state:
		Mode.CHASE: _approach(target,dt)
		Mode.TELL:
			if frame>=technique.tell_ticks: _contact()
		Mode.LUNGE:
			if frame>=7: enter(Mode.REST)
		Mode.CROWN:
			if frame>=64: enter(Mode.REST)
		Mode.REST:
			var wait:=rules.recover+10
			if role==Role.COPY and pair.remaining: wait=13
			if unbound(): wait=OPEN_TICKS if exposed>=0 else 63
			if frame>=wait:
				exposed=-1
				enter(Mode.CHASE)
	queue_redraw()


func fastener() -> Rect2:
	if exposed<0: return Rect2()
	return Rect2(BLOCKS[exposed]-13,109,26,30)


func remove_band(box: Rect2) -> bool:
	if not unbound() or exposed<0 or not box.intersects(fastener()): return false
	released|=1<<exposed
	exposed=-1
	if released==3:
		health=0
		spent=true
		enter(Mode.DEAD)
	return true
