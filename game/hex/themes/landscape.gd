extends RefCounted
# Isolated visual random stream. All locations on the playable board come from Country.
const Craft=preload("res://game/themes/jade/craft.gd")
var rng=RandomNumberGenerator.new()
var trees=[]
var hill
var hamlet

func canopy(kind):
	var c=Craft.new()
	c.bar(Vector3.ZERO,Vector3.UP*2.3,.16,"693f2a",.085,6)
	var hues=[["22644a","418639","87b63f","bdd748"],["22543b","2f763e","64a32e","a0c93a"],["9e4964","df7d8c","f8adb1","ffe2cf"],["a56d24","d58b18","eeb934","ffdf6e"]][kind]
	c.crown(Vector3.UP*1.96,1.53,hues[0],9)
	for i in 7:
		var v=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var t=v*(.95-.086*i)+Vector3.UP*(1.74+.193*i)
		c.crown(t,.93-.032*i,hues[1+i/3],8)
	c.crown(Vector3(.18,3.28,-.1),.65,hues[3],7)
	return c.mesh()

func ridge():
	var q=Craft.new()
	for i in 5:
		var r=1.75 if i else 2.7
		var h=4.3+i*.25 if i else 8.
		q.frame=Transform3D(Basis(Vector3.UP,i*2.4),Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*(1.94 if i else 0.))
		q.loft([[-2.7,r*1.2,r*1.1],[h*.26,r*.89,r],[h*.64,r*.55,r*.58,.31,.19],[h,r*.095,r*.18,.58,.17]],["657496","78829c","625f75","8987a0","667f94"][i],6)
		q.loft([[h*.68,r*.52,r*.56,.34,.19],[h*.87,r*.28,r*.3,.46,.17],[h+.08,r*.09,r*.18,.58,.17]],"ede2c2" if i==0 else "c5bca7",6)
	return q.mesh()

func put(t,mesh,x,z,size):
	t.add_mesh(mesh,Vector3(x,t.level(x,z)-.1,z),size,rng.randf_range(0.,TAU))

func grove(t,center,r,count,hue):
	for j in count:
		var d=sqrt(float(j)/count)*r
		var v=center+Vector2.from_angle(j*2.4)*d
		if t.waterway and absf(v.x-t.bank(v.y))<3.5:continue
		var k=hue if hue>1 and j%3!=0 else j%2
		put(t,trees[k],v.x,v.y,rng.randf_range(.78,1.16)*(1.12-.32*d/r))

func paint(t,ground):
	rng.seed=7813
	for kind in 4:trees.append(canopy(kind))
	hill=ridge()
	hamlet=Craft.new().make_piece(11,false)
	for p in t.groves:grove(t,p,3.65,12,0)
	for v in t.peaks:
		if v.y>=4.5:put(t,hill,v.x,v.z,.69)
	# Framing scenery stays outside the 13 x 9 board.
	for side in [-1,1]:
		for i in 8:
			var z=-48.+i*13.
			var x=side*rng.randf_range(62.,69.)
			if i in ([0,1,2,3,7] if side<0 else [0,4,5,6,7]):
				put(t,hill,x,z,rng.randf_range(1.35,2.12))
			grove(t,Vector2(x-side*2.,z),6.,21,2 if i==6 else 0)
			grove(t,Vector2(x+side*7.,z+4),6.6,17,3 if i==3 else 0)
		for i in 8:
			var x=-49.+i*14.
			if absf(x)<7.:continue
			grove(t,Vector2(x,side*51.),6.,15,2 if i==2 else 0)
		if ground==0:
			t.add_mesh(hamlet,Vector3(side*63.,.3,-side*22.),2.2,.32*side)
			grove(t,Vector2(side*62.,side*32.),5.,15,2)
	if ground==0:t.farmland()
	var q=Craft.new()
	if t.waterway:
		for i in 155:
			var z=rng.randf_range(-59.,59.)
			if absf(fposmod(z+15.,30.)-15.)<2.15:continue
			var x=t.bank(z)+(1 if i%2 else -1)*rng.randf_range(2.49,3.26)
			var r=rng.randf_range(.15,.63)
			q.frame.origin=Vector3(x,t.level(x,z),z)
			q.loft([[-.38,r,r],[r*.46,r*.97,r*.78],[r*.8,r*.43,r*.46]],["889198","bbad92","e2c484"][i%3],6)
	for i in 1100:
		var x=rng.randf_range(-58.,58.)
		var z=rng.randf_range(-51.,51.)
		if t.waterway and absf(x-t.bank(z))<3.34:continue
		if absf(fposmod(z+15.,30.)-15.)<1.66:continue
		var marsh=t.tile_at(Vector2(x,z))=="沼泽"
		var y=t.level(x,z)
		q.frame.origin=Vector3(x,y-.07,z)
		for j in 3:
			var tip=Vector3((j-1)*.23,.78 if marsh else .27,.15*j)
			q.bar(Vector3.ZERO,tip,.053,"887e28" if marsh else "80ab35",.01,4)
			if marsh:q.bar(tip,tip+Vector3.UP*.17,.047,"823821")
	q.add(t.roots)
