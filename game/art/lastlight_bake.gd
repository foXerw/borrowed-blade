extends "res://art/pixels.gd"
## Static planes are baked once, with a private seed. Lanterns, people,
## the moving bell, reflections and the black thread live in lastlight.gd.
const INK := 0x15152c
const WOOD := 0x713741
const WINE := 0x44243b
const BRASS := 0xcb6640
const LIT := 0xffbe61


func wash(y: int, last: int, c: int, d: int) -> void:
	for j in range(y,last):
		img.fill_rect(Rect2i(0,j,img.get_width(),1),ink(c).lerp(ink(d),snappedf(float(j-y)/(last-y),0.035)))


func glow(x: int,y: int,r: int,tint: int,power := 0.65) -> void:
	for j in range(maxi(0,y-r),mini(img.get_height(),y+r)):
		for i in range(maxi(0,x-r),mini(img.get_width(),x+r)):
			var k := maxf(0,1.0-Vector2(i-x,j-y).length()/r)
			var c := img.get_pixel(i,j)
			if c.a > 0:
				img.set_pixel(i,j,c.lerp(ink(tint),snappedf(k*k*power,0.025)))


func sunset() -> Texture2D:
	wash(0,56,0x29214e,0x9d4864)
	wash(56,124,0x9d4864,0xffbe69)
	wash(124,180,0x783950,0x18132d)
	for i in 180:
		dot(rand(0,639),rand(0,72),0xe79786 if i%4 else 0xffe398)
	for x in [178,528]:
		glow(x,58,66,0xff9351,0.95)
		oval(x,58,27,27,0xffae58)
		oval(x,57,26,26,0xffdf83)
		oval(x,55,24,23,0xffeb9d)
		for i in 22:
			var u := rand(-33,36)
			box(x+u,47-roundi(u*0.31)+rand(-2,2),rand(1,5),2,0xd4786b)
	for i in 34:
		var x := rand(0,639)
		var y := rand(28,99)
		for j in 5:
			box(x+rand(-22,16),y+rand(-3,3),rand(9,36),rand(1,3),0xcc6062 if y>54 else 0x914266)
		box(x-27,y+5,49,1,0xf2916e)
	for row in 3:
		var tint: int = [0x9e4461,0x633353,0x392446][row]
		for x in range(-30,700,3):
			var y := 75+row*17+roundi(8*sin(x*0.06+row)+7*sin(x*0.024+row*3))+rand(0,4)
			box(x,y,4,130-y,tint)
		for i in 28:
			var x := rand(0,639)
			var y := rand(79,106)+row*9
			box(x-7,y,15,130-y,tint)
			for j in 7:
				box(x-11+j,y-j,23-j*2,1,tint)
			for j in 4:
				box(x-5+j*3,y+3,1,rand(1,5),LIT if rand(0,2) else BRASS)
	for x in [292,459]:
		box(x-8,48,17,72,0x542a54)
		for y in [45,58,72]:
			for j in 8:
				box(x-15+j,y-j,31-j*2,2,0x492850)
			for j in 4:
				box(x-6+j*4,y+2,2,6,0xef804c)
		line(x,40,x,27,0x442541)
		oval(x,28,2,2,LIT)
		line(x+1,29,x+18,32,0xc04a4c,2)
	wash(128,180,0x8b4561,0x101a35)
	for i in 390:
		box(rand(0,639),rand(129,178),rand(2,17),1,[0xf38b66,0x42284b,0x342241][rand(0,2)])
	return tex()


func timber(x: int,y: int,w: int,h: int) -> void:
	box(x,y,w,h,INK)
	box(x+1,y+1,w-2,h-2,WINE)
	box(x+2,y+1,2,h-2,WOOD)
	box(x+1,y+2,1,h-4,BRASS)
	for j in range(y+4,y+h-5,14):
		box(x+3,j,1,6,0x502236)
	for j in [y+2,y+h-6]:
		box(x-1,j,w+2,4,INK)
		box(x,j+1,w,1,0x8e4541)
		dot(x+2,j+2,LIT)


func window(x: int,y: int,w: int,h: int) -> void:
	box(x-3,y-3,w+6,h+7,INK)
	box(x-1,y-1,w+2,h+2,BRASS)
	box(x,y,w,h,0xf68b39)
	box(x,y+5,w,h-6,0xffc353)
	for j in range(2,w-1,6):
		box(x+j,y,2,h,0x82333a)
		box(x+j+2,y+2,1,h-4,0xffea82)
	for j in [y+3, y+h-6]:
		box(x,j,w,2,0x923132)
	box(x-4,y+h+2,w+8,1,BRASS)
	glow(x+int(w/2.0),y+int(h/2.0),w,0xff8120,0.42)


func roof(x: int,y: int,w: int) -> void:
	for i in range(-12,w+12,5):
		var d := maxi(0,16-mini(i,w-i))
		var top := y-int(d*d*0.013)
		box(x+i,top,5,11,INK)
		box(x+i,top,4,6,0x384363)
		box(x+i,top,4,1,0xad6570)
		box(x+i,top+4,1,3,0x51577b)
		box(x+i,top+9,3,1,0xb4523e)
		if i%3 == 0:
			box(x+i,top+11,3,3,WOOD)


func house(x: int,y: int,w: int) -> void:
	box(x,y,w,140-y,0x52283d)
	for j in range(y+12,135,6):
		box(x,j,w,1,WINE)
		box(x,j+1,w,1,WOOD)
	for i in range(x+13,x+w-20,32):
		window(i,y+19,19,20)
	for i in [x,x+w-8]:
		timber(i,y,8,140-y)
	roof(x,y,w)
	# Upturned lifeboat lashed to the ridge.
	var m := x+int(w/2.0)
	for j in range(-36,37):
		var h := int(sqrt(1.0-pow(j/36.0,2))*12)
		box(m+j,y-h-3,1,h+3,INK)
		box(m+j,y-h-3,1,2,BRASS)
		if h>3:
			box(m+j,y-h,1,2,WOOD)
	for j in [-19,17]:
		line(m+j,y-14,m+j+3,y+1,0xe19351,2)


func boards(x: int,end: int,y: int) -> void:
	for i in range(x,end,18):
		box(i,y,17,8,INK)
		box(i,y,17,2,0xd67445)
		box(i,y+2,16,2,0x8c3f40)
		box(i+2,y,12,1,0xffbd69)
		box(i+3,y+5,rand(4,10),1,WOOD)
		dot(i+1,y+1,INK)


func crate(x: int,y: int,w: int,h: int) -> void:
	box(x,y,w,h,INK)
	box(x+1,y+1,w-2,h-2,BRASS)
	box(x+3,y+3,w-6,h-6,WINE)
	line(x+3,y+3,x+w-5,y+h-5,0xa95334,2)
	line(x+3,y+h-4,x+w-5,y+2,0xcf7540,2)
	box(x+2,y+1,w-3,1,LIT)


func inside() -> Texture2D:
	wash(0,139,0x18132c,0x853339)
	for i in range(10,139,8):
		box(0,i,320,2,0x311a33)
		for j in 7:
			box(rand(0,315),i+rand(2,6),rand(4,19),1,0x623040)
	for x in [5,62,159,232,299]:
		timber(x,9,12,134)
	for i in 16:
		box(i*21,19,17,12,0x221731)
		box(i*21,20,2,9,WOOD)
	box(0,28,320,7,INK)
	box(0,33,320,1,BRASS)
	for x in [91,118,145]:
		window(x,49,20,35)
	for j in 3:
		line(14,38+j*7,55,38+j*7,0x30203a,4)
	box(22,52,23,83,INK)
	for i in range(52,114,6):
		box(23,i,21,5,0x45304a)
	box(9,111,51,25,INK)
	box(16,114,34,19,0xad3931)
	oval(32,126,14,9,0xff722c)
	oval(32,126,8,7,0xffd751)
	oval(32,106,19,9,INK)
	box(11,101,43,2,BRASS)
	box(18,98,28,3,0x332036)
	box(30,95,5,4,INK)
	glow(33,125,61,0xff5e18,0.85)
	# Lampmaker's workbench and tools.
	for y in [65,89,112]:
		box(174,y,55,5,INK)
		box(175,y,54,1,BRASS)
		for i in range(5):
			var h := rand(6,12)
			box(181+i*9,y-h,6,h,WINE)
			box(182+i*9,y-h,2,h,0xb74d35)
			box(180+i*9,y-h,8,2,LIT)
	timber(220,109,7,31)
	box(242,47,57,92,INK)
	for i in range(5):
		box(249+i*9,54,8,84,0x773441)
		box(249+i*9,54,1,83,0xb55838)
		line(249+i*9,55,255+i*9,55,BRASS)
	for i in [57,86,121]:
		box(248,i,46,4,WINE)
		dot(251,i+1,LIT)
	oval(282,107,3,3,LIT)
	box(231,104,20,1,0x61ffdf)
	box(231,110,14,1,0xfabe53)
	box(231,123,11,1,0xfabe53)
	boards(0,320,139)
	wash(146,180,0x341b30,0x100d22)
	for j in range(147,180,6):
		box(0,j,320,1,0x582436)
	for x in [79,112]:
		timber(x,122,5,19)
	box(72,119,54,6,INK)
	box(73,119,52,2,0xff9045)
	for x in [86,112]:
		box(x-5,115,11,3,0xffedb3)
		box(x-3,118,7,1,0xc87345)
	glow(108,92,80,0xf96421,0.33)
	boards(224,245,131)
	return tex()


func village() -> Texture2D:
	for x in [12,257,734,1022,1342]:
		house(x,68 if x!=734 else 59,96)
	for x in range(0,1520,27):
		var y := 139 if x<396 or x>=522 else 155
		timber(x,y,8,45)
		line(x,y+18,x+26,y+5,INK,3)
		if y==139:
			box(x,y+8,27,38,INK)
			for k in 14:
				box(x+rand(0,20),rand(148,176),rand(3,9),2,0x31223c)
	for x in [131,376,538,877,1160,1478]:
		timber(x,55,6,84)
		box(x-19,58,42,4,INK)
		box(x-18,58,40,1,BRASS)
		line(x+5,72,x+16,61,WOOD,3)
	for x in range(0,1520,4):
		var y := 45+roundi(sin(x*0.025)*9)
		line(x,y,x+4,45+roundi(sin((x+4)*0.025)*9),0x431e37)
		if x%20==0:
			box(x,y,4,rand(3,10),0xa43339 if x%40 else 0x682848)
	for x in [583,667]:
		timber(x,25,12,117)
		line(x+5,69,625,31,INK,5)
		line(x+7,69,627,31,BRASS,1)
	roof(578,22,107)
	box(576,33,110,6,INK)
	box(576,34,110,1,0xe37847)
	for x in [1246,1293]:
		timber(x,62,12,80)
	roof(1236,51,77)
	box(1248,66,56,7,INK)
	# Bridge rail, two gaps with a walkable shallows.
	for i in range(361,560,31):
		timber(i,116,6,38)
		line(i+3,117,i+19,123,WOOD,2)
		line(i+19,123,i+34,117,WOOD,2)
	boards(0,442,139)
	boards(466,498,139)
	boards(522,1520,139)
	for i in [442,498]:
		box(i,139,24,16,0x513151)
		box(i,151,24,4,0x498599)
		box(i+2,151,16,1,0xffb45d)
	boards(442,522,155)
	crate(100,123,24,16)
	for rect in [Rect2i(787,119,31,6),Rect2i(834,99,43,6),Rect2i(900,80,45,6),Rect2i(964,103,32,6)]:
		boards(rect.position.x,rect.end.x,rect.position.y)
		line(rect.position.x+2,rect.position.y+6,rect.position.x+14,rect.position.y+16,INK,2)
	for x in [153,358,556,695,1180,1454]:
		box(x,100,2,39,INK)
		for j in 18:
			box(x+j,102+int(j/5.0),1,10-int(j/2.0),0xe24132)
	return tex()
