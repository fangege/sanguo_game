extends RefCounted
var db=JSON.parse_string(FileAccess.get_file_as_string("res://data/talents.json"))
const DESC={"破阵":"近身横扫","奔袭":"向敌突进并重击","战吼":"震伤并减速","铁壁":"友军减伤","鼓舞":"友军增伤并治疗","医治":"治疗附近友军","疾行":"友军加速","火计":"引燃敌群","阵缚":"定住敌群","点射":"远程单体打击","箭雨":"远程范围齐射","风暴":"群伤并定身","洪流":"冲击并减速","奇袭":"群伤并削弱护甲","兵锋":"加速并强化攻击","凿阵":"重击并削弱护甲","震慑":"震伤并定身","号令":"全军进攻加速","坚城":"减伤并恢复生命","回春":"群体恢复并强化","火海":"大范围持续灼烧","连击":"连续打击附近敌军","锐锋":"提高自身攻击","坚毅":"常驻伤害减免","明策":"缩短技能冷却","养息":"持续恢复生命"}
const COST=[18,26,0,48]
const CD=[8.,14.,0.,55.]
const SELF=["鼓舞","医治","疾行","铁壁","兵锋","号令","坚城","回春"]
func ranks(level,elite,seed_value):
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	var out=[0,0,0,0]
	for lv in range(1,mini(level,18)+1):
		if lv<=3:out[lv-1]=1
		elif elite and lv in [6,12,18]:out[3]+=1
		else:
			var options=[]
			for k in 3:
				if out[k]<3:options.append(k)
			if options:out[options[rng.randi_range(0,options.size()-1)]]+=1
	return out
func init(s,u,trial):
	var h=s.heroes.get(u.hero,{})
	u.level=8 if trial else h.get("level",1)
	u.xp=0 if trial else h.get("xp",0)
	u.path_seed=randi() if trial else h.get("talent_seed",u.hero.hash())
	var base=db.normal[s.growth.profile(u.hero).skill]
	u.labels=base.duplicate()
	if db.elite.has(u.hero) and u.hero in s.economy.rules.renowned:
		var kit=db.elite[u.hero]
		u.labels=[kit[0],kit[1],base[2],kit[2]]
	for i in u.labels.size():u.effects.append(db.elite[u.hero][3] if i==3 else db.aliases.get(u.labels[i],u.labels[i]))
	u.skills=ranks(u.level,u.labels.size()==4,u.path_seed)
func gain(u,x):
	if u.level>=30:return
	u.earned+=x
	u.xp+=x
	while u.level<30 and u.xp>=50+10*u.level:
		u.xp-=50+10*u.level
		u.level+=1
		u.skills=ranks(u.level,u.labels.size()==4,u.path_seed)
		u.advance=1.6
func reach(u,k):return 22. if k==3 else 6. if u.effects[k] in ["战吼","破阵","震慑"] else 16.
func cast(m,u,k,auto=false):
	if u==null or not u.active or u.hp<=0 or k>=u.labels.size() or k==2 or not u.skills[k] or u.cool[k]>0 or u.mana<COST[k]:return false
	var effect=u.effects[k]
	var friend=effect in SELF
	var aim=u.p
	var radius=12. if k==3 else 6.5
	var nearest=null
	var best=reach(u,k)*reach(u,k)
	for v in m.live:
		if v.hp<=0 or v.side==u.side or m.blocked(u.p,v.p):continue
		var d=u.p.distance_squared_to(v.p)
		if d<=best:
			best=d
			nearest=v
	if not nearest and (not friend or auto):return false
	if not friend:aim=nearest.p
	var rank=u.skills[k]
	var factor=(.64+.18*rank+.012*u.level)*(.65+.005*(u.wisdom if effect in ["火海","火计","风暴","阵缚","回春","医治"] else u.valor))
	var damage=[36,49,0,100][k]*factor
	var seconds=(4.+rank)*factor
	if effect=="奔袭" and not m.divided(u.p,aim):u.p=m.constrain(aim.move_toward(u.p,1.3))
	if effect=="点射":damage*=2.2
	if effect=="号令":radius=200.
	var hits=0
	for v in m.live:
		if v.hp<=0 or (u.side==v.side)!=friend or v.p.distance_squared_to(aim)>radius*radius:continue
		if effect=="点射" and v!=nearest:continue
		if not friend and m.blocked(u.p,v.p):continue
		if effect in ["铁壁","坚城"]:v.ward=seconds
		if effect in ["医治","回春","鼓舞","坚城"]:v.hp=minf(v.cap,v.hp+v.cap*factor*(.34 if k==3 else .18))
		if effect in ["兵锋","疾行","号令"]:v.haste=seconds
		if effect in ["鼓舞","兵锋","回春","号令"]:v.buff=seconds
		if effect in ["火海","火计"]:v.burn=4.*factor
		if effect in ["洪流","战吼"]:v.slow=seconds
		if effect in ["阵缚","震慑","风暴"]:v.rooted=minf(4.,seconds*.52)
		if effect in ["奇袭","凿阵"]:v.weak=seconds
		if not friend:
			m.hurt(v,damage*(.65 if effect in ["火计","阵缚"] else 1.))
			hits+=1
			if effect=="连击":
				m.pulses.append([v.p,u.side,.85,2.,effect])
				if hits>=7:break
	u.mana-=COST[k]
	u.cool[k]=CD[k]*(1.-(.07*u.skills[2] if u.effects[2]=="明策" else 0.))
	u.swing=.39
	u.casting=.62
	m.pulses.append([aim,u.side,.85,minf(radius,15.),effect,u.labels[k]])
	return true
