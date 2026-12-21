extends RefCounted
const Form=preload("res://game/sculpt.gd")
const Trees=preload("res://game/themes/jade/craft.gd")
const Town=preload("res://game/citadel.gd")
const PITCH=.72
const ORIGIN=Vector2(570,413)
var style
var lens
var shift
var zoom
var peaks=[]
var wetland=[]
var waterway=true
var land_map
var layout={}
var groves=[]
var noise
var river
var rng=RandomNumberGenerator.new()
var roots
var meshes={}

static func flat(p):
	return Vector2((p.x+p.y*.5)*8.3-51.1,(p.y-4)*10.)

static func bank(z):
	return .775-2.075*cos(z*PI*.1)

func water_center(z):
	return bank(z)+style.channel_offset(z) if style else bank(z)

func level(x,z):
	var d=absf(x-water_center(z)) if waterway else 999.
	if waterway and d<5. and style:d*=style.channel_scale(z)
	var h=.08*sin(x*.62)*sin(z*.42)+.055*cos(x*.93+z*.74)
	if d<4.2:h-=1.4*(1.-smoothstep(2.32,4.2,d))
	for v in peaks:
		var dx=(v.x-x)*.23
		var dz=(v.z-z)*.19
		var r=dx*dx+dz*dz
		if r<1.0:h+=v.y*(1.-r)*(1.-r)*(.95+.09*sin(x*2.7+z))
	for v in wetland:
		var r=Vector2(x,z).distance_squared_to(v)/36.
		if r<1.:h-=.22*(1.-r)
	return h

func place(p):
	var q=flat(p)
	return Vector3(q.x,.22 if waterway and absf(q.x-bank(q.y))<1. and p.y in [1,4,7] else maxf(-.27,level(q.x,q.y)),q.y)

func project(v):
	if lens:return shift+(lens.unproject_position(v)/1.5-style.region.size*.5)/zoom
	return ORIGIN+Vector2(v.x,v.z*PITCH-v.y*sqrt(1.-PITCH*PITCH))*10.

func add_mesh(m,v,scale_=1.,angle=0.):
	var item=MeshInstance3D.new()
	item.mesh=m
	item.position=v
	item.scale=Vector3.ONE*scale_
	item.rotation.y=angle
	roots.add_child(item)
	return item

func surface(a,shader,soil=false):
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("detail",noise)
	if soil:
		mat.set_shader_parameter("layout_map",land_map)
		mat.set_shader_parameter("waterway",waterway)
		style.ground_detail(mat)
	mesh.surface_set_material(0,mat)
	var node=add_mesh(mesh,Vector3.ZERO)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mat

func ground():
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var vertices=PackedVector3Array()
	var index=PackedInt32Array()
	var normals=PackedVector3Array()
	const W=321
	const H=281
	for y in H:
		var z=(y-140)*.4+minf(0.,y-17.)*4.-minf(0.,263.-y)*1.6
		for x in W:
			var u=(x-160)*.4+minf(0.,x-14.)*3.4-minf(0.,306.-x)*3.4
			vertices.append(Vector3(u,level(u,z),z))
			if x<W-1 and y<H-1:
				var k=x+W*y
				index.append_array([k,k+1,k+W,k+W,k+1,k+W+1])
	for i in vertices.size():
		var e=vertices[i+int(i%W<W-1)]-vertices[i-int(i%W>0)]
		var s=vertices[i+W*int(i<W*(H-1))]-vertices[i-W*int(i>=W)]
		normals.append(s.cross(e).normalized())
	a[0]=vertices
	a[1]=normals
	a[Mesh.ARRAY_INDEX]=index
	surface(a,style.soil,true)
	if not waterway:return
	a[0]=PackedVector3Array([Vector3(-6,-.36,-124),Vector3(8,-.36,-124),Vector3(-6,-.36,84),Vector3(8,-.36,84)])
	a[1]=PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
	a[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,2,1,3])
	river=surface(a,style.stream)

func bridge():
	var q=Form.new()
	for i in 23:
		q.block(Vector3((i-11)*.4,.1,0),Vector3(.38,.21,3.65),["bc8650","995934","ab7043"][i%3])
	for sign_z in [-1,1]:
		var z=sign_z*1.72
		for x in [-4,-2,0,2,4]:
			q.bar(Vector3(x,-1.7,z),Vector3(x,1.06,z),.14,"633820",.13,8)
			q.bar(Vector3(x,.79,z),Vector3(x,.92,z),.158,"d5aa60")
		for y in [-.13,.53,.97]:q.block(Vector3(0,y,z),Vector3(8.65,.105,.112),"784328")
	return q.mesh()

func cluster(p):
	for j in 17:
		var angle=j*2.4
		var d=sqrt(j)*.87
		var v=p+Vector2.from_angle(angle)*d
		if waterway and absf(v.x-bank(v.y))<3.48:continue
		var kind=4 if j%4==0 else (2 if j==7 else j%2)
		if not meshes.has(kind):meshes[kind]=Trees.new().make_piece(kind,false)
		var size=(1.34-.115*d)*rng.randf_range(.8,1.13)
		add_mesh(meshes[kind],Vector3(v.x,level(v.x,v.y),v.y),size,angle)

func tile_at(q):
	var y=clampi(roundi(q.y/10.+4.),0,8)
	var x=clampi(roundi((q.x+51.1)/8.3-(y%2)*.5),0,12)
	return layout.get(Vector2i(x-(y>>1),y),"平地")

func build(parent,b):
	roots=parent
	layout=b.land
	waterway=b.land.values().has("浅河")
	var mask=Image.create(156,144,false,Image.FORMAT_RGB8)
	for y in 144:
		for x in 156:
			var q=Vector2((x+.5)/156.*130.-65.,(y+.5)/144.*100.-50.)
			var t=tile_at(q)
			mask.set_pixel(x,y,Color(float(t=="丘陵"),float(t in ["山地","山峰"]),float(t=="沼泽")))
	mask.generate_mipmaps()
	land_map=ImageTexture.create_from_image(mask)
	rng.seed=739
	var f=FastNoiseLite.new()
	f.frequency=.056
	f.fractal_octaves=5
	var img=f.get_seamless_image(256,256,false,false,.2)
	var detail=Image.create(256,256,false,Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:detail.set_pixel(x,y,Color(img.get_pixel(x,y).r,img.get_pixel(y,255-x).r,img.get_pixel((x+87)%256,(y+35)%256).r))
	detail.generate_mipmaps()
	noise=ImageTexture.create_from_image(detail)
	var span=bridge()
	for p in b.land:
		var v=flat(p)
		match b.land[p]:
			"丘陵","山地","山峰":peaks.append(Vector3(v.x,5.6 if b.land[p]=="山峰" else 3.2 if b.land[p]=="山地" else 1.65,v.y))
			"沼泽":wetland.append(v)
			"树林":groves.append(v)
			"桥梁":add_mesh(style.crossing(span,p.y),Vector3(v.x,0,v.y))
	ground()
	if style.decorate(self,b.spec.get("ground",0)):return
	crags()
	if b.spec.get("ground",0)==0:farmland()
	for v in groves:cluster(v)
	for v in [Vector2(-54,46),Vector2(44,47),Vector2(53,-46),Vector2(-42,-47)]:cluster(v)
	var q=Form.new()
	for i in 4700:
		var x=rng.randf_range(-58,58)
		var z=rng.randf_range(-49,49)
		var d=absf(x-bank(z)) if waterway else 999.
		if absf(fposmod(z+15.,30.)-15.)<1.9:continue
		var h=level(x,z)
		if d<2.66:continue
		q.frame.origin=Vector3(x,h-.04,z)
		if tile_at(Vector2(x,z))=="沼泽":
			for j in 3:q.bar(Vector3(j*.12,0,0),Vector3(j*.12+.09,.45+.2*sin(i+j),.06),.027,"6e7540",.014,4)
		elif d<3.9 or h>2.:
			var r=rng.randf_range(.08,.38)
			q.loft([[-.21,r,r],[r*.64,r*.8,r*.64],[r,.05,.1]],"928367" if i%2 else "726c62",5)
		elif i%4==0:
			q.bar(Vector3.ZERO,Vector3(.07,.24,0),.056,"7d9036",.018,3)
			q.block(Vector3(.07,.24,0),Vector3(.108,.052,.11),"f4d15d" if i%3 else "eee8dc")
		else:
			for j in 3:
				var v=Vector3(.07*j,0,0)
				var tip=v+Vector3((j-1)*.12,.15+.17*absf(sin(i+j)),.05)
				q.quad(v,v+Vector3.RIGHT*.072,tip,tip,"98a743" if i%2 else "728539")
	q.add(roots)

func fort(city):
	if city:return Town.new().make("city",4,0,true)
	var q=Town.new()
	for i in 36:
		var t=TAU*i/36.
		var v=Vector3(cos(t),0,sin(t))*3.15
		if v.z>2.65 and absf(v.x)<1.17:continue
		q.bar(v-Vector3.UP*.43,v+Vector3.UP*1.63,.285,"724027" if i%2 else "915330",.24,7)
		q.bar(v+Vector3.UP*1.63,v+Vector3.UP*1.99,.23,"d7ad76",.015,7)
	q.block(Vector3(0,1.14,-1.23),Vector3(2.44,2.44,2.12),"693926")
	q.hall(Vector3(0,2.34,-1.23),1.14,.91,1,true)
	return q.mesh()

func debris():
	var q=Form.new()
	for i in 72:
		var v=Vector2.from_angle(2.4*i)*sqrt(i)*.437
		q.frame=Transform3D(Basis(Vector3.UP,i*1.7)*Basis(Vector3.RIGHT,sin(i)*.47),Vector3(v.x,.1+.45*absf(sin(i)),v.y))
		q.block(Vector3.ZERO,Vector3(.88,.52,.57),"867864" if i%3 else "625c55")
	return q.mesh()

func flag(side):
	var q=Form.new()
	q.bar(Vector3.ZERO,Vector3.UP*3.93,.058,"493022")
	q.bar(Vector3.UP*3.94,Vector3.UP*4.31,.123,"dda743",.008)
	for i in 12:
		var l=Vector3(-.14*i,3.8-.017*i,.16*sin(i*.57))
		var r=Vector3(-.14*(i+1),3.8-.017*(i+1),.16*sin((i+1)*.57))
		for pair in [[0.,.09],[.09,1.21],[1.21,1.3]]:
			q.quad(l-Vector3.UP*pair[0],r-Vector3.UP*pair[0],r-Vector3.UP*pair[1],l-Vector3.UP*pair[1],style.flags[side] if pair[0]==.09 else "edb654")
	return q.mesh()

func crags():
	if not peaks.any(func(v):return v.y>=4.5):return
	var q=Form.new()
	for v in peaks:
		if v.y<4.5:continue
		for i in 12:
			var a=i*2.4
			var x=v.x+cos(a)*sqrt(i)*.83
			var z=v.z+sin(a)*sqrt(i)*1.01
			var y=level(x,z)
			var r=rng.randf_range(.85,1.58)
			var h=rng.randf_range(1.16,2.52)
			q.frame=Transform3D(Basis(Vector3.UP,a),Vector3(x,y-.22,z))
			q.loft([[-3.4,r*1.21,r*1.13],[.16,r,r*.79],[h*.6,r*.73,r*.56,.13,.26],[h,.19,.23,.26,.43]],["625c55","807771","9e9181","77716a"][i%4],6)
	var ridge=q.add(roots,"hex_crags",preload("res://game/themes/jade/ridge.gdshader"))
	var mat=ridge.mesh.surface_get_material(0).duplicate()
	mat.set_shader_parameter("details",noise)
	ridge.material_override=mat

func farmland(with_camps=false):
	var q=Form.new()
	for s in [-1,1]:
		for t in [-1,1]:
			if with_camps and s!=t:continue
			var center=Vector3(s*44,0,t*44.85)
			for i in 3:
				var p=center+Vector3((i-1)*7,0,0)
				q.frame=Transform3D(Basis(Vector3.UP,s*.14),p)
				for k in 18:
					q.block(Vector3(-2.87+k*.34,.015,0),Vector3(.28,.29,5.86),style.crop_colors[i])
				for j in [-1,1]:
					for k in 5:
						var u=Vector3(k*1.48-3.,0,j*3.)
						q.bar(u,u+Vector3.UP*.71,.071,"795130")
					for y in [.27,.58]:q.block(Vector3(0,y,j*3.),Vector3(6.,.06,.08),"966538")
			for i in 2:
				q.frame.origin=center+Vector3(-8.1*s+i*1.57,.1,1.6*t)
				q.loft([[-.1,.78,.7],[.9,.7,.62],[1.83,.08,.08]],"dda844",9)
				q.loft([[.78,.74,.66],[.9,.72,.64]],"9b6021",9)
	q.add(roots)

func engine():
	var q=Form.new()
	for d in [-1,1]:
		q.block(Vector3(d*.71,.54,.19),Vector3(.17,.18,2.99),"694122")
		for z in [-.81,1.15]:
			var v=Vector3(d*.86,.52,z)
			q.bar(v,v+Vector3.RIGHT*.17*d,.5,"3b271f",.5,16)
			for j in 8:
				var a=j*PI*.25
				var o=v+Vector3.RIGHT*.18*d
				q.bar(o,o+Vector3(0,.41*cos(a),.41*sin(a)),.044,"ce9451")
			q.bar(v,v+Vector3.RIGHT*.27*d,.122,"d5a261")
			q.bar(Vector3(d*.71,.58,z),Vector3(d*.53,2.26,.09),.12,"be8340",.096,6)
		q.bar(Vector3(d*.73,.57,-1.23),Vector3(d*.5,2.26,.09),.043,"deb679")
	for z in [-.81,1.15]:q.block(Vector3(0,.54,z),Vector3(1.74,.19,.18),"724521")
	q.bar(Vector3(-.84,2.26,.09),Vector3(.84,2.26,.09),.12,"403731")
	return q.mesh()

func lever():
	var q=Form.new()
	q.frame=Transform3D(Basis(Vector3.RIGHT,.63),Vector3.ZERO)
	q.block(Vector3(0,0,-.55),Vector3(.19,.21,3.61),"895023")
	q.block(Vector3(0,0,1.05),Vector3(.64,.77,.53),"725135")
	q.loft([[.08,.32,.37,-2.14],[.24,.5,.5,-2.14]],"563921",10)
	q.loft([[.15,.22,.21,-2.14],[.48,.41,.42,-2.14],[.79,.16,.17,-2.14]],"605952",10)
	return q.mesh()
