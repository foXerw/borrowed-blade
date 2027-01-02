extends SceneTree
const Journal=preload("res://run/story.gd")
const City=Journal.Citadel
const Forge=Journal.Foundry
const P=City.Step
const C=Journal.Sea.Step
const F=Forge.Step
const M=Journal.Tower.Mark
const R=Journal.River.Step
const Stop=Journal.River.Cart.Stop
const King=preload("res://actors/warden/orsen.gd")
const K=King.K
const S=Journal.Step
var prefix:="user://testing/mornings-%d"%OS.get_process_id()
var count:=0
var failed:=0
var endings:=0


func test(ok: bool,why: String) -> void:
	count+=1
	if not ok:
		failed+=1
		printerr("FAIL: ",why)


func _seed(order: Array,ready: int) -> Journal:
	var old:=Journal.new(prefix)
	old.store.clear()
	old=Journal.new(prefix)
	old.begin()
	for i in S.BATTLE: old.advance()
	old.victory(-1,false)
	for i in 3: old.advance()
	old.leave(0)
	old.start_tower(0,0)
	old.chapter.state.seed=75103
	old.chapter.state.mark=M.SAILED
	old.chapter.state.items=[1,4]
	old.chapter.state.hp=31
	old.chapter.state.bell=4 if ready & 1 else 0
	test(old.sea.embark(old.chapter.state),"voyage")
	var s:=old.sea.state
	s.isles=order
	s.ratchet=2 if ready & 2 else 0
	s.stage=6
	s.step=C.STAIRS
	s.probed=3
	s.briefed=true
	s.items=[1,4] if ready%2 else []
	test(old.river.start(s),"v4 river")
	var r:=old.river.state
	r.step=R.END
	r.stop=Stop.PARKED
	r.boards=3
	r.bowls=2
	r.homes=3
	r.hp=51
	r.slot=K.SNIP if ready%2 else -1
	r.knots=5 if ready & 4 else 0
	test(old.foundry.start(r),"M16")
	old.foundry.state.merge({"step":F.END,"prepared":true,"seen":3,"weights":[3,3],
		"slot":K.HAMMER if ready%2 else -1,"picks":[1,0,3,2,6,10]},true)
	old.city.start(old.foundry.state)
	old.checkpoint()
	test(old.problem==OK,"write foundry checkpoint")
	return old


func _route(order: Array,ready: int) -> void:
	var j:=_seed(order,ready)
	var city:=j.city
	var s:=city.state
	var f:=j.foundry.state
	var k:=city.kitchen
	test(City.gear(j.chapter.state,j.sea.state,j.river.state)==ready,"three devices")
	s.step=P.TABLES
	s.tier=ready%5
	s.style=ready%3
	test(city.pick(ready%3) and not city.pick(0),"kitchen pair")
	test(k.knock() and k.reply() and k.read_bundle(0) and k.read_bundle(1),"two tables")
	s.table=k.snapshot()
	test(city.engage() and City.valid(s,f,ready),"smith entrance")
	test(not city.victory(0,-1) and city.victory(74,-1),"retry")
	test(k.read_bundle(2),"read third")
	for n in order: test(k.pull(n),"pull once")
	test(k.inscribe(),"write")
	s.table=k.snapshot()
	s.step=P.GALLERY
	test(city.pick(1) and City.valid(s,f,ready),"gallery")
	for i in order: test(city.simulate(i,ready)==(i!=2 or ready==7),"test gates")
	s.step=P.LOWER
	test(City.valid(s,f,ready) and city.engage() and city.victory(70,K.QUAKE),"lower")
	s.messages=4
	s.step=P.UPPER
	test(city.engage() and city.victory(71,K.SKIM),"upper")
	s.step=P.GATE
	test(city.pick(0) and not city.pick(1),"last pair")
	test(city.engage() and City.valid(s,f,ready),"boss")
	test(city.encounter().slot==K.SKIM,"boss held")
	test(city.victory(1,K.HAMMER) and not city.victory(100,-1),"unique victory")
	s.step=P.CHOOSE
	j.checkpoint()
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
