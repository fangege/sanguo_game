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
		for i in 5:smoke.append([shape(self,b,Vector3.ONE,"smoke",true),b,i,c.p])
	for i in w.sim.cells.size():
		if w.sim.cells[i]!="t" or i%5!=0:continue
		var n=Node3D.new()
		add_child(n)
		shape(n,Vector3.UP*.55,Vector3(.48,.87,.39),"885539")
		shape(n,Vector3.UP*1.07,Vector3.ONE*.39,"b68251",true)
		shape(n,Vector3.UP*1.3,Vector3(.78,.24,.78),"e7c778",true)
		folk.append([n,w.sim.point(i),i])
	for j in 8:
		var n=Node3D.new()
		add_child(n)
		shape(n,Vector3.ZERO,Vector3(1.8,.93,5.4),"713e27",true)
		shape(n,Vector3(0,.48,0),Vector3(1.45,.15,4.26),"ad7142")
		for side in [-1,1]:
			shape(n,Vector3(.74*side,.56,0),Vector3(.09,.33,4.21),"733524")
			shape(n,Vector3(.74*side,.76,0),Vector3(.12,.05,4.22),"d2a04c")
			for k in 6:
				shape(n,Vector3(.78*side,.62,k*.72-1.8),Vector3(.09,.41,.07),"522b1a")
			shape(n,Vector3(.39*side,1.22,-1.38),Vector3(.94,.12,1.37),"384452").rotation.z=-side*.28
		shape(n,Vector3(0,.88,-1.38),Vector3(1.32,.65,1.13),"944023")
		for j2 in 3:
			for side in [-1,1]:
				shape(n,Vector3(.67*side,.93,-1.72+j2*.34),Vector3(.04,.27,.22),"ffd589")
		shape(n,Vector3(0,2.13,.32),Vector3(.095,3.91,.095),"402821")
		for k in 7:
			var span=2.16-.055*k
			var v=Vector3(.04*k,1.51+k*.318,.4+.23*sin(k*.5))
			shape(n,v,Vector3(span,.325,.055),"f4ddab" if j%2==0 else "b45432")
			shape(n,v+Vector3.UP*.15,Vector3(span+.09,.04,.08),"603322")
		shape(n,Vector3(-.42,3.92,.32),Vector3(.84,.25,.04),"99351c")
		shape(n,Vector3(0,.68,2.15),Vector3(1.32,.25,.68),"804126").rotation.x=-.32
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
	folk.append([cart,w.sim.point(w.sim.by_id.cd),-1])
func step(t):
	for s in smoke:
		s[0].visible=world.sim.sight.seen(s[3])
		var u=fposmod(t*.26+s[2]*.2,1.)
		s[0].position=s[1]+Vector3(u*u*2.8,5*u,.36*sin(u*7))
		s[0].scale=Vector3.ONE*(.36+u*1.33)*minf(1.,(1-u)*7)
	for f in folk:
		var p=f[1]
		f[0].visible=world.sim.sight.seen(f[2] if f[2]>=0 else world.sim.by_id.cd)
		if f[2]==-1:
			p+=Vector2(9+sin(t*.22)*9,0)
			f[0].rotation.y=PI*.5*signf(cos(t*.22))
		else:p+=Vector2(sin(t*.52+f[2])*3,2.3)
		f[0].position=world.at(p)+Vector3.UP*absf(sin(t*5))*.095
	for j in ships.size():
		var river=world.sim.map.rivers[j%2]
		var index=clampi(int(river.size()*(1+j)/10.),0,river.size()-2)
		var start=world.sim.point(world.sim.idx(river[index]))
		var end=world.sim.point(world.sim.idx(river[index+1]))
		var course=start.lerp(end,.5+.44*sin(t*.33+j))
		var q=world.project_map(course)
		ships[j].position=Vector3(q.x,world.level(course)+.17+.08*sin(t*3+j),q.y)
		ships[j].rotation.y=atan2(end.x-start.x,end.y-start.y)+(PI if cos(t*.33+j)<0 else 0)
	for j in birds.size():
		var bird=birds[j]
		bird.visible=world.get_parent().distance>58.
		if not bird.visible:continue
		var a=t*.36+j*.19
		bird.position=world.place(world.sim.home())+Vector3(cos(a)*25,9+sin(j)*2,sin(a)*15)
		bird.rotation.y=-a
		for k in 2:bird.get_child(k).rotation.z=(k*2-1)*sin(t*7+j)*.48
