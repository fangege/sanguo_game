extends RefCounted
# Presentation only. Snapshot a single order so impacts use actual resolved losses.
var stage
var motion=preload("res://game/hex/motion.gd").new()
var fx=preload("res://game/hex/tactic_fx.gd").new()
var cells=[]
var valley
var sprites
var clock=0.
var age=0.
var duration=0.
var before={}
var counts=[]
var walls={}
var joining=false
var actor=-1
var escort=-1
var partner=-1
var partner_escort=-1
var route=[]
var action=""
var ascending=false
var departed=false
var impact=.51
var target
var cell
var origin
var board
const GOLD=Color("f3cf83")
const LIGHT=Color("fff1c8")
const INK=Color("121f24")
const BLUE=Color("174976")
const RED=Color("882f24")
const GLOW=[Color("67dcff"),Color("ff9768")]

func _init():
	valley=texture("valley",true)
	sprites=texture("legions",false)

func texture(name,webp):
	var im=Image.new()
	var path="res://game/hex/"+name+".bin"
	if not FileAccess.file_exists(path):return null
	var bytes=FileAccess.get_file_as_bytes(path)
	var err=im.load_webp_from_buffer(bytes) if webp else im.load_png_from_buffer(bytes)
	if err!=OK:
		push_warning("Unavailable battlefield texture "+name)
		return null
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func reset(b):
	cells=[]
	board=b
	joining=false
	ascending=false
	age=0.
	duration=0.
	actor=-1
	before={}
	route=[]

func tick(dt):
	clock+=dt
	age+=dt

func point(p):
	return stage.terrain.project(stage.terrain.place(p)) if stage else Vector2(59.+83.*(p.x+p.y*.5),124.+72.*p.y)

func snapshot():
	board.trace=[]
	board.trace_actor=-1
	return [board.units.duplicate(true),board.army.count.duplicate(),board.forts.duplicate(),board.ladder.rider]

func animate(saved):
	if not board.trace:return .07
	before=saved[0]
	counts=saved[1]
	walls=saved[2]
	var start=board.trace[0]
	var end=board.trace[1]
	cell=end
	origin=point(start)
	target=point(end)
	actor=board.trace_actor
	escort=-1
	partner=-1
	partner_escort=-1
	route=[]
	if actor<0:
		duration=0.
		return .08
	age=0.
	var u=before[actor]
	impact=.48
	joining=false
	# A lethal escort strike can remove the rider before the animation starts.
	var resolved=board.units.get(actor)
	ascending=board.ladder.rider==actor and start==end and board.ladder.posted(end)
	departed=saved.size()>3 and saved[3]==actor and resolved!=null and resolved.p!=start
	if ascending:
		# Two heights of the same outside tile, never a swap with the garrison.
		action="行军"
		escort=board.companion(u,before)
		cells=[start,start]
		route=[origin,origin]
		duration=.64+minf(1.86,counts[actor]*.00032)
		return duration
	if resolved!=null and resolved.p!=start:
		action="行军"
		escort=board.companion(u,before)
		var other=board.occupant(start)
		if u.k<7 and other>=0 and before[other].p==end:
			partner=other
			partner_escort=board.companion(before[other],before)
		cells=[]
		var pos=end
		while pos!=start and board.prev.has(pos):
			cells.push_front(pos)
			route.push_front(point(pos))
			if board.door_step(board.prev[pos],pos):
				cells.push_front(board.gate)
				route.push_front(point(board.gate))
			pos=board.prev[pos]
		cells.push_front(start)
		route.push_front(origin)
		joining=u.k==7 and board.occupant(end)>=0
		var per_cell=.205 if board.mounted(u) else .34 if u.k==6 else .29
		if partner>=0:per_cell=.48
		duration=.22+per_cell*(route.size()-1)+(.42 if joining else 0.)
	else:
		# The AI selects its skill after snapshot(), before resolving the attack.
		action="斩将" if resolved==null else board.weapon(resolved,end,walls)
		duration={"冲击":.98,"盾击":.84,"短兵":.8,"长枪":.86,"射将":1.08,"射箭":1.02,"投石":1.22}.get(action,1.)
		impact={"投石":.59,"射将":.65,"射箭":.54,"冲击":.5}.get(action,.48)
		if action in board.arts.RANGE:
			duration=2.05 if board.arts.last.blocked else 1.68
			impact=.42
		if action=="斩将":
			cells=board.charge_path.duplicate()
			duration=.78+.23*(cells.size()-1)
			impact=.5
		if board.wall_hp(end,walls)>0 and board.wall_hp(end)==0:duration=1.35
	return duration

func active():
	return actor>=0 and age<duration

func time():
	return clampf(age/maxf(.001,duration),0.,1.)

func travel():
	var t=clampf(age/maxf(.001,duration-(.42 if joining else 0.)),0.,1.)
	return t+.48*t*(1.-t)*(2.*t-1.)

# The impact holds briefly. Both legs use exactly the same hexes.
func charge_step():
	var t=time()
	var progress=clampf((minf(t,1.-t)-.025)/.455,0.,1.)
	return progress*(1.-.65*(1.-progress))*(cells.size()-1)

func refresh_projection():
	if not active():return
	origin=point(before[actor].p)
	target=point(cell)
	if action=="行军":
		for j in cells.size():route[j]=point(cells[j])

func position(u):
	var c=point(u.p)
	if not active():return c
	var t=time()
	var reverse=u.id==partner or u.id==partner_escort
	if u.id==actor or (action=="行军" and (u.id==escort or reverse)):
		if action=="行军":
			if stage:return stage.terrain.project(stage.bodies[partner if reverse else actor][0].position)
			if reverse:return target.lerp(origin,travel())
			var f=travel()*(route.size()-1)
			var j=mini(floori(f),route.size()-2)
			return route[j].lerp(route[j+1],f-j)-Vector2(0,absf(sin(f*TAU))*3)
		if action in ["斩将","冲击","长枪","盾击","短兵"]:
			return stage.terrain.project(stage.bodies[actor][0].position)
	if c==target and t>impact and action!="行军":
		if u.k<8 and not board.wall_hp(cell,walls):return stage.terrain.project(stage.bodies[u.id][0].position)
	return c

func sprite(h,k,s,f,c,scale_=1.,tint=Color.WHITE):
	if not sprites:
		h.center(c.x,c.y-10,["民","盾","枪","弓","轻","重","投","将","城"][k],17,LIGHT)
		return
	var size=Vector2.ONE*96.*scale_
	h.draw_texture_rect_region(sprites,Rect2(c-size*.5,size),Rect2(f*192+s*768,k*192,192,192),tint)

func banner(h,c,s):
	h.draw_line(c+Vector2(0,14),c+Vector2(0,-11),Color("352619"),2.)
	var m=2.*sin(clock*4.+c.x)
	var poly=PackedVector2Array([c+Vector2(0,-10),c+Vector2(15,-9+m),c+Vector2(11,-4+m),c+Vector2(15,1+m),c+Vector2(0,1)])
	h.draw_colored_polygon(poly,RED if s else BLUE)
	h.draw_polyline(poly,GOLD,1.,true)
	h.draw_circle(c+Vector2(0,-11),2,GOLD)

func buildings(h,hover):
	var forts=walls if active() and time()<impact else board.forts
	if board.urban():
		var mark=point(board.city)
		h.draw_arc(mark,33.,0.,TAU,48,GOLD,2.5,true)
		for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			h.draw_line(mark+d*29.,mark+d*39.,GOLD,3.,true)
		h.draw_rect(Rect2(mark.x+44,mark.y-9,48,20),INK)
		h.center(mark.x+68,mark.y-8,"主城",15,GOLD)
	for p in forts:
		var city=p==board.city
		var c=point(p)
		var hp=forts[p]
		if board.urban():
			if hp==board.wall_max[p] and hover!=p and p!=board.gate:continue
			c=stage.terrain.project(stage.wall_base(p))
			if not hp:
				h.draw_arc(c,24.,0.,TAU,32,Color("ffe09b"),2.,true)
				continue
		if hp:
			var maximum=board.wall_max.get(p,board.spec.gate_hp if city else board.spec.get("outpost_hp",board.spec.gate_hp*.45))
			var fill=clampf(float(hp)/maxf(1.,maximum),0.,1.)
			var w=34 if board.urban() and p!=board.gate else 46
			var bar=c+Vector2(-w*.5,29 if board.urban() else -35)
			h.draw_rect(Rect2(bar,Vector2(w,6)),INK)
			h.draw_rect(Rect2(bar+Vector2.ONE,Vector2((w-2)*fill,4)),GOLD if fill>.4 else Color("ff744e"))
			if fill>.6:continue
		for i in 4:
			var a=fposmod(clock*.7+i*.25,1.)
			h.draw_circle(c+Vector2(16+6*sin(5*a),-6-28*a),3.+6*a,Color(.15,.16,.15,.48*(1.-a)))
			h.draw_circle(c+Vector2(16+3*sin(clock*9.+i),-4-3*i),4.-i*.6,Color(1.,.3+.14*i,.06,.65))

# The board resolves at order time. Light the destination only on arrival.
func buff_ready(u):
	if not active() or action!="行军" or travel()>=1.:return true
	if joining and board.units[actor].bound==u.id:return false
	return u.id!=actor or escort>=0

# Draw broad translucent edges over the 3D lattice, below portraits and labels.
# Project the actual dome so the outline tracks slopes, zoom and melee lunges.
func draw_wards(h):
	for id in stage.aura_fx:
		var fx=stage.aura_fx[id]
		if not fx.visible:continue
		var pos=fx.position
		var radius=stage.WARD_RADIUS*fx.scale.x
		var right=stage.cam.global_basis.x
		var up=stage.cam.global_basis.y
		var rim=PackedVector2Array()
		var base=PackedVector2Array()
		var pulse=.5+.5*sin(clock*2.4)
		for i in 33:
			var angle=PI*i/32.
			rim.append(stage.terrain.project(pos+radius*(right*cos(angle)+up*sin(angle))))
			base.append(stage.terrain.project(pos+radius*Vector3(cos(angle),0.,sin(angle))))
		var shell=rim.duplicate()
		for i in range(31,0,-1):shell.append(base[i])
		h.draw_colored_polygon(shell,Color(.04,.68,1.,.085+.03*pulse))
		h.draw_polyline(rim,Color(.015,.12,.25,.65),4.4,true)
		h.draw_polyline(rim,Color(.02,.76,1.,.22+.08*pulse),7.2,true)
		h.draw_polyline(rim,Color(.37,.94,1.,.98),2.65,true)
		h.draw_polyline(rim,Color(.92,1.,1.,.96),1.15,true)
		var gold=stage.command_fx[id].visible
		var accent=Color("ffb51b") if gold else Color("00c9ff")
		var core=Color("fff2a1") if gold else Color("bcffff")
		h.draw_polyline(base,Color("12263eda"),5.1,true)
		h.draw_polyline(base,Color(accent,.34),7.,true)
		h.draw_polyline(base,accent,3.5,true)
		h.draw_polyline(base,core,1.55,true)
		for i in [0,8,16,24,32]:
			h.draw_circle(rim[i],1.6+.4*pulse,Color("ecffff"))
		if gold:
			# Moving highlights keep specialist command distinct from selection.
			for j in 3:
				var q=fposmod(clock*.24+j/3.,1.)
				var idx=clampi(roundi(q*32.),1,31)
				h.draw_circle(base[idx],2.3,Color(core,sin(q*PI)))

func buff_badge(h,mid,command):
	var c=mid+Vector2(-28,-12)
	var pts=PackedVector2Array()
	for d in [Vector2(0,-8),Vector2(7,-5),Vector2(6,3),Vector2(0,8),Vector2(-6,3),Vector2(-7,-5),Vector2(0,-8)]:
		pts.append(c+d)
	h.draw_colored_polygon(pts.slice(0,6),Color("0b344d"))
	h.draw_polyline(pts,Color("102333"),3.5,true)
	h.draw_polyline(pts,Color("ffe082") if command else Color("81f6ff"),1.8,true)
	var tint=Color("ffe082") if command else Color("afffff")
	h.draw_line(c+Vector2(0,3),c+Vector2(0,-4),tint,2.,true)
	h.draw_polyline(PackedVector2Array([c+Vector2(-3,0),c+Vector2(0,-4),c+Vector2(3,0)]),tint,1.8,true)

func tokens(h,selected):
	draw_wards(h)
	var delayed=active() and action!="行军" and time()<impact
	var list=before if delayed else board.units
	var nums=counts if delayed else board.army.count
	var sorted=list.values()
	sorted.sort_custom(func(a,b):return position(a).y<position(b).y if position(a).y!=position(b).y else a.k<b.k)
	for u in sorted:
		if u.k==8:continue
		var c=position(u)
		if board.urban() and not stage.cinematic:
			var scale_tag=clampf(.84*stage.zoom,.84,1.35)
			h.draw_set_transform(stage.canvas(c),0.,Vector2.ONE*scale_tag)
			c=Vector2.ZERO
		elif stage.zoom>1.:
			var tz=clampf(stage.zoom*.71,1.,1.62)
			if stage.cinematic:
				var pos=stage.terrain.place(u.p)
				var depth=(pos-stage.cam.position).dot(-stage.cam.global_basis.z)
				tz*=clampf(122./maxf(1.,depth),.74,1.16)
			h.draw_set_transform(stage.canvas(c),0.,Vector2.ONE*tz)
			c=Vector2.ZERO
		var playing=active() and actor==u.id
		var alive=not u.done or u.s!=board.phase

		var town=(board.ladder.posted(u.p) or board.wall_hp(u.p,walls if delayed else null)>0) and not (active() and action=="行军" and u.id in [actor,partner,escort,partner_escort])
		if town and board.urban() and u.k<8 and not (playing and action in ["短兵","冲击","长枪","盾击"]):
			var deck=stage.terrain.place(u.p)+stage.deck(u.p)
			var lift=stage.canvas(stage.terrain.project(deck))-stage.canvas(point(u.p))
			var label_scale=clampf(.84*stage.zoom,.84,1.35)
			if stage.cinematic:
				label_scale=clampf(stage.zoom*.71,1.,1.62)*clampf(122./maxf(1.,(deck-stage.cam.position).dot(-stage.cam.global_basis.z)),.74,1.16)
			c+=lift/label_scale
		var stacked=u.k==7 and (town or board.occupant(u.p)!=-1)
		if playing and action=="斩将" and charge_step()>.12:continue
		if playing and action=="行军":
			stacked=joining and travel()>=1.
			if stacked:c+=Vector2(-12,10)
		if stacked:
			h.portrait(u.title,c.x+14,c.y-22,24)
			stage.style.health(h,c+Vector2(26,4),u,24)
			h.draw_rect(Rect2(c.x+13,c.y-23,26,26),GOLD if selected==u.id else GLOW[u.s],false,1.5)
			continue
		if selected==u.id or playing:
			h.draw_arc(c+Vector2(0,4),30,0,TAU,48,Color(1,.86,.43,.7+.25*sin(clock*6)),2.3,true)
		stage.style.tag(h,self,u,c,nums,selected,alive)

	h.draw_set_transform(stage.screen_center-stage.shift*stage.zoom,0.,Vector2.ONE*stage.zoom)

# Physical attacks use the same world-space contacts as the moving meshes.
func physical_fx(h,t):
	var contact=stage.terrain.project(stage.impact_point(self))
	var dir=origin.direction_to(target)
	var wall=board.wall_hp(cell,walls)>0
	var burning=wall and action in ["射箭","投石"] and board.fire_support(before[actor],before)
	if action=="射箭" and board.on_wall(cell,walls) and board.wall_hp(cell)==board.wall_hp(cell,walls):wall=false
	var rock=action=="投石"
	var charge=action in ["冲击","斩将"]
	if action=="斩将":
		var i=mini(floori(charge_step()),cells.size()-2)
		dir=point(cells[i]).direction_to(point(cells[i+1]))
	motion.trail(h,self,t)
	motion.clash(h,self,t,contact,dir)
	if charge and t<impact+.12:
		var head=stage.terrain.project(stage.bodies[actor][0].position)
		var strength=smoothstep(.12,.32,t)*(1.-smoothstep(impact,impact+.12,t))
		for i in 12:
			var p=fposmod(i*.381+t*3.,1.)
			var dust=head-dir*(8.+27.*p)+dir.orthogonal()*sin(i*2.4)*(14.+p*6.)
			h.draw_circle(dust,2.+5.*p,Color(.87,.75,.53,.42*(1.-p)*strength))
	if action in ["射箭","射将"] or rock:
		for i in (1 if rock or before[actor].k>=7 else 9):
			var q=stage.flight(self,i)
			if q<0.:continue
			if q<1.:
				var tail=stage.terrain.project(stage.arc_point(self,i,maxf(0.,q-.11)))
				var tip=stage.terrain.project(stage.arc_point(self,i,q))
				if burning:
					h.draw_line(tail,tip,Color(1.,.24,.01,.54),6.,true)
					h.draw_line(tail,tip,Color("ffd462"),2.,true)
					h.draw_circle(tip,3.,Color("fff4a0"))
					if rock:fx.flames(h,tip,t*2.,.34)
					continue
				if action=="射将":
					for j in 5:
						var next=stage.terrain.project(stage.arc_point(self,i,maxf(0.,q-.04*(j+1))))
						h.draw_line(next,tip,Color(1.,.48,.05,.6-.11*j),9.-j,true)
						h.draw_line(next,tip,Color(1.,.98,.67,1.-.18*j),3.,true)
						tip=next
					var head=stage.terrain.project(stage.arc_point(self,i,q))
					h.draw_circle(head,4.,Color("fff9d0"))
					continue
				h.draw_line(tail,tip,Color(1.,.89,.63,.36 if rock else .64),2. if rock else 1.15,true)
			elif not rock and q<1.24:
				var tip=stage.terrain.project(stage.arc_point(self,i,1.))
				var p=(q-1.)/.24
				h.draw_line(tip,tip+Vector2(sin(i)*5.,-7.)*p,Color(LIGHT,1.-p),1.6,true)
	if t<impact:return
	var k=(t-impact)/(1.-impact)
	if burning and k<.98:fx.flames(h,contact,t*1.6,1.22*(1.-k))
	var heavy=rock or charge or wall
	var broken=wall and not board.wall_hp(cell)
	if heavy:
		for i in (18 if broken else 10):
			var angle=i*2.4
			var offset=Vector2(cos(angle),.54*sin(angle))*sqrt(k)*(34. if broken else 21.)
			var at=contact+offset+Vector2(0,6.-k*(9.+i%5*2.))
			var color=Color("afa28e") if wall else Color("d6b77f")
			h.draw_circle(at,(2.+(i%4)+k*8.)*(1.38 if broken else 1.),Color(color,.52*(1.-k)))
	if action=="射箭":return
	if action=="射将":
		h.draw_arc(contact,6.+24.*sqrt(k),0.,TAU,36,Color(1.,.83,.28,1.-k),3.,true)
		for i in 8:
			var ray=Vector2.from_angle(i*PI/4.)
			h.draw_line(contact+ray*k*33.,contact+ray*(14.+24.*k),Color(1.,.93,.64,1.-k),2.,true)
		return
	var p=clampf(k*3.4,0.,1.)
	if p>=1.:return
	for i in (5 if heavy else 3):
		var ray=dir.rotated((i-2)*1.31+.25)
		var tip=contact+ray*(3.+(8.+i*2.)*p)
		h.draw_line(tip-ray*(6.-4.*p),tip,Color(1.,.89,.65,1.-p),1.8,true)
	if action=="短兵" or action=="盾击":
		var a=dir.angle()
		h.draw_arc(contact-dir*11.,12.+p*4.,a-.92+p*.7,a+.76,12,Color(LIGHT,.86*(1.-p)),2.,true)
	elif action=="长枪":
		h.draw_line(contact-dir*13.,contact+dir*(8.+p*9.),Color(LIGHT,1.-p),1.8,true)

func effects(h):
	if not active():return
	var t=time()
	var dir=origin.direction_to(target)
	var s=clampf(t/impact,0.,1.)
	if action=="行军":
		var c=position(board.units[actor])
		var f=travel()*(route.size()-1)
		var segment=mini(floori(f),route.size()-2)
		var water=board.land[cells[segment+1]]=="浅河"
		var mounted=board.mounted(before[actor])
		var fade=smoothstep(0.,.09,age)*(1.-smoothstep(.85,1.,travel()))
		for i in (15 if mounted else 10):
			var p=fposmod(i*.317+age*(2.9 if mounted else 2.2),1.)
			var trail=maxf(0.,f-p*(.65 if mounted else .42))
			var j=mini(floori(trail),route.size()-2)
			var at=route[j].lerp(route[j+1],trail-j)
			at+=Vector2(sin(i*13.)*(9.+p*9.),4.+cos(i)*5.-p*8.)
			var col=Color("c4f6fd") if water else Color("efd39a")
			col.a=.44*(1.-p)*fade
			h.draw_circle(at,1.3+p*(6. if mounted else 4.),col)
		if joining:
			var pulse=clampf(1.+(age-duration)/.42,0.,1.)
			var gold=Color(1.,.84,.39,sin(PI*pulse))
			var center=point(cell)
			for i in 6:
				var a=i*TAU/6.+.38*pulse
				h.draw_arc(center,24.+17.*pulse,a,a+.83,12,gold,2.1,true)
				var spark=center+Vector2.from_angle(a)*26.-Vector2(0,22.*pulse)
				h.draw_line(spark,spark+Vector2(0,6),gold,1.8,true)
			if pulse>0.:h.center(center.x,center.y-44.-12.*pulse,before[actor].title+" 入阵",14,gold)
		return
	if t>=impact:
		for unit in before.values():
			if unit.k<7 and not board.units.has(unit.id) and board.army.count[unit.id]>0:
				number(h,point(unit.p)-Vector2(0,62),"溃退 %d"%board.army.count[unit.id],(t-impact)/(1.-impact),GOLD)
	if action in board.arts.RANGE:
		fx.cast(h,self,t)
		return
	physical_fx(h,t)
	if t<impact:return
	var k=(t-impact)/(1.-impact)
	var wall=board.wall_hp(cell,walls)
	var collapse=wall and board.wall_hp(cell)==0
	for v in before.values():
		if v.k!=7 or v.p!=cell or v.s==before[actor].s:continue
		var lost_hp=v.hp-board.units.get(v.id,{}).get("hp",0)
		if lost_hp<=0:continue
		if action=="斩将":
			for sign_ in [-1.,1.]:
				var blade=Vector2(31.,19.*sign_)
				var tip=target-blade+blade*2.*minf(k*5.,1.)
				h.draw_line(target-blade,tip,Color(1.,.25,.08,1.-k),7.,true)
				h.draw_line(target-blade,tip,Color(1.,.98,.72,1.-k),2.5,true)
		number(h,target-Vector2(0,36),v.title+" −"+str(lost_hp)+("  败退" if v.id not in board.units else ""),k,GOLD)
	if action=="斩将":
		var hp=board.units.get(actor,{}).get("hp",0)
		var loss=before[actor].hp-hp
		if loss>0:
			var rider=target if hp<=0 else stage.terrain.project(stage.bodies[actor][0].position)
			if k<.4:
				h.draw_arc(rider,13.+k*44.,0,TAU,30,Color(1.,.3,.14,1.-k*2.5),3.,true)
			# Keep the loss clear of the formation's strength plate at every zoom.
			var at=stage.canvas(rider)
			var below=at.y+46.*stage.zoom
			var y=below if below<696. else at.y-116.*stage.zoom
			var x=clampf(at.x,105.,1310.)
			y=clampf(y,87.,696.)
			h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
			stage.style.plaque(h,Rect2(x-94,y,188,29),Color("541e20ed"),Color("efa681"),7.)
			h.center(x,y+2,"反击  %s −%d"%[before[actor].title,loss]+(" 败退" if hp<=0 else ""),17,LIGHT)
			h.draw_set_transform(stage.screen_center-stage.shift*stage.zoom,0.,Vector2.ONE*stage.zoom)
	if wall and wall!=board.wall_hp(cell):
		number(h,target,("破口" if board.urban() else "城破") if collapse else "-"+str(wall-board.wall_hp(cell)),k,GOLD)
	for id in 14:
		var lost=counts[id]-board.army.count[id]
		if not lost:continue
		var c=point(before[id].p)
		if id==actor:
			if k<.3:continue
			h.draw_arc(c,19.+10*k,0,TAU,32,Color(1.,.45,.24,1.-k),2.,true)
		number(h,c,("反击 " if id==actor else "")+("-" if lost>0 else "+")+str(absi(lost)),k,Color("ff9574") if lost>0 else Color("7cffbc"))

func number(h,c,label,k,color):
	var y=c.y-23.-34.*(1.-pow(1.-k,2.))
	var size=21+roundi(4.*(1.-smoothstep(.0,.2,k)))
	var fade=1.-smoothstep(.79,1.,k)
	h.center(c.x+1,y+2,label,size,Color(INK,fade))
	h.center(c.x,y,label,size,Color(color,fade))
