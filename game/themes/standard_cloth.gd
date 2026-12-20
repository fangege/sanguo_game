extends Sprite3D

# Each faction shares a loop. A travelling wave starts at the fixed hoist.
const COUNT=28
var frames=[]
var phase=0.
var index=0

const TITLES={"wei":"魏","shu":"蜀","wu":"吴","liao":"燕","bei":"汉"}

static func title(s,side):
	if side in TITLES:return TITLES[side]
	if side not in s.cfg.starts:return ""
	var lord=s.recruits.lord(s,side)
	return lord.left(2 if lord.begins_with("公孙") else 1)

# Rasterize once per loop, then bend each column with the fabric.
static func lettering(word,field):
	var mark=Image.create(56,40,false,Image.FORMAT_RGBA8)
	if word.is_empty():return mark
	var font=load("res://art/ui.otf")
	var rid=font.get_rids()[0]
	var ts=TextServerManager.get_primary_interface()
	var size=Vector2i(44,0)
	var fg=Color("201513") if field.get_luminance()>.49 else Color("fff5d6")
	var edge=Color("fff0b0") if fg.r<.5 else Color("261410")
	for i in word.length():
		var glyph=ts.font_get_glyph_index(rid,44,word.unicode_at(i),0)
		if not glyph:continue
		ts.font_render_glyph(rid,size,glyph)
		var idx=ts.font_get_glyph_texture_idx(rid,size,glyph)
		if idx<0:continue
		var atlas=ts.font_get_texture_image(rid,size,idx)
		var cut=atlas.get_region(Rect2i(ts.font_get_glyph_uv_rect(rid,size,glyph)))
		cut=cut.get_region(cut.get_used_rect())
		var w=36 if word.length()==1 else 25
		cut.resize(w,36,Image.INTERPOLATE_LANCZOS)
		var left=10 if word.length()==1 else 2+i*27
		for pass_id in 2:
			for x in w:
				for y in 36:
					var alpha=cut.get_pixel(x,y).a
					if alpha<.18:continue
					if pass_id==0:mark.fill_rect(Rect2i(left+x-1,y+1,3,3),edge)
					else:mark.set_pixel(left+x,y+2,edge.lerp(fg,minf(1.,alpha*1.35)))
	return mark

static func cloth(field,relation,own,angle,mark):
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
		if x>=21 and x<77:
			img.blend_rect(mark,Rect2i(x-21,0,1,40),Vector2i(x,mid-20))
	for y in range(79,98):
		var length=57-absi(y-88)
		img.fill_rect(Rect2i(16,y,length,1),ink)
		if y>=82 and y<=94:img.fill_rect(Rect2i(17,y,length-4,1),relation)
	if own:
		for dx in range(-8,9):
			var radius=8-absi(dx)
			img.fill_rect(Rect2i(36+dx,88-radius,1,2*radius+1),ink)
			if radius>=2:img.fill_rect(Rect2i(36+dx,90-radius,1,2*radius-3),Color.WHITE)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func weave(field,relation,own,still,word=""):
	var loop=[]
	var mark=lettering(word,field)
	for j in (1 if still else COUNT):
		loop.append(cloth(field,relation,own,TAU*j/COUNT,mark))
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
