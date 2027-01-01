extends SceneTree
const Cart=preload("res://run/reed_cart.gd")
const S=Cart.Stop
var checks:=0
var failures:=0


func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)


func _initialize() -> void:
	for rate in [30,60,120]:
		_run(rate)
	print("M15 cart: %d checks / %d failures"%[checks,failures])
	quit(1 if failures else 0)


func _run(rate: int) -> void:
	var c:=Cart.new()
	var dt:=1.0/rate
	for i in rate:
		c.tick(dt,Vector2(c.x-20,c.height()),-1,true)
		c.tick(dt,Vector2(c.x+24,c.height()-25),-1,true)
	check(c.x==870 and not c.join_worker(),"only push from the rear")
	for n in [S.BANK,S.HELPING,S.SECOND]:
		check(c.stop==n,"start slope")
		var start:=c.x
		var feet:=Vector2(start+Cart.HANDLE,c.height())
		for i in rate:
			feet.x=c.tick(dt,Vector2(feet.x-95*dt,c.height()),-1,true)
		check(c.x<start and c.x>Cart.STOPS[n+1],"midway")
		var reload:=Cart.new()
		check(reload.restore(c.stop) and reload.x==start,"resume from chock")
		for i in rate*4: c.tick(dt,Vector2.ZERO,0,false)
		check(c.x==start and not c.lift_latch(185,true),"rollback without skipping")
		feet.x=start+Cart.HANDLE
		for i in rate*7:
			feet.x=c.tick(dt,Vector2(feet.x-95*dt,c.height()),-1,true)
			if c.stop!=n: break
		check(c.stop==n+1,"reach next chock")
		if n==S.BANK:
			for i in rate: c.tick(dt,Vector2(c.x+24,c.height()),-1,true)
			check(c.x==646 and c.join_worker() and not c.join_worker(),"helper needed only once")
	for i in rate*6: c.tick(dt,Vector2(185,61),0,true)
	check(c.stop==S.HELD and c.x==293,"worker waits for the player")
	check(not c.lift_latch(185,false) and not c.lift_latch(260,true),"must reach upper latch")
	check(c.lift_latch(185,true) and not c.lift_latch(185,true),"open once")
	for i in rate*6: c.tick(dt,Vector2(185,61),0,true)
	check(c.stop==S.PARKED and c.x==130 and c.height()==85,"helper parks cart")
	check(not c.restore(-1) and not c.restore(99) and c.stop==S.PARKED,"reject invalid stop")
