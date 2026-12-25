extends Node3D
const Profile=preload("res://game/shared/profile.gd")
const Insignia=preload("res://game/shared/insignia.gd")
const Form=preload("res://game/sculpt.gd")
const Mounted=preload("res://game/themes/medium_mount.gd")
const RankArt=preload("res://game/themes/medium.gd")
var bodies=[]

func general(parent,person,side,colour,detailed):
	var rider=Mounted.new()
	if not rider.build(person,true,colour):
		rider.free()
		rider=preload("res://game/mount.gd").new()
		rider.build(person,side,true,detailed,colour)
	parent.add_child(rider)
	return rider
var cache={}
var cam=Camera3D.new()
var center=Vector2.ZERO
var distance=81.
var battle
var door
var segments={}
var sparks=preload("res://game/battle/sparks.gd").new()
func elevation(v):
	return 0. if battle.siege else .92*sin(v.x*.098)*sin(v.y*.136)*smoothstep(4.,24.,absf(v.x))
func pt(v,h=0.):return Vector3(v.x,h+elevation(v),v.y)
func screen(v,h=0.):return cam.unproject_position(pt(v,h))
func ground(pixel):
	var d=cam.project_ray_normal(pixel)
	var p=cam.position-d*cam.position.y/d.y
	for i in 3:p+=d*((elevation(Vector2(p.x,p.z))-p.y)/d.y)
	return Vector2(p.x,p.z)
func position_cam():
	center=center.clamp(-battle.LIMIT,battle.LIMIT)
	cam.position=Vector3(center.x,0,center.y)+Vector3(0,.84,.54)*distance
	cam.look_at(Vector3(center.x,0,center.y))
func start(b):
	battle=b
	add_child(sparks)
	add_child(cam)
	cam.fov=47
	cam.current=true
	position_cam()
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-52,-42,0)
	sun.light_energy=1.17
	sun.light_color=Color("ffebc5")
	sun.shadow_enabled=not Profile.lite
	sun.directional_shadow_max_distance=145.
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("c6d1c1")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c0d4ec")
	env.ambient_light_energy=.57
	env.fog_enabled=true
	env.fog_density=.0013
	env.fog_light_color=Color("d7d8bf")
	cam.environment=env
	var ground_mesh=MeshInstance3D.new()
	ground_mesh.mesh=PlaneMesh.new()
	ground_mesh.mesh.size=Vector2(500,340)
	ground_mesh.mesh.subdivide_width=250
	ground_mesh.mesh.subdivide_depth=170
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://game/battle/meadow.gdshader")
	mat.set_shader_parameter("siege",b.siege)
	ground_mesh.material_override=mat
	add_child(ground_mesh)
	var land=preload("res://game/battle/frontier.gd").new()
	land.trees(self)
	if b.siege:land.fort(self)
	bodies.resize(b.units.size())
	refresh()
func piece(parent,m):
	var n=MeshInstance3D.new()
	n.mesh=m
	parent.add_child(n)
	return n
func kit(role,side,branch):
	var key=branch+10*side
	if cache.has(key):return cache[key]
	var cloth=Insignia.battle(battle.factions,side).to_html(false)
	var iron="374350" if not side else "593937"
	if branch==0:iron="936b39"
	var gold="e3b764"
	var q=Form.new()
	q.loft([[.54,.35,.26],[.86,.24,.18],[1.22,.33,.23],[1.33,.16,.15]],cloth,12)
	for i in 3:q.loft([[.87+i*.106,.29+i*.018,.219],[.967+i*.106,.27+i*.019,.209]],iron,12)
	q.loft([[.79,.286,.24],[.86,.274,.22]],gold,12)
	q.loft([[1.31,.119,.13,.06],[1.43,.197,.19,.04],[1.6,.18,.17,.04]],"df9964",12)
	q.loft([[1.51,.241,.24],[1.66,.196,.181],[1.75,.081,.081]],iron,12)
	q.loft([[1.51,.25,.25],[1.548,.24,.24]],gold,12)
	q.bar(Vector3(0,1.71,0),Vector3(0,1.93,-.2),.08,cloth,.04)
	# A separate pivot lets the working arm move independently of the shield and breastplate.
	var rig=Form.new()
	var pivot=Vector3(0,1.47,.4) if branch==6 else Vector3(-.28,1.25,0)
	rig.frame.origin=-pivot
	for d in [-1,1]:
		var arm=rig if d<0 and branch!=6 else q
		arm.bar(Vector3(d*.28,1.26,0),Vector3(d*.36,.99,.14),.126,cloth,.093)
		arm.bar(Vector3(d*.36,.99,.14),Vector3(d*.27,1.05,.4),.088,"85462d",.07)
		arm.bar(Vector3(d*.27,1.05,.36),Vector3(d*.27,1.05,.47),.075,"d69261",.059,10)
		arm.bar(Vector3(d*.32,1.018,.26),Vector3(d*.31,1.02,.29),.092,gold)
	if branch==1:
		q.bar(Vector3(.3,1,.37),Vector3(.3,1,.457),.38,iron)
		q.bar(Vector3(.3,1,.46),Vector3(.3,1,.47),.305,cloth)
		q.bar(Vector3(.3,1,.47),Vector3(.3,1,.55),.102,gold)
	elif branch==6:
		q.block(Vector3(0,.54,.62),Vector3(1.25,.36,.84),"64442a")
		for sign_x in [-1,1]:
			q.bar(Vector3(sign_x*.54,.41,.63),Vector3(sign_x*.71,.41,.63),.38,"322626")
		q.loft([[.73,.28,.28,.64],[.94,.33,.33,.64],[1.18,.16,.16,.64]],"817668",9)
	elif role==1:
		for d in [-1,1]:
			rig.bar(Vector3(-.25,1.08,.49),Vector3(-.25,1.08+.57*d,.23),.038,gold)
		rig.bar(Vector3(-.25,.51,.23),Vector3(-.25,1.65,.23),.01,"f4e3bf")
	if branch in [1,2,4,5]:
		rig.bar(Vector3(-.27,.41,.13),Vector3(-.27,2.76 if branch==2 else 2.1,.79),.032,"8d6040")
		rig.bar(Vector3(-.27,2.76 if branch==2 else 2.1,.79),Vector3(-.27,3.16 if branch==2 else 2.43,.92),.081,"e0dfd0",.002)
	# Collar, lacquered scale rows, hair, brow and sash.
	q.loft([[1.24,.28,.2],[1.32,.194,.16],[1.36,.15,.14]],"382328",14)
	for d in [-1,1]:
		q.bar(Vector3(d*.054,1.482,.201),Vector3(d*.131,1.504,.177),.015,"301e23")
		q.bar(Vector3(d*.044,1.46,.205),Vector3(d*.107,1.46,.189),.012,"422729")
		if branch in [1,2,5]:
			for j in 3:
				q.loft([[1.065+j*.071,.157,.189,0,d*.296],[1.13+j*.071,.128,.16,0,d*.292]],iron if j<2 else gold,10)
	q.bar(Vector3(0,1.465,.19),Vector3(0,1.402,.25),.031,"b6744b",.023)
	q.block(Vector3(0,.827,.24),Vector3(.115,.09,.033),gold)
	if branch in [0,3,6]:
		q.loft([[1.535,.29,.29],[1.57,.23,.22],[1.72,.091,.083]],"be9350" if not branch else cloth)
		q.bar(Vector3(-.217,.85,.161),Vector3(.194,1.24,.186),.044,"744421")
	else:
		for y in [.91,1.02,1.13]:
			for i in 7:
				var arc=(i-3)*.34
				q.block(Vector3(sin(arc)*.32,y,cos(arc)*.238),Vector3(.026,.025,.023),gold)
	if branch==0:
		rig.bar(Vector3(-.3,.81,.24),Vector3(-.27,1.6,.66),.051,"bac4bc",.018)
		rig.bar(Vector3(-.42,1.14,.41),Vector3(-.128,1.14,.41),.037,gold)
	if branch==3:
		q.bar(Vector3(.12,.81,-.26),Vector3(.3,1.44,-.28),.12,"784530")
		for i in 4:q.bar(Vector3(.24,1.26,-.28),Vector3(.24+i*.053,1.71,-.3),.018,"ebddba")
	if branch==6:
		for d in [-1,1]:
			q.bar(Vector3(d*.5,.49,.47),Vector3(d*.46,1.5,.39),.082,"a97647")
			q.bar(Vector3(d*.5,.49,1.15),Vector3(d*.46,1.5,.39),.073,"573a23")
		q.bar(Vector3(-.6,1.47,.4),Vector3(.6,1.47,.4),.08,"302c24")
		rig.bar(Vector3(0,1.06,.93),Vector3(0,2.15,-.42),.088,"9e6630")
		rig.loft([[1.97,.12,.12,-.42],[2.2,.27,.25,-.42],[2.39,.13,.13,-.42]],"4b4853",10)
	if branch in [4,5]:
		q.loft([[1.66,.072,.08],[2.01,.081,.091,-.34],[1.82,.01,.025,-.79]],cloth,12)
	if branch==1:
		for i in 10:
			var t=i*TAU/10
			q.block(Vector3(.3+sin(t)*.345,1.+cos(t)*.345,.463),Vector3(.044,.044,.028),gold)
	# Cloth pleats, back plates, helmet crests and distinct profiles at tactical zoom.
	if branch in [0,3,6]:
		for j in 15:
			var a=j*TAU/15.
			q.bar(Vector3(.255*sin(a),.81,.196*cos(a)),Vector3(.351*sin(a),.55,.26*cos(a)),.011,"d7b985" if j%5==0 else cloth)
		if branch==0:
			q.loft([[1.56,.362,.36],[1.59,.34,.34],[1.76,.048,.048]],"c99b56",24)
		if branch==3:
			for k in [-1,1]:
				for j in 5:
					var a=.31416*j
					var b=a+.31416
					rig.bar(Vector3(-.25,1.08+k*.57*sin(a),.24+.28*cos(a)),Vector3(-.25,1.08+k*.57*sin(b),.24+.28*cos(b)),.031,"7d4723",.024)
			q.loft([[1.61,.169,.16],[1.81,.108,.12,-.09],[1.89,.05,.05,-.16]],cloth)
		if branch==6:
			for d in [-1,1]:
				for j in 10:
					var a=j*TAU/10.
					var hub=Vector3(d*.73,.41,.63)
					var edge=hub+Vector3(0,.345*cos(a),.345*sin(a))
					q.bar(hub,edge,.021,"ba894e")
					q.bar(edge,edge+Vector3(.015*d,0,0),.024,gold)
				q.bar(Vector3(.71*d,.41,.63),Vector3(.8*d,.41,.63),.094,gold)
	else:
		for j in 4:
			var y=.55+j*.068
			q.loft([[y,.376-.019*j,.295-.014*j],[y+.07,.337-.019*j,.263-.014*j]],iron,18)
			q.loft([[y,.378-.019*j,.297-.014*j],[y+.015,.372-.019*j,.292-.014*j]],gold if j==0 else "242936",18)
		for d in [-1,1]:
			q.bar(Vector3(d*.186,1.54,-.03),Vector3(d*.199,1.32,-.067),.078,iron,.087)
		if branch==1:
			for d in [-1,1]:
				q.bar(Vector3(.3,1.28,.476),Vector3(.3+d*.24,1,.476),.026,gold)
				q.bar(Vector3(.3,.72,.476),Vector3(.3+d*.24,1,.476),.026,gold)
		if branch==2:
			for j in 4:rig.bar(Vector3(-.27,2.68,.77),Vector3(-.39+.071*j,2.36,.59),.035,"c34228",.012)
		if branch==4:q.bar(Vector3(0,1.72,0),Vector3(0,1.83,-.87),.064,"e9dcbe",.014)
		if branch==5:q.loft([[1.34,.235,.245],[1.48,.24,.251]],iron,18)
	var torso=q.mesh("brocade",preload("res://game/brocade.gdshader"))
	q=Form.new()
	q.loft([[-.66,.093,.09],[-.37,.102,.107,.04],[0,.128,.12]],iron,8)
	q.block(Vector3(0,-.644,.049),Vector3(.183,.104,.29),"372728")
	var leg=q.mesh()
	q=Form.new()
	if role==2:
		q.frame=Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3.ZERO)
		q.loft([[-.98,.16,.16],[-.67,.37,.384],[.35,.344,.369],[.85,.226,.28]],"784530")
		q.frame=Transform3D.IDENTITY
		q.loft([[0,.263,.36,.48],[.78,.159,.265,.89],[.9,.13,.18,.9]],"75412e")
		q.bar(Vector3(0,.7,.9),Vector3(0,.41,1.37),.207,"885138",.13,12)
		for d in [-1,1]:q.bar(Vector3(d*.105,.78,.9),Vector3(d*.14,1.05,.89),.061,iron,.01)
		q.bar(Vector3(0,.18,-.78),Vector3(0,-.75,-1.25),.112,"35241f",.055)
		for d in [-1,1]:
			q.bar(Vector3(d*.15,.65,1.),Vector3(d*.19,.44,1.28),.025,gold)
			q.bar(Vector3(d*.19,.44,1.28),Vector3(d*.33,.29,-.1),.018,"432824")
			for j in 5:q.bar(Vector3(0,.72-.13*j,.71-.07*j),Vector3(0,.78-.13*j,.3-.07*j),.09,"231d1f",.05)
		q.block(Vector3(0,.195,0),Vector3(.74,.37,.93),cloth)
		if branch==5:
			q.loft([[-.2,.43,.86],[.19,.416,.87],[.32,.37,.64]],iron)
			q.loft([[.52,.25,.32,.91],[.83,.212,.29,.92]],gold)
		for d in [-1,1]:
			q.bar(Vector3(.159*d,.7,1.01),Vector3(.19*d,.717,1.045),.036,"160f10")
			if branch==5:
				for j in 5:
					q.loft([[-.31+j*.109,.47,.897],[-.21+j*.109,.449,.872]],iron if j%2 else "2d3542")
					q.bar(Vector3(d*.449,-.24+j*.109,0),Vector3(d*.472,-.24+j*.109,0),.029,gold)
	cache[key]=[torso,leg,q.mesh() if role==2 else null,rig.mesh("metal"),pivot]
	return cache[key]
func spawn(u):
	var root=Node3D.new()
	add_child(root)
	if u.hero:
		var rider=general(root,u.hero,battle.factions[u.side],Insignia.battle(battle.factions,2 if u.allied else u.side).to_html(false),false)
		rider.scale=Vector3.ONE*.78
		bodies[u.id]=[root,rider,[]]
		return
	var rank=RankArt.new()
	var slots=[Vector3.ZERO]
	if u.branch!=6:
		for j in [3,5,1,7,0,8,2,6]:
			slots.append(Vector3((j%3-1)*1.1,0,(floori(j/3.)-1)*(2.68 if u.role==2 else 1.24)))
	if rank.build(u.branch,slots,1.,Insignia.battle(battle.factions,2 if u.allied else u.side).to_html(false)):
		root.add_child(rank)
		bodies[u.id]=[root,rank,[],rank,null]
		return
	rank.free()
	var set_=kit(u.role,2 if u.allied else u.side,u.branch)
	var torso=piece(root,set_[0])
	var arm=piece(torso,set_[3])
	arm.position=set_[4]
	var legs=[]
	if u.role==2:
		piece(root,set_[2]).position.y=.96
		for d in [-1,1]:
			piece(torso,set_[1]).position=Vector3(.4*d,.74,.1)
	for i in (4 if u.role==2 else 2):
		var leg=piece(root,set_[1])
		leg.position=Vector3((1 if i%2 else -1)*(.205 if u.role==2 else .142),.96 if u.role==2 else .698,(.56 if i<2 else -.56) if u.role==2 else 0.)
		if u.role==2:leg.scale.y=1.37
		legs.append(leg)
	var crowd=MultiMeshInstance3D.new()
	var key="crowd%d-%d"%[u.branch,2 if u.allied else u.side]
	if not cache.has(key):
		var model=Form.new()
		for n in root.find_children("*","MeshInstance3D",true,false):
			var t=root.global_transform.affine_inverse()*n.global_transform
			if n==torso and u.role==2:t.origin.y=.65
			elif n.get_parent()==torso and u.role==2:t.origin.y+=.65
			elif n==torso:t.origin.y=0.
			var a=n.mesh.surface_get_arrays(0)
			var start=model.vertices.size()
			for j in a[0].size():
				model.vertices.append(t*a[0][j])
				model.normals.append((t.basis*a[1][j]).normalized())
				var tint=a[3][j]
				tint.a=.25 if n in legs else .5 if n==arm else 1.
				model.colors.append(tint)
			for ix in a[Mesh.ARRAY_INDEX]:model.indices.append(start+ix)
		cache[key]=model.mesh("ranks",preload("res://game/battle/ranks.gdshader"))
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=cache[key]
	mm.instance_count=8
	for i in 8:
		var j=[3,5,1,7,0,8,2,6][i]
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3((j%3-1)*1.1,0,(floori(j/3.)-1)*(2.68 if u.role==2 else 1.24))))
	crowd.multimesh=mm
	root.add_child(crowd)
	bodies[u.id]=[root,torso,legs,crowd,arm]
func refresh():
	sparks.update_field(self)
	if door:
		door.visible=battle.gate>0
		door.position.y=-.55*(1.-battle.gate/battle.gate_max)
	for id in segments:segments[id].visible=battle.health(id)>0
	for u in battle.live:
		if not u.active:continue
		if not bodies[u.id]:spawn(u)
		if u.fallen>=1.35:
			bodies[u.id][0].visible=false
			continue
		var set_=bodies[u.id]
		var root=set_[0]
		root.visible=absf(u.p.x-center.x)<distance*1.15+6 and absf(u.p.y-center.y)<distance*.85+6
		if not root.visible:continue
		var collapse=smoothstep(0.,.55,u.fallen)
		root.position=pt(u.p-u.face*(u.flash*u.flash*5. if u.flash>0 else .2*collapse),collapse*.24-maxf(0,u.fallen-.92)*1.45)
		root.rotation=Vector3(0,atan2(u.face.x,u.face.y),(1.54*collapse+maxf(0,u.flash)*1.26)*(1. if u.id%2 else -1.))
		var phase=1.-clampf(u.swing/.39,0.,1.)
		var strike=sin(PI*phase)*smoothstep(.15,.48,phase)-.31*sin(PI*minf(phase/.34,1.))
		if u.hero:
			if set_[1] is Mounted:
				set_[1].detail=distance<48.
				var cast=u.casting>0.
				set_[1].animate(battle.elapsed,u.moving,"号令" if cast else "进击" if u.swing>0. else "",1.-u.casting/.62 if cast else phase)
				continue
			set_[1].animate(battle.elapsed,u.moving)
			set_[1].rotation.x=strike*.19
			var rider=set_[1]
			rider.skeleton.set_bone_pose_rotation(rider.seat.bone_idx,rider.skeleton.get_bone_pose_rotation(rider.seat.bone_idx)*Quaternion(Vector3.UP,-strike*.86))
			rider.rotate_joint(rider.hand.bone_idx,strike*1.2-.12*float(u.moving)-.87*sin(PI*maxf(0.,u.casting)/.62))
		else:
			var f=sin(u.stride) if u.moving else 0.
			var level=8 if distance<31. else 4 if distance<46. else 0
			var mm=set_[3].multimesh
			var amount=clampi(ceili(u.count*u.hp/u.cap*.09)-1,0,level)
			var blend=smoothstep(29.,46.,distance)
			var size=lerpf(.32 if u.role==2 else .41,.86,blend)
			root.scale=Vector3.ONE*size
			if set_[1] is RankArt:
				mm.visible_instance_count=mini(mm.instance_count,amount+1)
				set_[1].pose(distance<31.,battle.elapsed,float(u.moving),strike,0.,false,2 if u.swing>0. else -1,phase)
				continue
			mm.visible_instance_count=amount
			for i in amount:
				var gait=sin(u.stride+i*2.37) if u.moving else 0.
				mm.set_instance_custom_data(i,Color(.5+.5*gait,.4+.5*strike,(1.-blend) if i<4 else (1.-smoothstep(23.,31.,distance)),float(u.role==2)))
			set_[4].rotation.x=strike*[.93,1.11,1.29,-.21,.84,.94,1.04][u.branch]
			set_[4].rotation.y=-strike*.58 if u.role==0 else 0.
			set_[1].position.y=(.65 if u.role==2 else 0.)+.064*absf(f)
			set_[1].rotation.x=(.36 if u.role!=1 else -.19)*strike-.88*maxf(0,u.flash)
			set_[1].rotation.y=-.45*strike if u.role==0 else -.13*f
			set_[3].rotation.x=.14*strike
			set_[3].rotation.y=-.12*strike
			for i in set_[2].size():set_[2][i].rotation.x=f*(.54 if i in [0,3] else -.54)
