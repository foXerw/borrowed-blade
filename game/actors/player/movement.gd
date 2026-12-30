extends Resource
## All speeds in logical pixels per second. Grace periods in physics ticks.

@export var speed := 95.0
@export var ground_accel := 960.0
@export var ground_brake := 1250.0
@export var air_accel := 680.0
@export var takeoff := 230.0
@export var gravity := 660.0
@export var fall_gravity := 875.0
@export var max_fall := 285.0
@export var jump_cut := 95.0
@export_range(0, 15) var coyote_ticks := 6
@export_range(0, 15) var buffer_ticks := 6
