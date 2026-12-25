extends RefCounted
# Offline gallery derivatives. No network access, save data or account dependencies.
const DIR="res://game/gallery/"
static var roster={}
static var meshes={}
static var images={}
static var tracks={}
static var paint={}

static func lookup(person):
	if roster.is_empty():
		var path="res://data/gallery5230.json"
		if not FileAccess.file_exists(path):return []
		var src=JSON.parse_string(FileAccess.get_file_as_string(path))
		if not src is Dictionary:return []
		roster=src
	return roster.get(person,[])

static func portrait(person):
	var entry=lookup(person)
	return image(entry[0]+"-portrait") if entry.size()==2 else null

static func image(key):
	if images.has(key):return images[key]
	var path=DIR+key+".bin"
	if not FileAccess.file_exists(path):return null
	var bitmap=Image.new()
	if bitmap.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
	bitmap.generate_mipmaps()
	var texture=ImageTexture.create_from_image(bitmap)
	images[key]=texture
	return texture

static func library(key):
	if tracks.has(key):return tracks[key]
	var path=DIR+key+"-clips.bin"
	if not FileAccess.file_exists(path):return null
	var raw=FileAccess.get_file_as_bytes(path)
	if raw.size()<5:return null
	var start=4+raw.decode_u32(0)
	if start>=raw.size():return null
	var data=JSON.parse_string(raw.slice(4,start).get_string_from_utf8())
	if not data is Dictionary or not data.has_all(["joints","steps","clips"]):return null
	var w=int(data.joints)*3
	var h=(int(data.steps)+1)*data.clips.size()
	if w<3 or h<1 or start+w*h*16!=raw.size():return null
	var atlas=Image.create_from_data(w,h,false,Image.FORMAT_RGBAF,raw.slice(start))
	atlas.convert(Image.FORMAT_RGBAH)
	data.atlas=ImageTexture.create_from_image(atlas)
	data.by_name={}
	for i in data.clips.size():data.by_name[data.clips[i][0]]=i
	tracks[key]=data
	return data

static func geometry(id,near):
	var key=id+("-near" if near else "-far")
	if meshes.has(key):return meshes[key]
	var path=DIR+key+".bin"
	if not FileAccess.file_exists(path):return null
	var blob=FileAccess.get_file_as_bytes(path)
	if blob.size()<5 or blob.decode_u32(0)>16000000:return null
	var raw=blob.slice(4).decompress(blob.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	if raw.size()<8:return null
	var n=raw.decode_u32(0)
	var m=raw.decode_u32(4)
	var rig=id.begins_with("HERO-")
	if n<3 or m<3 or m%3 or raw.size()!=8+n*(64 if rig else 40)+m*4:return null
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=raw.slice(8,8+12*n).to_vector3_array()
	a[Mesh.ARRAY_NORMAL]=raw.slice(8+12*n,8+24*n).to_vector3_array()
	a[Mesh.ARRAY_COLOR]=raw.slice(8+24*n,8+40*n).to_color_array()
	var flags=0
	if rig:
		a[Mesh.ARRAY_TEX_UV]=raw.slice(8+40*n,8+48*n).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2]=raw.slice(8+48*n,8+56*n).to_vector2_array()
		a[Mesh.ARRAY_CUSTOM0]=raw.slice(8+56*n,8+64*n).to_float32_array()
		flags=Mesh.ARRAY_CUSTOM_RG_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	a[Mesh.ARRAY_INDEX]=raw.slice(raw.size()-4*m).to_int32_array()
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
	result.resource_name=key
	result.set_meta("model_id",id)
	if id.begins_with("MAP-13"):
		var bounds=result.get_aabb()
		var radius=bounds.size.x*.38
		var top=bounds.end.y
		result.set_meta("pick_bounds",[
			AABB(Vector3(-radius,0,-radius),Vector3(radius*2.,top*.35,radius*2.)),
			AABB(Vector3(-1.36,top*.35,-2.26),Vector3(2.72,top*.46,2.95))
		])
	meshes[key]=result
	return result

static func site_id(theme,c,capital,region):
	var index=["jade","hero","scroll"].find(theme)
	if index<0:return ""
	if c.type=="gate":return ["PASS-004","PASS-100","PASS-101"][index]
	if c.type=="port":return ["PORT-001","PORT-002","PORT-003"][index]
	if c.type!="city":return ""
	var tier=clampi(c.level,1,5)
	if theme=="hero":
		# MAP-135 stays on capitals at every tier and on all max-tier cities.
		return "MAP-%d"%(135 if capital else 130+tier)
	var court=capital and region in ["cd","jy","n8"]
	var plain=[8,2,5,3,104] if theme=="jade" else [116,117,119,121,124]
	var royal=[8,100,101,103 if court else 102,23 if court else 105] if theme=="jade" else [116,118,120,123 if court else 122,126 if court else 125]
	return "MAP-%03d"%(royal if capital else plain)[tier-1]

static func site(theme,id,near,renderer):
	if id=="" or id=="MAP-135":return null
	var model=geometry(id,near)
	if not model:return null
	if theme=="scroll":
		model.surface_set_material(0,renderer.masonry)
	elif model.surface_get_material(0)==null:
		var style="chique" if id.begins_with("MAP-13") else "jade"
		if not paint.has(style):
			var material=ShaderMaterial.new()
			if style=="chique":
				material.shader=preload("res://game/themes/chique.gdshader")
				material.set_shader_parameter("surface_map",preload("res://game/sculpt.gd").surface_atlas())
			else:material.shader=preload("res://game/themes/jade/keep.gdshader")
			paint[style]=material
		model.surface_set_material(0,paint[style])
	return model
