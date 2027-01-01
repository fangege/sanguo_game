extends RefCounted
var mode=""
var mix=[]
var saved=[]
var stock=[]
var caps=[]
var sliding=-1
var page=0
var pending=[]
var notice=""
var returning=false
var barracks_city=-1
func begin(g,key):
	var s=g.sim
	mode=key
	page=0
	sliding=-1
	if key=="预备兵":
		barracks_city=g.city_id
		returning=false
		pending=s.corps.ZERO.duplicate()
		notice=""
		return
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
	if mode=="预备兵":
		if k in ["关闭","返回"]:
			mode=""
			pending=[]
			barracks_city=-1
		elif not g.turns.active and g.city_id==barracks_city and g.city_id in s.cities:
			barracks_action(g,s.cities[g.city_id],k)
		g.hud.buttons.clear()
		g.hud.queue_redraw()
		return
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
			if Rect2(621,248+i*49,362,33).has_point(g.mouse):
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
		h.window(g.hero+" · 兵种适性",112)
		h.portrait(g.hero,216,254,230)
		h.center(331,507,"统率 %d  ·  上限 %d 兵"%[s.heroes[g.hero].lead,s.capacity([g.hero])],23)
		var strength=lib.mastery(s,g.hero)
		h.center(331,552,"每点统率可带 50 兵",17,h.gold)
		for j in 7:
			var rank=strength[j]
			var y=225+j*53
			h.text(535,y,lib.K[j],19,h.gold)
			h.gauge(660,y+9,166,11,rank,4,h.jade)
			h.text(859,y,lib.GRADES[rank],20,h.gold)
			h.text(930,y,"攻 +%d%%     防 +%d%%"%[lib.ATTACK[rank],lib.DEFENSE[rank]] if rank else "无加成",18)
		h.center(720,635,"均可携带。六角战场上只加成武将所在的兵种，离开即失效。",17,h.mist)
		return
	var c=s.cities[g.transfer.city if g.panel=="驻城调配" else g.city_id]
	if mode=="预备兵":barracks(h,c);return
	var edit=mode=="分兵"
	h.window(c.title+"  ·  分兵",112)
	h.text(517,140,"拖动调整队内人数，向左退回城内  ·  调兵不耗金钱和物资",17,h.gold)
	for col in [[242,"兵种"],[378,"城内剩余"],[520,"合计"],[800,"调入队伍"],[1090,"队内"]]:h.center(col[0],203,col[1],16,h.mist)
	for i in 7:
		var y=244+i*49
		h.skin("quiet",186,y,1066,41)
		h.center(242,y+8,lib.K[i],17,h.gold)
		h.center(378,y+8,str(stock[i]-mix[i]),17)
		h.center(520,y+8,str(stock[i]),17)
		var n=mini(caps[i],stock[i])
		h.troop_bar(632,y+20,347,mix[i],n,0,n)
		h.center(1090,y+8,str(mix[i]),17,h.gold)
		for j in [-1,1]:h.button(986 if j<0 else 1152,y+2,70,"−100" if j<0 else "+100","分/%d/%d"%[i,j*100],h.jade,mix[i]>0 if j<0 else mix[i]<n,36)
	if edit:
		var reason=issue(g)
		var tip="各兵种共用带兵上限"
		if g.panel=="驻城调配":
			var plan=g.transfer.returns(s,lib.total(mix))
			if plan.retired:tip=g.transfer.summary(plan)+" · 确认调配后生效"
		h.text(186,596,"已配 %d / %d   "%[lib.total(mix),s.capacity(g.draft)]+(reason if reason else tip),16,h.coral if reason else h.gold)
		if lib.total(mix):h.center(778,646,"行军速度 %d  ·  取队中最慢兵种"%lib.pace(mix),17,h.gold)
		else:h.center(778,646,"仅武将  ·  基础速度 %d"%s.Terrain.OFFICER_PACE,17,h.gold)
		h.button(189,638,135,"清空")
		h.button(349,638,178,"一键推荐","推荐",h.jade)
		h.button(1027,638,205,"应用","应用",h.jade,not reason)

func bill(lib,q):
	var items=["%d 金"%q.gold] if q.gold else []
	for j in 3:
		if q.materials[j]:items.append("%s %d"%[lib.MATERIAL[j],q.materials[j]])
	return "    ".join(items) if items else "无材料"

func barracks_action(g,c,key):
	var s=g.sim
	var lib=s.corps
	var d=lib.Drill
	if not d.editable(s,c,1):return
	notice=""
	if key=="切换转兵":
		returning=not returning
		pending=lib.ZERO.duplicate()
		return
	if key=="重选":
		pending=lib.ZERO.duplicate()
		return
	if key==("确认转回" if returning else "确认转兵"):
		var q=d.convert(s,c,pending,returning)
		if q.reason:
			notice=q.reason
			return
		notice=("已转回民兵 %d 人    ·    入库 " if returning else "已转兵 %d 人    ·    支出 ")%q.count+bill(lib,q)
		pending=lib.ZERO.duplicate()
		return
	var k=int(key.get_slice("/",1))
	if k<1 or k>6:return
	if key=="训/%d/-100"%k:
		pending[k]=maxi(0,pending[k]-100)
		return
	if d.blocked(s,c,returning):return
	var limit=c.mix[k] if returning else d.maximum(s,c,pending,k)
	if key=="训/%d/100"%k:pending[k]=mini(limit,pending[k]+100)
	if key=="最多/%d"%k:pending[k]=limit

func barracks(h,c):
	var s=h.g.sim
	var lib=s.corps
	var d=lib.Drill
	var local=c.side==s.player and c.type=="city"
	var stock_now=c.mix
	var q=d.quote(s,c,pending,returning)
	var lock=d.blocked(s,c,returning)
	h.window(c.title+(" · 转回民兵" if returning else " · 兵库"),112)
	if local:
		h.text(436,140,"国库 %d 金      战马 %d      铁 %d      木材 %d"%[s.economy.funds[c.side],c.material[0],c.material[1],c.material[2]],17,h.gold)
	for col in [[230,"兵种"],[329,"在库"],[443,"所需建筑"],[565,"共用容量"],[731,"每百人返还" if returning else "每百人消耗"]]:
		h.center(col[0],196,col[1],16,h.mist)
	if local:
		h.center(998,196,"本次转回" if returning else "本次转入",16,h.mist)
		h.center(1205,196,"转后在库",16,h.mist)
	for k in 7:
		var y=229+50*k
		h.Art.row(h,Rect2(181,y,1076,46),false,false,k)
		h.center(230,y+12,lib.K[k],17,h.gold)
		h.center(329,y+12,str(stock_now[k]),17)
		if not k:
			if local:
				var after=stock_now[0]+(q.count if returning else -q.count)
				h.text(394,y+12,"转后民兵  %d  人"%maxi(0,after),17,h.gold)
				h.text(663,y+12,"金钱不退，材料返还 50%，不足一件舍去。" if returning else "确认即生效，总兵力不变。点下方「转回民兵」可回收材料。",16,h.mist)
			else:h.text(394,y+12,"本据点仅供查看，转兵须在己方城市进行。",17,h.mist)
			continue
		var i=d.GROUP[k]
		var capacity=d.scale(c,i)*d.LIMIT[i]
		var used=0
		var planned=0
		for j in d.TYPES[i]:
			used+=stock_now[j]
			planned+=pending[j]
		var school=d.SCHOOLS[i] if capacity else "缺"+d.SCHOOLS[i]
		var cut=d.discount(c,k) if not returning else 0
		if cut:school+=" -%d%%"%cut
		h.center(443,y+12,school,16,h.gold if cut else h.white if capacity else h.coral)
		h.center(565,y+12,"%d / %d"%[used+(-planned if returning else planned),capacity],16,h.gold if planned else h.mist)
		var unit=lib.ZERO.duplicate()
		unit[k]=100
		var row={gold=0,materials=lib.refund(unit)} if returning else {gold=d.per_hundred(c,k),materials=lib.cost(unit)}
		h.center(731,y+12,bill(lib,row),15,h.white)
		if not local:continue
		var n=pending[k]
		var limit=0 if lock else (stock_now[k] if returning else d.maximum(s,c,pending,k))
		if not limit and not n:
			var probe=pending.duplicate()
			probe[k]=1
			var why=d.quote(s,c,probe,returning).reason
			h.center(998,y+12,why,15,h.mist)
		else:
			var plus=clampi(limit-n,0,100)
			h.button(846,y+4,65,"−%d"%mini(100,n) if n else "−100","训/%d/-100"%k,h.pale,n>0,38)
			h.center(951,y+10,n,18,h.gold if n else h.white)
			h.button(991,y+4,65,"+%d"%plus if plus else "+100","训/%d/100"%k,h.jade,plus>0,38)
			h.button(1064,y+4,76,"最大","最多/%d"%k,h.pale,limit>n,38)
		h.center(1205,y+12,str(stock_now[k]+(-n if returning else n)),17,h.gold if n else h.white)
	if local:
		var summary=notice if notice else "可同时选择多种兵，确认后生效。"
		if q.count:
			summary=("转回民兵 %d 人    ·    实际入库 " if returning else "转兵 %d 人    ·    合计 ")%q.count+bill(lib,q)
			if q.saved:summary+="    ·    已省 %d 金"%q.saved
			if q.overflow:summary+="    ·    仓容不足，超出部分舍弃"
		if lock or (q.count and q.reason):summary=q.reason
		h.text(192,591,summary,18,h.coral if lock or (q.count and q.reason) or q.overflow else h.gold)
		h.button(192,635,165,"转为专业兵" if returning else "转回民兵","切换转兵",h.jade,true,42)
		h.button(374,635,124,"清空","重选",h.pale,q.count>0,42)
		var confirm="确认转回" if returning else "确认转兵"
		h.button(1018,635,215,confirm,confirm,h.jade,not q.reason,42)
	h.button(852,635,145,"返回","返回",h.pale,true,42)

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
