extends RefCounted
const Form=preload("res://game/sculpt.gd")
const Town=preload("res://game/citadel.gd")
func trees(f):
	var rng=RandomNumberGenerator.new()
	rng.seed=7487
	# Repeated pine and broadleaf silhouettes share meshes and transforms.
	for j in 4:
		var q=Form.new()
		q.bar(Vector3.ZERO,Vector3(0,3,0),.17,"503522",.085)
		for k in 6:
			var a=k*2.4
			var v=Vector3(cos(a),0,sin(a))*(.83 if j%2 else .25)
			v.y=1.4+k*.41
			q.bar(Vector3(0,v.y-.7,0),v,.072,"593928",.022)
			var r=(1.25-k*.116)
			q.frame=Transform3D(Basis(Vector3.UP,a),v)
			q.loft([[-.35,r*.5,r*.49],[0,r,r],[.44,r*.7,r*.64],[1.14 if j%2==0 else .8,.08,.08]],Color(["244330","376537","6e752e","486136"][j]).lightened(k*.026),9)
			q.frame=Transform3D.IDENTITY
		var mesh=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.mesh=q.mesh()
		mesh.instance_count=128
		var node=MultiMeshInstance3D.new()
		node.multimesh=mesh
		f.add_child(node)
		for i in 128:
			var v=Vector2(rng.randf_range(-93,93),rng.randf_range(-58,58))
			if absf(v.y)<50 and absf(v.x)<81:
				v=Vector2([-56.,-26.,28.,57.][i%4],[-40.,40.,-40.,40.][(i/4)%4])+Vector2(rng.randf_range(-9,9),rng.randf_range(-6,6))
				if i%4==2 and f.battle.siege:v.x=43.
			var size=rng.randf_range(.56,1.55)
			mesh.set_instance_transform(i,Transform3D(Basis(Vector3.UP,i*1.13).scaled(Vector3.ONE*size),f.pt(v,-.24)))
	if not f.battle.siege:
		var q=Form.new()
		for i in 235:
			var v=Vector2(rng.randf_range(3.8,5.6)*(-1 if i%2 else 1),rng.randf_range(-50,50))
			if absf(v.y-f.battle.lane(v))<6:continue
			q.frame=Transform3D(Basis(Vector3.UP,float(i)),f.pt(v))
			q.loft([[-.1,.43,.35],[.12,.31,.32],[rng.randf_range(.17,.47),.19,.17]],"827b65",6)
			for k in 4:
				q.bar(Vector3(.3,0,0),Vector3(rng.randf_range(.1,.67),rng.randf_range(.35,1.2),rng.randf_range(-.4,.4)),.045,"b5ac58",.008,3)
		q.add(f)
func fort(f):
	var wall=Town.new()
	var gate=Form.new()
	var x=f.battle.barrier
	for d in [-1,1]:
		for j in range(1,4):
			var id=d*j
			var section=Town.new()
			var center=Vector3(x,0,f.battle.middle(id))
			var span=f.battle.SPAN
			section.block(center+Vector3.UP*2.32,Vector3(3.,4.64,span),"777361")
			for row in 8:
				section.block(center+Vector3.UP*(.55*row+.37),Vector3(3.04,.065,span),"5b574b")
			for k in 8:
				section.block(center+Vector3(0,4.94,(k-3.5)*span/8.),Vector3(2.91,.65,1.05),"ada489")
			var p=Vector3(x,0,[0.,9.,30.,47.][j]*d)
			section.block(p+Vector3.UP*2.55,Vector3(5.6,5.1,5.1),"8c806a",.9)
			section.hall(p+Vector3.UP*5.1,2.25,2.,2,true)
			f.segments[id]=section.add(f,"masonry",preload("res://game/masonry.gdshader"))
		for i in 8:
			gate.block(Vector3(x,2.35,d*(i+.5)*.81),Vector3(.69,4.7,.8),"853923" if i%2 else "742e21")
			for h in [1.,2.3,3.6]:
				gate.bar(Vector3(x-.51,h,d*(i+.5)*.81),Vector3(x+.51,h,d*(i+.5)*.81),.096,"ecbf76")
	for h in [.32,1.7,3.,4.33]:gate.block(Vector3(x,h,0),Vector3(.85,.17,13),"403637")
	wall.frame=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(x,4.7,0))
	wall.block(Vector3.ZERO,Vector3(14,.32,3.8),"613829")
	wall.hall(Vector3(0,.16,0),5.2,1.74,2,true)
	wall.add(f,"masonry",preload("res://game/masonry.gdshader")).name="RampartRoof"
	f.door=gate.add(f)
	var marker=Form.new()
	var post=f.pt(f.battle.post)
	marker.bar(post,post+Vector3.UP*4.8,.084,"4a3323")
	marker.block(post+Vector3(.98,3.77,0),Vector3(2.,1.43,.11),"e9af45")
	marker.block(post+Vector3(.98,3.77,0),Vector3(.73,.74,.15),"903622")
	marker.add(f)
	var town=MeshInstance3D.new()
	town.mesh=Town.new().make("city",3,0,true)
	town.position.x=signf(x)*92.
	town.scale=Vector3.ONE*1.91
	f.add_child(town)
