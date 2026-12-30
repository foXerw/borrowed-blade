extends Resource
const Strike = preload("res://combat/strike.gd")
const EchoMove = preload("res://combat/echo_move.gd")
@export var cuts: Array[Strike]
@export var rush: EchoMove
@export var quake: EchoMove
@export var perfect_ticks := 5
@export var capture_freeze := 4
@export var focus_ticks := 15
@export var counter_buffer := 16
@export var buffer := 8
@export var evade_ticks := 16
@export var i_frames := 10
@export var recharge := 36
@export var dash_speed := 254.0
@export var max_hp := 100
@export var hurt_protection := 45
@export var foe_hp := 80
@export var foe_damage := 16
@export var recover := 34
