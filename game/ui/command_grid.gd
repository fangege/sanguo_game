extends RefCounted

# Caption, public action, sprite, optional reason for disabling.
func commands(h,city):
	var g=h.g
	var s=h.s
	var a=s.armies.get(g.selected[0]) if g.selected else null
	var cancel=["取消","取消选择",11]
	var list=["队伍","部队列表",16]
	var atlas=["版图","势力地图",20]
	var home=["本营","本营",4]
	var book=["武将","己方武将",8]
	var advice=["军务","军务",9]
	var front=["前线","前线",10]
	var peace=["外交","外交",19]
	var focus=["定位","居中",34]
	if city in s.cities:
		var c=s.cities[city]
		var own=c.side==s.player
		var detail=["详情","城令/详情",9]
		var talk=["外交","交涉/"+c.side,19]
		if not own:
			return [detail,["驻军","城令/驻队",14],["武将","城令/驻将",8],focus,talk,atlas,["敌情","敌情",18],["军报","军报",30],list,["城池","全国城池",4],["全图","全图",34],cancel]
		if s.war.current(s,c):
			return [["出击","出城迎敌",3,"城内无驻军" if not c.guard else "本回合已出击" if c.get("sortie_day",-1)==s.state.day else ""],["坚守","结束回合",2],["调配","城令/调配",13],detail,list,advice,front,peace,book,atlas,focus,cancel]
		var ready=c.pool.any(func(n):return s.heroes[n].injury<=0)
		var squads=s.my_units(city)
		return [["出征","城令/出征",12,"" if ready else "须有健康驻将"],["调配","城令/调配",13,"" if squads else "先让己方部队入驻本城"],["驻军","城令/驻队",14],["武将","城令/驻将",8],["太守","城令/太守",15],["预备兵","城令/预备兵",16],["俘虏","城令/俘虏",17,"" if c.captives else "本城没有俘虏"],["造船","城令/造船",6,"" if c.type=="port" and s.destinations(city) else "仅有航线的港口可以造船"],detail,atlas,focus,cancel]
	if a:
		var raiding=s.raid.active(s,a)
		var raid=["停掠" if raiding else "劫掠","劫掠",25,"" if raiding or s.points(a)>0 else "本轮行动力已用完"] if g.selected.size()==1 and s.raid.seat(s,a)>=0 else list
		if a.has("block"):
			return [["继续","继续围城",32],["攻城","强攻",3,"自动破墙中" if a.get("wall_phase",false) else "还需围城 %d 回合"%s.war.remaining(a) if s.war.remaining(a)>0 else ""],["撤围","解围撤军",1],["补粮","补给",25],raid,advice,front,peace,book,atlas,focus,cancel]
		var transfer=g.selected.size()==1 and g.transfer.allowed(s,a.id)
		var lock="" if g.selected.any(func(i):return i in s.armies and s.armies[i].port<0 and not s.armies[i].retreat) else "本队正在水上或撤退中"
		return [["移动","指令/移动",0],["停止","停止",1,lock],["卸粮","卸粮/"+str(a.id),25,g.transfer.unload_reason(s,a)] if transfer else ["驻扎","驻扎",2,lock],["攻击","指令/攻击",3],["入城","入城",4,lock],["跟随","指令/跟随",5],["调配","调配/"+str(a.id),13] if transfer else ["补粮","补给",25],["互调","互调/"+str(a.id),13] if g.selected.size()==1 and g.exchange.rules.partners(s,a.id) else front,["武将","画像/"+a.names[0],8],raid,focus,cancel]
	return [["待命","待命队",22,"" if g.turns.pending(s) else "没有待命部队"],list,["城池","郡府",4],book,advice,["军报","军报",30],peace,atlas,home,["全图","全图",34],["连行","连行",13],["结束","结束回合",32]]

func draw(h,city):
	var slots=commands(h,city)
	for i in slots.size():
		var cmd=slots[i]
		var active=cmd.size()<4 or cmd[3]==""
		var x=1099+i%4*83
		var y=662+int(i/4)*47
		var r=Rect2(x,y,79,44)
		var key=cmd[1]
		var hot=h.control(r,key,active)
		var picked=key=="指令/"+h.menu.target
		var down=active and r.has_point(h.g.mouse) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if hot or picked:h.Art.keycap(h,r,false,picked,active,hot)
		else:
			if i%4:h.draw_line(Vector2(x-2,y+8),Vector2(x-2,y+37),h.hair)
			if i>3:h.draw_line(Vector2(x+4,y-2),Vector2(x+75,y-2),h.hair)
		var offset=2 if down else 0
		h.Art.coin(h,x+20,y+22+offset,17)
		h.menu.art.icon(h,cmd[2],x+8,y+10+offset,24)
		var fs=13 if cmd[0].length()>2 else 16
		h.center(x+56,y+11+offset,cmd[0],fs,h.gold if hot or picked else h.white)
		if not active:
			h.draw_rect(r,Color("0d1d2aad"))
			h.explain(r,cmd[3])
		elif key.begins_with("卸粮/"):h.explain(r,"把本队随军粮卸入驻地粮仓，可选数量")
		elif key=="劫掠":h.explain(r,"停止劫掠，已消耗的行动力不返还" if h.s.raid.active(h.s,h.s.armies[h.g.selected[0]]) else "耗尽本轮行动力，按人数劫掠当地收成的一半，防御 −20%")
		elif key=="继续围城":h.explain(r,"结束本回合。攻粮耗尽时，准备未满则撤围，已满则攻城")
		elif cmd[0]=="坚守":h.explain(r,"保持当前部署并结束本回合")
		elif key=="强攻":h.explain(r,"准备已完成。可主动攻城或继续围困，攻粮耗尽时必须攻城")
		elif key=="出城迎敌":h.explain(r,"出城野战，无城防加成。守粮耗尽时必须出击")
		elif key.begins_with("指令/"):h.explain(r,"点击后左键选取目标，Esc 取消。也可直接右键下令")
		elif key=="居中":h.explain(r,"将镜头移到当前对象")
		elif key=="取消选择":h.explain(r,"收起城市信息或取消队伍选择")
		elif key.begins_with("城令/"):h.explain(r,{"太守":"选驻将任命，选现任太守撤任","调配":"选择驻城队伍调配兵将","造船":"打开港口详情，在城内确认造船"}.get(cmd[0],"查看本城"+cmd[0]))
