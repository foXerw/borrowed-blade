extends Node2D
## Cut-pixel key art, assembled in depth order. Coordinates refer to a 320 x 180 canvas.
const Pixels = preload("res://art/pixels.gd")
const Rune = preload("res://art/resonance.gd")
const NIGHT := 0x080d20
const INDIGO := 0x1d2541
const BLUE := 0x38446a
const SKY := 0x6991ae
const SILVER := 0xabdbe0
const FROST := 0xfff8d9
const BRASS := 0x8b3b28
const GOLD := 0xf7a037
const SUN := 0xffdd71
const CLOTH := 0x810f35
const RED := 0xd92b31
const FIRE := 0xff6533
var p: Pixels
var portrait: Texture2D
var elapsed := 0.0


func _ready() -> void:
	p = Pixels.new(160, 180, 471)
	_cape()
	_casque()
	_collar()
	_blade()
	portrait = p.tex()
	p = null


func _shape(rgb: int, v: Array) -> void:
	var top := 180
	var bottom := 0
	for i in range(1, v.size(), 2):
		top = mini(top, v[i])
		bottom = maxi(bottom, v[i])
	for y in range(maxi(0, top), mini(180, bottom)):
		var cuts: Array[int] = []
		for i in range(0, v.size(), 2):
			var a: int = v[i-1]
			var b: int = v[i+1]
			if (a <= y) != (b <= y):
				cuts.append(roundi(lerpf(v[i-2], v[i], float(y-a) / (b-a))))
		cuts.sort()
		for j in range(0, cuts.size(), 2):
			p.box(cuts[j], y, cuts[j+1] - cuts[j], 1, rgb)


func _cape() -> void:
	_shape(NIGHT, [0,65, 19,69, 37,84, 65,108, 98,111, 144,180, 0,180])
	_shape(CLOTH, [0,67, 17,71, 46,96, 53,125, 0,104])
	_shape(RED, [0,68, 17,71, 52,104, 14,86, 0,86, 14,80, 0,78])
	_shape(FIRE, [0,68, 17,71, 38,91, 13,74])
	_shape(CLOTH, [0,110, 22,108, 57,114, 48,178, 0,180])
	_shape(RED, [0,110, 25,106, 53,114, 13,119, 0,128, 21,121, 0,138])
	_shape(NIGHT, [0,157, 30,124, 79,118, 117,180, 0,180])
	_shape(BLUE, [72,124, 93,118, 130,180, 78,180])
	_shape(INDIGO, [75,135, 100,138, 113,180, 68,180])
	_shape(SKY, [99,139, 123,160, 131,180, 119,180])


func _casque() -> void:
	# Frayed gold crest, lit along the upper edge.
	_shape(NIGHT, [1,54, 10,35, 25,23, 46,18, 66,21, 79,32, 85,51, 66,52, 50,40, 29,43, 7,59, 12,47])
	_shape(BRASS, [5,48, 17,31, 40,20, 64,23, 78,35, 82,48, 70,51, 56,38, 32,39, 14,51, 22,37])
	_shape(GOLD, [7,45, 22,27, 43,20, 62,23, 74,32, 79,44, 62,33, 37,31, 17,40, 29,31])
	_shape(SUN, [20,30, 42,20, 62,23, 75,35, 56,26, 44,25, 34,30, 35,26])
	_shape(FROST, [39,22, 46,19, 63,23, 69,28, 55,23])
	_shape(SUN, [0,45, 12,32, 13,32, 7,41])
	p.line(37,36,26,42,GOLD,2)
	_shape(NIGHT, [53,40, 81,34, 92,49, 55,60])
	_shape(GOLD, [56,41, 79,36, 86,43, 59,53])
	p.line(56,41,78,36,FROST,2)
	_shape(NIGHT, [26,79, 30,61, 43,47, 69,39, 95,39, 112,48, 120,63, 121,75, 116,94, 118,112, 92,126, 55,122, 28,104])
	_shape(BLUE, [27,80, 33,61, 47,48, 76,40, 95,41, 113,52, 119,73, 113,96, 110,108, 79,119, 45,110])
	_shape(SKY, [34,74, 46,53, 60,45, 94,41, 112,51, 119,70, 88,73, 46,92, 60,74, 40,87])
	_shape(SILVER, [39,68, 53,50, 71,43, 96,41, 113,52, 117,66, 77,67, 56,79, 69,60])
	_shape(FROST, [53,52, 72,43, 95,41, 112,51, 115,61, 104,56, 78,57, 88,50, 68,54, 72,49])
	_shape(SKY, [93,41, 99,42, 109,53, 113,66, 108,65, 103,54])
	_shape(BLUE, [84,42, 92,41, 102,51, 109,67, 98,69, 100,61, 95,48])
	_shape(SILVER, [86,41, 91,41, 99,51, 104,64, 101,65, 97,51])
	p.line(55,62,62,56,FROST,2)
	p.line(47,65,52,60,SILVER)
	p.line(77,63,83,61,FROST)
	p.line(80,65,83,64,FROST)
	_shape(INDIGO, [29,83, 66,73, 122,64, 115,97, 70,107, 41,101])
	_shape(NIGHT, [47,80, 98,70, 121,68, 114,94, 72,100, 49,95])
	for x in [73,106]:
		p.oval(x,86 if x == 73 else 82,9,10,0x102442)
		p.oval(x,86 if x == 73 else 82,6,8,0x156076)
		p.box(x-3,78 if x == 73 else 76,7,14,0x25edcf)
		p.box(x-2,79 if x == 73 else 77,5,10,0xe5ffdf)
	_shape(BLUE, [61,94, 86,99, 117,89, 116,108, 93,121, 74,115])
	_shape(SKY, [66,96, 91,99, 117,89, 114,107, 92,116])
	_shape(SILVER, [91,99, 117,89, 114,105, 99,111])
	p.line(91,99,116,89,FROST,2)
	for x in [98,103,108]:
		p.line(x,102 - (x-98)/2.5,x+1,107 - (x-98)/2.5,BLUE,2)
	_shape(NIGHT, [38,83, 74,57, 101,66, 123,61, 124,70, 97,84, 71,74, 52,98])
	_shape(BRASS, [39,82, 73,59, 100,68, 122,62, 122,69, 98,81, 71,72, 53,94])
	_shape(GOLD, [42,82, 73,59, 99,68, 122,62, 122,67, 98,78, 70,68, 51,87])
	_shape(SUN, [55,71, 73,59, 99,68, 122,62, 99,72, 73,64])
	p.line(99,68,121,62,FROST,2)
	p.line(73,59,84,63,FROST,2)
	_shape(NIGHT, [27,87, 47,69, 64,75, 68,104, 53,111, 29,103])
	_shape(BLUE, [30,87, 47,72, 62,76, 65,103, 54,108, 31,101])
	_shape(SKY, [48,73, 62,76, 66,104, 53,102])
	for r in [13,10,8,5,3]:
		p.oval(47,88,r,r,{13:NIGHT,10:GOLD,8:BRASS,5:INDIGO,3:SUN}[r])
	p.line(41,80,49,78,FROST,2)
	p.box(47,86,2,2,FROST)


func _collar() -> void:
	_shape(NIGHT, [15,105, 27,98, 47,100, 88,109, 119,102, 123,114, 98,136, 74,144, 17,125])
	_shape(CLOTH, [18,106, 31,100, 78,111, 119,104, 120,115, 99,134, 76,141, 18,122])
	_shape(RED, [21,105, 32,100, 82,111, 119,104, 102,115, 70,122, 108,120, 77,136, 51,122, 78,125])
	_shape(FIRE, [42,103, 83,110, 119,104, 99,112, 87,110, 64,114])
	p.line(107,106,117,104,SUN,2)
	p.line(84,128,96,125,FIRE,2)
	_shape(NIGHT, [0,162, 17,131, 35,122, 50,122, 76,139, 86,180, 0,180])
	_shape(BLUE, [0,165, 20,132, 39,124, 54,127, 74,142, 78,179, 0,180])
	_shape(SKY, [5,158, 20,132, 39,124, 52,126, 73,141, 68,152, 53,142, 26,142])
	_shape(SILVER, [16,142, 26,128, 44,124, 61,131, 71,140, 38,134])
	p.line(44,125,60,131,FROST,2)
	_shape(INDIGO, [0,174, 22,149, 48,144, 66,153, 72,180, 0,180])
	_shape(BRASS, [6,163, 30,142, 56,143, 74,157, 74,164, 53,148, 32,147])
	p.line(31,142,56,143,SUN,2)
	p.line(56,143,72,154,GOLD,2)


func _blade() -> void:
	_shape(NIGHT, [73,180, 101,149, 128,79, 140,57, 139,87, 115,156, 113,180])
	_shape(SKY, [96,170, 131,78, 139,61, 137,86, 109,169])
	_shape(SILVER, [96,168, 131,78, 139,61, 135,82, 101,168])
	_shape(FROST, [116,127, 131,78, 139,61, 117,127])
	_shape(BLUE, [107,166, 134,87, 135,94, 110,166])
	p.line(115,145,133,94,0x4dfff3,2)
	p.line(117,139,130,102,FROST)
	_shape(NIGHT, [78,117, 109,145, 147,143, 135,157, 113,160, 95,179, 85,168, 96,151, 79,134])
	_shape(BRASS, [80,121, 109,147, 144,145, 134,155, 113,158, 98,170, 90,166, 98,149, 82,133])
	_shape(GOLD, [80,121, 109,147, 144,145, 132,151, 108,154, 87,135])
	p.line(109,146,142,145,SUN,2)
	p.line(81,122,98,137,SUN,2)
	for r in [11,9,6,4]:
		for k in range(-r,r+1):
			var w: int = r - absi(k)
			p.box(106-w,152+k,w*2+1,1,{11:NIGHT,9:GOLD,6:INDIGO,4:0x43ffce}[r])
	p.box(105,149,3,4,FROST)


func _process(dt: float) -> void:
	elapsed += dt
	queue_redraw()


func _draw() -> void:
	draw_texture(portrait, Vector2.ZERO)
	var shine := maxi(0, roundi(5*sin(2*elapsed)))
	if shine:
		Rune.star(self, Vector2(117,64), shine, Color("fffbd7"))
	var t := fmod(elapsed * 0.42, 1.0)
	Rune.star(self,Vector2(114 + 23*t,145 - 76*t), 1 + roundi(2*sin(t*PI)), Color("dbfff5"))
	for i in 21:
		var k := fmod(elapsed*0.16 + i*0.37, 1.0)
		var at := Vector2((57*i)%148 + sin(k*6+i)*6, 183 - k*174).round()
		draw_rect(Rect2(at, Vector2(1+i%2,1)), Color(1,0.72,0.36, sin(k*PI)))
