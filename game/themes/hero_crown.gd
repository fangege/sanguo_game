extends RefCounted
# A shared layered canopy. Each spray slopes outwards so it also reads from above.
func make(pine):
	var v=PackedVector3Array()
	var uv=PackedVector2Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var idx=PackedInt32Array()
	var rng=RandomNumberGenerator.new()
	rng.seed=231 if pine else 478
	for tier in (5 if pine else 4):
		var t=tier/(4. if pine else 3.)
		var radius=(.59-.37*t) if pine else (.57-.26*t*t)
		var count=8-tier
		for j in count:
			var a=j*TAU/count+tier*2.4+rng.randf_range(-.12,.12)
			var ray=Vector3(cos(a),0,sin(a))
			var tangent=ray.cross(Vector3.UP)
			var root=Vector3.UP*(-.13+t*.74 if pine else -.28+t*.69)-ray*.064
			var tip=root+ray*radius*rng.randf_range(.9,1.09)+Vector3.UP*((-.32+.33*t) if pine else (.07+.15*t))
			var width=radius*(.64+.29*t)
			var tilt=rng.randf_range(-.06,.06)
			var wing=tangent*width+Vector3.UP*tilt
			var i=v.size()
			v.append_array([root-wing,tip-wing,tip+wing,root+wing])
			var left=.005 if pine else .505
			var right=left+.49
			uv.append_array([Vector2(left,.994),Vector2(left,.006),Vector2(right,.006),Vector2(right,.994)])
			var shade=(.51+.47*t)*rng.randf_range(.87,1.06)
			for k in 4:
				normals.append((Vector3.UP+ray*.65+tangent*(.27 if k>=2 else -.27)).normalized())
				colors.append(Color.WHITE*Color(shade,shade,shade,1))
			idx.append_array([i,i+1,i+2,i,i+2,i+3])
	# Crossed interior sprays connect the rings at low camera angles.
	for k in 3:
		var span=Vector3.RIGHT.rotated(Vector3.UP,PI*k/3.)*(.235 if pine else .32)
		var top=Vector3.UP*(.75 if pine else .625)
		var low=Vector3.DOWN*.42
		var i=v.size()
		v.append_array([low-span,top-span,top+span,low+span])
		var left=.005 if pine else .505
		uv.append_array([Vector2(left,.99),Vector2(left,.01),Vector2(left+.49,.01),Vector2(left+.49,.99)])
		for j in 4:
			normals.append(Vector3.UP)
			colors.append(Color.WHITE.darkened(.27))
		idx.append_array([i,i+1,i+2,i,i+2,i+3])
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return mesh
