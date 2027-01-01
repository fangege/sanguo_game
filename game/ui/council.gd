extends RefCounted

var job="丞相"
var page=0
var warning_page=0

func handle(g,key):
	var s=g.sim
	var court=s.economy.court
	if key=="中枢任免" and not g.panel and not g.turns.active and not s.event:
		g.panel="中枢任免"
		job="丞相"
		page=0
		return true
	if g.panel not in ["中枢任免","军粮告急","守城告急"]:return false
	if key=="关闭":
		g.panel=""
		return true
	if g.panel=="守城告急":
		if key=="守前":warning_page=maxi(0,warning_page-1)
		if key=="守后":warning_page+=1
		if key.begins_with("援军/"):
			var p=int(key.get_slice("/",1))
			var id=int(key.get_slice("/",2))
			var c=s.cities.get(p)
			if c and c.side==s.player and g.turns.relief_options(s,c).any(func(a):return a.id==id):
				var a=s.armies[id]
				g.panel=""
				g.carts.selected=null
				g.turns.focus_at(g,a.p,id)
				g.focus=s.point(p)
				g.smooth=g.focus
				g.toggle_map()
				s.msg(a.names[0]+"部待命 · 按 M 查看"+c.title+"，右键围城部队接战")
			return true
		if key.begins_with("查围/"):
			var city=s.cities.get(int(key.get_slice("/",1)))
			if city and city.side==s.player:
				g.panel=""
				g.carts.selected=null
				g.turns.focus_at(g,city.p)
				var enemy=s.war.current(s,city)
				s.msg(city.title+" · "+(s.war.countdown(enemy) if enemy else "围城已解除"))
		return true
	if g.panel=="军粮告急":
		if key=="粮前":warning_page=maxi(0,warning_page-1)
		if key=="粮后":warning_page+=1
		if key.begins_with("查粮/"):
			var id=int(key.get_slice("/",1))
			var a=s.armies.get(id)
			if a and a.side==s.player:
				g.panel=""
				g.carts.selected=null
				g.turns.focus_at(g,a.p,id)
				g.focus=g.location(a)
				g.smooth=g.focus
				s.msg(a.names[0]+"队 · "+s.supply_hint(a))
		if key=="粮车":
			g.panel=""
			g.action("运输总览")
		return true
	if g.turns.active or s.event or s.encounter.pending:return true
	if key in court.JOBS:
		job=key
		page=0
	elif key=="官前":page=maxi(0,page-1)
	elif key=="官后":page+=1
	elif key=="卸任" or key.begins_with("授职/"):
		var n="" if key=="卸任" else key.get_slice("/",1)
		if court.appoint(s,s.player,job,n):
			s.msg(n+"出任"+job if n else job+"已空缺")
			s.bulletin(s.home(),"内政",s.note)
		else:s.msg("请核对净金、伤势和现有官职")
	g.hud.buttons.clear()
	g.hud.queue_redraw()
	return true

func draw(h):
	if h.g.panel=="守城告急":
		defense_warnings(h)
		return
	if h.g.panel=="军粮告急":
		warnings(h)
		return
	var s=h.s
	var e=s.economy
	var court=e.court
	var people=court.available(s,s.player)
	var posts=court.appointments(s,s.player)
	var governors=court.governors(s,s.player)
	var current=posts.get(job,"")
	var books=e.accounts(s,s.player)
	var net=e.governor_net(s,s.player,books)
	var salary=0
	for l in books.values():salary+=l.salary
	h.window("中枢任免  ·  一相三公",112)
	h.text(565,144,"国库 %d 金     每轮净金 %+d     俸禄合计 %d 金"%[e.funds[s.player],net,salary],17,h.gold)
	for j in 4:
		var role=court.JOBS[j]
		var n=posts.get(role,"")
		var x=185+j*269
		h.button(x,191,257,"%s  ·  %s  %d金"%[role,n if n else "空缺",roundi(court.SALARY[role]*(.8 if court.minister(s,posts)=="陈群" else 1.))],role,h.jade if role==job else h.pale,true,46)
	var power=court.strength(s,current,job)
	var prefix="负伤暂停" if current and not power else "当前效果" if current else "100分示例"
	h.text(190,251,court.FORMULA[job],17,h.amber)
	h.text(421,251,prefix+"    "+court.effect(job,power if current else 100.,current),16,h.white,680)
	h.button(1110,245,138,"卸任","卸任",h.pale,current!="",37)
	var list=people.keys()
	var scores={}
	for n in list:scores[n]=court.strength(s,n,job)
	list.sort_custom(func(a,b):return scores[a]>scores[b] if scores[a]!=scores[b] else a<b)
	var pages=maxi(1,ceili(list.size()/6.))
	page=clampi(page,0,pages-1)
	var heading={"丞相":"税收","太尉":"军饷","司空":"建造费","司徒":"人口增长"}[job]
	for col in [[274,"人选"],[451,"所在"],[608,"职务"],[737,"任职能力"],[850,heading],[997,"俸禄净增 / 轮"],[1176,"任免"]]:
		h.center(col[0],293,col[1],16,h.amber)
	if not list:h.center(720,445,"暂无在役武将",18,h.mist)
	for i in mini(6,list.size()-page*6):
		var n=list[page*6+i]
		var y=319+49*i
		var role=posts.find_key(n)
		var extra=court.extra(s,job,n,current,governors)
		var ok=net>=maxi(0,extra)
		h.skin("quiet",180,y,1078,46)
		h.portrait(n,193,y+3,40)
		var special=job=="丞相" and n in court.TALENTS
		h.text(246,y+(1 if special else 10),n,18,h.gold,121)
		if special:h.text(246,y+24,court.TALENTS[n].get_slice(" ",0),13,h.amber)
		h.center(451,y+11,people[n],16)
		h.center(608,y+11,role if role else "太守" if n in governors else "在役",16,h.mist)
		h.center(737,y+11,"%.1f"%scores[n],17)
		var main=court.headline(job,scores[n],n)
		h.center(850,y+11,"%+.1f%%"%main,17,h.gold)
		h.explain(Rect2(692,y,215,46),court.effect(job,scores[n],n))
		h.center(997,y+11,"—" if role else "%+d"%extra,17,h.coral if not ok else h.white)
		var injured=s.heroes[n].injury>0
		var action="负伤" if injured else "现任" if n==current else "已任他职" if role else "净金不足" if not ok else "换任" if current else "任命"
		h.button(1110,y+4,131,action,"授职/"+n,h.jade,not injured and not role and ok)
	h.text(189,635,"能力超过100仍有效。悬停查看加成，名臣特性已计入。负伤暂停。",16,h.mist)
	pager(h,page,pages,"官")

func pager(h,index,total,prefix):
	h.button(875,625,101,"上一页",prefix+"前",h.pale,index>0)
	h.center(1051,634,"%d / %d"%[index+1,total],17,h.gold)
	h.button(1123,625,107,"下一页",prefix+"后",h.pale,index+1<total)

func warnings(h):
	var s=h.s
	var rows=h.g.turns.low_food
	h.window("军粮告急   ·   %d 队"%rows.size(),112)
	h.text(535,142,"余粮不超过两回合，按紧急程度排序",18,h.gold)
	for col in [[286,"队伍"],[490,"粮食来源"],[684,"可用粮"],[831,"耗粮/轮"],[993,"可维持"],[1175,"查看"]]:
		h.center(col[0],204,col[1],17,h.amber)
	var pages=maxi(1,ceili(rows.size()/7.))
	warning_page=clampi(warning_page,0,pages-1)
	for i in mini(7,rows.size()-warning_page*7):
		var r=rows[warning_page*7+i]
		var y=235+53*i
		h.skin("quiet",180,y,1078,49)
		h.portrait(r.name,193,y+3,43)
		h.text(250,y+12,r.name+"队",18,h.gold,143)
		h.center(490,y+12,r.source,17)
		h.center(684,y+12,str(r.stock),17)
		h.center(831,y+12,str(r.cost),17)
		h.center(993,y+12,"再断粮将溃散" if r.days<1 and r.dry>=2 else "已断粮" if not r.stock else "不足一轮" if r.stock<r.cost else "%.1f 轮"%r.days,17,h.coral if r.days<1 else h.gold)
		h.button(1110,y+5,131,"定位","查粮/"+str(r.id),h.jade)
	h.button(188,625,165,"查看运输队","粮车",h.jade)
	h.text(374,635,"驻城先用城粮，携粮补缺。被围看守粮。",16,h.mist)
	pager(h,warning_page,pages,"粮")

func defense_warnings(h):
	var rows=h.g.turns.defenses
	h.window("守城告急   ·   %d 处"%rows.size(),112)
	h.text(490,142,"选择援军查看全图，右键下令前不会调动部队",17,h.gold)
	for col in [[249,"据点"],[415,"围城进度"],[558,"城防"],[687,"守粮 / 轮数"],[965,"待命援军 · 预计接战"],[1190,"查看"]]:
		h.center(col[0],204,col[1],17,h.amber)
	var pages=maxi(1,ceili(rows.size()/7.))
	warning_page=clampi(warning_page,0,pages-1)
	for i in mini(7,rows.size()-warning_page*7):
		var r=rows[warning_page*7+i]
		var y=235+53*i
		h.skin("quiet",180,y,1078,49)
		h.center(249,y+12,r.title,18,h.gold)
		h.center(415,y+12,"敌军可强攻" if r.status=="可攻城" else r.status,17,h.coral if r.days<=1 else h.gold)
		h.center(558,y+12,str(r.wall),16)
		h.center(687,y+12,"%d / %d轮"%[r.food,r.supply_days],16,h.coral if r.supply_days<=1 else h.white)
		if not r.relief:h.center(965,y+12,"暂无可达的待命队伍",16,h.muted)
		for j in r.relief.size():
			var a=r.relief[j]
			var eta="本轮" if a.days==1 else "%d轮"%a.days
			h.button(784+182*j,y+5,176,a.name+" · "+eta+("?" if a.uncertain else ""),"援军/%d/%d"%[r.p,a.id],h.pale)
		h.button(1151,y+5,91,"定位","查围/"+str(r.p),h.jade)
	h.text(196,635,"接战含本轮，? 表示途经迷雾。敌军可能先攻。",16,h.mist)
	pager(h,warning_page,pages,"守")
