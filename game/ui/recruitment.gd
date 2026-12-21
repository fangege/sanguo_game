extends RefCounted
var selected=""
var city=-1
var origin=""

func handle(g,k):
	var s=g.sim
	var r=s.recruits
	if s.event or s.state.ends or g.turns.active:return false
	if k=="招募" and g.panel in ["","城池"]:
		origin=g.panel
		city=g.city_id if origin else s.home()
		if not origin and s.cities[city].pool.size()>=s.economy.limits(s.cities[city]).staff:
			for t in s.cities.values():
				if t.side==s.player and t.pool.size()<s.economy.limits(t).staff:city=t.p;break
		selected=""
		g.panel="征召武将"
		return true
	if k=="遣散" and g.panel=="城池" and s.cities[g.city_id].side==s.player and g.chosen in s.cities[g.city_id].pool and g.chosen!=r.lord(s,s.player):
		city=g.city_id
		selected=g.chosen
		g.panel="遣散确认"
		return true
	if g.panel=="遣散确认":
		if k=="确认遣散" and s.cities[city].side==s.player and r.dismiss(s,s.cities[city],selected):
			s.msg(selected+"已离开，返回在野")
			g.chosen=""
		if k in ["确认遣散","关闭"]:g.panel="城池"
		return true
	if g.panel!="征召武将":return false
	if k=="关闭":g.panel=origin
	elif k.begins_with("求贤/"):selected=k.get_slice("/",1)
	elif k in ["上城","下城"]:
		var towns=s.cities.keys().filter(func(p):return s.cities[p].side==s.player)
		city=towns[posmod(towns.find(city)+(1 if k=="下城" else -1),towns.size())]
	elif k=="确认征召":
		var c=s.cities[city]
		if s.manage(c,"招募",selected):
			g.open_city(city)
			g.team_tab=false
			g.chosen=selected
			g.pool_page=int(g.hud.sorted_names(c.pool,"city").find(selected)/6)
	return true

func draw(h):
	var g=h.g
	var s=h.s
	var r=s.recruits
	var c=s.cities[city]
	var pay=int(s.economy.scale.salary)
	if g.panel=="遣散确认":
		h.window("遣散武将")
		h.portrait(selected,667,227,106)
		h.center(720,353,selected+"将离开"+c.title+"，其他势力也可征召。",21,h.gold)
		h.center(720,415,"每回合节省俸禄 %d 金，预计净金 %+d"%[pay,r.preview(s,c,[selected],[])+pay],17)
		if c.gov==selected:h.center(720,460,"此人为太守，离任后将重新选任，收入可能变化。",16,h.amber)
		h.button(493,543,208,"取消","关闭",h.pale)
		h.button(739,543,208,"确认遣散","确认遣散",h.red)
		return
	h.window("征召武将",112)
	var rows=r.available(s,s.player)
	var cash=s.economy.funds[s.player]
	h.text(409,141,"国库 %d 金    俸禄每人每回合 %d 金    候选 %d / %d"%[cash,pay,rows.size(),r.LIMIT],17,h.gold)
	var cols=[278,393,477,560,644,730,820,925,1041,1174]
	var labels=["武将","武力","统率","智力","政治","魅力","统军","特长","征召费","剩余"]
	for j in cols.size():h.center(cols[j],199,labels[j],16,h.amber)
	var i=0
	for n in rows:
		var u=s.heroes[n]
		var y=228+i*54
		var box=Rect2(176,y,1088,51)
		var hot=h.control(box,"求贤/"+n)
		h.draw_rect(box,h.jade if selected==n else h.pale if hot else Color("162933") if i%2 else Color("1f3540"))
		h.portrait(n,185,y+5,40)
		var data=[n,u.war,u.lead,u.wit,u.politics,u.charm,u.command,s.growth.profile(n).skill,str(r.price(s,n))+" 金",str(rows[n]-s.state.day)+" 回合"]
		for j in cols.size():h.center(cols[j],y+13,data[j],16,h.gold if j in [0,8] else h.coral if j==9 and rows[n]-s.state.day==1 else h.white)
		h.explain(box,"点击查看征召后的开支。候选人只在本势力停留四回合。")
		i+=1
	if selected in rows and selected in r.schedule and s.eras.year_of(s.state)!="legacy":
		var row=r.schedule[selected]
		var age="    约 %d 岁"%(s.eras.calendar_year(s.state)-row.birth) if row.has("birth") else ""
		h.center(720,437,"登场地  %s    登场年  %d 年%s"%[row.city,row.year,age],18,h.gold)
	if not rows:
		h.center(720,315,"本季暂无武将来投",23,h.gold)
		h.center(720,363,"武将按年代陆续登场，优先拜访登场城所属势力。",17,h.muted)
	h.button(180,510,82,"上城","上城")
	h.center(418,516,"入驻 "+c.title+"   驻将 %d/%d"%[c.pool.size(),s.economy.limits(c).staff],18,h.gold)
	h.button(566,510,82,"下城","下城")
	var reason=("请点选一名武将" if rows else "暂无来访") if selected not in rows else r.reason(s,c,selected)
	h.text(687,518,reason if reason else "支付 %d 金，国库剩余 %d 金"%[r.price(s,selected),cash-r.price(s,selected)],17,h.coral if reason and selected else h.white)
	if selected in rows:
		var u=s.heroes[selected]
		h.portrait(selected,182,566,90)
		h.text(297,573,"%s   等级 %d   体力 %d   忠诚 %d   %s"%[selected,u.level,u.energy,u.loyal,s.growth.profile(selected).skill],18,h.gold)
		var net=r.preview(s,c,[],[selected])-pay
		h.text(297,614,"每回合净金 %+d → %+d    俸禄 +%d"%[r.balance(s,s.player).net,net,pay],17,h.coral if net<0 else h.white)
	else:h.text(181,590,r.describe(s),14,h.muted)
	h.button(1031,599,217,"确认征召","确认征召",h.jade,not reason,46)
