extends "res://art/pixels.gd"
## A 38 x 46 illuminated miniature. Aliases follow the six chapter scripts.
## Bake open and closed eyes on demand, using only the plate's own seed.
const CAST := {
	"LI":"li","RL":"li","FL":"li","KL":"li",
	"SANG":"sang","FS":"sang","KS":"sang",
	"PIP":"pip","RP":"pip","FP":"pip","KP":"pip",
	"KEEPER":"hedor","KH":"hedor","SA":"sattin","KT":"sattin",
	"RW":"reed","KR":"reed","RO":"orsen","FO":"orsen","KO":"orsen",
	"MAN":"ferry","KM":"mi","RC":"worker","KW":"shift","RT":"apprentice",
	"PORT":"dock","WIND":"pilot","DAM":"gauge",
	"PAPER":"note","LEDGER":"ledger","CHART":"map","FM":"plate",
	"FN":"forge","RN":"village","KN":"village","KD":"gate"
}
const INK:=0x111128
const BRASS:=0xcb6339
const HONEY:=0xffc254
const WHITE:=0xfff1ba
const SEA:=0x74ffe0
const COLORS:={
	"sang":[0x22555d,0x70d9ab],"pip":[0xa33239,0xff8340],"reed":[0x13606c,0x91ded2],
	"sattin":[0x8b233f,0xf75941],"hedor":[0x30365b,0x9abbca],"orsen":[0x64233d,0xf29643],
	"mi":[0x473856,0xd28a60],"shift":[0x4e3b61,0xe5844c],"apprentice":[0x226575,0x77c4ce],
	"ferry":[0x3b395a,0x9aa0ce],"dock":[0x974339,0xffbe62],"pilot":[0x296090,0x89edff],
	"gauge":[0x28707b,0xe0d585],"worker":[0x594269,0xfe9e69]
}
static var plates: Dictionary = {}


func portrait(key: String, ticks: int) -> Texture2D:
	var role: String = CAST[key]
	var blink: bool = (ticks+role.length()*17)%187 < 6 and (role in COLORS or role=="li")
	var id:=role+("!" if blink else "")
	if not plates.has(id):
		var tone:=0x473351
		if role in ["li","sang","reed","pilot","orsen","shift"]: tone=0x245368
		img.fill(ink(INK))
		for j in 44:
			box(1,j+1,36,1,ink(tone).lerp(ink(0x16152f),snappedf(j/44.0,0.12)).to_rgba32()>>8)
		oval(19,21,15,15,0x91524b)
		oval(19,21,14,14,0xdb7c47)
		oval(19,21,13,13,0x72394c)
		for p in [Vector2i(4,10),Vector2i(32,6),Vector2i(34,28)]:
			box(p.x-1,p.y,3,1,HONEY)
			box(p.x,p.y-1,1,3,WHITE)
		if role=="li": _li(blink)
		elif role in COLORS: _person(role,blink)
		else: _token(role)
		for x in [1,32]:
			box(x,1,5,1,HONEY)
			box(x,44,5,1,BRASS)
		for x in [1,36]:
			box(x,1,1,4,BRASS)
			box(x,41,1,4,BRASS)
		plates[id]=tex()
	return plates[id]


func _mantle(dark: int, light: int) -> void:
	oval(18,44,17,12,INK)
	oval(18,44,15,10,dark)
	line(5,40,12,35,light,2)
	line(26,36,31,39,light)
	box(8,31,21,6,INK)
	box(9,32,19,4,light)
	line(10,34,20,39,dark,2)
	line(25,34,15,39,INK,2)
	line(27,34,16,40,light)
	box(14,38,5,5,INK)
	box(15,39,3,3,HONEY)
	dot(15,39,WHITE)


func _li(blink: bool) -> void:
	_mantle(0x284776,0x73bece)
	# Red plume, scarf and the cutaway visor of the village practice helm.
	for i in 6:
		box(3+i*2,4+absi(2-i),6,6-floori(i*0.5),0x8c243c)
		box(4+i*2,3+absi(2-i),5,4,0xea4431)
	box(7,4,7,1,0xff9041)
	box(14,8,6,6,INK)
	box(15,9,4,5,HONEY)
	oval(19,23,13,12,INK)
	oval(19,22,12,11,0x345388)
	oval(21,21,11,10,0x72bcdd)
	oval(22,19,9,8,0xb5e5ee)
	box(17,14,5,2,0xfffee7)
	box(15,16,3,2,0xfffee7)
	box(13,20,21,10,INK)
	box(15,19,16,2,0x4777af)
	box(19,29,13,2,0x496385)
	for x in [19,29]:
		box(x,24 if blink else 22,3,1 if blink else 5,SEA)
		if not blink: box(x+1,22,2,2,0xf2fff0)
	oval(10,24,4,5,0x30436c)
	oval(10,23,3,4,BRASS)
	oval(10,22,2,2,HONEY)
	box(10,32,19,4,0xce2b37)
	box(18,32,11,1,0xff7545)
	line(10,33,2,37,0xf5432e,3)
	line(9,35,6,43,0xa72a32,2)


func _person(role: String, blink: bool) -> void:
	var coat: Array=COLORS[role]
	var elder:=role in ["sang","hedor","reed","orsen","mi","ferry"]
	var hair:=0x332039
	var glint:=0x80516a
	if role in ["hedor","reed","mi"]:
		hair=0x50506c
		glint=0xa9b9c3
	if role in ["sattin","pip","dock"]:
		hair=0x672234
		glint=0xe35434
	if role=="orsen":
		hair=0x2e253e
		glint=0x745173
	if role in ["sang","shift","apprentice"]:
		oval(10,11,7,7,INK)
		oval(10,11,6,6,hair)
		line(5,11,8,7,glint)
		line(5,15,14,12,coat[1],2)
	oval(17,23,13,15,INK)
	oval(17,23,12,14,hair)
	_mantle(coat[0],coat[1])
	oval(20,23,10,11,0xb25546)
	oval(22,22,9,10,0xf3955b)
	oval(24,22,7,9,0xffbe77)
	box(30,23,2,3,0xffbe77)
	oval(12,24,2,3,0xe68156)
	dot(12,24,0x993f40)
	# Hair is swept over the far eyebrow. Lantern light rims the near cheek.
	oval(16,16,11,6,hair)
	line(12,22,26,14,hair,2)
	line(14,21,21,17,0xab594b)
	line(8,16,13,12,glint,2)
	box(13,12,6,1,glint)
	line(23,15,30,19,hair)
	box(17,22,4,1,0x603040)
	box(27,21,3,1,0x603040)
	for x in [19,28]:
		if blink: box(x-1,25,3,1,INK)
		else:
			box(x,23,2,3,INK)
			dot(x+1,23,WHITE)
	box(23,29,4,1,0x923849)
	box(16,27,3,1,0xe77653)
	if elder: box(16,25,2,1,0xae604a)
	if role in ["mi","ferry","hedor","orsen"]:
		line(14,27,20,33,hair,2)
		line(20,33,28,31,hair,2)
		line(17,28,23,27,glint)
		box(25,27,6,1,glint)
	if role=="sang":
		line(3,14,17,8,HONEY)
		box(3,13,3,3,HONEY)
		line(12,21,12,29,glint)
		box(12,28,2,3,SEA)
		line(18,15,12,20,0xb59087)
	elif role in ["pip","worker","shift","apprentice"]:
		box(5,15,24,4,coat[1])
		box(9,15,13,1,WHITE)
		line(6,16,2,23,coat[1],2)
		if role=="pip":
			line(11,16,7,6,HONEY,2)
			line(11,17,15,6,0xff703e,2)
	elif role in ["ferry","dock","pilot","gauge"]:
		box(7,10,20,6,coat[0])
		box(5,14,25,3,coat[1])
		box(6,14,22,1,HONEY)
		box(4,17,30,2,INK)
	elif role=="sattin":
		line(5,12,28,16,0xbc243e,4)
		line(6,12,29,16,0xff773d)
		line(10,14,4,4,WHITE,2)
		line(11,13,4,9,0xffce7b,2)
		line(6,17,14,22,INK,2)
		line(15,22,28,18,INK)
		oval(19,24,3,3,INK)
		box(12,28,2,4,HONEY)
	elif role=="reed":
		line(5,15,19,4,WHITE,2)
		line(6,10,16,16,SEA,2)
		for i in 5: oval(8,24+4*i,3,2,glint if i%2 else hair)
		line(23,14,11,20,glint,2)
	elif role=="hedor":
		box(7,10,21,8,0x293453)
		box(5,16,25,3,HONEY)
		box(7,16,20,1,WHITE)
		oval(18,13,4,5,BRASS)
		oval(18,13,2,3,HONEY)
		box(7,19,4,10,0x6d82a1)
	elif role=="orsen":
		for i in 4:
			var x:=7+i*6
			box(x,6+i%2*4,4,11-i%2*4,0xc66d35)
			box(x,6+i%2*4,2,10-i%2*4,HONEY)
			box(x,6+i%2*4,4,2,WHITE)
		box(6,14,24,5,BRASS)
		box(6,15,24,2,HONEY)
		box(18,14,5,5,INK)
		box(19,14,3,4,SEA)


func _token(role: String) -> void:
	if role in ["note","ledger","map","plate"]:
		box(7,8,24,31,INK)
		box(8,9,22,29,BRASS)
		box(9,10,20,26,0xe6a261 if role=="plate" else WHITE)
		for i in 5: box(12,14+i*3,11-i%3*2,1,0x98604b)
		if role=="note":
			for i in 6: oval(11+i*3,25+absi(3-i),1,1,0xc4282b)
			oval(19,31,5,3,0xc4282b)
			line(21,29,17,34,WHITE)
		elif role=="map": line(10,34,28,12,0x127083,2)
		else: box(13,30,11,3,0xbd482f)
	else:
		box(12,14,14,18,INK)
		box(14,15,10,16,BRASS)
		box(15,17,8,12,HONEY)
		box(17,18,4,10,WHITE)
		line(19,4,19,12,HONEY)
		box(10,12,18,3,INK)
		box(10,31,18,3,INK)
		box(17,34,4,7,BRASS)
		if role!="village":
			for x in [9,28]: box(x,6,1,32,HONEY)
