extends RefCounted
## One move per stick deflection, with a neutral band to absorb jitter.
var held := [false, false]


func accepts(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
			return false
		var power := absf(event.axis_value)
		if power <= 0.3:
			held[event.axis] = false
		if power < 0.63 or held[event.axis]:
			return false
		held[event.axis] = true
	return true
