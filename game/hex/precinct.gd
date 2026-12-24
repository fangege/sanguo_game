extends "res://game/hex/rampart.gd"
# Fixed scenery is batched separately from destructible wall sections.
# The last playable row is z=40, and the last file ends at x=52.65.
const PIER="766554"
const ROSE="ca6656"
const MID=.775

func build(t,b):
	rank_no=b.city_rank
	detail=false
	tile="2c4047" if rank_no<5 else "233a4e"
	trim="728282" if rank_no<5 else BRONZE
	if b.moat:canal()
	square()
	for side in [-1,1]:
		frame=Transform3D(Basis(Vector3.UP,0. if side<0 else PI),Vector3(37.,.2,side*48.7))
		district(side)
	frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(58.3,.2,0))
	headquarters()
	frame=Transform3D.IDENTITY
	var seat=t.place(b.city)
	for s in [-1,1]:
		var v=seat+Vector3(2.97,0,s*3.05)
		block(v+Vector3.UP*.18,Vector3(.92,.58,.92),INK if rank_no<3 else CAP)
		t.add_mesh(t.flag(1-b.army.attacker),v+Vector3.UP*.27,1.16)
	var floor_node=add(t.roots,"courtyard",FINISH)
	var surface=floor_node.mesh.surface_get_material(0).duplicate()
	surface.set_shader_parameter("detail",t.noise)
	floor_node.material_override=surface

func square():
	var rural=rank_no<=2
	slab(39.,-.12,0,45.5,.54,102.,"b08f64" if rural else "817664")
	if rural:
		# Packed earth, a cart track and a central muster circle.
		slab(39.,.18,0,45.5,.066,96.,"c6a26a" if rank_no==1 else "ceb184")
		slab(39.,.216,0,45.5,.012,5.98,"ddb47c")
		for s in [-1,1]:
			slab(38.,.225,s*1.31,44.,.016,.12,"af8355")
			if rank_no==2:
				for i in 23:slab(17.6+i*1.86,.224,2.7*s,1.81,.026,.69,PAVERS[i%6])
	else:
		var n=16
		for i in n:
			for j in 48:
				var z=(j-23.5)*2.
				var col=PAVERS[(i*31+j*17+i*j)%6]
				if absf(z)<3.1:col="e6ce9c" if rank_no==5 else "d3b88e"
				elif rank_no==4:col=paint(col).darkened(.17)
				elif rank_no==5:col=paint(col).lightened(.13)
				slab(17.6+i*2.62,.18,z,2.59,.079,1.97,col)
		for s in [-1,1]:
			slab(37.9,.223,s*4.,43.2,.03,.21,"b87c3d" if rank_no==5 else PIER)
			if rank_no==5:slab(37.9,.223,s*3.63,43.2,.03,.13,CAP)
	# Join the gate threshold to the main road on its exterior face.
	if rank_no>=3:
		for i in 6:
			var width=5.96 if rank_no>=4 else 2.8+.53*i
			for j in 4:slab(5.1+i*1.29,.121,(j-1.5)*width*.25,1.262,.26,width*.25-.026,"bc9969" if rank_no<5 else CAP)
	if rank_no==5:
		for i in 24:
			var pos=Vector3(40.2,.24,0)
			var a=TAU*i/24
			var b=TAU*(i+1)/24
			bar(pos+Vector3(cos(a),0,sin(a))*3.61,pos+Vector3(cos(b),0,sin(b))*3.61,.079,"a06c28",.079,4)

func canal():
	var stone=rank_no==5
	for s in [-1,1]:
		for i in 58:
			var z=(i-28.5)*1.8
			if absf(z)<3.:continue
			slab(MID+s*3.96,.19,z,.9,.65,1.78,ASHLAR[i%6])
			slab(MID+s*3.96,.54,z,1.,.12,1.78,CAP if stone else PIER)
			if not stone and (i+s)%3==0:
				for j in 5:
					var p=Vector3(MID+s*3.31,.12,z+j*.23)
					bar(p,p+Vector3(sin(j)*.25,.66+.28*cos(i+j),.3),.075,"919644",.012,4)
	if not stone:
		for i in 21:
			var x=MID+(i-10)*.54
			slab(x,.407,0,.526,.4,6.62,WOOD[(i*3)%5])
			for s in [-1,1]:slab(x,.638,s*2.65,.09,.069,.11,INK)
		for s in [-1,1]:
			slab(MID,.325,s*3.01,11.44,.57,.42,INK)
			slab(MID,1.13,s*3.2,11.4,.14,.16,WOOD[3])
			for i in 5:
				var x=MID+(i-2)*2.7
				slab(x,.72,s*3.22,.31,1.74,.34,WOOD[4])
				slab(x,1.43,s*3.22,.35,.17,.39,INK)
		return
	# Open arch with voussoirs, a curved balustrade and separate stone piers.
	for j in 20:
		var l=(j-10)*.61
		var r=l+.61
		var a=Vector3(MID+l,.42+.94*sin(PI*j/20.),0)
		var b=Vector3(MID+r,.42+.94*sin(PI*(j+1)/20.),0)
		var u=Vector3(a.x,.86-.063*l*l,0)
		var v=Vector3(b.x,.86-.063*r*r,0)
		quad(a-Vector3.BACK*3.4,b-Vector3.BACK*3.4,b+Vector3.BACK*3.4,a+Vector3.BACK*3.4,"e3d6b6")
		for s in [-1,1]:
			var side=Vector3.BACK*s*3.4
			quad(a+side,b+side,v+side,u+side,"c2b99f" if j%2 else "d6c9b0")
			var base=(a+b)*.5+side
			block(base+Vector3.UP*.33,Vector3(.63,.64,.35),"d7caad")
			bar(a+side+Vector3.UP*.72,b+side+Vector3.UP*.72,.13,"faedcc",.13,6)
			if j%4==0 or j==19:
				block(base+Vector3.UP*.49,Vector3(.45,1.32,.47),"e7d9be")
				block(base+Vector3.UP*1.17,Vector3(.57,.21,.55),CAP)
				bar(base+Vector3.UP*1.25,base+Vector3.UP*1.59,.24,"f4e7c6",.06,8)
	for s in [-1,1]:slab(MID+4.42*s,.14,0,1.6,.53,6.84,PIER)

func cottage(p):
	block(p+Vector3.UP*1.17,Vector3(5.06,2.4,3.14),"e3ba7f")
	block(p+Vector3(0,1.,1.61),Vector3(1.16,2.,.13),INK)
	for s in [-1,1]:
		block(p+Vector3(s*1.69,1.38,1.59),Vector3(.95,.83,.09),"72462d")
		block(p+Vector3(s*2.36,1.2,1.71),Vector3(.19,2.47,.22),INK)
	thatch(p+Vector3.UP*2.49,3.29,2.22,1.72)

func silo(p,w):
	var original=frame
	frame=frame*Transform3D(Basis.IDENTITY,p)
	loft([[0,w,w],[2.65,w*.95,w*.95]],"be864a",12)
	for y in [.35,2.24]:loft([[y,w+.04,w+.04],[y+.14,w+.04,w+.04]],INK,12)
	loft([[2.5,w*1.28,w*1.28],[2.78,w*1.25,w*1.25],[3.88,.12,.12]],"deb05c",12)
	frame=original

func stall(p,i):
	for s in [-1,1]:block(p+Vector3(s*1.79,.95,0),Vector3(.13,2.6,.13),INK)
	block(p+Vector3.UP*.38,Vector3(3.81,.76,1.63),WOOD[2])
	for j in 7:
		var v=p+Vector3((j-3)*.61,2.19,0)
		var c="e9d0a0" if j%2 else (ROSE if i%2 else "456864")
		block(v,Vector3(.613,.19,2.66),c)
		block(v+Vector3(0,-.17,1.3),Vector3(.613,.47,.1),c)
		block(v+Vector3(0,-1.31,.65),Vector3(.55,.28,.5),["a53a25","d9aa39","8da141"][j%3])

func orchard(p,blossom):
	bar(p,p+Vector3.UP*2.76,.3,INK,.18)
	for j in 6:
		var original=frame
		var center=p+Vector3(cos(2.4*j)*1.11,2.88+j*.24,sin(2.4*j)*1.02)
		bar(p+Vector3.UP*1.41,center,.14,INK,.08)
		frame=frame*Transform3D(Basis.IDENTITY,center)
		loft([[-1.,.48,.5],[-.15,1.42,1.32],[.66,1.11,.98],[1.2,.33,.3]],(["e78c74","f6ae93","de795e"] if blossom else ["718136","94a448","556228"])[j%3],8)
		frame=original

func district(side):
	for i in 4:
		var p=Vector3((i-1.5)*8.,0,0)
		match rank_no:
			1:
				if i%2==0:cottage(p)
				else:
					silo(p,1.28)
					orchard(p+Vector3(2.7,0,1.12),false)
			2:
				hall(p,2.28,1.54,1)
				stall(p+Vector3(0,0,2.99),i)
			3:
				hall(p,2.72,1.55,1+i%2)
				slab(p.x,.67,2.84,6.5,1.35,.28,CLAY)
				slab(p.x,1.41,2.84,6.82,.23,.47,tile)
			4:
				if i in [0,1] and side==-1:silo(p,2.09)
				else:hall(p,3.,1.73,1,true)
			5:
				slab(p.x,.48,0,7.95,1.,5.7,CAP)
				hall(p+Vector3.UP,2.99,1.8,2,true)

func headquarters():
	# Keep the capture hex free. Model the residence beyond the eastern row.
	for s in [-1,1]:
		for i in 4:
			var p=Vector3(s*(11.+9.*i),0,0)
			if rank_no==1:
				if i%2==0:cottage(p)
				else:silo(p,1.55)
			else:hall(p,3.09,2.01,1+int(rank_no>=3),rank_no>=4)
			if rank_no==2:stall(p+Vector3(0,0,3.67),i)
			if i in [0,2]:orchard(p+Vector3(3.91*s,0,1.74),rank_no in [2,3,5])
			if rank_no==4 and i==1:silo(p+Vector3(0,0,3.16),1.25)
	if rank_no==1:
		cottage(Vector3.ZERO)
		silo(Vector3(4.98,0,0),1.24)
		orchard(Vector3(-5.67,0,0),false)
		return
	detail=true
	aesthetic=1
	var ht=[0.,0.,.36,.91,1.44,2.11][rank_no]
	var w=[0.,0.,3.53,4.73,5.32,6.92][rank_no]
	slab(0,ht*.5,0,2*w+1.,ht,6.31,CAP)
	for j in 6:slab(0,(j+1)*ht/12,4.53-j*.28,w,.01+(j+1)*ht/6.,.36,"eee0bf")
	hall(Vector3.UP*ht,w,2.37,1 if rank_no==2 else 2 if rank_no<5 else 3,rank_no>=3)
	if rank_no==5:
		for s in [-1,1]:
			slab(s*5.,ht+.47,2.98,3.46,.87,.23,"edded0")
			for i in 5:slab(s*(3.61+i*.73),ht+.6,2.98,.28,1.39,.34,"f7ebce")
