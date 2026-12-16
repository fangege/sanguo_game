extends Control
var g
var buttons=[]
var ranks=preload("res://game/rankings.gd").new()
const orders=Rect2(16,80,226,325)
var mapbox=Rect2(12,663,215,139)
var font=load("res://art/ui.otf")
var sheets=[preload("res://art/shu.png"),preload("res://art/wu.png"),preload("res://art/wei.png"),preload("res://art/faces.png")]
var portraits=JSON.parse_string(FileAccess.get_file_as_string("res://data/portraits.json"))

var ink=Color("101f26f5")
var brass=Color("9e8252")
var gold=Color("ffda8c")
const white=Color("f8f3df")
const muted=Color("acbfbd")
const red=Color("8d3324")
const jade=Color("23605a")
const blue=Color("214f78")
const pale=Color("36515a")
var s
func box(x,y,w,h,bg=ink,border=brass):
	var r=Rect2(x,y,w,h)
	draw_rect(r,bg)
	draw_rect(r,border,false,1.5)
func text(x,y,v,size=18,c=white,width=-1):
	draw_string(font,Vector2(x,y+size),str(v),HORIZONTAL_ALIGNMENT_LEFT,width,size,c)
func center(x,y,v,size=18,c=white):
	text(x-font.get_string_size(str(v),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,y,v,size,c)
var lacquer=preload("res://game/lacquer.gd").new()
var serif=preload("res://art/text.otf")
var amber=Color("e8c68b")
const mist=Color("aec4c7")
const dim=Color("809497")
const coral=Color("ff9d82")
const hair=Color("c0dace26")
var heat={}
var atlas_tint=Color.WHITE
func palette(pack):
	if lacquer.pack==pack:return
	lacquer.pack=pack
	lacquer.cache.clear()
	ink=Color("101f26f5") if pack.mode==0 else Color(pack.panel[1]+"f5")
	brass=Color(pack.edge)
	gold=Color(pack.gold)
	amber=Color("e8c68b") if pack.mode==0 else gold.lerp(brass,.25)
	atlas_tint=Color(pack.atlas)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST if pack.mode==3 else CanvasItem.TEXTURE_FILTER_PARENT_NODE

func style_choices(x,y):
	for id in g.styles.themes:
		var entry=g.styles.themes[id]
		var picked=g.styles.current==id
		button(x,y,143,("◆ " if picked else "")+entry.title,"主题/"+id,jade if picked else pale,true,36)
		draw_rect(Rect2(x+7,y+8,5,20),Color(entry.edge))
		explain(Rect2(x,y,143,36),"切换主地图和战略界面，不影响战斗画面或进度  [F10]")
		x+=151

func skin(k,x,y,w,h,tint=Color.WHITE):
	draw_texture_rect(lacquer.get_skin(k,int(w),int(h)),Rect2(x,y,w,h),false,tint)
func symbol(k,x,y,d,c=amber):
	skin(k,x,y,d,d,c)
func title(x,y,v,size=22,c=gold):
	draw_string(serif,Vector2(x,y+size),v,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func plate(x,y,w,h):
	skin("panel",x+1,y+5,w,h,Color(0,0,0,.24))
	skin("panel",x,y,w,h,Color(1,1,1,.97))
	draw_line(Vector2(x+13,y+1),Vector2(x+58,y+1),amber,2)
func cap(x,y,v,active=true):
	var width=maxi(23,ceili(font.get_string_size(v,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)+11)
	skin("key",x,y,width,21,Color(1,1,1,.13 if active else .05))
	center(x+width*.5,y+2,v,12,white if active else dim)
func control(r,k,enabled=true):
	var hot=r.has_point(g.mouse)
	if hot:explain(r,Guide.describe(g,k,enabled))
	if enabled:buttons.append([r,k])
	var id=str(int(r.position.x))+"-"+str(int(r.position.y))+"-"+k.get_slice("/",0)
	var state=heat.get(id,0.)
	state=move_toward(state,1. if hot and enabled else 0.,clampf(get_process_delta_time()*10.,.04,1.))
	if state>0:heat[id]=state
	else:heat.erase(id)
	return state if enabled else 0.
func button(x,y,w,caption,key="",color=pale,enabled=true,h=38):
	var k=caption if key=="" else key
	var r=Rect2(x,y,w,h)
	var light=control(r,k,enabled)
	var down=enabled and r.has_point(g.mouse) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if down:y+=2
	var primary=k in ["确认斩首","确认调配","确认解散","结束回合","确认出征","自动战斗","出征","重新出征","本轮停","撤退"]
	var secondary=k in ["关闭","城池","收报","上一页","下一页","驻上一页","驻下一页","战上一页","战下一页","旧报","新报","敌情"]
	var active=color==jade or color==blue
	var kind="primary" if primary else "select" if active else "normal"
	if not enabled:kind="quiet"
	if not secondary:
		if enabled and not down:skin(kind,x,y+2,w,h,Color(0,0,0,.34))
		skin(kind,x,y,w,h,Color(1,1,1,1.0 if enabled else .65))
	if light>0:
		skin("chip",x,y,w,h,Color(1,.8,.48,light*.15))
		draw_line(Vector2(x+9,y+h-1),Vector2(x+w-9,y+h-1),Color(amber,.8*light),1.6)
	var col=dim if not enabled else Color("fff2d6") if primary else amber if secondary else white
	var icon=k if k in ["关闭","出征","保存","补给","结束回合","切图"] else "上一页" if k.ends_with("上一页") or k=="旧报" else "下一页" if k.ends_with("下一页") or k=="新报" else ""
	if icon=="切图":icon="全图"
	if k=="收报":icon=caption
	var fs=16 if h>=35 else 15
	var tw=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	if tw+34>w:icon=""
	if tw>w-10:fs=14
	if icon:symbol(icon,x+(w-tw-25)*.5,y+(h-18)*.5,18,col)
	center(x+w*.5+(12 if icon else 0),y+(h-fs-5)*.5,caption,fs,col.lerp(gold,light*.4))
func rail_action(x,w,label,key,shortcut=""):
	var lum=control(Rect2(x,8,w,46),key)
	if lum>0:skin("chip",x,9,w,44,Color(1,.9,.68,.12*lum))
	symbol(key,x+9,20,22,amber)
	text(x+39,19,label,16,white.lerp(gold,lum))
	if shortcut:cap(x+w-36,20,shortcut)
func command_row(x,y,w,label,key,count=-1,shortcut="",enabled=true,warning=false):
	var lum=control(Rect2(x,y,w,40),key,enabled)
	if lum>0 or warning:
		skin("chip",x,y,w,40,Color(1,.38,.24,.13+lum*.09) if warning else Color(.59,.89,.82,lum*.16))
	var tint=dim if not enabled else coral if warning else amber
	symbol(key,x+8,y+10,20,tint)
	text(x+36,y+9,label,16,dim if not enabled else coral if warning else white.lerp(gold,lum))
	if count>=0:
		center(x+w-(61 if shortcut else 20),y+8,str(count),16,tint)
	if shortcut:cap(x+w-(43 if shortcut=="空格" else 32),y+10,shortcut,enabled)
func dock_command(i,k,enabled):
	var x=1107+105*(i%3)
	var y=663+int(i/3)*69
	var r=Rect2(x,y,98,65)
	var lum=control(r,k,enabled)
	var down=enabled and r.has_point(g.mouse) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if lum>0:skin("chip",x,y,98,65,Color(.64,.9,.83,.13*lum))
	var tint=dim if not enabled else amber if i<3 else Color("a5d5cf")
	symbol(k,x+36,y+7+int(down)*2-roundi(lum*2),26,tint.lerp(white,lum*.6))
	center(x+49,y+36,k,15,white if enabled else dim)
func top_rail():
	skin("rail",0,0,1440,62)
	draw_line(Vector2(0,61),Vector2(1440,61),Color("b5a57c90"))
	skin("banner",18,4,44,54)
	title(27,11,s.cfg.factions[s.player],26,Color("ffe1a3"))
	button(70,11,112,"细作情报","全国武将",jade)
	rail_action(188,132,"%d / %d"%[s.total(s.player),s.cities.size()],"战局")
	var day=s.state.day
	for x in [321,560,848,992,1306]:draw_line(Vector2(x,16),Vector2(x,45),hair)
	text(343,19,"%d年 %d月%d日"%[228+int(day/360),day/30%12+1,day%30+1],17)
	text(483,20,["春","夏","秋","冬"][int(day/90)%4]+s.state.weather,16,Color("a5d5cf"))
	var treasury=s.economy.treasury(s)
	var wages=s.economy.payroll(s,s.player)
	var pay_tip=s.economy.payroll_summary(wages) if wages.days else "全国共用国库。连续欠饷会逃兵 2%、5%、10%，足额发饷后清零"
	for i in 2:
		var x=582+i*130
		symbol("金" if i==0 else "粮",x,20,22,amber)
		text(x+30,18,str(treasury[i]),18,coral if i==0 and wages.days else white)
		explain(Rect2(x,10,122,42),pay_tip if i==0 else "全境粮草合计。驻城只吃本城粮，野外只吃携粮，低于两成逃兵，连续三回合零粮解散")
	rail_action(859,125,"内政","郡府","B")
func sidebar(turn,waiting,danger):
	plate(16,80,226,315)
	title(35,92,"第 %d 回合"%(s.state.day+1),21)
	text(180,97,"我方",15,Color("9ed9c7"))
	draw_line(Vector2(32,128),Vector2(226,128),hair)
	command_row(24,133,210,"待命部队","待命队",waiting,"空格",waiting>0)
	command_row(24,177,100,"警戒","告急",danger,"",danger>0,danger>0)
	command_row(128,177,106,"战报","回看",turn.reports.size(),"",not turn.reports.is_empty())
	command_row(24,221,210,"定位可达敌城","前线",-1,"X",not g.selected.is_empty())
	command_row(24,265,210,"军务清单","军务",turn.tasks(s).size(),"L")
	var deployed=s.armies.values().filter(func(a):return a.side!=s.player and a.has("objective")).size()
	command_row(24,309,210,"敌军动向","分类/3",deployed,"I",true,danger>0)
	draw_line(Vector2(32,355),Vector2(226,355),hair)
	center(129,365,turn.summary if turn.summary else "右键即走，回车结束",13,mist)
func portrait(n,x,y,d):
	skin("chip",x-2,y-2,d+4,d+4,Color("75684e"))
	if not portraits.has(n):
		center(x+d/2,y+d*.23,n.left(1),int(d*.42),gold)
		return
	var entry=portraits[n]
	var sheet=sheets[int(entry[0])]
	var cols=2 if int(entry[0])==3 else 6
	var k=int(entry[1])
	var a=sheet.get_width()/float(cols)
	draw_texture_rect_region(sheet,Rect2(x,y,d,d),Rect2(k%cols*a+4,int(k/cols)*a+4,a-8,a-8))
func mini_xy(p):return mapbox.position+chart(p)/atlas.size*mapbox.size
func team(side):return Insignia.color(side,s.player)
func mini_map():
	draw_texture_rect(scroll,mapbox,false,atlas_tint)
	for c in s.cities.values():
		var p=mini_xy(s.point(c.p))
		box(p.x-4,p.y-4,8,8,team(c.side),white)
	for a in s.armies.values():draw_circle(mini_xy(g.location(a)),4,team(a.side))
	var dim=Vector2(g.distance*1.35,g.distance*.81)
	var corners=PackedVector2Array()
	for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		var q=mini_xy(g.smooth+(v*dim*.5).rotated(-g.yaw))
		corners.append(q.clamp(mapbox.position,mapbox.end))
	draw_polyline(corners,gold,1.8)
	draw_rect(mapbox,brass,false,2)
const HP=Color("ed6654")
const STAMINA=Color("54b9fa")
func gauge(x,y,w,h,value,limit,color):
	var portion=clampf(float(value)/maxf(1,limit),0,1)
	draw_rect(Rect2(x-1,y-1,w+2,h+2),Color("070f16"))
	draw_rect(Rect2(x,y,w,h),Color("303f47"))
	if portion>0:
		var fill=roundf(w*portion)
		draw_rect(Rect2(x,y,maxf(1,fill),h),color)
		draw_rect(Rect2(x,y,maxf(1,fill),1),color.lightened(.33))
func health(u):
	return 0 if u.status=="阵亡" else clampi(100-int(u.injury)*25,1,100)
func stamina(u):
	return 0 if u.status=="阵亡" else clampi(int(u.energy),0,u.max_energy)
func strength(a):
	var cap=0
	var energy=0
	for n in a.names:
		cap+=s.heroes[n].command
		energy+=100.*stamina(s.heroes[n])/s.heroes[n].max_energy
	return [cap,roundi(float(energy)/maxi(1,a.names.size()))]
func army_gauges(a,x,y,w,h):
	var pair=strength(a)
	gauge(x,y,w,h,a.men,pair[0],HP)
	gauge(x,y+h+3,w,h,pair[1],100,STAMINA)
func tag(p,v,color,id,side=""):
	if side!="":v=("我 " if side==s.player else "中 " if side=="none" else "敌 ")+v
	if p.y<78 or p.y>644 or p.x<0 or p.x>1440:return
	var w=font.get_string_size(v,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+26
	var unit=id in s.armies
	var h=43 if unit else 30
	var r=Rect2(p.x-w/2,p.y+15-h,w,h)
	if r.intersects(orders):return
	for j in 4:
		var overlap=false
		for b in g.labels.values():
			if b.intersects(r):overlap=true;break
		if not overlap:break
		r.position.y-=h+1
	if r.position.y<62:return
	g.labels[id]=r
	var hot=id in g.selected or r.has_point(g.mouse)
	skin("chip",r.position.x,r.position.y,w,h,color.darkened(.30 if hot else .45))
	draw_line(r.position+Vector2(5,1),r.position+Vector2(w-5,1),gold if hot else Color("ffffff55"),2 if hot else 1)
	if lacquer.pack.mode==4:
		draw_rect(r,brass if not hot else gold,false,1.5)
		for x in [r.position.x,r.end.x]:draw_circle(Vector2(x,r.get_center().y),3.2,gold)
	draw_rect(Rect2(r.position+Vector2(4,4),Vector2(4,h-8)),color)
	center(p.x+2,r.position.y+4,v,16)
	if unit:army_gauges(s.armies[id],r.position.x+6,r.position.y+27,w-12,5)
var dock_hits={}
func ferries(full):
	dock_hits.clear()
	for p in s.river.docks:
		var side=s.river.owner(s,p)
		var spot=chart(s.point(p)) if full else g.screen(g.world.place(p)+Vector3.UP*1.1)
		if spot.x<0 or spot.x>1440 or spot.y<0 or spot.y>810:continue
		if full and p in s.cities:spot+=Vector2(11,-9)
		var d=7 if full else 13
		var rect=Rect2(spot-Vector2(d,d),Vector2(d,d)*2)
		dock_hits[p]=rect
		var ours=side==s.player
		draw_circle(spot,d+1,gold if ours else coral)
		draw_circle(spot,d,team(side).darkened(.3))
		center(spot.x,spot.y-d,"渡",11 if full else 18,white)
		var hint=s.river.docks[p]+"  ·  "+s.cfg.factions[side]+"军"
		if p in s.state.fords:hint+="  守军 "+str(s.state.fords[p].men)
		explain(rect,hint+("  ·  右键抵达，随后右键河道下水" if ours else "  ·  右键攻占后方可通行"))
func tags():
	g.labels={}
	movement()
	ferries(false)
	for k in g.selected:
		if not k in s.armies:continue
		var a=s.armies[k]
		var pos=g.location(a)
		var prev=g.screen(g.world.at(pos)+Vector3.UP*.17)
		for n in a.voyage+a.path if a.side==s.player else a.path:
			var next=g.screen(g.world.place(n)+Vector3.UP*.15)
			if prev.x>0 and next.x>0:
				draw_dashed_line(prev,next,gold,2,8)
				draw_circle(next,4,gold)
			prev=next
		var ring=PackedVector2Array()
		for j in 37:ring.append(g.screen(g.world.at(pos+Vector2(3.65,0).rotated(j*TAU/36))+.13*Vector3.UP))
		if ring[0].x>-100:
			if lacquer.pack.mode==4:
				draw_polyline(ring,Color("082418cc"),5.,true)
				draw_polyline(ring,Color("8eff63"),2.6,true)
			else:draw_polyline(ring,gold,2.2,true)
	for a in s.armies.values():
		if s.stationed(a):continue
		var xy=g.unit_xy(a)
		xy.y-=clampf(3200/g.distance,23,260)
		tag(xy,a.names[0]+"  "+str(a.men),team(a.side),a.id,a.side)
	var posted={}
	for a in s.my_units():
		if s.stationed(a):posted[a.p]=posted.get(a.p,0)+1
	for c in s.cities.values():
		var suffix=" · %d队"%posted[c.p] if c.p in posted else ""
		tag(g.city_xy(c),c.title+suffix,team(c.side),10000+c.p,c.side)
	if g.distance<95:
		for i in s.state.buildings:
			var pos=g.screen(g.world.place(i)+Vector3.UP*2)
			if pos.distance_to(g.mouse)<110:tag(pos,s.state.buildings[i],Color("384432"),20000+i)
	if g.hover>=0 and g.hover in s.armies and not g.selected:
		var info=s.armies[g.hover]
		box(549,73,342,36)
		center(720,80,"%s    士气 %d    %s"%[info.kind,info.morale,info.mode],15)
		compact_list(info.names,549,110,342,40,"hover")
	if g.drag!=null:
		var rect=Rect2(g.drag,g.mouse-g.drag).abs()
		draw_rect(rect,Color(.3,.76,.85,.14))
		draw_rect(rect,gold,false,1.5)
func bars():
	top_rail()
	var turn=g.turns
	if turn.active:
		buttons=[]
		hint=""
		button(1010,11,135,"常速" if turn.fast else "快进  空格","快进",jade)
		button(1156,11,134,"本轮停  Esc","本轮停",red)
		box(462,669,516,106)
		center(720,681,"第 %d 回合    ·    %s"%[s.state.day+1,"我军完成行军" if turn.finishing else "敌方行动中"],23,gold)
		draw_rect(Rect2(490,739,460,6),brass)
		draw_rect(Rect2(490,739,460*clampf(1.-turn.remaining/s.cfg.initial.daySeconds,0.,1.),6),gold)
		return
	rail_action(995,129,"连行 5 轮","连行")
	button(1132,8,163,"结束回合","结束回合",red,true,46)
	rail_action(1310,120,"帮助","帮助","F1")
	sidebar(turn,turn.pending(s).size(),turn.threats(s).size())
	skin("rail",0,655,1440,155)
	draw_line(Vector2(0,655),Vector2(1440,655),Color("d9c18c9b"))
	for x in [804,1096]:draw_line(Vector2(x,672),Vector2(x,794),hair)
	draw_line(Vector2(1118,730),Vector2(1405,730),hair)
	mini_map()
	if g.selected and g.selected[0] in s.armies:
		var a=s.armies[g.selected[0]]
		compact_list(a.names,244,665,274,46,"team")
		var pair=strength(a)
		text(527,663,"混编   "+a.mode,17,gold,265)
		explain(Rect2(527,661,265,28),s.corps.summary(a))
		text(527,688,"兵力",15,white)
		gauge(566,695,116,9,a.men,pair[0],HP)
		text(690,688,"%d/%d"%[a.men,pair[0]],15)
		text(527,711,"体力",15,white)
		gauge(566,718,116,9,pair[1],100,STAMINA)
		text(690,711,"%d%%"%pair[1],15)
		text(527,737,"移动力 %d   士气 %d"%[s.points(a),a.morale],15)
		text(527,762,("城粮 %d"%s.cities[a.p].food if s.stationed(a) else "携粮 %d"%a.grain),15,coral if s.supply_alarm(a) else muted)
		explain(Rect2(527,755,128,30),s.supply_hint(a))
		if a.path and g.selected.size()==1:
			var goal=s.cities.get(a.path.back())
			center(734,769,(goal.title if goal else "行军")+" 余%d格"%a.path.size(),14,gold)
		if g.selected.size()>1:center(734,769,"已选 %d 队"%g.selected.size(),15,gold)
	else:
		title(258,683,"三分归一",26,amber)
		text(255,727,"占领全部据点。按 T 查看战局，Home 回本营。",17)
	squad_strip()
	if g.selected.size()==1 and g.transfer.allowed(s,g.selected[0]):
		button(680,735,109,"调配","调配/"+str(g.selected[0]),jade,true,31)
	elif g.selected:button(680,735,109,"补粮","补给",jade,true,31)
	for i in 6:
		var name=["停止","驻扎","入城","武将","军报","全图"][i]
		dock_command(i,name,i>=3 or not g.selected.is_empty())
	if s.timer>0 and not g.panel and not s.event:
		skin("tip",430,598,580,42)
		center(720,607,s.note,17,gold)
func squad_strip():
	var units=s.my_units()
	var pages=maxi(1,ceili(units.size()/3.))
	g.squad_page=clampi(g.squad_page,0,pages-1)
	button(814,661,146,"全部队伍 %d   Z"%units.size(),"部队列表",jade,true,30)
	if pages>1:
		button(967,661,54,"上页","队上一页",pale,g.squad_page>0,30)
		button(1028,661,54,"下页","队下一页",pale,g.squad_page+1<pages,30)
	else:
		center(992,668,"兵力",13,mist)
		center(1054,668,"行动力",13,mist)
	if not units:center(950,731,"暂无队伍 · 可从城池出征",15,muted)
	for i in mini(3,units.size()-g.squad_page*3):
		var a=units[g.squad_page*3+i]
		var y=694+i*37
		var rect=Rect2(814,y,273,35)
		var picked=a.id in g.selected
		var points=s.points(a)
		buttons.append([rect,"队/"+str(a.id)])
		explain(rect,"%s队 · %s · %d 兵 · 剩余行动力 %d    点击选中并定位"%[a.names[0],s.unit_place(a),a.men,points])
		skin("chip",814,y,273,35,jade if picked else pale if rect.has_point(g.mouse) else Color("1b333d"))
		if picked:draw_rect(Rect2(814,y,3,35),gold)
		portrait(a.names[0],820,y+2,31)
		text(858,y+1,a.names[0]+"队",14,gold if picked else white)
		text(858,y+18,s.unit_place(a),11,mist,98)
		center(992,y+7,a.men,15,white)
		center(1054,y+2,points,14,amber if points else dim)
		gauge(1031,y+24,46,5,points,s.allowance(),STAMINA)

func squad_book():
	var units=s.my_units(g.roster_city)
	var pages=maxi(1,ceili(units.size()/7.))
	g.page=clampi(g.page,0,pages-1)
	window(("我军队伍" if g.roster_city<0 else s.cities[g.roster_city].title+"驻队")+"  ·  %d 队"%units.size(),112)
	text(515,143,"点击队伍定位，右键目的地即可出发",16,mist)
	if g.roster_city>=0:button(943,133,156,"全部队伍","部队列表",jade)
	for item in [[263,"编队武将"],[425,"队伍"],[564,"位置 / 状态"],[719,"兵种"],[857,"兵力 / 上限"],[1019,"剩余行动力"],[1193,"管理"]]:
		center(item[0],198,item[1],16,amber)
	if not units:center(720,394,"暂无驻城队伍" if g.roster_city>=0 else "暂无队伍，请在己方城池编队出征",20,mist)
	for i in mini(7,units.size()-g.page*7):
		var a=units[g.page*7+i]
		var y=229+i*56
		var row=Rect2(178,y,912,53)
		var points=s.points(a)
		var cap=s.capacity(a.names)
		buttons.append([row,"队/"+str(a.id)])
		explain(row,"、".join(a.names)+" · "+s.supply_hint(a)+" · 士气 %d"%a.morale)
		draw_rect(row,jade if a.id in g.selected else pale if row.has_point(g.mouse) else Color("192f39") if i%2==0 else Color("132630"))
		for j in a.names.size():portrait(a.names[j],192+j*50,y+5,43)
		center(425,y+14,a.names[0]+"队",17,gold)
		center(564,y+14,"断粮 %d/3"%a.empty_days if a.get("empty_days",0) and s.stationed(a) else s.unit_place(a),16,coral if a.get("empty_days",0) else mist)
		explain(Rect2(672,y,94,40),s.corps.summary(a))
		center(719,y+14,"混编",16,white)
		center(857,y+4,"%d / %d"%[a.men,cap],16,white)
		gauge(802,y+34,110,7,a.men,cap,HP)
		center(1019,y+4,"%d / %d"%[points,s.allowance()],16,amber if points else dim)
		gauge(964,y+34,110,7,points,s.allowance(),STAMINA)
		if s.stationed(a):
			button(1098,y+7,77,"调配","调配/"+str(a.id),jade,not s.hostile(a.p))
			button(1182,y+7,77,"解散","解编/"+str(a.id),pale,not s.hostile(a.p))
		else:center(1179,y+15,"断粮 %d/3"%a.empty_days if a.get("empty_days",0) else "携粮 %d"%a.grain,15,coral if s.supply_alarm(a) else dim)
	officer_footer(pages)
	text(185,647,"驻城保留编队与兵力",16,mist)
	if s.timer>0:box(340,707,760,40);center(720,715,s.note,16,gold)

func confirm_dismiss():
	var a=s.armies.get(g.dismiss_id)
	window("解散队伍")
	if not a or not s.stationed(a):return
	var c=s.cities[a.p]
	var limit=s.economy.limits(c)
	var stored=mini(a.grain,maxi(0,limit.store-c.food))
	center(720,214,a.names[0]+"队    ·    "+c.title,24,gold)
	for j in a.names.size():
		var x=720+(j-(a.names.size()-1)*.5)*143
		portrait(a.names[j],x-45,263,90)
		center(x,363,a.names[j],18,white)
	center(720,412,"%d 名武将转为驻将，%d 兵转为驻军，%d 粮入库。"%[a.names.size(),a.men,stored],19,white)
	center(720,454,"解散后需重新编队出征，武将剩余行动力不变。",17,mist)
	var warnings=[]
	if stored<a.grain:warnings.append("粮仓还差 %d"% (a.grain-stored))
	if c.guard+a.men>limit.guard:warnings.append("驻军超编")
	if c.pool.size()+a.names.size()>limit.staff:warnings.append("驻将超额")
	center(720,493,"    ·    ".join(warnings),16,coral)
	button(432,561,240,"取消","取消解散",pale,true,46)
	button(768,561,240,"确认解散","确认解散",red,warnings.is_empty(),46)

func window(heading,extra=0):
	draw_rect(Rect2(0,0,1440,810),Color(0.02,.06,.08,.46))
	plate(254-extra,108,932+2*extra,590)
	title(296-extra,134,heading,28,gold)
	draw_line(Vector2(292-extra,187),Vector2(1146+extra,187),hair)
	if not s.event and not s.state.ends:button(1048+extra,133,96,"关闭")
	if not extra and s.timer>0 and not s.event:center(720,654,s.note,16,gold)
func city_squads(units,own):
	for col in [[475,"队中武将"],[613,"队伍"],[725,"兵种"],[858,"兵力 / 统军"],[985,"携粮"],[1070,"行动力"],[1185,"调配"]]:
		center(col[0],198,col[1],15,amber)
	if not units:
		center(826,335,"本城暂无驻城队伍",21,mist)
		center(826,378,"选择编队出征，或右键此城让己方队伍入驻" if own else "切换到武将查看驻守人员",15,dim)
	for i in units.size():
		var a=units[i]
		var y=229+i*48
		var row=Rect2(398,y,718,46)
		if own:buttons.append([row,"队/"+str(a.id)])
		draw_rect(row,jade if a.id in g.selected else pale if row.has_point(g.mouse) else Color("192f39") if i%2==0 else Color("132630"))
		var hint=PackedStringArray()
		for j in a.names.size():
			var n=a.names[j]
			var u=s.heroes[n]
			var x=407+j*47
			portrait(n,x,y+2,35)
			gauge(x,y+38,35,3,health(u),100,HP)
			gauge(x,y+42,35,3,stamina(u),u.max_energy,STAMINA)
			hint.append(n+" "+str(u.command))
		explain(row,"统军  "+" + ".join(hint)+("    点击选中并定位" if own else ""))
		center(613,y+11,a.names[0]+"队",16,gold)
		explain(Rect2(678,y,94,40),s.corps.summary(a))
		center(725,y+11,"混编",15,white)
		var cap=s.capacity(a.names)
		center(858,y+3,"%d / %d"%[a.men,cap],15,white)
		gauge(799,y+29,118,6,a.men,cap,HP)
		center(985,y+11,a.grain,15,mist)
		center(1070,y+11,s.points(a),16,amber)
		if own:button(1130,y+5,118,"调配","调配/"+str(a.id),jade,not s.hostile(a.p),36)

func troop_bar(x,y,w,value,cap,low,high):
	var scale=float(maxi(cap,1))
	var left=x+w*clampf(low/scale,0.,1.)
	var right=x+w*clampf(high/scale,0.,1.)
	var knob=x+w*clampf(value/scale,0.,1.)
	var area=Rect2(x-9,y-11,w+18,23)
	var hot=area.has_point(g.mouse) or g.slider_panel==g.panel
	draw_rect(Rect2(x,y-4,w,8),Color("0c171c"))
	if high>=low and cap>0:
		draw_rect(Rect2(left,y-4,right-left,8),Color("46646a"))
		draw_rect(Rect2(x,y-3,knob-x,6),Color("42a999"))
		draw_line(Vector2(left,y-6),Vector2(left,y+6),mist,1)
		draw_line(Vector2(right,y-6),Vector2(right,y+6),mist,1)
		draw_circle(Vector2(knob,y),9 if hot else 7,gold)
		draw_circle(Vector2(knob,y),4,ink)
		explain(area,"拖动调整兵力 · 可调 %d 至 %d 兵 · 统军合计 %d"%[low,high,cap])
	else:explain(area,"请检查武将统军和城市驻军余量")

func city():
	var c=s.cities[g.city_id]
	var own=c.side==s.player
	var type_name="港口" if c.type=="port" else "关隘" if c.type=="gate" else ["","村落","县城","郡城","大城","都城"][c.level]
	window(c.title+" · "+s.cfg.factions[c.side]+"军 "+type_name,112)
	var ec=s.economy
	var z=ec.limits(c)
	var site=ec.sites[c.id]
	button(1054,133,100,"预备兵","预备兵",jade)
	button(438,133,124,"资质与收支","资质",jade)
	var posted=s.armies.values().filter(func(a):return a.p==c.p and s.stationed(a))
	button(570,133,106,"队伍 %d"%posted.size(),"驻队",jade if g.team_tab else pale)

	if not c.captives:g.prison=false
	var names=sorted_names(c.captives if g.prison else c.pool,"prison" if g.prison else "city")
	var pages=maxi(1,ceili((posted.size() if g.team_tab else names.size())/6.0))
	g.pool_page=clampi(g.pool_page,0,pages-1)
	var rows=names.slice(g.pool_page*6,g.pool_page*6+6)
	if g.chosen not in rows:g.chosen=""
	button(684,133,123,"武将 %d/%d"%[c.pool.size(),z.staff],"驻将",jade if not g.prison and not g.team_tab else pale)
	button(813,133,100,"俘虏 %d"%c.captives.size(),"俘虏",jade if g.prison else pale,not c.captives.is_empty())
	if own:button(922,133,125,"内政与运输","内政",jade)
	var places={}
	var guards=ec.defenders(s,c)
	for n in rows:
		var role="囚" if g.prison else "太守" if n==c.gov else c.title
		if n in guards:role+=" · "+("主守" if n==guards[0] else "副守")+("定" if n in c.leaders else "")
		places[n]=role
	if g.team_tab:city_squads(posted.slice(g.pool_page*6,g.pool_page*6+6),own)
	else:
		officer_table(rows,places,"city")
		if not rows:center(820,354,"本城暂无驻将",21,muted)
	skin("quiet",178,202,202,409)
	center(279,212,"太守   "+(c.gov if c.gov else "空缺"),19,gold)
	var l=ec.ledger(s,c)
	var earn=[l.gold,l.food]
	var projected=ec.funds[c.side]+l.gold
	for other in s.cities.values():
		if other.p!=c.p and other.side==c.side:projected+=ec.ledger(s,other).gold
	l.unpaid=projected<0
	var forecast=ec.outlook(s,c,l)
	var full=c.level>=site.maxLevel
	var lines=["驻军 %d/%d"%[c.guard,z.guard],"人口 %d/%d"%[c.pop,z.pop],"城防 %d     治安 %d"%[c.wall,c.order],"农业 %d     商业 %d"%[c.farm,c.trade],"国库 %d  粮 %d"%[s.economy.funds[c.side],c.food],"净收 %+d金 %+d粮"%earn]
	for i in lines.size():center(279,240+i*22,lines[i],15,white if i<4 else gold)
	ledger_hint(c,Rect2(178,328,202,44))
	center(279,374,"缺太守 · 暂停发展" if not ec.governed(s,c) else "城级 %d · 已满级"%c.level if full else "发展 %d/%d   +%d"%[c.progress,ec.threshold(c),forecast.points],15,amber)
	if not full:gauge(196,395,166,4,c.progress,ec.threshold(c),STAMINA)
	center(279,401,"请在武将页任命太守" if own and not ec.governed(s,c) else "预备兵  +%d / 回合"%forecast.men,15,white if forecast.men else muted)
	explain(Rect2(178,373,202,27),"已达本城等级上限" if full else "人口增长或已满、净金为正、净粮为正各 +1，满后免费升级"+(" · "+forecast.reason if not forecast.points else ""))
	explain(Rect2(178,400,202,25),forecast.reason if forecast.reason else "从新增人口中取至多一半，每级最多 10 人，编入驻军，不扣金粮")
	var front=ec.line(s,c)
	var status="首阵 %d   预备 %d"%[front.men,c.guard-front.men]
	if c.drill:status+="   ·   "+c.drill.kind+" 训练余%d轮"%c.drill.left
	if ec.siege(s,c):status+="   ·   遭围城"
	if own and posted:
		button(180,636,145,"驻城队伍 %d"%posted.size(),"本城部队",jade)
		text(333,643,status,13,gold,175)
		explain(Rect2(333,637,175,40),status)
	else:text(181,637,status,14,gold,328)
	if own:
		var valid=g.chosen in c.pool and not g.prison and not g.team_tab
		var appointed=valid and g.chosen in c.leaders
		button(949,640,148,"撤下守将" if appointed else "指定守将","守将",jade,valid and (appointed or (not s.heroes[g.chosen].injury and c.leaders.size()<3)))
		button(1107,640,146,"自动守城","自动守城",pale,not c.leaders.is_empty())
	draw_line(Vector2(191,426),Vector2(367,426),brass)
	if c.type=="port" and own:
		var dest=s.destinations(c.p)
		center(279,432,"港口  ·  船只 %d"%c.ships,16,gold)
		if dest:
			var target=s.cities[dest[g.berth%dest.size()]]
			button(190,460,178,"换港 · "+target.title+"  >","换港",team(target.side))
		button(190,508,178,"造船 · %d金"%ec.ship(c),"造船")
		button(190,556,178,"选中部队启航","启航",jade,not dest.is_empty())
	else:
		center(279,438,site.region+"  ·  "+(site.trait if site.trait else "普通城邑"),16,amber)
		center(279,473,"农 %d%%    商 %d%%"%[site.farm,site.trade],17)
		center(279,506,"城级 %d / %d    设施 %d / %d"%[c.level,site.maxLevel,c.works.size(),z.slots],15,muted)
		center(279,548,"超编 · 额外耗粮" if c.guard>z.guard else "驻将超额 · 治安下降" if c.pool.size()>z.staff else "守军士气  %d"%c.spirit,16,coral if c.guard>z.guard else white)
		center(279,579,"驻城休整 · 体力 +12" if g.team_tab else g.chosen if g.chosen else "点选武将任命或设防",15,gold)
	if own:
		for j in 8:
			var key=["任命","招募","征兵","升级","赈济","劝降","建设","出征"][j]
			var desc=["任命太守","招将 · 600金","募兵与解甲","已满级" if full else "速升 · %d金"%ec.upgrade_cost(c),"赈济 · 400粮","劝降 · 200金","建设设施","编队出征"][j]
			var enabled=not ((j==0 and g.chosen not in c.pool) or (j==5 and (g.chosen not in c.captives or s.heroes[g.chosen].get("appeal_day",-1)==s.state.day)) or (j==3 and c.level>=site.maxLevel) or (j==1 and (not s.state.ready or c.pool.size()>=z.staff)))
			button(398+j%4*217,528+int(j/4)*46,210,desc,key,red if j==7 else pale,enabled,39)
	else:center(824,562,"选择我方部队后，右键此城发起进攻。",18)
	officer_footer(pages,g.pool_page,"驻")
	if s.timer>0 and s.note:box(380,706,680,40);center(720,714,s.note,16,gold)
func dispatch():
	var c=s.cities[g.city_id]
	window(c.title+"  ·  编队出征",112)
	text(535,142,"点击行选将或取消，首位领军",17,muted)
	text(931,142,"驻军  %d"%c.guard,18,gold)
	var pages=maxi(1,ceili(c.pool.size()/8.0))
	g.page=clampi(g.page,0,pages-1)
	officer_table(sorted_names(c.pool,"draft").slice(g.page*8,g.page*8+8),{},"draft")
	if not c.pool:center(827,380,"本城暂无驻将",22,muted)
	officer_footer(pages)
	button(178,640,144,"返回城池","城池")
	text(180,201,"已选  %d / 3"%g.draft.size(),17,gold)
	compact_list(g.draft,178,231,202,54,"draft")
	for i in range(g.draft.size(),3):
		box(178,231+i*54,202,50,Color("13242c"),pale)
		center(279,245+i*54,"待选领军" if i==0 else "待选同行",16,muted)
	var cap=g.draft_limit()
	var limit=mini(cap,c.guard)
	var food=ceili(g.troops*.25)
	var fee=0
	var issue=""
	if not g.draft:issue="请先选择武将"
	elif c.guard<100:issue="驻军不足 100 人"
	elif g.troops<100 or g.troops>limit:issue="请调整兵力"
	elif s.economy.funds[c.side]<fee:issue="国库金钱不足"
	elif c.food<food:issue="本城粮食不足"
	button(178,403,202,"分兵调配","分兵",jade,not g.draft.is_empty())
	text(180,442,"统军合计   %d"%cap,16,muted)
	troop_bar(189,476,180,g.troops,cap,100,limit)
	button(178,488,51,"−","减兵",pale,g.troops>100)
	center(279,495,"%d 兵"%g.troops,17,gold)
	button(329,488,51,"+","加兵",pale,g.troops<limit)
	button(178,535,202,"全部   %d 兵"%limit,"全军",pale,limit>=100)
	text(180,580,"携粮 %d    金 %d"%[food,fee],16,muted)
	text(180,603,"自选配兵" if g.layout.saved and s.corps.total(g.layout.saved)==g.troops else "按实际兵源自动配兵",14,amber)
	if issue:center(1098,649,issue,16,gold)
	else:button(1023,640,237,"确认出征","确认出征",red)
func meet():
	var e=s.event
	var result=e.kind=="战报"
	var site=s.cities.get(e.p)
	var loc=site.title if site else "野外 %d，%d"%[e.p%s.w,int(e.p/s.w)]
	if e.p in s.state.fords:loc=s.state.fords[e.p].title
	if result:
		window(("手动战报  ·  " if e.has("manual") else "战报  ·  ")+loc+"    "+e.sides[0 if e.win else 1]+"胜",112)
		text(724,140,"第 %d 回合   ·   %s 对 %s"%[e.day+1,e.sides[0],e.sides[1]],17,amber)
		if e.has("plan"):text(1000,140,s.growth.PLANS[e.plan]+" 对 "+s.growth.PLANS[e.enemy_plan],16,white)
	else:
		window(("据点遇袭" if e.get("protect",false) else "两军相遇" if e.f>=0 else "兵临城下")+"    /    "+loc,112)
		if e.has("plan"):
			text(726,140,"我方 "+s.growth.PLANS[e.plan]+"   ·   敌方 "+s.growth.PLANS[e.enemy_plan],16,amber)
			button(974,132,279,"战术  "+s.growth.RULE[e.plan]+"  ›","战术",jade,e.rank>0,42)
	if not result:s.muster.scan(s,e)
	if e.get("aids",[]):
		var ready=e.aids.filter(func(a):return a.on)
		button(178,593 if result else 610,202,("援军战报" if result else "选择援军")+" %d / %d"%[ready.size(),e.aids.size()],"集结",jade,true,32)
	var participants=e.left+e.get("left_bench",[])+e.right+e.get("bench",[])
	var pages=maxi(1,ceili(participants.size()/8.0))
	var page=clampi(e.get("list_page",0),0,pages-1)
	var places={}
	for n in e.left:places[n]="我军"
	for n in e.right:places[n]="敌军"
	for n in e.get("bench",[]):places[n]="预备"
	if result:
		for n in participants:
			var dest=e.get("fates",{}).get(n,{}).get("where","")
			places[n]=e.sides[0 if n in e.left or n in e.get("left_bench",[]) else 1]+(" · "+dest if dest else "")
	officer_table(sorted_names(participants,"battle",places).slice(page*8,page*8+8),places,"battle")
	officer_footer(pages,page,"战")
	for i in 2:
		var y=201+i*164 if result else 208+i*129
		var total=e.own if i==0 else e.other
		box(178,y,202,156 if result else 116,Color("1b3649") if i==0 else Color("492b2a"))
		if result:
			var lost=e.lost if i==0 else e.kill
			var counts=e.totals[i]
			center(279,y+7,e.sides[i]+("  ·  胜" if e.win==(i==0) else "  ·  败"),18,gold)
			center(279,y+37,"%d  →  %d 兵"%[total,total-lost],17)
			center(279,y+65,"兵力损失  %d"%lost,17,coral)
			center(279,y+97,"阵亡 %d    负伤 %d"%[counts["阵亡"],counts["负伤"]],15,white)
			center(279,y+125,"被俘 %d    投降 %d"%[counts["被俘"],counts["投降"]],15,amber)
		else:
			center(279,y+10,"我军" if i==0 else e.title,20,gold)
			center(279,y+46,"兵力  %d"%total,17)
			center(279,y+79,"%d 名武将"%(e.left.size() if i==0 else e.right.size()),16,muted)
	if result:
		center(279,530,e.get("manual",{}).get("reason","兵损含伤亡与溃散"),15,muted)
		if e.has("waves"):
			center(279,561,"%d 轮 · 城防 −%d"%[e.waves,e.wall_loss],16,gold)
			explain(Rect2(178,553,202,36),e.detail.left(64) if e.detail else "空城接管")
		button(178,634,202,"继续结算" if g.turns.active and not s.state.ends else "返回地图","返回地图",jade,true,46)
	else:
		center(279,469,("守军迎战" if e.get("protect",false) else ("自动首轮  %d%%" if e.has("reserve") else "自动胜率  %d%%")%(s.muster.odds(s,e) if e.aids.any(func(a):return a.on) else e.chance)),20,gold)
		if e.has("reserve"):center(1095,647,"预备 %d 兵 · 手动合战"%e.reserve,16,amber)
		button(178,510,202,"自动战斗","",red,true,44)
		button(178,565,202,"手动战斗" if e.other>0 else "空营无需交战","手动战斗",jade,e.own>0 and e.other>0,40)
		if not e.get("protect",false):button(178,648,202,"撤退")
func popup():
	if s.event:meet();return
	if s.state.ends:
		window(s.state.ends)
		center(720,311,"第 %d 日    已占领 %d 处据点"%[s.state.day+1,s.cities.values().filter(func(c):return c.side==s.player).size()],23)
		button(612,537,216,"重新出征","",red)
		return
	match g.panel:
		"敌情":news_panel()
		"驻城调配":g.transfer.draw(self)
		"部队列表":squad_book()
		"解散确认":confirm_dismiss()
		"军务":agenda_panel()
		"全国武将","全国城池":ranks.draw(self)
		"战局":standings()
		"内政":province()
		"城池":city()
		"处置俘将":prisoner_panel()
		"出征":dispatch()
		"建设":construction()
		"资质":accounts()
		"训练":training()
		"渡口":
			var p=g.selected_build
			var side=s.river.owner(s,p)
			window(s.river.docks[p]+"    ·    "+s.cfg.factions[side]+"军")
			center(720,231,"守军 %d 人"%s.state.fords[p].men if p in s.state.fords else "归属"+s.cities[p].title,22,gold)
			center(720,304,"己方渡口可登船，选中队伍后右键河道。" if side==s.player else "选中队伍，右键攻占该渡口。",20,white)
			center(720,359,"沿河行军消耗减半，右键另一处渡口登陆。",19,mist)
			center(720,407,"上岸后本回合行动点归零。",20,gold)
			button(620,517,200,"返回地图","关闭")
		"帮助":
			window("军令    ·    主地图操作")
			style_choices(404,626)
			text(303,634,"主题 F10",16,gold)
			var lines=["左键选队，右键立即移动。每队每回合 64 点，耗尽后下回合续行。","右键友军跟随。右键己城入驻，入城后可恢复体力、养伤、调兵。Z 查看队伍。","从己方渡口右键河道下水，水上耗点减半。右键渡口上岸，敌方渡口须先攻占。","登陆清空本回合行动点，余程下轮续行。F 定位起始港，港口直航消耗一艘船。","鼠标移到边缘或中键拖图，滚轮缩放。Shift + 中键旋转，W D 俯仰。","I 敌军，L 军务，V 范围，青色当轮，金色后续。空格待命队，回车结束回合。","左下小地图左键定位、右键下令。Home 本营，N 回正，M 全图，G 天下，R 重开。","Shift + 回车连行至多五轮。行动中空格加速，Esc 本轮停。J 回看战报。"]
			for i in lines.size():text(301,207+i*43,lines[i],18)
			button(301,572,174,"F5  保存","保存")
			button(494,572,174,"F9  读取","读取")
			button(690,572,174,"返回本营","本营")
			button(881,572,124,"重新开始","重开")
			button(1016,572,134,"配色 F11","配色",jade)
		"重开":
			window("重新开始")
			center(720,322,"未保存的进度将丢失，确定重新出征？",23)
			button(612,514,216,"重新出征","",red)
		"设施":
			var t=s.state.buildings[g.selected_build]
			window(t+"    ·    野外设施")
			center(720,293,{"市集":"交易获得 240 金","营寨":"士气恢复至 100","矿场":"采掘获得 240 金","农田":"补给 300 粮草","兵营":"野外兵营不补兵，请先入城，再点队伍旁的调配","烽火台":"查阅军报"}[t],22,gold)
			center(720,374,"先右键前往此处，再选中部队并点击设施。每处每日可用一次。",18)
			if t!="兵营":button(618,517,204,"利用","",jade)
		"军报":
			window("军报    ·    最近军情")
			for i in mini(9,s.state.log.size()):text(306,204+i*47,s.state.log[i],17)
		"成长":career()
		"武将","军情":
			officer_book()
func officer_places(enemy):
	var places={}
	for a in s.armies.values():
		if (enemy and a.id==g.office) or (not enemy and a.side==s.player):
			for n in a.names:places[n]=a.names[0]+"队"
	if not enemy:
		for c in s.cities.values():
			if c.side!=s.player:continue
			for n in c.pool:places[n]=c.title
			for n in c.captives:places[n]=c.title+" · 囚"
		for n in s.state.fallen:places[n]="—"
	return places
func officer_book():
	var enemy=g.panel=="军情"
	window("敌军将领" if enemy else "武将录",112)
	var places=officer_places(enemy)
	var names=sorted_names(places.keys(),"enemy" if enemy else "book",places)
	if names.is_empty():
		center(720,380,"暂无武将",22,muted)
		return
	const COUNT=8
	var pages=ceili(names.size()/float(COUNT))
	if g.seek_hero:
		g.page=maxi(0,int(names.find(g.hero)/COUNT))
		g.seek_hero=false
	g.page=clampi(g.page,0,pages-1)
	var rows=names.slice(g.page*COUNT,(g.page+1)*COUNT)
	if g.hero not in rows:g.hero=rows[0]
	var h=s.heroes[g.hero]
	button(354,133,139,"全国武将榜","全国武将",jade)
	text(516,143,"共 %d 人   ·   点表头排序"%names.size(),16,muted)
	gauge(872,153,40,7,100,100,HP)
	text(923,143,"健康",16)
	gauge(1002,153,40,7,100,100,STAMINA)
	text(1053,143,"体力",16)
	skin("quiet",178,210,202,396)
	portrait(g.hero,188,220,182)
	center(279,411,"%s  ·  %d 级"%[g.hero,h.level],22,gold)
	center(279,446,("名将 · " if g.hero in s.economy.rules.renowned else "")+h.status+"   "+places[g.hero],15,muted)
	for j in 2:
		var y=477+j*40
		var value=health(h) if j==0 else stamina(h)
		text(194,y,["健康","体力"][j],16,white)
		var limit=100 if j==0 else h.max_energy
		text(276,y,"%d / %d"%[value,limit],15,muted)
		gauge(195,y+26,168,9,value,limit,HP if j==0 else STAMINA)
	if not enemy:button(182,560,100,"成长装备","成长",jade)
	button(286,560,90,"兵种","将才",jade)
	officer_table(rows,places,"book")
	officer_footer(pages)
func officer_table(rows,places,mode):
	var drafting=mode in ["draft","transfer"]
	var city_list=mode=="city"
	var battle=mode=="battle"
	var stats=["武力","统率","智力","政治","魅力","忠诚"]
	var keys=["war","lead","wit","politics","charm","loyal"]
	var scope="prison" if city_list and g.prison else "enemy" if mode=="book" and g.panel=="军情" else mode
	sort_head(scope,"武将",439,80)
	sort_head(scope,"等级",504,48)
	sort_head(scope,"统军",996,60)
	sort_head(scope,"健康",567,72)
	sort_head(scope,"体力",644,76)
	for j in 6:sort_head(scope,stats[j],706+47*j,46)
	sort_head(scope,"状态",1056,56)
	sort_head(scope,"编队" if drafting else "原属 / 去向" if battle and s.event.has("roster") else "阵营" if battle else "驻地 / 身份" if city_list else "原属 / 关押地" if mode=="captives" else "所在城池 / 队伍",1172,168)
	for i in rows.size():
		var n=rows[i]
		var u=s.event.roster[n] if battle and s.event.has("roster") else s.heroes[n]
		var y=231+i*48
		var r=Rect2(398,y,862,46)
		var slot=g.draft.find(n) if drafting else -1
		var picked=slot>=0 if drafting else n==g.chosen if city_list or mode=="captives" else not battle and n==g.hero
		var returning=mode=="transfer" and n in s.armies[g.transfer.uid].names
		var enabled=not battle and (not drafting or picked or ((not u.injury or returning) and g.draft.size()<3))
		if r.has_point(g.mouse):
			if mode=="transfer":
				explain(r,"调回城内 · "+n if picked else "调入队伍 · "+n if enabled else "养伤中" if u.injury and not returning else "已满三人，请先点队中武将调回")
			elif drafting:
				explain(r,"点击移除"+n if picked else "点击将"+n+"加入编队" if enabled else "正在养伤，暂时不能出征" if u.injury else "已选满三人，请先移除一人")
			elif city_list:
				explain(r,"选择"+n+("，然后点击劝降" if g.prison else "，然后点击任命太守") if s.cities[g.city_id].side==s.player else n+"  ·  "+u.status)
			elif mode=="captives":explain(r,"选择处置"+n)
			elif not battle:explain(r,"点击查看"+n+"的画像与状态")
		if enabled:buttons.append([r,("选俘/" if mode=="captives" else "将/" if drafting or city_list else "选像/")+n])
		draw_rect(r,jade if picked else pale if enabled and r.has_point(g.mouse) else Color("182c35") if i%2==0 else Color("13242c"))
		if picked:draw_rect(Rect2(398,y,3,46),gold)
		portrait(n,403,y+6,34)
		text(441,y+12,n,15,gold if picked else white)
		center(510,y+12,u.level,15,amber)
		center(996,y+11,u.command,16,amber)
		gauge(533,y+10,109,8,health(u),100,HP)
		gauge(533,y+29,109,8,stamina(u),u.max_energy,STAMINA)
		center(664,y+2,health(u),14)
		center(664,y+21,stamina(u),14)
		for j in 6:
			var v=int(u[keys[j]])
			center(706+47*j,y+11,v,17,gold if v>=90 else white)
		center(1056,y+12,u.status,16,muted if u.status=="在役" else gold)
		if drafting:
			var label=["领军","同行一","同行二"][slot] if picked else "养伤中" if u.injury else "可选" if enabled else "已满"
			if mode=="transfer" and not picked:
				var c=s.cities[g.transfer.city]
				label="太守" if n==c.gov else "守将" if n in c.leaders else "驻将"
			center(1172,y+11,label,17,gold if picked else white if enabled else muted)
		else:center(1172,y+11,places[n],16,Color("ffad91") if places[n]=="敌军" else Color("96d8ef") if places[n]=="我军" or places[n].ends_with("队") else gold if "太守" in places[n] else white)
func officer_footer(pages,page=-1,prefix=""):
	if page<0:page=g.page
	draw_line(Vector2(180,625),Vector2(1258,625),brass)
	button(513,640,119,"上一页",prefix+"上一页",pale,page>0)
	center(720,647,"%d   /   %d"%[page+1,pages],18,gold)
	button(808,640,119,"下一页",prefix+"下一页",pale,page+1<pages)
func compact_list(names,x,top,w,step,mode):
	for i in names.size():
		var n=names[i]
		var h=s.heroes[n]
		var y=top+i*step
		var r=Rect2(x,y,w,step-3)
		var draft=mode=="draft"
		var live=draft or mode=="team"
		if live:explain(r,"从编队移除"+n if draft else "在武将录中查看"+n)
		if live:buttons.append([r,("将/" if draft else "画像/")+n])
		var d=step-11
		skin("chip",x,y,w,step-3,Color(.56,.8,.78,.22 if live and r.has_point(g.mouse) else .09))
		portrait(n,x+5,y+4,d)
		var left=x+d+12
		text(left,y+int((step-24)/2),n,16,gold if i==0 else white)
		var bw=63 if draft else 69
		var mid=y+int(step/2)
		gauge(left+55,mid-10,bw,5,health(h),100,HP)
		gauge(left+55,mid-2,bw,5,stamina(h),h.max_energy,STAMINA)
		if draft:
			text(left+55,mid+6,"带兵 %d"%h.command,13,muted)
			text(x+w-26,y+13,"×",18,gold)
		else:
			text(left+132,mid-18,"%d级  武%d"%[h.level,h.war],13,white)
			text(left+132,mid,"统军 %d"%h.command,13,amber)
			if w>=295:text(x+w-48,mid-12,h.status,15,muted)
func _draw():
	draw_game()
	if g and g.options:display_options()
func draw_game():
	if g==null:return
	s=g.sim
	buttons=[]
	news_rect=Rect2()
	hint=""
	if g.rts:
		g.rts.draw(self)
		paint_hint()
		return
	if g.layout.mode:
		g.layout.draw(self)
		paint_hint()
		return
	if g.panel=="选国":
		opening()
		paint_hint()
		return
	if s.state.weather in ["雨","雪"]:
		var snow=s.state.weather=="雪"
		for j in 340:
			var p=Vector2(fposmod(j*747.34-g.t*48,1440),fposmod(j*135.72+g.t*(61 if snow else 474),810))
			if snow:draw_circle(p,1.8,Color(1,1,1,.73))
			else:draw_line(p,p+Vector2(-1,12),Color(.75,.87,1,.41),1.2)
	if not g.hidden:
		if g.before_map:overview()
		else:
			tags()
			march_info()
			bars()
			news_strip()
			compass(Vector2(1387,123),g.yaw)
	else:g.labels={}
	if g.panel or s.event or s.state.ends:
		buttons=[]
		hint=""
		popup()
	paint_hint()
const atlas=Rect2(0,0,1440,740)
var plan=JSON.parse_string(FileAccess.get_file_as_string("res://data/atlas.json"))
var scroll=preload("res://art/realm.jpg")
var realm=preload("res://art/realm.jpg")
var national=false
var seals={}
const paper=Color("fff3d2")
const charcoal=Color("38372b")
const cinnabar=Color("963e29")
func chart(p):return Vector2(9+p.x,7+14.8*p.y/s.DZ)
func unchart(p):return Vector2(p.x-9,(p.y-7)*s.DZ/14.8)
func map_pick(p):
	for i in seals:
		if seals[i].distance_to(p)<10:return i
	for i in g.labels:
		if g.labels[i].has_point(p):return i-10000
	return s.nearest(unchart(p))
var positions={}
var domains={}
func layout():
	if positions:return
	var border=PackedVector2Array([Vector2(0,0)])
	for n in plan.coast:border.append(Vector2(n[0]*1.22,n[1]).clamp(Vector2.ZERO,atlas.size))
	border.append(Vector2(0,740))
	var obstacles=[Rect2(23,20,80,240),Rect2(1306,15,134,121)]
	for bank in s.river.docks:obstacles.append(Rect2(chart(s.point(bank))-Vector2(10,10),Vector2(20,20)))
	for c in s.cities.values():
		var p=chart(s.point(c.p))
		obstacles.append(Rect2(p-Vector2(11,10),Vector2(22,20)))
	for c in s.cities.values():
		var p=chart(s.point(c.p))
		var area=atlas
		var poly=PackedVector2Array([Vector2(0,0),Vector2(1440,0),Vector2(1440,740),Vector2(0,740)])
		for b in s.cities.values():
			if c.p==b.p:continue
			var q=chart(s.point(b.p))
			var axis=q-p
			var mid=(q+p)*.5
			var cut=PackedVector2Array()
			for i in poly.size():
				var a=poly[i-1]
				var end=poly[i]
				var d1=axis.dot(a-mid)
				var d2=axis.dot(end-mid)
				if (d1<=0)!=(d2<=0):cut.append(a.lerp(end,d1/(d1-d2)))
				if d2<=0:cut.append(end)
			poly=cut
		domains[c.p]=Geometry2D.intersect_polygons(poly,border)
		var size=Vector2(16*c.title.length()+7,21)
		var best=INF
		var loc=p
		for radius in [0,10,22,36,55,75]:
			for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
				var offset=dir*(size*.5+Vector2(11+radius,11+radius))
				var rect=Rect2(p+offset-size*.5,size)
				if not area.grow(-10).encloses(rect):continue
				var score=offset.length()+absf(offset.x)*.06
				for other in obstacles:
					if other.intersects(rect):score+=500+rect.intersection(other).get_area()
				if score<best:best=score;loc=p+offset
			if best<500:break
		positions[c.p]=loc
		obstacles.append(Rect2(loc-size*.5,size))
func pigment(side):
	return Insignia.color(side,"" if g.panel=="选国" else s.player).darkened(.32)
func print_name(p,v,size,col,rim=4):
	var w=font.get_string_size(v,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var loc=Vector2(round(p.x-w*.5),round(p.y+size*.35))
	draw_string_outline(font,loc,v,HORIZONTAL_ALIGNMENT_LEFT,-1,size,rim,paper)
	draw_string_outline(font,loc,v,HORIZONTAL_ALIGNMENT_LEFT,-1,size,1,col)
	draw_string(font,loc,v,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
	return Rect2(loc.x-4,p.y-size*.5-3,w+8,size+6)
func fort(p,kind,tint,large=false):
	var k=.71 if large else .57
	draw_set_transform(p,0,Vector2.ONE*k)
	draw_circle(Vector2(1,2),13,Color("5b492747"))
	draw_circle(Vector2.ZERO,12,paper)
	if kind=="port":
		draw_colored_polygon(PackedVector2Array([Vector2(-13,4),Vector2(13,4),Vector2(7,10),Vector2(-8,10)]),charcoal)
		draw_line(Vector2(0,-12),Vector2(0,5),charcoal,2)
		for side in [-1,1]:
			var pts=PackedVector2Array([Vector2(side,-10),Vector2(side*9,1),Vector2(side,1),Vector2(side,-10)])
			draw_colored_polygon(pts,tint)
			draw_polyline(pts,charcoal,1.4,true)
		draw_line(Vector2(-12,12),Vector2(12,12),Color("377782"),2)
	else:
		for d in [-1,1]:
			draw_rect(Rect2(d*10-4,-1,8,10),charcoal)
			draw_rect(Rect2(d*10-3,1,6,6),paper)
			for j in 2:draw_rect(Rect2(d*10-4+5*j,-4,3,4),charcoal)
		draw_rect(Rect2(-8,-6,16,16),charcoal)
		draw_rect(Rect2(-6,-5,12,13),paper)
		draw_rect(Rect2(-3,2,6,8),charcoal)
		draw_circle(Vector2(0,2),3,charcoal)
		for x in [-5,0,5]:draw_rect(Rect2(x-1,-5,2,4),tint)
		for i in (2 if large or kind=="gate" else 1):
			var y=-5-i*6
			var w=11-3*i
			draw_rect(Rect2(-5,y-5,10,4),tint)
			var roof=PackedVector2Array([Vector2(-w,y-3),Vector2(-w*.63,y-3),Vector2(0,y-8),Vector2(w*.63,y-3),Vector2(w,y-3),Vector2(w-2,y),Vector2(2-w,y)])
			draw_colored_polygon(roof,charcoal)
			draw_line(Vector2(-w+2,y),Vector2(w-2,y),tint,2)
	draw_set_transform(Vector2.ZERO)
func compass(p,angle):
	draw_circle(p,28,Color("f8ebcbdc"))
	draw_arc(p,26,0,TAU,48,charcoal,1.2,true)
	for i in 16:
		var v=Vector2.UP.rotated(i*TAU/16)
		draw_line(p+v*22,p+v*26,charcoal,1)
	var v=Vector2.UP.rotated(angle)
	var u=v.orthogonal()*5
	for j in [-1,1]:
		draw_colored_polygon(PackedVector2Array([p+u,p-u,p+v*j*22]),cinnabar if j==1 else charcoal)
	draw_circle(p,2,paper)
	print_name(p+v*38,"北",16,cinnabar)
func overview():
	g.labels={}
	seals={}
	layout()
	draw_texture_rect(realm,atlas,false,atlas_tint)
	if national:
		for c in s.cities.values():
			var color=pigment(c.side)
			for poly in domains[c.p]:
				if poly.size()<3:continue
				draw_colored_polygon(poly,Color(color,.145))
				draw_polyline(poly,Color(color,.24),.9,true)
		for n in s.map.regions:
			var spot=chart(s.point(s.idx([n[1],n[2]])))
			if not positions.values().any(func(loc):return loc.distance_to(spot)<36):
				print_name(spot,n[0],21,Color("766344"),2)
	else:
		for road in s.map.roads:
			var ribbon=PackedVector2Array()
			for n in road:ribbon.append(chart(s.point(s.idx(n))))
			draw_polyline(ribbon,Color("784f2c90"),1.5,true)
		for v in s.state.convoys:print_name(chart(s.point(v.p)),"运",15,charcoal,1)
	movement(true)
	ferries(true)
	for k in g.selected:
		if k not in s.armies:continue
		var a=s.armies[k]
		var p=chart(a.pos)
		for step in a.voyage+a.path if a.side==s.player else a.path:
			var q=chart(s.point(step))
			draw_line(p,q,paper,4,true)
			draw_dashed_line(p,q,cinnabar,2.5,6)
			p=q
	draw_rect(atlas.grow(-8),Color("866339a0"),false,1.5)
	draw_rect(atlas.grow(-12),Color("86633970"),false,1.)
	var title="天下形势" if national else "九州军略"
	box(33,32,53,176,Color("f8eccedb"),Color("735939"))
	for i in 4:print_name(Vector2(60,57+40*i),title[i],29,charcoal,2)
	box(44,215,33,34,pigment(s.player),paper)
	print_name(Vector2(60,232),s.cfg.factions[s.player],20,paper,0)
	compass(Vector2(1364,78),0)
	print_name(Vector2(1364,117),"南",15,charcoal)
	print_name(Vector2(1325,78),"西",15,charcoal)
	print_name(Vector2(1403,78),"东",15,charcoal)
	print_name(Vector2(1288,459),"东   海",25,Color("496b70"),2)
	print_name(Vector2(1033,675),"南   海",22,Color("496b70"),2)
	var available=[]
	if g.selected and g.selected[0] in s.armies:
		var unit=s.armies[g.selected[0]]
		if unit.p in s.cities and not unit.voyage:available=s.destinations(unit.p)
	for c in s.cities.values():
		var p=chart(s.point(c.p))
		var tint=pigment(c.side)
		seals[c.p]=p
		if c.p in available:draw_circle(p,14,Color("3dccc6"))
		var loc=positions[c.p]
		if loc.distance_to(p)>30:draw_line(p,loc,Color(charcoal,.8),1,true)
		fort(p,c.type,tint,c.level==5)
		g.labels[10000+c.p]=print_name(loc,c.title,16 if c.type=="city" else 14,tint,3)
	if not national:
		for a in s.armies.values():
			if s.stationed(a):continue
			var p=chart(g.location(a))
			var t=pigment(a.side)
			if a.p in seals and not a.voyage and not a.path:p=seals[a.p]+Vector2(-14 if a.id%2==0 else 14,4)
			if a.id in g.selected:draw_arc(p,7,0,TAU,32,cinnabar,2,true)
			draw_circle(p,5,paper)
			draw_circle(p,3,t)
			draw_line(p,p+Vector2(0,-16),charcoal,1.5)
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-16),p+Vector2(-12,-14),p+Vector2(0,-8)]),t)
	march_info(true)
	var hot=map_pick(g.mouse) if atlas.has_point(g.mouse) else -1
	if hot in seals:
		var c=s.cities[hot]
		draw_arc(seals[hot],13,0,TAU,40,cinnabar,2,true)
		var info=s.cfg.factions[c.side]+" · "+c.title+"    驻军 "+str(c.guard)
		if c.type=="port":info+="    船 "+str(c.ships)
		box(548,683,344,39)
		center(720,691,info,17,gold)
	elif s.timer>0:
		box(425,683,590,39)
		center(720,691,s.note,16,gold)
	box(0,740,1440,70)
	for i in 3:
		var side=["wei","shu","wu"][i]
		draw_circle(Vector2(28+i*85,775),8,paper)
		draw_circle(Vector2(28+i*85,775),6,pigment(side))
		text(42+i*85,762,s.cfg.factions[side]+("我" if side==s.player else "敌")+" "+str(s.total(side)),17,paper)
	if not g.selected:text(288,762,"左键定位   ·   右键下令   ·   T 战局",17,paper)
	button(633,753,205,"待命队伍 %d   空格"%g.turns.pending(s).size(),"待命队",jade,true,44)
	button(860,753,210,"结束回合   回车","结束回合",red,true,44)
	button(1096,753,154,"军略  G" if national else "天下  G","切图",pale,true,44)
	button(1268,753,150,"返回  M","全图",jade,true,44)
func province():
	var c=s.cities[g.city_id]
	var earns=s.daily_income(c)
	var list=g.owned()
	window(c.title+"    ·    郡府内政")
	button(742,133,127,"上一城","前城")
	button(882,133,127,"下一城","后城")
	for i in 3:
		var x=299+286*i
		box(x,207,270,96,Color("19313b"))
		text(x+17,217,["国库","粮仓","人口"][i],16,muted)
		text(x+17,244,str([s.economy.funds[c.side],c.food,c.pop][i]),26,gold)
		text(x+130,256,["本城 %+d"%earns[0],"每日 %+d"%earns[1],"治安 %d"%c.order][i],15,white)
	ledger_hint(c,Rect2(299,207,558,96))
	text(301,317,"太守    "+(c.gov if c.gov else "空缺")+"        农业 %d     商业 %d     城防 %d     驻军 %d"%[c.farm,c.trade,c.wall,c.guard],18)
	button(300,361,191,"税赋 · "+["轻","常","重"][c.tax],"税率",pale)
	button(506,361,213,"委任 · "+["手动","均衡","屯田","备战"][c.policy],"委任",jade)
	text(743,368,"今日处置    "+(c.work if c.work else "暂无"),16,gold)
	for j in 3:button(300+190*j,415,174,["垦田","通商","修城"][j]+" +%d   %d金"%[8+s.growth.civic(s,c),s.economy.devcost(c,["农业","商业","修城"][j])],["农业","商业","修城"][j])
	button(872,415,267,"各城委任 · 均衡","全委任",jade)
	button(300,467,216,"驻军目标   %d"%c.get("quota",4000),"目标兵力",jade)
	button(529,467,224,"择优任命太守","择优",pale,not c.pool.is_empty())
	button(766,467,150,"全境手动","全手动")
	button(929,467,210,"全境备战","全备战",red)
	text(300,624,["太守在城才自然发展，可另设委任","均衡发展，按需征兵","优先农业，不额外募兵","优先征兵，其次修城"][c.policy]+"    ·    委任募兵后至少保留 250 金、800 粮",15,muted)
	if list.size()>1:
		var dest=list[g.receiver%list.size()]
		var cargo=s.economy.rules.transport.amounts[g.cargo]
		button(300,521,215,"送往 · "+s.cities[dest].title,"收货城")
		button(530,521,240,"运粮  %d"%cargo,"货物")
		button(786,521,139,"派车","派车",jade)
	button(942,521,197,"返回城池","城池")
	if s.state.convoys:
		var v=s.state.convoys[0]
		text(300,588,"%d 队在途    首队  %s → %s    %d 粮    还需 %d 天"%[s.state.convoys.size(),s.cities[v.src].title,s.cities[v.dest].title,v.food,ceili(float(v.route.size())/roundi(s.economy.rules.transport.stepsPerDay*(1.+.01*v.get("boost",0))))],17,gold)
	else:text(300,588,"陆路运输每日推进五格，途经敌军或失陷据点会损失物资。",16,muted)
func opening():
	g.labels={}
	draw_texture_rect(realm,Rect2(0,0,1440,810),false,Color(.86,.83,.74)*atlas_tint)
	draw_rect(Rect2(0,0,1440,810),Color("15252b35"))
	draw_rect(Rect2(19,19,1402,772),Color("f3d69c"),false,1.5)
	draw_rect(Rect2(25,25,1390,760),Color("866c42"),false,1.)
	print_name(Vector2(720,102),"三 国 乱 世",68,Color("192b2d"),7)
	box(881,60,40,84,cinnabar,paper)
	for j in 2:center(901,66+36*j,"九州"[j],25,paper)
	print_name(Vector2(720,184),"三 分 归 一    ·    选 择 起 兵 势 力",22,charcoal,3)
	for i in 3:
		var side=["wei","shu","wu"][i]
		var capital=s.cities[s.by_id[s.cfg.starts[side].capital]]
		var x=175+i*381
		var r=Rect2(x,245,328,390)
		var hot=r.has_point(g.mouse)
		var tint=pigment(side)
		var paint=tint.lightened(.12) if hot else tint
		draw_rect(r,ink)
		draw_rect(Rect2(x,245,328,143),Color(paint,.88))
		draw_rect(r.grow(-6),gold if hot else brass,false,1.6)
		for e in [-1,1]:
			for k in 4:
				draw_line(Vector2(x+164+e*80,306+k*6),Vector2(x+164+e*(127-k*8),306+k*6),Color(gold,.46),1.)
		draw_arc(Vector2(x+164,317),53,0,TAU,64,Color(gold,.86),1.6,true)
		center(x+164,267,s.cfg.factions[side],69,paper)
		center(x+164,392,capital.title+"    /    "+str(s.total(side))+" 据点",23,gold)
		var fronts=[]
		for group in s.cfg.starts[side].troops:
			fronts.append(s.cities[s.by_id[group.get("base",capital.id)]].title+" · "+group.names.front()+"队")
		center(x+164,422,"    /    ".join(fronts),15,white)
		compact_list(s.cfg.starts[side].troops[0].names,x+12,447,304,34,"start")
		box(x+33,550,262,54,paint,gold if hot else brass)
		center(x+164,563,"起兵    "+str(i+1),20,paper)
		explain(r,"选择"+s.cfg.factions[side]+"国，首都"+capital.title+"，"+"、".join(fronts)+"  ["+str(i+1)+"]")
		buttons.append([r,s.cfg.factions[side]])
	var saved=FileAccess.file_exists(s.save_path)
	button(180,674,220,"继续上次战局    F9" if saved else "尚无战役存档","读取",ink,saved,48)
	button(412,674,201,"守城演武    F5","守城演武",jade,true,48)
	button(625,674,201,"攻城演武    F6","攻城演武",jade,true,48)
	button(838,674,205,"援军演武    F7","援军演武",jade,true,48)
	button(1055,674,205,"野战演武    F8","演武",jade,true,48)
	style_choices(347,737)
	button(1110,737,150,"配色  F11","配色",jade,true,36)
	if s.timer>0 and s.note=="没有可用存档":center(720,640,s.note,16,gold)
func standings():
	window("天下战局    ·    "+s.cfg.factions[s.player]+"军")
	button(690,133,145,"全国武将榜","全国武将",jade)
	button(845,133,145,"全国城池榜","全国城池",jade)
	text(300,206,"统一进度    %d / %d     ·     第 %d 日      ·      已攻占 %d 次"%[s.total(s.player),s.cities.size(),s.state.day+1,s.state.conquests],21,gold)
	for j in 3:
		var side=["wei","shu","wu"][j]
		var y=264+86*j
		var n=s.total(side)
		var soldiers=0
		var field=0
		for c in s.cities.values():
			if c.side==side:soldiers+=c.guard
		for a in s.armies.values():
			if a.side==side:soldiers+=a.men;field+=1
		box(301,y,56,56,team(side))
		center(329,y+9,s.cfg.factions[side],25,gold)
		text(384,y,("据点 %d    总兵力 %d    在外 %d 队"%[n,soldiers,field]) if n else "势力已灭",18)
		draw_rect(Rect2(385,y+38,724,11),Color("31404a"))
		draw_rect(Rect2(385,y+38,724.*n/s.cities.size(),11),pigment(side).lightened(.24))
	text(301,530,"占领全部据点获胜，失去最后一处据点则败北。定位前线后可右键敌城下令。",17,muted)
	button(300,588,215,"前往本营","本营")
	button(540,588,235,"定位可达敌城","前线",jade)
	button(800,588,161,"军报","军报")
	button(981,588,156,"存档 F5","保存")

var march=preload("res://game/march.gd").new()
var show_range=true
func movement(full=false):
	if not g.selected or g.turns.active or g.panel or s.event:return
	var a=s.armies.get(g.selected[0])
	if not a:return
	if s.moving(a):return
	march.refresh(s,a)
	if show_range and (not full or not national):
		for n in march.reach:
			var p=s.point(n)
			var q=chart(p) if full else g.screen(g.world.place(n))
			if q.x<0 or q.x>1440 or q.y<60 or q.y>735:continue
			var tint=Color("ffab6e") if s.hostile(n) else Color("78ecce")
			if full:
				draw_circle(q,6,Color(tint,.52))
			else:
				var ring=PackedVector2Array()
				for i in 7:ring.append(g.screen(g.world.at(p+Vector2.UP.rotated(PI*i/3.)*9.8)+Vector3.UP*.22))
				if not ring.has(Vector2(-1000,-1000)):
					draw_polyline(ring,Color(tint,.46),1.35,true)
					draw_circle(q,3.,tint)
func march_info(full=false):
	if not g.selected or g.panel or s.event or g.turns.active:return
	var a=s.armies.get(g.selected[0])
	if not a:return
	var route=a.voyage if a.voyage else a.path
	var probe=false
	if not s.moving(a) and not a.voyage and not a.retreat and g.mouse.y>66 and g.mouse.y<(730 if full else 648) and (full or not orders.has_point(g.mouse)):
		var p=map_pick(g.mouse) if full else g.hit(g.mouse)
		if not full:
			var id=g.pick(g.mouse)
			if id in s.armies:p=s.armies[id].p
			elif id>=10000:p=id%10000
		if p>=0 and (a.port>=0 or s.river.water.has_point(p)):
			route=s.river.route(a.p,p)
			probe=true
		elif a.port<0 and p!=a.p and s.legal(p):
			route=s.ferry(a.p,p) if a.p in s.cities and p in s.destinations(a.p) and s.cities[a.p].side==s.player else march.hover(s,a,p)
			probe=true
	var caption="移动力 %d    ·    V %s范围"%[march.points(s,a),"隐藏" if show_range else "显示"]
	if route:
		var direct=probe and a.p in s.cities and route.back() in s.destinations(a.p) and s.cities[a.p].side==s.player
		var ship=direct or s.river.water.has_point(route.front())
		var plan=march.forecast(s,a,route,ship)
		var goal=route.back()
		var label=s.cities[goal].title if goal in s.cities else "目标"
		var cost=plan.ticks
		caption=("预览" if probe else "军令")+"    "+label+"    ·    消耗 %d / %d    ·    约 %d 回合%s"%[cost,march.points(s,a),plan.days,"接战" if s.hostile(goal) else "到达"]
		if ship and goal in s.river.docks:caption="登陆"+s.river.docks[goal]+(" · 先攻占" if s.hostile(goal) else "")+" · 上岸行动点归零"
		elif ship:caption="河道行军 · 耗点减半 · 预计消耗 %d 点"%cost
		elif goal in s.river.docks and s.hostile(goal):caption="攻占"+s.river.docks[goal]+"  ·  约 %d 回合"%plan.days
		if direct and not s.cities[a.p].ships:caption="港口缺船，需先造船"
		var prev=chart(a.pos) if full else g.screen(g.world.at(g.location(a))+Vector3.UP*.4)
		for j in plan.costs.size():
			var point=chart(s.point(route[j])) if full else g.screen(g.world.place(route[j])+Vector3.UP*.4)
			var color=Color("45ccb1") if plan.costs[j]<=march.points(s,a) else Color("f4b557")
			if prev.x>-500 and point.x>-500:
				draw_line(prev,point,Color("173538"),4,true)
				draw_dashed_line(prev,point,color,2.7,7)
			prev=point
	elif probe:caption="陆路受阻，请检查沿途敌军或港口航线"
	if s.points(a)==0:caption="移动力 0  ·  下回合自动续行" if a.path or a.voyage else "移动力 0  ·  回车结束回合"
	elif s.moving(a):caption="行军中    ·    剩余移动力 %d    ·    S 停止"%s.points(a)
	if a.get("landed",-1)==s.state.day:caption="已登陆 · 行动点归零 · 下回合可行动"
	elif a.port>=0 and not a.voyage and not route:caption="水上耗点减半 · 右键河道行船，右键渡口上岸"
	elif a.port>=0 and a.voyage:caption="航行中 · 水上耗点减半 · 上岸后行动点归零"
	elif not route and a.p in s.river.docks and not s.moving(a):caption="已抵达渡口 · 右键河道下水，或右键对岸渡口"
	var y=751 if full else 72
	skin("tip",265 if full else 447,y,351 if full else 546,40)
	center(441 if full else 720,y+9,caption,14 if full else 16,gold)

func agenda_panel():
	window("军务    ·    第 %d 回合"%(s.state.day+1))
	for i in 4:
		button(299+142*i,204,132,["待办","行军与战报","内政记录","敌军动向"][i],"分类/"+str(i),jade if g.turns.tab==i else pale)
	button(874,204,267,"自动定位  ·  "+("开启" if g.turns.auto_focus else "关闭"),"自动定位")
	var rows=g.turns.agenda
	var start=g.page*6
	for i in range(start,mini(start+6,rows.size())):
		var item=rows[i]
		var y=257+(i-start)*53
		var tint=red if item.category in ["告急","缺粮","欠饷","来袭"] else jade
		box(300,y,92,43,tint)
		center(346,y+10,item.category,17,paper)
		var date="第 %d 日   "%(item.day+1) if item.has("day") else ""
		if item.category=="欠饷":
			var parts=item.body.split(" · ")
			text(415,y+1,date+parts[0]+"  "+parts[1],15,coral,570)
			text(415,y+21,"逃兵人数    "+parts[2],14,white,570)
		else:text(415,y+10,date+item.body,17,white,570)
		if item.p>=0:button(1002,y,136,"查看战报" if item.has("report") else "处理" if item.category in ["空缺","民生"] else "定位","定位/"+str(i))
	if not rows:center(720,388,"暂无记录" if g.turns.tab else "各项军务已安排妥当",21,gold)
	button(300,591,127,"上一页","上一页",pale,g.page>0)
	button(439,591,127,"下一页","下一页",pale,start+6<rows.size())
	center(695,599,"共 %d 项    %d / %d"%[rows.size(),g.page+1,maxi(1,ceili(rows.size()/6.))],16,gold)
	button(870,591,268,"返回地图","关闭",jade)
	if g.turns.tab==3:button(900,134,133,"回合敌情 K","敌情",jade)

var news_rect=Rect2()
func news_color(r):
	if r.rank<=0:return red
	if r.rank==1:return Color("85572c")
	if r.goal>=0:return Color("70443a")
	return pale
func news_strip():
	news_rect=Rect2()
	var turn=g.turns
	if g.panel or s.event or s.state.ends or turn.active or not s.state.get("scout_days",[]):return
	var rows=turn.latest(s)
	var count=0 if turn.folded else mini(rows.size(),3)
	var h=46 if turn.folded else 48+maxi(count*58,34)
	news_rect=Rect2(16,413,355,h)
	plate(16,413,355,h)
	symbol("敌情",29,425,21,coral)
	title(59,423,"敌情快报",18,gold)
	button(181,420,120,"全部 %d  K"%rows.size(),"敌情",jade,true,31)
	button(308,420,55,"展开" if turn.folded else "收起","收报",pale,true,31)
	if turn.folded:return
	if not rows:text(29,461,"本轮未发现敌军行动",16,muted)
	for i in count:
		var r=rows[i]
		var y=457+i*58
		var rect=Rect2(23,y,341,54)
		explain(rect,"点击定位相关据点或事发位置，按 K 查看完整报告")
		buttons.append([rect,"快报/"+str(i)])
		skin("chip",23,y,341,54,Color(.56,.87,.82,.14 if rect.has_point(g.mouse) else .035))
		portrait(r.name,30,y+6,42)
		gauge(32,y+39,38,3,r.hp,100,HP)
		gauge(32,y+44,38,3,r.energy,100,STAMINA)
		text(82,y+3,"%s军  %s   %d兵"%[s.cfg.factions[r.side],r.name,r.men],16,white)
		skin("chip",292,y+4,65,22,news_color(r))
		center(324,y+5,r.category,14,white)
		text(82,y+28,r.action+"  ·  "+(r.alert if r.alert else r.desc),15,gold if r.rank<=1 else muted,277)
func news_panel():
	var turn=g.turns
	var days=s.state.get("scout_days",[])
	window("敌军行动报告",112)
	if not days:
		center(720,360,"结束回合后生成报告，按 I 可查看当前敌军动向",19,muted)
		button(623,510,194,"当前敌军动向","分类/3",jade)
		return
	var report=days[turn.scout_day]
	var rows=report.rows
	text(440,142,"第 %d 回合开始    ·    共 %d 条"%( [report.day+1,rows.size()] ),18,gold)
	button(829,133,141,"上一回合","旧报",pale,turn.scout_day+1<days.size())
	button(980,133,140,"下一回合","新报",pale,turn.scout_day>0)
	var pages=maxi(1,ceili(rows.size()/5.0))
	g.page=clampi(g.page,0,pages-1)
	for item in [[218,"军情"],[346,"敌方武将"],[499,"兵力"],[650,"行动"],[873,"目标 / 战况"],[1144,"回合开始时的位置"]]:
		center(item[0],202,item[1],16,muted)
	for i in range(g.page*5,mini(rows.size(),g.page*5+5)):
		var r=rows[i]
		var y=236+(i%5)*70
		draw_rect(Rect2(176,y,1088,66),Color("182c35") if i%2==0 else Color("14252d"))
		box(186,y+15,66,35,news_color(r))
		center(219,y+22,r.category,16,white)
		portrait(r.name,273,y+8,50)
		gauge(275,y+47,46,4,r.hp,100,HP)
		gauge(275,y+53,46,4,r.energy,100,STAMINA)
		text(336,y+8,r.name,18,gold)
		text(336,y+34,s.cfg.factions[r.side]+"军",15,muted)
		center(499,y+21,str(r.men),18)
		center(650,y+21,r.action,17)
		if r.rank==1:
			center(873,y+8,r.alert,17,gold)
			center(873,y+35,r.desc.get_slice("  ·  ",0),15,muted)
		else:center(873,y+21,r.desc,17,gold if r.rank<=0 else white)
		if r.city!=r.p:button(1040,y+14,96,"事发地" if r.category in ["战况","失守"] else "敌军","报位/"+str(i))
		if r.city>=0:button(1147,y+14,103,s.cities[r.city].title,"报城/"+str(i),jade)
	if not rows:center(720,370,"本轮未发现敌军行动",20,muted)
	text(184,592,"告急  ·  攻向我方且余程不超过 5 格       邻近  ·  5 格内发现敌军，未攻向我方       来袭  ·  远途攻向我方",15,muted)
	officer_footer(pages)
	button(179,640,200,"当前敌军动向  I","分类/3",jade)
	button(1070,640,190,"返回地图","关闭")
const Guide=preload("res://game/guide.gd")
var hint=""
var hint_box=Rect2()
var hint_target=Rect2()
func explain(r,body):
	if r.has_point(g.mouse):
		hint=body
		hint_target=r
func paint_hint():
	hint_box=Rect2()
	if not hint:return
	var w=ceilf(font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)+30
	var x=clampf(g.mouse.x+13,8,1432-w)
	var y=hint_target.end.y+7
	if y>758 or hint_target.size.y>120 or hint_target.position.y==193:y=hint_target.position.y-51
	if hint_target.size.x>=850:y=138
	if y<8:y=clampf(g.mouse.y+23,8,758)
	hint_box=Rect2(x,y,w,43)
	skin("tip",x,y+3,w,43,Color(0,0,0,.33))
	skin("tip",x,y,w,43)
	draw_rect(Rect2(x+1,y+1,3,41),gold)
	text(x+15,y+11,hint,16,white)
const ATTRS={"统军":"command","等级":"level","武力":"war","统率":"lead","智力":"wit","政治":"politics","魅力":"charm","忠诚":"loyal","健康":"hp","体力":"energy","武将":"name","状态":"status","编队":"slot","原属 / 去向":"place","阵营":"place","驻地 / 身份":"place","所在城池 / 队伍":"place"}
var sorts={}
func change_sort(mode,col):
	if not col in ATTRS:return
	var order=sorts.get(mode,[])
	if not order or order[0]!=col:sorts[mode]=[col,true]
	elif order[1]:sorts[mode]=[col,false]
	else:sorts.erase(mode)
	if mode=="battle":g.sim.event.list_page=0
	elif mode in ["city","prison"]:
		g.pool_page=0
		g.chosen=""
	else:
		g.page=0
		g.seek_hero=false
		if mode in ["book","enemy"]:g.hero=""
func sorted_names(names,mode,places={}):
	if not sorts.has(mode):return names
	var order=sorts[mode]
	var attr=ATTRS[order[0]]
	var out=names.duplicate()
	var values={}
	var original={}
	for i in names.size():
		var n=names[i]
		original[n]=i
		var u=g.sim.event.roster[n] if mode=="battle" and g.sim.event.has("roster") else g.sim.heroes[n]
		match attr:
			"name":values[n]=n
			"hp":values[n]=health(u)
			"energy":values[n]=stamina(u)
			"place":
				if mode=="city":values[n]=int(g.sim.cities[g.city_id].gov==n)
				else:values[n]=places.get(n,"")
			"slot":values[n]=3-g.draft.find(n) if n in g.draft else -1 if u.injury else 0
			_:values[n]=u[attr]
	out.sort_custom(func(a,b):
		if values[a]==values[b]:return original[a]<original[b]
		return values[a]>values[b] if order[1] else values[a]<values[b])
	return out
func sort_head(mode,col,x,w):
	var r=Rect2(x-w/2.0,193,w,34)
	var hot=r.has_point(g.mouse)
	var order=sorts.get(mode,[])
	var active=not order.is_empty() and order[0]==col
	var desc="点击按"+col+"从高到低排序" if col in ["武力","统率","智力","政治","魅力","忠诚","健康","体力","等级","统军"] else "点击按"+col+"排序"
	if active:desc="点击反向排序" if order[1] else "点击恢复原始顺序"
	if col=="体力":desc+="  ·  蓝条"
	if col=="统军":desc+="  ·  三位武将的统军能力直接相加"
	if col=="统率":desc+="  ·  影响战力，带兵人数由统军决定"
	if col=="健康":desc+="  ·  红条"
	explain(r,desc)
	buttons.append([r,"排序/"+mode+"/"+col])
	draw_rect(r,pale if hot else Color("254646") if active else Color("ffffff07"))
	center(x-5 if active else x,199,col,15,gold if active or hot else white)
	if active:
		var a=x+w/2.0-8
		var sign=1 if order[1] else -1
		draw_line(Vector2(a-4,210-sign*2),Vector2(a,210+sign*3),gold,2)
		draw_line(Vector2(a+4,210-sign*2),Vector2(a,210+sign*3),gold,2)
		draw_rect(Rect2(r.position.x,225,w,2),gold)

var talent_book=preload("res://game/shared/talents.gd").new()
func career():
	var n=g.hero
	var u=s.heroes[n]
	var sys=s.growth
	var p=sys.profile(n)
	window("武将成长    ·    "+n,112)
	button(962,133,177,"返回武将录","返回武将")
	skin("quiet",178,209,248,446)
	portrait(n,192,222,220)
	center(302,457,"%s   ·   %d 级"%[n,u.level],23,gold)
	center(302,503,"经验   %d / %d"%[u.xp,sys.need(u)] if u.level<sys.MAX_LEVEL else "已满级",16)
	gauge(201,537,202,8,u.xp if u.level<sys.MAX_LEVEL else 1,sys.need(u) if u.level<sys.MAX_LEVEL else 1,amber)
	center(302,564,"统军能力",16,muted)
	center(302,589,"%d 兵"%u.command,26,amber)
	var cols=[499,610,717,818,919]
	for j in 5:center(cols[j],212,["属性","一级","每级","加成","当前"][j],16,muted)
	for j in 7:
		var y=251+44*j
		var current=u[sys.data.fields[j]]
		var bonus=current-roundi(p.base[j]+(u.level-1)*p.growth[j])
		draw_rect(Rect2(453,y,514,42),Color("ffffff09") if j%2==0 else Color("ffffff03"))
		var row=[["武力","统率","智力","政治","魅力","体力上限","统军能力"][j],int(p.base[j]),"+%.2f"%p.growth[j] if j<5 else "+%d"%p.growth[j],"+%d"%bonus if bonus else "—",current]
		for k in 5:center(cols[k],y+8,row[k],17,amber if k==4 else mist if k==2 else white)
	text(460,553,"天赋 · %s   %s +%d    3 级激活，8 级强化"%[p.skill,sys.SKILL[p.skill],sys.passive(u)],16,amber)
	var fighter={hero=n,labels=[],effects=[],skills=[]}
	talent_book.init(s.encounter.officer(s,n),fighter)
	for i in fighter.labels.size():
		var x=456+128*i
		var rect=Rect2(x,586,123,62)
		var rank=fighter.skills[i]
		skin("select" if rank else "quiet",x,586,123,62)
		center(x+61,591,"QWER"[i]+" "+fighter.labels[i],15,gold if rank else muted)
		center(x+61,617,("被动 " if i==2 else "")+"◆".repeat(rank) if rank else "%d 级解锁"%[1,2,3,6][i],14,mist)
		explain(rect,talent_book.DESC[fighter.effects[i]]+" · 自动加点，名将大招优先")
	title(1000,208,"随身装备",22)
	var locked=u.get("kit_day",-1)==s.state.day or u.status in ["阵亡","被俘"]
	for i in 4:
		var y=253+i*73
		var available=u.level>=sys.UNLOCK[i]
		var suffix="已选 · "+sys.EFFECT[i] if i==u.kit else "%d 级开放"%sys.UNLOCK[i] if not available else sys.EFFECT[i]
		button(998,y,246,sys.KIT[i]+"     "+suffix,"佩戴/"+str(i),jade if i==u.kit else pale,not locked and available and i!=u.kit,46)
		if i==u.kit:draw_rect(Rect2(999,y+5,3,36),amber)
	text(1000,550,"本回合不可更换" if locked else "每回合可换一次，仅选一件",16,muted)
	text(1000,591,"、".join(sys.PLANS.slice(0,1+sys.rank(s,[n]))),15,amber)
	text(1000,621,"太守建设  +%d 点"%clampi(floori((u.wit-60)/10.),0,5),16,amber)

func ledger_hint(c,r):
	if not r.has_point(g.mouse):return
	var l=s.economy.ledger(s,c)
	explain(r,"产金 %d − 驻军 %d − 在外 %d − 俸禄 %d　·　收粮 %d − 百姓 %d − 预备兵 %d − 驻城队伍 %d"%[l.coin,l.pay,l.field,l.salary,l.crop,l.mouths,l.army-l.posted_food,l.posted_food])
func accounts():
	var c=s.cities[g.city_id]
	var ec=s.economy
	var site=ec.sites[c.id]
	var l=ec.ledger(s,c)
	var z=l.z
	window(c.title+"    ·    资质与收支",112)
	text(568,142,"%s    城级 %d / %d     %s"%[site.region,c.level,site.maxLevel,["未受围困","部分围城","全面围城"][l.stage]],18,coral if l.stage else amber)
	for i in 3:
		var x=180+i*365
		skin("quiet",x,210,346,398)
		var potential=[site.farm,site.trade,site.horse][i]
		symbol(["粮","金","待命队"][i],x+21,231,26)
		title(x+58,227,["农业潜力","商业潜力","骑兵换装价"][i],21)
		center(x+265,220,"%d%%"%potential,30,amber)
		gauge(x+24,275,296,5,potential,180,STAMINA if i==2 else amber)
		var labels=[["本轮产粮 / 上限","平民口粮","预备兵及驻队耗粮","粮仓 / 容量","本轮净粮"],["本轮产金 / 上限","驻军及外军军饷","武将俸禄","势力国库","本轮净金"],["人口 / 上限","驻军 / 容量","驻将 / 容量","守军士气","建筑 / 槽位"]][i]
		var values=[["%d / %d"%[l.crop,z.crop],"−%d"%l.mouths,"−%d"%l.army,"%d / %d"%[c.food,z.store],"%+d"%l.food],["%d / %d"%[l.coin,z.coin],"−%d"%[l.pay+l.field],"−%d"%l.salary,str(s.economy.funds[c.side]),"%+d"%l.gold],["%d / %d"%[c.pop,z.pop],"%d / %d"%[c.guard,z.guard],"%d / %d"%[c.pool.size(),z.staff],str(c.spirit),"%d / %d"%[c.works.size(),z.slots]]][i]
		for j in 5:
			var y=303+j*48
			text(x+22,y,labels[j],16,muted)
			center(x+242,y-1,values[j],17,coral if values[j].begins_with("-") else amber if j==4 else white)
			draw_line(Vector2(x+20,y+35),Vector2(x+324,y+35),hair)
		var tips=["农业 %d  ·  治安 %d  ·  太守政治 %d"%[c.farm,c.order,l.pol],"商业 %d  ·  税率 %d%%  ·  在外军饷 %d"%[c.trade,roundi(ec.rules.tax[c.tax]*100),l.field],"城防 %d / %d    "%[c.wall,z.wall]+("超编加耗" if l.excess else "编制正常")]
		center(x+173,557,tips[i],15,mist)
	ledger_hint(c,Rect2(180,290,712,254))
	var feature=site.trait+"   ·   "+site.effect+" %d%%"%site.bonus if site.trait else "普通据点"
	text(182,643,feature+"   ·   水军换装价 %d%%"%site.navy+"     |     净收未计建设、运输和仓满溢出",16,amber)
	button(1045,636,208,"返回城池","城池")
func training():
	var c=s.cities[g.city_id]
	var ec=s.economy
	var k=g.kinds[g.recruit_type]
	var before=ec.ledger(s,c)
	var copy=c.duplicate(true)
	copy.pop=maxi(0,c.pop-500)
	copy.guard+=500
	copy.order=maxi(0,c.order-4)
	var after=ec.ledger(s,copy)
	var problem=ec.block(c,k)
	window(c.title+"   ·   募兵与解甲",112)
	text(625,142,"%s  ·  %d 回合后入列"%[c.drill.kind,c.drill.left] if c.drill else "每批 500 人    ·    治安 −4",18,gold)
	skin("quiet",180,208,371,390)
	button(201,229,328,k+"    ›","训练兵种",jade)
	var rows=["训练费用     %d 金    300 粮"%ec.cost(c,k),"训练时间     %d 回合"%ec.duration(c,k),"本城 %d  /  本地限额 %d"%[s.corps.sync(c)[g.recruit_type],s.corps.limits(c)[g.recruit_type]],"出征千人     军饷 %d    粮耗 %d"%[ec.scale.units[k].pay,ec.scale.units[k].food]]
	for j in rows.size():text(209,295+j*45,rows[j],17,white)
	text(209,489,"铁矿 %d    战马 %d   ·   点击兵种切换"%[s.corps.db.cities[c.id].iron,s.corps.db.cities[c.id].horses],16,amber)
	text(209,526,"国库 %d 金   ·   本城 %d 粮"%[ec.funds[c.side],c.food],16,gold)
	text(209,557,"入列后归入驻军，出征优先使用库存",15,muted)
	skin("quiet",570,208,683,390)
	title(604,228,"入列前后    ·    按当前税率估算",21)
	var items=[["平民人口",c.pop,copy.pop],["驻军",c.guard,copy.guard],["治安",c.order,copy.order],["每回合净金",before.gold,after.gold],["每回合净粮",before.food,after.food]]
	for j in 5:
		var y=287+j*51
		var a=items[j]
		text(606,y,a[0],17,mist)
		center(839,y,a[1],18)
		center(941,y,"→",18,muted)
		center(1050,y,a[2],18,amber)
		center(1175,y,"%+d"%(a[2]-a[1]),16,coral if a[2]<a[1] else mist)
		draw_line(Vector2(603,y+35),Vector2(1221,y+35),hair)
	text(606,550,problem if problem else "暂不计训练期间人口增长与其他调动",16,coral if problem else muted)
	button(180,635,175,"返回城池","城池")
	button(590,635,230,"解甲  %d 人"%mini(500,c.guard),"解甲",pale,c.guard>0)
	button(984,632,270,"训练 500 人","开始训练",red,not problem,44)
func construction():
	var c=s.cities[g.city_id]
	var ec=s.economy
	window(c.title+"   ·   城建设施",112)
	text(604,142,"槽位 %d / %d     ·     单项最高 %d 级"%[c.works.size(),ec.limits(c).slots,mini(3,c.level)],17,amber)
	var i=0
	for b in ec.scale.buildings:
		var x=181+i%5*219
		var y=213+int(i/5)*198
		skin("quiet",x,y,201,180)
		center(x+100,y+15,"%s  ·  %d 级"%[b,ec.lv(c,b)],19,gold)
		center(x+100,y+59,ec.scale.buildings[b].effect,14,mist)
		var reason=ec.build_issue(c,b)
		button(x+12,y+109,177,reason if reason and reason!="国库不足" else ("升级" if ec.lv(c,b) else "建造")+"  %d 金"%ec.price(c,b),"营造/"+b,jade,not reason,43)
		i+=1
	button(182,633,188,"返回城池","城池")
	text(437,641,"国库 %d 金    ·    效果按等级累加，升级不占新槽位"%s.economy.funds[c.side],17,muted)

func prisoner_panel():
	var hosts=s.prisoners()
	window("回合末  ·  俘将处置    %d 人"%hosts.size(),150)
	var places={}
	for n in hosts:
		var former=s.heroes[n].get("captured_from","")
		places[n]=s.cfg.factions.get(former,"原属不详")+" · "+hosts[n].title
	var names=sorted_names(hosts.keys(),"captives",places)
	var pages=maxi(1,ceili(names.size()/7.0))
	g.page=clampi(g.page,0,pages-1)
	var rows=names.slice(g.page*7,g.page*7+7)
	if not rows:return
	if g.chosen not in rows:g.chosen=rows[0]
	var n=g.chosen
	var c=hosts[n]
	officer_table(rows,places,"captives")
	officer_footer(pages)
	portrait(n,192,208,146)
	center(265,365,n,24,gold)
	center(265,405,c.title+"关押",16,muted)
	var refused=s.heroes[n].get("appeal_day",-1)==s.state.day
	var funds=s.economy.funds[s.player]
	center(265,439,"国库 %d 金"%funds,16,amber)
	if g.execution==n:
		center(265,485,"确认斩首"+n+"？",19,gold)
		center(265,520,"永久失去该武将",16,white)
		button(164,563,202,"取消","取消处置",jade)
		button(164,630,202,"确认斩首","确认斩首",red)
	else:
		button(164,482,202,"本回合已拒降" if refused else "劝降 200金 · %d%%"%s.appeal_chance(c,n),"劝降",jade,not refused and funds>=200)
		explain(Rect2(164,482,202,38),"下回合可再劝" if refused else "国库不足 200 金" if funds<200 else "成功后留在本城，拒降则忠诚降低 8 点，每回合限一次")
		button(164,535,202,"释放","释放")
		explain(Rect2(164,535,202,38),"返回原势力最近据点，原势力没有据点时转为在野")
		button(164,588,202,"斩首","斩首")
		explain(Rect2(164,588,202,38),"需要再次确认，确认后该武将永久离场")
	center(824,579,s.note if s.timer>0 else "选择一名俘将进行处置。关闭后继续关押，下回合末再议。",17,gold)

const Insignia=preload("res://game/shared/insignia.gd")
func display_options():
	buttons.clear()
	hint=""
	draw_rect(Rect2(0,0,1440,810),Color("06101699"))
	plate(250,88,940,634)
	title(301,121,"势力配色",30)
	button(805,119,150,"按敌我关系","色/关系",jade if not Insignia.independent else pale)
	button(968,119,155,"按魏蜀吴","色/独立",jade if Insignia.independent else pale)
	text(302,177,"点击色块预览，完成后更新旗帜和模型。血量与体力颜色保持不变。",18,muted)
	var keys=["wei","shu","wu","aid","none"] if Insignia.independent else ["own","enemy","aid","none"]
	var names={"wei":"魏军","shu":"蜀军","wu":"吴军","own":"我方","enemy":"敌方","aid":"友援","none":"中立"}
	var used=[]
	var conflict=false
	for i in keys.size():
		var k=keys[i]
		var y=225+i*60
		var col=Insignia.tint(k)
		if col in used:conflict=true
		used.append(col)
		box(301,y,152,42,col.darkened(.44),col)
		center(377,y+8,names[k],18)
		for j in Insignia.SWATCH.size():
			var r=Rect2(490+j*64,y,46,42)
			var c=Color(Insignia.SWATCH[j])
			var hot=control(r,"色/"+k+"/"+str(j))
			draw_rect(r,c)
			if hot>0:draw_rect(r.grow(2),white,false,1.)
			if Insignia.picks[k]==j:
				draw_rect(r.grow(4),gold,false,2.)
				draw_polyline(PackedVector2Array([r.position+Vector2(12,21),r.position+Vector2(19,28),r.position+Vector2(34,12)]),ink,4.,true)
	draw_line(Vector2(301,534),Vector2(1124,534),brass)
	text(301,558,"英雄战纪画质",19,gold)
	button(490,549,150,"精细","色/精细",pale if Insignia.economy else jade)
	button(656,549,150,"流畅","色/流畅",jade if Insignia.economy else pale)
	text(830,558,"流畅模式减少植被和远处阴影",16,muted)
	text(301,626,"有重复颜色，建议分开设置" if conflict else "已应用当前配色" if g.preference_ok else "本次生效，无法写入本机",17,coral if conflict or not g.preference_ok else muted)
	button(758,619,155,"恢复默认","色/默认")
	button(932,619,190,"完成    Esc","色/完成",jade)
