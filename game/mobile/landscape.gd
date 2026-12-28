extends RefCounted

var enabled=false
var drawer=""
var aiming=false
var plan={}
var expanded=false
var detail=false
var scale=1.
var offset=Vector2.ZERO
var last=[]
var page=0

func context(g):
	return [g.era_pick,drawer,expanded,aiming,plan.get("p",-1),g.archives.pending,g.selected.duplicate(),g.sim.state.day,g.sim.event.get("kind",""),g.panel,g.layout.mode,g.options,g.rts,g.turns.active,g.sim.state.ends]

func pan(delta):
	offset=(offset+delta).clamp(Vector2(1440,810)*(1.-scale),Vector2.ZERO)

func pinch(anchor,old,pos):
	if old.distance_to(anchor)<15:return
	var previous=scale
	scale=clampf(scale*pos.distance_to(anchor)/old.distance_to(anchor),1.,3.)
	pan((anchor-offset)*(1.-scale/previous))

func btn(h,x,y,w,label,key,kind="normal",height=88):
	if h.Art.active(h):
		h.Art.keycap(h,Rect2(x,y,w,height),kind=="primary",kind=="select",not key.is_empty(),0.)
	else:h.skin(kind if key else "quiet",x,y,w,height)
	h.center(x+w*.5,y+(height-38)*.5,label,mini(31,int((w-24)/maxi(1,label.length()))),h.white if key else h.mist)
	if key:h.buttons.append([Rect2(x,y,w,height),key])

func draw(h):
	var g=h.g
	var s=g.sim
	h.s=s
	h.buttons=[]
	h.news_rect=Rect2()
	h.hint=""
	if g.panel!="城池" or s.event or g.layout.mode:expanded=false
	if g.panel or s.event or g.layout.mode or g.options or g.rts or g.turns.active or s.state.ends:
		drawer=""
		aiming=false
		plan={}
	var now=context(g)
	if last!=now:
		scale=1.
		offset=Vector2.ZERO
		page=0
		if s.event.get("kind")=="宣战":
			scale=1.96
			offset=Vector2(720,405)*(1.-scale)
		elif g.panel in ["城池","战役档案","部队列表","驻城调配","外交"] or s.event:
			scale=1.19
			offset=Vector2(720,405)*(1.-scale)
		last=now
	detail=false
	if g.rts:g.rts.draw(h);return
	if not g.options and not g.layout.mode and not s.event and (not s.state.ends or g.panel in ["选国","战役档案"]):
		match g.panel:
			"选国":opening(h);return
			"战役档案":archives(h);return
			"城池":
				if not expanded:city(h);return
			"出征","征召武将":roster(h);return
			"":
				if not g.before_map:world(h);return
	detail=true
	h.draw_set_transform(offset,0,Vector2.ONE*scale)
	h.draw_game()
	if g.options:h.display_options()
	h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func opening(h):
	var g=h.g
	g.labels={}
	h.draw_texture_rect(h.realm,Rect2(0,0,1440,810),false,h.atlas_tint)
	h.draw_rect(Rect2(0,0,1440,810),Color("11202455"))
	var y=g.era_pick
	var eras=h.s.eras
	if not y:
		h.print_name(Vector2(720,95),"三 国 乱 世",72,h.charcoal,6)
		for i in 3:
			var year=eras.YEARS[i]
			var x=75+i*440
			h.plate(x,199,410,400)
			h.center(x+205,246,"公元 "+year+" 年",30,h.amber)
			h.center(x+205,313,eras.title(year),49,h.gold)
			h.center(x+205,403,eras.data.eras[year].tag,25)
			btn(h,x+46,472,318,"选择时代","起兵/"+str(i),"primary" if i==1 else "select")
			h.buttons.append([Rect2(x,199,410,400),"起兵/"+str(i)])
	else:
		btn(h,52,36,270,"重选时代","重选时代")
		btn(h,340,36,310,"难度 · "+["简单","普通","困难","极难"][g.difficulty],"难度","select")
		btn(h,670,36,340,"策略 · "+h.s.ai.MODES[g.ai_mode],"策略","select")
		btn(h,1030,36,345,"战争迷雾 · "+("开" if g.fog_choice else "关"),"战争迷雾","primary" if g.fog_choice else "normal")
		var cfg=eras.campaigns[y]
		var sides=cfg.starts.keys()
		var cols=4 if sides.size()>6 else 3
		var step=1320/cols
		for i in sides.size():
			var side=sides[i]
			var x=60+i%cols*step
			var top=166+int(i/cols)*154
			var start=cfg.starts[side]
			h.plate(x,top,step-14,142)
			h.box(x+18,top+28,70,84,g.Insignia.tint(side).darkened(.38),h.brass)
			h.center(x+53,top+46,cfg.factions[side],33)
			h.text(x+104,top+19,eras.label(y,side),32,h.gold)
			h.text(x+104,top+77,"%s · %d 据点"%[h.s.cities[h.s.by_id[start.capital]].title,eras.owners[y].values().count(side)],24)
			if g.ai_mode==3:btn(h,x+step-136,top+12,112,h.s.ai.entries[g.ai_choices.get(side,"v1")].title,"策略/"+side,"select",63)
			h.buttons.append([Rect2(x,top,step-14,142),"起兵/"+str(i)])
	for i in 3:btn(h,172+370*i,658,355,["加载档案","回合演武","势力配色"][i],["档案","回合演武","配色"][i])
	if not OS.is_userfs_persistent():h.print_name(Vector2(720,777),"浏览器可能无法保留存档",23,h.coral,2)

func archives(h):
	var a=h.g.archives
	h.plate(55,18,1330,775)
	btn(h,1140,36,206,"返回","关闭")
	h.text(105,54,"战役档案   "+a.notice,31,h.gold,1000)
	if a.pending:
		var writing=a.pending.begins_with("写档/")
		h.center(720,284,"覆盖已有存档？" if writing else "加载后将失去当前未保存的进度",35,h.gold)
		h.center(720,366,a.slots[int(a.pending.get_slice("/",1))].description,29)
		btn(h,438,492,264,"取消","取消操作")
		btn(h,737,492,264,"确认覆盖" if writing else "确认加载","档案确认","primary")
		return
	for i in a.slots.size():
		var r=a.slots[i]
		var y=148+i*102
		h.text(112,y+7,a.label(i)+"   "+r.description,26,h.white,768)
		h.text(112,y+47,r.stamp,23,h.amber)
		if a.origin!="选国":btn(h,894,y,212,"保存","写档/"+str(i))
		btn(h,1120,y,224,"加载","读档/"+str(i) if r.valid else "","select")

func city(h):
	var s=h.s
	var c=s.cities[h.g.city_id]
	var own=c.side==s.player
	var siege=s.war.current(s,c)
	h.plate(80,58,1280,694)
	h.text(139,116,c.title+"   ·   "+s.side_name(c.side)+"军",44,h.gold)
	if own and c.type=="city":btn(h,815,92,250,"城市建设","城市建设","select")
	btn(h,1090,92,217,"返回","关闭")
	h.box(136,216,1167,184,Color("0c1c2499"))
	var info=[["军粮",c.grain] if c.type=="gate" else ["人口",c.pop],["城防",c.wall],["驻军",c.guard],["武将",c.pool.size()],["太守",c.gov if c.gov else "—"]]
	for i in 5:
		h.center(256+i*231,244,info[i][0],28,h.amber)
		h.center(256+i*231,304,str(info[i][1]),36)
	h.text(143,427,"驻队  %d / %d"%[s.my_units(c.p).size(),s.economy.team_limit(c)] if own else "选中我军后，点行军并选择此地",29)
	if own:
		if c.type=="gate":
			h.text(530,427,"驻军上限 %d　·　兵粮需外运补给"%s.economy.limits(c).guard,27,h.gold)
		else:
			var forecast=s.economy.forecast(s,c)
			h.text(530,427,"下轮人口 %+d    自然 +%d    征兵 −%d"%[forecast.net,forecast.growth,forecast.men],27,h.gold)
	btn(h,136,511,370,"城池详情","@详情","select")
	btn(h,530,511,370,"定位本城","定位本城")
	if own:
		btn(h,927,511,375,"预备兵","预备兵")
		btn(h,136,620,370,"物资运输","物资运输","select")
		btn(h,530,620,370,"征召武将","招募" if not siege else "")
		btn(h,927,620,375,"出城野战" if siege else "编队出征",("守军出击" if c.get("sortie_day",-1)!=s.state.day else "") if siege else "出征","primary")

func roster(h):
	var g=h.g
	var s=h.s
	var hire=g.panel=="征召武将"
	var r=s.recruits
	var a=h.hiring
	var c=s.cities[a.city if hire else g.city_id]
	var rows=r.available(s,s.player) if hire else {}
	var names=rows.keys() if hire else c.pool
	h.plate(26,14,1388,780)
	h.text(79,56,c.title+" · "+("征召武将" if hire else "编队出征"),36,h.gold)
	h.text(540,62,"国库 %d 金    基础俸禄 %d 金"%[s.economy.funds[s.player],s.economy.scale.salary] if hire else "驻军 %d   已选 %d / 3"%[c.guard,g.draft.size()],27)
	btn(h,1142,36,217,"返回","关闭" if hire else "城池")
	for i in range(page*5,mini(names.size(),page*5+5)):
		var n=names[i]
		var u=s.heroes[n]
		var y=145+i%5*88
		var picked=n==a.selected if hire else n in g.draft
		h.box(78,y,1272,82,h.jade if picked else h.ink,h.gold if picked else h.brass)
		h.portrait(n,88,y+6,69)
		h.text(177,y+19,n,29,h.gold)
		h.text(345,y+22,"武 %d    统 %d    智 %d    政 %d    统军 %d"%[u.war,u.lead,u.wit,u.politics,u.command],26)
		h.text(1038,y+22,"%d 金 · %d 回合"%[r.price(s,n),rows[n]-s.state.day] if hire else "养伤" if u.injury else "已选" if picked else "选择",26,h.amber)
		h.buttons.append([Rect2(78,y,1272,82),("求贤/" if hire else "将/")+n])
	if not names:h.center(720,325,"暂无可选武将",35,h.gold)
	if hire:
		var reason=r.reason(s,c,a.selected) if a.selected in rows else "请选择武将"
		h.text(84,604,reason if reason else "征召后每回合净金 %+d"%(r.preview(s,c,[],[a.selected])-s.economy.scale.salary),28,h.amber)
		btn(h,78,675,223,"上城","上城")
		btn(h,316,675,223,"下城","下城")
		h.text(568,693,"驻将 %d 人"%c.pool.size(),30)
		btn(h,1020,675,330,"确认征召","确认征召" if not reason else "","primary")
	else:
		var limit=mini(c.guard,g.draft_limit())
		var mix=g.layout.saved if g.layout.saved and s.corps.total(g.layout.saved)==g.troops else s.corps.plan(s,c,null,g.draft,g.troops) if g.draft else []
		var food=s.economy.departure_food(c,g.troops,mix)
		var fee=s.war.equipment(mix) if g.draft and s.economy.modern else 0
		var ok=g.draft and g.troops>=0 and g.troops<=limit and s.economy.funds[c.side]>=fee
		var msg="请点选最多三名健康武将，第一位为主将"
		if g.draft:
			msg="兵力 %d / %d    %d 金  %d 粮   "%[g.troops,limit,fee,food]+"、".join(g.draft)
			if not g.troops:msg="仅调将 · 不可进攻    "+"、".join(g.draft)
			if not ok:msg+="    兵力或金钱不足"
		var shortage=s.economy.departure_warning(g.troops,mix,food) if ok else ""
		h.text(80,590 if shortage else 602,msg,27,h.gold,1250)
		if shortage:
			h.box(78,627,1272,42,Color("601e1b"),h.amber)
			h.center(714,633,"军粮不足  "+shortage,24,h.white)
		var keys=["@上","@下","减兵","加兵","全军","分兵","确认出征"]
		var valid=[page>0,(page+1)*5<names.size(),g.troops>0,g.troops<limit,limit>0,not g.draft.is_empty(),ok]
		for i in 7:btn(h,78+i*182,675,174,["上页","下页","减兵","加兵","全军","分兵","出征"][i],keys[i] if valid[i] else "","primary" if i==6 else "normal")

func world(h):
	var g=h.g
	var s=h.s
	h.menu.city=-1
	h.tags()
	if not drawer:g.world.freight_view.tags(h)
	var a=s.armies.get(g.selected.front()) if g.selected else null
	var money=s.economy.treasury(s)
	h.plate(0,0,1440,96)
	h.text(233,26,"第 %d 回合     金 %s    粮 %s"%[s.state.day+1,money[0],money[1]],30,h.gold,752)
	if g.turns.active:
		btn(h,15,5,190,"快进","快进","select")
		btn(h,1192,5,232,"本轮停","本轮停")
		return
	btn(h,15,5,190,"菜单","@菜单","select")
	btn(h,968,5,194,"待命队","待命队")
	if not drawer and not aiming:
		var carts=s.state.convoys.filter(func(t):return t.side==s.player)
		btn(h,12,105,181,"队伍 %d"%s.my_units().size(),"部队列表","select",62)
		btn(h,201,105,199,"运粮队 %d/%d"%[carts.filter(func(t):return t.cargo[4]>0).size(),carts.size()],"运输总览","select",62)
		btn(h,408,105,180,"中枢任免","中枢任免","normal",62)
	btn(h,1174,5,252,"结束回合","结束回合","primary")
	h.plate(0,697,1440,113)
	var cart=g.carts.active(g)
	if cart and not drawer:
		h.text(20,707,"运输队 %03d   行动 %d   "%[cart.id,s.freight.ap(cart)]+("点选目的地" if aiming else g.carts.goal(s,cart)),24,h.gold,658)
		h.text(20,758,s.freight.label(cart.cargo),19,h.white,658)
		btn(h,690,710,180,"取消" if aiming else "行军","@取消" if aiming else "@行军","select")
		btn(h,880,710,174,"待命","运输停")
		btn(h,1064,710,174,"详情","运输详情")
		btn(h,1248,710,174,"取消选中","取消选择")
		return
	if aiming:
		var label="点选目的地或目标部队"
		if plan:
			var dest=s.cities[plan.p].title if plan.p in s.cities and s.sight.seen(plan.p) else "第 %d 列  第 %d 行"%[plan.p%s.w+1,int(plan.p/s.w)+1]
			if plan.target in s.armies and s.sight.army(s,s.armies[plan.target]):dest=s.armies[plan.target].names[0]+"队"
			label=plan.mode+"    "+dest
			h.draw_arc(g.screen(g.world.place(plan.p)),38,0,TAU,48,h.gold,5,true)
		h.text(38,731,label,31,h.gold)
		btn(h,920,709,201,"取消","@取消")
		btn(h,1136,709,285,"确认下令","@确认" if plan else "","primary")
	else:
		if a:
			h.portrait(a.names[0],22,710,88)
			h.text(132,716,a.names[0]+"队    "+str(a.men)+" 兵",29,h.gold)
			h.text(132,758,"行动力 "+str(s.points(a))+"     "+a.mode,24)
			btn(h,532,709,208,"定位","居中")
			btn(h,752,709,207,"军令","@军令","select")
			btn(h,971,709,205,"停止","停止")
			btn(h,1190,709,231,"行军","@行军","primary")
		else:
			h.text(46,732,"单指拖动地图，双指缩放",29,h.amber)
			for i in 4:btn(h,534+i*225,709,213,["本营","城池","部队","外交"][i],["本营详情","郡府","部队列表","外交"][i])
	if not drawer and not aiming:
		h.arrival_strip(true)
		h.departure_strip(true)
	if s.timer>0 and s.note:
		h.box(599,106,831,63)
		var note="点部队后选行军，点目标再确认。双指可缩放。" if s.note.begins_with("空格切换") else s.note
		h.text(611,117,note,24,h.gold,799)
	if drawer:
		h.buttons=[]
		h.draw_rect(Rect2(0,0,1440,810),Color("00000077"))
		h.plate(81,47,1278,715)
		h.text(146,99,drawer,39,h.gold)
		btn(h,1080,75,222,"返回","@取消")
		if drawer=="菜单":btn(h,708,75,328,"运输总览","运输总览","select")
		var entries=h.menu.grid.commands(h,-1) if drawer=="军令" else [
			["本营","本营详情"],["城池","郡府"],["武将","全国武将"],["征召","招募"],
			["部队","部队列表"],["军务","军务"],["敌情","敌情"],["军报","军报"],
			["外交","外交"],["势力地图","势力地图"],["势力配色","配色"],["全图","全图"],
			["存读档","档案"],["前线","前线"],["连行五轮","连行"],["主菜单","重开"]]
		for i in entries.size():
			var row=entries[i]
			btn(h,137+i%4*295,202+int(i/4)*129,278,row[0],row[1] if row.size()<4 or not row[3] else "","select" if i%4==0 else "normal",111)

func battle(h,t,id):
	var m=t.model
	h.plate(0,646,1440,164)
	if m.winner>=0 and t.timer<=0:
		h.center(720,665,("胜利" if m.winner==0 else "战败")+"    "+m.reason,32,h.gold)
		btn(h,555,713,330,"退出演武" if t.trial else "查看战报","完成","primary")
		return
	if t.paused:
		h.buttons=[]
		h.center(720,656,"战斗已暂停",28,h.gold)
		btn(h,530,708,380,"继续战斗","暂停","select")
		return
	if t.confirm:
		h.center(720,657,"撤退将判负并结算战损",29,h.coral)
		btn(h,430,710,270,"确认撤退","确认撤军","primary")
		btn(h,735,710,270,"取消","取消撤军")
		return
	var valid=t.ready() and t.inspect in m.targets(id)
	var label=t.message if m.last else "等待敌军行动"
	if t.ready():
		label=m.label(id)+"    "+(m.order+"    " if id>=15 else "")+("目标  "+m.label(t.inspect) if valid else "点选金框目标，再确认攻击")
		if valid:
			label+="    "+(t.summary(m.preview(id,m.order,t.inspect)) if id>=15 else "预计伤害 %d"%m.damage(id,t.inspect))
		elif t.inspect>=0:label=t.describe(t.inspect)
		elif id>=15 and not m.order:label=m.label(id)+"    先选技能，再点金框目标"
	h.text(26,655,label,26,h.gold,1150)
	if t.trial:
		h.plate(0,0,1440,101)
		h.text(26,27,"演武 · 第 %d 回合"%m.round_no,29,h.gold)
		for i in 4:btn(h,348+i*185,6,172,t.TRIALS[i],"演/"+str(i),"normal",83)
	if id>=15 and t.ready():
		var skills=m.officers[id].skills
		var w=700/skills.size() if skills else 1
		for i in skills.size():
			var k=skills[i]
			btn(h,12+i*w,710,w-6,k,"技/"+k if m.options(id,k) else "","select" if k==m.order else "normal")
	elif t.timer:btn(h,20,710,210,"跳过","跳过")
	elif t.ready() and not t.trial and not m.attacker:btn(h,20,710,210,"撤军","撤军")
	if t.trial:btn(h,1190,4,230,"退出演武","退出")
	elif not t.ready() or m.attacker or id<15:btn(h,1225,5,190,"暂停","暂停")
	elif t.ready() and not m.attacker and id>=15:btn(h,1225,5,190,"撤军","撤军")
	btn(h,720,710,144,"防御","防御" if t.ready() else "")
	btn(h,871,710,168,"手动" if t.auto_play else "托管","托管","select")
	btn(h,1047,710,135,"×"+str(t.pace),"倍速")
	btn(h,1190,710,236,"确认攻击","@攻击" if valid else "","primary")

func tap(g,pos,held):
	if last!=context(g) or not Rect2(0,0,1440,810).has_point(pos):return
	var key=""
	if detail:
		var click=InputEventMouseButton.new()
		click.position=(pos-offset)/scale
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=true
		g.input_router._input(g,click)
		click.pressed=false
		g.input_router._input(g,click)
		g.hud.buttons=[]
		return
	for b in g.hud.buttons:
		if b[0].has_point(pos):
			key=b[1]
			break
	if g.rts:
		var t=g.rts
		if key=="@攻击":
			if t.ready() and t.inspect in t.model.targets(t.model.queue[0]):t.launch(t.inspect)
		elif key:
			if key in ["托管","防御"]:t.inspect=-1
			t.command(key)
		elif t.ready():
			t.pointer=pos
			t.inspect=t.pick()
		return
	if key:
		g.hud.buttons=[]
		drawer=""
		aiming=false
		match key:
			"@菜单","@军令":drawer=key.substr(1)
			"@行军","指令/移动","指令/攻击","指令/跟随":aiming=true
			"@确认":
				if plan:g.orders.commit(g,plan)
			"@详情":expanded=true
			"@上":page-=1
			"@下":page+=1
			"@取消":pass
			_:g.action(key)
		plan={}
		return
	if drawer or g.panel or g.turns.active or pos.y<98 or pos.y>695:return
	if (aiming or held) and g.carts.active(g):
		aiming=false
		g.carts.order(g,g.carts.target(g,pos))
		return
	if aiming or (held and g.selected):
		aiming=true
		plan=g.orders.intent(g,pos)
	else:
		g.mouse=pos
		g.choose(pos)
