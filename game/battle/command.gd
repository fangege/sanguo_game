extends RefCounted
var model=preload("res://game/battle/skirmish.gd").new()
var field=preload("res://game/battle/warfield.gd").new()
var trial
var selection=[]
var groups={}
var drag=null
var pan=null
var pointer=Vector2(720,405)
var pending=""
var show_all=false
var notice=""
var notice_time=0.
var paused=true
var balance=0.
var pace=1
const SPEEDS=[.5,1.,2.]
var marker=null
var last_group=-1
var last_time=0
var state="deploy"
var hover=null
var troops=[0,0]
var counted=-9
const MINI=Rect2(19,657,196,135)
const Insignia=preload("res://game/shared/insignia.gd")
var own_color
var enemy_color
const TEAL=Color("69f3cd")
const FIRE=Color("ff836d")
const TEXTS={
"全军":"选中存活的我军  [Tab]",
"进攻":"左键点地面，沿路主动接敌。选投石兵可点城门或城墙轰击  [A]",
"移动":"左键指定目的地，沿途不接战  [M]",
"坚守":"原地攻击射程内敌人，不追击  [H]",
"停止":"清除队列，恢复就近自卫  [S]",
"兵种":"切换为普通方队选择",
"居中":"镜头移到所选部队  [空格]",
"暂停":"暂停时可以下令，再按 P 继续  [P]",
"撤出":"确认后离开战场，战役撤军额外损失剩余兵力的10%  [Esc]"}
signal completed(answer)
func start(request,mouse):
	trial=request.practice
	model.setup(request)
	own_color=Insignia.battle(model.factions,0)
	enemy_color=Insignia.battle(model.factions,1)
	field.start(model)
	selection=model.own()
	pointer=mouse

func close():
	if not trial and not model.result:return
	completed.emit({} if trial else model.result.duplicate(true))

func pick(pixel,side=-1):
	var best=INF
	var found=null
	for u in model.live:
		if not u.active or (side==0 and u.allied) or u.hp<=0 or (side!=-1 and side!=u.side):continue
		var d=field.screen(u.p,height(u)*(.48 if u.hero or field.distance>=41 else .23)).distance_to(pixel)
		if d<best and d<clampf(970./field.distance,16,55)*(1.32 if u.hero else 1.):
			best=d
			found=u
	return found
func height(u):return [1.95,1.9,2.54,3.8][u.role]
func focus():
	if not selection:return
	field.center=Vector2.ZERO
	for u in selection:field.center+=u.p
	field.center=field.center/selection.size()+Vector2(0,field.distance*.065)
	field.position_cam()
func hero():
	for u in selection:
		if not u.allied and u.hero and u.hp>0:return u
	return null
func skill(k):
	var u=hero()
	if not u:notice="请先用 F1 至 F3 选择主将"
	elif u.labels.size()<=k:notice="仅名将拥有大招"
	elif not u.skills[k]:notice="需要 %d 级"%[1,2,3,6][k]
	elif u.cool[k]>0:notice="冷却中  %.1f 秒"%u.cool[k]
	elif u.mana<model.talents.COST[k]:notice="气力不足"
	elif not model.talents.cast(model,u,k):notice="范围内无敌军"
	else:notice=u.hero+" · "+u.labels[k]
	notice_time=1.6
func target_wall(pixel):
	if not model.siege or model.defending or pixel.y<54 or pixel.y>641:return null
	var ground=field.ground(pixel)
	if absf(ground.x-model.barrier)>2.9:return null
	# Aim halfway up the wall so rampart clicks map to the same segment as its base.
	var ray=field.cam.project_ray_normal(pixel)
	var y=ground.y+ray.z*2.4/ray.y
	if absf(y)>model.LIMIT.y+2:return null
	return model.section(y)
func give(where,enemy,shift):
	if not selection:
		notice="未选择部队  ·  Tab 选择全军"
		notice_time=1.3
		return
	if pending=="进攻" and model.siege and not model.defending and absf(where.x-model.barrier)<=2.9 and selection.any(func(u):return u.branch==6):
		var id=model.section(where.y)
		if model.bombard(selection,id,shift):
			marker=[model.structure(id),.65,"bombard"]
			notice="投石兵 · 轰击"+model.structure_name(id)
		elif not selection.any(func(u):return u.branch==6 and u.ammo>0):notice="石弹已用尽，本场不能再轰击"
		else:notice="目标已破或无法轰击"
		notice_time=1.5
		pending=""
		return
	if model.siege and model.breached and not enemy and where.distance_to(model.post)<=6. and pending!="巡逻":
		where=model.post
		notice="争夺军旗  ·  攻方独占 10 秒即胜"
		notice_time=1.7
	var mode="attack" if pending=="进攻" else "patrol" if pending=="巡逻" else "move"
	if enemy and pending!="移动":mode="focus"
	if not enemy and model.siege and not model.defending and absf(where.x-model.barrier)<3.5 and absf(where.y)<model.gap+2:
		where=Vector2(model.barrier+17.,0)
		mode="attack"
	model.command(selection,mode,where,enemy.id if enemy else -1,shift)
	marker=[where,.65,mode]
	pending=""
func action(k):
	if state=="done":
		if k=="收兵":close()
		return
	if state=="confirm":
		if k=="继续":state="play" if model.elapsed>0 else "deploy"
		elif k=="确认":
			if trial:close()
			else:
				model.finish(false,true)
				state="done"
		return
	pending=""
	match k:
		"阵型":
			model.formation=(model.formation+1)%model.SHAPES.size()
			notice=model.SHAPES[model.formation]+"  ·  下次移动或进攻生效"
			notice_time=1.6
		"血条":show_all=not show_all
		"变速":pace=(pace+1)%3
		"暂停":
			paused=not paused
			state="play"
		"撤出":
			state="confirm"
			pan=null
			drag=null
		"全军":selection=model.own()
		"移动","进攻","巡逻":pending=k
		"坚守":model.command(selection,"hold")
		"停止":model.command(selection,"guard")
		"居中":focus()
		"兵种":selection=model.own().filter(func(v):return not v.hero)
		_:
			if k.begins_with("术"):skill(int(k.substr(1)))
			elif k.begins_with("类/"):
				var branch=int(k.substr(2))
				selection=model.own().filter(func(u):return u.branch==branch)
			elif k.begins_with("组/"):
				recall(int(k.substr(2)))
			elif k.begins_with("将/"):
				var picked=model.units[int(k.substr(2))]
				if picked.allied or picked.side or not picked.active or picked.hp<=0:return
				selection=[picked]
				focus()
			elif k.begins_with("兵/"):
				var role=int(k.substr(2))
				selection=model.own().filter(func(u):return u.role==role)
func recall(j):
	if not groups.has(j):return
	selection=groups[j].filter(func(u):return u.hp>0)
	var now=Time.get_ticks_msec()
	if last_group==j and now-last_time<380:focus()
	last_group=j
	last_time=now
func key(e):
	var k=e.keycode
	if state=="done":
		if k in [KEY_ENTER,KEY_ESCAPE]:action("收兵")
		return
	if state=="confirm":
		if k==KEY_ESCAPE:action("继续")
		if k==KEY_ENTER:action("确认")
		return
	if k==KEY_ESCAPE and (pending or drag!=null):
		pending=""
		drag=null
		return
	if k>=KEY_0 and k<=KEY_9:
		var j=k-KEY_0
		if e.ctrl_pressed or e.shift_pressed:
			if e.ctrl_pressed or not groups.has(j):groups[j]=[]
			for u in selection:
				if u not in groups[j]:groups[j].append(u)
			notice="第 %d 队  ·  %d 个单位"%[j,groups[j].size()]
			notice_time=1.4
		else:recall(j)
		return
	if k>=KEY_F1 and k<=KEY_F3:
		var officers=model.units.filter(func(u):return u.hero!="" and not u.side and not u.allied)
		if officers.size()>k-KEY_F1 and officers[k-KEY_F1].hp>0:action("将/"+str(officers[k-KEY_F1].id))
		return
	var keys={KEY_Z:"阵型",KEY_V:"血条",KEY_T:"变速",KEY_G:"巡逻",KEY_R:"术3",KEY_W:"术1",KEY_A:"进攻",KEY_S:"停止",KEY_H:"坚守",KEY_Q:"术0",KEY_M:"移动",KEY_TAB:"全军",KEY_P:"暂停",KEY_ENTER:"暂停",KEY_SPACE:"居中",KEY_ESCAPE:"撤出"}
	if k in keys:action(keys[k])
func input(e,buttons):
	if e is InputEventKey and e.pressed and not e.echo:key(e);return
	if not e is InputEventMouse:return
	pointer=e.position
	if e is InputEventMouseMotion:
		if pan!=null:
			field.center+=field.ground(pan)-field.ground(pointer)
			field.position_cam()
			pan=pointer
		return
	if not e is InputEventMouseButton:return
	var left=e.button_index==MOUSE_BUTTON_LEFT
	var right=e.button_index==MOUSE_BUTTON_RIGHT
	if right and e.pressed and state in ["play","deploy"] and hero():
		for btn in buttons:
			if btn[0].has_point(pointer) and btn[1].begins_with("术"):
				var k=int(btn[1].substr(1))
				hero().auto[k]=not hero().auto[k]
				return
	if left and e.pressed:
		for btn in buttons:
			if btn[0].has_point(pointer):action(btn[1]);return
	if state in ["done","confirm"]:return
	if e.button_index==MOUSE_BUTTON_MIDDLE:pan=pointer if e.pressed else null;return
	if not e.pressed:
		if left and drag!=null:
			var r=Rect2(drag,pointer-drag).abs()
			drag=null
			if not e.shift_pressed:selection=[]
			if r.size.length()>6:
				for u in model.own():
					if u not in selection and (r.has_point(field.screen(u.p,.9)) or r.has_point(field.screen(u.p))):selection.append(u)
			else:
				var chosen=pick(pointer,0)
				if chosen:
					if chosen in selection:selection.erase(chosen)
					else:selection.append(chosen)
		return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var before=field.ground(pointer)
		field.distance=clampf(field.distance*(.86 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.163),15,132)
		field.position_cam()
		field.center+=before-field.ground(pointer)
		field.position_cam()
		return
	if right and pending:pending="";return
	if MINI.has_point(pointer):
		var pos=(pointer-MINI.position)/MINI.size*model.LIMIT*2.-model.LIMIT
		if right or pending:give(pos,null,e.shift_pressed)
		elif left:field.center=pos;field.position_cam()
		return
	if pointer.y>641 or pointer.y<54:return
	if right or (left and pending):
		var id=target_wall(pointer) if pending=="进攻" else null
		if id!=null and selection.any(func(v):return v.branch==6):
			give(model.structure(id),null,e.shift_pressed)
			return
		var foe=pick(pointer,1)
		give(foe.p if foe else field.ground(pointer).clamp(-model.LIMIT,model.LIMIT),foe,e.shift_pressed)
	elif left:
		var u=pick(pointer,0)
		if u and (e.double_click or e.ctrl_pressed):
			selection=model.own().filter(func(v):return v.branch==u.branch and Rect2(0,54,1440,587).has_point(field.screen(v.p)))
		else:drag=pointer
func advance(dt,edge=Vector2.ZERO):
	notice_time-=dt
	if marker:
		marker[1]-=dt
		if marker[1]<=0:marker=null
	if state not in ["done","confirm"]:
		if drag==null and pan==null:
			var axis=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
			axis+=edge
			field.center+=axis.limit_length()*dt*field.distance*.62
			field.position_cam()
		if not paused or model.result:
			balance+=minf(dt,.24)*SPEEDS[pace]
			while balance>=1./30 and not model.result:
				model.step(1./30)
				balance-=1./30
			selection=selection.filter(func(u):return u.hp>0)
			if model.result:
				state="done"
				drag=null
				pan=null
		field.refresh()
		hover=pick(pointer)
func ring(h,p,r,c,w=2.):
	var pts=PackedVector2Array()
	for i in 25:pts.append(field.screen(p+Vector2.RIGHT.rotated(TAU*i/24.)*r,.07))
	h.draw_polyline(pts,c,w,true)
func map_dot(v):return MINI.position+MINI.size*((v/model.LIMIT).clamp(-Vector2.ONE,Vector2.ONE)+Vector2.ONE)*.5
func draw(h):
	for u in model.live:
		if not u.active or u.hp<=0:continue
		var c=Insignia.battle(model.factions,2 if u.allied else u.side)
		var sel=u in selection
		var pos=field.screen(u.p,height(u) if u.hero or field.distance>=41 else height(u)*.55)
		if not Rect2(-60,-50,1560,935).has_point(pos):continue
		if u.advance>0:h.center(pos.x,pos.y-52,"升级 Lv.%d"%u.level,17,h.gold)
		if u.burn>0:h.draw_circle(pos+Vector2(0,9),4,Color("ff8647"))
		if u.ward>0 or u.rooted>0:ring(h,u.p,1.3,h.gold if u.ward>0 else Color("aabfff"))
		if sel or u==hover or u.hero:ring(h,u.p,u.radius+.23,h.gold if hover==u else c,2.2 if sel else 1.)
		if sel and u.mode in ["move","attack","focus","patrol","bombard"] and (selection.size()<6 or u==selection[0]):
			var dest=model.units[u.focus].p if u.mode=="focus" else u.goal
			h.draw_dashed_line(field.screen(u.p),field.screen(dest),Color(c,.45),1.25,5.)
			h.draw_circle(field.screen(dest),3,c)
			for order in u.orders:
				var next=model.units[order[2]].p if order[0]=="focus" else order[1]
				h.draw_dashed_line(field.screen(dest),field.screen(next),Color(h.gold,.74),1.6,6.)
				h.draw_circle(field.screen(next),4,h.gold)
				dest=next
		if sel and u.mode in ["move","attack","patrol"] and paused:
			h.draw_circle(field.screen(u.goal),3.1,Color(c,.82))
		var width=56 if u.hero else clampi(int(1170/field.distance),17,42)
		var x=pos.x-width*.5
		if show_all or u.hero or u==hover or sel or u.hp<u.cap:
			h.draw_rect(Rect2(x-1,pos.y-2,width+2,7),Color("101c22de"))
			var health=Color("64adff") if u.allied else TEAL if not u.side else FIRE
			h.draw_rect(Rect2(x,pos.y-1,width*u.hp/u.cap,4),h.white if u.flash>0 else health)
			h.draw_rect(Rect2(x-7,pos.y-2,5,7),c)
			if not u.hero:h.draw_rect(Rect2(x,pos.y+4,width*u.resolve*.01,2.5),model.Lead.tint(u.resolve))
		if u.branch==6 and (sel or u==hover):
			h.center(pos.x,pos.y-24,"石弹 %d"%u.ammo if u.ammo else "已耗尽",13,h.gold if u.ammo else FIRE)
		if u==hover:
			var info="统率 %d"%u.lead if u.hero else "士气%d 攻%+d%% 防%+d%%"%[floori(u.resolve),roundi(100.*(model.factor(u,true)-1.)),roundi(100.*(model.factor(u,false)-1.))]
			h.center(pos.x,pos.y-67,info,14,h.white)
			h.center(pos.x,pos.y-48,("援军 · " if u.allied else "")+(u.hero if u.hero else model.spec.branches[u.branch]+"  %d人"%ceili(u.count*u.hp/u.cap)),16,h.gold)
		if u.hero:
			h.draw_rect(Rect2(x,pos.y+4,width*u.mana/100.,3),Color("7caaf9"))
			h.box(x-3,pos.y-24,width+6,21,h.ink,c)
			h.center(pos.x,pos.y-24,u.hero,14,h.white)
		if u.role==2 and u.moving and field.distance<70.:
			for j in 3:
				var t=fmod(model.elapsed*2.+float(j)/3.,1.)
				h.draw_circle(field.screen(u.p-u.face*(.5+2.*t),t*.34),2.+5.*t,Color(.81,.67,.45,.32*(1.-t)))
		if u.buff>0:h.draw_circle(Vector2(x-4,pos.y),3,h.gold)
		if u.swing>0 and u.role!=1:
			var a=field.screen(u.p,1.25)
			var ang=(field.screen(u.p+u.face,1.25)-a).angle()
			h.draw_arc(a,1360./field.distance,ang-.88,ang+.88,9,Color(h.gold,u.swing*2),2.,true)
	for m in model.missiles:
		var k=1.-m[2]/m[3]
		var dest=model.structure(m[6]) if m[1]==-1 else model.units[m[1]].p
		var arc=24. if m[1]==-1 else 6.
		var pos=field.screen(m[0].lerp(dest,k),1.35+arc*k*(1.-k))
		var t=maxf(0.,k-.15)
		var prev=field.screen(m[0].lerp(dest,t),1.35+arc*t*(1.-t))
		h.draw_line(prev,pos,Color(h.gold,.55),2. if m[5] else 1.,true)
		if m[5]:
			h.draw_circle(pos,6.,Color("f3944044"))
			h.draw_circle(pos,3.5,Color("54453a"))
		else:
			var ray=prev.direction_to(pos)
			h.draw_line(pos-ray*8,pos,h.gold,1.8,true)
			h.draw_line(pos,pos-ray.rotated(.45)*4,h.white,1.6,true)
	for pulse in model.pulses:
		var tint=TEAL if pulse[4] in model.talents.SELF else FIRE if pulse[4] in ["火海","火计","破门"] else Color("8ddcff")
		var radius=pulse[3]*(1.-pulse[2]/.85)
		ring(h,pulse[0],radius,Color(tint,pulse[2]),3.)
		if pulse.size()>5:
			var fx=field.screen(pulse[0],3.+radius*.15)
			h.center(fx.x,fx.y-22,pulse[5],19,h.gold)
			for j in 12:
				var point=pulse[0]+Vector2.RIGHT.rotated(j*TAU/12.)*radius
				h.draw_line(field.screen(point),field.screen(point,2.*pulse[2]),Color(tint,pulse[2]),2.5)
	if model.siege:
		if model.breached:
			var flag=field.screen(model.post,5.)
			ring(h,model.post,6.,h.gold)
			h.box(flag.x-85,flag.y-30,170,30,h.ink)
			h.center(flag.x,flag.y-29,"城内军旗   %.1f / 10秒"%model.control,14,h.gold)
			h.gauge(flag.x-79,flag.y-7,158,5,model.control,10.,enemy_color if model.defending else own_color)
		var aiming=target_wall(pointer)
		var shown=[0]
		for u in selection:
			if u.mode=="bombard" and u.focus not in shown:shown.append(u.focus)
		if aiming!=null and aiming not in shown:shown.append(aiming)
		for id in shown:
			var door=field.screen(model.structure(id),6)
			var hp=model.health(id)
			var limit=model.gate_max*(2 if id else 1)
			if id==aiming and pending=="进攻":ring(h,model.structure(id),3.,h.gold)
			h.box(door.x-76,door.y-26,152,28,h.ink)
			h.center(door.x,door.y-25,model.structure_name(id)+(" %d/%d"%[ceili(hp),int(limit)] if hp>0 else "已破"),14,h.gold)
			h.gauge(door.x-67,door.y-5,134,5,hp,limit,FIRE)
	if pending in ["移动","进攻","巡逻"] and pointer.y>54 and pointer.y<641 and state in ["deploy","play"]:
		var dest=field.ground(pointer)
		if not pick(pointer,1) and not (model.siege and pending=="进攻" and target_wall(pointer)!=null):
			for slot in model.slots(selection,dest,Input.is_key_pressed(KEY_SHIFT)):
				var point=field.screen(slot[1],.1)
				var tint=h.gold if slot[0].hero else TEAL if pending!="进攻" else FIRE
				h.draw_circle(point,5.,Color("071824bb"))
				h.draw_circle(point,3.2,tint)
	if model.siege and model.breached and notice_time<=0 and state=="play":
		h.box(485,62,470,32,h.ink)
		h.center(720,66,("守住" if model.defending else "占领")+"城内军旗  ·  攻方独占 %.1f / 10 秒"%model.control,16,h.gold)
	if notice_time>0:h.center(720,569,notice,18,h.gold)
	if marker:ring(h,marker[0],marker[1]*1.7+.3,TEAL if marker[2]=="move" else FIRE,3.)
	if drag!=null:
		var rect=Rect2(drag,pointer-drag).abs()
		h.draw_rect(rect,Color(TEAL,.11))
		h.draw_rect(rect,TEAL,false,1.5)
	h.plate(0,0,1440,54)
	h.title(26,11,model.arena,21)
	if model.tick-counted>=6 or model.result:
		counted=model.tick
		troops=[0,0]
		for u in model.units:
			if u.count and u.hp>0:troops[u.side]+=ceili(u.count*u.hp/u.cap)
	var split=300.*troops[0]/maxi(1,troops[0]+troops[1])
	h.draw_rect(Rect2(570,47,300,4),enemy_color)
	h.draw_rect(Rect2(570,47,split,4),own_color)
	h.draw_rect(Rect2(569+split,44,2,9),h.gold)
	h.explain(Rect2(568,40,304,14),"当前兵力含援军和后备  ·  我方 %d 人  /  敌方 %d 人"%troops)
	if model.siege:h.center(1086,15,"门 %d%%"%ceili(100.*model.gate/model.gate_max) if model.gate>0 else "已破门",16,h.gold)
	var direct=model.own().size()
	h.center(481,13,"直属 %d   友援 %d   后备 %d"%[direct,model.present[0]-direct,model.reserves[0].size()],16,own_color.lightened(.28))
	var left=maxi(0,model.spec.seconds-int(model.elapsed))
	h.center(720,10,"剩余  %02d : %02d"%[floori(left/60.),left%60],20,h.gold)
	h.center(923,13,"敌军 %d   主将 %d"%[model.alive[1],model.commanders[1]],17,enemy_color.lightened(.28))
	h.explain(Rect2(818,8,201,38),"直属主将全部倒下即败，援军不计。无将守军仍须击溃。")
	h.button(1182,8,105,"巡逻  G","巡逻",h.jade if pending=="巡逻" else h.pale,not selection.is_empty())
	h.explain(Rect2(1182,8,105,38),"点选终点，在当前位置与终点之间往返，沿途接敌")
	h.button(1301,8,120,["0.5 倍","1 倍","2 倍"][pace]+"  T","变速")
	h.explain(Rect2(1301,8,120,38),"切换战斗速度，限时 4 分钟，守城坚持到时即胜  [T]")
	for j in 10:
		if not groups.has(j):continue
		var live=groups[j].filter(func(u):return u.hp>0)
		var x=12+58*j
		h.button(x,597,54,"%d · %d"%[j,live.size()],"组/"+str(j),h.jade if live==selection else h.pale,not live.is_empty(),33)
		h.explain(Rect2(x,597,54,33),"选择第 %d 队，双击定位"%j)
	h.plate(0,641,1440,169)
	for x in [226,606,947]:
		h.draw_line(Vector2(x,656),Vector2(x,796),h.hair)
	h.box(19,657,196,135,Color("233c38"))
	for j in 5:
		var a=map_dot(Vector2(-80,j*20-40))
		h.draw_line(a,a+Vector2(196,0),Color("668b8033"))
	for j in 7:
		var a=map_dot(Vector2(j*20-60,-50))
		h.draw_line(a,a+Vector2(0,135),Color("668b8033"))
	for j in range(-50,51):
		if model.solid(j):h.draw_circle(map_dot(Vector2(model.barrier,j)),1.8,h.gold if model.siege else Color("70acc3"))
	for u in model.live:
		if u.active and u.hp>0:
			h.draw_circle(map_dot(u.p),3.7 if u.hero else 2.,Insignia.battle(model.factions,2 if u.allied else u.side))
			if u.hero:h.draw_arc(map_dot(u.p),4.,0,TAU,12,h.gold,1.)
	h.draw_rect(Rect2(map_dot(field.ground(Vector2(0,54))),Vector2.ZERO).expand(map_dot(field.ground(Vector2(1440,641)))),h.white,false,1.)
	if model.siege:
		h.draw_circle(map_dot(model.post),4.,h.gold)
		h.explain(MINI,"破城后攻方独占金色军旗 10 秒即胜，双方在圈内暂停计时，攻方离开则进度回退")
	var officer=hero()
	if officer:
		h.title(238,650,"%s  ·  Lv.%d"%[officer.hero,officer.level],18)
		var need=50+officer.level*10
		h.gauge(423,663,158,5,officer.xp,need,h.gold)
		h.explain(Rect2(423,648,158,27),"经验 %d / %d · 升级自动分配技能"%[officer.xp,need])
		for k in officer.labels.size():
			var x=238+k*95
			var r=Rect2(x,686,90,78)
			var rank=officer.skills[k]
			var cd=officer.cool[k]
			var color=[TEAL,Color("8cbbff"),Color("b6c1ac"),h.gold][k]
			var on=rank>0 and cd<=0 and (k==2 or officer.mana>=model.talents.COST[k])
			h.skin("select" if on else "quiet",x,686,90,78)
			h.draw_line(Vector2(x+3,688),Vector2(x+87,688),color if on else h.mist,2.)
			if cd>0:
				h.draw_rect(Rect2(x+2,689,86,72*clampf(cd/model.talents.CD[k],0.,1.)),Color("08131ca1"))
			if officer.auto[k] and k!=2:h.draw_rect(r.grow(-2),TEAL,false,1.6)
			h.text(x+7,691,"QWER"[k],17,color)
			h.center(x+59,692,"被动" if k==2 else "自动" if officer.auto[k] else "%d 蓝"%model.talents.COST[k],12,h.mist)
			h.center(x+45,712,officer.labels[k],15,h.white if on else h.mist)
			h.center(x+45,738,("Lv.%d 解锁"%[1,2,3,6][k] if rank==0 else "%.1fs"%cd if cd>0 else "◆".repeat(rank)),13,color)
			if k!=2 and rank:h.buttons.append([r,"术"+str(k)])
			var tip=model.talents.DESC[officer.effects[k]]
			if k!=2:tip+="  ·  冷却 %d 秒 · 右键切换自动施放"%model.talents.CD[k]
			h.explain(r,tip)
			if k!=2 and r.has_point(pointer):ring(h,officer.p,model.talents.reach(officer,k),color)
	else:
		h.title(240,653,"已选 %d 个单位"%selection.size(),19)
		var guns=selection.filter(func(v):return v.branch==6)
		if guns:
			var ammo_left=0
			for v in guns:ammo_left+=v.ammo
			h.text(416,656,"石弹 %d / %d"%[ammo_left,guns.size()*model.ammo_limit],16,h.gold if ammo_left else FIRE)
			h.explain(Rect2(410,650,192,34),"每个投石方队每场 %d 发，打部队、城门和城墙共用"%model.ammo_limit)
		for j in 8:
			var branch=j if j<7 else -1
			var n=selection.filter(func(v):return v.branch==branch).size()
			var label=model.spec.branches[j] if j<7 else "主将"
			var x=240+(j%4)*90
			var y=689+floori(j/4.)*35
			h.button(x,y,85,label+" "+str(n),"类/"+str(branch),h.jade if n else h.pale,true,32)
			h.explain(Rect2(x,y,85,32),"选择直属"+label)
	var slot=0
	for u in model.units:
		if not u.hero or u.side or u.allied:continue
		var x=620+slot*108
		if u in selection:h.draw_rect(Rect2(x-3,657,70,70),h.gold,false,1.5)
		h.portrait(u.hero,x,660,64)
		h.gauge(x,726,64,3,u.mana,100,Color("77b8f5"))
		h.center(x+32,732,"F%d  %s"%[slot+1,u.hero],14,h.gold if u in selection else h.mist)
		h.draw_rect(Rect2(x,721,64*u.hp/u.cap,4),TEAL)
		h.center(x+32,752,"Lv.%d"%u.level,14,h.gold)
		if u.hp>0:
			var r=Rect2(x,660,79,90)
			h.buttons.append([r,"将/"+str(u.id)])
			h.explain(r,"选择并定位"+u.hero+"   生命 %d / %d   气力 %d"%[ceili(u.hp),ceili(u.cap),int(u.mana)])
		else:h.draw_rect(Rect2(x,660,64,64),Color("000000aa"))
		slot+=1
	h.text(240,774,"右键技能切换自动施放   ·   技能自动选敌   ·   E 为被动" if officer else "右键移动或集火   ·   Shift 追加   ·   Ctrl + 数字编队",14,h.mist)
	h.button(615,774,151,model.SHAPES[model.formation]+"  Z","阵型",h.jade,true,28)
	h.explain(Rect2(615,774,151,28),"切换方阵、横阵、纵队，下次下令生效。按 M 或 A 预览落位")
	h.button(773,774,163,"全部血条  V" if show_all else "精简血条  V","血条",h.pale,true,28)
	h.explain(Rect2(773,774,163,28),"精简时只显示主将、所选、受伤和鼠标指向的单位")
	for j in 9:
		var k=["移动","进攻","停止","坚守","兵种","全军","居中","暂停","撤出"][j]
		var cap=k+"  "+["M","A","S","H","","Tab","空格","P","Esc"][j]
		if k=="暂停" and paused:cap="开战  P" if state=="deploy" else "继续  P"
		
		if k=="撤出":cap="离开  Esc" if trial else "弃守  Esc" if model.defending else "撤军  Esc"
		var x=968+(j%3)*151
		var y=655+floori(j/3.)*48
		var enabled=j>=4 or not selection.is_empty()
		var rect=Rect2(x,y,142,42)
		var light=h.control(rect,k,enabled)
		var tint=h.gold if k==pending else FIRE if j in [1,8] else TEAL if j==7 else h.white
		if not enabled:tint=h.dim
		h.skin("select" if k==pending or j==7 else "quiet",x,y,142,42)
		if light>0:h.draw_rect(rect.grow(-2),Color(tint,.16*light))
		badge(h,Vector2(x+21,y+21),j,tint)
		h.text(x+41,y+10,cap.get_slice(" ",0),16,tint)
		var shortcut=cap.split(" ",false)[-1]
		if shortcut!=k:h.center(x+115,y+12,shortcut,13,h.mist)
		if k==pending:h.draw_line(rect.end-Vector2(138,2),rect.end-Vector2(4,2),tint,2.)
		h.explain(Rect2(x,y,142,42),"离开演武场，不影响战役" if trial and j==8 else "弃守将失去据点及全部守军" if j==8 and model.defending else TEXTS[k])
	if state in ["done","confirm"]:
		h.buttons.clear()
		h.hint=""
		h.draw_rect(Rect2(0,0,1440,810),Color("07141b88"))
		h.plate(450,263,540,242)
		if state=="done":
			var r=model.result
			h.center(720,288,"大捷" if r.win else "撤军" if r.withdraw else "战败",32,h.gold)
			if r.get("reason",""):h.center(720,328,r.reason+" · 兵损含溃散",16,h.gold)
			h.center(720,354,"我方主力损 %d 兵      敌方主力损 %d 兵"%[r.lost,r.kill],19)
			h.button(570,418,300,"返回主菜单" if trial else "查看战报","收兵",h.jade,true,49)
		else:
			h.center(720,298,"结束演武？" if trial else "确认撤军？",28,h.gold)
			h.center(720,363,"本次演武不影响战役" if trial else "弃守将失去据点及全部守军" if model.defending else "撤军判负，另损失剩余兵力的 10%",17)
			h.button(505,422,190,"继续指挥","继续",h.jade)
			h.button(745,422,190,"确认离开","确认")
	elif pending or paused:
		h.box(430,66,580,40)
		h.center(720,74,"投石兵  ·  左键轰击城门或城墙，右键取消" if pending=="进攻" and model.siege and not model.defending and selection.any(func(u):return u.branch==6) else pending+"  ·  左键选择目标，右键取消" if pending else ("守住城门   ·   坚持 4 分钟或歼敌   ·   P 开战" if model.defending else "投石兵 A 点门或墙   ·   右键攻门   ·   P 开战" if model.siege else "浅滩可过河   ·   按 A 点地面进攻   ·   P 开战") if state=="deploy" else "暂停中  ·  可继续下令，按 P 恢复",17,h.gold)

func badge(h,o,j,c):
	var paths=[
		[[-9,7],[7,-8],[6,3],[7,-8],[-4,-7]],
		[[-7,7],[7,-7],[2,-7],[7,-7],[7,-2]],
		[[-6,-6],[6,-6],[6,6],[-6,6],[-6,-6]],
		[[-8,-6],[0,-9],[8,-6],[7,2],[0,9],[-7,2],[-8,-6]],
		[[-9,4],[0,-3],[9,4]],
		[[-6,8],[-6,-9],[7,-6],[6,2],[-6,0]],
		[[-10,0],[10,0]],
		[[-4,-7],[-4,7]],
		[[0,-7],[-7,0],[0,7],[-7,0],[9,0]]]
	var line=PackedVector2Array()
	for p in paths[j]:line.append(o+Vector2(p[0],p[1]))
	if j==7 and paused:line=PackedVector2Array([o+Vector2(-5,-8),o+Vector2(7,0),o+Vector2(-5,8),o+Vector2(-5,-8)])
	h.draw_polyline(line,c,1.8,true)
	if j==1:h.draw_line(o+Vector2(-6,-6),o+Vector2(7,7),c,1.8,true)
	if j==4:h.draw_polyline(PackedVector2Array([o+Vector2(-9,9),o+Vector2(0,2),o+Vector2(9,9)]),c,1.8,true)
	if j==6:
		h.draw_arc(o,7,0,TAU,20,c,1.6,true)
		h.draw_line(o+Vector2(0,-10),o+Vector2(0,10),c,1.8,true)
	if j==7 and not paused:h.draw_line(o+Vector2(4,-7),o+Vector2(4,7),c,2.,true)
