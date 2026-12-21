extends RefCounted
# Isolated visual random stream. All locations on the playable board come from Country.
const Craft=preload("res://game/themes/jade/craft.gd")
var rng=RandomNumberGenerator.new()
var trees=[]
var hill
var hamlet
var groups={}

func canopy(kind):
	var c=Craft.new()
	if kind==3:
		c.grove(4,false)
		for i in c.colors.size():c.colors[i]=c.colors[i].lerp(Color("22433c"),.44)
	else:
		var hues=[["1d3e33","31553e","59733a","91974b"],["15382f","295143","3f6b48","738c4d"],["493d2c","85532b","ac7232","ce9a48"]][kind]
		c.bar(Vector3.DOWN*.3,Vector3.UP*2.42,.15,"513826",.055,6)
		c.crown(Vector3.UP*2.04,1.12,hues[0],6)
		for i in 10:
			var dir=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
			var p=dir*(1.05-.062*i)+Vector3.UP*(1.42+.172*i+rng.randf_range(-.26,.26))
			c.crown(p,rng.randf_range(.58,.92),hues[1+i/6],6)
			c.crown(p+dir*.24+Vector3.UP*.39,rng.randf_range(.32,.57),hues[2+i%2],5)
		c.crown(Vector3(.13,3.42,0),.58,hues[3],6)
	return c.mesh("jade_wood",preload("res://game/themes/jade/wood.gdshader"))

# Split rock faces with a common tilt, stepped ledges and darker talus below.
func ridge():
	var q=Craft.new()
	for i in 20:
		var d=sqrt(i)*.86
		var center=Vector2.from_angle(i*2.4)*d
		var height=(8.85-1.85*d)*rng.randf_range(.69,1.13) if i else 8.96
		var r=rng.randf_range(1.35,2.05)-d*.21
		var angle=rng.randf_range(-.47,.47)
		q.frame=Transform3D(Basis(Vector3.UP,angle),Vector3(center.x,0,center.y))
		var levels=[]
		var sides=6
		var col=Color(["4a5153","555851","4c5255","665f54","575856"][i%5])
		for k in 4:
			var ring=[]
			for j in sides:
				var ray=Vector2.from_angle(j*TAU/sides)*r*[1.5,1.02,.76,.43][k]*rng.randf_range(.8,1.15)
				var y=-1.5 if not k else height*([0.,.44,.8,1.][k]+rng.randf_range(-.11,.06))
				ring.append(Vector3(ray.x+.13*y,y,ray.y*.83-.073*y))
			levels.append(ring)
			if not k:continue
			for j in sides:
				var tone=col.lightened(.058*k+rng.randf_range(-.04,.058))
				q.quad(levels[k-1][j-1],ring[j-1],ring[j],levels[k-1][j],tone)
		var top=Vector3(.13*height,height*1.07,-.073*height)
		for j in sides:q.quad(levels[3][j-1],top,top,levels[3][j],col.lightened(.35))
	return q.mesh()

func put(t,mesh,x,z,size):
	# Bucket repeated trees by mesh and sector to retain close-up culling.
	var key=Vector3i(trees.find(mesh),floori(x/32.),floori(z/32.))
	if not groups.has(key):
		groups[key]=[mesh,[]]
	var rot=Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(Vector3.ONE*size)
	groups[key][1].append(Transform3D(rot,Vector3(x,t.level(x,z)-.1,z)))

func flush_trees(parent):
	for batch in groups.values():
		var layer=MultiMeshInstance3D.new()
		var data=MultiMesh.new()
		data.transform_format=MultiMesh.TRANSFORM_3D
		data.mesh=batch[0]
		data.instance_count=batch[1].size()
		for i in data.instance_count:data.set_instance_transform(i,batch[1][i])
		layer.multimesh=data
		parent.add_child(layer)
	groups.clear()

func grove(t,center,r,count,hue):
	for j in count:
		var d=sqrt(float(j)/count)*r*rng.randf_range(.83,1.08)
		var v=center+Vector2.from_angle(j*2.4+rng.randf_range(-.29,.29))*d
		if t.waterway and absf(v.x-t.water_center(v.y))<3.68:continue
		var k=3 if rng.randf()<.46 else 2 if hue and j%3==1 else j%2
		var size=rng.randf_range(.74,1.32)*(1.1-.29*d/r)
		put(t,trees[k],v.x,v.y,size*(1.21 if k==3 else 1.))

func paint(t,ground):
	rng.seed=7813
	for kind in 4:trees.append(canopy(kind))
	hill=ridge()
	hamlet=Craft.new().make_piece(11,false)
	for p in t.groves:grove(t,p,3.72,15,0)
	for v in t.peaks:
		if v.y>=4.5:
			t.add_mesh(hill,Vector3(v.x,0,v.z),.94,rng.randf_range(-.79,.79))
			for j in 8:
				var pos=Vector2(v.x,v.z)+Vector2.from_angle(j*2.4)*rng.randf_range(2.85,4.12)
				if t.waterway and absf(pos.x-t.water_center(pos.y))<3.7:continue
				put(t,trees[3 if j%3 else 1],pos.x,pos.y,rng.randf_range(.39,.73))
	# Framing scenery stays outside the 13 x 9 board.
	for side in [-1,1]:
		for i in 8:
			var z=-48.+i*13.
			var x=side*rng.randf_range(62.,69.)
			if i in ([0,1,2,3,7] if side<0 else [0,4,5,6,7]):
				put(t,hill,x,z,rng.randf_range(1.42,2.06))
			grove(t,Vector2(x-side*2.,z),6.,21,2 if i==6 else 0)
			grove(t,Vector2(x+side*7.,z+4),6.6,17,3 if i==3 else 0)
		for i in 8:
			var x=-49.+i*14.
			if absf(x)<7.:continue
			grove(t,Vector2(x,side*51.),6.,15,2 if i==2 else 0)
		if ground==0:
			t.add_mesh(hamlet,Vector3(side*63.,.3,-side*22.),2.2,.32*side)
			grove(t,Vector2(side*62.,side*32.),5.,15,2)
	flush_trees(t.roots)
	if ground==0:t.farmland()
	var q=Craft.new()
	if t.waterway:
		for i in 244:
			var z=rng.randf_range(-59.,59.)
			if absf(fposmod(z+15.,30.)-15.)<2.15:continue
			var x=t.water_center(z)+(1 if i%2 else -1)*rng.randf_range(3.1,3.83)/t.style.channel_scale(z)
			var r=rng.randf_range(.09,.43)
			q.frame.origin=Vector3(x,t.level(x,z)-.08,z)
			q.loft([[-.38,r,r],[r*.46,r*.97,r*.78],[r*.8,r*.43,r*.46]],["58605a","736b58","887c62"][i%3],6)
			if i%4==0:
				for j in 5:
					var stem=Vector3(.11*j,.03,0)
					var tip=stem+Vector3(.18,.65+.42*sin(i+j),.09)
					q.quad(stem,stem+Vector3.RIGHT*.079,tip,tip,"69713a")
	for i in 2400:
		var x=rng.randf_range(-58.,58.)
		var z=rng.randf_range(-51.,51.)
		if t.waterway and absf(x-t.water_center(z))<3.34:continue
		if absf(fposmod(z+15.,30.)-15.)<1.66:continue
		var marsh=t.tile_at(Vector2(x,z))=="沼泽"
		var y=t.level(x,z)
		q.frame.origin=Vector3(x,y-.07,z)
		for j in 3:
			var tip=Vector3((j-1)*.23,.78 if marsh else .27,.15*j)
			q.quad(Vector3.ZERO,Vector3.RIGHT*.09,tip,tip,"887e28" if marsh else "708137" if i%3 else "ae9d56")
			if not marsh and i%13==0:q.block(tip,Vector3(.123,.065,.123),"e9c775" if j else "ece6d6")
			if marsh:q.bar(tip,tip+Vector3.UP*.17,.047,"823821")
	q.add(t.roots)
