extends "res://game/battle/warfield.gd"
const Scenery=preload("res://game/battle/formation_scenery.gd")
var spots={}
var model

func position_cam():
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=50.625
	cam.position=Vector3(0,65,48)
	cam.look_at(Vector3.ZERO)

func arrange(m):
	model=m
	var land=Scenery.new()
	land.siege=m.spec.siege
	land.factions=m.spec.factions
	land.barrier=.01
	land.post=Vector2(4,-25)
	land.gate=m.wall
	land.gate_max=maxi(1,m.wall)
	start(land)
	spots[14]=Vector2.ZERO
	bodies.resize(15+m.officers.size())
	for id in 14:
		if not m.initial[id]:continue
		var k=id%7
		var side=m.side(id)
		var direction=1 if side==m.attacker else -1
		var row=m.ROW[m.role(id)]
		var peers=[]
		for j in 7:
			if m.initial[7*side+j] and m.ROW[m.role(7*side+j)]==row:peers.append(j)
		var z=(peers.find(k)-(peers.size()-1)*.5)*minf(18.,26./maxi(1,peers.size()-1))
		spots[id]=Vector2(-direction*(11+10*row),z)
		rank_body(id,m.role(id),side,direction)
	for id in m.officers:
		var u=Scenery.Fighter.new()
		u.id=id
		u.side=m.side(id)
		u.hero=m.label(id)
		spawn(u)
		var rider=bodies[id][1]
		var direction=1 if u.side==m.attacker else -1
		bodies[id][0].rotation.y=direction*PI*.5
		rider.scale=Vector3.ONE*1.15
		var j=m.commanders[u.side].find(id)
		var size=mini(5,m.commanders[u.side].size()-5*floori(j/5.))
		spots[id]=Vector2(-direction*40.,(j%5-(size-1)*.5)*minf(11.,32./maxi(1,size-1))-.6)
		var bow=Form.new()
		var end=Vector3(.35,-.16,.27)
		for i in 10:
			var a=i*PI/10.
			var b=(i+1)*PI/10.
			bow.bar(Vector3(.35,.65-.81*cos(a),.27+.52*sin(a)),Vector3(.35,.65-.81*cos(b),.27+.52*sin(b)),.039,"c49550")
		bow.bar(end,Vector3(.35,1.46,.27),.013,"ede9c5")
		bows[id]=bow.add(rider.hand)
		if "冲击" not in model.officers[id].skills:
			var robe=Form.new()
			robe.loft([[.02,.51,.49],[.66,.34,.3],[.95,.44,.29]],"ddd5ba")
			robe.loft([[.32,.49,.44],[.44,.47,.43]],Insignia.battle(battle.factions,u.side))
			robe.add(rider.seat)
	if door:build_rubble()
	refresh()

var pages=[0,0]
var bows={}
var stones=[]
var cracks=[]
var dust=[]
func build_rubble():
	var rng=RandomNumberGenerator.new()
	rng.seed=4910
	for i in 88:
		var block=Form.new()
		var size=rng.randf_range(.42,1.45)
		block.block(Vector3.ZERO,Vector3(size,size*.75,size*1.3),"8c806a" if i%2 else "635d50",.83)
		var part=block.add(self)
		var dest=Vector3(rng.randf_range(-3.7,3.7),size*.21,rng.randf_range(-28.,28.))
		stones.append([part,dest,rng.randf_range(1.,4.),rng.randf_range(.0,.28)])
	for i in 22:
		var crack=Form.new()
		var a=Vector3(-1.55,4.66,rng.randf_range(-22.,22.))
		for j in 5:
			var b=a+Vector3(0,-.81,rng.randf_range(-.61,.61))
			crack.bar(a,b,.079,"322922")
			a=b
		cracks.append(crack.add(self))
		var cloud=MeshInstance3D.new()
		var ball=SphereMesh.new()
		ball.radial_segments=12
		ball.rings=6
		var mat=StandardMaterial3D.new()
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ball.material=mat
		cloud.mesh=ball
		add_child(cloud)
		dust.append(cloud)

func rampart(t):
	var ratio=model.wall/maxf(1.,model.spec.gate_hp)
	var falling=t>0.
	var shift=.22*sin(38*t)*(1.-t)
	var sections=segments.values()+[door,get_node("RampartRoof")]
	for i in sections.size():
		var node=sections[i]
		var f=clampf((t-.035*(i%4))*1.32,0.,1.)
		node.visible=f<1.
		node.scale.y=maxf(.01,1.-f*f)
		node.position=Vector3(shift,-.7*f*f,0.)
		node.rotation.z=.08*sin(f*PI)*(1 if i%2 else -1)
	for i in cracks.size():
		cracks[i].visible=not falling and ratio<(.7 if i%3==0 else .3)
	for i in stones.size():
		var v=stones[i]
		var f=clampf((t-v[3])/(1.-v[3]),0.,1.)
		v[0].visible=falling or (ratio<.7 and i%9==0) or (ratio<.3 and i%4==0)
		v[0].position=v[1] if not falling else Vector3(0,3.6,v[1].z).lerp(v[1],f*f)+Vector3.UP*sin(f*PI)*v[2]
		v[0].rotation=Vector3(i*.41+f*4.,i*.76,.57+f*2.)
	for i in dust.size():
		var cloud=dust[i]
		cloud.visible=falling and t<1. or (not falling and ratio<.3 and i%3==0)
		if not cloud.visible:continue
		cloud.position=Vector3(sin(i*13.)*(2.+t*3.),1.+t*5.,(i-10.5)*2.65)
		cloud.scale=Vector3.ONE*(2.+t*7.)
		cloud.mesh.material.albedo_color=Color(.71,.62,.48,.58*sin(t*PI) if falling else .24)

func shown(id):
	return id<15 or floori(model.commanders[model.side(id)].find(id)/5.)==pages[model.side(id)]

func refresh():
	if door:rampart(0. if model.wall else 1.)
	for id in spots:
		if id==14:continue
		if id<14 and bodies[id][0].get_meta("role")!=model.role(id):
			bodies[id][0].visible=false
			bodies[id][0].queue_free()
			rank_body(id,model.role(id),model.side(id),1 if model.side(id)==model.attacker else -1)
		var root=bodies[id][0]
		root.position=pt(spots[id])
		if id>=15:
			root.visible=model.officers[id].hp>0 and shown(id)
			var rider=bodies[id][1]
			rider.animate(0.,false)
			rider.rotate_joint(rider.hand.bone_idx,0.)
			rider.hand.get_child(0).visible=true
			bows[id].visible=false
			continue
		root.rotation.y=PI*.5 if model.side(id)==model.attacker else -PI*.5
		root.visible=model.count[id]>0
		var mm=bodies[id][3].multimesh
		mm.visible_instance_count=ceili(mm.instance_count*float(model.count[id])/model.initial[id])
		bodies[id][4].rotation.x=0.

# Pass outside the front rank, then turn in toward the enemy archers.
func flank_path(move,u):
	var a=spots[move.id]
	var b=spots[move.target]
	var z=18.5 if b.y>0 else -18.5
	var dir=signf(b.x)
	var lane=Vector2(a.x,z)
	var turn=Vector2(b.x-dir*4.,z)
	if u<.2:return a.lerp(lane,u/.2)
	if u<.8:return lane.lerp(turn,(u-.2)/.6)
	return turn.lerp(b-Vector2(dir*4.,0),clampf((u-.8)/.2,0.,1.))

func ride_around(move,t):
	var u=1.-absf(2.*t-1.)
	var root=bodies[move.id][0]
	var p=flank_path(move,u)
	root.position=pt(p,.19*absf(sin(t*PI*12)))
	var tangent=flank_path(move,minf(u+.06,1.))-flank_path(move,maxf(u-.06,0.))
	if t>.5:tangent=-tangent
	root.rotation.y=atan2(tangent.x,tangent.y)
	if move.blocked<=0.:return
	var i=model.side(move.target)*7+4
	if model.count[i+1]>model.count[i]:i+=1
	var f=sin(PI*clampf((u-.34)/.66,0.,1.))
	var intercept=flank_path(move,.7)
	intercept.y*=.75
	bodies[i][0].position=pt(spots[i].lerp(intercept,f))

func play(move,t):
	var id=move.id
	var target=move.target
	var root=bodies[id][0]
	var k=id%7
	var wave=sin(t*PI)
	if target<0:return
	if move.collapse:rampart(clampf((t-.25)/.75,0.,1.))
	if id>=15:
		var rider=bodies[id][1]
		var rush=move.skill=="冲击"
		var shoot=move.skill=="射箭"
		rider.animate(t*2.8,rush)
		bows[id].visible=shoot
		rider.hand.get_child(0).visible=not shoot
		if rush:
			var toward=spots[id].direction_to(spots[target])
			var z=sin(t*PI)
			root.position=pt(spots[id].lerp(spots[target]-toward*2.7,z*z),.16*absf(sin(t*PI*9)))
			var swings=3 if model.label(id)=="吕布" else 1
			var slash=sin(clampf((t-.33)*3.,0.,1.)*PI*swings)
			rider.rotate_joint(rider.hand.bone_idx,slash*1.4,Vector3.UP if model.label(id) in ["关羽","吕布"] else Vector3.RIGHT)
		else:rider.rotate_joint(rider.hand.bone_idx,-wave*.64)
	else:
		bodies[id][4].rotation.x=wave*.78
		if move.flank:ride_around(move,t)
		elif k not in [3,6]:
			var toward=spots[id].direction_to(spots[target])
			var reach=3. if model.wall>0 and model.side(id)!=model.attacker else minf(8.,spots[id].distance_to(spots[target])*.48)
			root.position=pt(spots[id]+toward*reach*wave,.16*absf(sin(PI*6*t)))
	if t>.5:
		for x in move.hits:
			if x!=14 and move.hits[x]>0:
				bodies[x][0].position=pt(spots[x]+spots[id].direction_to(spots[x])*.65*sin((t-.5)*TAU))

func rank_body(id,k,side,direction):
	var u=Scenery.Fighter.new()
	u.role=2 if k in [4,5] else 1 if k in [3,6] else 0
	u.id=id
	u.side=side
	u.branch=k
	spawn(u)
	var nodes=bodies[id]
	nodes[0].rotation.y=direction*PI*.5
	nodes[1].position.y=.65 if u.role==2 else 0.
	var mm=nodes[3].multimesh
	var slots=[]
	for y in [-1,0,1]:
		for x in ([0,-1,1] if k==6 else [0,-1,1,-2,2]):
			if y==0 and x==0:continue
			slots.append(Vector3(x*(1.9 if k==6 else 1.34),0,y*(2.63 if u.role==2 else 1.62)))
	mm.instance_count=slots.size()
	for i in slots.size():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,slots[i]))
		mm.set_instance_custom_data(i,Color(.5,.4,1.,float(u.role==2)))
