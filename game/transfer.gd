extends RefCounted

var unloading=false
var amount=0
var mix=[]
var uid=-1
var city=-1
var soldiers=0
var food=0
var previous=""
var previous_page=0

func allowed(s,id):
	var a=s.armies.get(id)
	return a!=null and not s.event and a.side==s.player and s.stationed(a) and not s.hostile(a.p)

func begin(g,id):
	if not allowed(g.sim,id):return
	var a=g.sim.armies[id]
	unloading=false
	uid=id
	mix=[]
	city=a.p
	soldiers=a.men
	food=a.grain
	previous=g.panel
	previous_page=g.page
	g.draft=a.names.duplicate()
	g.page=0
	g.panel="驻城调配"

func leave(g):
	g.panel=previous
	g.page=previous_page
	g.draft=[]
	uid=-1
	unloading=false

func fee(s,a,c,names=[]):
	if not s.economy.modern or not names:return 0
	return s.war.equipment(desired(s,a,c,names),a.mix)

func issue(s,names):
	if not allowed(s,uid) or s.armies[uid].p!=city:return "队伍已离开驻地"
	var a=s.armies[uid]
	var c=s.cities[city]
	if not names or names.size()>3:return "请保留 1 至 3 名武将"
	var seen={}
	for n in names:
		if seen.has(n) or (n not in a.names and n not in c.pool):return "请检查武将归属"
		if n not in a.names and s.heroes[n].injury:return "伤员需先在城内养伤"
		seen[n]=true
	if soldiers<0:return "兵力不能为负"
	if soldiers>a.men+c.guard:return "城内兵力不足"
	if soldiers>s.capacity(names):return "统率不足，请退回 %d 兵或增派武将"%(soldiers-s.capacity(names))
	if food<0 or food>a.grain+c.grain:return "粮草数量不足"
	if a.grain-food>unload_limit(s,a):return "本城粮仓不足，请保留部分随军粮"
	if fee(s,a,c,names)>s.economy.funds[c.side]:return "换装还差 %d 金"%(fee(s,a,c,names)-s.economy.funds[c.side])
	var picked=desired(s,a,c,names)
	if s.economy.modern:
		var cap=s.economy.provisions(soldiers,picked,s.economy.court.rate(s,a.side).rations)
		if food>cap:return "本队最多携粮 %d，请先调减粮食"%cap
	if s.corps.total(picked)!=soldiers:return "请打开分兵调配，检查各将额度"
	var need=s.corps.conflict(c,picked,a.mix)
	if need:return need
	var conflict=s.corps.issue(s,names,picked,s.corps.stock(s,c,a))
	if conflict:return conflict
	if names==a.names and soldiers==a.men and food==a.grain and picked==a.mix:return "点击武将行换将，或用下方按钮调兵、调粮"
	return ""

# Only the net reduction can retire. Use the capacity before the order:
# extra slots from new residents are available on the following order.
func returns(s,count):
	var a=s.armies[uid]
	var c=s.cities[city]
	var limits=s.economy.limits(c)
	var change=a.men-count
	var kept=mini(change,maxi(0,limits.guard-c.guard))
	var retired=change-kept
	var gain=mini(retired,maxi(0,limits.pop-c.pop))
	return {guard=c.guard+kept,retired=retired,gain=gain,overflow=retired-gain,gate=c.type=="gate"}

func summary(plan):
	if plan.get("gate",false):return "驻军 %d · 超额遣散 %d 人"%[plan.guard,plan.retired]
	var line="驻军 %d · 归田 %d · 人口 +%d"%[plan.guard,plan.retired,plan.gain]
	if plan.overflow:line+=" · 人口上限，%d 人未计入"%plan.overflow
	return line

func commit(s,names):
	if issue(s,names):return false
	var a=s.armies[uid]
	var c=s.cities[city]
	var remaining=mini(s.points(a),s.points({names=names}))
	var delta=soldiers-a.men
	var chosen=desired(s,a,c,names)
	var plan=returns(s,soldiers)
	s.corps.equip(c,chosen,a.mix,plan.retired)
	s.economy.funds[c.side]-=fee(s,a,c,names)
	a.mix=chosen.duplicate()
	if delta>0:s.economy.take(c,a.kind,delta)
	else:
		if a.kind in c.gear:c.gear[a.kind]+=plan.guard-c.guard
		c.guard=plan.guard
		if plan.gain:
			c.pop+=plan.gain
			if s.economy.modern and c.type=="city":s.war.update(c)
	c.grain+=a.grain-food
	s.corps.refresh(c)
	for n in a.names:
		if n not in names:c.pool.append(n)
	for n in names:
		c.pool.erase(n)
		c.leaders.erase(n)
		s.heroes[n].march_day=s.state.day
		s.heroes[n].mp=remaining
	s.economy.appoint(s,c)
	a.names=names.duplicate()
	a.men=soldiers
	a.grain=food
	s.revision+=1
	if plan.retired:s.msg(c.title+" · "+summary(plan))
	else:s.msg("%s · %s队调配完成，%d 将、%d 兵、%d 粮"%[c.title,a.names[0],a.names.size(),soldiers,food])
	return true

# Bounds include the original quantities so a pending change can always be undone.
func bounds(s,names,troop):
	var a=s.armies[uid]
	var c=s.cities[city]
	if not troop:
		var low=a.grain-unload_limit(s,a)
		var high=a.grain+c.grain
		if s.economy.modern:
			high=mini(high,s.economy.provisions(soldiers,desired(s,a,c,names),s.economy.court.rate(s,a.side).rations))
		return [low,maxi(low,high)]
	return [0,mini(a.men+c.guard,s.capacity(names))]

func unload_limit(s,a):
	var c=s.cities[a.p]
	return mini(a.grain,maxi(0,s.economy.food_room(c)-s.freight.incoming(s,a.p)[4]))

func unload_reason(s,a):
	if s.war.current(s,s.cities[a.p]):return "被围时使用守粮"
	if a.grain<=0:return "本队没有随军粮"
	if not unload_limit(s,a):return "粮仓没有空位，已为在途粮食留仓"
	return ""

func unload(s):
	if not unloading or not allowed(s,uid):return false
	var a=s.armies[uid]
	if a.p!=city or unload_reason(s,a) or amount<=0 or amount>unload_limit(s,a):return false
	var c=s.cities[city]
	a.grain-=amount
	c.grain+=amount
	s.revision+=1
	s.msg("%s队卸粮 %d 至%s，随军余粮 %d"%[a.names[0],amount,c.title,a.grain])
	return true

func draw_unload(h,a,c):
	var limit=unload_limit(h.s,a)
	h.window("卸粮入仓  ·  "+c.title)
	for col in [[489,a.names[0]+"队 · 随军粮",a.grain,-amount],[951,c.title+" · 城粮",c.grain,amount]]:
		var x=col[0]
		h.skin("quiet",x-192,216,384,146)
		h.center(x,235,col[1],22,h.gold)
		h.center(x,282,"%d  →  %d"%[col[2],col[2]+col[3]],27,h.white)
	h.center(720,389,"卸粮  %d  /  %d"%[amount,limit],26,h.gold)
	for i in 8:
		var step=[-999999,-1000,-100,-1,1,100,1000,999999][i]
		var label="清零" if i==0 else "最多" if i==7 else "%+d"%step
		h.button(296+107*i,451,100,label,"卸量/"+str(step),h.pale if step<0 else h.jade,amount>0 if step<0 else amount<limit,55)
	h.center(720,531,"按粮仓余量卸粮，已为在途粮食留仓。出城前可再调粮。",18,h.mist)
	h.button(300,585,218,"取消","取消调配",h.pale,true,53)
	h.button(920,585,218,"确认卸粮","确认卸粮",h.jade,amount>0 and amount<=limit,53)

func action(g,k):
	var s=g.sim
	if k.begins_with("卸粮/"):
		var id=int(k.get_slice("/",1))
		if allowed(s,id) and not unload_reason(s,s.armies[id]):
			begin(g,id)
			unloading=true
			amount=unload_limit(s,s.armies[id])
		return true
	if k.begins_with("调配/"):
		begin(g,int(k.get_slice("/",1)))
		return true
	if g.panel!="驻城调配":return false
	if k in ["关闭","取消调配"]:
		leave(g)
	elif unloading:
		if k=="确认卸粮":
			if unload(s):leave(g)
			else:s.msg("驻地或余粮已变化，请重新选择卸粮数量")
		elif k.begins_with("卸量/"):
			var step=int(k.get_slice("/",1))
			var limit=unload_limit(s,s.armies[uid])
			amount=clampi(amount+step,0,limit) if abs(step)<=1000 else (limit if step>0 else 0)
		else:return false
	elif k=="确认调配":
		if commit(s,g.draft):leave(g)
	elif k.begins_with("将/"):
		var n=k.get_slice("/",1)
		var a=s.armies[uid]
		if n in g.draft:g.draft.erase(n)
		elif g.draft.size()<3 and (n in a.names or (n in s.cities[city].pool and not s.heroes[n].injury)):g.draft.append(n)
	elif k.begins_with("拨/"):
		var troop=k.get_slice("/",1)=="兵"
		var count=int(k.get_slice("/",2))
		var limits=bounds(s,g.draft,troop)
		if limits[1]<limits[0]:return true
		var value=soldiers if troop else food
		if abs(count)>1000:value=limits[0] if count<0 else limits[1]
		else:value=clampi(value+count,limits[0],limits[1])
		if troop:soldiers=value
		else:food=value
	else:return false
	return true

func draw(h):
	var g=h.g
	var s=g.sim
	var a=s.armies[uid]
	var c=s.cities[city]
	if unloading:
		draw_unload(h,a,c)
		return
	var pool=h.sorted_names(a.names+c.pool,"transfer")
	var pages=maxi(1,ceili(pool.size()/5.))
	g.page=clampi(g.page,0,pages-1)
	h.window(c.title+"  ·  驻城调配",112)
	h.text(529,142,"高亮为队中武将，点行调入或调回，首位领军",16,h.mist)
	h.button(948,133,196,"分兵调配","分兵",h.jade,true,38)
	h.officer_table(pool.slice(g.page*5,g.page*5+5),{},"transfer")
	h.skin("quiet",178,198,202,414)
	h.center(279,211,"调配后 · "+c.title,18,h.gold)
	var plan=returns(s,soldiers)
	var after=c.duplicate(true)
	after.pop+=plan.gain
	after.guard=plan.guard
	if s.economy.modern and c.type=="city":s.war.update(after)
	var stats=[["驻军",plan.guard,s.economy.limits(after).guard],["驻将",c.pool.size()+a.names.size()-g.draft.size(),0],["本城粮",c.grain+a.grain-food,0]]
	for i in 3:
		var item=stats[i]
		if i==1:
			h.center(279,284,"驻将  %d 人"%item[1],15,h.white)
			continue
		if i==2:
			h.center(279,318,"本城粮  %d"%item[1],15,h.white)
			continue
		h.center(279,250+i*34,"%s  %d / %d"%item,15,h.coral if item[1]>item[2] else h.white)
	h.draw_line(Vector2(193,359),Vector2(365,359),h.brass)
	h.center(279,371,(g.draft.front()+"队" if g.draft else "未选领军")+" · 混编",16,h.gold)
	h.center(279,404,"上限 %d  ·  行动力 %d"%[s.capacity(g.draft),mini(s.points(a),s.points({names=g.draft}))],14,h.mist)
	for i in g.draft.size():
		var n=g.draft[i]
		var y=441+i*52
		h.portrait(n,194,y,42)
		h.text(250,y+1,n,15,h.white)
		h.text(250,y+21,"上限 %d"%s.growth.troop_limit(s.heroes[n]),13,h.amber)
	for j in 2:
		var y=480+j*49
		var amount=soldiers if j==0 else food
		var label="兵" if j==0 else "粮"
		var limits=bounds(s,g.draft,j==0)
		if j==0:
			var cap=s.capacity(g.draft)
			h.center(825,472,"队内 %d / %d 兵   ·   变动 %+d"%[amount,cap,amount-a.men],15,h.gold)
			h.troop_bar(558,511,535,amount,cap,limits[0],limits[1])
			for i in 4:
				var step=[-100,-1,1,100][i]
				var enabled=limits[1]>=limits[0] and (amount>limits[0] if step<0 else amount<limits[1])
				h.button([398,470,1112,1184][i],487,68,"%+d"%step,"拨/兵/"+str(step),h.pale if step<0 else h.jade,enabled,35)
			continue
		h.text(399,y+9,"卸入城",15,h.mist)
		h.text(1200,y+9,"调入队",15,h.mist)
		for i in 8:
			var step=[-999999,-1000,-100,-1,1,100,1000,999999][i]
			var x=456+i*71+(172 if i>=4 else 0)
			var enabled=amount>limits[0] if step<0 else amount<limits[1]
			var value="最多" if abs(step)>1000 else "%+d"%step
			h.button(x,y,66,value,"拨/"+label+"/"+str(step),h.pale if step<0 else h.jade,enabled,37)
		var original=a.men if j==0 else a.grain
		h.center(826,y,"队内 %d %s"%[amount,label],16,h.gold)
		h.center(826,y+20,"变动 %+d"%(amount-original),12,h.mist)
	var reason=issue(s,g.draft)
	var tip="确认后生效 · 城内余 %d 兵、本城余 %d 粮"%[stats[0][1],stats[2][1]]
	if plan.retired:tip=summary(plan)
	if c.gov and c.gov in g.draft:tip+=" · 太守离任后空缺"
	if c.leaders.any(func(n):return n in g.draft):tip+=" · 将撤下守将"
	h.center(830,584,reason if reason else tip,15 if tip.length()>40 else 16,h.amber if reason or plan.retired else h.white)
	var net=s.recruits.preview(s,c,g.draft,a.names,soldiers,a,desired(s,a,c,g.draft),after)
	h.center(830,607,"调配免费  ·  每回合净金 %+d"%net,15,h.coral if net<0 else h.gold)
	h.officer_footer(pages)
	h.button(180,640,174,"取消","取消调配")
	h.button(1054,638,200,"确认调配","确认调配",h.red,not reason,42)

func desired(s,a,c,names):
	if mix and s.corps.total(mix)==soldiers:return mix
	if soldiers==a.men and names==a.names:return s.corps.sync(a)
	return s.corps.plan(s,c,a,names,soldiers)
