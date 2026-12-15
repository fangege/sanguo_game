extends Control
var g
var buttons=[]
var mapbox=Rect2(12,663,215,139)
var font=load("res://art/text.otf")
var faces=preload("res://art/faces.png")
var maptex=preload("res://art/basin.jpg")
const ink=Color("101f26f5")
const brass=Color("9e8252")
const gold=Color("ffda8c")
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
func button(x,y,w,caption,key="",color=pale,enabled=true,h=38):
	var k=caption if key=="" else key
	var r=Rect2(x,y,w,h)
	var hot=r.has_point(g.mouse)
	if enabled:buttons.append([r,k])
	box(x,y,w,h,color.lightened(.13) if hot and enabled else color if enabled else Color("283238"),gold if hot and enabled else brass if enabled else Color("475153"))
	center(x+w/2,y+(h-21)/2,caption,17,white if enabled else Color("7f9093"))
func portrait(n,x,y,d):
	var k=["张郃","徐晃","王平","吴懿"].find(n)
	box(x-2,y-2,d+4,d+4,Color("243d46"))
	if k>=0:
		var a=faces.get_width()/2.0
		draw_texture_rect_region(faces,Rect2(x,y,d,d),Rect2(k%2*a+4,int(k/2)*a+4,a-8,a-8))
	else:
		draw_circle(Vector2(x+d*.5,y+d*.5),d*.41,brass,false,2)
		center(x+d/2,y+d*.23,n[0],int(d*.42),gold)
func mini_xy(p):return mapbox.position+(p+margin)/extent*mapbox.size
func team(side):return blue if side=="wei" else red if side=="shu" else jade
func mini_map():
	draw_texture_rect(maptex,mapbox,false,Color(.8,.84,.77))
	for c in s.cities.values():
		var p=mini_xy(s.point(c.p))
		box(p.x-4,p.y-4,8,8,team(c.side),white)
	for a in s.armies.values():draw_circle(mini_xy(g.location(a)),4,Color.CYAN if a.side=="wei" else Color.ORANGE_RED)
	var dim=mapbox.size*Vector2(g.distance*1.35,g.distance*.81)/extent
	if g.before_map:dim=mapbox.size
	var p=mapbox.get_center() if g.before_map else mini_xy(g.smooth)
	var corners=PackedVector2Array()
	for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		var q=p+(v*dim*.5).rotated(-g.yaw)
		corners.append(q.clamp(mapbox.position,mapbox.end))
	draw_polyline(corners,gold,1.8)
	draw_rect(mapbox,brass,false,2)
func tag(p,v,color,id):
	if p.y<78 or p.y>644 or p.x<0 or p.x>1440:return
	var w=font.get_string_size(v,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+26
	var r=Rect2(p.x-w/2,p.y-15,w,30)
	for j in 4:
		var overlap=false
		for b in g.labels.values():
			if b.intersects(r):overlap=true;break
		if not overlap:break
		r.position.y-=31
	if r.position.y<62:return
	g.labels[id]=r
	box(r.position.x,r.position.y,w,30,color,gold if id in g.selected or r.has_point(g.mouse) else brass)
	center(p.x,r.position.y+4,v,16)
func tags():
	g.labels={}
	for k in g.selected:
		if not k in s.armies:continue
		var a=s.armies[k]
		var pos=g.location(a)
		var prev=g.screen(g.world.at(pos)+Vector3.UP*.17)
		for n in a.path+a.voyage:
			var next=g.screen(g.world.place(n)+Vector3.UP*.15)
			if prev.x>0 and next.x>0:
				draw_dashed_line(prev,next,gold,2,8)
				draw_circle(next,4,gold)
			prev=next
		var ring=PackedVector2Array()
		for j in 37:ring.append(g.screen(g.world.at(pos+Vector2(3.65,0).rotated(j*TAU/36))+.13*Vector3.UP))
		if ring[0].x>-100:draw_polyline(ring,gold,2.2,true)
	for a in s.armies.values():
		var xy=g.unit_xy(a)
		xy.y-=clampf(3200/g.distance,23,105)
		tag(xy,a.names[0]+"  "+str(a.men),team(a.side),a.id)
	for c in s.cities.values():tag(g.city_xy(c),c.title,team(c.side),1000+c.p)
	if g.distance<95:
		for i in s.state.buildings:
			var pos=g.screen(g.world.place(i)+Vector3.UP*2)
			if pos.distance_to(g.mouse)<110:tag(pos,s.state.buildings[i],Color("384432"),2000+i)
	if g.hover>=0 and g.hover in s.armies:
		var info=s.armies[g.hover]
		box(533,73,374,57)
		center(720,78,"   ".join(info.names),17,gold)
		center(720,102,"%s    士气 %d    %s"%[info.kind,info.morale,info.mode],15)
	if g.drag!=null:
		var rect=Rect2(g.drag,g.mouse-g.drag).abs()
		draw_rect(rect,Color(.3,.76,.85,.14))
		draw_rect(rect,gold,false,1.5)
func bars():
	box(-2,-1,1444,63)
	box(20,10,40,40,red)
	center(40,13,"魏",24,gold)
	text(75,11,"三国乱世",25,gold)
	text(208,18,"长江东行",16,muted)
	var day=s.state.day
	text(340,17,"%d 年  %d 月  %d 日    %s"%[228+int(day/360),int(day/30)%12+1,day%30+1,(["春","夏","秋","冬"][int(day/90)%4]+s.state.weather)],18)
	text(600,17,"金  %d      粮  %d"%( [s.state.gold,s.state.food] ),18,gold)
	var goal=s.cities.values().filter(func(c):return c.id in s.cfg.goals and c.side=="wei").size()
	text(862,18,"城关  %d / 3"%goal,17,muted)
	button(1010,11,85,"继续" if g.pause else "暂停","暂停",red if g.pause else pale)
	for j in 3:
		var v=[1,2,4][j]
		button(1106+62*j,11,55,str(v)+"×","",jade if v==g.speed else ink)
	button(1307,11,110,"帮助  F1","帮助")
	box(-1,655,1442,158)
	mini_map()
	if g.selected and g.selected[0] in s.armies:
		var a=s.armies[g.selected[0]]
		portrait(a.names[0],249,680,107)
		text(380,673,"   ".join(a.names),23,gold)
		text(380,714,"%s    %d 兵    %s"%[a.kind,a.men,a.mode],18)
		text(380,752,"士气 %d    粮草 %d    体力 %d"%[a.morale,a.grain,s.heroes[a.names[0]].energy],16,muted)
		if g.selected.size()>1:text(694,676,"已选 %d 队"%g.selected.size(),18,gold)
	else:
		text(255,683,"长江东行",25,gold)
		text(255,727,"占领剑门关、梓潼、成都。点击汉中可征兵与出征。",17)
	text(817,675,"我军",17,muted)
	var ix=0
	for a in s.armies.values():
		if a.side=="wei":
			if ix<6:button(817+ix%3*92,706+int(ix/3)*43,86,a.names[0],"队/"+str(a.id),blue if a.id in g.selected else pale)
			ix+=1
	for i in 6:
		var name=["停止","驻扎","入城","武将","军报","全图"][i]
		button(1111+105*(i%3),684+int(i/3)*55,97,"返回" if i==5 and g.before_map else name,name,jade if i<3 or (i==5 and g.before_map) else pale,i>=3 or not g.selected.is_empty(),45)
	if s.timer>0 and not g.panel and not s.event:
		box(430,598,580,42)
		center(720,607,s.note,17,gold)
func window(title):
	draw_rect(Rect2(0,0,1440,810),Color(0.02,.06,.08,.46))
	box(254,108,932,590,Color("101e26"))
	draw_rect(Rect2(261,115,918,576),Color("544936"),false)
	text(296,134,title,28,gold)
	draw_line(Vector2(292,187),Vector2(1146,187),brass)
	if not s.event and not s.state.ends:button(1048,133,96,"关闭")
	if s.timer>0 and not s.event:center(720,654,s.note,16,gold)
func city():
	var c=s.cities[g.city_id]
	var own=c.side=="wei"
	window(c.title+"    ·    "+s.cfg.factions[c.side]+"军    "+["","村落","县城","郡城","大城","都城"][c.level])
	text(301,209,"太守   %s      驻军   %d      人口   %d      城防   %d"%[c.gov if c.gov else "空缺",c.guard,c.pop,c.wall],21)
	text(301,259,"商业   %d          农业   %d          治安   %d          俘虏   %d"%[c.trade,c.farm,c.order,c.captives.size()],18,muted)
	text(301,308,"驻城武将",19,gold)
	if c.type=="port" and own:
		text(412,306,"船 %d"%c.ships,18,gold)
		var target=s.cities[s.destinations(c.p)[g.berth]]
		button(480,299,216,"换港 · "+target.title+"  >","换港",team(target.side))
		button(715,299,180,"造船 · 450金","造船")
		button(913,299,199,"选中部队启航","启航",jade)
	for i in c.pool.size():
		var n=c.pool[i]
		button(301+i%7*119,348+int(i/7)*44,111,n+(" · 伤" if s.heroes[n].injury else ""),"将/"+n,jade if g.chosen==n else pale)
	if g.chosen not in c.pool:
		var earn=s.daily_income(c)
		text(302,448,"每日收入   %d 金    %d 粮       设施    "%earn+("、".join(c.built) if c.built else "尚未建设"),17,gold)
	if g.chosen in c.pool:
		var u=s.heroes[g.chosen]
		text(302,448,"武力 %d   统率 %d   智力 %d   政治 %d   魅力 %d   忠诚 %d   体力 %d"%[u.war,u.lead,u.wit,u.politics,u.charm,u.loyal,u.energy],17,gold)
	if not own:
		center(720,550,"选择我方部队后，右键此城发起进攻。",20)
		return
	for j in 8:
		var key=["任命","招募","征兵","升级","赈济","劝降","建设","出征"][j]
		var desc=["任命太守","招募 · 600金","征兵 · 300金 300粮","升级 · %d金 500粮"%(c.level*650),"赈济 · 400粮","劝降 · 200金","建设设施","编队出征"][j]
		button(302+j%4*212,508+int(j/4)*65,198,desc,key,red if j==7 else pale,not ((j==5 and not c.captives) or (j==3 and c.level==5) or (j==1 and not s.state.ready)),48)
func dispatch():
	var c=s.cities[g.city_id]
	window(c.title+"    ·    编队出征")
	text(301,215,"点选 1 至 3 名主将，首位领军。再次点击可取消选择。",18,muted)
	for i in c.pool.size():
		var n=c.pool[i]
		button(301+i%7*119,268+int(i/7)*47,109,n,"将/"+n,jade if n in g.draft else pale,not s.heroes[n].injury)
	var cap=0
	for n in g.draft:cap+=s.heroes[n].lead*50
	text(301,379,"出战    "+"   ".join(g.draft),22,gold)
	text(301,424,"驻军 %d     统率上限 %d     携粮 %d    骑兵每百人另收 10 金"%[c.guard,cap,ceili(g.troops*.25)],17,muted)
	button(301,482,172,g.kinds[g.unit_type]+"  >","兵种")
	button(502,482,95,"− 100","减兵")
	center(685,487,str(g.troops)+" 兵",20,gold)
	button(770,482,95,"+ 100","加兵")
	button(884,482,110,"全部","全军")
	button(301,580,144,"返回城池","城池")
	button(931,580,198,"确认出征","确认出征",red,true,46)
func meet():
	var e=s.event
	var result=e.kind=="战报"
	window(("战报    ·    大捷" if e.win else "战报    ·    失利") if result else ("两军相遇" if e.f>=0 else "兵临城下"))
	for i in 2:
		var x=300+i*441
		var ns=e.left if i==0 else e.right
		var total=e.own if i==0 else e.other
		box(x,227,399,230,Color("1b3649") if i==0 else Color("492b2a"))
		portrait(ns[0] if ns else "守",x+22,250,93)
		text(x+142,251,"我军" if i==0 else e.title,23,gold)
		text(x+142,302,"  ".join(ns),18)
		if result:
			var lost=e.lost if i==0 else e.kill
			text(x+24,364,"兵力  %d → %d   损失 %d"%[total,total-lost,lost],18)
			text(x+24,410,e.ltext if i==0 else e.rtext,16,gold)
		else:text(x+24,379,"兵力   %d"%total,24)
	if result:
		center(720,503,"兵力损失包括溃散人员。负伤武将可驻扎或入城休养。",18,muted)
		button(606,573,228,"返回地图","",jade,true,51)
	else:
		center(720,496,"预计胜率  %d%%     ·     接战后主将可能受伤、被俘或阵亡"%e.chance,20,gold)
		button(318,567,243,"撤退","",pale,true,57)
		button(597,567,243,"自动战斗","",red,true,57)
		button(876,567,243,"手动战斗","",ink,false,57)
func popup():
	if s.event:meet();return
	if s.state.ends:
		window(s.state.ends)
		center(720,311,"第 %d 日    已占领 %d 处据点"%[s.state.day+1,s.cities.values().filter(func(c):return c.side=="wei").size()],23)
		button(612,537,216,"重新出征","",red)
		return
	match g.panel:
		"城池":city()
		"出征":dispatch()
		"建设":
			var c=s.cities[g.city_id]
			window(c.title+"    ·    城建设施")
			for i in 6:
				var a=["农田","市集","兵营","烽火台","矿场","营寨"][i]
				var x=305+i%3*283
				var y=239+int(i/3)*145
				button(x,y,247,a+("  已建" if a in c.built else "    500 金"),a,jade,not a in c.built,50)
				text(x+5,y+68,["农业 +35","商业 +32","驻军 +500","城防 +20","商业 +32","治安 +15"][i],18,gold)
			button(304,583,170,"返回城池","城池")
		"帮助":
			window("军令    ·    主地图操作")
			var lines=["左键选择或拖框多选。双击跟随。右键地面行军，Shift 追加路径。","右键友军跟随，Ctrl + 右键合并。右键己城入驻，右键敌人接战。","夏口港出征后，按 M 右键庐江港可直接乘船。每次消耗一艘船。","中键拖图，Shift + 中键旋转。滚轮缩放。方向键平移，Q E 旋转，W D 俯仰。","空格暂停，1 / 2 / 4 调速。S 停军，Tab 武将，H 隐藏界面，F 夏口港。","左下小地图左键定位、右键下令。Home 汉中，M 全图 / 返回，R 重开。","目标为占领剑门关、梓潼和成都。战局自动按日结算，遭遇时暂停。"]
			for i in lines.size():text(301,219+i*46,lines[i],18)
			button(301,572,174,"F5  保存","保存")
			button(494,572,174,"F9  读取","读取")
			button(690,572,174,"返回汉中","汉中")
			button(892,572,174,"重新开始","重开")
		"重开":
			window("重新开始")
			center(720,322,"未保存的进度将丢失，确定重新出征？",23)
			button(612,514,216,"重新出征","",red)
		"设施":
			var t=s.state.buildings[g.selected_build]
			window(t+"    ·    野外设施")
			center(720,293,{"市集":"交易获得 240 金","营寨":"士气恢复至 100","矿场":"采掘获得 240 金","农田":"补给 300 粮草","兵营":"花费 140 金补充 200 兵","烽火台":"查阅军报","桥梁":"允许陆军通过该水域"}[t],22,gold)
			center(720,374,"先右键前往此处，再选中部队并点击设施。每处每日可用一次。",18)
			if t!="桥梁":button(618,517,204,"利用","",jade)
		"军报":
			window("军报    ·    最近军情")
			for i in mini(9,s.state.log.size()):text(306,204+i*47,s.state.log[i],17)
		"武将","军情":
			window("武将录    ·    武力 / 统率 / 智力 / 政治 / 魅力 / 忠诚 / 体力")
			var list=[]
			if g.panel=="军情":list=s.armies[g.office].names
			else:
				for a in s.armies.values():
					if a.side=="wei":list.append_array(a.names)
				for c in s.cities.values():
					if c.side=="wei":list.append_array(c.pool+c.captives)
				list.append_array(s.state.fallen)
			if list.size()>24:
				button(754,137,110,"上一页","",pale,g.page>0)
				button(879,137,110,"下一页","",pale,(g.page+1)*24<list.size())
				list=list.slice(g.page*24,g.page*24+24)
			for i in mini(24,list.size()):
				var u=s.heroes[list[i]]
				text(291+440*int(i/12),208+i%12*36,"%s   %d  %d  %d  %d  %d  %d  %d   %s"%[list[i],u.war,u.lead,u.wit,u.politics,u.charm,u.loyal,u.energy,u.status],16,white if u.status=="在役" else gold)
func _draw():
	if g==null:return
	s=g.sim
	buttons=[]
	if s.state.weather in ["雨","雪"]:
		var snow=s.state.weather=="雪"
		for j in 340:
			var p=Vector2(fposmod(j*747.34-g.t*48,1440),fposmod(j*135.72+g.t*(61 if snow else 474),810))
			if snow:draw_circle(p,1.8,Color(1,1,1,.73))
			else:draw_line(p,p+Vector2(-1,12),Color(.75,.87,1,.41),1.2)
	if not g.hidden:
		if g.before_map:overview()
		else:tags()
		bars()
	else:g.labels={}
	if g.panel or s.event or s.state.ends:
		buttons=[]
		popup()
const atlas=Rect2(0,62,1440,593)
const margin=Vector2(67,67)*(18./82)
const extent=Vector2(3840,1792)*(18./82)
func chart(p):return atlas.position+(p+margin)/extent*atlas.size
func overview():
	g.labels={}
	draw_texture_rect(maptex,atlas,false,Color(.79,.84,.75))
	var river=PackedVector2Array()
	for x in range(14,s.w):river.append(chart(s.point(s.idx([x,8]))))
	draw_polyline(river,Color("145d70"),20,true)
	for r in s.map.regions:
		var pos=chart(s.point(s.idx([r[1],r[2]])))
		center(pos.x+2,pos.y+2,r[0],29,ink)
		center(pos.x,pos.y,r[0],29,gold)
	for road in s.map.roads:
		var points=PackedVector2Array()
		for tile in road:points.append(chart(s.point(s.idx(tile))))
		draw_polyline(points,Color("ffdb92cc"),2,true)
	for f in s.map.walk.ferries:
		var points=PackedVector2Array()
		for tile in f.via:points.append(chart(s.point(s.idx(tile))))
		draw_polyline(points,Color("76f8ff"),4,true)
	for i in s.state.buildings:
		if s.state.buildings[i]=="桥梁":
			var p=chart(s.point(i))
			box(p.x-4,p.y-14,8,28,gold,ink)
	for k in g.selected:
		if not s.armies.has(k):continue
		var a=s.armies[k]
		var p=chart(a.pos)
		for step in a.path+a.voyage:
			var q=chart(s.point(step))
			draw_line(p,q,Color.WHITE,3,true)
			p=q
	for c in s.cities.values():
		var p=chart(s.point(c.p))
		draw_circle(p,5,gold)
		var offset=Vector2(0,18 if c.p/s.w>=8 else -18)
		if c.id in ["jp","xk"]:offset=Vector2(-54,0)
		if c.id in ["ccp","jyp","wjp"]:offset=Vector2(52,4)
		if c.id=="yp":offset=Vector2(-18,21)
		tag(p+offset,c.title,team(c.side),1000+c.p)
		if 1000+c.p in g.labels:
			var rect=g.labels[1000+c.p]
			draw_line(p,p.clamp(rect.position,rect.end),gold,1.5,true)
	for a in s.armies.values():
		var p=chart(g.location(a))
		draw_circle(p,9,gold if a.id in g.selected else white)
		draw_circle(p,6,team(a.side))
	if g.selected and g.selected[0] in s.armies:
		var unit=s.armies[g.selected[0]]
		if unit.p in s.cities and not unit.voyage:
			for q in s.destinations(unit.p):
				if 1000+q in g.labels:draw_rect(g.labels[1000+q].grow(2),Color("93ffff"),false,2.)
	box(387,602,666,40)
	center(720,610,"左键定位    ·    右键行军    ·    金色驿道    ·    青色航线    ·    M 返回",17,gold)
