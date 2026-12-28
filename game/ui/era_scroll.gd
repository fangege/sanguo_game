extends RefCounted

# One shared title painting. Only the header, scenery, portrait crops, gilded
# fittings and footer are sampled. Campaign text and selection are live.
const DRILLS=["六角演武","守城演武","攻城演武","援军演武","演武"]
const PEOPLE=["董卓 · 袁绍 · 孙坚 · 曹操","吕布 · 刘备 · 孙策 · 袁术","魏 · 蜀 · 吴 · 公孙渊 · 孟获"]
const GOLD=Color("ffdd96")
const BASE=Color("0b2929")
var atlas
var tried=false
var selected=1
var popup=""

func image(h,to,source,tint=Color.WHITE):
	h.draw_texture_rect_region(atlas,to,source,tint)

func label(h,x,y,title,size,color):
	var f=h.serif
	var width=f.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pos=Vector2(round(x-width*.5),y)
	h.draw_string(f,pos+Vector2(1,2),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("160c07ce"))
	h.draw_string(f,pos,title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw(h):
	if not tried:
		tried=true
		atlas=h.menu.art.texture("res://data/menu_era.bin",0)
		if atlas and atlas.get_size()!=Vector2(1672,941):atlas=null
	if atlas:
		image(h,Rect2(0,0,1440,153),Rect2(0,0,1672,177))
		image(h,Rect2(0,153,1440,526),Rect2(0,177,1672,610))
		# Natural strips of sky, mist and water between the scrolls.
		image(h,Rect2(530,153,381,31),Rect2(615,170,442,6))
		image(h,Rect2(509,184,49,477),Rect2(600,236,14,505))
		image(h,Rect2(882,184,50,477),Rect2(1053,236,14,505))
		image(h,Rect2(165,670,1110,10),Rect2(192,790,1288,10))
		image(h,Rect2(0,679,1440,131),Rect2(0,787,1672,154))
	else:
		h.draw_texture_rect(h.realm,Rect2(0,0,1440,810),false)
		h.print_name(Vector2(720,73),"三 国 乱 世",65,Color("11272b"),6)
		h.print_name(Vector2(720,132),"选 择 时 代",22,Color("11272b"),3)
		h.draw_rect(Rect2(0,680,1440,130),BASE)
	for i in 3:scroll(h,i)
	var links=[
		[Rect2(65,693,204,94),"档案","加载档案"],
		[Rect2(271,693,201,94),"展开/演武","演武 ▾"],
		[Rect2(525,700,390,86),"出卷","选择势力  ›"],
		[Rect2(986,693,194,94),"展开/主题","主题 ▾"],
		[Rect2(1184,693,210,94),"配色","势力配色"]]
	for item in links:
		var rect=item[0]
		if not atlas:
			if item[1]=="出卷":h.draw_rect(rect,h.cinnabar)
			label(h,rect.get_center().x,751,item[2],26,GOLD)
		if rect.has_point(h.g.mouse) or item[1]=="展开/"+popup:
			h.draw_rect(rect.grow(-8),Color("ffd47a20"))
			h.draw_rect(rect.grow(-8),Color("ffe0a795"),false,1.5)
		h.buttons.append([rect,item[1]])
	if popup:dropdown(h)

func scroll(h,i):
	var year=h.s.eras.YEARS[i]
	var era=h.s.eras.data.eras[year]
	var x=[346,720,1094][i]
	var on=selected==i
	var rect=Rect2(x-164,184,328,478)
	var hot=not popup and rect.has_point(h.g.mouse)
	var shade=[Color("301c15"),Color("2b2014"),Color("102422")][i]
	var rim=GOLD if on else Color("d9ac65") if hot else Color("946635")
	h.draw_rect(rect,shade)
	if atlas:
		# Use a neutral frame even on the middle scroll. The gold rim moves
		# with the selection, independently of the underlying brushwork.
		var sx=[220,648,1085][i]
		var sy=[222,210,222][i]
		image(h,Rect2(x-161,187,322,258),Rect2(sx,sy,368,301 if i==1 else 286))
		for j in 40:
			h.draw_rect(Rect2(x-161,365+j*2,322,2),Color(shade,float(j)/39.))
	for j in range(6,0,-1):
		if on or hot:h.draw_rect(rect.grow(j),Color(GOLD,(.15 if on else .05)*(7-j)),false,1.)
	h.draw_rect(rect,rim,false,3. if on else 2.)
	h.draw_rect(rect.grow(-5),rim,false,1.)
	for y in [185,663]:
		if atlas:image(h,Rect2(x-181,y-10,362,20),Rect2(193,205,420,23))
		else:h.draw_rect(Rect2(x-172,y-4,344,8),rim)
	for sign_x in [-1,1]:
		var foot=Vector2(x+sign_x*153,650)
		h.draw_polyline(PackedVector2Array([foot+Vector2(-sign_x*19,0),foot,foot+Vector2(0,-19),foot+Vector2(-sign_x*6,-19),foot+Vector2(-sign_x*6,-6),foot+Vector2(-sign_x*14,-6),foot+Vector2(-sign_x*14,-13)]),rim,1.7,true)
	if not on and not hot:h.draw_rect(rect,Color("0b0c0d2b"))
	if on:
		h.draw_rect(rect.grow(-2),Color("fff3c1"),false,2.)
		for d in [17,13,7]:
			var p=Vector2(x,179)
			h.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*d,p+Vector2.RIGHT*d,p+Vector2.DOWN*d,p+Vector2.LEFT*d]),Color("773406") if d==13 else GOLD)
	label(h,x,466,"公元 "+year+" 年",23,Color("f8e5bc"))
	for y in [481,550]:
		h.draw_line(Vector2(x-121,y),Vector2(x+121,y),Color("d3a96895"),1.3)
	label(h,x,534,era.title,44,GOLD if on else Color("ffe9ba"))
	label(h,x,582,PEOPLE[i],19,Color("f4e2c0"))
	label(h,x,621,"%d 个可选势力"%h.s.eras.campaigns[year].starts.size(),21,GOLD)
	h.draw_line(Vector2(x-64,639),Vector2(x+64,639),rim)
	h.draw_circle(Vector2(x,639),4,rim)
	h.buttons.append([rect.grow(6),"画卷/"+str(i)])

func dropdown(h):
	var practice=popup=="演武"
	var options=DRILLS if practice else h.g.styles.themes.keys()
	var x=262 if practice else 968
	var y=683-options.size()*48
	h.buttons.clear()
	h.draw_rect(Rect2(x-5,y-5,238,693-y),BASE)
	h.draw_rect(Rect2(x-5,y-5,238,693-y),GOLD,false,1.5)
	for i in options.size():
		var id=options[i]
		var title=["六角演武 · 推荐   F3","RTS 守城   F5","RTS 攻城   F6","RTS 援军   F7","RTS 野战   F8"][i] if practice else ("◆ " if h.g.styles.current==id else "")+h.g.styles.themes[id].title
		var r=Rect2(x,y+i*48,228,48)
		if practice and i==0:h.draw_rect(r,h.cinnabar)
		if r.has_point(h.g.mouse):h.draw_rect(r,Color("366159"))
		h.center(x+114,r.position.y+10,title,20,GOLD)
		h.buttons.append([r,id if practice else "主题/"+id])
	h.buttons.append([Rect2(0,0,1440,810),"收卷"])

func handle(g,key):
	popup=""
	if key.begins_with("展开/"):popup=key.get_slice("/",1)
	elif key.begins_with("画卷/"):selected=clampi(int(key.get_slice("/",1)),0,2)
	elif key=="出卷":g.choose_opening(selected)
	elif key!="收卷":return false
	g.hud.buttons.clear()
	g.hud.queue_redraw()
	return true
