extends SceneTree
const Journal=preload("res://run/story.gd")
const City=Journal.Citadel
const King=preload("res://actors/warden/orsen.gd")
const K=King.K
var prefix:="user://testing/mornings-%d"%OS.get_process_id()
var count:=0
var failed:=0
var endings:=0


func test(ok: bool,why: String) -> void:
	count+=1
	if not ok:
		failed+=1
		printerr("FAIL: ",why)


func _route(order: Array,ready: int) -> void:
	var j:=preload("gate_fixture.gd").complete(prefix,test,order,ready)
	var city:=j.city
	var s:=city.state
	var f:=j.foundry.state
	var before:=Journal.new(prefix)
	test(before.city.state==s and before.sea.state.isles==order,"all shores on disk")
	for i in 3:
		var accepted:=city.begin_ending(i,ready)
		test(accepted==(i!=2 or ready==7),"ending requirements")
		if not accepted: continue
		endings+=1
		test(not city.begin_ending(0,ready),"no second choice")
		for beat in City.EPISODES[i].size():
			s.beat=beat
			test(City.valid(s,f,ready),"valid morning")
		j.checkpoint()
		test(Journal.new(prefix).city.state==s,"restore ending")
		test(city.finish_ending() and not city.finish_ending(),"record once")
	test(s.seen==(7 if ready==7 else 3),"seen mask")
	var prior:=s.duplicate(true)
	test(city.engage() and city.encounter().slot==K.SKIM and city.victory(97,-1),"rematch")
	test(s==prior,"unmodified gate")
	for key in ["step","ending"]:
		var broken: Dictionary=s.duplicate(true)
		broken.return_x=38
		broken["unknown"]=broken[key]
		broken.erase(key)
		test(not City.valid(broken,f,ready),"incomplete ferry return "+key)
	for key in s.keys():
		var bad: Dictionary=s.duplicate(true)
		bad[key]=null
		test(not City.valid(bad,f,ready),"missing "+key)
	for invalid in [{"seen":8},{"beat":1},{"tried":2},{"messages":3},{"post":3},{"picks":[0,0]},{"entry":{"slot":8}},{"ending":3}]:
		var bad: Dictionary=s.duplicate(true)
		bad.merge(invalid,true)
		test(not City.valid(bad,f,ready),"corrupted gate")
	j.store.clear()


func _boss() -> void:
	var w:=King.new()
	var rules=preload("res://combat/sparring.tres").duplicate(true)
	rules.foe_hp=300
	var hit=rules.rush.duplicate()
	hit.damage=108
	for id in [-1]+K.values():
		w.reset(rules,Vector2(160,139),false)
		w.configure(12,false,-1,0)
		w.observe(id)
		w.take_hit(hit,1)
		test(w.phase==2 and w.health==192 and not w.hit_box().has_area(),"first threshold")
		w.aim(Vector2(128,139))
		var d:=w.danger()
		var original:=w.facing
		w.contact()
		w.observe(K.HAMMER if id!=K.HAMMER else K.SKIM)
		w.aim(Vector2(284,139))
		test(w.facing==original and w.danger()==d and w.technique.kind==(id if id>=0 else K.QUAKE),"mirror lock")
		w.contact()
		w.enter(King.Mode.REST)
		test(w.take_hit(hit,1)==108 and w.phase==3 and not w.hurt_box().has_area(),"second threshold")
		for n in 2:
			w.aim(Vector2(61,139))
			w.contact()
		test(w.exposed==0 and w.forced,"assisted center")
		for n in 222: w.step(1.0/60,Vector2.ZERO)
		test(w.exposed==0 and w.remove_band(w.fastener()),"no timed fallback")
		for n in [2,1]:
			w.aim(Vector2(King.POSTS[n],139))
			w.contact()
			test(not w.remove_band(Rect2(0,0,8,8)),"miss")
			test(w.exposed==n and w.remove_band(w.fastener()),"free either side")
		test(w.released==7 and not w.health and not w.hit_box().has_area(),"all pins")
	w.free()


func _initialize() -> void:
	_boss()
	for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
		for mask in 8: _route(order,mask)
	test(endings==102,"102 outcomes")
	print("M17 gates: %d checks / %d failures. 48 routes, %d outcomes."%[count,failed,endings])
	quit(1 if failed else 0)
