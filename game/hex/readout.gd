extends RefCounted
# All numbers come from the same target check and snapshot used for the order.
var threats=false
var expanded=false
const LIST=Rect2(1118,150,306,432)
const COUNT=Rect2(1307,82,123,63)
const DANGER=Rect2(8,544,103,39)
const SHAKE=Rect2(1307,153,123,38)
const ORDER=Rect2(8,590,103,39)
const ACTIVE=Color("8bedd0")
const WARM=Color("ffd390")
const DIM=Color("a7b1b9")

func blocks(pos):
	return SHAKE.has_point(pos) or COUNT.has_point(pos) or DANGER.has_point(pos) or ORDER.has_point(pos) or (expanded and LIST.has_point(pos))

func pending(b):
	var n=Vector2i.ZERO
	for u in b.units.values():
		if u.s==0 and b.active(u):
			if u.k<7:n.x+=1
			elif u.k==7:n.y+=1
	return n

func comparison(b,u,p,row):
	if u.k>=8 or not row or row[0]!="攻击":return {}
	var v=b.units[b.occupant(p)]
	var a=u.hp if u.k==7 else b.army.count[u.id]
	var z=b.army.count[v.id]
	var tags=[]
	if b.breaks(v,row[1]):tags.append("将溃退")
	var ally=b.joint_officer(u,row[0])
	if ally:tags.append(ally.title+"合击")
	var k=b.attack_type(u,p)
	if k==7 and b.weapon(u,p)=="射箭":k=3
	if k<7:
		var rate=b.Army.MATCH[k][v.k]-100
		if rate:tags.append("兵种%+d%%"%rate)
	if b.land[p] in ["树林","丘陵"]:tags.append(b.land[p]+"−20%")
	if v.guard:tags.append("驻防−28%")
	if k==3 and b.bow_cover(u,p):tags.append("城防−%d%%"%b.bow_cover(u,p))
	if u.k in [4,5] and u.moved:tags.append("冲锋+20%")
	if b.command_bonus(u):tags.append("指挥攻+%.1f%%"%b.command_bonus(u))
	if u.k<7 and b.Lead.percent(u.resolve):tags.append("士气%+d%%"%b.Lead.percent(u.resolve))
	if b.Lead.percent(v.resolve):tags.append("敌气%+d%%"%b.Lead.percent(v.resolve))
	if b.aura(v):tags.append("敌将防+%.1f%%"%b.aura(v))
	return {a=a,z=z,loss=row[2],hit=row[1],names=[u.title,v.title],tags=tags,hero=u.k==7}

# Current positions only. Do not speculate on AI movement, skills or next-turn buffs.
func danger(b):
	var cells={}
	for v in b.units.values():
		if v.s!=1:continue
		var reach=b.radius(v) if v.k!=7 else b.RANGE[7]
		for p in b.land:
			var d=b.dist(v.p,p)
			if d<1 or d>reach or b.land[p] in ["山峰","护城河"]:continue
			if d>1 and v.k in [3,7,8] and not b.clear_shot(v.p,p):continue
			if b.screened(v.p,p) and not b.bow_cover(v,p):continue
			if b.protected_site(p,v.s) and v.k in [3,7] and not b.bow_cover(v,p):continue
			cells[p]=true
	if b.tower_ready() and b.army.attacker==0:
		for p in b.land:
			if b.dist(p,b.tower)<=b.tower_range() and b.clear_shot(b.tower,p):cells[p]=true
	return cells

func terrain(h,ui,hover):
	var b=ui.b
	if threats:
		for p in danger(b):
			h.draw_colored_polygon(ui.shape(p,46.),Color("db383a38"))
			ui.outline(h,p,45,Color("ff9e7ba0"),1.3)
	if not b.urban():return
	for p in b.forts:
		if b.wall_hp(p)==0:
			ui.outline(h,p,45,ACTIVE,3.)
			continue
		if p==b.gate:ui.outline(h,p,45,WARM,2.2)
		if b.army.attacker==1 and ui.selected in b.units:
			var u=b.units[ui.selected]
			if u.k in b.WALL_TROOPS and p in ui.area and p!=u.p:
				ui.outline(h,p,44,ACTIVE,3.)
	if b.access_open():ui.outline(h,b.city,45,ACTIVE,3.)

func siege_text(b):
	if not b.urban():return ""
	var gaps=b.forts.values().count(0)
	var status="城门 %d/%d  ·  缺口 %d"%[b.wall_hp(b.gate),b.wall_max[b.gate],gaps]
	if b.tower!=b.VOID:status+="  ·  "+("弩塔 %d 格"%b.tower_range() if b.tower_ready() else "弩塔停火")
	return status

func orders(h,ui,state):
	var b=ui.b
	var s=ui.style
	if b.winner>=0 or ui.confirm:return
	var n=pending(b)
	s.plaque(h,COUNT,s.backing,ACTIVE if expanded else s.GOLD,6.)
	var status="%d 队 · %d 将"%[n.x,n.y] if b.phase==0 else "敌方行动中"
	h.center(1368,88,("待令" if b.phase==0 else "军列")+("  −" if expanded else "  +"),16,s.GOLD)
	h.center(1368,114,status,16,s.LIGHT)
	h.buttons.append([COUNT,"军列"])
	if not expanded:
		s.plaque(h,SHAKE,s.backing,s.GOLD,5.)
		h.center(1368,160,"震动 "+("开" if ui.scene.motion.shake else "关")+" J",16,s.LIGHT)
		h.buttons.append([SHAKE,"震动"])
	for r in [DANGER,ORDER]:
		var threat=r==DANGER
		var active=threats if threat else expanded
		s.plaque(h,r,Color("853a32") if active else s.backing,s.GOLD,6.)
		h.center(60,r.position.y+8,"射界 T" if threat else "军列 L",16,s.LIGHT)
		h.buttons.append([r,"射界" if threat else "军列"])
	if threats:
		s.plaque(h,Rect2(8,637,237,34),s.backing,WARM,5.)
		h.center(126,643,"敌军原地普攻范围 · 不含移动",14,WARM)
	if b.urban():
		s.plaque(h,Rect2(128,84,334,62),s.backing,s.GOLD,6.)
		var goal="守住主城" if b.army.attacker else ("近战进占主城" if b.access_open() else "登墙或破门" if b.ladder.present else "先破门或破墙")
		if not b.army.attacker and not b.access_open() and b.unled(1):goal="守将已退 · 登城或破墙" if b.ladder.present else "守将已退 · 仍须破墙"
		h.text(142,90,goal+"  ·  含本轮余 %d 轮"%[b.limit-b.turn+1],17,s.LIGHT,310)
		h.text(142,117,siege_text(b),15,WARM,310)
	if not expanded:return
	var rows=[]
	for u in b.units.values():
		if u.s==0 and u.k<=7:rows.append(u)
	s.plaque(h,Rect2(LIST.position,Vector2(306,31+rows.size()*36)),s.backing,s.GOLD,7.)
	h.text(1135,156,"我方军列       兵力 / 生命        状态",15,s.GOLD,276)
	for i in rows.size():
		var u=rows[i]
		var r=Rect2(1126,181+i*36,290,34)
		var title="驻防" if u.guard else "已行动" if u.done else "已移动" if u.moved else "待令"
		if b.phase!=0:title="驻防" if u.guard else "待机"
		var color=DIM if not b.active(u) else WARM if u.moved else ACTIVE
		if u.id==ui.selected or r.has_point(ui.pointer):h.draw_rect(r,Color("29545c"))
		h.draw_circle(r.position+Vector2(11,17),4,color)
		h.text(1149,r.position.y+5,u.title,16,s.LIGHT,109)
		h.text(1260,r.position.y+5,str(u.hp if u.k==7 else b.army.count[u.id]),16,s.LIGHT,70)
		h.text(1345,r.position.y+5,title,16,color,68)
		if state.ready:h.buttons.append([r,"列队/"+str(u.id)])

func forecast(h,ui,state):
	var s=ui.style
	var f=state.duel
	for i in 2:
		var x=854+222*i
		var count=f.a if i==0 else f.z
		var loss=f.loss if i==0 else f.hit
		var tint=s.BRIGHT[i]
		h.draw_rect(Rect2(x,741,215,65),Color(s.side_ink[i],.54))
		var label="敌·" if i else "我·"
		var change="−%d"%loss if loss else "无反击"
		h.text(x+7,744,label+f.names[i]+(" 生命" if not i and f.hero else ""),15,tint,136)
		h.text(x+146,744,change,15,WARM,68)
		h.text(x+7,765,"%d → %d"%[count,count-loss],18,s.LIGHT,143)
		if loss:h.text(x+150,769,"%.1f%%"%(100.*loss/count),14,WARM,64)
		h.draw_rect(Rect2(x+8,797,199,4),Color("843e31"))
		h.draw_rect(Rect2(x+8,797,199.*(count-loss)/maxi(count,1),4),tint)
	var tags=f.tags.duplicate()
	if f.hit==f.z:tags.push_front("可击溃")
	elif f.loss:tags.push_front("敌军反击")
	if tags:
		var lines=["  ·  ".join(tags.slice(0,3))]
		for start in range(3,tags.size(),3):lines.append("  ·  ".join(tags.slice(start,start+3)))
		var y=731-lines.size()*27-6
		s.plaque(h,Rect2(854,y,437,734-y),s.backing,s.GOLD,5.)
		for i in lines.size():h.center(1073,y+4+i*27,lines[i],16,WARM)
