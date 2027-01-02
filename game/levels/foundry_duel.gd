extends "res://levels/sparring.gd"
const Local=preload("res://actors/warden/foundry_foe.gd")
@onready var rival: Local=$Warden


func _ready() -> void:
	super._ready()
	fighter.unleashed.connect(_record)
	if encounter.spec.style==Local.Role.SHADOW:
		# The plinth slopes to both walls. Neither end is a pit.
		$Ground/Floor.disabled=true
		var bank:=CollisionPolygon2D.new()
		bank.polygon=PackedVector2Array([Vector2(0,152),Vector2(58,139),Vector2(262,139),
			Vector2(320,152),Vector2(320,185),Vector2(0,185)])
		$Ground.add_child(bank)
		hero.floor_snap_length=5


func _record(move: EchoMove) -> void:
	rival.observe(move.kind)


func _aim_x() -> float:
	if rival.exposed>=0: return rival.fastener().get_center().x
	return super._aim_x()


func _separate() -> void:
	if not rival.is_boss(): super._separate()


func _resolve() -> void:
	if rival.unbound() and rival.exposed>=0:
		var at:=rival.fastener().get_center()
		if rival.remove_band(fighter.hit_box()):
			sound.play("anchor",1.18)
			fx.dust(at,14)
			_notice(&"FD_FREE",34)
	super._resolve()


func _break_apart(actor: Warden) -> void:
	if rival.is_boss():
		sound.play("bell",0.68)
		fx.dust(actor.position,16)
	else: super._break_apart(actor)
