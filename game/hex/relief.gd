extends RefCounted
# Render-only field. Board coordinates, passability and the three bridge rows
# are authoritative. Each colour channel stores the offset of one road.
var heights={}
var lanes=PackedVector3Array()
var phase=0.
const HALF=32
const STEP=2.0

func prepare(layout,seed_value):
	phase=float(posmod(seed_value,997))*.031
	for p in layout:
		var x=p.x+p.y*.5
		var wave=.47*sin(.84*x+.54*p.y+phase)+.36*cos(p.y*1.12-.43*x)+.17*sin(x*2.39-p.y)
		var h=.24+.2*wave
		match layout[p]:
			"丘陵":h=1.72+.54*wave
			"树林":h=.67+.33*wave
			"山地":h=3.25+.77*wave
			"山峰":h=4.18+.38*wave
			"沼泽","桥梁","浅河":h=0.
		heights[p]=h*(.45 if p.y==0 else 1.)

func roads(t):
	lanes.resize(HALF*2+1)
	for i in lanes.size():
		var x=(i-HALF)*STEP
		var vec=Vector3.ZERO
		for k in 3:
			var z=(k-1)*30.
			var bend=3.75*sin(x*.106+phase+k*2.42)+1.45*sin(x*.21+k)
			# Push the trail to the shoulder of a ridge or grove.
			for p in t.layout:
				var kind=t.layout[p]
				if kind not in ["山峰","树林","沼泽"]:continue
				var q=t.flat(p)
				var dx=absf(x-q.x)
				if dx>10. or absf(q.y-z)>9.:continue
				var dz=z+bend-q.y
				var gap=6. if kind=="山峰" else 4.3
				bend+=signf(dz+.001)*maxf(0.,gap-absf(dz))*(1.-smoothstep(1.,10.,dx))
			vec[k]=clampf(bend,-8.,8.)
		lanes[i]=vec
	for j in 4:
		var old=lanes.duplicate()
		for i in range(1,lanes.size()-1):
			lanes[i]=old[i]*.5+(old[i-1]+old[i+1])*.25
	var img=Image.create(lanes.size(),1,false,Image.FORMAT_RGB8)
	for i in lanes.size():
		lanes[i]*=smoothstep(6.,16.,absf((i-HALF)*STEP))
		var v=lanes[i]/16.+Vector3.ONE*.5
		img.set_pixel(i,0,Color(v.x,v.y,v.z))
	return ImageTexture.create_from_image(img)

func trail(x,k):
	var f=clampf(x/STEP+HALF,0.,lanes.size()-1)
	var i=floori(f)
	return (k-1)*30.+lerpf(lanes[i][k],lanes[mini(i+1,lanes.size()-1)][k],f-i)

func by_road(q):
	var k=clampi(roundi(q.y/30.)+1,0,2)
	return absf(trail(q.x,k)-q.y)<(1.6 if k==1 else 1.15)

func elevation(x,z,bank_distance):
	var r=z*.1+4.
	var q=(x+51.1)/8.3-r*.5
	var base=Vector2i(floori(q),floori(r))
	var a=q-base.x
	var b=r-base.y
	var h1=heights.get(base+Vector2i.RIGHT,0.)
	var h2=heights.get(base+Vector2i.DOWN,0.)
	var h0=heights.get(base,0.)
	if a+b>1.:
		h0=heights.get(base+Vector2i.ONE,0.)
		var old=a
		a=1.-b
		b=1.-old
	var c=1.-a-b
	a*=.54+.46*a
	b*=.54+.46*b
	c*=.54+.46*c
	var y=(c*h0+a*h1+b*h2)/(a+b+c)
	# The rapid bends of the stream must not lift or sink the entire
	# adjacent hillside. Limit the rise from the water, easing into the hill.
	var cap=.435*(bank_distance-4.2)
	var blend=maxf(.42-absf(y-cap),0.)
	return maxf(0.,minf(y,cap)-blend*blend/1.68)

