extends "res://levels/foundry_duel.gd"


func _ready() -> void:
	super._ready()
	# This room has a flat floor across all three anchor points.
	fighter.swoosh.connect(_saw_slash)


func _saw_slash(_index: int) -> void:
	rival.observe(Local.K.RUSH)
