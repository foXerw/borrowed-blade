extends SceneTree
const Kitchen=preload("res://run/city_kitchen.gd")
const A=Kitchen.Action
var count:=0
var failures:=0


func check(ok: bool,description: String) -> void:
	count+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",description)


func reload_at(k: Kitchen) -> Kitchen:
	var next:=Kitchen.new()
	check(next.restore(k.snapshot()) and next.snapshot()==k.snapshot(),"kitchen checkpoint")
	check(next.old_pins()==12,"workers still carry the gate")
	return next


func _initialize() -> void:
	for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
		var k:=Kitchen.new()
		check(not k.reply() and not k.read_bundle(0),"reply requires a knock")
		check(k.knock() and not k.knock(),"one knock")
		k=reload_at(k)
		var taps: Array=[]
		k.answered.connect(func(seat): taps.append(seat))
		check(k.reply() and not k.reply() and taps==[0],"one audible and visible reply")
		for i in Kitchen.TABLES:
			k=reload_at(k)
			check(k.lit_tables()==i and not k.pull(i),"no early pull")
			if i==2:
				check(k.step==A.GUARD and not k.read_bundle(2),"third bundle guarded")
				check(not k.finish_guard(false) and k.step==A.GUARD,"retry")
				check(k.finish_guard(true),"guard defeated")
				k=reload_at(k)
				check(not k.finish_guard(true),"no second victory")
			check(k.read_bundle(i) and not k.read_bundle(i),"read once")
		var released: Array=[]
		for i in order:
			k=reload_at(k)
			k.disconnected.connect(func(table): released.append(table))
			check(not k.inscribe() and k.lit_tables()==3,"all tables accounted for")
			check(k.pull(i) and not k.pull(i),"one release per plug")
		k=reload_at(k)
		check(released==order and k.inscribe() and not k.inscribe(),"permission inscription")
		k=reload_at(k)
		check(k.step==A.EXIT and k.loose==7,"trial gallery")
		for bad in [{},{"step":A.GUARD,"loose":1},{"step":A.UNPLUG,"loose":7},
				{"step":A.INSCRIBE,"loose":2},{"step":A.EXIT,"loose":8},{"step":A.EXIT,"loose":null}]:
			check(not k.restore(bad) and k.step==A.EXIT and k.loose==7,"reject impossible progress")
	print("M17 kitchen: %d checks / %d failures"%[count,failures])
	quit(1 if failures else 0)
