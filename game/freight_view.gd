extends RefCounted
const Shape=preload("res://game/sculpt.gd")
var fleet={}
var coach

# One shared mesh for the cart, lashings, draught horse and cargo.
func wagon():
	if coach:return coach
	var q=Shape.new()
	var oak="633821"
	var trim="dbaf61"
	var hide="9d4d28"
	var strap="38221d"
	q.block(Vector3(0,.84,-1.34),Vector3(2,.22,2.7),oak)
	for side in [-1,1]:
		for i in 3:q.block(Vector3(.93*side,1.+i*.23,-1.34),Vector3(.14,.20,2.72),"ab6032")
		for i in 3:q.block(Vector3(side,1.24,-2.61+i*1.25),Vector3(.15,.94,.13),oak)
		q.bar(Vector3(side*.85,.81,-.44),Vector3(.57*side,1.18,1.88),.082,oak)
		var center=Vector3(side*1.13,.77,-1.29)
		for i in 16:
			var a=Vector3(0,sin(i*PI/8.),cos(i*PI/8.))*.69
			var b=Vector3(0,sin((i+1)*PI/8.),cos((i+1)*PI/8.))*.69
			q.bar(center+a,center+b,.089,strap)
			if i%2==0:q.bar(center,center+a,.046,trim)
		q.bar(center-Vector3.RIGHT*.17,center+Vector3.RIGHT*.17,.15,trim)
		for z in [-2.57,-.09]:q.block(Vector3(0,1.24,z),Vector3(1.86,.58,.13),oak)
		for i in 3:
			var pos=Vector3(side*.415,1.53,-2.08+i*.72)
			q.bar(pos,pos+Vector3.UP*.62,.44,"e1bd7b" if i%2 else "b18a51",.35,9)
			q.bar(pos+Vector3.UP*.61,pos+Vector3.UP*.77,.085,trim,.16)
		q.bar(Vector3(side*.43,1.43,-2.71),Vector3(side*.43,2.24,-2.31),.041,strap)
		q.bar(Vector3(side*.43,2.24,-2.31),Vector3(side*.43,2.24,-.35),.041,strap)
		q.bar(Vector3(side*.43,2.24,-.35),Vector3(side*.43,1.43,.04),.041,strap)
	q.bar(Vector3(-.84,.85,-2.48),Vector3(-.84,3.17,-2.48),.047,oak)
	q.block(Vector3(-.84,2.86,-2.93),Vector3(.05,.51,.89),"b13820")
	q.block(Vector3(-.84,2.68,-2.93),Vector3(.06,.053,.91),trim)
	q.frame=Transform3D(Basis.IDENTITY,Vector3(0,0,1.35))
	q.loft([[.92,.26,.68],[1.16,.45,.97],[1.62,.38,.9],[1.78,.22,.68]],hide,12)
	q.bar(Vector3(0,1.38,.49),Vector3(0,2.26,1.06),.41,hide,.235,10)
	q.bar(Vector3(0,2.28,1.),Vector3(0,1.98,1.57),.277,hide,.16,10)
	q.bar(Vector3(0,2.,1.53),Vector3(0,1.94,1.67),.17,strap,.136)
	q.bar(Vector3(0,1.65,.23),Vector3(0,2.47,.97),.145,strap,.093)
	q.bar(Vector3(0,1.53,-.82),Vector3(.07,.52,-1.14),.148,strap,.05)
	q.bar(Vector3(0,1.32,.37),Vector3(0,1.32,.53),.493,oak,.49,12)
	for side in [-1,1]:
		q.bar(Vector3(side*.14,2.38,1.),Vector3(side*.19,2.68,1.05),.091,hide,.014)
		q.bar(Vector3(side*.236,2.26,1.18),Vector3(side*.26,2.26,1.19),.047,"211719")
		q.bar(Vector3(side*.25,2.16,1.33),Vector3(side*.5,1.25,.27),.032,trim)
		for j in [-1,1]:
			var hip=Vector3(.25*side,1.22,j*.66)
			var knee=Vector3(.25*side,.61,j*.69+.13*side*j)
			var foot=Vector3(.25*side,.12,j*.68+.21*side*j)
			q.bar(hip,knee,.16,hide,.095)
			q.bar(knee,foot,.095,hide,.065)
			q.bar(foot,foot-Vector3.UP*.10,.104,strap,.124)
	coach=q.mesh()
	return coach

func spawn(w,sea):
	if sea:
		var ship=w.life.ships[0].duplicate()
		var q=Shape.new()
		for i in 3:q.block(Vector3(0,.72,.83+i*.42),Vector3(1.1,.42,.39),"c79243")
		q.add(ship)
		return ship
	var cart=MeshInstance3D.new()
	cart.mesh=wagon()
	return cart

func update(w,time):
	var s=w.sim
	var active={}
	var offsets={}
	for t in s.state.convoys:
		if t.side!=s.player and not s.sight.seen(t.p):continue
		active[t.id]=true
		var sea=t.node>=s.freight.SEA
		var n=fleet.get(t.id)
		if not is_instance_valid(n) or n.get_meta("water")!=sea:
			if is_instance_valid(n):n.free()
			n=spawn(w,sea)
			n.set_meta("water",sea)
			fleet[t.id]=n
			w.moving.add_child(n)
		var pos=s.point(t.p)
		var offset=offsets.get(t.node,0)
		offsets[t.node]=offset+1
		if t.p in s.cities and not sea:pos+=Vector2(5.2,3.9)
		if offset:pos+=Vector2.from_angle(offset*2.4)*3.8
		if t.get("progress",0)>0 and t.path:
			pos=pos.lerp(s.point(t.path[0]%s.freight.SEA),float(t.progress)/s.freight.duration(t))
		var heading=t.heading
		if t.path: 
			var dir=s.point(t.path[0]%s.freight.SEA)-s.point(t.p)
			heading=atan2(dir.x,dir.y)
		n.rotation.y=heading
		var at=w.at(pos)
		if sea:at.y=w.level(pos)+.34+.065*sin(time*2.1+t.id)
		n.position=at
		n.scale=Vector3.ONE*clampf(w.get_parent().distance/60.,1.,1.5)
	for id in fleet.keys():
		if id not in active:
			if is_instance_valid(fleet[id]):fleet[id].free()
			fleet.erase(id)

func tags(h):
	var g=h.g
	if g.turns.active or g.panel or g.sim.event or g.hud.menu.opened:return
	var cart=g.carts.active(g)
	if cart:g.carts.trace(h,cart)
	var anchors=[]
	for t in g.sim.state.convoys:
		var n=fleet.get(t.id)
		if not is_instance_valid(n):continue
		if t.side!=g.sim.player and not g.sim.sight.seen(t.p):continue
		var v=g.screen(n.position+Vector3.UP*4.6)
		if v.y<85 or v.y>632 or v.x<36 or v.x>1400:continue
		var area=Rect2(v.x-34,v.y-15,68,28)
		for j in 8:
			if not anchors.any(func(r):return r.intersects(area)):break
			v.y+=31 if v.y<570 else -93
			area.position.y=v.y-15
		anchors.append(area)
		if t.side!=g.sim.player:
			var faction=g.sim.side_name(t.side)
			h.box(area.position.x,area.position.y,68,28,Color("112736ec"),h.team(t.side))
			h.center(v.x,v.y-12,faction.left(2)+"·运",15,h.white)
			h.explain(area,faction+"运输队")
			continue
		h.box(area.position.x,area.position.y,68,28,Color("1a6656") if is_same(cart,t) else Color("112736ec"),h.gold if is_same(cart,t) else h.amber)
		h.center(v.x,v.y-12,"运 %03d"%t.id,15,h.gold)
		h.buttons.push_front([area,"选运/"+str(t.id)])
		h.explain(area,t.status+"  ·  "+g.sim.freight.label(t.cargo))

