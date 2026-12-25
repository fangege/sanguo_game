extends MultiMeshInstance3D
# One instanced batch per rank. Both LODs share the same paint and motion groups.
const SURFACE=preload("res://game/themes/medium.gdshader")
const COUNTS=[12968,16030,14314,13722,21519,25365,26267]
static var cache={}
var role=-1
var detailed=false
var near_mesh
var far_mesh
var last_motion=Vector4.ZERO
var dye
var motion_data
var clip_name=""
var clip_phase=0.
static var tracks={}

# One texture per role. Rows store the 3x4 skin matrices sampled from the GLB.
static func library(k):
	if tracks.has(k):return tracks[k]
	var path="res://game/themes/medium_%d_motion.bin"%k
	if not FileAccess.file_exists(path):return null
	var raw=FileAccess.get_file_as_bytes(path)
	if raw.size()<4:return null
	var start=4+raw.decode_u32(0)
	if start>raw.size():return null
	var data=JSON.parse_string(raw.slice(4,start).get_string_from_utf8())
	if not data is Dictionary or not data.has_all(["joints","steps","clips","source"]):return null
	var width=int(data.joints)*3
	var height=(int(data.steps)+1)*data.clips.size()
	if width<3 or height<1 or start+width*height*16>raw.size():return null
	var end=start+width*height*16
	var atlas=Image.create_from_data(width,height,false,Image.FORMAT_RGBAF,raw.slice(start,end))
	atlas.convert(Image.FORMAT_RGBAH)
	data.atlas=ImageTexture.create_from_image(atlas)
	for level in ["near","far"]:
		if end+4>raw.size():return null
		var n=raw.decode_u32(end)
		end+=4
		if end+3*n>raw.size():return null
		data[level]=raw.slice(end,end+3*n)
		end+=3*n
	if k==6:load_timber(data)
	tracks[k]=data
	return data

# Optional per-vertex grain coordinates. A missing finish must not hide the unit.
static func load_timber(data):
	const PATH="res://game/themes/medium_timber.bin"
	if not FileAccess.file_exists(PATH):return
	var raw=FileAccess.get_file_as_bytes(PATH)
	if raw.size()<8 or raw.slice(0,4).get_string_from_ascii()!="OAK1":return
	var start=8+raw.decode_u32(4)
	if start<=8 or start>raw.size():return
	var timber={}
	var cursor=start
	for level in ["near","far"]:
		if cursor+4>raw.size():return
		var n=raw.decode_u32(cursor)
		cursor+=4
		if n*3!=data[level].size() or cursor+n*8>raw.size():return
		timber[level]=raw.slice(cursor,cursor+n*8).to_float32_array()
		cursor+=n*8
	if cursor!=raw.size():return
	var image=Image.new()
	if image.load_png_from_buffer(raw.slice(8,start))!=OK:return
	image.convert(Image.FORMAT_RGBA8)
	image.generate_mipmaps()
	timber.texture=ImageTexture.create_from_image(image)
	data.timber=timber

# Classify before dyeing. The old alpha stores a binary steel mask.
# Pigment RGB, joint attributes and the second UV set stay untouched.
static func surface_id(k,code,metal,y):
	if metal:return 5 if code in [0xe9b35c,0xffdc8b,0xba7446] else 4
	if (k==4 and code==0xb87a47) or (k==5 and code==0x63372c):return 3
	if code in [0x211921,0x282127,0x120e14,0x141522]:return 11
	if code==0xce8859 and k in [0,6] and y<1.29:return 12
	if code in [0x245cc1,0x142c66,0xe1d5b9,0xbd1232,0x680e23,0xeb2639,0xba061d,0x914a37,0xce8859]:return 1
	if code in [0x6f757f,0xb8cbe4]:return 4
	if code==0xbe8650:return 1 if k==6 else 6
	return 2

static func read_mesh(k,level):
	var path="res://game/themes/medium_%d_%s.bin"%[k,level]
	if cache.has(path):return cache[path]
	if not FileAccess.file_exists(path):return null
	var raw=FileAccess.get_file_as_bytes(path)
	if raw.size()<12 or raw.slice(0,4).get_string_from_ascii()!="ERA1":return null
	var n=raw.decode_u32(4)
	var m=raw.decode_u32(8)
	if n<3 or m<3 or m%3 or raw.size()!=12+n*36+m*4:return null
	if level=="near" and m!=COUNTS[k]*3:return null
	var data=library(k)
	if data==null or data[level].size()!=n*3:return null
	var rig=data[level]
	var joints=PackedVector2Array()
	joints.resize(n)
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var pos=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var uv=PackedVector2Array()
	pos.resize(n)
	normals.resize(n)
	colors.resize(n)
	uv.resize(n)
	for i in n:
		var v=12+i*12
		var w=v+12*n
		var c=12+n*24+i*4
		var u=12+n*28+i*8
		pos[i]=Vector3(raw.decode_float(v),raw.decode_float(v+4),raw.decode_float(v+8))
		normals[i]=Vector3(raw.decode_float(w),raw.decode_float(w+4),raw.decode_float(w+8))
		var code=(raw[c]<<16)|(raw[c+1]<<8)|raw[c+2]
		var kind=surface_id(k,code,raw[c+3]>127,pos[i].y)
		if k==5 and code==0x88412b and pos[i].x<-.34:kind=6
		colors[i]=Color8(raw[c],raw[c+1],raw[c+2],kind)
		uv[i]=Vector2(rig[i*3],raw.decode_float(u+4))
		joints[i]=Vector2(rig[i*3+1],rig[i*3+2]/255.)
	a[Mesh.ARRAY_VERTEX]=pos
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=joints
	a[Mesh.ARRAY_INDEX]=raw.slice(12+36*n).to_int32_array()
	for index in a[Mesh.ARRAY_INDEX]:
		if index<0 or index>=n:return null
	var model=ArrayMesh.new()
	var flags=0
	if data.has("timber"):
		a[Mesh.ARRAY_CUSTOM0]=data.timber[level]
		flags=Mesh.ARRAY_CUSTOM_RG_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
	model.resource_name="HEX-%03d-%s"%[43+k,level]
	cache[path]=model
	return model

func build(k,slots,factor,cloth):
	near_mesh=read_mesh(k,"near")
	if near_mesh==null:return false
	far_mesh=read_mesh(k,"far")
	if far_mesh==null:far_mesh=near_mesh
	role=k
	dye=Color(cloth)
	name="Medium_%03d"%(43+k)
	var mat=ShaderMaterial.new()
	mat.shader=SURFACE
	motion_data=library(k)
	mat.set_shader_parameter("bones",motion_data.atlas)
	var grain=preload("res://game/sculpt.gd").surface_atlas()
	if grain!=null:
		mat.set_shader_parameter("surface_map",grain)
		mat.set_shader_parameter("grain_scale",1.06 if k>=4 else 1.95)
	mat.set_shader_parameter("paint",Vector3(dye.r,dye.g,dye.b))
	if motion_data.has("timber"):
		mat.set_shader_parameter("wood_map",motion_data.timber.texture)
		mat.set_shader_parameter("has_timber",true)
	material_override=mat
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.use_colors=true
	batch.instance_count=slots.size()
	batch.mesh=far_mesh
	for i in slots.size():
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor),slots[i]))
		batch.set_instance_color(i,Color.WHITE)
		batch.set_instance_custom_data(i,Color(float(i)/16.,0,0,1))
	multimesh=batch
	extra_cull_margin=2.2
	play(0,0.)
	return true

func play(index,phase):
	var clip=motion_data.clips[index]
	clip_name=clip[0]
	clip_phase=clampf(phase,0.,1.)
	var offset=index*(motion_data.steps+1.)
	material_override.set_shader_parameter("row",offset+motion_data.steps*clip_phase)

func pose(close,t,stride,hit,recoil,_unloaded=false,action=-1,phase=0.):
	if detailed!=close:
		detailed=close
		multimesh.mesh=near_mesh if close else far_mesh
	last_motion=Vector4(t,stride,hit,recoil)
	if action>=0:
		play(action,phase)
	else:
		var i=1 if stride>0. else 0
		play(i,fposmod(t/motion_data.clips[i][1],1.))
