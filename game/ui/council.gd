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
	if g.panel not in ["中枢任免","军粮告急"]:return false
	if key=="关闭":
		g.panel=""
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
	return true

func draw(h):
	if h.g.panel=="军粮告急":
		warnings(h)
		return
	var s=h.s
	var e=s.economy
	var court=e.court
	var people=court.available(s,s.player)
	var posts=court.appointments(s,s.player)
	var salary=int(e.scale.salary)
	var governors=[]
	for c in s.cities.values():
		if c.side==s.player and e.governed(s,c):governors.append(c.gov)
	var current=posts.get(job,"")
	var status=s.recruits.balance(s,s.player)
	h.window("中枢任免",112)
	h.text(425,144,"国库 %d 金    每回合净金 %+d    俸禄合计 %d 金"%[e.funds[s.player],status.net,status.salary],17,h.gold)
	for j in 2:
		var role=court.JOBS[j]
		var n=posts.get(role,"")
		var x=185+j*545
		h.button(x,199,132,role,role,h.jade if role==job else h.pale,true,46)
		h.text(x+150,203,n if n else "空缺",20,h.gold if n else h.mist,125)
		var value=court.strength(s,n,role)*.1
		var text="全境税收、粮产 +%.1f%%"%value if j==0 else "补兵 +%.1f%%  军饷 −%.1f%%"%[value,value]
		h.text(x+270,206,text if n else ("按政治提高全境税收与粮产" if j==0 else "按统率加快补兵、降低军饷"),16,h.white)
	h.text(190,258,"普通 %d   太守 %d   两职各 %d 金 / 轮    ·    兼任太守按最高职计薪，负伤暂停加成"%[salary,salary*5,salary*15],16,h.mist)
	h.button(1110,247,138,"卸任","卸任",h.pale,current!="",37)
	var list=people.keys()
	var stat=court.STAT[job]
	list.sort_custom(func(a,b):return s.heroes[a][stat]>s.heroes[b][stat])
	var pages=maxi(1,ceili(list.size()/6.))
	page=clampi(page,0,pages-1)
	for col in [[274,"人选"],[451,"所在"],[608,"职务"],[737,"政治" if job=="丞相" else "统率"],[850,"全局加成"],[997,"俸禄净增 / 轮"],[1176,"任免"]]:
		h.center(col[0],293,col[1],16,h.amber)
	if not list:h.center(720,445,"暂无在役武将",18,h.mist)
	for i in mini(6,list.size()-page*6):
		var n=list[page*6+i]
		var y=319+49*i
		var role=posts.find_key(n)
		var extra=salary*(10 if n in governors else 14)
		if current:extra-=salary*(10 if current in governors else 14)
		h.skin("quiet",180,y,1078,46)
		h.portrait(n,193,y+3,40)
		h.text(246,y+10,n,18,h.gold,121)
		h.center(451,y+11,people[n],16)
		h.center(608,y+11,role if role else "太守" if n in governors else "在役",16,h.mist)
		h.center(737,y+11,str(s.heroes[n][stat]),17)
		h.center(850,y+11,"%.1f%%"%(court.strength(s,n,job)*.1),17,h.gold)
		h.center(997,y+11,"—" if role else "%+d"%extra,17,h.coral if extra>status.net else h.white)
		var injured=s.heroes[n].injury>0
		h.button(1110,y+4,131,"负伤" if injured else "现任" if n==current else "已任他职" if role else "任命","授职/"+n,h.jade,not injured and not role)
	h.text(189,635,"两职各限一人。换任自动卸下原职，全局加成最高 10%。",16,h.mist)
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
	for col in [[286,"队伍"],[490,"粮食来源"],[684,"余粮"],[831,"净消耗/轮"],[993,"可维持"],[1175,"查看"]]:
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
		h.center(993,y+12,"再断粮将溃散" if not r.stock and r.dry>=2 else "已断粮" if not r.stock else "不足一轮" if r.stock<r.cost else "%.1f 轮"%r.days,17,h.coral if r.days<1 else h.gold)
		h.button(1110,y+5,131,"定位","查粮/"+str(r.id),h.jade)
	h.button(188,625,165,"查看运输队","粮车",h.jade)
	h.text(374,635,"驻城看城粮，围城看守粮，野外看携粮。",16,h.mist)
	pager(h,warning_page,pages,"粮")
