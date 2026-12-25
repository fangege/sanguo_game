extends "res://game/hex/themes/jade.gd"
# Southern highland variant. All terrain names and crossings come from Board.
const KIT="res://game/hex/qingxi.bin"
const LEAVES=preload("res://game/hex/themes/qingxi_grove.gdshader")
const BAMBOO=6
const ROCK=7
const BLOOM=8
const GRASS=9
static var models=[]
var rng=RandomNumberGenerator.new()
var batches={}
var t

func _init():
	soil=preload("res://game/hex/themes/qingxi_grass.gdshader")
	stream=preload("res://game/hex/themes/qingxi_water.gdshader")
	sky=Color("cbe9f5")
	sun=Color("fff1d2")
	ambient=.57
	sun_power=.81
	grid_tint=Color("fff3c04b")
	move_fill=Color("076e9b60")
	move_line=Color("bcfff7")

func available():
	if not models.is_empty():return true
	if not FileAccess.file_exists(KIT):return false
	var f=FileAccess.open(KIT,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="QX01" or f.get_32()!=10:return false
	var parsed=[]
	for i in 10:
		var nv=f.get_32()
		var ni=f.get_32()
		if nv<3 or ni<3 or ni%3 or f.get_position()+48*nv+4*ni>f.get_length():return false
		var data=f.get_buffer(48*nv).to_float32_array()
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		var pos=PackedVector3Array()
		var normals=PackedVector3Array()
		var colors=PackedColorArray()
		var uv=PackedVector2Array()
		for j in range(0,data.size(),12):
			pos.append(Vector3(data[j],data[j+1],data[j+2]))
			normals.append(Vector3(data[j+3],data[j+4],data[j+5]))
			colors.append(Color(data[j+6],data[j+7],data[j+8],data[j+9]))
			uv.append(Vector2(data[j+10],data[j+11]))
		a[0]=pos
		a[1]=normals
		a[Mesh.ARRAY_COLOR]=colors
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_INDEX]=f.get_buffer(4*ni).to_int32_array()
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		parsed.append(mesh)
	models=parsed
	return true

func put(id,p,size,y_scale=1.,base_height=null):
	var y=t.level(p.x,p.y) if base_height==null else base_height
	var rot=Basis(Vector3.UP,rng.randf_range(0.,TAU))
	var xf=Transform3D(rot.scaled(Vector3(size,size*y_scale,size)),Vector3(p.x,y,p.y))
	if not batches.has(id):batches[id]=[]
	batches[id].append(xf)

func flush():
	var paint=ShaderMaterial.new()
	paint.shader=LEAVES
	paint.set_shader_parameter("detail",t.noise)
	for id in batches:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=models[id]
		mm.instance_count=batches[id].size()
		for i in mm.instance_count:mm.set_instance_transform(i,batches[id][i])
		var node=MultiMeshInstance3D.new()
		node.name="Qingxi"+str(id)
		node.multimesh=mm
		node.material_override=paint
		if id>=BLOOM:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.roots.add_child(node)
	batches.clear()

func grove(p,radius,count,size):
	for j in count:
		var q=p+Vector2.from_angle(2.4*j)*radius*sqrt(float(j)/count)
		if t.waterway and absf(q.x-t.water_center(q.y))<3.6:continue
		if not t.waterway and absf(q.x-bank_center(q.y))<2.58:continue
		put(rng.randi_range(3,5),q,size*rng.randf_range(.62,1.15))

func decorate(terrain,_ground):
	t=terrain
	rng.seed=5240
	# Peaks only on blocked tiles. The open centre of every passable
	# tile stays clear for formations, mounted officers and their badges.
	for p in t.layout:
		var v=t.flat(p)
		var tile=t.layout[p]
		if tile=="山峰":
			put(rng.randi_range(0,2),v,.53,.92,t.level(v.x,v.y)*.48)
			for j in 9:
				var q=v+Vector2.from_angle(j*2.4)*3.54
				if not t.waterway or absf(q.x-t.water_center(q.y))>3.64:
					put(rng.randi_range(3,5),q,rng.randf_range(.27,.64))
		elif tile=="树林":
			for j in 8:
				var q=v+Vector2.from_angle(j*.79)*3.22
				put(3+j%3,q,.48 if q.y>v.y else .83)
		elif tile in ["山地","丘陵"]:
			var left=-1. if v.x<0. else 1.
			var angle=rng.randf_range(-1.,1.)
			var q=v+Vector2(left*cos(angle),1.22*sin(angle))*rng.randf_range(3.,3.84)
			if t.waterway and absf(q.x-t.water_center(q.y))<3.86:continue
			if tile=="山地":
				var cover=rng.randf()
				if cover<.78:put(ROCK,q,rng.randf_range(.55,1.15))
				if cover>.42:grove(q-Vector2(0,.63),.88,rng.randi_range(2,5),rng.randf_range(.35,.68))
				elif cover<.18:put(BAMBOO,q,.52)
			elif rng.randf()<.26:put(BAMBOO,q,.44)
	# Frame the board, keeping tall cliffs outside the four deployment ranks.
	for side in [-1,1]:
		for i in 4:
			var z=-33.+i*22.+side*5.
			var x=side*(65.+rng.randf_range(-1.,1.))
			if not t.waterway and side==1:x+=8.
			put((i+side+3)%3,Vector2(x,z),rng.randf_range(1.02,1.38),1.1)
			grove(Vector2(x-side*4.,z),6.,17,1.14)
		for j in 26:
			var q=Vector2(side*rng.randf_range(57.7,60.),j*3.74-47.)
			if not t.waterway and side==1:
				q.x=minf(58.,bank_center(q.y)-4.5)
				if j%4==0:continue
			grove(q,1.73,3,.78)
			if j%4==1:put(BAMBOO,q,1.06)
		for j in 18:
			var q=Vector2(j*6.4-55.,side*rng.randf_range(50.,52.))
			if t.waterway and absf(q.x)<6.:continue
			grove(q,3.,6,.82 if side>0 else 1.24)
			if side<0 and j%4==1:put(j%3,q+Vector2.UP*5.,1.6)
	if t.waterway:
		for i in 160:
			var z=rng.randf_range(-51.,51.)
			if absf(fposmod(z+15.,30.)-15.)<2.6:continue
			var x=t.water_center(z)+(1. if i%2 else -1.)*rng.randf_range(3.21,4.23)/t.style.channel_scale(z)
			var pos=Vector2(x,z)
			put(ROCK if i%3 else GRASS,pos,rng.randf_range(.22,.62))
			if i%12==1:put(BAMBOO,pos,.69)
			if i%10==0:grove(pos,1.2,3,.6)
	else:
		side_stream()
	for i in 690:
		var p=Vector2(rng.randf_range(-57.,57.),rng.randf_range(-47.,47.))
		if t.waterway and absf(p.x-t.water_center(p.y))<3.75:continue
		if absf(fposmod(p.y+15.,30.)-15.)<1.6:continue
		put(GRASS,p,rng.randf_range(.5,1.06))
		if i%13==0:put(BLOOM,p,.73)
	flush()
	t=null

# One shared elevation field. Triangles connect adjacent axial cell centres.
# Soft plateaus keep each formation stable, while the saddles join continuously.
var heights={}
func prepare_heights(layout,ground_seed):
	var phase=float(ground_seed%997)*.031
	for p in layout:
		var x=p.x+p.y*.5
		var wave=.47*sin(.84*x+.54*p.y+phase)+.36*cos(p.y*1.12-.43*x)+.17*sin(x*2.39-p.y)
		var h=.36+.31*wave
		match layout[p]:
			"丘陵":h=1.57+.61*wave
			"树林":h=.8+.42*wave
			"山地":h=2.62+.72*wave
			"山峰":h=3.01+.4*wave
			"桥梁","浅河":h=0.
		# Leave the top row below the fixed morale strip.
		heights[p]=h*(.45 if p.y==0 else 1.)

func elevation(x,z,bank_distance):
	var r=z*.1+4.
	var q=(x+51.1)/8.3-r*.5
	var base=Vector2i(floori(q),floori(r))
	var a=q-base.x
	var b=r-base.y
	var h1=heights.get(base+Vector2i.RIGHT,0.)
	var h2=heights.get(base+Vector2i.DOWN,0.)
	var h0=heights.get(base,0.)
	if a+b>1.:
		h0=heights.get(base+Vector2i.ONE,0.)
		var old=a
		a=1.-b
		b=1.-old
	var c=1.-a-b
	a*=.54+.46*a
	b*=.54+.46*b
	c*=.54+.46*c
	var y=(c*h0+a*h1+b*h2)/(a+b+c)
	# The rapid bends of the stream must not lift or sink the entire
	# adjacent hillside. Limit the rise from the water, easing into the hill.
	var cap=.395*(bank_distance-4.2)
	var blend=maxf(.42-absf(y-cap),0.)
	return maxf(0.,minf(y,cap)-blend*blend/1.68)

func bank_center(z):
	return 62.8+1.65*sin(z*.16)+.74*cos(z*.31)

# A narrow channel beyond the eastern edge of a land-only map.
# The ribbon, including both banks, is outside the last playable column.
func side_stream():
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var pos=PackedVector3Array()
	var normals=PackedVector3Array()
	var ix=PackedInt32Array()
	for i in 241:
		var z=(i-120)*.55
		var r=1.98+.37*sin(z*.36)
		for edge in [-1.34,-1.06,1.06,1.34]:
			var x=bank_center(z)+edge*r
			pos.append(Vector3(x,.158 if absf(edge)<1.1 else t.level(x,z)-.06,z))
			normals.append(Vector3.UP)
		if i<240:
			for k in range(i*4,i*4+3):ix.append_array([k,k+1,k+4,k+4,k+1,k+5])
		if i%3==0:
			var p=Vector2(bank_center(z)+r*(1.38 if i%2 else -1.38),z)
			put(ROCK if i%5 else GRASS,p,rng.randf_range(.3,.72))
	a[0]=pos
	a[1]=normals
	a[Mesh.ARRAY_INDEX]=ix
	var ribbon=t.surface(a,stream)
	ribbon.set_shader_parameter("boundary",true)
	ribbon.set_shader_parameter("moat",false)
	t.river=ribbon
