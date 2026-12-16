extends Node3D
const Form=preload("res://game/sculpt.gd")
var bodies=[]
var cache={}
var cam=Camera3D.new()
var center=Vector2.ZERO
var distance=81.
var battle
var door
var segments={}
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
	add_child(cam)
	cam.fov=47
	cam.current=true
	position_cam()
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-52,-42,0)
	sun.light_energy=1.17
	sun.light_color=Color("ffebc5")
	sun.shadow_enabled=true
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
	mat.shader=preload("res://game/meadow.gdshader")
	mat.set_shader_parameter("siege",b.siege)
	ground_mesh.material_override=mat
	add_child(ground_mesh)
	var land=preload("res://game/frontier.gd").new()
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
	var cloth="137e9d" if not side else "c3442b"
	if side==2:cloth="335bcc"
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
	for d in [-1,1]:
		q.bar(Vector3(d*.28,1.26,0),Vector3(d*.36,.99,.14),.126,cloth,.093)
		q.bar(Vector3(d*.36,.99,.14),Vector3(d*.27,1.05,.4),.088,"85462d",.07)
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
			q.bar(Vector3(-.25,1.08,.49),Vector3(-.25,1.08+.57*d,.23),.038,gold)
		q.bar(Vector3(-.25,.51,.23),Vector3(-.25,1.65,.23),.01,"f4e3bf")
	if branch in [1,2,4,5]:
		q.bar(Vector3(-.27,.41,.13),Vector3(-.27,2.76 if branch==2 else 2.1,.79),.032,"8d6040")
		q.bar(Vector3(-.27,2.76 if branch==2 else 2.1,.79),Vector3(-.27,3.16 if branch==2 else 2.43,.92),.081,"e0dfd0",.002)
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
		q.bar(Vector3(-.3,.81,.24),Vector3(-.27,1.6,.66),.051,"bac4bc",.018)
		q.bar(Vector3(-.42,1.14,.41),Vector3(-.128,1.14,.41),.037,gold)
	if branch==3:
		q.bar(Vector3(.12,.81,-.26),Vector3(.3,1.44,-.28),.12,"784530")
		for i in 4:q.bar(Vector3(.24,1.26,-.28),Vector3(.24+i*.053,1.71,-.3),.018,"ebddba")
	if branch==6:
		for d in [-1,1]:
			q.bar(Vector3(d*.5,.49,.47),Vector3(d*.46,1.5,.39),.082,"a97647")
			q.bar(Vector3(d*.5,.49,1.15),Vector3(d*.46,1.5,.39),.073,"573a23")
		q.bar(Vector3(-.6,1.47,.4),Vector3(.6,1.47,.4),.08,"302c24")
		q.bar(Vector3(0,1.06,.93),Vector3(0,2.15,-.42),.088,"9e6630")
		q.loft([[1.97,.12,.12,-.42],[2.2,.27,.25,-.42],[2.39,.13,.13,-.42]],"4b4853",10)
	if branch in [4,5]:
		q.loft([[1.66,.072,.08],[2.01,.081,.091,-.34],[1.82,.01,.025,-.79]],cloth,12)
	if branch==1:
		for i in 10:
			var t=i*TAU/10
			q.block(Vector3(.3+sin(t)*.345,1.+cos(t)*.345,.463),Vector3(.044,.044,.028),gold)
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
	cache[key]=[torso,leg,q.mesh() if role==2 else null]
	return cache[key]
func spawn(u):
	var root=Node3D.new()
	add_child(root)
	if u.hero:
		var rider=preload("res://game/mount.gd").new()
		root.add_child(rider)
		rider.build(u.hero,battle.factions[u.side],true)
		rider.scale=Vector3.ONE*.78
		bodies[u.id]=[root,rider,[]]
		return
	var set_=kit(u.role,2 if u.allied else u.side,u.branch)
	var torso=piece(root,set_[0])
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
			var a=n.mesh.surface_get_arrays(0)
			var start=model.vertices.size()
			for j in a[0].size():
				model.vertices.append(t*a[0][j])
				model.normals.append((t.basis*a[1][j]).normalized())
				model.colors.append(a[3][j])
			for ix in a[Mesh.ARRAY_INDEX]:model.indices.append(start+ix)
		cache[key]=model.mesh()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=cache[key]
	mm.instance_count=8
	for i in 8:
		var j=i if i<4 else i+1
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3((j%3-1)*1.1,0,(floori(j/3.)-1)*(2.68 if u.role==2 else 1.24))))
	crowd.multimesh=mm
	root.add_child(crowd)
	bodies[u.id]=[root,torso,legs,crowd]
func refresh():
	if door:door.visible=battle.gate>0
	for id in segments:segments[id].visible=battle.health(id)>0
	for u in battle.units:
		if not u.active:continue
		if not bodies[u.id]:spawn(u)
		if u.fallen>=1.6:
			bodies[u.id][0].visible=false
			continue
		var set_=bodies[u.id]
		var root=set_[0]
		root.visible=absf(u.p.x-center.x)<distance*1.15+6 and absf(u.p.y-center.y)<distance*.85+6
		if not root.visible:continue
		root.position=pt(u.p,-maxf(0,u.fallen-1.)*.75)
		root.rotation=Vector3(0,atan2(u.face.x,u.face.y),minf(1.53,u.fallen*3.6)+maxf(0,u.flash)*1.8)
		var strike=sin(maxf(u.swing,0.)*8.)
		if u.hero:
			set_[1].animate(battle.elapsed,u.moving)
			set_[1].rotation.x=strike*.19
			set_[1].rotate_joint(set_[1].seat.bone_idx,-strike*.65,Vector3.UP)
		else:
			var f=sin(u.stride) if u.moving else 0.
			var level=8 if distance<27. else 4 if distance<41. else 0
			set_[3].multimesh.visible_instance_count=mini(level,ceili(u.count*u.hp/u.cap*.09)-1) if u.hp>0 else 0
			set_[3].position.y=.045*absf(f)
			root.scale=Vector3.ONE*(.32 if level and u.role==2 else .41 if level else .86)
			set_[1].position.y=(.65 if u.role==2 else 0.)+.064*absf(f)
			set_[1].rotation.x=(.36 if u.role!=1 else -.19)*strike-.88*maxf(0,u.flash)
			set_[1].rotation.y=-.45*strike if u.role==0 else -.13*f
			set_[3].rotation.x=.14*strike
			if level:
				set_[3].rotation.y=-.12*strike
			for i in set_[2].size():set_[2][i].rotation.x=f*(.54 if i in [0,3] else -.54)
