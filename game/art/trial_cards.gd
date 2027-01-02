extends "res://art/pixels.gd"
## The two bookends of the portrait rail, plus an anonymous sealed tag.
const NIGHT := 0x0e152b
const GOLD := 0xffb754
const HOT := 0xfff2ae
const COPPER := 0xbc5037
const JADE := 0x7cf4df


func seal() -> Texture2D:
	img.fill(ink(NIGHT))
	for j in 20:
		line(1,j*2+3,36,j*2+3,0x1b263f)
	for x in [2,34]:
		box(x,2,2,42,0x314360)
	box(18,0,2,17,0x956446)
	for y in 10:
		var half := 9-y
		for sign_y in [-1,1]:
			box(18-half,22+y*sign_y,half*2+2,1,0x384465)
			dot(18-half,22+y*sign_y,0x966349)
			dot(19+half,22+y*sign_y,0x966349)
	box(18,32,2,7,0x813c41)
	box(17,37,4,4,0xb4543a)
	box(16,41,6,1,0xd0884e)
	box(16,18,6,5,0xd5a160)
	box(17,19,4,4,NIGHT)
	box(14,22,10,5,0xc48756)
	box(18,23,2,3,NIGHT)
	return tex()


func warden() -> Texture2D:
	img.fill(ink(NIGHT))
	box(1,1,36,44,0x204058)
	oval(19,20,16,16,0x3e8888)
	oval(19,20,14,14,0x16314b)
	oval(19,44,18,12,NIGHT)
	oval(19,44,16,10,0x435779)
	for x in [5,26]:
		box(x,36,7,8,0x919db5)
		box(x,35,7,2,JADE)
	box(13,9,12,5,COPPER)
	box(16,5,6,8,GOLD)
	box(18,4,2,9,HOT)
	oval(19,23,12,13,NIGHT)
	oval(19,22,10,10,0x7285a1)
	box(19,13,6,15,0x455276)
	box(12,21,15,11,NIGHT)
	for x in [12,21]:
		box(x,23,6,2,JADE)
		box(x,29,6,2,0x405375)
	box(7,19,24,2,0xaebcd7)
	box(18,13,3,14,GOLD)
	box(18,14,1,8,HOT)
	box(9,33,21,3,COPPER)
	box(12,36,15,2,GOLD)
	return tex()


func circuit() -> Texture2D:
	img.fill(ink(NIGHT))
	box(1,1,36,44,0x512841)
	oval(19,20,16,16,COPPER)
	oval(19,20,15,15,0x291d38)
	for x in [5,11,17,23,29]:
		var y := 9 + absi(17-x)
		box(x+1,y-3,2,4,GOLD)
		box(x-1,y,6,7,NIGHT)
		box(x,y+1,4,4,0xf85b35)
		box(x+1,y+1,2,5,HOT)
		box(x+1,y+7,2,4,COPPER)
	for i in 3:
		box(17-i*3,19+i*3,4+i*6,4,GOLD)
	box(15,27,8,9,COPPER)
	box(18,22,2,13,HOT)
	box(10,32,18,3,GOLD)
	box(12,32,14,1,HOT)
	box(17,36,4,2,GOLD)
	return tex()
