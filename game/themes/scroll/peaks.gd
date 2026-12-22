extends RefCounted
# Layered sandstone summits. Local footprint stays inside the unit disc.
func build(variant,far):
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var indices=PackedInt32Array()
	var sides=10 if far else 18
	var rings=7 if far else 12
	for n in (2 if far else 3):
		var phase=variant*1.37+n*2.51
		var shift=Vector3(.34 if n==1 else -.42 if n==2 else 0.,0.,.22*sin(phase))
		var span=.51 if n else .84
		var height=[.92,.61,.39][n]
		var start=verts.size()
		for j in range(rings+1):
			var t=float(j)/rings
			var profile=pow(maxf(0.,1.-t),.65)*(1.+.08*sin(10.*t+phase))
			for i in sides:
				var a=TAU*i/sides
				var ridge=sin(5.*a+phase+t)+.57*cos(8.*a+t*.8)
				var radius=span*profile*(1.+.092*ridge)
				var v=Vector3(cos(a)*radius,.0,sin(a)*radius*.81)+shift
				v.x+=.21*t*sin(phase+1.2)
				v.z+=.07*t*t
				if v.length()>1.:v=v.normalized()
				v.y=height*(t+.052*ridge*sin(t*PI))-.38*pow(1.-t,4.) if j else -.91
				verts.append(v)
				normals.append(Vector3.ZERO)
				if j==0:continue
				var lo=start+(j-1)*sides+i
				var next=start+(j-1)*sides+(i+1)%sides
				indices.append_array([lo,next,lo+sides])
				if j<rings:indices.append_array([next,next+sides,lo+sides])
	for i in range(0,indices.size(),3):
		var a=indices[i]
		var b=indices[i+1]
		var c=indices[i+2]
		var normal=(verts[c]-verts[a]).cross(verts[b]-verts[a]).normalized()
		for k in [a,b,c]:normals[k]+=normal
	for k in normals.size():normals[k]=normals[k].normalized()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return m
