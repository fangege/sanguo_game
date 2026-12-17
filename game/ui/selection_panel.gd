extends RefCounted

func draw(h,city):
	var s=h.s
	var g=h.g
	var art=h.menu.art
	if city in s.cities:
		var c=s.cities[city]
		var d=s.corps.db.cities[c.id]
		var l=s.economy.ledger(s,c)
		art.icon(h,4,295,671,118)
		h.title(427,667,c.title,25)
		h.text(548,675,s.side_name(c.side)+"军    太守 "+(c.gov if c.gov else "空缺"),16,h.amber,231)
		h.text(427,709,"%s  人口 %d  驻军 %d  城防 %d/%d"%[s.war.LABEL[s.war.tier(c)],c.pop,c.guard,c.wall,l.z.wall],15)
		var attacker=s.war.current(s,c)
		if attacker:
			h.text(427,740,"遭围攻   %s  %d 兵   剩 %d 回合"%[attacker.names[0],attacker.men,s.war.remaining(attacker)],16,h.coral)
			h.gauge(427,777,312,7,attacker.elapsed,attacker.need,h.coral)
			h.text(780,694,"守城加成 +%d%%"%roundi(s.war.bonus(c)*100),17,h.gold)
			h.text(780,732,"产出与补兵暂停",16,h.muted)
			h.text(780,764,"出击自动结算，坚守结束回合",15)
			return
		h.text(427,740,"净金 %+d    净粮 %+d"%[l.gold,l.food],16,h.gold)
		h.text(427,772,"驻将 %d    俘虏 %d    驻队 %d"%[c.pool.size(),c.captives.size(),s.my_units(city).size() if c.side==s.player else s.armies.values().filter(func(a):return a.p==city and s.stationed(a)).size()],15,h.muted)
		for i in 3:
			var x=781+i*99
			var n=int([d.horses,d.iron,d.wood][i])
			art.icon(h,26+i,x+14,675,62)
			h.center(x+45,741,["战马","铁矿","木材"][i],17)
			h.center(x+45,768,"★".repeat(n) if n else "无",15,h.gold)
		h.explain(Rect2(778,671,300,126),"特产决定预备兵上限，不按回合累积")
		return
	if not g.selected or g.selected[0] not in s.armies:
		art.icon(h,21,300,677,112)
		h.title(440,678,s.side_name(s.player)+"军   ·   三分归一",25)
		h.text(440,723,"占领全部 %d 个据点    ·    现有 %d 支队伍"%[s.cities.size(),s.my_units().size()],18)
		h.text(440,761,"空格定位待命队伍    Z 打开全部队伍    Y 查看外交",16,h.muted)
		return
	var a=s.armies[g.selected[0]]
	var pair=h.strength(a)
	h.portrait(a.names[0],293,674,116)
	h.control(Rect2(293,674,116,116),"画像/"+a.names[0])
	h.title(424,667,a.names[0],24)
	h.text(532,675,("已选 %d 队"%g.selected.size() if g.selected.size()>1 else a.mode)+(" · 余%d格"%a.path.size() if a.path else ""),15,h.amber,93)
	var units=s.my_units()
	if units.size()>1:
		var next=units[(units.find(a)+1)%units.size()]
		h.button(622,666,45,"换队","队/"+str(next.id),h.pale,true,30)
		h.explain(Rect2(622,666,45,30),"切至"+next.names[0]+"队，按 Z 查看全部队伍")
	var rows=[["兵力",a.men,pair[0],Color("67c47b")],["士气",a.morale,100,h.gold],["行动",s.points(a),s.allowance(),Color("61bcff")]]
	for i in 3:
		var r=rows[i]
		var y=704+i*23
		h.text(424,y,r[0],14)
		h.gauge(463,y+7,98,8,r[1],r[2],r[3])
		h.text(569,y,"%d / %d"%[r[1],r[2]],14,h.white)
	h.text(424,774,"体力 %d%%    "%pair[1]+("国粮 %d"%s.economy.grain[a.side] if s.stationed(a) else "携粮 %d"%a.grain),14,h.coral if s.supply_alarm(a) else h.muted)
	h.explain(Rect2(420,768,250,32),s.supply_hint(a))
	for j in range(1,a.names.size()):
		var y=678+56*(j-1)
		h.portrait(a.names[j],669,y,46)
		h.control(Rect2(667,y-2,50,50),"画像/"+a.names[j])
	if a.has("block"):
		var c=s.cities[a.block]
		var grain=s.economy.ration(a,s)
		var left=s.war.remaining(a)
		var danger=s.armies.values().any(func(b):return b.side==c.side and (b.get("objective",-1)==a.p or s.point(c.p).distance_to(b.pos)<50))
		h.text(732,667,"%s  %s  城防 %d/%d   围城 %d/%d"%[c.title,s.war.LABEL[s.war.tier(c)],c.wall,s.economy.limits(c).wall,a.elapsed,a.need],16,h.gold)
		h.gauge(732,696,325,6,a.elapsed,a.need,h.amber)
		h.text(732,710,"强攻约 %d%%   准备完成约 %d%%（不计援军）"%[s.war.estimate(s,a,c,true),s.war.estimate(s,a,c,false)],15)
		h.text(732,739,"每轮 %d 金  %d 粮   可维持 %d 轮"%[s.economy.wage(a.men,a.mix,180),grain,a.grain/maxi(1,grain)],15,h.coral if a.grain<=grain*left else h.white)
		h.text(732,769,("附近有敌军   " if danger else "")+"剩 %d 轮   强攻战力 −%d%%"%[left,left*10],15,h.coral if danger else h.amber)
		return
	var mix=s.corps.sync(a.duplicate(true))
	var kinds=[]
	for i in 7:
		if mix[i]:kinds.append(i)
	var step=mini(80,339/maxi(1,kinds.size()))
	for j in kinds.size():
		var i=kinds[j]
		var x=735+j*step
		var w=step-4
		h.draw_rect(Rect2(x,671,w,121),Color("0b1119"))
		var k=[0,0,0,1,2,2,3][i]
		if art.cards:
			var d=art.cards.get_width()/4.
			h.draw_texture_rect_region(art.cards,Rect2(x+2,674,w-4,64),Rect2((k+.5)*d-d*.38,art.cards.get_height()*.51,d*.76,d*.91))
		else:art.icon(h,[8,2,16,35,26,8,3][i],x+4,690,w-8)
		h.draw_rect(Rect2(x,671,w,121),h.brass,false,1)
		h.center(x+w*.5,741,["民兵","盾兵","枪兵","弓兵","轻骑","重骑","投石"][i],14,h.gold)
		h.center(x+w*.5,764,mix[i],13 if w<50 else 16)
		var e=s.economy
		var tip=s.corps.K[i]+"  "+str(mix[i])+" 人"
		if e.modern:tip+=" · 驻城每千人 %d金 %d粮 · 全队本轮 %d金 %d粮"%[e.PAY[i],e.FOOD[i],e.wage(a.men,mix,e.rate(s,a)),e.ration(a,s)]
		h.explain(Rect2(x,671,w,121),tip)
