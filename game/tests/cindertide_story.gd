extends SceneTree
## Every order of the three coasts and every choice of single/relay fights.
const Sea=preload("res://run/cindertide_story.gd")
const Tower=preload("res://run/belltower.gd")
const Voyage=preload("res://run/voyage.gd")
const Weave=preload("res://run/weave.gd")
const Room=preload("res://run/encounter.gd")
const Rules=preload("res://combat/sparring.tres")
const S=Sea.Step
var checks:=0
var failed:=0


func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL: ",label)


func _initialize() -> void:
	for a in 3:
		for b in 3:
			if a==b: continue
			for pairs in 8:
				run([a,b,3-a-b],pairs)
	check(checks>0,"all courses executed")
	print("M14 chart: %d checks / %d failures. 48 courses."%[checks,failed])
	quit(1 if failed else 0)


func run(order: Array,pairs: int) -> void:
	var tower:=Tower.new()
	tower.start(pairs%3,1,pairs%5,94810+pairs)
	var sea:=Sea.new()
	check(not sea.embark(tower.state),"locked before sailing")
	tower.state.mark=Tower.Mark.SAILED
	tower.state.items=[5,2,3,0]
	var before:=tower.state.duplicate(true)
	check(sea.embark(tower.state) and sea.state.slot==1,"inherit move")
	for i in 3:
		var island: int=order[i]
		check(sea.choices().size()==3-i and sea.land(island),"choose coast")
		check(not sea.land(island) and not sea.project_chart(),"no out of order landing")
		for fight in 2:
			var paired:=fight==1 and bool(pairs & (1<<i))
			var preview:=sea.encounter(paired)
			check(sea.engage(paired) and sea.encounter()==preview,"lock preview")
			check(preview.has("partner")==paired,"single or relay")
			if paired:
				check(preview.partner.style!=preview.style and preview.partner.style in Voyage.PAIRS[island] and preview.style in Voyage.PAIRS[island],"local pair")
			else:
				check(preview.style==Voyage.PAIRS[island][fight],"signature enemy")
			var room:=Room.new(preview)
			check(room.prepare(Rules).foe_hp==preview.hp,"combat parameters")
			sea.won(47,-1)
			var offers:=sea.offers()
			check(offers.size()==(4 if paired else 3),"size")
			if not fight:
				check(offers.any(func(id):return Weave.family(id)==island) or Weave.counts(sea.state.items)[island]==4,"regional family")
			check(sea.choose(offers.front()) and not sea.choose(offers.front()),"reward once")
			check(sea.evidence()==order.slice(0,i),"no premature evidence")
			if not fight:
				check(not sea.work((island+1)%3) and sea.work(island),"only work locally")
		check(not sea.collect((island+1)%3) and sea.collect(island),"only local facts")
		check(sea.evidence()==order.slice(0,i+1) and not sea.collect(island),"evidence once")
		check(not sea.project_chart() and sea.resupply(i==1) and not sea.resupply(),"dock once")
		if i<2: check(not sea.project_chart() and island not in sea.choices(),"no early conclusion")
	check(sea.project_chart() and not sea.project_chart(),"overlay once")
	check(not sea.pull(Sea.Cable.SHIP_WALL),"inspect both ropes first")
	sea.probe(Sea.Cable.SHIP_WALL)
	sea.probe(Sea.Cable.RETURN_WHEEL)
	check(not sea.pull(Sea.Cable.RETURN_WHEEL) and sea.state.step==S.WALL,"float reset")
	check(sea.pull(Sea.Cable.SHIP_WALL) and not sea.pull(Sea.Cable.SHIP_WALL),"wrong second")
	check(sea.pull(Sea.Cable.SHIP_WALL) and sea.pull(Sea.Cable.RETURN_WHEEL),"open a single notch")
	if pairs%2: _side(sea)
	check(sea.engage(true) and sea.encounter().style==5 and not sea.encounter().elite,"admiral")
	sea.won(17,4)
	check(not sea.release(false) and sea.release(true) and not sea.release(true),"wait for third lamp")
	if not pairs%2: _side(sea)
	check(sea.state.step==S.STAIRS and tower.state==before,"preserve prior save")


func _side(sea: Sea) -> void:
	check(sea.anchor(0,true) and not sea.anchor(0,false),"unsafe release")
	check(sea.anchor(0,true) and sea.anchor(1,true) and sea.anchor(0,false),"first handoff")
	check(not sea.anchor(1,false) and sea.state.ratchet==1,"ratchet retained")
	check(sea.anchor(0,true) and sea.anchor(1,false) and sea.winch(),"second handoff")
	check(not sea.anchor(0,true),"one winch")
