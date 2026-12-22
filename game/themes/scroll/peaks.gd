extends RefCounted
# Layered sandstone summits. Local footprint stays inside the unit disc.
const CRESTS=[
	[1.,.72,.63,.44,.38],[1.,.86,.71,.51,.39],[1.,.81,.68,.6,.39],
	[1.,.89,.78,.57,.52],[1.,.73,.64,.39,.54]]
func build(variant,far,named=false):
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var indices=PackedInt32Array()
	var sides=32 if named else 10 if far else 18
	var rings=19 if named else 7 if far else 12
	for n in (3 if far else 5):
		var phase=variant*1.37+n*2.51
		var shift=Vector3([-.09,.34,-.43,.55,-.62][n],0.,.20*sin(phase))
		var span=[.96,.62,.55,.39,.38][n]
		var height=[1.,.69,.52,.33,.27][n]*(.95+.15*sin(phase))
		if named:
			# Tai's broad crest, Hua's needles, Song's stepped escarpment,
			# northern Heng's broken ridge, southern Heng's rounded hills.
			shift.x=[-.05,.44,-.48,.74,-.76][n]
			span*=[.81,.51,.76,.68,.82][variant]
			height=CRESTS[variant][n]*(1.+.06*sin(phase))
		var start=verts.size()
		for j in range(rings+1):
			var t=float(j)/rings
			var profile=pow(maxf(0.,1.-t),.62)*(1.+.11*sin(8.*t+phase)+.17*cos(t*PI))
			if named:
				profile=pow(maxf(0.,1.-t),[.43,.42,.36,.55,.51][variant])
				profile*=1.+.05*sin(t*12.+phase)
				if variant==2:profile*=1.-.12*smoothstep(.4,.47,t)-.1*smoothstep(.7,.74,t)
			for i in sides:
				var a=TAU*i/sides
				var ridge=sin(5.*a+phase+t)+.57*cos(8.*a+t*.8)
				var radius=span*profile*(1.+.092*ridge)
				var v=Vector3(cos(a)*radius,.0,sin(a)*radius*.74)+shift
				if named:
					v.x+=.088*t*sin(phase)+.048*sin(PI*t*1.5+phase)
				else:v.x+=.28*t*sin(phase+1.2)+.09*sin(t*PI*1.5+phase)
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
