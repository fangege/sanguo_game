extends "res://game/battle/warfield.gd"
# Reuse the campaign's articulated cavalry, equipment and ranks. No simulation runs here.
const Rampart=preload("res://game/hex/rampart.gd")
const Country=preload("res://game/hex/country.gd")
var terrain=Country.new()
var style
var kick=Vector2.ZERO
var screen_center=Vector2(570,413)
var region=Rect2(0,66,1140,694)
var forts={}
var flags={}
var engines={}
var ladder_model
var medium={}
# A short-lived militia pose for a ranged crew. The formation ID, badge,
# combat record and model used outside the strike do not change.
var crews={}
var grounded={}

# Preserve the slot layout. Only resample when the rank moves or turns.
func ground_rank(id,root,batch):
	var xf=root.transform
	if grounded.get(id)==xf:return
	grounded[id]=xf
	var mm=batch.multimesh
	for i in mm.instance_count:
		var slot=mm.get_instance_transform(i)
		slot.origin.y=0.
		var point=xf*slot.origin
		slot.origin.y=(terrain.contact_height(point.x,point.z)-point.y)/xf.basis.y.length()
		mm.set_instance_transform(i,slot)

var readied=-1
var debris=[]
var b

var cinematic=false
var zoom=1.
var shift=Vector2.ZERO
var shots=[]
const WARD_RADIUS=3.68
var aura_fx={}
var command_fx={}

const MID=Vector2(570,413)

# Ortho overview fits both diagonal corners inside the HUD. Keep the
# board's original coordinates for dragging, orders and saved focus.
const OVERHEAD=38.
const OBLIQUE=26.
const FIT=.825

func aim():
	var v=(shift-MID)
	var target=Vector3(v.x*.1,0.,v.y*.1/Country.PITCH)
	var pitch=(.51 if b and b.urban() else .555) if cinematic else Country.PITCH
	var siege=b and b.urban()
	if cinematic and terrain.rolling:pitch=.62
	if siege and not cinematic:pitch=sin(deg_to_rad(OVERHEAD))
	if cinematic:
		cam.set_perspective(rad_to_deg(2.*atan(region.size.y*.05/(zoom*122.))),.3,320.)
	else:cam.set_orthogonal(region.size.y*.1/(zoom*(FIT if siege else 1.)),.3,350. if siege else 320.)
	var direction=Vector3(0,pitch,sqrt(1.-pitch*pitch))
	if siege:direction=direction.rotated(Vector3.UP,-.73 if cinematic else -deg_to_rad(OBLIQUE))
	cam.position=target+direction*(122. if cinematic else 150.)
	terrain.lens=cam if cinematic or siege else null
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
	zoom=1.67 if b.urban() else 1.84
	shift=MID+Vector2(p.x*10.,p.z*Country.PITCH*10.)
	pan(Vector2.ZERO)

func ground_under(pixel):
	var pos=(pixel-region.position-kick)*1.5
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
	if b.urban() and not cinematic:span=Vector2(620,398)*(1.-1./zoom)
	if delta!=Vector2.ZERO:
		shift+=ground_under(screen_center-delta)-ground_under(screen_center)
	shift=shift.clamp(MID-span,MID+span)
	aim()

func canvas(p):
	return screen_center+(p-shift)*zoom

var uniforms={}

# Reuse one set of opaque meshes per side and branch for every file of the rank.
func uniform_kit(role,side,branch):
	var key=branch+10*side
	if uniforms.has(key):return uniforms[key]
	# Siege crews use the original unadorned infantry mesh, independent of militia.
	var parts=kit(role,side,0 if branch==6 else branch).duplicate()
	var source=Insignia.battle(battle.factions,side)
	var dye=Color(style.dyes[side])
	for i in 4:
		if parts[i]==null:continue
		var arrays=parts[i].surface_get_arrays(0)
		var colors=arrays[Mesh.ARRAY_COLOR]
		for j in colors.size():
			var c=colors[j]
			if absf(c.r-source.r)+absf(c.g-source.g)+absf(c.b-source.b)<.014:colors[j]=dye
		arrays[Mesh.ARRAY_COLOR]=colors
		var model=ArrayMesh.new()
		model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		model.surface_set_material(0,parts[i].surface_get_material(0))
		parts[i]=model
	if branch!=6:style.equip(parts,branch,side)
	uniforms[key]=parts
	return parts

func soldier(root,parts,slot,horse):
	var pivot=Node3D.new()
	root.add_child(pivot)
	pivot.position=slot
	var body=piece(pivot,parts[0])
	var weapon=piece(body,parts[3])
	weapon.position=parts[4]
	var legs=[]
	if horse:
		piece(pivot,parts[2]).position.y=.96
		if not parts[0].has_meta("integrated_boots"):
			for d in [-1,1]:piece(body,parts[1]).position=Vector3(.4*d,.74,.1)
	for i in (4 if horse else 2):
		var leg=piece(pivot,parts[1])
		leg.position=Vector3((1 if i%2 else -1)*(.205 if horse else .142),.96 if horse else .698,(.56 if i<2 else -.56) if horse else 0.)
		if horse:leg.scale.y=1.37
		legs.append(leg)
	return [body,legs,weapon]

# Lightweight world-space mesh: triangular hemisphere for the existing
# defence aura, double segmented gold ring for specialist attack command.
func halo_mesh(dome):
	var mesh=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var segments=14 if dome else 48
	if dome:
		for row in 4:
			var a=row*PI/8.
			var c=(row+1)*PI/8.
			for j in segments:
				var t=j*TAU/segments+row*PI/segments
				var v=Vector3(cos(t)*cos(a),sin(a),sin(t)*cos(a))*WARD_RADIUS
				var w=Vector3(cos(t+TAU/segments)*cos(a),sin(a),sin(t+TAU/segments)*cos(a))*WARD_RADIUS
				mesh.surface_add_vertex(v)
				mesh.surface_add_vertex(w)
				for d in [-1,1]:
					var q=t+d*PI/segments
					mesh.surface_add_vertex(v)
					mesh.surface_add_vertex(Vector3(cos(q)*cos(c),sin(c),sin(q)*cos(c))*WARD_RADIUS)
	else:
		for r in [3.77,3.65,3.32]:
			for j in segments:
				if r<3.4 and j%4==3:continue
				for n in [j,j+1]:
					var a=n*TAU/segments
					mesh.surface_add_vertex(Vector3(cos(a)*r,.12,sin(a)*r))
	mesh.surface_end()
	return mesh

func halo_instance(mesh,color):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=color
	node.material_override=mat
	add_child(node)
	node.visible=false
	return node

func setup(board,pack=null,roster=null):
	style=pack if pack else preload("res://game/hex/themes/jade.gd").new()
	region=style.region
	screen_center=region.get_center()
	terrain.style=style
	b=board
	battle=b.spec
	if b.ladder.present:
		ladder_model=preload("res://game/hex/ladder_model.gd").new()
		add_child(ladder_model)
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
	env.ambient_light_color=style.sky
	env.ambient_light_energy=style.ambient
	cam.environment=env
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-42,-48,0)
	sun.light_energy=style.sun_power
	sun.light_color=style.sun
	sun.shadow_enabled=true
	sun.shadow_normal_bias=.21
	sun.directional_shadow_max_distance=218.
	# Keep the wash inside this stage. HUD, hit testing and other themes stay untouched.
	if style.wash_shader:
		var wash=ColorRect.new()
		wash.name="InkWash"
		wash.mouse_filter=Control.MOUSE_FILTER_IGNORE
		wash.size=region.size*1.5
		wash.material=ShaderMaterial.new()
		wash.material.shader=style.wash_shader
		add_child(wash)
	terrain.build(self,b)
	var banners=[terrain.flag(0),terrain.flag(1)]
	var rubble=Rampart.new().wreckage(b.city_rank) if b.urban() and b.city_rank<=2 else terrain.debris()
	var city=terrain.fort(true) if not b.urban() and b.city_cells.size()==1 else null
	var keep=terrain.fort(false) if b.spec.siege and not b.urban() else null
	for p in b.structure_tiles():
		var v=terrain.place(p)
		var capital=p==b.city
		var shell
		if b.urban():shell=terrain.add_mesh(Rampart.new().section(b,p),v)
		else:shell=terrain.add_mesh(city if capital else keep,v,.72 if capital else 1.,-.66)
		if b.urban():
			shell.material_override=shell.mesh.surface_get_material(0).duplicate()
		var post=Vector3(2.62,Rampart.height(b),-3.61) if b.urban() else Vector3(2.16,2.,-.8)
		if b.urban() and p==b.gate:post=Vector3(.28,shell.mesh.get_aabb().end.y-.17,0.)
		var pole=terrain.add_mesh(banners[1-b.army.attacker],v+post)
		var breach=terrain.add_mesh(rubble,wall_base(p))
		forts[p]=[shell,pole,breach]
	bodies.resize(24)
	var dome=halo_mesh(true)
	var ring=halo_mesh(false)
	if roster==null:roster=b.units
	for u in roster.values():
		if u.k==8:continue
		var root=Node3D.new()
		add_child(root)
		root.name="Rank_"+str(u.id)
		if u.k==7:
			var rider=general(root,u.title,battle.factions[u.s],style.dyes[u.s],style.detailed_riders)
			rider.scale=Vector3.ONE*style.rider_scale
			if style.detailed_riders:
				for cloth in rider.banner.get_children():
					cloth.rotation.y=-1.45 if u.s==b.army.attacker else -2.35
					cloth.scale=Vector3(1.48,1.26,1.)
					if u.s!=b.army.attacker:cloth.position.y=-.39
			bodies[u.id]=[root,rider]
			continue
		aura_fx[u.id]=halo_instance(dome,Color(.60,.95,1.,.54))
		command_fx[u.id]=halo_instance(ring,Color(1.,.84,.28,1.))
		var batch=style.medium_rank(u.k,u.s) if style.has_method("medium_rank") else null
		if batch:
			root.add_child(batch)
			medium[u.id]=batch
			bodies[u.id]=[root,[]]
		else:
			var horse=u.k in [4,5]
			if u.k==6:
				var base=terrain.add_mesh(terrain.engine(),Vector3.ZERO)
				base.reparent(root,false)
				var arm=terrain.add_mesh(terrain.lever(),Vector3.ZERO)
				arm.reparent(root,false)
				arm.position=Vector3(0,2.26,.09)
				engines[u.id]=arm
			var slots=style.ranks(u.k)
			var members=[]
			var parts=uniform_kit(2 if horse else 1 if u.k==3 else 0,u.s,u.k)
			for slot in slots:
				var man=soldier(root,parts,slot,horse)
				man[0].get_parent().scale=Vector3.ONE*style.figure_scale[u.k]
				members.append(man)
			bodies[u.id]=[root,members]
		if u.k in style.standard_types:
			var flag=terrain.add_mesh(banners[u.s],Vector3.ZERO,style.standard_scale)
			flag.reparent(root,false)
			flag.position=Vector3(-.62,0,-1.22) if style.detailed_riders else Vector3(-1.33,0,-1.41)
			flags[u.id]=flag
	var rock=Country.Form.new()
	rock.loft([[-.47,.2,.2],[-.16,.5,.5],[.23,.46,.48],[.46,.17,.18]],"554d47",8)
	var arrow=Country.Form.new()
	arrow.bar(Vector3.BACK*-.92,Vector3.BACK*.51,.047,"f5ce75")
	arrow.bar(Vector3.BACK*.5,Vector3.BACK*.86,.13,"fff1dc",.001)
	var shaft=arrow.mesh()
	for i in 10:shots.append(terrain.add_mesh(rock.mesh() if i==0 else shaft,Vector3.ZERO))
	var block=Country.Form.new()
	block.block(Vector3.ZERO,Vector3(.57,.34,.41),"94806c")
	var brick=block.mesh()
	for i in 22:debris.append(terrain.add_mesh(brick,Vector3.ZERO))

func update_units(scene):
	kick=scene.motion.contact(scene)
	screen_center=region.get_center()+kick
	var active=scene.active()
	var step=scene.time()
	var attack=active and scene.action!="行军"
	var delayed=attack and step<scene.impact
	var list=scene.before if delayed else b.units
	var hp=scene.walls if delayed else b.forts
	for id in aura_fx:
		aura_fx[id].visible=false
		command_fx[id].visible=false
	if terrain.river:terrain.river.set_shader_parameter("flow",scene.clock)
	for p in forts:
		var pieces=forts[p]
		var fall=attack and b.wall_key(scene.cell)==b.wall_key(p) and b.wall_hp(p,scene.walls)>0 and not b.wall_hp(p)
		var drop=smoothstep(scene.impact,.88,step) if fall else 0.
		var standing=b.wall_hp(p,hp)>0
		pieces[0].visible=standing or (fall and drop<.99)
		pieces[0].position.y=terrain.place(b.wall_key(p)).y-(pieces[0].mesh.get_aabb().end.y+1.)*drop
		pieces[1].visible=standing and (not b.urban() or p==b.gate)
		pieces[2].visible=not standing
	for id in bodies.size():
		if not bodies[id]:continue
		var nodes=bodies[id]
		var root=nodes[0]
		# A defeated troop finishes its fall without restoring a board occupant.
		if attack and not delayed and not list.has(id) and scene.before.has(id) and medium.has(id):
			var actor=medium[id]
			root.visible=true
			if flags.has(id):flags[id].visible=false
			var dead=scene.before[id]
			root.position=terrain.place(dead.p)
			root.rotation.y=1.11 if dead.s==b.army.attacker else -1.11
			root.scale=Vector3.ONE*style.unit_scale*(1.57 if dead.k<4 else 1.46 if dead.k==6 else 1.37)
			actor.pose(zoom>=1.48,scene.clock,0.,0.,0.,false,4,(step-scene.impact)/(1.-scene.impact))
			continue
		root.visible=list.has(id)
		if not root.visible:continue
		var u=list[id]
		var playing=active and scene.actor==id
		var melee=playing and scene.action=="短兵" and u.k in [3,6]
		var pose_kind=0 if melee else u.k
		if medium.has(id) and u.k in [3,6]:
			if melee and not crews.has(id):
				var crew=style.medium_rank(0,u.s)
				if crew:
					root.add_child(crew)
					crews[id]=crew
			if crews.has(id):
				medium[id].visible=not melee
				crews[id].visible=melee
		var reverse=active and (scene.partner==id or scene.partner_escort==id)
		var accompanying=active and scene.action=="行军" and (scene.escort==id or scene.partner_escort==id)
		var walking=(playing or accompanying or reverse) and scene.action=="行军"
		var pos=terrain.place(u.p)
		var charging=playing and scene.action=="斩将"
		var garrison=(b.ladder.posted(u.p) or b.wall_hp(u.p,hp)>0) and not walking and not charging
		var facing=1. if u.s==b.army.attacker else -1.
		var angle=1.11*facing
		var hit=0.
		var recoil=0.
		var rush=playing and scene.action in ["冲击","斩将"]
		var injured=attack and not delayed and scene.motion.suffered(scene,u)
		var counter=attack and scene.motion.riposte(scene) and u.p==scene.cell and u.k<7
		var answer=scene.motion.reply(step,scene.impact) if counter else 0.
		if walking:
			var f=scene.travel()*(scene.cells.size()-1)
			var j=mini(floori(f),scene.cells.size()-2)
			var a=travel_point(scene,j,hp)
			var end=travel_point(scene,j+1,hp)
			if reverse:
				end=a
				a=walk_point(scene.cells[1],hp)
			pos=a.lerp(end,f-j)
			if scene.partner>=0:
				# Pass on opposite sides of the shared edge.
				pos+=Vector3(end.z-a.z,0,a.x-end.x)*(.31*sin(PI*f))
			angle=atan2(end.x-a.x,end.z-a.z)
			pos.y=maxf(pos.y,terrain.level(pos.x,pos.z))
		elif charging:
			var f=scene.charge_step()
			var j=mini(floori(f),scene.cells.size()-2)
			var a=charge_point(scene,j)
			var end=charge_point(scene,j+1)
			pos=a.lerp(end,f-j)
			pos.y=maxf(pos.y,terrain.level(pos.x,pos.z))
			angle=atan2(end.x-a.x,end.z-a.z)
			angle+=PI*smoothstep(.49,.54,step)
			angle=lerp_angle(1.11*facing,angle,smoothstep(0.,.055,step)*(1.-smoothstep(.93,1.,step)))
			hit=smoothstep(.4,.5,step)*(1.-smoothstep(.5,.58,step))
		elif playing:
			var end=terrain.place(scene.cell)
			angle=atan2(end.x-pos.x,end.z-pos.z)
			var wind=smoothstep(0.,.16,step)*(1.-smoothstep(.16,.33,step))
			var recover=1.-smoothstep(scene.impact+.055,.94,step)
			if rush:recover=1.-smoothstep(scene.impact+.032,.96,step)
			var strike=smoothstep(scene.impact-.15,scene.impact,step)*recover
			hit=strike-.28*wind
			if scene.action in ["冲击","长枪","盾击","短兵"]:
				var depth={"冲击":.61,"长枪":.37,"盾击":.46,"短兵":.49}[scene.action]
				var drive=pow(clampf((step-.1)/(scene.impact-.1),0.,1.),2.12) if rush else smoothstep(.16,scene.impact,step)
				if injured:
					recoil=.47*scene.motion.recoil(step,scene.impact+.18)
					hit-=recoil
					drive-=.36*recoil
				pos=pos.lerp(end,depth*drive*recover-.048*wind)
				pos.y=maxf(pos.y,terrain.level(pos.x,pos.z))
			elif scene.action=="投石":
				hit=(smoothstep(.07,.18,step)-.16*wind)*(1.-smoothstep(.23,.72,step))
			elif scene.action in ["射箭","射将"]:
				hit=.62*smoothstep(0.,.12,step)*(1.-smoothstep(.18,.32,step))
			angle=lerp_angle(angle,1.11*facing,smoothstep(.75,1.,step))
		elif injured:
			var force={"射将":.47,"斩将":.83,"冲击":.86,"投石":.7,"盾击":.58,"长枪":.43,"短兵":.39,"射箭":.21}.get(scene.action,.19)
			recoil=force*scene.motion.recoil(step,scene.impact)
			if counter:
				angle=lerp_angle(angle,atan2(scene.stage.terrain.place(scene.before[scene.actor].p).x-pos.x,scene.stage.terrain.place(scene.before[scene.actor].p).z-pos.z),answer)
				hit=answer
			var away=pos-terrain.place(scene.before[scene.actor].p)
			away.y=0.
			pos+=away.normalized()*(recoil-.84*answer)*(.26 if garrison else 1.)
		if garrison:pos+=deck(u.p)
		var stacked=u.k==7 and (garrison or b.occupant(u.p)!=-1) and (not playing or scene.action=="射将" or scene.action in b.arts.RANGE) and not accompanying
		if stacked:pos+=Vector3(1.38,0,-1.52)
		var size_factor=(1.04 if b.urban() else .74) if garrison else .61 if stacked else (1.22 if u.k==7 else 1.57 if pose_kind<4 else 1.46 if u.k==6 else 1.37)
		if walking:
			var depart=scene.cells[1 if reverse else 0]
			var from_fort=scene.departed or b.wall_hp(depart,hp)>0
			var from_stack=u.k==7 and (from_fort or scene.before.get(u.id,{}).get("bound",-1)>=0)
			var leave=1.-smoothstep(0.,.55,(scene.travel()*(scene.cells.size()-1)))
			var settle=smoothstep(float(scene.cells.size())-1.65,float(scene.cells.size()-1),(scene.travel()*(scene.cells.size()-1)))
			if from_fort and not b.urban():
				pos+=(deck(depart))*leave
			if from_stack and not accompanying:pos+=Vector3(1.38,0,-1.52)*leave
			if from_fort or from_stack:size_factor=lerpf(size_factor,(1.04 if b.urban() else .74) if from_fort else .61,leave)
			var to_fort=scene.ascending or b.wall_hp(u.p,hp)>0
			if to_fort and not b.urban():pos+=(deck(u.p))*settle
			if u.k==7 and (to_fort or scene.joining or accompanying):
				pos+=Vector3(1.38,0,-1.52)*settle
				size_factor=lerpf(size_factor,.74 if to_fort else .61,settle)
			elif to_fort:size_factor=lerpf(size_factor,1.04 if b.urban() else .74,settle)
			if accompanying:
				pos+=Vector3(1.38,0,-1.52)*(1.-settle)
				size_factor=.61
			angle=lerp_angle(angle,1.11*facing,settle)
			walking=scene.travel()<1.
		if charging:
			var from_fort=b.wall_hp(u.p,hp)>0
			if from_fort or u.bound>=0:
				size_factor=lerpf(.74 if from_fort else .61,1.22,smoothstep(0.,.55,scene.charge_step()))
			walking=step>.025 and step<.975
		if terrain.rolling:pos.y=terrain.contact_height(pos.x,pos.z)
		root.position=pos
		root.rotation.y=angle
		root.scale=Vector3.ONE*size_factor*style.unit_scale
		if u.k==7:
			if nodes[1] is Mounted:
				var focus=Vector3((shift.x-MID.x)*.1,0.,(shift.y-MID.y)*.1/Country.PITCH)
				nodes[1].detail=zoom>=(1.28 if nodes[1].detail else 1.38) and pos.distance_to(focus)<20.
				var clip=""
				var progress=step
				if charging:clip="冲锋"
				elif playing and attack:clip="号令" if scene.action in b.arts.RANGE or scene.action=="射将" else "进击"
				elif recoil>0.:
					clip="受击"
					progress=(step-scene.impact)/.31
				nodes[1].animate(scene.clock,walking,clip,progress)
			else:nodes[1].animate(scene.clock,walking or (hit>.15 and scene.action!="射将"))
			nodes[1].rotation.x=-.19*hit+.18*recoil
			continue
		# Auras follow the animated formation, not the destination hex.
		# Use the pre-impact roster until the attack actually lands.
		var defense=b.aura(u,list) if scene.buff_ready(u) else 0
		var command=b.command_bonus(u,list) if defense>0 else 0
		for fx in [aura_fx[id],command_fx[id]]:
			fx.position=pos+Vector3.UP*.16
			fx.scale=Vector3.ONE*(.7 if garrison else 1.)
		aura_fx[id].visible=defense>0
		command_fx[id].visible=command>0
		aura_fx[id].material_override.albedo_color=Color(.60,.95,1.,.49+.08*sin(scene.clock*2.4))
		command_fx[id].rotation.y=scene.clock*.24
		if engines.has(id):engines[id].rotation.x=0. if melee else 1.22*hit
		var horse=u.k in [4,5]
		var envelope=sin(PI*clampf(scene.travel()*5.,0.,.5)) if walking else 0.
		if walking:envelope*=smoothstep(0.,.13,1.-scene.travel())
		if rush:envelope=smoothstep(.08,.2,step)*(1.-smoothstep(scene.impact,scene.impact+.08,step))
		if medium.has(id):
			# Keep the full mesh around the lens focus. A small hysteresis avoids flicker.
			var focus=Vector3((shift.x-MID.x)*.1,0.,(shift.y-MID.y)*.1/Country.PITCH)
			var batch=crews[id] if melee and crews.has(id) else medium[id]
			if terrain.rolling:ground_rank(-1-id if melee else id,root,batch)
			var close=zoom>=(1.38 if batch.detailed else 1.48) and pos.distance_to(focus)<(17. if batch.detailed else 15.)
			var action=-1
			var phase=0.
			if playing and attack:
				action=5 if u.k==4 and b.wall_hp(scene.cell,scene.walls)>0 else 2
				phase=step
				if injured and step>scene.impact+.18:
					action=3
					phase=smoothstep(scene.impact+.18,1.,step)
			elif counter and step>scene.impact+.08:
				action=2
				phase=smoothstep(scene.impact+.08,.96,step)
			elif injured:
				action=3
				phase=minf(1.,(step-scene.impact)*scene.duration/.42)
			elif not active and readied==id and u.k in [1,2,3,5,6]:
				action=6 if u.k==3 and u.mp<=0 else 5
				phase=fposmod(scene.clock/batch.motion_data.clips[action][1],1.) if u.k==6 or action==6 else .5
			batch.pose(close,scene.clock,envelope if walking or rush else 0.,hit,recoil,false,action,phase)
		for j in nodes[1].size():
			var man=nodes[1][j]
			var stride=sin(scene.age*(21. if horse else 15.)+j*.61)*envelope
			man[0].position.y=(.65 if horse else 0.)+.094*absf(stride)+.013*sin(scene.clock*3.+id+j)
			man[0].rotation.z=.055*stride
			man[0].rotation.x=.17*hit-.24*recoil
			man[2].rotation.x=hit*(.37 if u.k==2 else .96)-.29*stride
			man[2].rotation.y=hit*(-.63 if pose_kind==0 else .0)
			man[2].position.z=uniforms[u.k+10*u.s][4].z+(.54 if u.k==2 else .13)*hit
			if man[0].mesh.has_meta("infantry_rig"):
				# Both hands follow the same shoulder pivot. Keep the grip attached
				# while lowering the spear, raising the crossbow or swinging the mace.
				man[2].position.z=0.
				match pose_kind:
					0:
						man[2].rotation.x=.84*hit-.26*stride
						man[2].rotation.y=-.51*hit
					2:
						man[2].rotation.x=.87*hit-.09*stride
						man[2].rotation.y=.29*hit
					3:
						man[2].rotation.x=.045*hit-.08*stride
						man[2].rotation.y=.32*hit
						man[0].rotation.x=-.10*hit-.24*recoil
			if u.k==1 and man[0].mesh.has_meta("shield_bash"):
				# Turn the left shoulder into the blow and keep the sword off the ground.
				man[0].rotation.y=.47*hit
				man[2].rotation.x=-.48*hit-.2*stride
				man[2].rotation.y=.33*hit
			for i in man[1].size():
				man[1][i].rotation.x=(1. if i%2 else -1.)*(1. if i<2 else -1.)*.62*stride
		if flags.has(id):flags[id].rotation.y=PI*.5+.15*sin(scene.clock*3.+id)
	if ladder_model:
		ladder_model.visible=b.ladder.present
		if ladder_model.visible:ladder_model.place(self,b.ladder)
	if b.urban():reveal_garrison()
	for node in shots:node.visible=false
	for node in debris:node.visible=false
	if not attack:return
	var dst=impact_point(scene)
	if scene.action in ["投石","射箭","射将"]:
		var stone=scene.action=="投石"
		var count=1 if stone or scene.before[scene.actor].k>=7 else 9
		for i in count:
			var q=flight(scene,i)
			if q<0. or q>=1.:continue
			var node=shots[0 if stone else i+1]
			node.visible=true
			node.position=arc_point(scene,i,q)
			if stone:node.rotation=Vector3(q*6.,q*3.,0)
			else:
				var tip=arc_point(scene,i,q+.01)
				var axis=Vector3.RIGHT if absf(node.position.direction_to(tip).y)>.98 else Vector3.UP
				node.look_at(tip,axis,true)
	if step>=scene.impact and b.wall_hp(scene.cell,scene.walls):
		var k=(step-scene.impact)/(1.-scene.impact)
		var broken=not b.wall_hp(scene.cell)
		var count=22 if broken else 7 if scene.action=="投石" else 3
		for j in count:
			var node=debris[j]
			node.visible=true
			node.scale=Vector3.ONE*(1. if broken else .55)*(1.-smoothstep(.65,1.,k))
			node.position=dst+Vector3(cos(j*2.4),0,sin(j*2.4))*k*(2.+j%5)+Vector3.UP*(k*(6+j%8)-16*k*k)
			node.rotation=Vector3(k*j,k*6,0)

func charge_point(scene,i):
	var p=scene.cells[i]
	var pos=terrain.place(p)
	if i==0:
		var fort=b.wall_hp(p,scene.walls)>0
		if fort:pos+=deck(p)
		if fort or scene.before[scene.actor].bound>=0:pos+=Vector3(1.38,0,-1.52)
	if i==scene.cells.size()-1:
		if b.occupant(p)>=0:pos+=Vector3(1.38,0,-1.52)
		var toward=terrain.place(scene.cells[i-1])-pos
		toward.y=0.
		pos+=toward.normalized()*1.45
	return pos

func impact_point(scene):
	if scene.action=="斩将":return charge_point(scene,scene.cells.size()-1)+Vector3.UP*1.38
	var dst=terrain.place(scene.cell)
	if b.ladder.posted(scene.cell):dst+=deck(scene.cell)
	if scene.action=="射将":
		return dst+(Vector3(1.38,1.4,-1.52) if b.occupant(scene.cell)>=0 else Vector3.UP*2.6)
	var dir=terrain.place(scene.before[scene.actor].p)-dst
	dir.y=0.
	var wall=b.wall_hp(scene.cell,scene.walls)>0
	if wall and b.urban():
		var h=Rampart.height(b)
		if scene.action=="射箭" and b.wall_hp(scene.cell)==b.wall_hp(scene.cell,scene.walls):return dst+deck(scene.cell)+Vector3.UP*1.4
		if scene.cell==b.gate:return dst+Vector3(-3.55,h*.53,0)
		dst.x+=Rampart.spine(scene.cell)
		return dst+Vector3.UP*h+dir.normalized()*1.76
	return dst+dir.normalized()*(2.5 if wall else 1.86 if scene.action in ["短兵","冲击","长枪","盾击"] else 0.)+Vector3.UP*(2. if wall else 1.38)

func flight(scene,i):
	var launch=.18 if scene.action=="投石" else .12+i*.009
	return (scene.time()-launch)/(scene.impact+i*.009-launch)

func arc_point(scene,i,q):
	var unit=scene.before[scene.actor]
	var stone=scene.action=="投石"
	var src=terrain.place(unit.p)+Vector3.UP*(4.4 if stone else 5. if unit.k==8 else 2.7)
	if b.ladder.posted(unit.p):src+=deck(unit.p)
	if stone and not medium.has(scene.actor) and b.on_wall(unit.p,scene.walls):src+=deck(unit.p)
	if stone and medium.has(scene.actor):
		var engine=bodies[scene.actor][0]
		var cup=Vector3(0,.786,-.174)+Vector3(0,1.733,-1.12).rotated(Vector3.RIGHT,1.20)
		src=engine.to_global(cup)
	if scene.action=="射将":
		var rider=bodies[scene.actor][0]
		src=rider.position+Vector3.UP*2.4*rider.scale.y
	var dst=impact_point(scene)
	var side=Vector3.UP.cross(dst-src).normalized()
	var height=10. if stone else 3.1+(i%3)*.51
	if unit.k==3 and b.urban():
		if b.on_wall(unit.p,scene.walls):src+=deck(unit.p)
		if b.screened(unit.p,scene.cell):height+=Rampart.height(b)+1.4
	if scene.action=="射将":height=clampf(src.distance_to(dst)*.2,1.5,6.)
	if not stone and unit.k<7:
		src+=side*(i%3-1)*1.44+src.direction_to(dst)*(floori(i/3.)-1)*1.45
		dst+=side*sin(i*2.4)*1.85+Vector3.UP*.43*cos(i*1.6)
	return src.lerp(dst,q)+Vector3.UP*height*4.*q*(1.-q)


func travel_point(scene,i,hp):
	var p=scene.cells[i]
	if scene.ascending and i==0:return terrain.place(p)
	if scene.departed and i==0:return terrain.place(p)+deck(p)
	if p==b.gate and i>0 and i+1<scene.cells.size() and b.door_step(scene.cells[i-1],scene.cells[i+1]):
		return terrain.place(p)
	return walk_point(p,hp)

func walk_point(p,hp):
	var pos=terrain.place(p)
	return pos+deck(p) if b.on_wall(p,hp) or b.ladder.posted(p) else pos

func wall_base(p):
	var pos=terrain.place(p)
	if b.urban() and p!=b.gate:pos.x+=Rampart.spine(p)
	return pos

func deck(p):
	if b.ladder.raised and p==b.ladder.foot:
		var wall=b.ladder.top
		return Vector3.UP*(terrain.place(wall).y+Rampart.height(b)-terrain.place(p).y)
	if b.urban():
		var x=0.
		if p==b.gate:x=4.1
		else:
			x=Rampart.spine(p)
			if b.city_rank==1:x+=2.04
		return Vector3(x,Rampart.height(b),0.)
	return Vector3(-1.35,1.96,2.81) if p==b.city else Vector3(0,1.42,.84)

# Only cut a local view through the intervening stone, never through
# the deck underneath a formation. Work from the actual animated positions.
func reveal_garrison():
	var view=cam.global_transform.affine_inverse()
	var eyes=[]
	for nodes in bodies:
		if not nodes or not nodes[0].visible:continue
		var v=nodes[0].position
		if v.x<17. or v.x>36. or v.y>2.:continue
		eyes.append(v+Vector3.UP*1.55)
	for parts in forts.values():
		var shell=parts[0]
		if not shell.visible:continue
		var bounds=shell.get_aabb()
		bounds.position+=shell.position
		var windows=PackedVector3Array()
		for v in eyes:
			var dir=(cam.position-v).normalized() if cinematic else cam.global_basis.z
			if bounds.grow(1.65).intersects_ray(v,dir)==null:continue
			windows.append(view*v)
			if windows.size()==4:break
		var mat=shell.material_override
		mat.set_shader_parameter("cut_count",windows.size())
		if not windows.is_empty():
			windows.resize(4)
			mat.set_shader_parameter("cut_centres",windows)
			mat.set_shader_parameter("close_lens",cinematic)
