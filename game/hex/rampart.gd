extends "res://game/citadel.gd"
# Section meshes are independent of the battle state. +Z points outwards.
const FINISH=preload("res://game/hex/fortress.gdshader")
const HEIGHTS=[0.,2.52,3.02,3.65,4.24,4.82]
const WOOD=["a96838","844428","ae7542","955630","73412a"]
const ASHLAR=["8a8782","928c83","857d71","a79e8b","887e73","958776"]
const PAVERS=["cabc9d","c0b293","cabb9c","cdbd9f","c4b59e","c9bba0"]
const CAP="d2c39e"
const INK="453027"
const BRONZE="d7a043"
var rank_no=0
var h=0.
var depth=0.
var rail="693921"

static func height(b):
	return HEIGHTS[b.city_rank]

func slab(x,y,z,w,ht,d,col):
	block(Vector3(x,y,z),Vector3(w,ht,d),col)

# Offset the alternating hex centres to keep the wall, defenders and hits aligned.
static func spine(p):
	return 2.075 if p.y%2==0 else -2.075

func section(b,p):
	rank_no=b.city_rank
	h=height(b)
	tile="2e4249" if rank_no<5 else "20374b"
	trim=BRONZE if rank_no==5 else "637682"
	var door=p==b.gate
	depth=6.94 if door else [0.,1.4,5.45,5.6,5.8,6.1][rank_no]
	# Align the spine of the curtain across staggered hex rows.
	var x=0. if door else spine(p)
	frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(x,0,0))
	if rank_no==1:stockade(door)
	else:
		if rank_no==2:earth()
		else:masonry(door)
		surface_tiles()
	if door:gatehouse()
	if door or rank_no==1:
		# A wooden gallery on the courtyard side keeps the route behind
		# the gatehouse roof and gives the village palisade a walkable top.
		var centre=-4.06 if door else -2.04
		var width=4.62 if door else 4.12
		for i in 16:slab((i-7.5)*.625,h-.085,centre,.613,.21,width,WOOD[(i+2)%4])
		var edge=centre-width*.5+.09
		for support in [-4.6,0.,4.6]:
			slab(support,h*.5,edge+.18,.32,h,.32,INK)
			bar(Vector3(support,h*.48,edge+.2),Vector3(support,h-.16,edge+1.9),.145,WOOD[3])
		fence(4.79,edge,h)
	if p==b.tower:ballista(b.tower_level)
	return mesh("fortress",FINISH)

# Cantilever the battery outwards so the walkway stays clear at all ranks.
func ballista(tier):
	var z=depth*.5+1.12
	for x in [-1.5,1.5]:
		bar(Vector3(x,h-1.73,z-1.42),Vector3(x,h+.94,z+1.12),.16,INK)
		slab(x,h+.46,z-1.25,.28,1.42,.3,WOOD[3])
	for i in 8:slab(0,h+.98,z-1.72+i*.45,4.56,.21,.439,WOOD[i%4])
	slab(0,h+1.46,z,1.54,.83,1.54,INK)
	slab(0,h+1.88,z,1.94,.19,1.97,BRONZE)
	for side in [-1,1]:
		var tip=Vector3(side*2.42,h+2.13,z-.35)
		bar(Vector3(0,h+2.13,z+.78),tip,.22,"913620",.105)
		bar(tip,Vector3(0,h+2.13,z-1.52),.048,"fce4a6")
	for j in tier:
		var x=(j-(tier-1)*.5)*.36
		slab(x,h+2.18,z,.21,.24,3.65,WOOD[0])
		bar(Vector3(x,h+2.18,z+1.82),Vector3(x,h+2.18,z+2.63),.3,BRONZE,.015)

func fence(a,z,base):
	for i in 6:
		slab(a*(i*.4-1.),base+.47,z,.21,1.,.21,rail)
	for y in [.26,.77]:slab(0,base+y,z,a*2,.16,.15,WOOD[2])

func stockade(door):
	for i in 18:
		var x=(i-8.5)*.555
		if door and absf(x)<2.75:continue
		var y=h+.09*sin(i*3.6)+.12*cos(i*2.5)
		var pos=Vector3(x,0,0)
		bar(pos-Vector3.UP*.42,pos+Vector3.UP*y,.298,WOOD[(i*3)%5],.268,7)
		bar(pos+Vector3.UP*y,pos+Vector3.UP*(y+.66),.27,"d9a866",.015,7)
		if i%3==0:bar(pos+Vector3.BACK*1.24,pos+Vector3(0,1.87,.23),.14,INK)
	for s in [-1,1]:
		for y in [.67,1.96]:
			slab(s*(3.89 if door else 2.5),y,.28,2.22 if door else 5.,.2,.22,INK)
			for x in [3.2,4.6]:slab(s*x,y,.36,.17,.3,.12,"d6ad69")

func earth():
	var base=depth+.94
	slab(0,.04,0,10.,.74,base,"776c5d")
	for j in 7:
		var y=(h-.4)/7.
		var d=lerpf(base,depth,(j+.5)/7.)
		slab(0,.39+(j+.5)*y,0,10.,y+.014,d,["b8804e","bc8854","c1935d"][j%3])
	for s in [-1,1]:
		fence(4.84,s*(depth*.5-.11),h)
		for i in 5:slab((i-2)*2.,h-.76,s*(depth*.5+.16),.28,.43,.05,"583f2f")

func masonry(projecting):
	var cap="eee0bc" if rank_no==5 else CAP
	var tint=[1.,1.,1.,1.,.79,.88][rank_no]
	slab(0,h*.5-.2,0,10.,h+.18,depth,"534f4b")
	slab(0,.12,0,10.,.56,depth+.5,"665f52")
	for side in [-1,1]:
		var z=side*depth*.5
		var rows=rank_no+3
		var dy=(h-.62)/rows
		for j in rows:
			var n=8 if j%2==0 else 9
			for i in n:
				var w=.625 if n==9 and (i==0 or i==8) else 1.25
				slab((i-(n-1)*.5)*1.25+(.31 if i==0 and n==9 else -.31 if i==8 and n==9 else 0.),.39+(j+.5)*dy,z,w-.028,dy-.033,.13,paint(ASHLAR[(i+5*j)%6]).darkened(1.-tint))
		slab(0,h-.23,z,10.,.22,.4,cap)
		slab(0,h+.21,z,10.,.51,.53,"918777")
		for i in 7:
			var x=(i-3)*1.427
			slab(x,h+.74,z,.87,.62,.55,"a39987")
			slab(x,h+1.09,z,.98,.12,.72,cap)
			slab(x,h+.78,z+side*.29,.13,.37,.05,"413d38")
		if projecting:
			# Leave the middle of the parapet open for the walkway.
			for j in [-1,1]:
				slab(side*4.78,h+.26,j*2.88,.46,.56,1.3,"968b79")
				slab(side*4.78,h+.76,j*2.88,.48,.54,.72,cap)
			if rank_no>=4:
				slab(side*4.49,h*.5,depth*.5,1.02,h,.8,"756f65")
				for j in 3:slab(side*4.49,.41+j*(h-.68)*.5,depth*.5,1.16,.18,1.,BRONZE if rank_no==5 else cap)

func surface_tiles():
	var n=4
	for i in 8:
		for j in n:
			slab((i-3.5)*1.25,h-.055,((j+.5)/n-.5)*depth,1.226,.11,depth/n-.03,WOOD[i%4] if rank_no==2 else PAVERS[(i+3*j)%6])

func doors(z,ht,w):
	slab(0,ht*.5,z,w*2+.16,ht,.27,INK)
	for s in [-1,1]:
		for i in 6:
			var col=WOOD[i%4] if rank_no<3 else ["852c1d","a63b26","8f301c"][i%3]
			slab(s*w*(i+.5)/6.,ht*.5,z+.15,w/6.-.026,ht-.06,.15,col)
		for j in 4:
			var y=ht*(j+.5)*.25
			slab(s*w*.5,y,z+.24,w-.05,.13,.12,"502e1f")
			for i in 5:slab(s*w*(i+.5)*.2,y,z+.32,.105,.11,.08,BRONZE)
		slab(s*.31,ht*.47,z+.29,.38,.48,.08,"412e25")
		bar(Vector3(s*.31,ht*.48,z+.34),Vector3(s*.31,ht*.48,z+.45),.13,BRONZE)
		slab(s*(w+.23),ht*.5,z+.12,.42,ht+.26,.65,INK if rank_no<3 else CAP)
	if rank_no<5:slab(0,ht+.1,z+.21,w*2+1.12,.34,.82,WOOD[1] if rank_no<3 else CAP)

func gatehouse():
	if rank_no==1:
		doors(.03,2.92,2.42)
		for side in [-1,1]:slab(side*2.77,1.63,0,.5,3.8,.72,INK)
		thatch(Vector3(0,3.36,0),3.6,1.6,.99)
		return
	doors(depth*.5+.18,h-.32,2.23)
	if rank_no==2:
		hall(Vector3.UP*h,2.68,1.82,1)
		return
	var royal=rank_no==5
	aesthetic=1
	var w=2.92 if royal else 3.48 if rank_no==4 else 3.13
	hall(Vector3.UP*h,w,2.13,3 if royal else 2,true)
	for s in [-1,1]:
		var x=s*3.65
		if royal:
			block(Vector3(x,h+1.83,1.3),Vector3(1.37,3.66,1.42),"912f1c",.79)
			for j in 3:slab(x,h+.67+j*1.21,1.3,1.52-j*.08,.13,1.58-j*.08,BRONZE)
			hall(Vector3(x,h+3.65,1.3),.99,.91,1,true)
			bar(Vector3(x,h+5.,1.3),Vector3(x,h+5.97,1.3),.18,BRONZE,.012)
		elif rank_no==4:
			slab(x,1.26,4.04,.38,2.68,.52,INK)
			var pos=Vector3(x,2.68,4.17)
			bar(pos-Vector3.BACK*.34,pos+Vector3.BACK*.34,.72,"8c2d1f",.72,14)
			bar(pos+Vector3.BACK*.35,pos+Vector3.BACK*.43,.65,"f3d08a",.65,14)
			# The chain belongs to the gate so it falls with it.
			bar(Vector3(s*3.12,2.83,3.84),Vector3(s*3.12,.7,13.2),.081,"342d2c")
		else:
			bar(Vector3(x,h+1.25,2.5),Vector3(x,h+.52,2.5),.24,"d54620")
			bar(Vector3(x,h+.52,2.5),Vector3(x,h+.28,2.5),.105,BRONZE)
	if royal:
		for i in 15:
			var theta=(i+.5)*PI/15.
			var prev=frame
			frame=frame*Transform3D(Basis(Vector3.BACK,theta),Vector3(cos(theta)*2.51,2.31+sin(theta)*2.51,depth*.5+.76))
			slab(0,0,0,.47,1.02,.51,"fae7b8" if i%2 else "d2bf9e")
			frame=prev

func thatch(p,w,d,rise):
	for s in [-1,1]:
		for i in 22:
			var x=w*((i+.5)/11.-1.)
			var y=rise*.5
			var prev=frame
			frame=frame*Transform3D(Basis(Vector3.RIGHT,s*atan2(rise,d)),p+Vector3(x,y,s*d*.5))
			slab(0,0,0,w/11.+.015,.29,sqrt(d*d+rise*rise)+.13*cos(i*2.),["d4a247","dda94e","c89340","e4b658"][i%4])
			frame=prev
	bar(p+Vector3(-w,rise,0),p+Vector3(w,rise,0),.22,"a97835")

func wreckage(level):
	for i in 37:
		var v=Vector2.from_angle(2.4*i)*sqrt(i)*.52
		frame=Transform3D(Basis(Vector3.UP,i*1.7)*Basis(Vector3.RIGHT,sin(i)*.24),Vector3(v.x,.14+.26*absf(sin(i)),v.y))
		if i%3==0 and level==2:slab(0,0,0,.88,.5,.72,"b48550")
		else:bar(Vector3(-1.,0,0),Vector3(1.,0,0),.16,WOOD[i%4],.12)
	return mesh()
