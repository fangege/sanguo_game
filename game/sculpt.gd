extends RefCounted
# Compact vertex-colour meshes, one draw surface per rigid part.
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
var frame=Transform3D.IDENTITY
static var relief
static var muted
static func surface_atlas():
	if relief!=null:return relief
	var path="res://game/themes/medium_surface.bin"
	if not FileAccess.file_exists(path):return null
	var bytes=FileAccess.get_file_as_bytes(path)
	if bytes.size()!=256*256*4:return null
	var image=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,bytes)
	image.generate_mipmaps()
	relief=ImageTexture.create_from_image(image)
	return relief

# Gentle mineral grain for legacy rigid parts with no dedicated shader.
static func patina():
	if muted!=null:return muted
	if surface_atlas()==null:return null
	var bytes=FileAccess.get_file_as_bytes("res://game/themes/medium_surface.bin")
	var gray=PackedByteArray()
	gray.resize(256*256)
	for i in gray.size():gray[i]=224+int(bytes[4*i]*.12)
	var image=Image.create_from_data(256,256,false,Image.FORMAT_L8,gray)
	image.generate_mipmaps()
	muted=ImageTexture.create_from_image(image)
	return muted

static var paints={}
static var cache={}
func paint(c):
	if c is Color:return c
	if not paints.has(c):paints[c]=Color(c)
	return paints[c]
func quad(a,b,c,d,col):
	var n=(b-a).cross(d-a).normalized()
	if n.is_zero_approx():n=(c-b).cross(a-b).normalized()
	var i=vertices.size()
	var tint=paint(col)
	for v in [a,b,c,d]:
		vertices.append(frame*v)
		normals.append(frame.basis*n)
		colors.append(tint)
	indices.append_array([i,i+2,i+1,i,i+3,i+2])
func block(p,size,col,taper=1.):
	var a=size.x*.5
	var b=size.z*.5
	var y=Vector3.UP*size.y*.5
	var edges=[Vector3(-a,0,b),Vector3(a,0,b),Vector3(a,0,-b),Vector3(-a,0,-b)]
	var top=[]
	for j in 4:
		var l=edges[j]
		var r=edges[(j+1)%4]
		top.append(p+y+l*taper)
		quad(p-y+l,p-y+r,p+y+r*taper,p+y+l*taper,col)
	quad(top[0],top[1],top[2],top[3],col)
	quad(p-y+edges[3],p-y+edges[2],p-y+edges[1],p-y+edges[0],col)
func bar(a,b,r,col,end=-1.,sides=6):
	var delta=b-a
	if delta.length_squared()<.000001:return
	var up=delta.normalized()
	var u=up.cross(Vector3.RIGHT if absf(up.x)<.9 else Vector3.FORWARD).normalized()
	var prev=frame
	frame=frame*Transform3D(Basis(u,up,u.cross(up)),a)
	loft([[0,r,r],[delta.length(),r if end<0 else end,r if end<0 else end]],col,sides)
	frame=prev
# Each cross section contains height, two radii and optional forward and lateral offsets.
func loft(sections,col,sides=16):
	var start=vertices.size()
	var tint=paint(col)
	var rows=[]
	for ring in sections:
		var row=[]
		for i in sides:
			var t=TAU*i/sides
			row.append(Vector3(ring[1]*cos(t)+(ring[4] if ring.size()>4 else 0.),ring[0],ring[2]*sin(t)+(ring[3] if ring.size()>3 else 0.)))
		rows.append(row)
	for j in rows.size():
		for i in sides:
			var next=(i+1)%sides
			var tangent=rows[j][next]-rows[j][i-1]
			var along=rows[mini(j+1,rows.size()-1)][i]-rows[maxi(0,j-1)][i]
			vertices.append(frame*rows[j][i])
			normals.append(frame.basis*along.cross(tangent).normalized())
			colors.append(tint)
			var k=start+j*sides+i
			var l=start+j*sides+next
			if j>0:indices.append_array([k-sides,l-sides,k,l-sides,l,k])
			if i>0 and i<sides-1:
				if j==0:indices.append_array([start,l,k])
				if j==rows.size()-1:indices.append_array([k-i,k,l])
func mesh(key="standard",shader=null):
	if not cache.has(key):
		if shader:
			var sh=ShaderMaterial.new()
			sh.shader=shader
			cache[key]=sh
		else:
			var m=StandardMaterial3D.new()
			m.vertex_color_use_as_albedo=true
			m.vertex_color_is_srgb=true
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
			m.roughness=.46 if key=="metal" else .89
			if patina()!=null:
				m.albedo_texture=muted
				m.uv1_triplanar=true
				m.uv1_scale=Vector3.ONE*.82
			m.metallic=.48 if key=="metal" else 0.
			cache[key]=m
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=vertices
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_INDEX]=indices
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	result.surface_set_material(0,cache[key])
	return result
func add(parent,key="standard",shader=null):
	var m=MeshInstance3D.new()
	m.mesh=mesh(key,shader)
	parent.add_child(m)
	return m
