extends Node3D
const Form=preload("res://game/sculpt.gd")
var swimmers=[]
var sprays=[]
var whale=false
var phase=0.
var origin
var models={}

# Search offshore of known sea routes. Keep all swimming inside a clear disk.
static func plan(w):
	var result={}
	var used=[]
	var s=w.sim
	var lanes=s.map.walk.sea_lanes
	var paths=[]
	for lane in lanes:
		for xy in lane:paths.append(w.project_map(s.point(s.idx(xy))))
	var count=0
	for lane in lanes:
		for j in range(1,lane.size(),3):
			var p=s.point(s.idx(lane[j]))
			for k in 12:
				var pos=p+Vector2.from_angle(k*2.4+j)*22.
				if pos.x<15 or pos.x>(s.w-1)*s.STEP-12 or pos.y<15 or pos.y>(s.h-1)*s.DZ-12:continue
				var v=w.project_map(pos)
				if used.any(func(other):return v.distance_to(other)<39.):continue
				if paths.any(func(other):return v.distance_to(other)<18.):continue
				if not clear_water(w,v):continue
				var key=w.chunk(pos)
				if not result.has(key):result[key]=[]
				result[key].append([v,count%4==2])
				used.append(v)
				count+=1
				break
	return result

static func clear_water(w,v):
	for i in w.landings:
		var dock=w.landings[i]
		if Geometry2D.get_closest_point_to_segment(v,dock.base,dock.tip).distance_to(v)<16.:return false
	for z in range(-12,13,3):
		for x in range(-12,13,3):
			var p=w.logical_map(v+Vector2(x,z))
			if w.ground(p)>-.16 or w.sim.cells[w.sim.nearest(p)]!="~":return false
	return true

func shape(kind):
	var q=Form.new()
	var blue="385366" if whale else "3e8b9b"
	if kind=="mist":
		q.loft([[-.1,.03,.03],[0,.085,.085],[.14,.016,.016]],"c1edf1",5)
	elif kind=="body":
		q.frame=Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3.ZERO)
		q.loft([[-1.85,.21,.17],[-1.,.61,.53],[.37,.92,.75],[1.33,.84,.68],[1.9,.51,.46],[2.12,.14,.12]],blue,12)
		q.frame=Transform3D.IDENTITY
		q.bar(Vector3(0,.39,-.63),Vector3(0,1.08,-1.03),.31,blue,.03)
		for d in [-1,1]:
			q.bar(Vector3(.56*d,0,.68),Vector3(1.54*d,-.13,-.31),.28,blue,.043)
			q.bar(Vector3(.74*d,.21,1.09),Vector3(.8*d,.21,1.09),.078,"142d3c")
			q.bar(Vector3(.41*d,.49,-.69),Vector3(.56*d,.55,.44),.038,"85bdc1")
	else:
		q.bar(Vector3.ZERO,Vector3(0,0,-1.24),.23,blue,.16)
		for d in [-1,1]:
			var end=Vector3(d*1.21,.17,-1.69) if whale else Vector3(0,d*.81,-1.83)
			q.bar(Vector3(0,0,-1.12),end,.285,blue,.025)
	return q.mesh()

func part(parent,kind):
	if not models.has(kind):models[kind]=shape(kind)
	var node=MeshInstance3D.new()
	node.mesh=models[kind]
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end=215.
	parent.add_child(node)
	return node

func setup(point,big,still):
	whale=big
	position=Vector3(point.x,0,point.y)
	phase=point.x*.61+point.y
	for i in (1 if whale else 10):
		var body=part(self,"body")
		body.scale=Vector3.ONE*(1.39 if whale else .29+.046*(i%3))
		var tail=part(body,"tail")
		tail.position.z=-1.76
		swimmers.append([body,tail])
	if whale and not still:
		for j in 17:sprays.append(part(self,"mist"))
	swim(0.,still)
	set_process(not still)

var elapsed=0.
func _process(dt):
	elapsed+=dt
	var camera=get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_squared_to(global_position)>51000.:return
	swim(elapsed,false)

func swim(t,still):
	var a=phase+t*(.21 if whale else .45)
	var cycle=fposmod(t+phase,11.)
	var depth=0. if still else smoothstep(5.,7.,cycle)*(1.-smoothstep(8.,10.6,cycle))
	for i in swimmers.size():
		var pair=swimmers[i]
		var f=a-(i%4)*.43
		var r=5.1 if whale else 3.8+floori(i/4.)*1.64+.24*sin(t*2.+i)
		var y=-.13-1.94*depth if whale else -.071+.046*sin(i+4.*t)
		pair[0].position=Vector3(r*sin(f),y,r*cos(f))
		pair[0].rotation.y=f+PI*.5
		if whale:
			pair[0].rotation.x=.07*sin(t*1.4)+.26*sin((cycle-5.)*1.48)*depth
			pair[1].rotation.x=.34*sin(t*2.4+phase)
		else:pair[1].rotation.y=.52*sin(t*8.+i)
	for j in sprays.size():
		var drop=sprays[j]
		var u=(cycle-2.-j*.019)/1.07
		drop.visible=u>0. and u<1.
		if not drop.visible:continue
		var body=swimmers[0][0]
		drop.position=body.position+body.basis*Vector3(0,.65,.82)+Vector3(cos(j*2.4)*u,4.*u*(1.-u)*(2.+j%3*.46),sin(j*2.4)*u)
