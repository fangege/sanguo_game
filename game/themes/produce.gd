extends RefCounted
# Ground decoration only. A single shared mesh per resource and palette.
const Form=preload("res://game/sculpt.gd")
var models={}
var plots={}
var wind={}
var clearings={}
var signature=[]

func types(s,c):
	var result=[]
	var d=s.corps.db.cities[c.id]
	for kind in ["iron","horses","wood"]:
		if d[kind]>=4:result.append(kind)
	if d.get("commerce",0)>=4:result.append("market")
	if d.get("agri",0)>=4:
		result.append("rice" if s.point(c.p).y>360 else "wheat")
	return result

func reserved(w,p):
	for q in clearings.get(w.chunk(p),[]):
		if p.distance_squared_to(q)<35.:return true
	return false

func suitable(w,p,r):
	var s=w.sim
	var i=s.nearest(p)
	if s.cells[i]=="~" or s.terrain_at(i)==3 or i in s.state.buildings:return false
	if w.staging_area(p):return false
	var y=w.ground(p)
	if y-w.level(p)<.06:return false
	var dx=(w.ground(p+Vector2.RIGHT*r)-w.ground(p-Vector2.RIGHT*r))/(2.*r)
	var dz=(w.ground(p+Vector2.DOWN*r)-w.ground(p-Vector2.DOWN*r))/(2.*r)
	if absf(dx)+absf(dz)>.32:return false
	for j in 8:
		var q=p+Vector2.from_angle(PI*j/4.)*r
		var h=w.ground(q)
		if h-w.level(q)<.045 or absf(h-y-dx*(q.x-p.x)-dz*(q.y-p.y))>.36 or w.staging_area(q):return false
	for a in [i]+s.links[i]:
		for b in s.links[a]:
			if s.roads.has(s.edge(a,b)) and Geometry2D.get_closest_point_to_segment(p,s.point(a),s.point(b)).distance_squared_to(p)<39.:return false
	return Vector2(dx,dz)

func prepare(w):
	var s=w.sim
	var stamp=[s.state.era,s.state.buildings.keys()]
	for c in s.cities.values():stamp.append(c.level)
	if stamp==signature:return false
	signature=stamp
	plots.clear()
	clearings.clear()
	for i in s.cities:
		var c=s.cities[i]
		var center=s.point(i)
		for kind in types(s,c):
			for j in 1536:
				var attr="commerce" if kind=="market" else "agri" if kind in ["rice","wheat"] else kind
				var size=(1. if j<192 else .74 if j<384 else .55)*(1. if s.corps.db.cities[c.id][attr]==5 else .84)
				var p=center+Vector2.from_angle(i*.83+j*2.39996)*(14.8+(9. if j>=1152 else 0.)+floori((j%192)/32.)*3.15)
				var slope=suitable(w,p,4.7*size)
				if slope is bool:continue
				if not plots.has(i):plots[i]=[]
				plots[i].append([kind,p,size,slope])
				var k=w.chunk(p)
				for x in range(k.x-1,k.x+2):
					for y in range(k.y-1,k.y+2):
						var key=Vector2i(x,y)
						if not clearings.has(key):clearings[key]=[]
						clearings[key].append(p)
				break

	return true

func attach(w,parent,i):
	var hero=w.style_pack.renderer=="hero"
	for site in plots.get(i,[]):
		var key=[site[0],hero]
		if not models.has(key):models[key]=make(site[0],hero)
		var node=MeshInstance3D.new()
		node.name="Produce_%s_%d"%[site[0],i]
		node.mesh=models[key]
		if not w.light_mode and site[0] in ["horses","rice","wheat","market"]:
			var herd=site[0]=="horses"
			var shader_key=site[0] if site[0]=="market" else herd
			if not wind.has(shader_key):
				var mat=ShaderMaterial.new()
				mat.shader=preload("res://game/themes/pasture.gdshader")
				mat.set_shader_parameter("herd",herd)
				mat.set_shader_parameter("market",site[0]=="market")
				wind[shader_key]=mat
			node.material_override=wind[shader_key]
			node.extra_cull_margin=1.5
		node.position=w.at(site[1])
		var slope=site[3]
		var normal=Vector3(-slope.x,1.,-slope.y/w.BASE).normalized()
		node.basis=Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,.27*sin(i*1.7)).scaled(Vector3.ONE*site[2])
		node.visibility_range_end=155. if w.light_mode else 265.
		parent.add_child(node)

func make(kind,hero):
	var q=Form.new()
	var hinges=PackedVector2Array()
	var parts=PackedVector2Array()
	var oak="784022" if hero else "73513b"
	match kind:
		"market":
			for j in 3:
				var p=Vector3(-2.25+j*2.25,0,-1.2 if j!=1 else .9)
				q.block(p+Vector3.UP*.36,Vector3(1.93,.78,1.3),oak)
				for x in [-.81,.81]:
					q.bar(p+Vector3(x,0,0),p+Vector3(x,2.,0),.07,oak)
				for k in 5:
					q.block(p+Vector3((k-2)*.43,1.95,0),Vector3(.44,.17,2.),"ffdd9b" if k%2 else ["b43624","296c69","d57b24"][j])
					q.block(p+Vector3((k-2)*.36,.87,.35),Vector3(.28,.25,.49),"ebad45" if k%2 else "a45628")
			q.bar(Vector3(2,0,1.5),Vector3(2,3.2,1.5),.075,oak)
			q.block(Vector3(2.61,2.84,1.5),Vector3(1.24,.7,.08),"c53221")
			q.block(Vector3(-2,.69,1.5),Vector3(1.7,.63,1.),oak)
			for z in [1.,2.]:q.bar(Vector3(-2,.46,z-.08),Vector3(-2,.46,z+.08),.48,"40291b",.48,10)
		"iron":
			# Stepped open pit with exposed hematite seams and a timber hoist.
			for i in 16:
				if i in [3,4,5]:continue
				var a=TAU*i/16.
				q.frame=Transform3D(Basis(Vector3.UP,-a),Vector3(cos(a),0,sin(a))*2.78)
				var h=1.35+.46*sin(i*1.8)
				q.block(Vector3(0,h*.5-.34,0),Vector3(1.46,h+.35,1.36),"995138" if hero else "92634b",.85)
				q.block(Vector3(-.84,.12,0),Vector3(.86,.86,1.08),"b88a5e",.92)
				q.block(Vector3(-.49,h-.2,0),Vector3(.73,.45,1.11),"495569" if i%2 else "343c47",.62)
			q.frame=Transform3D.IDENTITY
			q.loft([[-.3,1.82,1.82],[.19,1.76,1.76]],"493934",16)
			for x in [-1,1]:
				q.bar(Vector3(x,-.3,2.1),Vector3(.75*x,2.58,2.1),.13,oak)
				q.bar(Vector3(x,.3,2.1),Vector3(x,.28,3.8),.07,"473529")
			q.bar(Vector3(-1.3,2.58,2.1),Vector3(1.3,2.58,2.1),.16,"c89251")
			q.bar(Vector3(0,2.58,2.1),Vector3(0,1.27,2.1),.04,"372722")
			q.block(Vector3(0,1.12,2.1),Vector3(.73,.53,.69),"545b62",1.24)
		"wood":
			q.block(Vector3(-1.34,.64,-.9),Vector3(3.2,1.93,2.51),oak)
			for side in [-1,1]:
				q.frame=Transform3D(Basis(Vector3.RIGHT,side*.54),Vector3(-1.34,2.,-.9+side*.77))
				q.block(Vector3.ZERO,Vector3(3.78,.22,1.94),"913d21" if hero else "425760")
			q.frame=Transform3D.IDENTITY
			q.block(Vector3(-1.34,.68,.38),Vector3(.86,1.48,.08),"382317")
			for j in 3:
				for x in 4-j:
					var v=Vector3(1.07+x*.69+j*.34,.32+j*.58,0)
					q.bar(v-Vector3.BACK*2.,v+Vector3.BACK*1.87,.34,oak,.34,9)
					q.bar(v+Vector3.BACK*1.87,v+Vector3.BACK*1.92,.28,"f6c784",.28,9)
			for j in 3:
				var v=Vector3(j*1.26-2.85,0,2.+.55*sin(j*4.))
				q.bar(v-Vector3.UP*.3,v+Vector3.UP*.52,.42,oak,.32)
				q.bar(v+Vector3.UP*.52,v+Vector3.UP*.56,.31,"e1ac68")
			q.bar(Vector3(-2.85,.56,2),Vector3(-2.45,1.52,2),.07,"d4995b")
			q.block(Vector3(-2.49,1.43,2),Vector3(.51,.32,.11),"98a2aa")
		"horses":
			for j in 4:
				var coat=(["ad5028","fff2cd","482319","da833e"] if hero else ["984c2c","efddb9","533229","c28549"])[j]
				q.frame=Transform3D(Basis(Vector3.UP,[.35,-.34,.07,.63][j]),[Vector3(-2,0,-1.6),Vector3(1.14,0,-2),Vector3(-1,0,1.2),Vector3(2.,0,1.)][j])
				q.loft([[.75,.59,.22],[1.04,.98,.44],[1.52,.91,.38],[1.65,.65,.22]],coat,10)
				for k in 4:
					var hip=Vector3(.61 if k%2 else -.61,1.15,.22 if k<2 else -.22)
					var foot=hip+Vector3(.18*sin(k+j),-1.23,0)
					q.bar(hip,foot,.16,coat,.065)
					q.bar(foot,foot+Vector3.UP*.26,.087,"302421")
				var start=q.vertices.size()
				var head=Vector3(1.24,.96,0) if j==2 else Vector3(1.,2.15,0)
				q.bar(Vector3(.56,1.27,0),head,.38,coat,.23)
				q.bar(head,head+Vector3(.47,-.32,0),.24,coat,.14)
				q.bar(head-Vector3(.12,0,0),head+Vector3(-.17,.33,0),.1,coat,.015)
				q.bar(Vector3(.34,1.58,0),head+Vector3(-.16,.11,0),.13,"302421")
				var tail=q.vertices.size()
				q.bar(Vector3(-.82,1.49,0),Vector3(-1.27,.42,.18),.15,"302421",.065)
				var first=hinges.size()
				hinges.resize(q.vertices.size())
				parts.resize(q.vertices.size())
				for idx in range(first,q.vertices.size()):
					hinges[idx]=Vector2.ZERO
					parts[idx]=Vector2.ZERO
					if idx<start:continue
					var anchor=q.frame*(Vector3(.45,1.32,0) if idx<tail else Vector3(-.82,1.49,0))
					hinges[idx]=Vector2(anchor.x,anchor.z)
					parts[idx]=Vector2(q.frame.basis.get_euler().y,(j+1) if idx<tail else -(j+1))
		_:
			var rice=kind=="rice"
			q.block(Vector3(0,-.17,0),Vector3(7.6,.59,5.9),"896039")
			for side in [-1,1]:
				q.frame=Transform3D(Basis.IDENTITY,Vector3(1.83*side,0,0))
				q.block(Vector3.UP*.14,Vector3(3.41,.1,5.48),"639e97" if rice else "a9782d")
				for j in 8:
					var col=(["81b641","bbce58"] if rice else (["d78326","ffcd43"] if hero else ["d89b2a","ffdc6b"]))[j%2]
					q.block(Vector3(j*.41-1.44,.32,0),Vector3(.29 if rice else .39,.33 if rice else .54,5.16),col,.62)
					for k in 8:
						var p=Vector3(j*.41-1.44,.41,k*.66-2.28)
						q.bar(p,p+Vector3(.09,.24+.1*sin(k+j),0),.066,col,.025,4)
	var model=q.mesh()
	if kind!="horses":return model
	var a=model.surface_get_arrays(0)
	a[Mesh.ARRAY_TEX_UV]=hinges
	a[Mesh.ARRAY_TEX_UV2]=parts
	var tagged=ArrayMesh.new()
	tagged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	tagged.surface_set_material(0,model.surface_get_material(0))
	return tagged
