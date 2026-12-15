extends Node3D
var smoke=[]
var folk=[]
var birds=[]
var ships=[]
var haze=StandardMaterial3D.new()
var orb=SphereMesh.new()
var block=BoxMesh.new()
var colors={}
var world
func shape(parent,p,size,c,rounder=false):
	var n=MeshInstance3D.new()
	n.mesh=orb if rounder else block
	n.position=p
	n.scale=size
	if c=="smoke":n.material_override=haze
	else:
		if not colors.has(c):
			var m=StandardMaterial3D.new()
			m.albedo_color=Color(c)
			colors[c]=m
		n.material_override=colors[c]
	parent.add_child(n)
	return n
func start(w):
	world=w
	haze.albedo_color=Color(1,.95,.84,.14)
	haze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	orb.height=1
	orb.radial_segments=7
	orb.rings=3
	for c in w.sim.cities.values():
		if c.type!="city":continue
		var b=w.place(c.p)+Vector3(-3,3.5,1)
		for i in 5:smoke.append([shape(self,b,Vector3.ONE,"smoke",true),b,i])
	for i in w.sim.cells.size():
		if w.sim.cells[i]!="t" and i!=w.sim.home():continue
		var n=Node3D.new()
		add_child(n)
		shape(n,Vector3.UP*.55,Vector3(.48,.87,.39),"885539")
		shape(n,Vector3.UP*1.07,Vector3.ONE*.39,"b68251",true)
		shape(n,Vector3.UP*1.3,Vector3(.78,.24,.78),"e7c778",true)
		folk.append([n,w.sim.point(i),i])
	for j in 3:
		var n=Node3D.new()
		add_child(n)
		shape(n,Vector3.ZERO,Vector3(1.8,.93,5.4),"713e27",true)
		shape(n,Vector3(0,.48,0),Vector3(1.45,.15,4.26),"ad7142")
		shape(n,Vector3(0,1.79,0),Vector3(.095,3.3,.095),"402821")
		shape(n,Vector3(0,2.32,-.2),Vector3(1.79,1.98,.12),"e8ceb0").rotation.x=-.19
		ships.append(n)
	for j in 12:
		var n=Node3D.new()
		add_child(n)
		for sign_ in [-1,1]:shape(n,Vector3(.32*sign_,0,0),Vector3(.71,.06,.26),"35291d")
		birds.append(n)
	var cart=Node3D.new()
	add_child(cart)
	shape(cart,Vector3.UP*.76,Vector3(1.4,.61,2.4),"824a27")
	shape(cart,Vector3.UP*1.28,Vector3(1.36,1.12,2.25),"f1dbaa",true)
	for d in [-1,1]:shape(cart,Vector3(d*.76,.51,0),Vector3(.19,1,1),"32201a",true)
	shape(cart,Vector3(0,.75,2.03),Vector3(.88,.96,1.48),"865233",true)
	shape(cart,Vector3(0,1.24,2.8),Vector3(.58,.78,.72),"573823",true)
	folk.append([cart,w.sim.point(w.sim.idx([6,6])),-1])
func step(t):
	for s in smoke:
		var u=fposmod(t*.26+s[2]*.2,1.)
		s[0].position=s[1]+Vector3(u*u*2.8,5*u,.36*sin(u*7))
		s[0].scale=Vector3.ONE*(.36+u*1.33)*minf(1.,(1-u)*7)
	for f in folk:
		var p=f[1]
		if f[2]==-1:
			p+=Vector2(9+sin(t*.22)*9,0)
			f[0].rotation.y=PI*.5*signf(cos(t*.22))
		else:p+=Vector2(sin(t*.52+f[2])*3,2.3)
		f[0].position=world.at(p)+Vector3.UP*absf(sin(t*5))*.095
	for j in ships.size():
		var x=247+j*38+sin(t*.19+j)*13
		ships[j].position=Vector3(x,.17+.08*sin(t*3+j),124.6+sin(x*.155+2.28)*2)
		ships[j].rotation.y=PI*.5*signf(cos(t*.19+j))
	for j in birds.size():
		var bird=birds[j]
		var a=t*.36+j*.19
		bird.position=Vector3(139+cos(a)*25,9+sin(j)*2,28+sin(a)*15)
		bird.rotation.y=-a
		for k in 2:bird.get_child(k).rotation.z=(k*2-1)*sin(t*7+j)*.48
