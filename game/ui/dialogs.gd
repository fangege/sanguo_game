extends RefCounted

func handle_input(g,e):
	var siege=g.panel=="围城就绪"
	if siege or g.sim.event.get("kind")=="宣战":
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
			if siege:g.action("继续围困")
			else:g.action("知悉" if g.sim.event.incoming else "取消进攻")
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			for btn in g.hud.buttons:
				if btn[0].has_point(g.mouse):g.action(btn[1]);break
		return true
	return false

func handle_action(g,key):
	if g.panel=="围城就绪":
		if key not in ["立即攻城","继续围困"]:return true
		var s=g.sim
		var id=g.turns.siege_id
		g.hud.buttons=[]
		g.panel=""
		g.turns.siege_id=-1
		if id in s.war.notices(s):
			var a=s.armies[id]
			a.erase("siege_notice")
			var c=s.cities[a.block]
			s.bulletin(c.p,"围城","%s部围攻%s，准备完成，%s"%[a.names[0],c.title,key],id)
			if key=="立即攻城":s.war.launch(s,a)
			else:s.msg("继续围困"+c.title+"，可随时选择攻城")
		g.turns.offer_siege(g)
		g.hud.queue_redraw()
		return true
	if g.sim.event.get("kind")=="宣战":
		if key in (["知悉"] if g.sim.event.incoming else ["确认宣战","取消进攻"]):
			g.hud.buttons=[]
			g.sim.answer_conflict(key=="确认宣战")
			g.hud.queue_redraw()
		return true
	return false

func draw(h,e,loc):
	var side=h.s.side_name(e.side)
	h.draw_rect(Rect2(0,0,1440,810),Color(0,0,0,.52))
	h.box(398,262,644,286,h.ink,h.gold)
	h.box(405,269,630,272,h.ink,h.brass)
	h.center(720,293,"敌方宣战" if e.incoming else "确认开战",28,h.gold)
	h.center(720,350,side+" 已向我方宣战" if e.incoming else "确定向 "+side+" 宣战吗？",24,h.white)
	h.center(720,399,"交战地点  ·  "+loc if e.incoming else "进攻 "+(e.goal if e.goal else loc)+" 将使双方进入交战状态",18,h.amber)
	if e.incoming:h.button(614,464,212,"知道了","知悉",h.jade,true,48)
	else:
		h.button(478,464,222,"取消进攻  Esc","取消进攻",h.pale,true,48)
		h.button(740,464,222,"确认宣战","确认宣战",h.red,true,48)

func draw_siege(h):
	var s=h.s
	var id=h.g.turns.siege_id
	var ids=s.war.notices(s)
	h.draw_rect(Rect2(0,0,1440,810),Color(0,0,0,.55))
	h.box(384,224,672,362,h.ink,h.gold)
	h.box(391,231,658,348,h.ink,h.brass)
	if id not in ids:
		h.center(720,320,"围城情况已变化",24,h.white)
		h.button(610,455,220,"返回地图","继续围困",h.pale,true,48)
		return
	var a=s.armies[id]
	var c=s.cities[a.block]
	h.center(720,252,c.title+"  ·  已可攻城",30,h.gold)
	h.center(720,304,"%s部已完成 %d 回合围城准备"%[a.names[0],a.need],22,h.white)
	h.center(720,349,"我军 %d 人    守军 %d 人    城防 %d"%[a.men,s.muster.strength_at(s,c),c.wall],19,h.white)
	h.center(720,386,s.war.supply(s,a,c),19,h.amber)
	h.center(720,431,"继续围困不会结束本回合"+("    ·    另有 %d 处可攻城"%(ids.size()-1) if ids.size()>1 else ""),17,h.pale)
	h.button(468,496,232,"继续围困  Esc","继续围困",h.pale,true,50)
	h.button(740,496,232,"立即攻城","立即攻城",h.red,true,50)
