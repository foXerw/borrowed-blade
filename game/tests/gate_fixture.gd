extends RefCounted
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


static func _seed(prefix: String,test: Callable,order: Array,ready: int) -> Journal:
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
	test.call(old.sea.embark(old.chapter.state),"voyage")
	var s:=old.sea.state
	s.isles=order
	s.ratchet=2 if ready & 2 else 0
	s.stage=6
	s.step=C.STAIRS
	s.probed=3
	s.briefed=true
	s.items=[1,4] if ready%2 else []
	test.call(old.river.start(s),"v4 river")
	var r:=old.river.state
	r.step=R.END
	r.stop=Stop.PARKED
	r.boards=3
	r.bowls=2
	r.homes=3
	r.hp=51
	r.slot=K.SNIP if ready%2 else -1
	r.knots=5 if ready & 4 else 0
	test.call(old.foundry.start(r),"M16")
	old.foundry.state.merge({"step":F.END,"prepared":true,"seen":3,"weights":[3,3],
		"slot":K.HAMMER if ready%2 else -1,"picks":[1,0,3,2,6,10]},true)
	old.city.start(old.foundry.state)
	old.checkpoint()
	test.call(old.problem==OK,"write foundry checkpoint")
	return old


static func complete(prefix: String,test: Callable,order: Array,ready: int) -> Journal:
	var j:=_seed(prefix,test,order,ready)
	var city:=j.city
	var s:=city.state
	var f:=j.foundry.state
	var k:=city.kitchen
	test.call(City.gear(j.chapter.state,j.sea.state,j.river.state)==ready,"three devices")
	s.step=P.TABLES
	s.tier=ready%5
	s.style=ready%3
	test.call(city.pick(ready%3) and not city.pick(0),"kitchen pair")
	test.call(k.knock() and k.reply() and k.read_bundle(0) and k.read_bundle(1),"two tables")
	s.table=k.snapshot()
	test.call(city.engage() and City.valid(s,f,ready),"smith entrance")
	test.call(not city.victory(0,-1) and city.victory(74,-1),"retry")
	test.call(k.read_bundle(2),"read third")
	for n in order: test.call(k.pull(n),"pull once")
	test.call(k.inscribe(),"write")
	s.table=k.snapshot()
	s.step=P.GALLERY
	test.call(city.pick(1) and City.valid(s,f,ready),"gallery")
	for i in order: test.call(city.simulate(i,ready)==(i!=2 or ready==7),"test gates")
	s.step=P.LOWER
	test.call(City.valid(s,f,ready) and city.engage() and city.victory(70,K.QUAKE),"lower")
	s.messages=4
	s.step=P.UPPER
	test.call(city.engage() and city.victory(71,K.SKIM),"upper")
	s.step=P.GATE
	test.call(city.pick(0) and not city.pick(1),"last pair")
	test.call(city.engage() and City.valid(s,f,ready),"boss")
	test.call(city.encounter().slot==K.SKIM,"boss held")
	test.call(city.victory(1,K.HAMMER) and not city.victory(100,-1),"unique victory")
	s.step=P.CHOOSE
	j.checkpoint()
	return j
