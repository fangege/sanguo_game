extends RefCounted
var mode=""
var mix=[]
var saved=[]
var stock=[]
var caps=[]
var sliding=-1
var page=0
func begin(g,key):
	var s=g.sim
	mode=key
	page=0
	sliding=-1
	if key=="集结":
		if s.event.kind=="提示":s.muster.scan(s,s.event)
		return
	if key=="将才":
		caps=s.corps.rating(s,g.hero)
		return
	var a=s.armies[g.transfer.uid] if g.panel=="驻城调配" else null
	var c=s.cities[a.p if a else g.city_id]
	stock=s.corps.stock(s,c,a)
	caps=s.corps.cap(s,g.draft)
	mix=(g.transfer.desired(s,a,c,g.draft) if a else saved if saved and s.corps.total(saved)==g.troops else s.corps.plan(s,c,null,g.draft,g.troops)).duplicate()
func slide(x):
	var n=mini(stock[sliding],caps[sliding])
	mix[sliding]=clampi(roundi((x-632)/347.*n/100.)*100,0,n) if x<978 else n
func issue(g):
	var s=g.sim
	var a=s.armies[g.transfer.uid] if g.panel=="驻城调配" else null
	var c=s.cities[a.p if a else g.city_id]
	var reason=s.corps.conflict(c,mix,a.mix if a else s.corps.ZERO)
	return reason if reason else s.corps.issue(s,g.draft,mix,stock)
func action(g,k):
	var s=g.sim
	match k:
		"关闭","返回":mode="";sliding=-1
		"推荐":
			var a=s.armies[g.transfer.uid] if g.panel=="驻城调配" else null
			var c=s.cities[a.p if a else g.city_id]
			mix=s.corps.plan(s,c,a,g.draft,s.capacity(g.draft),"",true)
		"清空":mix=s.corps.ZERO.duplicate()
		"应用":
			if issue(g):return
			if g.panel=="驻城调配":
				g.transfer.mix=mix.duplicate()
				g.transfer.soldiers=s.corps.total(mix)
			else:
				saved=mix.duplicate()
				g.troops=s.corps.total(mix)
			mode=""
		"前页":page-=1
		"后页":page+=1
		_:
			var i=int(k.get_slice("/",1))
			if k.begins_with("分/"):mix[i]=clampi(mix[i]+int(k.get_slice("/",2)),0,mini(caps[i],stock[i]))
			if k.begins_with("援/"):
				var r=s.event.aids[i]
				if r.side or r.get("allied",false) or s.event.kind!="提示":return
				var delta=int(k.get_slice("/",2))
				if delta==0:r.on=not r.on
				elif r.town:r.n=clampi(r.n+delta,100,r.max);r.on=true
func input(g,e):
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:action(g,"返回")
	if not e is InputEventMouse:return
	if sliding>=0:
		slide(g.mouse.x)
		if e is InputEventMouseButton and not e.pressed:sliding=-1
		return
	if not e is InputEventMouseButton or not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT:return
	if mode=="分兵":
		for i in 7:
			if Rect2(621,248+i*49,371,33).has_point(g.mouse):
				sliding=i
				slide(g.mouse.x)
				return
	for btn in g.hud.buttons:
		if btn[0].has_point(g.mouse):action(g,btn[1]);return
func draw(h):
	var g=h.g
	var s=g.sim
	var lib=s.corps
	if mode=="集结":aids(h);return
	if mode=="将才":
		h.window(g.hero+" · 兵种统军",112)
		h.portrait(g.hero,216,254,230)
		h.center(331,507,"总统军  %d"%s.heroes[g.hero].command,23)
		var types=lib.command_types(s,g.hero)
		var strength=lib.mastery(s,g.hero)
		h.center(331,552,"六角同格领兵  攻击 +%d%%"%clampi(s.heroes[g.hero].war,0,100),17,h.gold)
		for j in 7:
			if j in types:h.text(1150,225+j*53,"加攻",16,h.gold)
			if j>0 and caps[j]:h.text(858,225+j*53,["D","C","B","A","S"][int(strength[j]/5)]+"  攻防+%d%%"%strength[j],16,h.gold)
			h.text(535,225+j*53,lib.K[j],19,h.gold)
			h.gauge(660,235+j*53,176,12,caps[j],s.heroes[g.hero].command,h.jade)
			h.text(1060,225+j*53,str(caps[j]) if caps[j] else "不可带",17)
		h.center(720,635,"可带兵种共用统军人数。适性提高六角同格攻防，投石兵另受专长和配装比例限制。",16,h.mist)
		return
	var c=s.cities[g.transfer.city if g.panel=="驻城调配" else g.city_id]
	var d=c.material
	h.window(c.title+"  ·  "+mode,112)
	h.text(558,140,"铁 %d   战马 %d   木材 %d     预备兵 %d / %d"%[d[1],d[0],d[2],c.guard,s.economy.limits(c).guard],17,h.gold)
	var edit=mode=="分兵"
	var recipes=["仅预备兵","铁 100","铁 30  木 70","木 100","马 100","马 100  铁 120","木 300"]
	for col in [[242,"兵种"],[378,"物资可配"],[520,"可统领" if edit else "共用兵源"],[800,"点按或拖动调配" if edit else "每百人消耗"],[1090,"队内" if edit else "移动速度"]]:h.center(col[0],203,col[1],16,h.mist)
	for i in 7:
		var y=244+i*49
		h.skin("quiet",186,y,1066,41)
		h.center(242,y+8,lib.K[i],17,h.gold)
		h.center(378,y+8,str(stock[i]),17)
		h.center(520,y+8,str(caps[i] if edit else c.guard),17)
		if edit:
			var n=mini(caps[i],stock[i])
			h.troop_bar(632,y+20,347,mix[i],n,0,n)
			h.center(1090,y+8,str(mix[i]),17,h.gold)
			for j in [-1,1]:h.button(1062+j*86,y+2,56,"−" if j<0 else "+","分/%d/%d"%[i,j*100],h.jade,mix[i]>0 if j<0 else mix[i]<n,36)
		else:
			h.center(800,y+8,recipes[i],16,h.white)
			h.center(1090,y+8,str(int(s.Terrain.PACE[i])),16)
	if edit:
		var reason=issue(g)
		var old=s.armies[g.transfer.uid].mix if g.panel=="驻城调配" else lib.ZERO
		var m=lib.balance(c,mix,old)
		var tip="配装后余  马 %d   铁 %d   木 %d"%m+"   ·   装备 %d 金"%s.war.equipment(mix,old)
		if g.panel=="驻城调配":
			var plan=g.transfer.returns(s,lib.total(mix))
			if plan.retired:tip=g.transfer.summary(plan)+" · 确认调配后生效"
		h.text(186,596,"已配 %d / %d   "%[lib.total(mix),s.capacity(g.draft)]+(reason if reason else tip),16,h.coral if reason else h.gold)
		if lib.total(mix):h.center(778,646,"行军速度 %d  ·  取队中最慢兵种"%lib.pace(mix),17,h.gold)
		else:h.center(778,646,"仅武将  ·  基础速度 %d"%s.Terrain.OFFICER_PACE,17,h.gold)
		h.button(189,638,135,"清空")
		h.button(349,638,178,"一键推荐","推荐",h.jade)
		h.button(1027,638,205,"应用","应用",h.jade,not reason)
	elif c.type=="gate":h.text(191,604,"关隘不征兵。由运输队或军队补充预备兵，各兵种共享同一批兵员。",17,h.mist)
	else:h.text(191,604,"各兵种共享同一批预备兵，单项上限不可相加。每征 1 兵消耗 1 人口，配装不重复扣人口。",17,h.mist)
func aids(h):
	var s=h.s
	var e=s.event
	var report=e.kind=="战报"
	h.window("援军战报" if report else "相邻支援  ·  战前集结",112)
	var rows=e.get("aids",[]).filter(func(r):return not report or r.on)
	var pages=maxi(1,ceili(rows.size()/7.))
	var count=[0,0]
	for r in rows:
		if r.on:count[r.side]+=r.n
	h.text(620,141,"我方援军 %d    敌方援军 %d"%count,17,h.gold)
	h.text(197,198,"蓝色友军自主作战，战后返回原位。主战兵损与援军分开统计。",16,h.mist)
	if not rows:h.center(720,384,"没有符合条件的援军",23,h.muted)
	for i in range(page*7,mini(page*7+7,rows.size())):
		var r=rows[i]
		var y=239+(i%7)*54
		h.skin("quiet",186,y,1066,48)
		h.text(200,y+12,"友援" if not r.side else "敌援",16,h.coral if r.side else Color("86c8ff"))
		h.text(276,y+10,r.title,18,h.gold)
		h.text(425,y+12,"、".join(r.names) if r.names else "当地驻军",15,h.white,255)
		h.center(756,y+10,"%d / %d"%[r.n,r.max],17)
		if report:
			h.text(929,y+11,"兵损 %d   生还 %d"%[r.loss,r.n-r.loss],16,h.gold)
			var detail=[]
			for n in r.get("fates",{}):detail.append(n+" · "+r.fates[n].status)
			if detail:h.explain(Rect2(186,y,1066,48),"   ".join(detail))
		elif r.get("allied",false):h.center(1110,y+11,"敌盟参战" if r.side else "盟军自动参战",16,h.coral if r.side else h.gold)
		elif r.side:h.center(1110,y+11,"敌军自动参战",16,h.coral)
		else:
			if r.town:
				for j in [-1,1]:h.button(923+j*43,y+5,79,"−500" if j<0 else "+500","援/%d/%d"%[i,500*j])
			h.button(1060,y+5,166,"已参战" if r.on else "加入战斗","援/%d/0"%i,h.jade if r.on else h.pale)
	h.button(193,636,142,"返回")
	h.button(459,636,150,"上一页","前页",h.pale,page>0)
	h.center(715,642,"%d / %d"%[page+1,pages],17)
	h.button(820,636,150,"下一页","后页",h.pale,page+1<pages)
