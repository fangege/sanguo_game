extends "res://game/battle/warfield.gd"
# Reuse the campaign's articulated cavalry, equipment and ranks. No simulation runs here.
const Country=preload("res://game/hex/country.gd")
var terrain=Country.new()
var forts={}
var flags={}
var engines={}
var debris=[]
var b

var cinematic=false
var zoom=1.
var shift=Vector2.ZERO
var shots=[]

const MID=Vector2(570,413)

func aim():
	var v=(shift-MID)
	var target=Vector3(v.x*.1,0.,v.y*.1/Country.PITCH)
	var pitch=.555 if cinematic else Country.PITCH
	if cinematic:
		cam.set_perspective(rad_to_deg(2.*atan(34.7/(zoom*122.))),.3,320.)
	else:cam.set_orthogonal(69.4/zoom,.3,320.)
	cam.position=target+Vector3(0,pitch,sqrt(1.-pitch*pitch))*(122. if cinematic else 150.)
	terrain.lens=cam if cinematic else null
	terrain.zoom=zoom
	terrain.shift=shift
	cam.look_at(target)

func overview():
	cinematic=false
	shift=MID
	zoom=1.
	aim()

func close_up(p):
	cinematic=true
	zoom=1.84
	shift=MID+Vector2(p.x*10.,p.z*Country.PITCH*10.)
	pan(Vector2.ZERO)

func ground_under(pixel):
	var pos=(pixel-Vector2(0,66))*1.5
	var ray=cam.project_ray_normal(pos)
	var eye=cam.project_ray_origin(pos)
	var world=eye-ray*(eye.y/ray.y)
	return MID+Vector2(world.x,world.z*Country.PITCH)*10.

func set_lens(pointer,factor):
	var anchor=ground_under(pointer)
	zoom=clampf(zoom*factor,1.65 if cinematic else 1.,2.65)
	aim()
	shift+=anchor-ground_under(pointer)
	pan(Vector2.ZERO)

func pan(delta):
	var span=Vector2(520,289) if cinematic else Vector2(570,347)*(1.-1./zoom)
	if delta!=Vector2.ZERO:
		shift+=ground_under(MID-delta)-ground_under(MID)
	shift=shift.clamp(MID-span,MID+span)
	aim()

func canvas(p):
	return MID+(p-shift)*zoom

func setup(board):
	b=board
	battle=b.spec
	add_child(sparks)
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.far=320.
	cam.current=true
	shift=MID
	aim()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("72895c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c4d6fa")
	env.ambient_light_energy=.55
	cam.environment=env
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-42,-48,0)
	sun.light_energy=1.28
	sun.light_color=Color("ffe5b6")
	sun.shadow_enabled=true
	sun.shadow_normal_bias=.21
	sun.directional_shadow_max_distance=218.
	terrain.build(self,b)
	var banners=[terrain.flag(0),terrain.flag(1)]
	var rubble=terrain.debris()
	var city=terrain.fort(true) if b.spec.siege else null
	var keep=terrain.fort(false) if b.spec.siege else null
	for p in b.forts:
		var v=terrain.place(p)
		var capital=p==b.city
		var shell=terrain.add_mesh(city if capital else keep,v,.72 if capital else 1.,-.66)
		var pole=terrain.add_mesh(banners[1-b.army.attacker],v+Vector3(2.16,2.,-.8))
		var breach=terrain.add_mesh(rubble,v)
		forts[p]=[shell,pole,breach]
	bodies.resize(24)
	for u in b.units.values():
		if u.k==8:continue
		var horse=u.k in [4,5]
		spawn({id=u.id,side=u.s,allied=false,hero=u.title if u.k==7 else "",branch=u.k,role=2 if horse else 1 if u.k in [3,6] else 0})
		var nodes=bodies[u.id]
		var root=nodes[0]
		root.name="Rank_"+str(u.id)
		if u.k==7:
			nodes[1].scale=Vector3.ONE*1.18
			continue
		if u.k==6:
			var base=terrain.add_mesh(terrain.engine(),Vector3.ZERO)
			base.reparent(root,false)
			var arm=terrain.add_mesh(terrain.lever(),Vector3.ZERO)
			arm.reparent(root,false)
			arm.position=Vector3(0,2.26,.09)
			engines[u.id]=arm
			for i in [1,3]:nodes[i].visible=false
			for leg in nodes[2]:leg.visible=false
			var crew=cache["crowd0-"+str(u.s)] if cache.has("crowd0-"+str(u.s)) else null
			if crew:
				nodes[3].visible=true
				nodes[3].multimesh.mesh=crew
		var mm=nodes[3].multimesh
		var slots=[]
		if horse:slots=[Vector3(-1.61,0,-.7),Vector3(1.61,0,-.7)]
		elif u.k==6:slots=[Vector3(-1.37,0,-.72),Vector3(1.37,0,.62)]
		else:
			for z in [0,-1,1]:
				for x in [-1,0,1]:
					if z==0 and x==0:continue
					slots.append(Vector3(x*1.16,0,z*1.19))
		mm.instance_count=slots.size()
		if DisplayServer.get_name()=="headless":nodes[3].set_meta("slots",slots)
		for j in slots.size():
			mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,slots[j]))
			mm.set_instance_custom_data(j,Color(.5,.4,1.,float(horse)))
		if u.k in [1,4,5,6]:
			var flag=terrain.add_mesh(banners[u.s],Vector3.ZERO,.76)
			flag.reparent(root,false)
			flag.position=Vector3(-1.33,0,-1.41)
			flags[u.id]=flag
	var rock=Country.Form.new()
	rock.loft([[-.47,.2,.2],[-.16,.5,.5],[.23,.46,.48],[.46,.17,.18]],"554d47",8)
	var arrow=Country.Form.new()
	arrow.bar(Vector3.BACK*-.92,Vector3.BACK*.51,.047,"f5ce75")
	arrow.bar(Vector3.BACK*.5,Vector3.BACK*.86,.13,"fff1dc",.001)
	var shaft=arrow.mesh()
	for i in 7:shots.append(terrain.add_mesh(rock.mesh() if i==0 else shaft,Vector3.ZERO))
	var block=Country.Form.new()
	block.block(Vector3.ZERO,Vector3(.57,.34,.41),"94806c")
	var brick=block.mesh()
	for i in 22:debris.append(terrain.add_mesh(brick,Vector3.ZERO))

func update_units(scene):
	var active=scene.active()
	var step=scene.time()
	var attack=active and scene.action!="行军"
	var delayed=attack and step<scene.impact
	var list=scene.before if delayed else b.units
	var hp=scene.walls if delayed else b.forts
	terrain.river.set_shader_parameter("flow",scene.clock)
	for p in forts:
		var pieces=forts[p]
		var fall=attack and scene.cell==p and scene.walls.get(p,0)>0 and not b.forts[p]
		var drop=smoothstep(scene.impact,.88,step) if fall else 0.
		pieces[0].visible=hp[p]>0 or (fall and drop<.99)
		pieces[0].position.y=terrain.place(p).y-7.*drop
		pieces[1].visible=hp[p]>0
		pieces[2].visible=not hp[p]
	for id in bodies.size():
		if not bodies[id]:continue
		var nodes=bodies[id]
		var root=nodes[0]
		root.visible=list.has(id)
		if not root.visible:continue
		var u=list[id]
		var playing=active and scene.actor==id
		var walking=playing and scene.action=="行军"
		var pos=terrain.place(u.p)
		var garrison=hp.get(u.p,0)>0 and not walking
		var facing=1. if u.s==b.army.attacker else -1.
		var angle=1.11*facing
		var hit=0.
		if walking:
			var f=step*(scene.cells.size()-1)
			var j=mini(floori(f),scene.cells.size()-2)
			var a=terrain.place(scene.cells[j])
			var end=terrain.place(scene.cells[j+1])
			pos=a.lerp(end,f-j)
			angle=atan2(end.x-a.x,end.z-a.z)
			pos.y=maxf(pos.y,terrain.level(pos.x,pos.z))
		elif playing:
			var end=terrain.place(scene.cell)
			angle=atan2(end.x-pos.x,end.z-pos.z)
			hit=smoothstep(.04,scene.impact,step)*(1.-smoothstep(scene.impact,.87,step))
			if scene.action in ["冲击","长枪","盾击","短兵"]:pos=pos.lerp(end,.64*hit)
		elif attack and scene.cell==u.p and step>scene.impact:
			pos.x+=.34*sin(step*64.)*(1.-step)
		if garrison:pos+=Vector3(-1.35,1.96,2.81) if u.p==b.city else Vector3(0,1.42,.84)
		var stacked=u.k==7 and (garrison or b.occupant(u.p)!=-1) and not playing
		if stacked:pos+=Vector3(1.38,0,-1.52)
		root.position=pos
		root.rotation.y=angle
		var scale_=1.57 if u.k<4 else 1.37 if u.k!=6 else 1.46
		if u.k==7:scale_=1.22
		root.scale=Vector3.ONE*(.74 if garrison else .61 if stacked else scale_)
		if u.k==7:
			nodes[1].animate(scene.clock,walking or hit>.15)
			nodes[1].rotation.x=-.19*hit
			continue
		if engines.has(id):engines[id].rotation.x=1.22*hit
		var stride=sin(scene.clock*16.) if walking else 0.
		var horse=u.k in [4,5]
		nodes[1].position.y=(.65 if horse else 0.)+.06*absf(stride)+.013*sin(scene.clock*3.+id)
		nodes[4].rotation.x=hit*(1.67 if u.k==6 else .96)
		for j in nodes[2].size():nodes[2][j].rotation.x=(1. if j%2 else -1.)*.62*stride
		var ranks=nodes[3].multimesh
		for j in ranks.instance_count:ranks.set_instance_custom_data(j,Color(.5+.47*stride,.4+.5*hit,1.,float(horse)))
		if flags.has(id):flags[id].rotation.y=PI*.5+.15*sin(scene.clock*3.+id)
	for node in shots:node.visible=false
	for node in debris:node.visible=false
	if not attack:return
	var dst=terrain.place(scene.cell)
	if scene.walls.get(scene.cell,0):dst+=Vector3(-2.51,2,0)
	else:dst.y+=1.38
	var src=terrain.place(scene.before[scene.actor].p)+Vector3.UP*(4.4 if scene.action=="投石" else 2.7)
	if step<scene.impact and scene.action in ["投石","射箭"]:
		var stone=scene.action=="投石"
		for j in ([0] if stone else [1,2,3,4,5,6]):
			var q=clampf(step/scene.impact-j*.018,0.,1.)
			var high=11. if stone else 5.+j*.3
			var node=shots[j]
			node.visible=true
			node.position=src.lerp(dst,q)+Vector3.UP*high*4.*q*(1.-q)
			if not stone:node.position.z+=(j-3.5)*.51
			var dir=(dst-src+Vector3.UP*high*4.*(1.-2.*q)).normalized()
			node.look_at(node.position-dir,Vector3.RIGHT if absf(dir.y)>.99 else Vector3.UP)
	elif step>=scene.impact and scene.walls.get(scene.cell,0):
		var k=(step-scene.impact)/(1.-scene.impact)
		for j in debris.size():
			var node=debris[j]
			node.visible=true
			node.position=dst+Vector3(cos(j*2.4),0,sin(j*2.4))*k*(2.+j%5)+Vector3.UP*(k*(6+j%8)-16*k*k)
			node.rotation=Vector3(k*j,k*6,0)
