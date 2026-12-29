extends "res://game/themes/han.gd"
# Reuse the M5.30 Han streets, palace compounds, timber halls and garrison.
# Only the jade renderer calls assemble. Geometry faces the road along +Z.
const MAT=preload("res://game/themes/jade/wards.gdshader")
const DEPTH=[0.,1.06,1.48,1.74,1.98]
const HEIGHT=[0.,1.58,2.29,2.56,2.83]
const RADII=[3.85,4.18,4.82,6.04,8.42]
var tier=1
var masonry="817663"
var coping="aa9a80"
var root_stone="544e45"
var wet=false
var mast=Vector3.ZERO

# Use vertex alpha as a material tag. Bricks must never appear on plaster,
# nor roof ribs on green leaves. Neither shader branch uses transparency.
func paint(c):
	if c is Color:return c
	var color=super.paint(c)
	if c==slate or c=="4e565a":color.a=.75
	elif c==masonry or c==coping:color.a=.5
	elif c in ["465325","86902c","647d32"]:color=color.darkened(.22)
	return color

# Subtle sweep on broad hip roofs. The ridge and lip are fired tile, not gilt.
func slope(p,w,d,h,side,u,t):
	var x=lerpf(w,maxf(.16,w-d*.81),t)
	var z=lerpf(d,.015,t)
	var lift=h*(t*(.64+.36*t)+pow(absf(u),3.)*(.075+(.24 if wet else .17)*(1.-t)))
	return p+Vector3([x*u,x,-x*u,-x][side],lift,[z,-z*u,-z,z*u][side])

func hall_roof(p,w,d,h):
	var n=8 if fine and w>2. else 4
	var rings=3 if fine else 2
	block(p-Vector3.UP*.095,Vector3(w*1.8,.20,d*1.78),DARK)
	for side in 4:
		for j in n:
			var u=2.*j/n-1.
			var v=2.*(j+1)/n-1.
			var a=slope(p,w,d,h,side,u,0.)
			var b=slope(p,w,d,h,side,v,0.)
			var lip=Vector3.DOWN*.135
			quad(a+lip,b+lip,b,a,"393536")
			for k in range(1,rings+1):
				var c=slope(p,w,d,h,side,u,float(k)/rings)
				var f=slope(p,w,d,h,side,v,float(k)/rings)
				quad(a,b,f,c,slate)
				if j==0:bar(a,c,.054,"555659",.067,5)
				a=c
				b=f
	var ridge=maxf(.16,w-d*.81)
	var top=p+Vector3.UP*(h*1.04)
	block(top,Vector3(ridge*2+.13,.16,.17),"545254")
	if fine or w>2.:
		for s in [-1,1]:
			var tip=top+Vector3.RIGHT*ridge*s
			bar(tip,tip+Vector3(s*.13,.21,0),.106,"665548",.046,5)
	if is_zero_approx(p.x) and p.z<0. and top.y>mast.y:mast=top

func plinth(p,w,d,h):
	# Sloped battered base, dark foundation and a projecting stone cap.
	block(p+Vector3.UP*(h*.5-.45),Vector3(w,h+.90,d),masonry,.935)
	var toe=minf(h*.32,.61)
	block(p+Vector3.UP*(toe*.5-.44),Vector3(w+.09,toe+.88,d+.09),root_stone,.97)
	block(p+Vector3.UP*(h-.13),Vector3(w*.965,.16,d*.965),"4e493f")
	block(p+Vector3.UP*h,Vector3(w*.985,.17,d*.985),coping)

func crenels(length,y,z):
	var count=maxi(1,roundi(length/.86))
	var step=length/count
	block(Vector3(0,y+.17,z),Vector3(length,.23,.38),masonry)
	for j in count:
		var p=Vector3((j+.5)*step-length*.5,y+.43,z)
		block(p,Vector3(step*.63,.42,.39),masonry)
		if fine:block(p+Vector3.UP*.205,Vector3(step*.69,.073,.435),coping)

func rampart(p,length,side=false):
	var saved=frame
	var angle=signf(p.x)*PI*.5 if side else PI if p.z<0. else 0.
	frame=Transform3D(Basis(Vector3.UP,angle),p)
	var d=DEPTH[tier-1]
	var h=HEIGHT[tier-1]
	plinth(Vector3.ZERO,length+.12,d,h)
	crenels(length,h,d*.46-.19)
	block(Vector3(0,h+.16,-d*.42),Vector3(length,.22,.19),masonry)
	if tier>=4 and (p.z<0. or side and tier==4):
		plinth(Vector3(0,0,d*.48),1.98,1.15,h+.03)
		block(Vector3(0,h+.28,d*.48+.35),Vector3(1.86,.49,.38),masonry)
	frame=saved

func tower(p,high=3.):
	var width=2.54+.10*(tier-3)
	if tier==5:
		# Keep the eaves inside the 20-unit picking and placement envelope.
		p.x-=signf(p.x)*.35
		p.z-=signf(p.z)*.31
	high+=.22*(tier-2)
	plinth(p,width,width,high)
	block(p+Vector3.UP*(high+.13),Vector3(width*.93,.24,width*.93),beam)
	hall(p+Vector3.UP*(high+.2),width*.602,width*.56,1.34,.71,2)

func small_wall(side,r):
	var h=HEIGHT[1]
	var d=DEPTH[1]
	for z in [-r,r]:
		var front=z>0.
		var gap=1.1 if front else 0.
		plinth(Vector3(side*(r+gap)*.5,0,z),r-gap+.06,d,h)
		plinth(Vector3(side*r,0,z),1.46,1.46,h+.24)
		hall_roof(Vector3(side*r,h+.36,z),.93,.9,.47)
	plinth(Vector3(side*r,0,0),d,2*r,h)
	var saved=frame
	frame=Transform3D(Basis(Vector3.UP,side*PI*.5),Vector3(side*r,0,0))
	crenels(2*r-1.45,h,.26)
	frame=Transform3D(Basis(Vector3.UP,PI),Vector3(side*r*.5,0,-r))
	crenels(r-1.38,h,.26)
	frame=saved
	if fine:
		for y in [.41,1.04,1.64]:
			block(Vector3(.52*side,y,r+.4),Vector3(.97,.076,.07),"472b20")
			for x in [.19,.51,.83]:
				block(Vector3(x*side,y,r+.44),Vector3.ONE*.065,"bd8d4c")
		block(Vector3(.053*side,1.,r+.39),Vector3(.05,2.,.056),"3b251c")
	plinth(Vector3(side*1.37,0,r),.58,1.51,2.11)
	block(Vector3(side*1.07,1.12,r+.53),Vector3(.16,2.24,.19),red)

func portal(p,width,open):
	super.portal(p,width,open)
	# Extend the cheeks forward, leaving a deep central recess and an open sight line.
	for s in [-1,1]:
		plinth(p+Vector3(s*1.75,0,.42),1.32,2.26,2.48)
		block(p+Vector3(s*1.08,1.13,1.39),Vector3(.165,2.35,.24),red)
		if fine:
			for y in [.47,1.14,1.74]:
				block(p+Vector3(s*.51,y,.645),Vector3(.98,.068,.04),"483124")
	block(p+Vector3(0,2.38,1.17),Vector3(4.76,.29,.85),beam)
	block(p+Vector3(0,2.59,1.19),Vector3(4.9,.15,.89),coping)

func barbican(r,level):
	var reach=3.06 if level==4 else 3.47
	var half=2.93 if level==4 else 3.24
	var h=2.02 if level==4 else 2.32
	var saved=frame
	for s in [-1,1]:
		plinth(Vector3(s*half,0,r+reach*.5),1.22,reach+.08,h)
		plinth(Vector3(s*(half+1.6)*.5,0,r+reach),half-.39,1.34,h)
		frame.origin=Vector3(s*half,0,r+reach)
		plinth(Vector3.ZERO,1.53,1.55,h+.22)
		crenels(1.45,h+.22,.49)
		frame=Transform3D(Basis(Vector3.UP,s*PI*.5),Vector3(s*half,0,r+(reach+.16)*.5))
		crenels(reach-1.35,h,.36)
		frame=saved
		block(Vector3(s*1.06,1.04,r+reach+.55),Vector3(.16,2.12,.26),red)
		if fine:
			var p=Vector3(s*half,h+.1,r+reach)
			bar(p,p+Vector3.UP*1.85,.042,beam,.032,5)
			block(p+Vector3(.28*s,1.35,0),Vector3(.54,.85,.045),"873325")
			block(p+Vector3(.28*s,1.06,0),Vector3(.54,.063,.052),"b58c54")
	block(Vector3(0,h-.08,r+reach),Vector3(3.84,.28,1.45),beam)
	hall_roof(Vector3(0,h+.15,r+reach),2.02,1.02,.65)
	block(Vector3(0,-.43,r+reach*.5),Vector3(2.*half,.98,reach+.6),"948369")

# Vertex buffers are shared between settlements. Climate and selection metadata
# live on each regional mesh. Keep the same local +Z road axis as the Han wards.
static var earth_surfaces=[]
static var earth_meshes={}

static func earth_buffer(reader):
	return reader.get_data(reader.get_u32())[1]

static func read_earth():
	var file=FileAccess.get_file_as_bytes("res://game/themes/jade/earth5312.bin")
	if file.size()<8 or file.slice(0,4).get_string_from_ascii()!="REED":return false
	var length=file.decode_u32(4)
	if length>12000000:return false
	var reader=StreamPeerBuffer.new()
	reader.data_array=file.slice(8).decompress(length,FileAccess.COMPRESSION_DEFLATE)
	if reader.get_size()!=length:return false
	var materials=[]
	for i in 6:
		var mat=StandardMaterial3D.new()
		mat.roughness=.88
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		if i<5:
			var image=Image.new()
			if image.load_webp_from_buffer(earth_buffer(reader))!=OK:return false
			image.generate_mipmaps()
			mat.albedo_texture=ImageTexture.create_from_image(image)
		else:
			mat.vertex_color_use_as_albedo=true
			mat.vertex_color_is_srgb=true
		materials.append(mat)
	var levels=[]
	for detail in 2:
		var parts=[]
		for i in 6:
			var arrays=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=earth_buffer(reader).to_vector3_array()
			arrays[Mesh.ARRAY_NORMAL]=earth_buffer(reader).to_vector3_array()
			arrays[Mesh.ARRAY_TEX_UV]=earth_buffer(reader).to_vector2_array()
			arrays[Mesh.ARRAY_COLOR]=earth_buffer(reader).to_color_array()
			arrays[Mesh.ARRAY_INDEX]=earth_buffer(reader).to_int32_array()
			parts.append([arrays,materials[i]])
		levels.append(parts)
	if reader.get_available_bytes()!=0:return false
	earth_surfaces=levels
	return true

static func earth_town(nearby,climate):
	var lod=0 if nearby else 1
	var key=str(climate)+str(lod)
	if earth_meshes.has(key):return earth_meshes[key]
	if earth_surfaces.is_empty() and not read_earth():
		push_error("Earth town unavailable")
		return null
	var result=ArrayMesh.new()
	result.resource_name="jade_earth_5312"
	for part in earth_surfaces[lod]:
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part[0])
		result.surface_set_material(result.get_surface_count()-1,part[1])
	result.set_meta("climate",climate)
	result.set_meta("curtain_depth",1.7712)
	result.set_meta("mast",Vector3(0,2.51,-1.96))
	result.set_meta("pick_bounds",[
		AABB(Vector3(-5.02,0,-5.02),Vector3(10.04,2.47,10.41)),
		AABB(Vector3(-1.42,0,-2.86),Vector3(2.84,2.61,2.04)),
		AABB(Vector3(-1.84,0,2.88),Vector3(3.68,4.33,2.34))])
	earth_meshes[key]=result
	return result

func assemble(c,nearby,capital,climate):
	fine=nearby
	tier=clampi(c.level,1,5)
	if tier==2:
		var town=earth_town(nearby,climate)
		if town!=null:return town
	wet=climate in ["river","basin","palm"]
	var palette={
		"river":["706e62","314c50","9c9982"],
		"basin":["77705e","304349","a1967e"],
		"palm":["776b56","354d49","a99978"],
		"gobi":["a47b50","59413a","c19b6c"],
		"steppe":["91724f","484241","b49870"],
		"snow":["73767a","475668","b6b9b6"],
		"green":["786e60","384348","9d9488"]
	}.get(climate,["817665","39424b","a39983"])
	masonry=palette[0]
	slate=palette[1]
	coping=palette[2]
	root_stone=Color(masonry).darkened(.25)
	root_stone.a=.5
	cloth=["913729","79512d","66392a"][int(c.p)%3]
	city(tier,capital,"")
	if tier==1:mast=Vector3(.46,2.58,-1.96)
	# The outer gate has its own real footprint. The separate roof volume
	# keeps the palace selectable without using its height over the whole city.
	var r=RADII[tier-1]+(.17 if capital else 0.)
	var h=HEIGHT[tier-1]+.67
	var hw=[1.1,2.34,2.47,3.02,3.62][tier-1]
	var hd=[.86,1.24,1.45,1.63,1.84][tier-1]
	var reach=[0.,.86,1.65,4.08,4.49][tier-1]
	var bounds=[AABB(Vector3(-r-.46,0,-r-.46),Vector3(2*r+.92,h,2*r+.92)),
		AABB(Vector3(-hw,0,mast.z-hd),Vector3(2*hw,mast.y+.26,2*hd))]
	if tier>=4:bounds.append(AABB(Vector3(-3.6,0,r),Vector3(7.2,3.24,reach)))
	var result=mesh("jade_han_5311",MAT)
	result.set_meta("mast",mast)
	result.set_meta("climate",climate)
	result.set_meta("pick_bounds",bounds)
	result.set_meta("curtain_depth",DEPTH[tier-1])
	return result
