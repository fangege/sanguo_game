extends RefCounted

func handle_input(g,e):
	if g.sim.event.get("kind")=="宣战":
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
			g.action("知悉" if g.sim.event.incoming else "取消进攻")
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			for btn in g.hud.buttons:
				if btn[0].has_point(g.mouse):g.action(btn[1]);break
		return true
	return false

func handle_action(g,key):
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
