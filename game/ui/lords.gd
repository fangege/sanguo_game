extends RefCounted

const INK=Color("102d30")
const GOLD=Color("f1d595")
const DARK=Color("36271e")
const PORTRAITS=["董卓","曹操","袁绍","袁术","孙坚","刘备","刘表","刘焉","马腾","公孙瓒","陶谦","王朗","吕布","孙策","刘璋","张鲁","李傕","公孙渊","孟获","孙权"]
const LORDS=preload("res://game/strategy/recruitment.gd").LORDS
const SEAL=preload("res://game/shared/insignia.gd")
var selected=0
var loaded=false
var court
var faces
var maps={}

func enter(year):
	selected=1 if year in ["190","196"] else 0

func act(g,key):
	if key.begins_with("诸侯/"):
		var n=int(key.get_slice("/",1))
		if n>=0 and n<g.sim.eras.campaigns[g.era_pick].starts.size():selected=n
	elif key=="起兵出征":
		g.choose_opening(selected)
	else:return false
	g.hud.queue_redraw()
	return true

func navigate(g,key):
	var count=g.sim.eras.campaigns[g.era_pick].starts.size()
	var step=3 if count>6 else 2
	match key:
		KEY_LEFT:selected=posmod(selected-1,count)
		KEY_RIGHT:selected=posmod(selected+1,count)
		KEY_UP:selected=posmod(selected-step,count)
		KEY_DOWN:selected=posmod(selected+step,count)
		KEY_ENTER,KEY_KP_ENTER:g.action("起兵出征")
		_:return false
	return true

func caption(h,x,y,title,size,color):
	var font=h.serif
	var w=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	h.draw_string(font,Vector2(round(x-w*.5),y),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func portrait(h,name,r):
	if not h.portraits.has(name):
		var painting=preload("res://game/portraits5277.gd").texture(name)
		if painting:
			var size=painting.get_size()
			var crop=Vector2(minf(size.x,size.y*r.size.aspect()),minf(size.y,size.x/r.size.aspect()))
			h.draw_texture_rect_region(painting,r,Rect2((size-crop)*.5,crop))
			return
	var index=PORTRAITS.find(name)
	if index<0 or not faces:
		var d=minf(r.size.x,r.size.y)
		h.portrait(name,r.get_center().x-d*.5,r.get_center().y-d*.5,d)
		return
	var cell=faces.get_size()/Vector2(5,4)
	var size=Vector2((cell.y-6)*r.size.aspect(),cell.y-6)
	var mid=(Vector2(index%5,int(index/5))+Vector2(.5,.5))*cell
	h.draw_texture_rect_region(faces,r,Rect2(mid-size*.5,size))
	if r.size.x>200:
		for i in 32:h.draw_rect(Rect2(r.position+Vector2(i*2,0),Vector2(2,r.size.y)),Color(Color("ead5ac"),1.-i/32.))

func card(h,year,side,i,rect):
	var s=h.s
	var label=s.eras.label(year,side)
	var start=s.eras.campaigns[year].starts[side]
	var name=LORDS.get(side,label)
	var on=i==selected
	var hot=rect.has_point(h.g.mouse)
	var dye=SEAL.tint(side)
	var wide=rect.size.x>300
	var x=rect.position.x
	var y=rect.position.y
	var w=rect.size.x
	var height=rect.size.y
	var face=round(height*(.89 if wide else .78))
	h.draw_rect(rect,INK.lerp(dye,.28 if on else .06).lightened(.08 if hot else 0.))
	portrait(h,name,Rect2(x+2,y+2,face,height-4))
	for k in 16:
		h.draw_rect(Rect2(x+face-14+k,y+2,1,height-4),Color(INK,k/18.))
	var cx=x+(face+w)*.5
	caption(h,cx-6,y+height*.45,label,33 if wide else 28,Color("ffedbe") if on else GOLD)
	var site=s.cities[s.by_id[start.capital]].title
	var n=s.eras.owners[year].values().count(side)
	caption(h,cx,y+height*.73,"%s · %d 据点"%[site,n],20 if wide else 16,Color("f5e7c9"))
	var px=x+w-17
	h.draw_colored_polygon(PackedVector2Array([Vector2(px-12,y),Vector2(px+12,y),Vector2(px+12,y+33),Vector2(px,y+27),Vector2(px-12,y+33)]),dye.darkened(.36))
	h.center(px,y+2,s.eras.campaigns[year].factions[side],16,Color.WHITE)
	h.draw_rect(rect,Color("ffe086") if on else GOLD if hot else Color("b59058"),false,3. if on else 1.5)
	if on:
		h.draw_rect(rect.grow(3),Color("ffb6307f"),false,3.)
		for radius in [11,8,4]:
			var p=Vector2(x+w*.5,y)
			h.draw_colored_polygon(PackedVector2Array([p+Vector2.LEFT*radius,p+Vector2.UP*radius,p+Vector2.RIGHT*radius,p+Vector2.DOWN*radius]),DARK if radius==8 else GOLD)
	h.buttons.append([rect,"诸侯/"+str(i)])
	h.explain(rect,"首队 "+"、".join(start.troops[0].names)+"    次队 "+"、".join(start.troops[1].names))

# Build a separate opening projection from scenario data. Never mutate the
# campaign, reveal fogged orders or reuse live ownership from a loaded save.
func projection(h,year,side):
	var key=year+"/"+side
	if maps.has(key):return maps[key]
	var s=h.s
	var t=h.territories
	t.build(s)
	var own=s.eras.owners[year]
	var vertices=PackedVector2Array()
	var indices=PackedInt32Array()
	var nodes=[]
	var cells={}
	var bounds=Rect2()
	for p in s.cities:
		if own.get(s.cities[p].id)!=side:continue
		nodes.append(p)
		for tile in t.districts[p]:
			var v=h.chart(s.point(tile))
			bounds=Rect2(v,Vector2.ZERO) if cells.is_empty() else bounds.expand(v)
			cells[tile]=true
			t.append_tile(vertices,indices,v)
	var height=maxf(184.,maxf(bounds.size.y+60.,(bounds.size.x+86.)/2.49))
	var size=Vector2(height*2.49,height).min(h.atlas.size)
	var origin=(bounds.get_center()-size*.5).clamp(Vector2.ZERO,h.atlas.size-size)
	maps[key]={region=Rect2(origin,size),mesh=t.make_mesh(vertices,indices),nodes=nodes}
	return maps[key]

func map_panel(h,year,side,start):
	var display=Rect2(751,416,646,258)
	var info=projection(h,year,side)
	var scale=display.size/info.region.size
	var dye=SEAL.tint(side).lerp(INK,.32)
	var shift=display.position-info.region.position*scale
	h.draw_texture_rect_region(h.realm,display,Rect2(info.region.position*h.realm.get_size()/h.atlas.size,info.region.size*h.realm.get_size()/h.atlas.size))
	h.draw_rect(display,Color("ffe3a92a"))
	h.draw_mesh(info.mesh,null,Transform2D(0.,scale,0.,shift),Color(dye,.57))
	var capital=h.s.by_id[start.capital]
	for p in h.s.cities:
		var pos=h.chart(h.s.point(p))*scale+shift
		if not display.grow(-4).has_point(pos):continue
		var own=p in info.nodes
		if own and display.grow(-11).has_point(pos):
			h.draw_rect(Rect2(pos-Vector2(6,5),Vector2(12,10)),Color("f2d599"))
			h.draw_colored_polygon(PackedVector2Array([pos+Vector2(-9,-4),pos+Vector2(0,-10),pos+Vector2(9,-4)]),DARK)
		h.draw_circle(pos,5.5 if own else 3.2,Color("ffefc6"))
		h.draw_circle(pos,4.5 if own else 2.2,dye if own else Color("927354"))
	var center=h.chart(h.s.point(capital))*scale+shift
	h.draw_circle(center,11,GOLD,false,2.5,true)
	h.draw_circle(center,7,Color("b62d20"))
	var c=h.s.cities[capital]
	var flag=center
	var best=1000
	for offset in [Vector2.UP*35,Vector2.DOWN*35,Vector2.LEFT*63,Vector2.RIGHT*63,Vector2(-52,-39),Vector2(52,39)]:
		var candidate=center+offset
		var box=Rect2(candidate-Vector2(42,16),Vector2(84,32))
		if not display.grow(-2).encloses(box) or box.intersects(Rect2(761,426,112,30)):continue
		var score=0
		for node in h.s.cities:
			if box.grow(10).has_point(h.chart(h.s.point(node))*scale+shift):
				score+=10 if node in info.nodes else 1
		if score<best:
			flag=candidate
			best=score
		if score==0:break
	h.draw_line(center,flag,DARK,1.)
	h.draw_rect(Rect2(flag-Vector2(42,16),Vector2(84,32)),INK)
	h.draw_rect(Rect2(flag-Vector2(42,16),Vector2(84,32)),GOLD,false,1.2)
	h.center(flag.x,flag.y-13,c.title,19,GOLD)
	h.draw_rect(display,Color("805b30"),false,2.)
	h.draw_rect(Rect2(761,426,112,30),Color("f7e4bfec"))
	h.center(817,428,"初始版图",17,DARK)

func panel(h,year,side):
	var s=h.s
	var start=s.eras.campaigns[year].starts[side]
	var name=s.eras.label(year,side)
	var lord=LORDS.get(side,name)
	var team=[]
	for troop in start.troops:
		for n in troop.names:
			if n!=lord and n not in team:team.append(n)
	h.draw_rect(Rect2(743,146,662,536),Color("efdab2"))
	if court:
		h.draw_texture_rect_region(h.realm,Rect2(743,146,662,268),Rect2(0,0,656,268),Color(1,1,1,.20))
	portrait(h,lord,Rect2(1127,149,267,267))
	caption(h,937,228,name,58,DARK)
	h.draw_line(Vector2(782,249),Vector2(1094,249),Color("a37639"),1.5)
	caption(h,937,289,"治所  %s     据点  %d"%[s.cities[s.by_id[start.capital]].title,s.eras.owners[year].values().count(side)],23,DARK)
	caption(h,937,332,"麾下  "+" · ".join(team.slice(0,2)),22,DARK)
	if h.g.ai_mode==3:
		var pick=h.g.ai_choices.get(side,"v1")
		h.button(807,350,255,"本势力策略 · "+s.ai.entries[pick].title,"策略/"+side,h.jade,true,42)
	elif h.g.ai_mode==1:
		caption(h,937,380,"君主性格 · "+s.ai.entries[s.ai.LORDS.get(name,"balanced")].title,19,DARK)
	else:caption(h,937,380,s.eras.data.eras[year].tag,18,Color("76522d"))
	map_panel(h,year,side,start)
	h.draw_rect(Rect2(743,146,662,536),Color("795127"),false,3.)
	for y in [145,681]:
		if court:h.draw_texture_rect_region(court,Rect2(727,y-10,693,20),Rect2(839,782,812,22))

func draw(h):
	if not loaded:
		loaded=true
		court=h.menu.art.texture("res://data/menu_court.bin",0)
		faces=h.menu.art.texture("res://data/menu_lords.bin",0)
	var g=h.g
	var year=g.era_pick
	var sides=h.s.eras.campaigns[year].starts.keys()
	selected=clampi(selected,0,sides.size()-1)
	h.draw_texture_rect(h.realm,Rect2(0,0,1440,810),false)
	h.draw_rect(Rect2(0,0,1440,810),Color("463c2d80"))
	if court:
		h.draw_texture_rect_region(court,Rect2(0,0,1440,98),Rect2(0,0,1672,112))
		h.draw_texture_rect_region(court,Rect2(0,98,1440,41),Rect2(0,112,1672,47))
		h.draw_texture_rect_region(court,Rect2(1100,106,143,33),Rect2(1277,106,166,20))
		h.draw_rect(Rect2(492,97,456,40),Color("eedabc"))
		for j in [-1,1]:
			for i in 22:h.draw_rect(Rect2(719+j*(229+i*2),97,3,40),Color(Color("eedabc"),1.-i/22.))
		h.draw_rect(Rect2(0,139,1440,555),Color("fbe4bc55"))
		h.draw_texture_rect_region(court,Rect2(0,694,1440,116),Rect2(0,807,1672,134))
	else:
		caption(h,720,76,"选择势力",54,GOLD)
		h.button(28,31,198,"重选时代","重选时代",h.jade)
		h.draw_rect(Rect2(0,694,1440,116),INK)
	if court:
		h.buttons.append([Rect2(21,20,194,63),"重选时代"])
		if h.buttons.back()[0].has_point(g.mouse):h.draw_rect(h.buttons.back()[0],Color("ffe38f2a"))
	caption(h,720,127,"公元 "+year+" 年    ·    "+h.s.eras.title(year),24,DARK if court else GOLD)
	var cols=3 if sides.size()>6 else 2
	var w=702/cols
	var high=136 if cols==3 else 181
	for i in sides.size():
		card(h,year,sides[i],i,Rect2(24+w*(i%cols)+(w*.5 if sides.size()==5 and i==4 else 0.),151+high*int(i/cols),w-9,high-11))
	panel(h,year,sides[selected])
	var settings=[["AI 难度",["简单","普通","困难","极难"][g.difficulty],"难度"],["AI 策略",h.s.ai.MODES[g.ai_mode],"策略"],["战争迷雾","开" if g.fog_choice else "关","战争迷雾"],["演绎程度",str(g.romance_choice)+"%","演绎程度"]]
	h.draw_rect(Rect2(12,710,1048,85),INK)
	for i in 4:
		var x=24+258*i
		var r=Rect2(x,717,251,67)
		var item=settings[i]
		if r.has_point(g.mouse):h.draw_rect(r,Color("346051"))
		if court:h.draw_texture_rect_region(court,Rect2(x+8,732,38,38),Rect2([67,357,668,949][i],843,48,46))
		caption(h,x+137,758,item[0]+"  "+item[1],20,GOLD)
		h.draw_line(Vector2(x+254,735),Vector2(x+254,768),Color("a78655"))
		h.buttons.append([r,item[2]])
		h.explain(r,["点击切换难度","自定义时，选中各势力分别设置策略","仅显示己方与盟友周边的情报","点击切换六角战场演绎程度，随战役存档"][i])
	var confirm=Rect2(1068,713,345,77)
	if not court:
		h.draw_rect(confirm,h.cinnabar)
		caption(h,1240,764,"起兵出征",30,GOLD)
	if confirm.has_point(g.mouse):h.draw_rect(confirm,Color("ffe8b427"))
	h.buttons.append([confirm,"起兵出征"])
