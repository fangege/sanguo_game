extends RefCounted
# Player orders run independently of the AI clock.
const STEP=.125
var active=false
var finishing=false
var player_time=0.0
var report_day=-1
var fast=false
var budget=0.
var remaining=0.
var until_day=0
var reports=[]
var cursor=-1
var summary=""
var start_count=0
func pending(s):
	return s.armies.values().filter(func(a):return a.side==s.player and s.points(a)>0 and not a.path and not a.voyage and not a.camp and not a.retreat and a.target<0)
func threats(s):
	var result=[]
	for a in s.armies.values():
		var p=a.get("objective",-1)
		if a.side!=s.player and p in s.cities and s.cities[p].side==s.player and p not in result:result.append(p)
	return result
func focus_at(g,p,id=-1):
	g.leave_map()
	g.hidden=false
	g.follow=false
	g.drag=null
	g.labels={}
	g.yaw=0.
	g.pitch=.78
	g.focus=g.sim.point(p)
	g.smooth=g.focus
	g.zoom=53.
	g.distance=g.zoom
	g.selected=[id] if id in g.sim.armies and g.sim.armies[id].side==g.sim.player else []
func next(g,first=false):
	var s=g.sim
	var units=pending(s)
	if not units:
		s.msg("各队已有安排，可结束回合")
		return
	var i=0
	if not first and g.selected:
		for k in units.size():
			if units[k].id==g.selected[0]:i=(k+1)%units.size()
	var a=units[i]
	focus_at(g,a.p,a.id)
	g.squad_page=int(s.armies.values().filter(func(b):return b.side==s.player).find(a)/6)
func review(g):
	if not reports:return
	cursor=(cursor+1)%reports.size()
	var r=reports[cursor]
	focus_at(g,r.p,r.id)
	g.sim.msg(r.note)
func start(g,repeat_days=false):
	var s=g.sim
	if active or s.event or s.state.ends or g.panel:return
	g.leave_map()
	g.hidden=false
	g.middle=false
	g.drag=null
	g.follow=false
	g.hud.buttons=[]
	if report_day!=s.state.day:
		reports=[]
		cursor=-1
	report_day=s.state.day
	active=true
	finishing=s.marching()
	until_day=s.state.day+(5 if repeat_days else 1)
	budget=0.
	remaining=s.cfg.initial.daySeconds-s.state.clock
	start_count=s.total(s.player)
	summary=""
	if auto_focus and g.selected and g.selected[0] in s.armies:
		var a=s.armies[g.selected[0]]
		if a.path or a.voyage:g.follow=true
func interrupt(g):
	var e=g.sim.event
	if active:until_day=g.sim.state.day+int(remaining>0.)
	focus_at(g,e.p,e.get("id",-1))
func remember(s):
	var e=s.event
	if not active and report_day!=s.state.day:
		reports=[]
		cursor=-1
		report_day=s.state.day
	var note=("胜 · " if e.win else "败 · ")+e.title+"    我军损失 %d    敌方损失 %d"%[e.lost,e.kill]
	reports.append({p=e.p,id=e.get("id",-1),note=note})
	s.bulletin(e.p,"战报",note,e.get("id",-1))
	s.msg(note)
func advance(g,dt):
	var s=g.sim
	if s.event or s.state.ends:return
	if not active:
		if not s.marching():
			player_time=0.
			return
		player_time+=minf(dt,.2)*3.
		while player_time>=STEP and s.marching():
			player_time-=STEP
			s.run(STEP,"player")
			if s.event:
				player_time=0.
				interrupt(g)
				return
		return
	budget+=minf(dt,.2)*(24. if fast else 5.)
	while active and not s.event:
		if finishing:
			if s.marching():
				if budget<STEP:return
				budget-=STEP
				s.run(STEP,"player")
				if s.event:
					budget=0.
					interrupt(g)
					return
				continue
			finishing=false
			g.follow=false
		if remaining<=0.000001 or s.state.ends:
			var todo=pending(s)
			var dangers=threats(s)
			var hungry=s.armies.values().filter(func(a):return a.side==s.player and a.grain<=ceili(a.men/120.)*2)
			if s.state.day<until_day and not todo and not hungry and not dangers and not s.state.ends and not reports:
				remaining=s.cfg.initial.daySeconds
				finishing=s.marching()
				continue
			active=false
			g.follow=false
			g.hud.buttons=[]
			summary="据点 %+d    战报 %d    受威胁 %d"%[s.total(s.player)-start_count,reports.size(),dangers.size()]
			if not s.state.ends and auto_focus:
				if dangers:focus_at(g,dangers[0]);s.msg(s.cities[dangers[0]].title+" 告急")
				elif hungry:focus_at(g,hungry[0].p,hungry[0].id);s.msg(hungry[0].names[0]+"部缺粮，请就近补给")
				elif todo:next(g,true)
				elif reports:review(g)
			return
		var delta=minf(remaining,STEP)
		if budget<delta:return
		budget-=delta
		remaining-=delta
		s.run(delta,"ai")
		if s.event:
			budget=0.
			interrupt(g)
			return

var auto_focus=true
var agenda=[]
var tab=0
func tasks(s):
	var rows=[]
	for p in threats(s):
		rows.append({category="告急",body=s.cities[p].title+" 正遭敌军进攻",p=p,id=-1})
	for a in s.armies.values():
		if a.side==s.player and a.grain<=ceili(a.men/120.)*2:
			rows.append({category="缺粮",body=a.names[0]+"部余粮 "+str(a.grain)+"，请就近补给",p=a.p,id=a.id})
	for a in pending(s):
		rows.append({category="待命",body=a.names[0]+"部   "+str(a.men)+" 兵，等待军令",p=a.p,id=a.id})
	for c in s.cities.values():
		if c.side!=s.player:continue
		if c.food<800 or c.order<45:
			rows.append({category="民生",body=c.title+"   粮 "+str(c.food)+"   治安 "+str(c.order),p=c.p,id=-1})
		if not c.gov:
			rows.append({category="空缺",body=c.title+"   缺太守，"+("可择优任命" if s.economy.best_officer(s,c) else "需派将入城"),p=c.p,id=-1})
	return rows
func open_agenda(g,section=0):
	g.hidden=false
	g.panel="军务"
	g.page=0
	tab=section
	if section==3:
		agenda=[]
		var s=g.sim
		for side in s.cfg.starts:
			if side==s.player or side in s.state.defeated:continue
			var count=0
			for a in s.armies.values():
				if a.side!=side or not a.has("objective"):continue
				var goal=s.cities[a.objective]
				var info="%s军  %s   %d 兵    %s → %s    余 %d 格"%[s.cfg.factions[side],a.names[0],a.men,s.cities[a.origin].title,goal.title,a.path.size()]
				agenda.append({category="来袭" if goal.side==s.player else "出征",body=info,p=a.p,id=a.id})
				count+=1
			if count==0:
				var why=s.state.get("ai_status",{}).get(side,"等待回合结算")
				if why in ["已出征","在外部队已达上限"]:why="已收兵，等待下次调度"
				agenda.append({category=s.cfg.factions[side]+"军",body=why,p=-1,id=-1})
		return
	agenda=tasks(g.sim) if section==0 else g.sim.state.get("bulletins",[]).filter(func(r):return (r.category=="内政")==(section==2))
func jump(g,i):
	if i<0 or i>=agenda.size():return
	var r=agenda[i]
	if r.p<0:return
	g.panel=""
	var a=g.sim.armies.get(r.id)
	var current=tab==0 and a and a.side==g.sim.player
	focus_at(g,a.p if current else r.p,r.id if current else -1)
	if tab==0 and r.category in ["空缺","民生"]:g.administration(r.p)
	else:g.sim.msg(r.body)
