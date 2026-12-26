extends RefCounted
var origin=-1
var dest=-1
var current=-1
var page=0
var path=[]
var cargo=[0,0,0,0,0]
var mode=""
var message=""
var previous=""
var menu_page=0
var pending=null

func open_panel(g,key):
	var s=g.sim
	if s.event or s.state.ends or g.turns.active:return
	pending=null
	previous=g.panel
	var p=g.city_id if previous=="城池" else g.hud.menu.city
	origin=p if p in s.cities and s.cities[p].side==s.player else s.home()
	dest=-1
	current=-1
	path=[]
	cargo=s.freight.EMPTY.duplicate()
	mode="总览" if key=="运输总览" else "装运"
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
		if k not in ["物资运输","运输总览"] and not k.begins_with("运队/"):return false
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
	match k:
		"运销毁":
			if mode=="详情" and t and not f.at_origin(s,t) and not g.turns.active:
				pending=t
				mode="销毁确认"
		"关闭":close(g)
		"运前":page=maxi(0,page-1)
		"运后":page+=1
		"运览":
			page=menu_page
			mode="总览"
		"运新":
			mode="装运"
			page=0
		"运源","运终","运改":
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
				if f.find(s,current):message="已下达返程令，抵达原城后入库"
				else:
					mode="总览"
					current=-1
					message="已在原城卸货"
			else:message="原城不可达、被围或库存空间不足"
		"运发":
			var id=f.dispatch(s,s.player,origin,dest,cargo)
			if id>0:
				current=id
				mode="详情"
				cargo=f.EMPTY.duplicate()
				dest=-1
				path=[]
				if f.find(s,id).dest<0:
					g.action("运定位")
				else:message="已装货，结束回合后启程"
			else:message=s.note
		_:
			var id=int(k.get_slice("/",1))
			if k.begins_with("运看/"):
				current=id
				menu_page=page
				mode="详情"
			if k.begins_with("运选/"):
				if mode=="改道":
					if f.redirect(s,current,id):
						mode="详情" if f.find(s,current) else "总览"
						message="已调整目的地"
					else:message="请检查路线、仓位与围城状态"
					return true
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
	var f=s.freight
	var cap=f.assets(s.cities[origin])[i]
	if dest>=0:cap=mini(cap,f.room(s,s.cities[dest])[i])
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
	h.button(968,133,161,"在途  ·  %d"%s.state.convoys.size(),"运览")
	if mode=="装运":manifest(h)
	elif mode=="总览":
		var teams=s.state.convoys.filter(func(a):return a.side==s.player)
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
			h.button(1120,y+2,130,"查看","运看/"+str(t.id),h.jade)
	elif mode=="详情":
		var t=f.find(s,current)
		if not t:return
		var d=f.estimate(t.node,t.path,t.cargo,f.ap(t))
		h.title(202,214,"第 %03d 队   ·   "%t.id+route_label(s,t),24)
		h.text(1000,219,t.status,19,h.gold)
		var town=s.economy.nearest(s,t.p)
		var loc=town.title+"附近" if town else ""
		h.text(206,268,"当前位置  %s  (%d, %d)     %s     已行 %d 轮     %s"%[loc,t.p%s.w+1,int(t.p/s.w)+1,"货船" if t.node>=f.SEA else "载货马车",t.age,"预计还需 %d 轮"%d.days if d.days else "原地待命" if t.dest<0 else "等待通行或卸货"],18,h.mist)
		loadout(h,f,t,327)
		h.text(207,474,"已付 %d 金     最近扣费 %d 金     陆运 %d 金 / 轮     水运 %d 金 / 轮"%[t.paid,t.last_fee,f.fee(t.cargo,false),f.fee(t.cargo,true)],19)
		h.text(207,521,"定位后右键下令，S 键待命。待命照付运费，交战方可截获无护卫的运输队。",16,h.mist)
		var home=f.at_origin(s,t)
		h.button(205,580,186,"定位到地图","运定位",h.jade)
		h.button(412,580,186,"更改目的地","运改")
		h.button(619,580,186,"原城卸货" if home else "召回原城","运召回")
		h.button(826,580,186,"运输总览","运览")
		if not home:h.button(1033,580,186,"销毁运输队","运销毁",h.red)
	else:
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

func route_label(s,t):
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
	var d=s.cities.get(dest)
	h.button(184,200,268,"出发   "+c.title,"运源")
	h.center(481,205,"→",22,h.gold)
	h.button(511,200,268,"送往   "+(d.title if d else "选择目的地"),"运终",h.jade)
	var plan=f.estimate(origin,path,cargo)
	if path:h.text(815,209,"预计 %d 轮  ·  %s  ·  共 %d 金"%[plan.days,"水陆联运" if plan.water and plan.water<plan.days else "水运" if plan.water else "陆运",plan.cost],17,h.gold)
	for col in [[255,"物资"],[394,"现有"],[543,"可接收"],[689,"每批"],[935,"装载数量"]]:h.center(col[0],254,col[1],16,h.mist)
	var supply=f.assets(c)
	var space=f.room(s,d) if d else []
	for i in 5:
		var y=286+52*i
		h.skin("quiet",181,y,1076,46)
		h.center(255,y+10,f.NAMES[i],18,h.gold)
		h.center(394,y+10,str(supply[i]),17)
		h.center(543,y+10,str(space[i]) if d else "—",17)
		h.center(689,y+10,str(f.LOT[i]),17,h.mist)
		h.center(935,y+9,str(cargo[i]),19,h.gold)
		h.button(784,y+4,65,"−","运货/%d/-1"%i,h.pale,cargo[i]>0)
		h.button(1020,y+4,65,"+","运货/%d/1"%i,h.jade,cargo[i]<max_cargo(s,i))
		h.button(1100,y+4,138,"装满","运货/%d/2"%i,h.pale,cargo[i]!=max_cargo(s,i))
	var reason=f.issue(s,s.player,origin,dest,cargo,path)
	h.text(187,555,"每轮费用    陆运 %d 金    水运 %d 金     ·     点选城市自动运输，或不选目的地直接装车"%[f.fee(cargo,false),f.fee(cargo,true)],16,h.mist)
	h.button(184,606,160,"清空","运清")
	h.center(685,601,reason if reason else "发车后立即从本城扣除，抵达时入库" if d else "不选目的地即可装车待命，随后在地图上下令",17,h.amber if reason else h.gold)
	h.button(1046,605,208,"确认发车" if d else "装车待命","运发",h.jade,not reason,46)

