extends "res://levels/sparring.gd"
const Rival=preload("res://actors/warden/river_foe.gd")
@onready var local: Rival=$Warden


func _separate() -> void:
	if local.work==Rival.Work.DUEL: super._separate()


func _resolve() -> void:
	if local.is_boss():
		var snip:=fighter.mode==Fighter.Mode.CAST and fighter.casting.kind==EchoMove.Kind.SNIP
		if fighter.mode==Fighter.Mode.CUT or snip:
			if local.unpin(fighter.hit_box(),snip):
				sound.play("bell",1.17)
				fx.dust(hero.position,8)
	super._resolve()


func _break_apart(actor: Warden) -> void:
	if local.is_boss():
		sound.play("bell")
		fx.dust(Vector2(160,139),15)
	else: super._break_apart(actor)
