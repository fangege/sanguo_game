extends Node3D

# The rail assembly runs along local +X. Length changes only at deployment.
var rails=Node3D.new()
var platform=Node3D.new()
var bridge=Node3D.new()
var supports=Node3D.new()
var cart=Node3D.new()
var oak=finish("82502e")
var edge=finish("d09853")
var iron=finish("343840")
var brass=finish("e8b15f")

func finish(html):
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(html)
	mat.roughness=.86
	return mat

func plank(parent,at,size,mat):
	var node=MeshInstance3D.new()
	var box=BoxMesh.new()
	box.size=size
	node.mesh=box
	node.material_override=mat
	parent.add_child(node)
	node.position=at

func _init():
	add_child(platform)
	add_child(bridge)
	add_child(supports)
	# Planked fighting deck, brass-capped posts and a narrow bridge.
	for i in 10:
		plank(platform,Vector3((i-4.5)*.51,-.115,0),Vector3(.49,.22,4.9),edge if i%3==0 else oak)
	for side in [-1,1]:
		var z=side*2.15
		plank(platform,Vector3(0,-.34,z),Vector3(5.35,.32,.28),oak)
		plank(platform,Vector3(0,.66,z),Vector3(4.7,.16,.17),edge)
		for x in [-2.,2.]:
			plank(supports,Vector3(x,.5,z),Vector3(.31,1.,.31),oak)
			plank(platform,Vector3(x,.25,z),Vector3(.26,1.35,.26),iron)
			plank(platform,Vector3(x,.95,z),Vector3(.3,.14,.3),brass)
		for sign_x in [-1,1]:
			var brace=Node3D.new()
			supports.add_child(brace)
			brace.position=Vector3(0,.5,z)
			brace.rotation.z=sign_x*atan2(.88,4.)
			plank(brace,Vector3.ZERO,Vector3(4.1,.049,.18),edge)
		plank(bridge,Vector3(.5,-.21,side*.92),Vector3(1.,.2,.19),oak)
	for i in 9:
		plank(bridge,Vector3((i+.5)/9.,-.075,0),Vector3(.105,.15,2.1),edge if i%2 else oak)
	add_child(rails)
	add_child(cart)
	for side in [-1,1]:
		var z=side*.8
		plank(rails,Vector3(3,0,z),Vector3(6.2,.24,.21),oak)
		plank(rails,Vector3(3,.128,z),Vector3(6.,.045,.16),edge)
		for x in [.1,1.6,4.4,5.86]:
			plank(rails,Vector3(x,0,z),Vector3(.22,.33,.3),iron)
			plank(rails,Vector3(x,.18,z),Vector3(.09,.06,.09),brass)
		plank(rails,Vector3(6.02,-.2,z),Vector3(.19,.53,.22),iron)
		for x in [-1.65,1.65]:
			var wheel=MeshInstance3D.new()
			var mesh=CylinderMesh.new()
			mesh.radial_segments=12
			mesh.top_radius=.54
			mesh.bottom_radius=.54
			mesh.height=.24
			wheel.mesh=mesh
			wheel.material_override=iron
			cart.add_child(wheel)
			wheel.position=Vector3(x,.55,side*1.04)
			wheel.rotation.x=PI*.5
			plank(cart,Vector3(x,.55,side*1.2),Vector3(.36,.36,.16),brass)
	for i in 10:
		plank(rails,Vector3(.36+i*.58,0,0),Vector3(.15,.16,1.55),edge)
	for x in [-1.65,1.65]:
		plank(cart,Vector3(x,.63,0),Vector3(.28,.37,2.15),oak)

func place(stage,ladder):
	var b=stage.b
	var deployed=ladder.raised and b.on_wall(ladder.top)
	platform.visible=deployed
	bridge.visible=deployed
	supports.visible=deployed
	if deployed:
		var end=stage.walk_point(ladder.top,b.forts)
		position=stage.terrain.place(ladder.foot)
		var delta=end-position
		rotation.y=-atan2(delta.z,delta.x)
		var height=maxf(.1,delta.y)
		platform.position=Vector3.UP*height
		supports.scale.y=height
		bridge.position=Vector3(2.5,height,0)
		bridge.scale.x=maxf(.1,Vector2(delta.x,delta.z).length()-2.5)
		rails.position=Vector3(-3.85,.04,0)
		rails.rotation.z=atan2(height,1.45)
		rails.scale.x=Vector2(1.45,height).length()/6.
		cart.visible=false
	else:
		var loc=stage.terrain.place(ladder.foot)
		if ladder.bound>=0 and stage.bodies[ladder.bound]:
			loc=stage.bodies[ladder.bound][0].position
		position=loc+Vector3(-1.3,0.,-2.15)
		position.y=maxf(loc.y,stage.terrain.level(position.x,position.z))
		rotation.y=.08
		rails.position=Vector3(-3.,.88,0)
		rails.rotation.z=.06
		rails.scale.x=1.
		cart.visible=true
