extends Resource
const Strike = preload("res://combat/strike.gd")
@export var cuts: Array[Strike]
@export var buffer := 8
@export var evade_ticks := 16
@export var i_frames := 10
@export var recharge := 36
@export var dash_speed := 254.0
@export var max_hp := 100
@export var hurt_protection := 45
@export var foe_hp := 80
@export var foe_damage := 16
@export var tell := 33
@export var threat := 46
@export var recover := 34
