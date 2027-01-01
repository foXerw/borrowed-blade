extends SceneTree
const Lesson=preload("res://run/foundry_lesson.gd")
const Echo=preload("res://combat/echo_move.gd")
const Bench=Lesson.Bench
var count:=0
var failures:=0


func check(ok: bool,what: String) -> void:
	count+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",what)


func _initialize() -> void:
	for model_first in [false,true]:
		var bench:=Lesson.new()
		var events: Array=[[],[]]
		bench.changed.connect(func(id,pose): events[id].append(pose))
		var order:=[Bench.MODEL,Bench.PINNED]
		if not model_first: order.reverse()
		for id in order:
			for i in 24:
				check(not bench.exit_open() and not bench.pull_pin(),"no early release")
				var moved:=bench.beat(id)
				check(moved==(i<(3 if id==Bench.MODEL else 18)),"stop at the last mechanical beat")
		check(bench.leaves==[3,2] and bench.strokes==[1,17],"mute clue")
		check(events[0]==[0,1,2] and events[1].count(1)==17 and 2 not in events[1],"missing third cue")
		bench.cleared=true
		check(bench.pull_pin() and bench.exit_open(),"unlock")
		check(not bench.pull_pin() and not bench.beat(Bench.PINNED),"only once")
		check(bench.leaves==[3,3] and events[1].count(2)==1,"third leaf and one cue")
	for id in Echo.Kind.values():
		var pair:=Lesson.CopyPair.new()
		pair.observe(-1)
		pair.wind_up(1)
		check(pair.kind==Echo.Kind.RUSH,"no recording")
		pair.observe(id)
		check(pair.swing(),"first")
		pair.wind_up(-1)
		check(pair.facing==1 and pair.kind==Echo.Kind.RUSH,"miss locks repetition")
		check(pair.swing() and not pair.swing(),"exactly twice")
		pair.wind_up(-1)
		check(pair.facing==-1 and pair.kind==id,"new recording next pair")
	print("M16 lesson: %d checks / %d failures"%[count,failures])
	quit(1 if failures else 0)
