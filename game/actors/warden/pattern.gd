extends RefCounted
## Per-opponent adventure tactics. Training has no Pattern instance.
enum Style { GATE, FROST, BELL, ROOK, HOUND, ADMIRAL }
const ACTIVE_TICKS := 7
const RETREAT_TICKS := 8

var style: int
var elite: bool
var tier: int
var plate := false
var link_ready := false
var second_strike := false
var retreating := false
var _pressure := 0
var _repeat := 0
var _last := -1


func _init(kind: int, champion: bool, difficulty: int) -> void:
	style = clampi(kind, Style.GATE, Style.ADMIRAL)
	elite = champion
	tier = clampi(difficulty, 0, 4)


## Signed speed towards the player. Zero commits the attack and its footprint.
func approach(tick: int, gap: float, room: float, reach: int, radial: bool) -> float:
	retreating = false
	var frost := style == Style.FROST
	var margin := 4 if frost else (16 if radial else 12)
	var distance := maxf(15.0, reach - margin)
	if frost and not second_strike and not plate and tick <= RETREAT_TICKS:
		# Never retreat into a wall, loop the retreat or dodge through the player.
		if room > 3 and gap < distance - 2:
			retreating = true
			return -102.0 - tier * 6.0
	if gap <= distance:
		return 0.0
	if second_strike or plate:
		return 84.0 + tier * 6.0
	if frost:
		return (36.0 if tick <= RETREAT_TICKS else 80.0) + tier * 4.0
	return 48.0 + tier * 4.0 + (6.0 if elite else 0.0)


func on_swing(radial: bool, hp: int, max_hp: int) -> void:
	_pressure = 0
	plate = false
	if _last == int(radial):
		_repeat += 1
	else:
		_last = int(radial)
		_repeat = 1
	link_ready = elite and not second_strike and (tier >= 2 or hp * 2 <= max_hp)
	second_strike = false


## Always leave enough ticks to recharge a dodge started at the last legal instant.
func recovery(normal: int, recharge: int, next_tell: int, gold: int) -> int:
	if not link_ready:
		return normal
	var minimum := recharge - ACTIVE_TICKS - next_tell + gold + 2
	return maxi(12 - tier, minimum)


func select_quake(gap: float, last_radial: bool) -> bool:
	second_strike = link_ready
	link_ready = false
	# The gate guard alternates. Frost punishes a close pursuit with a shockwave,
	# but never repeats one move more than twice.
	if second_strike or style != Style.FROST or _repeat >= 2:
		return not last_radial
	return gap <= 35.0


func stagger(move_ticks: int, counter: bool) -> int:
	var interrupted := plate or link_ready or second_strike
	link_ready = false
	second_strike = false
	if counter:
		_pressure = 0
		plate = false
		return move_ticks + (8 if interrupted else 0)
	_pressure += 1
	# The threshold hit still lands. Subsequent cuts deal damage through the guard.
	if _pressure >= (2 if elite else 3):
		plate = true
		return mini(6, move_ticks)
	return move_ticks
