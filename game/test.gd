extends RefCounted
func run(g):
	var s=g.sim
	s.reset("wu")
	assert(s.cities.size()==74 and s.total("wu")==24 and s.total("shu")==17 and s.total("wei")==33)
	for i in s.cells.size():
		assert(s.nearest(g.hud.unchart(g.hud.chart(s.point(i))))==i)
	for c in s.cities.values():assert(s.graph.get_id_path(s.home(),c.p).size(),c.title)
	for f in s.map.walk.ferries:
		for i in 2:
			assert(s.ferry(s.by_id[f.ports[i]],s.by_id[f.ports[1-i]]).back()==s.by_id[f.ports[1-i]])
	assert(s.point(s.by_id.n8).y<s.point(s.by_id.jy).y)
	print("PASS geography ",s.cities.size()," sites ",s.cells.size()," cells")
	var c=s.cities[s.by_id.xk]
	var uid=s.dispatch(c,[c.pool.front()],1000,"普通步兵")
	assert(uid>=0)
	if not c.ships:s.port_action(c,"造船",[])
	assert(s.travel([uid],s.by_id.jp))
	for i in 200:
		s.run(.125,"player")
		if not s.points(s.armies[uid]):s.state.day+=1
		if s.event:break
	assert(s.event.get("landing",false))
	s.retreat()
	for i in 200:
		s.run(.125,"player")
		if not s.points(s.armies[uid]):s.state.day+=1
		if s.armies[uid].port<0:break
	assert(s.armies[uid].port<0 and s.armies[uid].p==c.p)
	print("PASS crossing and return")
