extends Node2D
## The geometry used for art, collision and route tests shares a single source.
const WIDTH := 940
const EDGE_INSET := 10 # Allow room for the scarf beyond the narrower body.
const START := Vector2(62, 142)
const BELL := Vector2(881, 133)
const LEDGES := [
	Rect2i(0, 142, 142, 50), Rect2i(158, 123, 71, 70), Rect2i(253, 140, 88, 50),
	Rect2i(370, 122, 65, 70), Rect2i(455, 102, 62, 90), Rect2i(548, 133, 82, 60),
	Rect2i(656, 115, 68, 80), Rect2i(750, 101, 52, 90), Rect2i(829, 133, 111, 60),
]
const VOID_Y := 204.0
@onready var hero := $Player
@onready var camera := $Camera
@onready var forest := $Forest
@onready var hud := $Interface/Overlay
var finished := false
var falls := 0


func _ready() -> void:
	for ledge in LEDGES:
		_block(ledge)
	_block(Rect2i(EDGE_INSET - 20, -60, 20, 280))
	_block(Rect2i(WIDTH - EDGE_INSET, -60, 20, 280))
	forest.build(LEDGES, WIDTH, BELL)
	hero.landed.connect(_on_landed)
	hero.jumped.connect(_on_jumped)
	# Run after the character even when physics interpolation is disabled.
	process_physics_priority = 1
	restart()


func _block(rect: Rect2i) -> void:
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	collider.position = Vector2(rect.position) + Vector2(rect.size) * 0.5
	$Terrain.add_child(collider)


func _on_landed(speed: float) -> void:
	forest.dust(hero.position, 8 if speed > 200 else 4)


func _on_jumped() -> void:
	forest.dust(hero.position, 3)


func restart() -> void:
	finished = false
	hero.reset_at(START)
	forest.reset_trail()
	camera.snap_home()
	hud.set_complete(false)


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"restart"):
		falls = 0
		restart()
	elif hero.position.y > VOID_Y:
		falls += 1
		restart()
	if not finished and hero.is_on_floor() and absf(hero.position.x - BELL.x) < 18:
		finished = true
		forest.ring()
		hud.set_complete(true)
	camera.follow(hero.position.x, hero.velocity.x, WIDTH, delta)
	forest.scroll = int(camera.position.x) - 160
	hud.update_status(hero, falls)
