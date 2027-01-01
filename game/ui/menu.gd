extends RefCounted
const Profile=preload("res://game/shared/profile.gd")
const LIST={
"军务":[["待命部队","待命队",22],["全部部队","部队列表",16],["敌军动向","分类/3",18],["军务清单","军务",9],["战斗记录","分类/1",3],["战役目标","战局",23],["告急据点","告急",29],["敌情快报","敌情",30],["回看战报","回看",31],["前线定位","前线",10],["军报","军报",30]],
"内政":[["征召武将","招募",8],["己方城池","郡府",4],["己方武将","己方武将",8],["物资运输","物资运输",6],["运输总览","运输总览",16],["全国城池","全国城池",14],["全国武将","全国武将",8],["内政收支","分类/2",24],["本营详情","本营详情",21],["人物","人物",8],["势力宝库","宝库",8]],
"外交":[["议和与结盟","外交",19],["势力地图","势力地图",20],["细作情报","全国武将",18],["势力配色","配色",5]],
"系统":[["战役档案","档案",31],["快速保存","保存",32],["快速读取","读取",9],["界面主题","菜单设置",33],["势力配色","配色",5],["操作帮助","帮助",31],["返回主菜单","重开",7]]}
var art=preload("res://game/ui/menu_skin.gd").new()
var grid=preload("res://game/ui/command_grid.gd").new()
var info=preload("res://game/ui/selection_panel.gd").new()
var opened=""
var target=""
var city=-1
var fold=false
var side_rect=Rect2()
var last_day=-1
var news_until=0.
var stamp=[]
var net=[0,0]
var fiscal=[]

func reset():
	opened=""
	target=""
	city=-1
	last_day=-1
	stamp=[]
	side_rect=Rect2()

func flow(s):
	var key=[s.revision,s.state.day,s.player,s.economy.funds[s.player],s.economy.total_food(s,s.player)]
	for c in s.cities.values():
		if c.side!=s.player:continue
		var u=s.heroes[c.gov] if s.economy.governed(s,c) else {}
		key.append([c.p,c.level,c.grain,c.get("siege_food",0),s.Works.level(c,"粮仓"),c.pool.size(),c.captives.size(),c.gov,c.guard,c.pop,s.economy.politics(s,c),
			u.get("wit",-1),u.get("loadout",{}).get(3,{}).get("id",0)])
	for a in s.armies.values():key.append([a.id,a.p,a.men,a.grain,a.camp,a.port,a.retreat,a.get("block",-1),s.stationed(a)])
	if key==stamp:return
	stamp=key
	net=[0,0]
	var receipts=[0,0]
	var losses=[0,0]
	var storage=[0,0]
	var rot=0
	var taxable=[0,0]
	var raided=0
	var books=s.economy.accounts(s,s.player)
	for p in books:
		var row=books[p]
		if s.cities[p].type=="city":
			taxable[0]+=row.coin+row.coin_loss
			taxable[1]+=row.crop+row.crop_loss
			if not row.stage:
				raided+=row.get("raided",0)
				taxable[1]+=row.get("raided",0)
		net[0]+=row.gold
		net[1]+=row.food
		receipts[0]+=row.coin
		receipts[1]+=row.crop
		losses[0]+=row.coin_loss
		losses[1]+=row.crop_loss
		storage[0]+=row.storage
		storage[1]+=row.spoilage
		rot+=row.decay
	var freight_cost=0
	for t in s.state.convoys:
		if t.side==s.player:freight_cost+=s.freight.price(t,s.economy.court.rebate(s,t.side))
	net[0]-=freight_cost
	fiscal=[]
	for j in 2:
		var raw=receipts[j]+losses[j]+(raided if j else 0)
		var rate=100.*losses[j]/maxi(1,raw)
		var bands=s.economy.FOOD_BANDS if j else s.economy.GOLD_BANDS
		var marginal=0
		for band in bands:
			if taxable[j]>=band[0]:marginal=band[1]
		fiscal.append("%s%d  贪污−%d（%.1f%%）  实收%d  · 城市合计%d，新增部分按%.1f%%起扣"%["产粮" if j else "税收",raw,losses[j],rate,receipts[j],taxable[j],marginal*.1])
		if j==0 and freight_cost:fiscal[j]+="  ·  预计运费 %d 金"%freight_cost
		if j==1:
			if raided:fiscal[j]+="  ·  劫掠 −%d"%raided
			fiscal[j]+="\n各城合计（独立储存） %d / %d"%[s.economy.total_food(s,s.player),s.Works.capacity(s,s.player)]
			if rot:fiscal[j]+="  ·  围城霉损 %d（含驻队）"%rot
			if storage[j]:fiscal[j]+="  ·  仓满未入库 %d"%storage[j]
		elif storage[j]:fiscal[j]+="\n库存较高，本轮盈余扣除保管损耗 %d"%storage[j]

func top(h):
	var s=h.s
	art.panel(h,Rect2(0,0,1440,62))
	h.Art.coin(h,34,31,24)
	art.icon(h,21,18,15,32)
	for x in [160,259,358,457,559,697,825,925,1066,1300]:
		h.draw_line(Vector2(x,13),Vector2(x,49),h.hair)
		h.Art.gem(h,x,31,2.6,h.amber)
	h.title(62,14,"三国乱世",22)
	h.control(Rect2(4,5,154,53),"全国武将")
	var i=0
	for name in LIST:
		var x=166+i*99
		h.button(x,11,93,name+"  ","栏目/"+name,h.jade if name==opened else h.pale,true,39)
		h.draw_colored_polygon(PackedVector2Array([Vector2(x+68,28),Vector2(x+78,28),Vector2(x+73,34)]),h.gold)
		h.explain(Rect2(x,11,93,39),"展开"+name+"菜单")
		i+=1
	var treasury=s.economy.treasury(s)
	flow(s)
	for j in 2:
		var x=569+j*132
		art.icon(h,24+j,x,16,29)
		h.text(x+34,7,treasury[j],17,h.white,97)
		var urgent=j==0 and net[j]<0 and treasury[j]<=-net[j]*3
		h.text(x+34,31,("%+d"%net[j])+(" 告急" if urgent else ""),14,h.coral if net[j]<0 else Color("94dba5"))
		var help=fiscal[j]
		if Rect2(x,4,131,54).has_point(h.g.mouse):
			if j:
				help+="  净粮%+d（不含野外携粮）\n每回合城市合计前2000金、4000粮免扣，超出部分各自分段计贪污。关隘无产出，港口免扣。"%net[1]
			else:
				help+="\n"+s.recruits.describe(s)
				var wages=s.economy.payroll(s,s.player)
				if wages.days:help+="\n"+s.economy.payroll_summary(wages)
		h.explain(Rect2(x,4,131,54),help)
	art.icon(h,4,831,15,31)
	h.text(866,19,"%d/%d"%[s.total(s.player),s.cities.size()],16)
	h.control(Rect2(831,5,92,50),"郡府")
	var day=s.state.day
	h.text(936,8,"第 %d 回合"%[day+1],16,h.gold)
	h.text(936,32,s.eras.date_label(s.state)+(" 雾" if s.sight.enabled else ""),14,h.white,133)
	h.explain(Rect2(930,4,138,53),s.eras.season_hint(s.state)+(" · 战争迷雾 · 据点 4 格，队伍 3 格"+("，与"+"、".join(s.sight.allies.map(func(x):return s.side_name(x)))+"共享视野" if s.sight.allies else "") if s.sight.enabled else ""))
	if h.g.turns.active:return
	h.button(1073,11,54,"连行","连行")
	h.button(1132,8,163,"结束回合","结束回合",h.red,true,46)
	h.button(1304,11,62,"存读档","档案",h.jade)
	h.button(1370,11,65,"帮助","帮助")

func drop(h):
	if not opened:return
	var g=h.g
	var s=h.s
	var x=166+LIST.keys().find(opened)*99
	var items=LIST[opened]
	if Profile.lite and opened=="系统":items=items.filter(func(item):return item[1]!="菜单设置")
	h.buttons=h.buttons.filter(func(b):return b[1].begins_with("栏目/"))
	h.hint=""
	art.panel(h,Rect2(x,56,231,items.size()*42+22))
	for i in items.size():
		var row=items[i]
		var y=67+i*42
		var r=Rect2(x+9,y,213,41)
		var text=""
		match row[1]:
			"待命队":text=str(g.turns.pending(s).size())
			"部队列表":text=str(s.my_units().size())
			"运输总览":text=str(s.state.convoys.filter(func(t):return t.side==s.player).size())
			"告急":text=str(g.turns.threats(s).size())
			"回看":text="J" if g.turns.reports else "0"
			"前线":text="X"
			"己方武将":text="Tab"
			"人物":text="O"
			"宝库":text="%d件"%s.state.vaults.get(s.player,[]).size()
			"招募":text="%d人"%s.recruits.available(s,s.player).size()
			"保存":text="F5"
			"读取":text="F9"
			"配色":text="F11"
			"帮助":text="F1"
			"外交":text="Y"
			"分类/3":text="I"
		if Profile.lite and text in ["F5","F9","F11"]:text=""
		var enable=text!="0" or row[1]=="部队列表"
		var hot=h.control(r,"执行/"+row[1],enable)
		if hot:h.skin("select",r.position.x,y,r.size.x,41)
		art.icon(h,row[2],x+17,y+4,32)
		h.text(x+59,y+9,row[0],17,h.white if enable else h.dim)
		h.text(x+178,y+10,text,15,h.gold)
		h.draw_line(Vector2(x+17,y+41),Vector2(x+215,y+41),h.hair)
		if r.has_point(g.mouse):
			h.explain(r,h.Guide.describe(g,row[1],enable))
			if row[1]=="分类/3":
				h.hint=""
				var rows=g.turns.contacts(s)
				art.panel(h,Rect2(x+230,y,324,75+mini(4,rows.size())*37))
				h.title(x+249,y+12,"敌军动向",19)
				if not rows:h.text(x+249,y+39,"暂无敌军动向",15)
				for j in mini(4,rows.size()):
					var a=rows[j]
					h.text(x+248,y+46+j*37,"%s  %d兵   %s"%[a.name,a.men,a.desc],15,h.white,281)

func sidebar(h):
	var s=h.s
	var sides=s.cfg.starts.keys().filter(func(x):return x not in s.state.defeated)
	side_rect=Rect2(1231,164,200,48+(0 if fold else sides.size()*34+8))
	art.panel(h,side_rect)
	h.control(Rect2(1231,164,200,46),"折叠势力")
	h.Art.rule(h,1250,1410,206)
	h.title(1250,174,"天下势力",18)
	h.text(1367,177,"展开" if fold else "收起",14,h.amber)
	if fold:return
	for i in sides.size():
		var x=sides[i]
		var y=207+i*34
		var r=Rect2(1240,y,181,33)
		var truce=s.peace.remaining(s,s.player,x)
		var label="未交战"
		var color=h.muted
		if x==s.player:label="我方";color=h.gold
		elif s.alliance.linked(s,s.player,x):label="同盟 %d"%s.alliance.remaining(s,s.player,x);color=Color("86e8af")
		elif truce:label="议和 %d"%truce;color=Color("91caff")
		elif s.peace.fighting(s,s.player,x):label="交战";color=h.coral
		if h.control(r,"势力定位/"+x):h.draw_rect(r,Color(h.gold,.13))
		var tint=h.Insignia.tint(x)
		if x==s.player:h.Art.facet(h,r,Color(h.gold,.16),Color(h.gold,.035))
		h.Art.facet(h,Rect2(1249,y+5,21,22),tint,tint.darkened(.22),h.amber,4)
		h.Art.gem(h,1259,y+16,4,Color.WHITE if tint.get_luminance()<.45 else h.ink)
		h.text(1278,y+5,s.side_name(x),15,h.white,70)
		h.text(1352,y+5,label,14,color)
		h.draw_line(Vector2(1250,y+33),Vector2(1411,y+33),h.hair)
		if r.has_point(h.g.mouse):
			var totals=h.ranks.totals(s)[x]
			h.explain(r,("视野内  " if s.sight.enabled else "")+"%d 据点  %d 人口  %d 武将  %d 兵  ·  左键定位  右键外交"%[totals.sites,totals.pop,totals.officers.size(),totals.troops])

func draw(h):
	var g=h.g
	var s=h.s
	side_rect=Rect2()
	if g.panel or s.event or s.state.ends or g.turns.active:
		opened=""
		target=""
	top(h)
	if g.turns.active:
		h.buttons=[]
		h.hint=""
		h.button(1090,11,165,"常速" if g.turns.fast else "快进  空格","快进",h.jade)
		h.button(1264,11,155,"本轮停  Esc","本轮停",h.red)
		art.panel(h,Rect2(462,669,516,106))
		h.center(720,681,"第 %d 回合    ·    %s"%[s.state.day+1,"我军完成行军" if g.turns.finishing else "各方行动中"],23,h.gold)
		h.gauge(490,739,460,6,s.cfg.initial.daySeconds-g.turns.remaining,s.cfg.initial.daySeconds,h.gold)
		return
	art.panel(h,Rect2(0,655,276,155))
	h.mini_map()
	for i in 3:
		var k=["全图","切图","配色"][i]
		var y=665+i*46
		h.button(231,y,37,"" if art.icons else ["全图","天下","配色"][i],k,h.pale,true,40)
		art.icon(h,[34,20,5][i],235,y+6,29)
	var cart=g.carts.active(g)
	art.panel(h,Rect2(276,730,814,80) if h.compact_footer() else Rect2(276,655,814,155))
	art.panel(h,Rect2(1090,655,350,155))
	if cart:g.carts.footer(h,cart)
	else:
		info.draw(h,city)
		grid.draw(h,city)
	if g.panel or s.event or s.state.ends:return
	sidebar(h)
	if not opened and not target:
		var wagons=s.state.convoys.filter(func(a):return a.side==s.player)
		h.button(12,74,114,"队伍  %d"%s.my_units().size(),"部队列表",h.jade)
		h.button(132,74,128,"运粮队 %d/%d"%[wagons.filter(func(t):return t.cargo[4]>0).size(),wagons.size()],"运输总览",h.jade)
		h.explain(Rect2(132,74,128,40),"载粮队数 / 全部运输队数，点击定位或改道")
		h.button(266,74,114,"中枢任免","中枢任免")
	if last_day!=s.state.day:
		last_day=s.state.day
		news_until=g.t+6
	if not opened and not target:h.arrival_strip()
	if g.t<news_until and not g.turns.folded and not opened:h.news_strip()
	if target or (s.timer>0 and not h.duplicate_news()):
		h.skin("tip",398,599,644,43)
		h.center(720,609,target+" · 左键选择目标，Esc 取消" if target else s.note,16,h.gold)
	drop(h)

func settings(h):
	h.window("界面主题")
	h.text(300,215,"地图主题    F10 循环切换",19,h.gold)
	h.style_choices(300,268)
	h.text(300,354,"菜单皮肤    可独立于地图设置",19,h.gold)
	var i=0
	var step=mini(140,int(840.0/(1+h.g.styles.themes.size())))
	for id in ["follow"]+h.g.styles.themes.keys():
		var selected=id==art.choice
		h.button(303+i*step,411,step-9,"跟随地图" if id=="follow" else h.g.styles.themes[id].title,"皮肤/"+id,h.jade if selected else h.pale)
		if selected:h.draw_rect(Rect2(303+i*step,411,step-9,38),h.gold,false,2)
		i+=1
	var themes=h.g.battles.themes
	if themes:
		h.text(300,490,"六角战场",19,h.gold)
		i=0
		for id in themes.PACKS:
			var chosen=themes.current==id
			h.button(423+153*i,484,145,("◆ " if chosen else "")+themes.PACKS[id].title,"战场主题/"+id,h.jade if chosen else h.pale)
			i+=1
		h.text(902,494,"战斗中按 F8 切换",16,h.amber)
		# The preview follows battle preferences only, never the world palette.
		var rect=Rect2(763,211,378,126)
		var preview=themes.preview()
		if preview:
			h.draw_texture_rect_region(preview[0],rect,preview[1])
			h.draw_rect(rect,h.brass,false,2.)
			h.draw_rect(rect.grow(-4.),Color("fff1c69a"),false,1.)
			h.draw_rect(Rect2(771,297,188,32),Color("112a2de6"))
			h.center(865,301,"六角战场 · "+themes.PACKS[themes.current].title,17,h.gold)
	h.center(720,552,"偏好保存在本机，地图、菜单、六角战场可独立设置" if not themes or themes.saved else "偏好写入失败，本次运行仍可使用",16,h.muted)
	h.button(622,608,196,"返回地图","关闭")

func action(g,k):
	if not k.begins_with("指令/"):target=""
	var s=g.sim
	if Profile.lite and (k=="菜单设置" or k.begins_with("皮肤/")):return true
	if k.begins_with("战场主题/"):
		if g.battles.themes and g.panel=="菜单设置":g.battles.themes.choose(k.get_slice("/",1))
		return true
	if k.begins_with("皮肤/"):
		art.select(g.hud,k.get_slice("/",1))
		return true
	if k=="菜单设置":
		g.panel=k
		return true
	if g.panel or s.event or s.state.ends or g.turns.active:return false
	if k in ["强攻","解围撤军","继续围城"]:
		var unit=s.armies.get(g.selected[0]) if g.selected else null
		if unit and unit.side==s.player and unit.has("block"):
			if k=="强攻":s.war.launch(s,unit)
			elif k=="解围撤军":s.war.cancel(s,unit)
			else:g.turns.start(g)
		return true
	if k=="出城迎敌" and city in s.cities and s.cities[city].side==s.player:
		s.war.sortie(s,s.cities[city])
		return true
	if k.begins_with("栏目/"):
		var name=k.get_slice("/",1)
		opened="" if name==opened else name
		target=""
		return true
	if k.begins_with("执行/"):
		opened=""
		g.action(k.trim_prefix("执行/"))
		return true
	if k=="折叠势力":
		fold=not fold
		return true
	if k.begins_with("交涉/"):
		var side=k.get_slice("/",1)
		if side==s.player:g.action("势力地图")
		elif side in g.diplomacy.rivals(s):
			g.diplomacy.open(g)
			g.diplomacy.select_side(side)
		return true
	if k.begins_with("势力定位/"):
		var side=k.get_slice("/",1)
		var p=s.by_id[s.cfg.starts[side].capital]
		if s.cities[p].side!=side or not s.sight.seen(p):
			for c in s.cities.values():
				if c.side==side and s.sight.seen(c.p):p=c.p;break
		if s.cities[p].side==side and s.sight.seen(p):
			g.turns.focus_at(g,p)
			city=p
		else:s.msg("视野内未发现该势力据点")
		return true
	if k=="本营详情":
		g.open_city(s.home())
		return true
	if k.begins_with("城令/"):
		if city not in s.cities:return true
		var cmd=k.get_slice("/",1)
		var c=s.cities[city]
		if c.side!=s.player and cmd not in ["详情","驻队","驻将"]:return true
		g.open_city(city)
		match cmd:
			"详情","造船":pass
			"太守":g.action("驻将")
			"调配":
				var squads=s.my_units(city)
				if squads.size()==1:g.action("调配/"+str(squads[0].id))
				else:g.action("驻队")
			_:g.action(cmd)
		return true
	if k.begins_with("指令/"):
		target=k.get_slice("/",1)
		return true
	if k=="居中":
		g.follow=false
		if city in s.cities:g.focus=s.point(city)
		elif g.selected and g.selected[0] in s.armies:g.focus=g.location(s.armies[g.selected[0]])
		return true
	if k=="取消选择":
		if city<0:g.selected=[];g.follow=false
		city=-1
		target=""
		return true
	return false

func input(g,e):
	if g.panel or g.hidden or g.before_map or g.sim.event or g.sim.state.ends or g.turns.active:return false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_SHIFT,KEY_CTRL,KEY_ALT]:return false
		var consumed=e.keycode==KEY_ESCAPE and (opened or target)
		opened=""
		target=""
		if not consumed and e.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_J]:city=-1
		return consumed
	if not e is InputEventMouseButton or not e.pressed:return false
	if opened:
		if e.button_index==MOUSE_BUTTON_LEFT:
			for b in g.hud.buttons:
				if b[0].has_point(g.mouse) and (b[1].begins_with("执行/") or b[1].begins_with("栏目/")):
					g.action(b[1])
					return true
		opened=""
		return true
	if side_rect.has_point(g.mouse):
		target=""
		if e.button_index==MOUSE_BUTTON_RIGHT:
			for b in g.hud.buttons:
				if b[0].has_point(g.mouse) and b[1].begins_with("势力定位/"):
					g.action("交涉/"+b[1].get_slice("/",1))
		return e.button_index!=MOUSE_BUTTON_LEFT
	if e.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:return false
	if g.hud.command_overlay(g.mouse):return false
	if e.button_index==MOUSE_BUTTON_RIGHT:
		target=""
		if (g.mouse.y>64 and g.mouse.y<655 and not g.hud.news_rect.has_point(g.mouse)) or g.hud.mapbox.has_point(g.mouse):city=-1
	if not target or g.mouse.y<=64 or g.mouse.y>=655 or g.hud.news_rect.has_point(g.mouse):return false
	var id=g.pick(g.mouse)
	var s=g.sim
	var p=id-30000 if id>=30000 else id-20000 if id>=20000 else id-10000 if id>=10000 else s.armies[id].p if id in s.armies else g.hit(g.mouse)
	if p<0 or (target=="攻击" and not s.known_hostile(p)) or (target=="跟随" and (id not in s.armies or s.armies[id].side!=s.player or id in g.selected)) or (target=="移动" and s.known_hostile(p)):
		s.msg("目标不符合指令，已取消")
	else:g.order(g.mouse,e.shift_pressed)
	target=""
	g.drag=null
	return true
