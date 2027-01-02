extends RefCounted

func camera(g, dt):
	g.selected=g.selected.filter(func(i):return i in g.sim.armies)
	if g.follow and g.selected:g.focus=g.location(g.sim.armies[g.selected[0]])
	g.focus=g.focus.clamp(Vector2(-1,-1),Vector2(g.sim.w*18-9,(g.sim.h-1)*g.sim.DZ))
	g.smooth=g.smooth.lerp(g.focus,1-exp(-dt*9))
	g.distance=lerpf(g.distance,g.zoom,1-exp(-dt*11))
	var lift=2.
	if g.distance<32 and g.selected and not g.hidden and not g.mobile.enabled:
		var a=g.sim.armies[g.selected[0]]
		if not g.sim.stationed(a):
			var proximity=1.-smoothstep(0.,5.,g.smooth.distance_to(g.location(a)))
			lift-=.83*proximity*(1.-smoothstep(14.,32.,g.distance))
	var p=g.world.at(g.smooth)+Vector3.UP*lift
	g.cam.position=p+Vector3(sin(g.yaw)*cos(g.pitch),sin(g.pitch),cos(g.yaw)*cos(g.pitch))*g.distance
	# Keep close views above the hillside behind the focus. Do not change
	# the player's saved zoom, heading or pitch.
	var eye=g.cam.position
	var rise=0.
	for j in range(1,9):
		var t=j/8.
		var q=p.lerp(eye,t)
		var floor_y=g.world.surface(g.world.logical_map(Vector2(q.x,q.z)))
		rise=maxf(rise,(floor_y+1.3*t-q.y)/t)
	g.cam.position.y+=rise
	g.cam.look_at(p)

func screen(g, v):
	if g.cam.is_position_behind(v):return Vector2(-1000,-1000)
	return g.cam.unproject_position(v)

func leave_map(g):
	if g.before_map.is_empty():return
	g.focus=g.before_map.focus
	g.zoom=g.before_map.zoom
	g.yaw=g.before_map.yaw
	g.pitch=g.before_map.pitch
	g.follow=g.before_map.tracked>=0 and not g.selected.is_empty() and g.selected[0]==g.before_map.tracked and g.selected[0] in g.sim.armies
	g.before_map={}

func toggle_map(g):
	if not g.before_map.is_empty():
		g.leave_map()
		return
	g.hidden=false
	g.drag=null
	g.hud.national=false
	g.before_map={focus=g.focus,zoom=g.zoom,yaw=g.yaw,pitch=g.pitch,tracked=g.selected[0] if g.follow and g.selected else -1}
	g.focus=Vector2(184,135)
	g.zoom=422
	g.yaw=0
	g.pitch=1.5
	g.follow=false

func zoom_in(g, factor):
	if g.before_map:
		if factor<1:g.leave_map()
		return
	# A squad sharing a city tile is drawn beside its walls. Zoom on the
	# displayed position only if the player has not panned away.
	if factor<1 and g.zoom*factor<64 and g.selected and not g.panel and not g.hidden:
		var a=g.sim.armies.get(g.selected[0])
		if a and not g.sim.stationed(a) and g.focus.distance_to(a.pos)<2.:
			g.focus=g.location(a)
	g.zoom=clampf(g.zoom*factor,g.MIN_ZOOM,g.MAX_ZOOM)

func slide(g, v):
	g.follow=false
	g.focus=g.world.logical_map(g.world.project_map(g.focus)+v.rotated(-g.yaw))

func edge_direction(g, pos:Vector2,size:Vector2)->Vector2:
	if not Rect2(Vector2.ZERO,size).has_point(pos):return Vector2.ZERO
	var edge=clampf(minf(size.x,size.y)*.021,12.,30.)
	var gap=size-Vector2.ONE-pos
	var x=clampf(1.-gap.x/edge,0.,1.)-clampf(1.-pos.x/edge,0.,1.)
	var y=clampf(1.-gap.y/edge,0.,1.)-clampf(1.-pos.y/edge,0.,1.)
	return Vector2(x,y).limit_length()

func pan_camera(g, dt,keys,edge):
	if g.panel or g.sim.event or g.sim.state.ends or g.turns.active or g.before_map or g.middle or g.demo>=0 or g.drag!=null:return
	var v=(keys+edge).limit_length()
	if v.length_squared()>0:g.slide(v*g.distance*.79*minf(dt,.1))
