extends "res://game/citadel.gd"

# Positions are measured in projected world space, after terrain sculpting.
static func bed(w,q):
	return w.relief(w.logical_map(q))

static func locate(w,i):
	var s=w.sim
	var a=w.project_map(s.point(i))
	var best={}
	var score=INF
	for berth in s.river.berths[i]:
		var b=w.project_map(s.point(berth))
		var axis=a.direction_to(b)
		var across=Vector2(axis.y,-axis.x)
		var reach=a.distance_to(b)
		# Stop short of the shipping lane. Check the deck and the entire skiff.
		for n in range(0,ceili(reach*4.)):
			var length=reach-2.65-n*.25
			if length<5.:break
			var end=a+axis*length
			var clear=true
			for z in [-.65,.65,1.18,2.25]:
				for x in [-1.75,0.,1.75]:
					if bed(w,end+axis*z+across*x)>-.24:
						clear=false
						break
				if not clear:break
			if not clear:continue
			var rank=length+(0. if berth==s.river.berths[i][0] else 2.)
			if rank<score:
				score=rank
				best={base=a,tip=end,axis=axis,span=length,berth=berth}
	if best.is_empty():
		# Short, narrow channels can use a smaller landing.
		var b=w.project_map(s.point(s.river.berths[i][0]))
		var axis=a.direction_to(b)
		best={base=a,tip=b-axis*1.7,axis=axis,span=a.distance_to(b)-1.7,berth=s.river.berths[i][0],narrow=true}
	return best

# Cut a gentle stair approach through a steep bank before baking land/water.
static func grade(w,i,site):
	var a=w.sim.point(i)
	var b=w.logical_map(site.tip)
	var lo=((a.min(b)-Vector2.ONE*6.)/2.25).floor()+Vector2(6,6)
	var hi=((a.max(b)+Vector2.ONE*6.)/2.25).ceil()+Vector2(6,6)
	var bank=w.ground(a)
	for y in range(maxi(0,int(lo.y)),mini(352,int(hi.y)+1)):
		for x in range(maxi(0,int(lo.x)),mini(648,int(hi.x)+1)):
			var idx=y*648+x
			if w.height[idx]<=.1:continue
			var q=w.project_map(Vector2(x-6,y-6)*2.25)-site.base
			var z=q.dot(site.axis)
			if z<.35 or z>site.span:continue
			var side=absf(q.cross(site.axis))
			var ceiling=minf(bank+.04,.1+.31*maxf(0.,site.span-z-2.35))
			if side<4.6 and w.height[idx]>ceiling:
				w.height[idx]=lerpf(ceiling,w.height[idx],smoothstep(2.95,4.6,side))

func build(w,i,site):
	var city=w.sim.cities.get(i)
	var port=city and city.type=="port"
	var start=1.7 if port else 4.6 if city else 1.2
	var span=site.span
	var axis=site.axis
	var across=Vector2(axis.y,-axis.x)
	var steps=maxi(2,ceili((span-start-.6)/.39))
	var stride=(span-start-.76)/steps
	var heights=[]
	for j in steps:
		var z=start+(j+.5)*stride
		var h=.32
		for x in [-.8,0.,.8]:
			var p=w.logical_map(site.base+axis*z+across*x)
			h=maxf(h,w.ground(p)-site.level+.16)
		heights.append(h)
	for j in range(steps-2,-1,-1):heights[j]=maxf(heights[j],heights[j+1]-.17)
	for j in range(1,steps):heights[j]=maxf(heights[j],heights[j-1]-.17)
	site.last_step=heights.back()
	for j in steps:
		var z=start+(j+.5)*stride
		var h=heights[j]
		block(Vector3(0,h,z),Vector3(1.74,.19,stride+.006),["97603c","b47a4b","a66b44"][j%3])
		if j%4==0:
			for side in [-1.,1.]:
				var foot=Vector3(.79*side,h,z)
				bar(foot-Vector3.UP*2.8,foot+Vector3.UP*.54,.092,OAK)
				if j>=4:bar(foot+Vector3.UP*.41,Vector3(foot.x,heights[j-4]+.41,z-4.*stride),.045,"d4a363")
	# Pile-supported T head with a tiled waiting shelter and lanterns.
	var size=.64 if site.has("narrow") else 1.
	frame=Transform3D(Basis.IDENTITY.scaled(Vector3(size,1,size)),Vector3(0,0,span))
	for j in 11:block(Vector3((j-5)*.34,.32,0),Vector3(.334,.22,1.62),"a16a45" if j%2 else "bb8458")
	for x in [-1.61,1.61]:
		for z in [-.66,.66]:
			bar(Vector3(x,-3.,z),Vector3(x,.78,z),.125,OAK)
			block(Vector3(x,.78,z),Vector3(.23,.09,.23),GOLD)
	for x in [-1.15,1.15]:
		for z in [-.55,.55]:bar(Vector3(x,.4,z),Vector3(x,2.08,z),.078,RED)
		bar(Vector3(x,1.47,.65),Vector3(x,1.8,.65),.138,"ef8528",.12,8)
	preload("res://game/themes/han.gd").hip(self,Vector3(0,2.03,0),1.57,1.,.56)
	# Moored ferry with a raised bow, benches, a canvas canopy and a sweep.
	frame=frame*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(0,0,1.71))
	loft([[-.23,.31,1.17],[.12,.51,1.67],[.33,.54,1.8]],"603a26",12)
	loft([[.33,.52,1.76],[.38,.48,1.7]],"c28d51",12)
	for z in [-1.,.86]:block(Vector3(0,.43,z),Vector3(.73,.12,.2),OAK)
	for x in [-.4,.4]:
		bar(Vector3(x,.36,-.7),Vector3(x,.36,1.),.047,"e4bc7b")
	for j in 8:
		var u=j*PI/8.
		var v=(j+1)*PI/8.
		var a=Vector3(.48*cos(u),.41+.59*sin(u),-.73)
		var b=Vector3(.48*cos(v),.41+.59*sin(v),-.73)
		quad(a,b,b+Vector3.BACK*1.12,a+Vector3.BACK*1.12,"dba665" if j%3 else "965e32")
	bar(Vector3(.25,.62,-.87),Vector3(1.01,-.08,-1.44),.05,"bb9158")
	return mesh()
