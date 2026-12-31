extends RefCounted

func draw(h,city):
	var s=h.s
	var g=h.g
	var art=h.menu.art
	if city in s.cities:
		var c=s.cities[city]
		var d=s.corps.db.cities[c.id]
		var l=s.economy.ledger(s,c)
		h.Art.landscape(h,Rect2(289,686,462,115))
		h.Art.coin(h,354,730,57)
		art.icon(h,4,314,690,80)
		h.Art.rule(h,427,753,703)
		h.draw_line(Vector2(766,673),Vector2(766,790),h.hair)
		h.title(427,667,c.title,25)
		h.text(548,675,s.side_name(c.side)+"军    太守 "+(c.gov if c.gov else "空缺"),16,h.amber,231)
		if c.type=="gate":h.text(427,709,"关隘  守兵 %d  城防 %d/%d"%[s.muster.strength_at(s,c),c.wall,l.z.wall],15)
		else:h.text(427,709,"%s  人口 %d  守兵 %d  城防 %d/%d"%[s.war.LABEL[s.war.tier(c)],c.pop,s.muster.strength_at(s,c),c.wall,l.z.wall],15)
		var attacker=s.war.current(s,c)
		if attacker:
			h.text(427,740,"%s · %s · %d 兵"%[attacker.names[0],s.war.countdown(attacker),attacker.men],16,h.coral)
			h.text(427,769,s.war.supply(s,attacker,c),16,h.gold)
			h.text(780,694,"守粮 %d · 每轮耗 %d"%[s.war.stock(s,c),s.war.consumption(s,c)],16,h.gold)
			if attacker.get("wall_phase",false):
				h.text(780,732,"城内无兵 · 敌军围满后自动破墙",15,h.amber)
				h.text(780,764,"每轮城防 −%d · 可派兵解围"%s.war.wall_damage(s,attacker),15)
				return
			h.text(780,732,s.war.supply_rule(attacker)+" · 守粮尽出击",15,h.muted)
			h.text(780,764,"守城加成 +%d%% · 出击无加成"%roundi(s.war.bonus(c)*100),15)
			return
		h.text(427,740,"净金 %+d  净粮 %+d"%[l.gold,l.food]+("  劫掠 −%d"%l.raided if l.get("raided",0) else ""),15,h.gold,336)
		h.text(427,772,"驻将 %d    俘虏 %d    驻队 %d/%d"%[c.pool.size(),c.captives.size(),s.armies.values().filter(func(a):return a.p==city and s.stationed(a)).size(),s.economy.team_limit(c)],15,h.muted)
		if c.type=="gate":
			h.text(781,677,"驻军 %d / %d"%[c.guard,l.z.guard],17,h.gold)
			h.text(781,712,"军粮 %d / %d"%[c.grain,l.capacity],17)
			var left=s.economy.gate_turns(c,l)
			h.text(781,752,"余粮可供 %d 回合"%left if left>=0 else "无粮耗",16,h.coral if left>=0 and left<=8 else h.mist)
			return
		if d.has("agri") and s.economy.modern:
			for j in 5:
				var x=781+(j%2)*147
				var y=674+38*int(j/2)
				var stars=int(d[["agri","commerce","horses","iron","wood"][j]])
				h.text(x,y,["农牧","商业","战马","铁矿","木材"][j],15)
				for dot in 5:h.Art.gem(h,x+46+dot*16,y+10,5.4,h.gold if dot<stars else Color("455866"))
			h.text(928,750,"城粮 %d"%c.grain,15,h.amber)
			h.explain(Rect2(778,671,300,126),"人口上限 %d · 耕地 %d 星，草场 %d 星（每星产粮加成减半） · 商业提高税收"%[l.z.pop,d.agri-d.pasture,d.pasture])
			return
		for i in 3:
			var x=781+i*99
			var n=int([d.horses,d.iron,d.wood][i])
			art.icon(h,26+i,x+14,675,62)
			h.center(x+45,741,["战马","铁矿","木材"][i],17)
			h.center(x+45,768,"★".repeat(n) if n else "无",15,h.gold)
		h.explain(Rect2(778,671,300,126),"战马、铁和木材逐轮累积，编队出征时消耗")
		return
	if not g.selected or g.selected[0] not in s.armies:
		art.icon(h,21,296,740,55)
		h.title(369,748,s.side_name(s.player)+"军",22)
		h.text(476,751,"据点 %d / %d   ·   待命 %d 队"%[s.total(s.player),s.cities.size(),g.turns.pending(s).size()],17,h.white)
		h.text(765,752,"空格  换队     M  全图     Y  外交",16,h.amber)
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
	var food="城%d 携%d"%[s.cities[a.p].grain,a.grain] if s.stationed(a) else "携粮 %d"%a.grain
	if not a.men:food="免军粮"
	elif s.stationed(a) and s.war.current(s,s.cities[a.p]):
		food="守粮 %d"%s.war.stock(s,s.cities[a.p])
	elif not s.stationed(a):
		var burn=s.economy.ration(a,s)
		if burn:food+=" · 约%d轮"%int(a.grain/burn)
	h.text(424,774,"体力 %d%%   "%pair[1]+food,14,h.coral if s.supply_alarm(a) else h.muted)
	h.explain(Rect2(420,768,250,32),s.supply_hint(a))
	for j in range(1,a.names.size()):
		var y=678+56*(j-1)
		h.portrait(a.names[j],669,y,46)
		h.control(Rect2(667,y-2,50,50),"画像/"+a.names[j])
	if a.has("block"):
		var c=s.cities[a.block]
		var grain=s.economy.ration(a,s)
		var left=s.war.remaining(a)
		h.text(732,667,"%s · 围城 %d 轮 · 城防 %d"%[c.title,a.elapsed,c.wall],16,h.gold)
		h.gauge(732,696,325,6,mini(a.elapsed,a.need),a.need,h.amber)
		if a.get("wall_phase",false):
			h.text(732,710,"再围 %d 轮后自动破墙"%left if left else "自动破墙 · 每轮城防 −%d"%s.war.wall_damage(s,a),15,h.amber)
			h.text(732,739,s.war.supply(s,a)+" · 耗粮 %d"%grain,15,h.coral if a.grain<=grain else h.white)
			h.text(732,769,"破墙后入城 · 断粮则撤围",15,h.amber)
			return
		h.text(732,710,("抵达本轮不计 · 还需%d轮"%left if a.get("arrival",false) else "再围 %d 轮可攻城"%left if left else "可攻城或继续围困")+" · 胜率约 %d%%"%s.war.estimate(s,a,c),15)
		h.text(732,739,s.war.supply(s,a,c)+" · 耗粮 %d"%grain,15,h.coral if a.grain<=grain else h.white)
		h.text(732,769,s.raid.summary(s,a) if s.raid.active(s,a) else s.war.supply_rule(a)+" · 守粮尽出击",15,h.coral if a.grain<=grain else h.amber)
		return
	if s.raid.active(s,a):
		h.text(732,682,s.raid.summary(s,a),16,h.amber,343)
		h.text(732,720,"同城按兵力分粮，移动或停掠后结束",15,h.white)
		h.text(732,758,"每轮需粮 %d"%s.economy.ration(a,s),15,h.muted)
		return
	var mix=s.corps.sync(a.duplicate(true))
	var kinds=[]
	for i in 7:
		if mix[i]:kinds.append(i)
	var step=mini(80,339/maxi(1,kinds.size()))
	if kinds.size()<=2:
		var pos=748+step*kinds.size()
		var route=a.voyage if a.voyage else a.path
		var goal=s.place_name(route.back()) if route and s.sight.seen(route.back()) else "未知区域"
		h.text(pos,682,"所在  "+s.place_name(a.p),16,h.white,1074-pos)
		h.text(pos,720,"前往  "+goal if route else "城内驻守" if s.stationed(a) else "水上行军" if a.port>=0 else s.terrain_name(a.p),16,h.amber,1074-pos)
		h.text(pos,758,"每轮需粮  %d"%s.economy.ration(a,s) if a.men else "仅武将",15,h.muted,1074-pos)
	for j in kinds.size():
		var i=kinds[j]
		var x=735+j*step
		var w=step-4
		h.draw_rect(Rect2(x,671,w,121),Color("0b1119"))
		var k=[0,0,0,1,2,2,3][i]
		if art.current=="scroll" and art.painted_cards:
			var sheet=art.painted_cards
			var cell=sheet.get_size()/Vector2(4,2)
			h.draw_texture_rect_region(sheet,Rect2(x+1,672,w-2,66),Rect2(Vector2(i%4,i/4)*cell,cell).grow(-3))
		elif art.cards:
			var d=art.cards.get_width()/4.
			h.draw_texture_rect_region(art.cards,Rect2(x+2,674,w-4,64),Rect2((k+.5)*d-d*.38,art.cards.get_height()*.51,d*.76,d*.91))
		else:art.icon(h,[8,2,16,35,26,8,3][i],x+4,690,w-8)
		h.draw_rect(Rect2(x,671,w,121),h.brass,false,1)
		h.center(x+w*.5,741,["民兵","盾兵","枪兵","弓兵","轻骑","重骑","投石"][i],14,h.gold)
		h.center(x+w*.5,764,mix[i],13 if w<50 else 16)
		var e=s.economy
		var tip=s.corps.K[i]+"  "+str(mix[i])+" 人"
		if e.modern:tip+=" · 基础每千人 %d金 %d粮 · 全队本轮 %d金 %d粮"%[e.PAY[i],e.FOOD[i],e.wage(a.men,mix,e.rate(s,a),e.court.rate(s,a.side).military),e.ration(a,s)]
		h.explain(Rect2(x,671,w,121),tip)
