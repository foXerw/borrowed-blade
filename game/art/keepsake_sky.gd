extends "res://art/pixels.gd"
## Small prints for the notebook. The bottom strip is a reflection made
## from the same skyline, broken by short ripples of light.
const DARK := 0x10152b
const NIGHT := 0x1b203b
const BRICK := 0x462946
const RUST := 0x974344
const GOLD := 0xffb64f
const MILK := 0xfff3b1
const ICE := 0x7be8dc
const HORIZON := 72
const SKY := [
	[0x172844,0x914661,0xff9950],[0x202450,0x645492,0xff8068],
	[0x222853,0xad4353,0xffbf5c],[0x112e50,0x227185,0xffbe86],
	[0x211638,0x992f44,0xff802e],[0x162445,0x585189,0xf7a967],
	[0x243258,0xd65d51,0xffd981],[0x294368,0x4995a0,0xffdf98],
	[0x273561,0xcb6278,0xffcd71]]


func _mix(a: int,b: int,t: float) -> int:
	return ink(a).lerp(ink(b),t).to_rgba32()>>8


func print_scene(scene: int) -> Texture2D:
	var palette: Array = SKY[scene]
	for y in 73:
		var j := int(y>=36)
		var t := snappedf((y-j*36)/36.0,0.125)
		box(0,y,320,1,_mix(palette[j],palette[j+1],t))
	for i in 66:
		dot(rand(0,319),rand(0,41),[MILK,0xc3a4af,0xa27593][i%3])
	var sun: int = [210,221,175,114,181,106,212,145,172][scene]
	var high := 40 if scene<6 else 53
	for r in [32,26,21]:
		oval(sun,high,r,r,_mix(palette[1],palette[2],1.0-(r-20)*0.055))
	oval(sun,high,19,19,MILK)
	oval(sun,high+1,18,18,0xffdb82)
	for i in 31:
		var y := rand(18,59)
		var x := rand(0,299)
		var w := rand(9,42)
		box(x,y,w,1,_mix(palette[2],palette[1],0.32))
		if i%3==0: box(x+5,y-2,8,2,palette[1])
	for layer in 2:
		var ridge := _mix(palette[1],NIGHT,0.38+layer*0.28)
		for x in 320:
			var y := 52 + 8*layer + roundi(sin(x*0.045+layer)*6+cos(x*0.1+layer*2)*3)+rand(-1,1)
			box(x,y,1,73-y,ridge)
		for i in 36:
			var x := rand(0,315)
			var y := rand(49+layer*7,66)
			box(x,y,rand(3,10),73-y,ridge)
			if i%3==1: box(x+2,y+2,1,3,GOLD)
	match scene:
		0:
			_town(54)
			_bridge(123,61)
			_house(42,45,48)
			_house(93,54,23)
			_house(266,52,36)
			_line_of_lamps(0,22,81,30)
		1:
			_town(62)
			_bridge(168,55)
			_tower(124,13)
			_tower(61,32)
		2:
			_ship(91,70,true)
			_ship(249,66,false)
			_ship(292,72,true)
		3:
			_house(214,55,60)
			_house(274,62,27)
			_reeds(0,61)
			_reeds(250,319)
			_boat(145,72)
		4:
			_town(58)
			_wheel(121,48,27)
			_wheel(244,61,23)
			for x in [58,87,154,206,280]:
				_chain(x,rand(30,55))
		5:
			_tower(252,22)
			_gate(179,42)
			_tower(42,31)
		6:
			_town(54)
			_bridge(134,58)
			_house(68,42,62)
			box(62,44,13,28,0xa14236)
			box(63,46,11,26,MILK)
			box(66,50,1,21,GOLD)
			_line_of_lamps(93,26,149,36)
		7:
			_house(63,70,45)
			_house(230,68,46)
			_boat(157,62)
			_reeds(271,319)
		8:
			_house(255,48,45)
			_bridge(145,61)
			_tower(92,23)
			_line_of_lamps(48,9,268,19)
	for y in range(73,img.get_height()):
		var sample_y := maxi(0,72-(y-73)*2)
		var bias := rand(-3,3)
		for x in 320:
			var c := img.get_pixel(clampi(x+bias,0,319),sample_y)
			img.set_pixel(x,y,c.lerp(ink(DARK),0.37+minf((y-73)*0.015,0.58)))
		for i in 3:
			box(sun+rand(-20,16),y,rand(2,9),1,GOLD if i==2 else BRICK)
	for i in 74:
		box(rand(0,316),rand(72,img.get_height()-1),rand(3,15),1,[NIGHT,DARK,0x55557a][i%3])
	return tex()


func _roof(x: int,y: int,w: int) -> void:
	for j in 7:
		box(x-w-j,y+j,2*(w+j),1,DARK)
	box(x-w-8,y+6,2*w+16,2,DARK)
	box(x-w-6,y+5,2*w+12,1,0x814047)
	box(x-w-8,y+4,3,2,GOLD)
	box(x+w+5,y+4,3,2,GOLD)


func _house(x: int,y: int,w: int) -> void:
	var r := int(w*0.5)
	box(x-r,y,w,HORIZON-y+1,NIGHT)
	for a in range(x-r+3,x+r-3,6):
		box(a,y+2,4,6,GOLD)
		box(a+1,y+3,1,5,MILK)
		box(a,y+4,4,1,RUST)
	_roof(x,y-7,r-2)
	box(x+r-8,y-14,4,10,DARK)


func _town(y: int) -> void:
	for x in range(4,320,26): _house(x,y+rand(0,5),rand(17,24))


func _tower(x: int,y: int) -> void:
	box(x-13,y+20,27,53-y,DARK)
	box(x-10,y+20,21,53-y,BRICK)
	box(x-7,y+21,15,52-y,NIGHT)
	box(x-1,y-8,2,25,DARK)
	box(x-2,y-7,5,3,GOLD)
	for i in [-1,1]:
		box(x+i*13-1,y+6,3,17,DARK)
		box(x+i*9-1,y+29,2,10,GOLD)
	oval(x,y+13,5,5,RUST)
	box(x-5,y+13,11,5,GOLD)
	box(x-7,y+17,15,2,0xffd579)
	box(x-1,y+19,3,2,NIGHT)
	_roof(x,y,13)
	_roof(x,y+22,17)


func _line_of_lamps(a: int,b: int,c: int,d: int) -> void:
	for x in range(a,c+1):
		var t := float(x-a)/(c-a)
		var y := roundi(lerpf(b,d,t)+sin(PI*t)*10)
		dot(x,y,DARK)
		if (x-a)%15==7:
			box(x,y,1,12,RUST)
			box(x-2,y+2,5,7,RUST)
			box(x-1,y+2,3,6,GOLD)
			box(x,y+3,1,4,MILK)


func _bridge(x: int,y: int) -> void:
	for i in range(-66,67):
		var h := y+int(i*i/360.0)
		box(x+i,h,1,4,DARK)
		dot(x+i,h-4,DARK)
		if i%10==0: box(x+i,h-5,2,8,DARK)
		if i%30==0:
			box(x+i,h,4,18,DARK)
			box(x+i,h-9,2,4,GOLD)


func _ship(x: int,y: int,burn: bool) -> void:
	for i in 8: box(x-27+i,y-7+i,54-2*i,1,DARK)
	box(x-2,y-53,3,49,DARK)
	box(x-16,y-46,36,2,NIGHT)
	line(x-1,y-48,x-22,y-9,NIGHT)
	for j in 31:
		var w := 10+roundi(sin(j*0.1)*8)
		box(x-w+4,y-44+j,2*w,1,0xffde91 if not burn else BRICK)
		if j%7==0: box(x-w+4,y-44+j,2*w,1,RUST)
	if burn:
		for i in 17:
			var z := x+rand(-19,20)
			var h := rand(4,18)
			line(z,y-8,z+4,y-8-h,0xfb4e32,3)
			line(z,y-8,z+3,y-7-h,GOLD)
			dot(z+5,y-13-h,MILK)


func _boat(x: int,y: int) -> void:
	for i in 5: box(x-18+i,y-4+i,36-i*2,1,DARK)
	box(x-12,y-13,24,9,BRICK)
	box(x-8,y-11,5,6,GOLD)
	box(x-15,y-14,30,3,NIGHT)
	line(x+17,y-17,x+10,y,DARK)
	box(x+14,y-14,4,4,MILK)


func _reeds(a: int,b: int) -> void:
	for i in 36:
		var x := rand(a,b)
		var y := rand(54,69)
		line(x,72,x+6,y,0x17455a)
		line(x+6,y,x+9,y-3,MILK if i%3==0 else ICE)


func _wheel(x: int,y: int,r: int) -> void:
	oval(x,y,r,r,DARK)
	oval(x,y,r-3,r-3,RUST)
	oval(x,y,r-5,r-5,NIGHT)
	for n in 12:
		var d := Vector2.from_angle(n*PI/6.0)
		line(x,y,x+roundi(d.x*r),y+roundi(d.y*r),DARK,3)
		box(x+roundi(d.x*(r-4)),y+roundi(d.y*(r-4)),2,2,GOLD)
	oval(x,y,9,9,BRICK)
	oval(x,y,6,6,GOLD)
	oval(x,y,4,4,DARK)


func _chain(x: int,y: int) -> void:
	box(x,0,2,y,DARK)
	for j in range(0,y,6):
		box(x-1,j,4,4,NIGHT)
		box(x,j,2,3,RUST)
	box(x-4,y,10,9,DARK)
	box(x-3,y+7,8,2,GOLD)


func _gate(x: int,y: int) -> void:
	for i in [-1,0,1]:
		var a: int = x+i*34
		box(a-15,y,30,30,BRICK)
		for j in range(-13,14,4): box(a+j,y,2,31,DARK)
		box(a-16,y-6,33,6,NIGHT)
		oval(a,y-8,6,6,0xb6503e)
		oval(a,y-8,4,4,GOLD)
		box(a-1,y-13,2,12,DARK)
	box(x-60,y-2,120,4,DARK)
