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
	if absf(x)<56. and absf(z)<43. and t.relief.by_road(Vector2(x,z)):return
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
		if hue==0 and t.rolling and d<2.35:continue
		var k=3 if rng.randf()<.46 else 2 if hue and j%3==1 else j%2
		var size=rng.randf_range(.74,1.32)*(1.1-.29*d/r)
		if hue==0 and v.y>center.y:size*=.58
		put(t,trees[k],v.x,v.y,size*(1.21 if k==3 else 1.))

# Neutral crossings have level decks so walking and attack contacts stay on the grid.
static func span(row):
	var q=Craft.new()
	if row==4:
		for x in range(-5,5):
			for z in range(-2,2):
				q.block(Vector3(x+.5,.035,z+.5),Vector3(.985,.31,.986),["938672","b0a58c","a09683"][posmod(3*x+z,3)])
		for sign_z in [-1,1]:
			var z=sign_z*1.98
			q.block(Vector3(0,-.08,z),Vector3(10.36,.61,.35),"726857")
			for x in range(-5,6,2):
				var post=Vector3(x,.14,z)
				q.block(post+Vector3.UP*.48,Vector3(.33,1.1,.33),"b8af96",.87)
				q.block(post+Vector3.UP*1.08,Vector3(.45,.16,.45),"d9ceb0")
				q.bar(post+Vector3.UP*1.14,post+Vector3.UP*1.43,.204,"b29d72",.061,7)
				if absi(x)==5:
					q.block(post+Vector3.DOWN*.36,Vector3(.92,1.04,.93),"635b4c")
					q.bar(post+Vector3.UP*1.23,post+Vector3.UP*2.38,.071,"442a1f")
					q.bar(post+Vector3.UP*1.52,post+Vector3.UP*2.07,.258,"b9361a",.25,8)
					for y in [1.52,2.07]:q.bar(post+Vector3.UP*y,post+Vector3.UP*(y+.09),.285,"dba54f",.19,8)
			for y in [.49,.91]:q.block(Vector3(0,y,z),Vector3(10.1,.154,.22),"c4b698")
			for x in [-3,0,3]:q.block(Vector3(x,-.8,z),Vector3(.77,1.5,.6),"695f51",.83)
	else:
		# A narrow raft crossing with lashed timber and drooping hand ropes.
		for x in range(-4,5,2):
			var a=Vector3(x,-.23,-2.12)
			q.bar(a,a+Vector3(0,0,4.24),.42,"794427",.41,9)
			q.bar(a+Vector3(0,0,-.08),a,.32,"bc8853",.33,9)
		for x in 26:
			q.block(Vector3((x-12.5)*.37,.145,0),Vector3(.352,.15,2.88+.12*sin(x)),["88613c","a77e52","815436"][x%3])
		for z in [-1.47,1.47]:
			for x in [-4.5,-1.5,1.5,4.5]:
				q.bar(Vector3(x,-.36,z),Vector3(x,1.,z),.092,"543524")
				if x>4.:continue
				for i in 6:
					var a=Vector3(x+i*.5,.91-.28*sin(i*PI/6.),z)
					var b=Vector3(x+i*.5+.5,.91-.28*sin((i+1)*PI/6.),z)
					q.bar(a,b,.042,"d7b578",.042,4)
	return q.mesh()

func riverbank(t):
	var q=Craft.new()
	# Gravel shelves and clusters of willow saplings between the fords.
	for interval in 8:
		var z=-35.+10.*interval+rng.randf_range(-1.,1.)
		var bank=-1 if interval in [0,2,5,6] else 1
		var center=Vector2(t.water_center(z)+bank*3.89,z)
		for j in 17:
			var v=center+Vector2(rng.randf_range(-.93,.93),rng.randf_range(-1.89,1.89))
			var y=t.level(v.x,v.y)
			q.frame=Transform3D(Basis(Vector3.UP,j*2.4),Vector3(v.x,y-.12,v.y))
			var r=rng.randf_range(.15,.49)
			q.loft([[-.36,r,r],[r*.44,r*.92,r*.74],[r*.76,r*.65,r*.38]],["a29371","777265","545953"][j%3],5)
		if interval in [1,4,5,7]:
			for j in 4:
				var v=center+Vector2(bank*(.31+j*.21),j*.7-1.26)
				if t.level(v.x,v.y)<1.:put(t,trees[j%2],v.x,v.y,rng.randf_range(.41,.79))
	q.add(t.roots)

func encampment(t,side):
	var q=Craft.new()
	var dye=t.style.flags[0 if side<0 else 1]
	for i in 5:
		var p=Vector3(side*(25.+4.92*i),.03,-side*(44.45+1.49*sin(i*2.4)))
		q.frame=Transform3D(Basis(Vector3.UP,(PI if side<0 else 0.)+.21*sin(i)).scaled(Vector3.ONE*(1.17 if i==2 else .84)),p)
		q.loft([[-.23,1.65,1.52],[1.34,1.48,1.4]],"73573e",8)
		q.loft([[1.31,1.81,1.77],[1.91,1.08,1.04],[2.97,.13,.13]],"917a57",8)
		q.loft([[1.29,1.85,1.8],[1.52,1.58,1.58]],dye,8)
		q.block(Vector3(0,.58,1.47),Vector3(.79,1.24,.055),"352e27")
		q.bar(Vector3(0,2.73,0),Vector3(0,4.37,0),.052,"48372c")
		q.quad(Vector3(0,4.28,0),Vector3(1.9,4.04,.23),Vector3(1.55,3.76,.07),Vector3(0,3.59,0),dye)
	q.add(t.roots)

func rock_shader():return preload("res://game/hex/themes/cliffs.gdshader")

func paint(t,ground):
	rng.seed=7813+int(t.relief.phase*1000.)
	for kind in 4:trees.append(canopy(kind))
	hill=ridge()
	var slate=ShaderMaterial.new()
	slate.shader=rock_shader()
	slate.set_shader_parameter("erosion",t.noise)
	hill.surface_set_material(0,slate)
	hamlet=Craft.new().make_piece(11,false)
	for p in t.groves:
		grove(t,p,3.62,rng.randi_range(12,18),0)
		# A lower skirt breaks up the round silhouette while preserving adjacent cell centers.
		var drift=rng.randf_range(0.,TAU)
		for j in 9:
			var v=p+Vector2.from_angle(drift+j*.57)*rng.randf_range(3.09,4.47)
			if t.waterway and absf(v.x-t.water_center(v.y))<3.88:continue
			put(t,trees[j%2 if j%4 else 2],v.x,v.y,rng.randf_range(.24,.47))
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
			if t.urban and side>0:x+=15.
			if i in ([0,1,2,3,7] if side<0 else [0,4,5,6,7]):
				put(t,hill,x,z,rng.randf_range(1.42,2.06))
			grove(t,Vector2(x-side*2.,z),6.,21,2 if i==6 else 0)
			grove(t,Vector2(x+side*7.,z+4),6.6,17,3 if i==3 else 0)
		for i in 8:
			var x=-49.+i*14.
			if absf(x)<7.:continue
			grove(t,Vector2(x,side*(58. if t.urban and x>10. else 51.)),6.,15,2 if i==2 else 0)
		if ground==0 and (not t.urban or side<0):
			t.add_mesh(hamlet,Vector3(side*63.,.3,-side*22.),2.2,.32*side)
			grove(t,Vector2(side*62.,side*32.),5.,15,2)
	if t.waterway:riverbank(t)
	flush_trees(t.roots)
	if ground==0:
		t.farmland(true)
		for side in [-1,1]:
			if side<0 or not t.urban:encampment(t,side)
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
		if t.urban and x>-4.:continue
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
