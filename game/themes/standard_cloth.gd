extends Sprite3D

# Each faction shares a loop. A travelling wave starts at the fixed hoist.
const COUNT=28
var frames=[]
var phase=0.
var index=0

static func cloth(field,relation,own,angle):
	var img=Image.create(112,112,false,Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var ink=Color("281917")
	var gold=Color("ffd783")
	img.fill_rect(Rect2i(9,5,8,107),ink)
	img.fill_rect(Rect2i(11,5,3,107),gold)
	for y in 11:
		img.fill_rect(Rect2i(13-mini(y,10-y),y,1+2*mini(y,10-y),1),gold)
	for x in range(16,111):
		var t=float(x-16)/95.
		var a=t*TAU*1.14-angle
		var wave=roundi(t*(9.*sin(a)+2.4*sin(2.*a+.4)))
		var fold=field.darkened(.24*(.5+.5*cos(a)))
		var top=14+wave
		var bottom=top+52-roundi(t*7.)
		var tail=maxi(0,x-77)
		var gap=roundi(tail*.54)
		var mid=(top+bottom)>>1
		for s in [-1,1]:
			var y0=top if s<0 else mid+gap
			var y1=mid-gap if s<0 else bottom
			if gap==0:
				if s>0:continue
				y1=bottom
			var h=y1-y0+1
			img.fill_rect(Rect2i(x,y0,1,h),ink)
			if h>2 and x>=18:img.fill_rect(Rect2i(x,y0+1,1,h-2),gold)
			if h>5 and x>=20:img.fill_rect(Rect2i(x,y0+3,1,h-5),fold)
		if own and abs(x-50)<=13:
			var half=13-abs(x-50)
			img.fill_rect(Rect2i(x,42+wave-half,1,half*2+1),ink)
			if half>=3:img.fill_rect(Rect2i(x,45+wave-half,1,half*2-5),Color.WHITE)
	for y in range(79,98):
		var length=57-absi(y-88)
		img.fill_rect(Rect2i(16,y,length,1),ink)
		if y>=82 and y<=94:img.fill_rect(Rect2i(17,y,length-4,1),relation)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func weave(field,relation,own,still):
	var loop=[]
	for j in (1 if still else COUNT):
		loop.append(cloth(field,relation,own,TAU*j/COUNT))
	return loop

func setup(loop,plot):
	frames=loop
	texture=frames[0]
	phase=float(plot%7)*.09

func _ready():
	set_process(frames.size()>1)

func _process(delta):
	phase=fposmod(phase+delta*.73,1.)
	var next=int(phase*frames.size())
	if index!=next:
		index=next
		texture=frames[index]
