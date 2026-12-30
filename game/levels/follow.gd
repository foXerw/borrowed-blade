extends Camera2D
## Filter in subpixels, round only the final camera position.
const HALF_WIDTH := 160.0
var _center := HALF_WIDTH
var _lead := 0.0


func snap_home() -> void:
	_center = HALF_WIDTH
	_lead = 0.0
	position = Vector2(HALF_WIDTH, 90)
	force_update_scroll()


func follow(x: float, speed: float, world_width: float, delta: float) -> void:
	_lead = lerpf(_lead, clampf(speed * 0.31, -28.0, 28.0), 1.0 - exp(-5 * delta))
	var target := clampf(x + _lead, HALF_WIDTH, world_width - HALF_WIDTH)
	_center = lerpf(_center, target, 1.0 - exp(-9 * delta))
	position.x = roundf(_center)
