extends RefCounted
var branch=-1
var origin=-1
var dest=-1
var uid=-1
var armies=false
var current=-1
var page=0
var path=[]
var cargo=[0,0,0,0,0]
var mode=""
var message=""
var previous=""
var menu_page=0
var pending=null
var auto_store=true
var amounts=[0,0,0,0,0]
var step=0

func open_panel(g,key):
	var s=g.sim
	if s.event or s.state.ends or g.turns.active:return
	pending=null
	branch=-1
	previous=g.panel
	var p=g.city_id if previous=="城池" else g.hud.menu.city
	origin=p if p in s.cities and s.cities[p].side==s.player else s.home()
	dest=-1
	uid=-1
	armies=false
	current=-1
	path=[]
	cargo=s.freight.EMPTY.duplicate()
	auto_store=true
	mode="本城" if key=="本城运输" else "总览" if key=="运输总览" else "装运"
	if key.begins_with("运队/"):
		current=int(key.get_slice("/",1))
		mode="详情"
	message=""
	page=0
	menu_page=0
	g.panel="物资运输"

func close(g):
	g.panel=previous
	message=""
	current=-1

func action(g,k):
	var s=g.sim
	var f=s.freight
	if g.panel!="物资运输":
		if k not in ["物资运输","运输总览","本城运输"] and not k.begins_with("运队/"):return false
		open_panel(g,k)
		return true
	message=""
	var t=f.find(s,current)
	if mode=="销毁确认":
		if k not in ["关闭","运保留","运确认销毁"]:return true
		if k=="运确认销毁":
			if not g.turns.active and is_same(t,pending) and f.destroy(s,current):
				message="运输队 %03d 已销毁，物资未返还"%current
				t=null
				current=-1
				page=menu_page
			else:message="运输队状态已变化，未销毁"
		pending=null
		mode="详情" if t else "总览"
		return true
	if k.begins_with("运步/"):
		step=int(k.get_slice("/",1))
		return true
	if k.begins_with("运量/") and t and f.parked(s,t):
		var i=int(k.get_slice("/",1))
		var dir=int(k.get_slice("/",2))
		var cap=f.handling_limit(s,t,mode=="追加")[i]
		var unit=f.LOT[i] if mode=="追加" or not step else step
		amounts[i]=cap if dir==2 else 0 if dir==0 else clampi(amounts[i]+dir*unit,0,cap)
		return true
	match k:
		"运兵种":
			branch=(branch+2)%8-1
			cargo[3]=0
		"运自动":
			if mode=="装运":auto_store=not auto_store
			elif t and not g.turns.active:
				t.auto_store=not t.get("auto_store",true)
				if f.parked(s,t):
					t.retry=t.auto_store
					t.status="待腾仓" if t.retry else "驻城"
					message="下轮按空位自动入库" if t.retry else "其他货物暂停入库，粮食仍按轮补给"
				elif not t.auto_store:t.retry=false
				s.revision+=1
		"运部分","运追加":
			if t and f.parked(s,t):
				mode="入库" if k=="运部分" else "追加"
				amounts=f.EMPTY.duplicate()
				step=0
		"运返回详情":mode="详情"
		"运全卸","运执行":
			if not t or not f.parked(s,t) or g.turns.active:return true
			var loading=k=="运执行" and mode=="追加"
			var v=f.handling_limit(s,t,false) if k=="运全卸" else amounts
			if f.transfer(s,current,v,loading):
				message=("追加装载 " if loading else "已入库 ")+f.label(v)
				if not f.find(s,current):
					mode="总览"
					message+=" · 已卸空撤队"
					current=-1
				else:
					mode="详情"
					message+=" · 余货留车，驻城计费"
			else:message="请检查仓位、货量及围城状态"
		"运销毁":
			if mode=="详情" and t and (t.get("captured",false) or (not f.at_origin(s,t) and not f.parked(s,t))) and not g.turns.active:
				pending=t
				mode="销毁确认"
		"关闭":close(g)
		"运前":page=maxi(0,page-1)
		"运后":page+=1
		"运览":
			page=menu_page
			mode="总览"
		"运新":
			if mode!="装运":
				uid=-1
				dest=-1
				path=[]
				cargo=f.EMPTY.duplicate()
			current=-1
			mode="装运"
			page=0
		"运军","运城":
			armies=k=="运军"
			page=0
		"运源","运终","运改":
			armies=k!="运源" and (uid>=0 if k=="运终" else t!=null and t.has("recipient"))
			mode={"运源":"出发地","运终":"目的地","运改":"改道"}[k]
			page=0
		"运返":mode="详情" if mode=="改道" else "装运"
		"运定位":
			if t:
				g.leave_map()
				g.panel=""
				g.hud.menu.city=-1
				g.selected=[]
				g.follow=false
				g.focus=s.point(t.p)
				g.smooth=g.focus
				g.zoom=36.
				g.distance=36.
				g.carts.choose(g,t.id)
				s.msg("运输队 %03d · "%t.id+f.label(t.cargo))
		"运召回":
			if t and f.redirect(s,current,t.origin):
				if f.find(s,current):message="已下达返程令，按抵达设置处理"
				else:
					mode="总览"
					current=-1
					message="已在原城卸货"
			else:message="原城不可达或被围"
		"运发":
			var id=f.dispatch(s,s.player,origin,dest,cargo,auto_store,uid,branch)
			if id>0:
				current=id
				uid=-1
				mode="详情"
				cargo=f.EMPTY.duplicate()
				dest=-1
				path=[]
				if not f.find(s,id):
					mode="总览"
					current=-1
					message=s.note
				elif f.find(s,id).dest<0:
					g.action("运定位")
				else:message="已装货，结束回合后启程"
			else:message=s.note
		_:
			var id=int(k.get_slice("/",1))
			if k.begins_with("直达运队/"):
				current=id
				if f.find(s,id):action(g,"运定位")
				return true
			if k.begins_with("运看/"):
				current=id
				menu_page=page
				mode="详情"
			if k.begins_with("运给/"):
				if mode=="改道":
					if not t or t.cargo[4]<=0:message="车上没有粮食"
					elif f.food_order(s,current,id):
						mode="详情" if f.find(s,current) else "总览"
						message="已改为随队送粮" if t.has("recipient") else s.note
					else:message="无法会合，请检查通路"
					return true
				if mode!="目的地":return true
				var node=f.supply_node(s,f.recipient(s,s.player,id))
				if node<0:
					message="该队暂时无法接粮"
					return true
				var route=f.route(s,s.player,origin,node,false,true)
				if node!=origin and not route:
					message="没有可用通路"
					return true
				uid=id
				dest=node
				path=route
				if cargo.slice(0,4).max():message="只运粮食，其他物资未装车"
				for i in 4:cargo[i]=0
				mode="装运"
				return true
			if k.begins_with("运选/"):
				if mode=="改道":
					if f.redirect(s,current,id):
						mode="详情" if f.find(s,current) else "总览"
						message="已调整目的地"
					else:message="请检查路线与围城状态"
					return true
				uid=-1
				if mode=="出发地":
					origin=id
					dest=-1
					cargo=f.EMPTY.duplicate()
				else:dest=id
				path=f.route(s,s.player,origin,dest) if dest>=0 else []
				mode="装运"
			if k.begins_with("运货/"):
				var qty=int(k.get_slice("/",2))
				var cap=max_cargo(s,id)
				cargo[id]=cap if qty>1 else clampi(cargo[id]+qty*f.LOT[id],0,cap)
			if k=="运清":cargo=f.EMPTY.duplicate()
	return true

func max_cargo(s,i):
	if uid>=0 and i!=4:return 0
	var f=s.freight
	var cap=f.assets(s.cities[origin])[i]
	if i==3 and branch>=0:cap=s.corps.sync(s.cities[origin])[branch]
	return floori(float(cap)/f.LOT[i])*f.LOT[i]

func pager(h,n):
	var count=maxi(1,ceili(n/8.))
	page=clampi(page,0,count-1)
	h.button(872,631,96,"上一页","运前",h.pale,page>0)
	h.center(1025,639,"%d / %d"%[page+1,count],16,h.gold)
	h.button(1084,631,96,"下一页","运后",h.pale,page+1<count)

func draw(h):
	var s=h.s
	var f=s.freight
	h.window("军需转运  ·  "+mode,112)
	h.text(565,143,"国库  %d 金"%s.economy.funds[s.player],18,h.gold)
	if mode=="销毁确认":
		var t=f.find(s,current)
		if not t or not is_same(t,pending):
			h.center(720,350,"运输队状态已变化，请关闭后重试",22,h.gold)
			return
		h.center(720,214,"销毁第 %03d 运输队？"%t.id,28,h.coral)
		h.center(720,262,"%s    ·    已付运费 %d 金"%[route_label(s,t),t.paid],19,h.mist)
		loadout(h,f,t,318)
		h.center(720,465,"销毁后物资全部损失，敌我均无法获得。已付运费不退。",20,h.white)
		h.center(720,506,"随队预备兵就地遣散，不计入任何城池的兵员或人口。" if t.cargo[3] else "若要保留物资，请召回原城或改道。",17,h.gold)
		h.button(436,562,244,"保留运输队","运保留",h.jade,true,46)
		h.button(760,562,244,"确认销毁","运确认销毁",h.red,true,46)
		return
	h.button(798,133,156,"新建运输队","运新",h.jade)
	h.button(968,133,161,"全部运输 %d"%s.state.convoys.filter(func(a):return a.side==s.player).size(),"运览")
	if mode=="装运":manifest(h)
	elif mode in ["入库","追加"]:handling(h,f.find(s,current))
	elif mode in ["总览","本城"]:
		var teams=f.stationed(s,origin) if mode=="本城" else s.state.convoys.filter(func(a):return a.side==s.player)
		if mode=="总览":
			var loaded=teams.filter(func(t):return t.cargo[4]>0)
			teams=loaded+teams.filter(func(t):return t.cargo[4]<=0)
			h.text(402,143,"运粮 %d 队"%loaded.size(),17,h.gold)
		pager(h,teams.size())
		h.text(191,203,"编号             起点  →  目的地                       装载物资                                                        状态               已付运费",16,h.gold)
		if not teams:h.center(720,366,"暂无运输队，点击上方「新建运输队」选择起点和目的地",20,h.mist)
		for j in mini(8,teams.size()-page*8):
			var t=teams[page*8+j]
			var y=237+47*j
			h.skin("quiet",180,y,1078,43)
			h.text(191,y+10,"%03d"%t.id,16,h.gold)
			h.text(270,y+10,route_label(s,t),16,h.white,196)
			h.text(481,y+10,f.label(t.cargo),15,h.white,418)
			h.text(912,y+10,t.status,15,h.amber)
			h.text(1020,y+10,"%d 金"%t.paid,16)
			h.button(1100,y+2,71,"查看","运看/"+str(t.id),h.pale)
			h.button(1177,y+2,71,"定位","直达运队/"+str(t.id),h.jade)
	elif mode=="详情":
		var t=f.find(s,current)
		if not t:return
		var rebate=s.economy.court.rebate(s,t.side)
		var d=f.estimate(t.node,t.path,t.cargo,f.ap(t),rebate)
		h.title(202,214,"第 %03d 队   ·   "%t.id+route_label(s,t),24)
		h.text(1000,219,t.status,19,h.gold)
		var town=s.economy.nearest(s,t.p)
		var loc=town.title+"附近" if town else ""
		h.text(206,268,"当前位置  %s  (%d, %d)     %s     已行 %d 轮     %s"%[loc,t.p%s.w+1,int(t.p/s.w)+1,"货船" if t.node>=f.SEA else "载货马车",t.age,"预计还需 %d 轮"%d.days if d.days else "原地待命" if t.dest<0 else "等待通行或卸货"],18,h.mist)
		loadout(h,f,t,327)
		if t.cargo[3]:h.text(207,439,s.corps.summary({men=t.cargo[3],mix=t.troops}),16,h.gold)
		h.text(207,474,"已付 %d 金     最近扣费 %d 金     陆运 %d 金 / 轮     水运 %d 金 / 轮"%[t.paid,t.last_fee,f.fee(t.cargo,false,rebate),f.fee(t.cargo,true,rebate)],17)
		if t.cargo[4]:h.text(878,474,"本月车粮损耗 %d%% · −%d"%[f.loss_rate(),f.loss(t.cargo[4])],16,h.amber)
		var dock=f.parked(s,t)
		var ok=dock and f.open(s,s.cities[t.p],t.side)
		if t.has("recipient"):
			h.text(205,528,"随军送粮 · 一格内逐月补给，余粮继续随军。",17,h.gold)
		else:h.button(205,519,230,"其他货物入库  "+("开" if t.get("auto_store",true) else "关"),"运自动",h.jade if t.get("auto_store",true) else h.pale)
		if dock:
			h.button(451,519,172,"全部入库" if f.handling_limit(s,t,false)==t.cargo else "尽量入库","运全卸",h.jade,ok and f.handling_limit(s,t,false).max()>0)
			h.button(637,519,172,"部分入库","运部分",h.pale,ok)
			h.button(823,519,172,"追加装载","运追加",h.pale,ok)
			h.text(1010,529,("下轮自动补卸" if t.get("retry",false) else "驻城仍计费") if ok else "围城暂停装卸",16,h.gold)
		elif not t.has("recipient"):h.text(464,528,"待命仍计费并损耗车粮。一格内先救缺粮队，再补城仓与部队。",16,h.mist)
		var home=f.at_origin(s,t)
		h.button(205,580,186,"定位到地图","运定位",h.jade)
		h.button(412,580,186,"继续出发" if dock else "更改目的地","运改")
		h.button(619,580,186,"原城停靠" if home else "召回原城","运召回",h.pale,not (dock and home))
		h.button(826,580,186,"运输总览","运览")
		if t.get("captured",false) or (not home and not dock):h.button(1033,580,186,"销毁运输队","运销毁",h.red)
	elif armies and mode in ["目的地","改道"]:
		army_rows(h)
	else:
		if mode in ["目的地","改道"]:h.button(1070,190,168,"军队  ·  送粮","运军",h.jade)
		var list=s.cities.values().filter(func(c):return c.side==s.player and (mode!="目的地" or c.p!=origin))
		list.sort_custom(func(a,b):return s.point(a.p).distance_squared_to(s.point(origin))<s.point(b.p).distance_squared_to(s.point(origin)))
		pager(h,list.size())
		h.button(183,630,135,"返回","运返")
		h.text(190,201,"选择"+mode+"    ·    "+("本城库存" if mode=="出发地" else "可接收数量，已扣除在途物资"),17,h.gold)
		for j in mini(8,list.size()-page*8):
			var c=list[page*8+j]
			var v=f.assets(c) if mode=="出发地" else f.room(s,c,current if mode=="改道" else -1)
			var y=237+47*j
			h.skin("quiet",180,y,1078,43)
			h.text(200,y+9,c.title,18,h.gold)
			for i in 5:h.text(345+147*i,y+11,f.NAMES[i]+" "+str(v[i]),15)
			var ok=f.open(s,c,s.player)
			h.button(1110,y+2,130,"选择" if ok else "围城中","运选/"+str(c.p),h.jade,ok)
	if message:h.center(574 if mode not in ["装运","详情"] else 720,647 if mode not in ["装运","详情"] else 634,message,16,h.amber)

func army_rows(h):
	var s=h.s
	var f=s.freight
	var list=[]
	var booked={}
	for t in s.state.convoys:
		if t.side==s.player and t.has("recipient") and (mode!="改道" or t.id!=current):
			booked[t.recipient]=booked.get(t.recipient,0)+f.estimate(t.node,t.path,t.cargo,f.ap(t)).grain
	for a in s.armies.values():
		if not f.recipient(s,s.player,a.id):continue
		var cost=maxi(1,s.economy.ration(a,s))
		list.append({army=a,cost=cost,days=float(a.grain)/cost})
	list.sort_custom(func(a,b):return a.days<b.days)
	pager(h,list.size())
	h.button(183,630,135,"返回","运返")
	h.button(1070,190,168,"切换到据点","运城",h.jade)
	h.text(190,201,"军队送粮    ·    按携粮可用轮数排序，驻城先用城粮，携粮补缺",17,h.gold)
	if not list:h.center(720,372,"暂无带兵的己方军队",20,h.mist)
	for j in mini(8,list.size()-page*8):
		var row=list[page*8+j]
		var a=row.army
		var y=237+47*j
		h.skin("quiet",180,y,1078,43)
		h.text(196,y+10,a.names[0]+"队",17,h.gold,135)
		h.text(342,y+10,"%d 兵"%a.men,16)
		h.text(466,y+10,"携粮 %d/%d"%[a.grain,s.grain_base(a)] if s.economy.modern else "携粮 %d"%a.grain,15,h.white,162)
		h.text(634,y+10,"轮耗 %d"%row.cost,16)
		h.text(774,y+10,"%.1f 轮"%row.days,16,h.coral if row.days<2 else h.gold)
		h.text(885,y+10,"在途 %d"%booked.get(a.id,0),16,h.mist)
		var ok=f.supply_node(s,a)>=0
		h.button(1110,y+2,130,"选择" if ok else "暂不可达","运给/"+str(a.id),h.jade,ok)

func route_label(s,t):
	if t.has("escort_from"):return ("余兵归建 → " if t.get("returning_reserves",false) else "俘兵押送 → ")+(s.cities[t.dest].title if t.dest in s.cities else t.status)
	if t.has("recipient"):return s.cities[t.origin].title+" → "+s.freight.army_label(s,t.side,t.recipient)
	if s.freight.parked(s,t):return s.cities[t.p].title+" · 驻城"
	if t.dest<0:return s.cities[t.origin].title+" · 原地待命"
	if t.dest not in s.cities:
		var p=t.dest%s.freight.SEA
		return s.cities[t.origin].title+" → (%d, %d)"%[p%s.w+1,int(p/s.w)+1]
	var goal=s.cities[t.dest].title
	return "返程至 "+goal if t.dest==t.origin else s.cities[t.origin].title+" → "+goal

func loadout(h,f,t,y):
	for i in 5:
		var x=205+i*207
		h.skin("quiet",x,y,191,114)
		h.center(x+95,y+19,f.NAMES[i],18,h.gold)
		h.center(x+95,y+53,str(t.cargo[i]),26)

func manifest(h):
	var s=h.s
	var f=s.freight
	var c=s.cities[origin]
	var d=s.cities.get(dest) if uid<0 else null
	h.button(184,200,268,"出发   "+c.title,"运源")
	h.center(481,205,"→",22,h.gold)
	h.button(511,200,268,"送往   "+(f.army_label(s,s.player,uid) if uid>=0 else d.title if d else "选择目的地"),"运终",h.jade)
	var rebate=s.economy.court.rebate(s,s.player)
	var plan=f.estimate(origin,path,cargo,f.AP,rebate)
	if path:h.text(815,209,"预计 %d 轮  ·  %s  ·  共 %d 金"%[plan.days,"水陆联运" if plan.water and plan.water<plan.days else "水运" if plan.water else "陆运",plan.cost],17,h.gold)
	for col in [[255,"物资"],[394,"现有"],[543,"可接收"],[689,"每批"],[935,"装载数量"]]:h.center(col[0],254,col[1],16,h.mist)
	var supply=f.assets(c)
	var space=f.room(s,d) if d else []
	for i in 5:
		var y=286+52*i
		h.skin("quiet",181,y,1076,46)
		if i==3 and uid<0:
			h.button(190,y+4,130,("混编" if branch<0 else s.corps.K[branch])+"  ›","运兵种",h.jade)
			if branch>=0:supply[i]=s.corps.sync(c)[branch]
		else:h.center(255,y+10,f.NAMES[i],18,h.gold)
		h.center(394,y+10,str(supply[i]),17)
		h.center(543,y+10,str(space[i]) if d else "全部" if uid>=0 and i==4 else "—",17)
		h.center(689,y+10,str(f.LOT[i]),17,h.mist)
		if uid>=0 and i<4:
			h.center(935,y+10,"军队仅接收粮食",16,h.mist)
			continue
		h.center(935,y+9,str(cargo[i]),19,h.gold)
		h.button(784,y+4,65,"−","运货/%d/-1"%i,h.pale,cargo[i]>0)
		h.button(1020,y+4,65,"+","运货/%d/1"%i,h.jade,cargo[i]<max_cargo(s,i))
		h.button(1100,y+4,138,"装满","运货/%d/2"%i,h.pale,cargo[i]!=max_cargo(s,i))
	var reason=f.issue(s,s.player,origin,dest,cargo,path,uid)
	h.text(187,555,"每轮费用    陆运 %d 金    水运 %d 金"%[f.fee(cargo,false,rebate),f.fee(cargo,true,rebate)],16,h.mist)
	if uid>=0:h.text(582,555,"一格内逐月补给，余粮随军。",16,h.gold)
	else:h.button(580,547,215,"其他货物入库  "+("开" if auto_store else "关"),"运自动",h.jade if auto_store else h.pale)
	var overflow=d and range(5).any(func(i):return cargo[i]>space[i])
	if uid<0:h.text(809,555,"预计仓位不足，余货留车并按轮补卸" if auto_store and overflow else "卸空即撤队，余货驻城仍计费" if auto_store else "粮食仍按轮自动补给",16,h.amber)
	h.button(184,606,160,"清空","运清")
	var hint="发车后立即从本城扣除" if d or uid>=0 else "装车待命后可在地图上下令"
	if cargo[4]:
		hint="车粮本月损耗 %d%% · "%f.loss_rate()+("按 %d 轮预计送达 %d 粮"%[plan.days,plan.grain] if path else "停靠自动补给周围一格" if uid<0 else "同格立即补粮")
	h.center(625,601,reason if reason else hint,17,h.amber if reason else h.gold)
	h.button(1046,605,208,"确认发车" if d or uid>=0 else "装车待命","运发",h.jade,not reason,46)


func handling(h,t):
	var s=h.s
	var f=s.freight
	if not t or not f.parked(s,t):
		h.center(720,342,"运输队已离开，请重新选择",20,h.amber)
		return
	var c=s.cities[t.p]
	var loading=mode=="追加"
	var available=f.handling_limit(s,t,loading)
	h.title(188,204,"%s   ·   运输 %03d"%[c.title,t.id],21)
	if not loading:
		for i in 3:
			var n=[0,1,100][i]
			h.button(774+i*160,197,143,"每批" if not n else "每次 "+str(n),"运步/"+str(n),h.jade if step==n else h.pale)
	for col in [[243,"物资"],[401,"本城库存 / 上限"],[584,"车上"],[754,"追加" if loading else "入库"],[1152,"操作后车上"]]:
		h.center(col[0],257,col[1],16,h.mist)
	for i in 5:
		var y=292+i*53
		h.skin("quiet",181,y,1076,48)
		h.center(243,y+11,f.NAMES[i],17,h.gold)
		h.center(401,y+11,"%d / %d"%[f.assets(c)[i],f.limits(s,c)[i]],16)
		h.center(584,y+11,str(t.cargo[i]),17)
		h.center(754,y+11,str(amounts[i]),18,h.gold)
		h.button(643,y+4,64,"−","运量/%d/-1"%i,h.pale,amounts[i]>0)
		h.button(802,y+4,64,"+","运量/%d/1"%i,h.jade,amounts[i]<available[i])
		h.button(874,y+4,90,"最大","运量/%d/2"%i,h.pale,amounts[i]<available[i])
		h.button(972,y+4,92,"清零","运量/%d/0"%i,h.pale,amounts[i]>0)
		h.center(1152,y+11,str(t.cargo[i]+(amounts[i] if loading else -amounts[i])),18,h.gold)
	h.center(720,568,"按整批装载，保留当前行动力" if loading else "手动卸货后余货留车，卸空自动撤队。驻城期间继续计费。",17,h.mist)
	h.button(184,610,155,"返回","运返回详情")
	h.button(1024,610,215,"确认装载" if loading else "确认入库","运执行",h.jade,amounts.max()>0)
