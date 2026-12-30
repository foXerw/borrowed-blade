extends RefCounted
## The art, physics and route checks all consume these same rectangles.
const SPAN := 312
const FLOOR := 145
const START := Vector2i(30, FLOOR)
const WIDTH := SPAN * 3 + 106
const BELL := Vector2i(WIDTH - 51, FLOOR)
# Hand-authored forks. Gaps are open intervals along the lower road. Each
# floating landing is (left, top, width). Hero full jump rises 42 px, spans
# about 62 px on flat ground, and about 47 px climbing 32 px at running speed.
const FORKS := [
	{
		"gaps": [Vector2i(132, 156)],
		"steps": [Vector3i(76, 116, 46), Vector3i(146, 85, 54)],
	},
	{
		"gaps": [Vector2i(111, 137), Vector2i(205, 233)],
		"steps": [Vector3i(62, 120, 40), Vector3i(126, 97, 38), Vector3i(182, 74, 44)],
	},
	{
		"gaps": [Vector2i(126, 154), Vector2i(206, 239)],
		"steps": [Vector3i(67, 112, 47), Vector3i(149, 82, 48)],
	},
	{
		"gaps": [Vector2i(143, 177), Vector2i(247, 271)],
		"steps": [Vector3i(55, 121, 37), Vector3i(120, 96, 33), Vector3i(176, 76, 44)],
	},
	{
		"gaps": [Vector2i(117, 145)],
		"steps": [Vector3i(61, 114, 45), Vector3i(132, 83, 32), Vector3i(189, 77, 33)],
	},
]

var floors: Array[Rect2i] = []
var platforms: Array[Rect2i] = []
var stars: Array[Vector2i] = []
var beacons: Array[Vector2i] = [START]
var forks: Array[int] = []


func _init(layout_seed: int, region: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed ^ ((region + 1) * 15739)
	var available := range(FORKS.size())
	var left := 0
	for i in 3:
		var choice: int = available.pop_at(rng.randi_range(0, available.size() - 1))
		forks.append(choice)
		var fork: Dictionary = FORKS[choice]
		var origin := i * SPAN + rng.randi_range(-6, 6)
		if i > 0:
			beacons.append(Vector2i(i * SPAN + 17, FLOOR))
		for gap in fork.gaps:
			floors.append(Rect2i(left, FLOOR, origin + gap.x - left, 65))
			if origin + gap.x - left > 102:
				beacons.append(Vector2i(origin + gap.x - 44, FLOOR))
			left = origin + gap.y
			beacons.append(Vector2i(left + 18, FLOOR))
		for step in fork.steps:
			platforms.append(Rect2i(origin + step.x, step.y, step.z, 6))
		var top: Rect2i = platforms.back()
		stars.append(Vector2i(top.get_center().x, top.position.y - 20))
	floors.append(Rect2i(left, FLOOR, WIDTH - left, 65))
