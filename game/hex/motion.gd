extends RefCounted
# Secondary motion is a function of the presentation snapshot alone.
var shake=true

func contact(s):
	if not shake or not s.active() or s.action=="行军":return Vector2.ZERO
	var age=(s.time()-s.impact)*s.duration
	if age<0. or age>.22:return Vector2.ZERO
	var force={"冲击":2.35,"投石":2.95,"斩将":2.5,"雷击":2.6,"盾击":1.25}.get(s.action,0.)
	if s.board.wall_hp(s.cell,s.walls)>0 and s.board.wall_hp(s.cell)==0:force=3.
	if not force:return Vector2.ZERO
	var phase=age/.22
	var axis=s.origin.direction_to(s.target)
	if s.action in ["投石","雷击"]:axis=Vector2.DOWN
	return axis*force*sin(phase*TAU*1.55)*pow(1.-phase,2.)

func suffered(s,u):
	if u.id not in s.before:return false
	if u.k==7:return s.before[u.id].hp>u.hp
	return u.k<7 and s.counts[u.id]>s.board.army.count[u.id]

func riposte(s):
	return s.actor>=0 and s.actor<14 and s.counts[s.actor]>s.board.army.count[s.actor] and s.action in ["冲击","短兵","盾击","长枪"]

func reply(t,impact):
	return smoothstep(impact+.08,impact+.19,t)*(1.-smoothstep(impact+.2,.96,t))

func recoil(t,impact):
	var dt=t-impact
	var burst=smoothstep(0.,.064,dt)*(1.-smoothstep(.068,.24,dt))
	return burst-.13*smoothstep(.16,.24,dt)*(1.-smoothstep(.24,.36,dt))

func trail(h,s,t):
	if s.action not in ["冲击","斩将"] or t>s.impact:return
	var body=s.stage.bodies[s.actor][0]
	var axis=body.transform.basis.z.normalized()
	var fade=smoothstep(.07,.26,t)*(1.-smoothstep(s.impact-.09,s.impact,t))
	for side in [-1.,1.]:
		for j in 3:
			var p=body.position+axis.cross(Vector3.UP)*side*(1.16+.36*j)+Vector3.UP*(.55+.24*j)
			var head=s.stage.terrain.project(p)
			var tail=s.stage.terrain.project(p-axis*(.5+fade*(1.75+.38*j)))
			h.draw_line(tail,head,Color(1.,.9,.59,fade*(.8-.17*j)),2.-.34*j,true)

func clash(h,s,t,at,dir):
	if t<s.impact:return
	var k=(t-s.impact)/(1.-s.impact)
	if k<.52 and s.action in ["短兵","长枪","冲击","盾击","投石","斩将"]:
		var f=k/.52
		var heavy=s.action in ["冲击","投石","斩将"]
		var axis=dir.angle()
		for j in (12 if heavy else 6):
			var ray=Vector2.from_angle(axis+sin(j*7.4)*1.54)
			var reach=(15.+float((j*31)%23))*(1.32 if heavy else .89)
			var tip=at+ray*reach*(1.-pow(1.-f,2.))+Vector2.DOWN*f*f*13.
			h.draw_line(tip-ray*(1.-f)*12.,tip,Color(1.,.53,.08,.75*(1.-f)),3.,true)
			h.draw_line(tip-ray*(1.-f)*9.,tip,Color(1.,.97,.71,1.-f),1.5,true)
		if heavy:
			var ring=PackedVector2Array()
			for j in 37:ring.append(at+Vector2(1.,.47)*Vector2.from_angle(j*PI/18.)*(6.+40.*sqrt(f)))
			h.draw_polyline(ring,Color(1.,.85,.55,.73*(1.-f)),2.,true)
	if riposte(s):
		var f=clampf((t-s.impact-.11)/.22,0.,1.)
		if f<=0. or f>=1.:return
		var center=at-dir*(3.+16.*f)
		var n=dir.orthogonal()
		var line=PackedVector2Array()
		for j in 15:
			var a=lerpf(-1.2,1.2,j/14.)
			line.append(center+(n*sin(a)-dir*cos(a))*18.)
		h.draw_polyline(line,Color(1.,.24,.1,.82*sin(PI*f)),5.,true)
		h.draw_polyline(line,Color(1.,.95,.77,sin(PI*f)),1.7,true)
