extends RefCounted
## R02. The cart moves left. A stop, a handoff and an open latch are durable.
## A moving wheel is not a checkpoint. Restoring it always uses the last chock.
enum Stop { BANK, FIRST, HELPING, SECOND, HELD, OPEN, PARKED }
const STOPS:=[870.0,646.0,646.0,400.0,293.0,293.0,130.0]
const HANDLE:=24.0
const TOP_LATCH:=185.0
const WALK:=54.0
const ROLL:=32.0
var stop:=Stop.BANK
var x:=STOPS[0] as float
var velocity:=0.0


func restore(saved: int) -> bool:
	if saved not in range(STOPS.size()): return false
	stop=saved as Stop
	x=STOPS[stop]
	velocity=0.0
	return true


func join_worker() -> bool:
	if stop!=Stop.FIRST: return false
	return restore(Stop.HELPING)


func lift_latch(hero_x: float,on_upper_walk: bool) -> bool:
	if stop!=Stop.HELD or not on_upper_walk or absf(hero_x-TOP_LATCH)>16: return false
	return restore(Stop.OPEN)


func height() -> float:
	return road_height(x)


static func road_height(at: float) -> float:
	# Each landing is level so a returned cart rests behind a visible block.
	var rise:=0.0
	for start in [870,646,400]:
		rise+=18.0*(1.0-smoothstep(start-196,start-20,at))
	return 139.0-rise


func tick(dt: float,feet: Vector2,axis: float,grounded: bool) -> float:
	# Return the player's allowed x after movement, avoiding a damaging shove.
	# On the upper walk the player is always free to cross above the cart.
	if stop in [Stop.HELD,Stop.PARKED] or dt<=0.0: return feet.x
	var behind:=feet.x>=x+HANDLE-5.0 and feet.x<=x+HANDLE+8.0
	var contact:=grounded and behind and absf(feet.y-height())<6
	var pushing:=contact and axis<0.0
	if stop==Stop.FIRST: return maxf(feet.x,x+HANDLE) if contact else feet.x
	if stop==Stop.OPEN:
		velocity=move_toward(velocity,-WALK,180.0*dt)
		x+=velocity*dt
		if x<=STOPS[Stop.PARKED]: restore(Stop.PARKED)
		return feet.x
	var target:=WALK if stop!=Stop.HELPING else WALK*1.2
	velocity=move_toward(velocity,-target if pushing else ROLL,260.0*dt)
	x+=velocity*dt
	if x>=STOPS[stop]:
		x=STOPS[stop]
		velocity=0.0
	var next:=Stop.FIRST if stop==Stop.BANK else (Stop.SECOND if stop==Stop.HELPING else Stop.HELD)
	if x<=STOPS[next]: restore(next)
	return maxf(feet.x,x+HANDLE) if contact else feet.x
