extends Node2D
## Lastlight at dusk. World coordinates are shared with the player's soles.
const Bake = preload("res://art/lastlight_bake.gd")
const S = preload("res://run/story.gd").Step
const INK := Color("151329")
const IVORY := Color("ffefbf")
const GOLD := Color("ffbf54")
const TEAL := Color("85ffe0")
const RED := Color("ef4934")
const BRASS := Color("c05a34")
const Rune = preload("res://art/resonance.gd")
const PALETTE := {
	"#":"17122b","n":"33223b","p":"69364e","r":"b83e36","o":"ff873f","y":"ffd671",
	"g":"3e7576","t":"71d3b2","a":"d4ffcd","w":"fff4c1","s":"d27455","h":"ffbc77",
	"m":"a96150","b":"503753","l":"b89292","v":"383958","c":"7780a2"
}
const FACE := [
	".....#####.....",
	"...##nnnnn##...",
	"..#nnbllbbnn#..",
	".#nblbbbnnnnn#.",
	".#bbnbnnnnhsn#.",
	".#nnnnnnhhhhs#.",
	".#nnpnshhh#hh#.",
	"..#nshshhh#hhh#",
	"..#nnpshhhhh##.",
	"...#nnpmsms#...",
	"....##sggta##..",
	"...#gtatgttg#..",
	"...#gattgtgn#..",
	"..#nnggggggp#..",
	"..#gggppyyyo#..",
	".#gggtngnnng#..",
	".#nggtnggggg#..",
	".#gggtnggggg#..",
	"#ngggtngggggg#.",
	"#nnggtnggnngg#.",
	"#ngnntnnngngg#.",
	".##nnnnnnnnn##.",
	"..#nn##.##nn#..",
	"..#nw##..#nw##.",
	".#####...#####."
]
var shop: Texture2D
var street: Texture2D
var horizon: Texture2D
var cast := []
var halo: Texture2D
@onready var game := get_parent()


func _ready() -> void:
	shop = Bake.new(320,180,96).inside()
	street = Bake.new(1520,180,3).village()
	horizon = Bake.new(640,180,71).sunset()
	_make_people()


func _make_people() -> void:
	for coat in [["g","t","a"],["r","o","y"],["v","c","l"],["b","l","y"]]:
		var pic := Image.create(15,25,false,Image.FORMAT_RGBA8)
		for y in FACE.size():
			for x in FACE[y].length():
				var code: String = FACE[y][x]
				if code == ".": continue
				var index := ["g","t","a"].find(code)
				pic.set_pixel(x,y,Color(PALETTE[coat[index] if index>=0 else code]))
		cast.append(ImageTexture.create_from_image(pic))
	var light := Image.create(49,49,false,Image.FORMAT_RGBA8)
	for j in 49:
		for i in 49:
			var a := pow(maxf(0,1-Vector2(i-24,j-24).length()/24.0),2)
			light.set_pixel(i,j,Color(1,1,1,a*0.65))
	halo = ImageTexture.create_from_image(light)


func box(x: int,y: int,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)


func bar(a: Vector2,b: Vector2,c: Color,w := 1) -> void:
	draw_line(a.round(),b.round(),c,w)


func point(x: int,y: int) -> void:
	var k := roundi(2*sin(game.clock*0.1))
	draw_texture(halo,Vector2(x-24,y-24+k),Color("ffad32"))
	Rune.star(self,Vector2(x,y+k),4,GOLD)
	box(x,y+k,1,1,IVORY)


func lantern(x: int,y: int,lit := true) -> void:
	var bob := roundi(sin(game.clock*0.044+x))
	box(x,y-10,1,8+bob,INK)
	y += bob
	box(x-4,y-6,9,13,INK)
	box(x-5,y-4,11,9,INK)
	box(x-4,y-4,9,9,BRASS if lit else Color("62405a"))
	box(x-3,y-5,7,11,GOLD if lit else Color("473753"))
	box(x-1,y-4,3,9,IVORY if lit else Color("755263"))
	box(x-4,y-3,9,1,BRASS)
	box(x-4,y+3,9,1,BRASS)
	box(x-1,y+6,2,5,RED)
	if lit: draw_texture(halo,Vector2(x-24,y-24),Color("ff7827"))


func person(x: int,y: int,id: int,face := 1,arm := 0,shade := false) -> void:
	var bob := roundi(sin(game.clock*0.067+x)*0.65)
	var tint := Color("030018cb") if shade else Color.WHITE
	draw_set_transform(Vector2(x,y),0,Vector2(face,1))
	var h := 25 if id == 0 or id == 3 else 21
	draw_texture_rect(cast[id],Rect2(-7,-h+bob,15,h-bob),false,tint)
	if id == 0:
		box(-9,-29+bob,8,8,INK*tint)
		box(-8,-28+bob,6,4,Color("735066")*tint)
		box(-10,-24+bob,9,1,GOLD*tint)
		box(-11,-25+bob,2,3,RED*tint)
	elif id == 1:
		box(-10,-20+bob,17,3,RED*tint)
		box(-10,-20+bob,4,6,BRASS*tint)
		box(-7,-20+bob,14,1,GOLD*tint)
		box(-11,-14+bob,4,2,GOLD*tint)
	elif id == 3:
		box(-11,-23+bob,22,3,INK)
		box(-9,-25+bob,17,3,BRASS)
		box(-6,-27+bob,11,2,GOLD)
	var hand := Vector2(4+arm,-7-mini(arm,7))
	bar(Vector2(0,-12),hand,INK*tint,6)
	bar(Vector2(0,-13),hand,(Color("579998") if id==0 else Color("983e3c"))*tint,4)
	box(int(hand.x),int(hand.y)-2,3,4,Color("ffb576")*tint)
	draw_set_transform(Vector2.ZERO)


func _shop() -> void:
	draw_texture(shop,Vector2.ZERO)
	for x in [42,74,198,282]: lantern(x,43)
	person(70,139,0,1,8)
	var swing := sin(game.clock*0.078)
	for i in 2:
		bar(Vector2(87,124),Vector2(93+4*swing+i*3,107+i*3),GOLD)
	for i in 6:
		var d: int = (int(game.clock/2.0)+i*7)%38
		box(31+roundi(5*sin(d*0.15)),94-d,3,1,Color(1,0.8,0.6,0.5-d/80.0))
	if game.scene_step == S.HOME:
		var k: float = game.age/38.0 if game.movie=="nut" else 0
		var pos := Vector2(112+42*k,112+27*k*k)
		draw_circle(pos,3,INK)
		draw_circle(pos,2,BRASS)
		box(int(pos.x)-1,int(pos.y)-1,2,1,GOLD)
		lantern(187,105)
		point(187,86)
	else:
		box(250,55,4,84,Color("ffae4a"))
		point(269,96)
	for i in 16:
		box((i*53+int(game.clock*0.2))%314,35+(i*77+int(4*sin(game.clock*0.03+i)))%99,1,1,GOLD)


func _bell(x: int,y: int) -> void:
	box(x-4,y-35,9,9,INK)
	box(x-2,y-34,5,5,BRASS)
	for i in 30:
		var w := 10+int(pow(float(i)/29,3)*9)-maxi(0,3-i)
		box(x-w-2,y-29+i,2*w+5,1,INK)
		box(x-w,y-30+i,2*w+1,1,Color("824038"))
		box(x-w,y-30+i,5,1,Color("da7535"))
		box(x-w+2,y-30+i,2,1,GOLD)
		box(x+5,y-30+i,w-5,1,Color("492236"))
	for j in [-27,-22,-5,0]:
		var width := 13 if j<-10 else 19
		box(x-width-1,y+j-2,width*2+2,5,INK)
		box(x-width,y+j-2,width*2,3,BRASS)
		box(x-width,y+j-2,width*2-3,1,GOLD)
		box(x-width+2,y+j-2,5,1,IVORY)
	Rune.star(self,Vector2(x,y-13),5,GOLD)


func _bridge() -> void:
	var x := 192+roundi(game.mark_ticks*0.33)
	box(190,115,4,24,BRASS)
	box(x-12,119,25,4,INK)
	box(x-11,119,23,2,GOLD)
	box(x-6,108,12,21,INK)
	box(x-5,109,10,18,Color("e19a42"))
	for i in 4: box(x-5,113+i*4,10,1,WOOD_COLOR)
	if game.mark_ticks: Rune.star(self,Vector2(x-8,120),5,IVORY)
	for i in 3:
		var k: int = game.echo - 9*i
		var p := 223+22*i
		var tilt := k>0 and k%24>10
		person(p,139+(3 if i==2 and k in range(1,11) else 0),2 if i!=1 else 1,-1,5 if tilt else 0)
		bar(Vector2(p-5,129),Vector2(p-17 if tilt else p-9,124 if tilt else 115),GOLD,2)
	person(337,139,3,-1,5)
	if game.scene_step == S.STREET: point(337,96)


const WOOD_COLOR := Color("683139")


func _disaster() -> void:
	var n: int = game.scene_step
	var falling: bool = game.movie=="fall"
	var down := n >= S.TABLE
	var t: int = game.age if falling else 0
	var y := 135 if down else 80+roundi(55*pow(clampf((t-14)/30.0,0,1),2))
	for i in [-1,1]:
		var a: int = 629+i*6
		bar(Vector2(a,38),Vector2(a+i*mini(12,t) if falling else a,45 if falling or down else y-31),INK,2)
		if falling and t<45:
			box(a+i*int(t*0.66),45+int(t*t*0.04),4,4,BRASS)
	_bell(629,y)
	if falling and t>=44:
		for i in 26:
			var u := (t-44)/40.0
			box(629+roundi((i-13)*6*u),137-roundi((i%5+1)*19*u*(1-u)),3,2,BRASS if i%2 else GOLD)
	if down or falling:
		var push := maxi(0,roundi(13*sin(clampf((game.clock%54)/28.0,0,1)*PI)))
		if game.movie=="hand":
			push = 13
			var start: Vector2 = game.hero.position - Vector2(0,10)
			var end := start.lerp(Vector2(680,125),smoothstep(1,12,game.age))
			bar(start,end,INK,6)
			bar(start,end,Color("689cc5"),4)
			draw_circle(end,2,IVORY)
		if falling: push = 13 if t in range(18,39) else 0
		var sx := 660 if down else 603+roundi(57*smoothstep(16,46,t))
		person(sx,139,0,1,push)
		if down:
			var phase: float = game.age/46.0 if game.movie=="hand" else 0
			var q := 677+int(109*phase)
			var py := 124-int(46*phase)
			bar(Vector2(658,136),Vector2(q,py),INK,2)
			bar(Vector2(q,py),Vector2(862,68),INK,2)
			bar(Vector2(862,68),Vector2(957,19),INK,2)
			if n<=S.TRACE:
				person(q,py,0,1,push,true)
				bar(Vector2(q+8+push,py-36),Vector2(q+8+push,py+6),INK,3)
			for i in 3:
				var u := fmod(game.clock*0.009+i/3.0,1.0)
				box(677+int(u*185),124-int(u*56),2,2,TEAL)
			var marks := 17 if n>=S.HAND else 3
			if game.movie=="table": marks = mini(16,3+int(game.age/3.0))
			for i in marks:
				box(602+i*3+int(i/5.0)*2,95+(i%2),1,5,IVORY)
			if game.movie=="hand" and game.age>=16:
				var slip := smoothstep(16,46,game.age)
				var p := Vector2(675,124).lerp(Vector2(865,83),slip)
				box(int(p.x)-5,int(p.y)-4,11,7,IVORY)
				box(int(p.x)+1,int(p.y)-2,3,3,RED)
			var dx := 48 if n>=S.HAND else int(game.age*1.04) if game.movie=="table" else 0
			for j in [704,725]: box(j+dx,126,4,13,WOOD_COLOR)
			box(699+dx,123,35,5,INK)
			box(700+dx,123,33,2,BRASS)
			if n>=S.HAND:
				box(681,120,5,14,Color("e49765"))
			if n<=S.TRACE: person(743+dx,139,1,-1,4)
			if n==S.TABLE: point(717,112)
			if n==S.HAND: point(666,99)
	elif game.talk=="late":
		person(603,139,0,1,8)
		for i in 3: person(469+16*i,139,1 if i==1 else 2)


func _gate() -> void:
	var n: int = game.scene_step
	if n==S.SLIP:
		box(986,130,18,8,INK)
		box(987,131,16,6,IVORY)
		box(999,133,3,3,RED)
		point(995,116)
	if n in [S.SLIP,S.SWORD,S.TAG,S.LATCH]:
		person(1098,139,1,-1,6)
		if n==S.SWORD: point(1098,99)
	if game.movie=="throw":
		var t: float = game.age/46.0
		var pos := Vector2(1087,125).lerp(game.hero.position-Vector2(0,10),t)
		pos.y -= roundf(42*sin(t*PI))
		bar(pos-Vector2(0,6),pos+Vector2(0,6),GOLD,3)
		bar(pos-Vector2(6,3),pos+Vector2(6,-3),TEAL,3)
		draw_texture(halo,pos-Vector2(24,24),TEAL)
	if n<=S.LATCH:
		var lift := mini(65,game.age*2) if game.movie=="open" else 0
		for i in 6:
			box(1258+i*6,73,5,66-lift,INK)
			box(1259+i*6,73,1,66-lift,WOOD_COLOR)
		box(1253,116-lift,45,6,INK)
		box(1253,117-lift,45,2,BRASS)
		box(1272,115-lift,9,8,GOLD)
		if n==S.LATCH: point(1276,100)
	if n==S.TAG:
		box(1202,129,11,9,BRASS)
		box(1204,130,7,5,GOLD)
		point(1207,117)
	if n>=S.LETTER:
		person(1324,139,1,1,4)
		box(1344,122,4,17,INK)
		box(1361,122,4,17,INK)
		box(1340,120,30,4,BRASS)
		box(1345,116,12,4,IVORY)
		if n>=S.LEAVE:
			box(1346,112,10,3,IVORY)
			box(1359,109,7,11,GOLD)
			box(1361,115,3,3,RED)
			if n==S.LEAVE: point(1467,103)
		else: point(1352,103)


func _draw() -> void:
	if not game.is_node_ready(): return
	var n: int = game.scene_step
	if n<S.STREET:
		_shop()
	else:
		draw_texture(horizon,Vector2(roundi(game.scroll*0.74),0))
		draw_texture(street,Vector2.ZERO)
		for x in [143,388,550,862,1172,1490]:
			lantern(x,70,x!=862 or n>=S.SLIP)
		for x in [29,82,286,606,654,794,1066,1285,1396]:
			lantern(x,59)
		if game.scroll<390: _bridge()
		if game.scroll>200 and game.scroll<825: _disaster()
		if game.scroll>576: _gate()
		if n==S.TRACE: point(862,103)
		if n==S.BRIDGE and not game.talk and not game.movie: point(629,103)
		if n==S.ARMED: point(1170,103)
		for i in 24:
			var px: int = (i*107+int(game.clock*0.26))%321 + game.scroll
			var py := 68+(i*73+roundi(7*sin(game.clock*0.03+i)))%74
			box(px,py,2,1,GOLD if i%4 else TEAL)
	if n>=S.LAMP and n<S.ARMED:
		var pos: Vector2 = game.hero.position-Vector2(11*game.hero.facing,11)
		draw_texture(halo,pos-Vector2(24,24),Color("f78023"))
		box(int(pos.x)-2,int(pos.y)-3,5,6,GOLD)
		box(int(pos.x)-1,int(pos.y)-2,3,4,IVORY)
	if n==S.TRACE:
		box(858,85,10,6,IVORY)
		box(864,86,3,3,RED)
	if n==S.HOME and game.talk in ["supper","mark"] and game.page>=2:
		point(239,98 if game.page>=4 else 111)
