extends "res://game/citadel.gd"
# One independently removable mesh per board tile. Local +Z faces the attackers.
const DECK=3.45
const ASHLAR=["777775","8c8a82","807f7e","908c84","818586","97958b"]
const PAVERS=["949188","9a9890","98958c","a5a39a","9c9992","9a988d"]
const CAP="c7bca3"
const MORTAR="605f5b"
const LIP="a69d8d"

func slab(x,y,z,w,h,d,color):
	block(Vector3(x,y,z),Vector3(w,h,d),color)

func section(b,p):
	var tower=p in b.platforms
	var door=p==b.gate
	var depth=7.6 if tower else 6.7 if door else 4.25
	# The odd and even rows share a spine, with projecting bastions.
	var offset=0. if tower or door else (2.075 if p.y%2 else -2.075)
	frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(-offset,0,0))
	slab(0,1.54,0,9.98,3.42,depth,MORTAR)
	slab(0,.19,0,10.,.4,depth+.5,"696760")
	for side in [-1,1]:
		for j in 6:
			for i in 8:
				var x=-5.+(i+.5)*1.25
				var k=(i*3+j*7+p.y)%6
				slab(x,.58+j*.45,side*depth*.5,1.21,.413,.13,ASHLAR[k])
		slab(0,3.04,side*depth*.5,10.,.2,.4,LIP)
		slab(0,3.28,side*depth*.5,10.,.22,.25,MORTAR)
		slab(0,3.64,side*(depth*.5-.18),10.,.53,.56,LIP)
		for i in 7:
			var x=(i-3)*1.427
			var z=side*(depth*.5-.16)
			slab(x,4.16,z,.84,.66,.58,"928c81")
			slab(x,4.52,z,.96,.1,.7,CAP)
			slab(x,4.18,z+side*.3,.11,.35,.04,"423c36")
	for i in 8:
		for j in 4:
			slab((i-3.5)*1.25,DECK-.025,(j-1.5)*depth*.25,1.22,.05,depth*.25-.035,PAVERS[(i*3+j)%6])
	if tower or door:
		for side in [-1,1]:
			slab(side*4.77,3.62,0,.44,.43,depth,LIP)
			for i in 5:slab(side*4.77,4.,(i-2)*1.32,.48,.53,.68,CAP)
	if door:
		slab(0,1.68,3.54,5.65,3.39,.68,"443b33")
		for side in [-1,1]:
			slab(side*2.72,1.72,3.83,.5,3.44,.63,CAP)
			slab(side*1.15,1.52,3.98,2.22,3.04,.29,"872e20")
			for j in 4:
				slab(side*1.15,.43+j*.72,4.14,2.23,.11,.1,"532e22")
				for i in 5:slab(side*(.32+i*.43),.43+j*.72,4.23,.1,.1,.12,"ecb354")
		slab(0,3.28,3.93,6.4,.4,1.02,CAP)
		hall(Vector3.UP*DECK,3.24,1.91,2,true)
		for side in [-1,1]:
			var top=Vector3(side*3.08,4.61,2.16)
			bar(top,top-Vector3.UP*.6,.23,"d74621")
			bar(top-Vector3.UP*.59,top-Vector3.UP*.78,.11,"eebb52")
	return mesh()

func canal():
	# Recessed stone embankments with ripples parallel to the flow.
	var mid=.775
	for side in [-1,1]:
		for i in 60:
			var z=(i-29.5)*1.8
			if absf(z)<3.:continue
			slab(mid+side*3.96,.19,z,.9,.65,1.78,ASHLAR[i%6])
			slab(mid+side*3.96,.54,z,1.,.12,1.78,CAP)
	# Broad flagstone causeway, parapets, square piers and capstones.
	for i in 12:
		var x=mid+(i-5.5)*.92
		var y=.34+.48*sin(PI*i/11.)
		slab(x,y-.44,0,.925,.86,6.6,ASHLAR[i%6])
		for j in 5:slab(x,y,(j-2)*1.26,.893,.11,1.23,PAVERS[(i+j)%6])
		for side in [-1,1]:
			slab(x,y+.26,side*3.12,.94,.65,.44,LIP)
			slab(x,y+.63,side*3.12,.94,.14,.53,CAP)
			if i in [0,3,8,11]:
				slab(x,y+.53,side*3.12,.58,1.1,.56,"958f81")
				slab(x,y+1.14,side*3.12,.72,.2,.69,CAP)

func courtyard(t,b):
	if b.moat:canal()
	slab(37.,.055,0,42.,.22,94.,"726e68")
	for i in 17:
		for j in 60:
			var z=(j-29.5)*1.55
			var x=17.35+i*2.5
			var tint=PAVERS[(i*31+j*17+i*j)%6]
			if absf(z)<3.1:tint="d4c09b" if j%2 else "cdb895"
			if i in [2,12] and absf(z)>3.1:tint="888781"
			slab(x,.185,z,2.466,.07,1.508,tint)
	for side in [-1,1]:
		slab(36.9,.24,side*3.12,41.,.08,.21,"8c765e")
		frame=Transform3D(Basis.IDENTITY,Vector3(37.,0,side*46.4))
		wall(20.,1.8,false)
		for x in [-19.,1.,19.]:hall(Vector3(x,1.85,0),1.8,1.25,1,true)
		frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(56.8,0,0))
		for i in 5:hall(Vector3(side*(9.+i*7.9),.26,0),2.5,1.55,1+i%2)
	frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(56.8,0,0))
	wall(46.,1.65,false)
	hall(Vector3.UP*1.7,3.3,2.,2,true)
	frame=Transform3D.IDENTITY
	var seat=t.place(b.city)
	for side in [-1,1]:
		var v=seat+Vector3(2.91,0,side*3.02)
		block(v+Vector3.UP*.18,Vector3(.95,.52,.95),MORTAR)
		t.add_mesh(t.flag(1-b.army.attacker),v+Vector3.UP*.27,1.28)
	add(t.roots)
