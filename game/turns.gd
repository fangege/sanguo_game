extends RefCounted
# Planning never ticks the campaign. Combat interrupts the same fixed-step day.
const STEP=.125
var active=false
var fast=false
var budget=0.
var remaining=0.
var until_day=0
var reports=[]
var cursor=-1
var summary=""
var start_count=0
func pending(s):
	return s.armies.values().filter(func(a):return a.side==s.player and not a.path and not a.voyage and not a.camp and not a.retreat and a.target<0)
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
	reports=[]
	cursor=-1
	active=true
	until_day=s.state.day+(5 if repeat_days else 1)
	budget=0.
	remaining=s.cfg.initial.daySeconds-s.state.clock
	start_count=s.total(s.player)
	summary=""
	if g.selected and g.selected[0] in s.armies:
		var a=s.armies[g.selected[0]]
		if a.path or a.voyage:g.follow=true
func interrupt(g):
	var e=g.sim.event
	until_day=g.sim.state.day+int(remaining>0.)
	focus_at(g,e.p,e.get("id",-1))
func remember(s):
	var e=s.event
	var note=("胜 · " if e.win else "败 · ")+e.title+"    我军损失 %d    敌方损失 %d"%[e.lost,e.kill]
	reports.append({p=e.p,id=e.get("id",-1),note=note})
	s.msg(note)
func advance(g,dt):
	var s=g.sim
	if not active or s.event:return
	budget+=minf(dt,.2)*(24. if fast else 5.)
	while active and not s.event:
		if remaining<=0.000001 or s.state.ends:
			var todo=pending(s)
			var dangers=threats(s)
			if s.state.day<until_day and not todo and not dangers and not s.state.ends and not reports:
				remaining=s.cfg.initial.daySeconds
				continue
			active=false
			g.follow=false
			g.hud.buttons=[]
			summary="据点 %+d    战报 %d    受威胁 %d"%[s.total(s.player)-start_count,reports.size(),dangers.size()]
			if not s.state.ends:
				if todo:next(g,true)
				elif dangers:focus_at(g,dangers[0])
				elif reports:review(g)
			return
		var delta=minf(remaining,STEP)
		if budget<delta:return
		budget-=delta
		remaining-=delta
		s.run(delta)
		if s.event:
			budget=0.
			interrupt(g)
			return
