extends RefCounted
const Board=preload("res://game/hex/board.gd")
const TRIALS=["野战","援军","攻城","守城","计策一","计策二","南方山地"]
var scene=preload("res://game/hex/scene.gd").new()
var grid=true
var readout=preload("res://game/hex/readout.gd").new()
signal completed(answer)
var field=Node3D.new()
var view
var drag
const Stage=preload("res://game/hex/stage.gd")
var themes=preload("res://game/hex/themes/catalog.gd").new("")
var style
var trial=false
var samples=[]
var pointer=Vector2.ZERO
var sound=preload("res://game/hex/battle_sound.gd").new()
var paused=false:
	set(value):
		paused=value
		sound.suspend(paused or confirm)
var confirm=false:
	set(value):
		confirm=value
		sound.suspend(paused or confirm)
var auto_play=false
var pace=1
var stats_visible=false
var timer=0.
var shot_turn=0
var shot_time=0.
const FLIGHT=.78
const LADDER=-2
const LADDER_BUTTON=Rect2(8,679,104,44)
var selected=-1
var b
var area={}
var paths={}

func add_sample(s):
	samples.append(s)

func start(request,mouse):
	readout.expanded=false
	readout.threats=false
	trial=request.practice
	pointer=mouse
	b=Board.new(request)
	shot_turn=0
	shot_time=0.
	if view==null:
		view=SubViewport.new()
		view.own_world_3d=true
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		field.add_child(view)
	scene.reset(b)
	build_view(false)
	drag=null
	paused=false
	confirm=false
	auto_play=false
	sound.attach(field)
	sound.reset(b)
	timer=0.
	select(-1)

# Keep the live board, animation, selection, controls and camera on a hot swap.
func build_view(preserve):
	var old=scene.stage
	style=themes.create()
	if themes.current=="jade" and not b.spec.siege and b.spec.get("southern",false) and b.spec.get("ground",-1)==2:
		var variant=preload("res://game/hex/themes/qingxi.gd").new()
		if variant.available():style=variant
	view.size=Vector2i(style.region.size*1.5)
	var next=Stage.new()
	view.add_child(next)
	# During a lethal strike the live board no longer contains both riders.
	var roster=scene.before if preserve and scene.active() else b.units
	next.setup(b,style,roster)
	if preserve and old:
		next.cinematic=old.cinematic
		next.shift=old.shift
		next.zoom=old.zoom
		next.aim()
	scene.stage=next
	if old:old.free()
	next.cam.current=true
	scene.refresh_projection()
	next.readied=selected
	next.update_units(scene)
	drag=null

# Shared secondary header, below the turn controls and above the tactic banner.
const MORALE=[Rect2(340,50,278,28),Rect2(822,50,278,28)]
const AI_TAG=Rect2(626,50,188,28)

func morale_state():
	var roster=b.units
	if scene.active() and scene.action!="行军" and scene.time()<scene.impact:
		roster=scene.before
	var sides=[]
	for i in 2:
		var side=b.army.attacker if i==0 else 1-b.army.attacker
		sides.append({side=side,rect=MORALE[i],title="我方士气" if side==0 else "敌方士气",
			marshal=b.marshal(side),bonus=b.morale(side,roster)})
	return {roster=roster,sides=sides}

func on_map(p):
	if readout.blocks(p) or (b.ladder.present and LADDER_BUTTON.has_point(p)):return false
	if AI_TAG.has_point(p) or MORALE[0].has_point(p) or MORALE[1].has_point(p):return false
	return style.region.has_point(p) and not style.blocks(p) and not (trial and p.x<112 and p.y<(529 if b.spec.siege else 490)) and not confirm and b.winner<0

func select(id):
	selected=id
	if scene.stage:scene.stage.readied=id
	area={}
	paths={}
	if id==LADDER and ready():area=b.ladder.routes(b)
	if id in b.units and ready() and b.active(b.units[id]):
		var u=b.units[id]
		if u.skill in b.arts.RANGE:
			for p in b.land:
				if u.skill=="东风" or b.dist(u.p,p)<=b.radius(u):area[p]=0
		else:area=b.movement(u,paths,b.officer_skill(u))

func ready():
	return shot_time<=0 and not (scene.active() and (scene.ascending or scene.action in ["斩将","射将"] or scene.action in b.arts.RANGE)) and not paused and not auto_play and not confirm and b.phase==0 and b.winner<0

func advance(dt,_edge):
	step_view(dt)
	scene.stage.update_units(scene)

func step_view(dt):
	if paused or confirm:return
	scene.tick(dt*pace)
	sound.tick(self,dt*pace)
	if shot_time>0:
		shot_time=maxf(0.,shot_time-dt*pace)
		return
	if b.winner>=0:return
	timer=maxf(0.,timer-dt*pace)
	if timer>0 or (not auto_play and b.phase==0):return
	var saved=scene.snapshot()
	b.brain.step(b)
	show_shot()
	timer=animate_order(saved)
	select(-1)

func show_shot():
	if not b.volley or shot_turn==b.volley.turn:return
	shot_turn=b.volley.turn
	shot_time=FLIGHT
	sound.play(3,scene.point(b.tower).x,-1.,.83)

func tower_point(stage):
	return stage.terrain.project(stage.wall_base(b.tower)+Vector3(-4.,Stage.Rampart.height(b)+2.2,0))

func tower_overlay(h,stage,hover):
	if not b.tower_ready():return
	var start=tower_point(stage)
	var badge=start+Vector2(-22,-21)
	h.draw_rect(Rect2(badge,Vector2(50,21)),Color("172433"))
	h.draw_rect(Rect2(badge,Vector2(50,21)),h.gold,false,1.)
	h.center(badge.x+25,badge.y,"弩塔%d"%b.tower_level,14,h.gold)
	if hover==b.tower:
		for p in b.land:
			if b.dist(p,b.tower)<=b.tower_range():outline(h,p,44.,Color("ffb853aa"),1.8)
	if shot_time<=0:return
	var t=1.-shot_time/FLIGHT
	var dest=scene.point(b.volley.p)
	if t<.54:
		var f=t/.54
		var tip=start.lerp(dest,f)+Vector2.UP*38.*sin(f*PI)
		var tail=tip+(start-dest).normalized()*24.
		h.draw_line(tail,tip,Color("913a15"),6.,true)
		h.draw_line(tail,tip,Color("ffdf81"),3.,true)
		h.draw_circle(tip,4.,Color("ffffd9"))
	else:
		h.draw_arc(dest,12.+31.*(t-.54),0.,TAU,32,h.gold,2.,true)
		scene.number(h,dest,"弩塔 −%d"%b.volley.hit,t,h.gold)

func animate_order(saved):
	var delay=scene.animate(saved)
	sound.order(self)
	return delay

func command(key):
	if key=="音效":
		sound.cycle()
		return
	if key=="战场换肤":
		if not confirm and b.winner<0:
			themes.cycle()
			build_view(true)
		return
	if key=="退出" and trial:
		sound.stop()
		completed.emit({})
		return
	if key=="完成" and b.winner>=0:
		sound.stop()
		completed.emit({} if trial else b.result())
		return
	if confirm:
		if key=="确认撤退":b.lose(0,"主动撤退")
		confirm=false
		return
	if key=="震动":
		scene.motion.shake=not scene.motion.shake
		return
	if key=="停止登墙":
		if ready() and b.army.attacker==0 and b.ladder.climber>=0:
			b.hold(b.units[b.ladder.climber],false)
			b.ladder.cancel()
			b.note="停止登墙 · 进度清零，下轮可重新行动"
			select(-1)
		return
	if key=="云梯":
		if ready() and b.ladder.ready(b):
			select(-1 if selected==LADDER else LADDER)
		return
	if key=="军列":
		readout.expanded=not readout.expanded
		return
	if key=="射界":
		readout.threats=not readout.threats
		return
	if key.begins_with("列队/"):
		var id=int(key.get_slice("/",1))
		if ready() and id in b.units and b.units[id].s==0:
			select(id)
			readout.expanded=false
		return
	if trial and key=="切换难度" and b.winner<0:
		var next=(b.brain.level(b)+1)%3
		b.spec.difficulty=next
		for sample in samples:sample.difficulty=next
		return
	if trial and key=="换城重开" and b.spec.siege:
		var sample=b.spec.duplicate(true)
		sample.city_level={1:2,2:3,3:4,4:5,5:1}[sample.get("city_level",3)]
		start(sample,pointer)
		return
	if trial and key in TRIALS:
		start(samples[TRIALS.find(key)],pointer)
		return
	if b.winner>=0:return
	match key:
		"镜头":
			var stage=scene.stage
			if stage.cinematic:stage.overview()
			elif selected in b.units:stage.close_up(stage.terrain.place(b.units[selected].p))
			elif b.urban():stage.close_up(stage.terrain.place(b.gate)+Vector3(9.,0,-3.))
			elif b.city!=b.VOID:stage.close_up(stage.terrain.place(b.city)-Vector3.RIGHT*12.)
			else:stage.close_up(stage.terrain.place(b.at(3 if b.army.attacker==0 else 9,4)))
		"网格":grid=not grid
		"暂停":paused=not paused
		"托管":auto_play=not auto_play
		"倍速":pace=1 if pace==4 else pace*2
		"结束":
			if ready():
				sound.play(1,720.,-6.)
				var saved=scene.snapshot()
				b.finish()
				if b.trace and b.trace_actor>=0:timer=animate_order(saved)
				show_shot()
				timer=maxf(timer,.25)
				select(-1)
		"撤退":
			if ready() and not trial and b.army.attacker==0:confirm=true
		"斩将","射将":
			var u=b.units.get(selected)
			if ready() and u!=null and u.k==7 and b.active(u):
				if key=="斩将" and not b.charge_origin(u):
					b.note="请先离开主城或军营再斩将"
					return
				if key=="射将" and not b.can_snipe(u):return
				if u.mp<=0:
					b.note="行动力已耗尽，无法"+key
					return
				u.skill="" if u.skill==key else key
				select(u.id)
		"将技","次计":
			var u=b.units.get(selected)
			var slot=0 if key=="将技" else 1
			if ready() and u!=null and b.active(u) and slot<u.plans.size():
				var name=u.plans[slot]
				if name in u.used:
					b.note=name+" 本场已用"
					return
				u.skill="" if u.skill==name else name
				select(u.id)
		"驻防","待命":
			if ready() and selected in b.units:
				sound.play(9 if key=="驻防" else 1,point(b.units[selected].p).x,-9.,1.18)
				b.hold(b.units[selected],key=="驻防")
				select(-1)
		"下一队":
			if ready():
				var ids=b.units.keys().filter(func(i):return b.active(b.units[i]))
				if ids:select(ids[(ids.find(selected)+1)%ids.size()])

func point(p):
	return scene.stage.canvas(scene.point(p))

# Resolve the projected footprint on the original hex lattice. The raised
# battlements also accept hits at deck height, including an occupied tower.
func siege_pick(stage):
	if b.tower_ready() and Rect2(tower_point(stage)-Vector2(22,21),Vector2(50,21)).has_point((pointer-stage.screen_center)/stage.zoom+stage.shift):return b.tower
	var v=stage.ground_under(pointer)
	var ground=b.VOID
	var best=INF
	var focus=b.VOID
	var radius=14.*stage.zoom
	for p in b.land:
		var q=Stage.MID+stage.terrain.flat(p)*Vector2(10.,7.2)
		var d=q.distance_squared_to(v)
		# A hilltop or a bridge is displaced from the underlying plane.
		if d<160.*160.:
			var delta=point(p).distance_to(pointer)
			if delta<radius:
				radius=delta
				focus=p
		if d<best:
			best=d
			ground=p

	var face=b.VOID
	var distance=INF
	var decks=b.forts.keys()
	if b.ladder.rider>=0:decks.append(b.ladder.foot)
	for p in decks:
		if not b.wall_hp(p) and not b.ladder.posted(p):continue
		var pos=stage.terrain.place(p)+stage.deck(p)
		var y=1.1
		var pixel=stage.canvas(stage.terrain.project(pos+Vector3.UP*y))
		var d=minf(pixel.distance_to(pointer),stage.canvas(stage.terrain.project(pos)).distance_to(pointer))
		if d<distance and d<(27. if stage.cinematic else 19.)*stage.zoom:
			face=p
			distance=d
	if focus!=b.VOID and radius<=distance:return focus
	if face!=b.VOID:return face
	if best>49.*49.:return b.VOID
	var center=Stage.MID+stage.terrain.flat(ground)*Vector2(10.,7.2)
	return ground if Geometry2D.is_point_in_polygon(v,hex_flat(center,48.2)) else b.VOID

func pick():
	if not on_map(pointer):return b.VOID
	var hit=b.VOID
	var stage=scene.stage
	if b.urban():return siege_pick(stage)
	if stage.terrain.rolling:
		var local=(pointer-stage.screen_center)/stage.zoom+stage.shift
		var near=stage.ground_under(pointer)
		for p in b.land:
			var q=Stage.MID+stage.terrain.flat(p)*Vector2(10.,7.2)
			if q.distance_squared_to(near)>140.*140.:continue
			if Geometry2D.is_point_in_polygon(local,shape(p,47.92)):return p
		return b.VOID
	if stage.cinematic:
		var candidate=b.VOID
		var distance=INF
		for p in b.land:
			var d=point(p).distance_to(pointer)
			if d<distance and d<35.*stage.zoom:
				candidate=p
				distance=d
		if candidate!=b.VOID:return candidate
		var v=stage.ground_under(pointer)
		for p in b.land:
			var q=Stage.MID+stage.terrain.flat(p)*Vector2(10.,7.2)
			if q.distance_to(v)<48. and Geometry2D.is_point_in_polygon(v,hex_flat(q,48.)):return p
		return b.VOID
	var best=49.*scene.stage.zoom
	for p in b.land:
		var d=point(p).distance_to(pointer)
		if d<best:
			best=d
			hit=p
	return hit

func input(e,buttons):
	if e is InputEventMouse:pointer=e.position
	if e is InputEventMouseMotion and drag!=null:
		scene.stage.pan(pointer-drag)
		drag=pointer
		return
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_MIDDLE:
			drag=pointer if e.pressed and on_map(pointer) else null
			return
		if on_map(pointer) and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			scene.stage.set_lens(pointer,1.19 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.19)
			return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ENTER,KEY_KP_ENTER:command("完成" if b.winner>=0 else "结束")
			KEY_F12:stats_visible=not stats_visible
			KEY_F8:command("战场换肤");buttons.clear()
			KEY_HOME:scene.stage.overview()
			KEY_V:command("镜头")
			KEY_G:command("网格")
			KEY_J:command("震动")
			KEY_T:command("射界")
			KEY_L:command("军列")
			KEY_Y:command("云梯")
			KEY_M:command("音效")
			KEY_E:command("斩将")
			KEY_R:command("射将")
			KEY_Q:command("将技")
			KEY_W:command("次计")
			KEY_TAB:command("下一队")
			KEY_SPACE:command("待命")
			KEY_P:command("暂停")
			KEY_ESCAPE:
				if b.winner>=0:command("完成")
				elif confirm:confirm=false
				elif readout.expanded:readout.expanded=false
				elif selected in b.units and b.units[selected].skill in b.arts.RANGE:
					b.units[selected].skill=""
					select(selected)
				elif selected!=-1:select(-1)
				else:command("暂停")
	if not e is InputEventMouseButton or not e.pressed:return
	if e.button_index==MOUSE_BUTTON_LEFT:
		for btn in buttons:
			if btn[0].has_point(pointer):
				command(btn[1])
				if btn[1]=="战场换肤":buttons.clear()
				return
	var p=pick()
	if p==b.VOID or not ready():return
	if e.button_index==MOUSE_BUTTON_LEFT:
		var ids=[]
		for u in b.units.values():
			if u.p==p:ids.append(u.id)
		if b.ladder.ready(b) and b.ladder.foot==p:ids.append(LADDER)
		select(-1 if not ids else ids[(ids.find(selected)+1)%ids.size()])
	elif e.button_index==MOUSE_BUTTON_RIGHT and selected==LADDER:
		if b.ladder.transfer(b,p):
			sound.play(1,point(p).x,-9.,1.18)
			select(b.ladder.bound if b.ladder.bound>=0 else -1)
		else:b.note="无法移动云梯 · 仅限民兵、盾兵、枪兵、弓兵"
	elif e.button_index==MOUSE_BUTTON_RIGHT and selected in b.units:
		var u=b.units[selected]
		var saved=scene.snapshot()
		if b.attack(u,p) or (not u.skill and b.move(u,p)):
			timer=animate_order(saved)
			select(-1 if u.done else u.id)
		elif u.skill in b.arts.RANGE:b.note="请选择高亮目标 · 不消耗次数"
		elif b.officer_skill(u):b.note=b.duel_block(u,p)
		else:b.note=b.swap_plan(u,p).get("hint","无法执行 · 请检查射程、遮挡或行动状态")

func hex_flat(center,r):
	var poly=PackedVector2Array()
	for i in 6:poly.append(center+Vector2.UP.rotated(i*PI/3.)*r)
	return poly

func path_point(p):
	if b.on_wall(p) or b.ladder.posted(p):return scene.stage.terrain.project(scene.stage.walk_point(p,b.forts))
	return scene.point(p)

func shape(p,r):
	var poly=PackedVector2Array()
	var map=scene.stage.terrain
	if map.rolling:
		for v in map.contour(p,r):poly.append(map.project(v))
		return poly
	var pos=map.flat(p)
	var offset=scene.stage.deck(p) if b.on_wall(p) or b.ladder.posted(p) else Vector3.ZERO
	if b.on_wall(p) or b.ladder.posted(p):r*=.72
	for i in 6:
		var v=Vector2.UP.rotated(i*PI/3.)*r*.1
		poly.append(map.project(offset+Vector3(pos.x+v.x,0,pos.y+v.y/map.PITCH)))
	return poly

func outline(h,p,r,color,w):
	var poly=shape(p,r)
	poly.append(poly[0])
	h.draw_polyline(poly,color,w,true)

# Keep command eligibility separate from the changing terrain / skill hint.
const COMMAND_NAMES=["民兵","盾兵","枪兵","弓兵","轻骑","重骑","投石"]

func command_info(shown):
	if shown==null or shown.k==8:return {}
	var hero=shown if shown.k==7 else b.units.get(b.companion(shown))
	if hero==null:return {}
	var troop=b.units.get(hero.bound)
	if troop!=null and b.companion(troop)!=hero.id:troop=null
	var names=[]
	for k in 7:names.append(COMMAND_NAMES[k].left(1)+b.Corps.GRADES[hero.mastery[k] if hero.get("mastery",[]).size()==7 else 0])
	var active_bonus=b.command_bonus(troop) if troop!=null else 0
	var disabled=troop!=null and "离间" in troop.effects
	var status="离间中" if disabled else "兵种适性" if troop==null else "合计" if active_bonus else "无加成"
	return {names=names,rate=active_bonus,status=status,applied=active_bonus,
		current=names[troop.k] if troop!=null else "",disabled=disabled}

func unit_detail(u):
	var detail="再次点击切换同格单位"
	if b.spec.siege and u.s==b.army.attacker and not b.breached() and u.k in [0,1,2,4,5]:
		if u.k in [4,5]:detail="骑兵破墙较弱" if b.urban() else "骑兵破墙同民兵"
		if b.army.count[u.id]>3000:detail+=" · 破墙最多计3000人"
	if b.urban() and u.k==3 and u.s==b.army.attacker:
		detail="墙上驻军减伤30% · 隔墙减伤50%"
	if u.k==6:detail="移动后仅可短兵"
	if b.urban() and u.s!=b.army.attacker and u.k in [3,6]:
		detail="墙上射程 +1 · 受箭伤 −30%" if b.high_bow(u) else "城内可登墙 · 射程 +1"
	if b.urban() and u.k==6 and not b.on_wall(u.p):detail="仅从城内上墙 · 移动后仅可短兵"
	if b.urban() and u.k in [0,1,2] and u.s!=b.army.attacker:detail="可从城内上墙 · 不能使用敌军云梯"
	if u.k==7:detail="邻格用刀 · 两格射箭 · 骑行"
	if u.skill in b.arts.RANGE:return b.arts.detail(b,u,u.skill)
	if u.skill:detail="原地射击可达敌将，无反击 · R 取消" if u.skill=="射将" else "右键冲击可达敌将，原路返回 · E 取消"
	if b.companion(u)>=0:
		var leader=b.units[b.companion(u)]
		if "离间" in u.effects:detail=leader.title+" · 离间中，同格加成暂停"
		elif b.command_bonus(u)>0:detail=leader.title+" · 同格领兵"
		else:detail=leader.title+" · D 级，无兵种加成"
	if u.k==7 and not u.skill:
		detail="同格领兵 · 邻格统率减半，不叠加"
		if u.bound>=0:
			detail="随 "+b.units[u.bound].title+" · "+b.bonus_label(b.bound_grade(b.units[u.bound]))+" · 移出解绑"
			if "离间" in b.units[u.bound].effects:detail="离间中，同格加成暂停"
		if not b.charge_origin(u):detail="城营内无法斩将 · 移出后可用"
	if b.fire_adviser(u) and not u.skill:
		detail="被动火箭 · 同格弓兵射城门 / 投石攻城+%d%%"%b.FIRE_ENGINE_PERCENT
		if b.fire_support(b.units.get(u.bound)):detail="火箭生效 · "+b.fire_description(b.units[u.bound].k)+" · 移出解绑"
	if b.fire_support(u):detail="被动火箭 · "+b.fire_description(u.k)
	if u.k<7 and not u.skill:
		var h=b.commander(u)
		if h:
			var direct=h.p==u.p
			var bonus=b.Lead.bonus(h.lead,direct)
			var label=h.title+("同格" if direct else "邻格")
			detail="%s 统%d 攻+%.1f%% 防+%.1f%% · 士气%+d%%"%[label,h.lead,bonus.x,bonus.y,b.Lead.percent(u.resolve)]
		elif "离间" in u.effects:detail="离间中 · 暂停指挥和适性加成"
	if u.k==8:detail="城防独立射击，破墙后停用"
	return detail

# Both layouts consume the same action availability and target preview.
func display_state(u,hover,ok):
	var label=""
	var hint=""
	var combat=false
	var comparison={}
	var risk=""
	var lethal=false
	var shown=u
	if shown==null and hover!=b.VOID:
		shown=b.units.get(b.occupant(hover))
		if shown==null:shown=b.units.get(b.occupant(hover,true))
	if hover!=b.VOID:
		label=b.land[hover]
		if b.urban() and hover in b.forts:
			if b.wall_hp(hover)>0:
				label+="  %d / %d"%[b.forts[hover],b.wall_max[hover]]
				if hover==b.tower:
					label="弩塔 %d 级 · %s"%[b.tower_level,label]
					hint="射程 %d 格 · 每轮一射 · 破除此段可停火"%b.tower_range()
				elif hover==b.gate:
					hint="守方可穿门 · 消耗 2 点" if b.army.attacker!=0 else "薄弱处 · 耐久为同级城墙的 %d%%"%b.GATE_PERCENT
				else:hint="步兵、弓兵和投石车可从城内上墙"
			else:hint="可通行 · 近战进占主城"
		elif b.urban() and hover==b.city:hint="破墙后由近战部队占领"
		elif label=="护城河":hint="不可通行 · 请从"+b.bridge_name()+"过河"
		elif hover in b.forts:label+="  耐久 "+str(b.forts[hover])
		var id=b.occupant(hover)
		if id>=0:label+="  "+b.units[id].title
		var row=b.preview(u,hover,area) if ok else []
		if ok and b.ladder.can_climb(b,u,hover):
			var n=b.army.count[u.id]
			var need=b.ladder.rounds(n)
			label="攀上云梯 · %d 人 · 需 %d 轮（含本轮）"%[n,need]
			hint="右键攀梯 · 每轮 %d 人 · 第 %d 轮登顶"%[b.ladder.PER_ROUND,b.turn+need-1]
			if b.hostile(hover,u.s):hint="右键攀梯 · 再右键攻击守军 · 登顶后留在梯上"
			if b.turn+need-1>b.limit:hint="剩余回合不足 · 本战无法完成攀梯"
		var ally=b.joint_officer(u,row[0]) if row else null
		if ok and u.skill in b.arts.RANGE:
			var r=b.arts.forecast(b,u,hover)
			if r:
				label=r.name+" · "+("全军" if r.name=="东风" else "覆盖 %d 格"%r.tiles.size())
				hint=b.arts.summary(r)
				combat=true
				if r.reader:
					label="%s %d格 · %s识破%.1f%%"%[r.name,r.tiles.size(),r.reader.title,r.odds]
					risk="识破后  "+b.arts.summary(b.arts.forecast(b,u,hover,true))
				else:risk="不会被识破"
			else:
				label="右键选择亮框目标 · Esc 取消"
				hint=b.arts.detail(b,u,u.skill)
		elif row and row[0] in ["斩将","射将","伤将"]:
			var hero=b.units[b.occupant(hover,true)]
			label="%s  生命 %d  掩护 %d%%"%[hero.title,hero.hp,b.cover(hero)]
			hint="%s −%d  "%[row[0],row[1]]+("可击败" if row[1]>=hero.hp else "剩余 %d"%(hero.hp-row[1]))
			if b.officer_skill(u):
				label="%s  防御 %d  掩护 %d%%  路耗 %d"%[hero.title,b.duel_defense(hero),b.cover(hero),area[hover]]
				hint="%s −%d  "%[row[0],row[1]]+("敌将败退" if row[1]>=hero.hp else "敌将 %d → %d"%[hero.hp,hero.hp-row[1]])
				lethal=row[2]>=u.hp
				risk="原地射击 · 不受反击" if row[0]=="射将" else "无护卫反击"
				if row[2]:
					risk="护卫反击 −%d  "%row[2]+("我将败退" if lethal else "我将 %d → %d"%[u.hp,u.hp-row[2]])
			combat=true
		elif row:
			comparison=readout.comparison(b,u,hover,row)
			if row[0]=="攻击" and (u.k==7 or b.close_combat(u,hover)):row[0]=b.weapon(u,hover)
			hint="本段破墙 %d · 剩余 %d"%[row[1],b.wall_hp(hover)-row[1]] if row[0]=="破墙" and b.urban() else "%s %d   反击 %d"%row
			if row[0]=="攻击" and b.bow_cover(u,hover)>0:
				var cover=b.bow_cover(u,hover)
				label="墙上驻军 · 减伤 30%" if b.on_wall(hover) else "隔墙射击 · 减伤 %d%%"%cover
				hint="%s −%d"%[b.units[id].title,row[1]]
			if b.urban() and hover==b.gate and row[0]=="破墙":
				hint="破门 %d · 剩余 %d · 城墙耐久的 %d%%"%[row[1],b.wall_hp(hover)-row[1],b.GATE_PERCENT]
			if u.k==6 and row[0]=="破墙" and b.fire_support(u):hint="火箭投石 %d · 剩余 %d"%[row[1],b.wall_hp(hover)-row[1]]
			if u.k==3 and row[0]=="破墙":hint="火箭破门 %d · 剩余 %d"%[row[1],b.wall_hp(hover)-row[1]]
			combat=true
		elif ok and b.officer_skill(u):
			hint=b.duel_block(u,hover,area)+(" · R 取消" if u.skill=="射将" else " · E 取消")
		elif ok and u.k==7 and b.hostile(hover,u.s):
			var why="超出两格范围" if b.dist(u.p,hover)>2 else "视线受阻"
			if b.protected_site(hover,u.s):why="城防未破，无法攻击驻军"
			hint=why
		elif ok and u.k<7 and id>=0 and not b.ladder.can_climb(b,u,hover):hint=b.swap_plan(u,hover).get("hint","")
		elif ok and hover in area and u.k==7 and id>=0:
			var rank=b.grade(u,b.units[id])
			var projected=b.Lead.bonus(u.lead,true,rank)
			var effect="同格 %s 攻+%.1f%% 防+%.1f%%"%[b.Corps.GRADES[rank],projected.x,projected.y] if b.ready(u) else "暂不可指挥"
			if "离间" in b.units[id].effects:effect="离间中，同格加成暂停"
			if b.fire_adviser(u) and b.units[id].k in [3,6] and b.units[id].s==u.s and "离间" not in b.units[id].effects:
				effect+=" · 被动火箭"
			hint=effect
		elif ok and hover in area and not b.ladder.can_climb(b,u,hover):
			hint="移动消耗 %d"%area[hover]+("  到达即停" if b.stopped(u,hover) else "")
			if b.urban() and b.column(hover)<b.WALL_X and b.column(u.p)>b.WALL_X and not b.breached():hint="出城 · "+hint
			if b.urban() and b.column(hover)>b.WALL_X and b.column(u.p)<b.WALL_X and not b.breached():hint="回城 · "+hint
			if b.on_wall(hover) or b.on_wall(u.p):
				var mode="沿墙移动" if b.on_wall(u.p) and b.on_wall(hover) else "登墙" if b.on_wall(hover) else "下城"
				hint=mode+" · "+hint
				if u.k in [3,6]:hint+=" · 射程 %d"%b.radius(u,hover)
		if ok and u.k==3 and b.urban() and u.s==b.army.attacker and not combat and hover==b.gate and b.wall_hp(hover)>0:
			hint="火箭已备 · 靠近城门再射击" if b.fire_support(u) else "智力≥80的军师同格，弓兵可射城门"
		if ally:hint=ally.title+"合击 · "+hint
		var officer=b.occupant(hover,true)
		if officer>=0 and not combat and (not ok or not u.skill):
			var hero=b.units[officer]
			label="%s  生命 %d  统率 %d  全军士气 +%.1f"%[hero.title,hero.hp,hero.lead,hero.spirit if b.ready(hero) else 0.]
	if selected==LADDER:
		label="云梯 · 剩余行动 %d / %d"%[b.ladder.mp,b.MOVE[6]]
		hint="右键移至空地或步弓部队 · 右键原格卸梯"
		if hover in b.land and not area.has(hover):hint="不可到达 · 骑兵、投石车不能携梯"
	elif u!=null and b.ladder.occupied_by(u) and not combat:
		label=b.ladder.status(b)
		hint="右键攻击 · 梯口守军不影响进度" if b.active(u) else "随队攀梯" if u.k==7 else "本轮已行动 · 下轮继续攀梯"
	elif u!=null and b.ladder.aboard(u) and not combat:
		label="驻守梯顶 · "+u.title
		if u.k==7:hint="随本队移动"
		elif not b.active(u):hint="本轮已行动 · 留在梯顶"
		elif hover==b.ladder.top and hover in area:hint="右键移上城墙 · 消耗 %d 点"%area[hover]
		elif hover in area and hover!=u.p:hint="右键下梯 · 消耗 %d 点"%area[hover]
		elif u.mp<=0:hint="可攻击 · 下轮可移上相连的空墙段"
		else:hint="右键攻击或移上相连的空墙段 · 待命可驻守"
	elif ok and b.ladder.carries(u) and not combat and not hint:
		hint="携带云梯 · 贴墙后右键金框攀梯，Y 可移交"
	return {duel=comparison,unit=u,shown=shown,command=command_info(shown),ok=ok,ready=ready(),retreat=not trial and b.army.attacker==0,
		archer=u!=null and b.can_snipe(u),tactic=u!=null and not u.plans.is_empty(),guard=ok and not u.moved and u.k<7,
		label=label,hint=hint,combat=combat,hover=hover,risk=risk,lethal=lethal}

func draw(h):
	h.draw_rect(Rect2(0,0,1440,810),Color("142b30"))
	var hover=pick()
	var u=b.units.get(selected)
	var ok=ready() and u!=null and b.active(u)
	var stage=scene.stage
	h.draw_texture_rect(view.get_texture(),Rect2(style.region.position+stage.kick,style.region.size),false)
	style.light_edges(h)
	h.draw_set_transform(stage.screen_center-stage.shift*stage.zoom,0.,Vector2.ONE*stage.zoom)
	if grid:
		for p in b.land:
			outline(h,p,47.92 if stage.terrain.rolling else 47.8,style.grid_tint,.85)
	scene.refresh_projection()
	scene.buildings(h,hover)
	readout.terrain(h,self,hover)
	for p in b.land:
		if selected==LADDER and ready() and p in area:
			h.draw_colored_polygon(shape(p,46),Color("27b99871"))
			outline(h,p,46,Color("72ebd1"),1.8)
			if b.occupant(p)>=0:outline(h,p,44,Color("f9ce75"),3.)
		if ok and b.ladder.can_climb(b,u,p):
			outline(h,p,43,Color("ffd47a"),4.)
			var tip=path_point(p)
			h.draw_circle(tip,16,Color("553720"))
			h.center(tip.x,tip.y-12,"登",18,Color("ffe4a6"))
			var rounds=b.ladder.rounds(b.army.count[u.id])
			style.plaque(h,Rect2(tip.x-24,tip.y+16,48,20),style.backing,style.GOLD,4.)
			h.center(tip.x,tip.y+16,"%d轮"%rounds,14,style.GOLD)
		elif ok and p in area and p!=u.p:
			style.movement(h,self,p)
			if not u.skill and b.stopped(u,p):
				var mark=path_point(p)+Vector2(0,-16)
				h.draw_circle(mark,9,Color("7a332b"))
				h.draw_line(mark-Vector2(5,0),mark+Vector2(5,0),style.LIGHT,3.)
		if ok and b.target(u,p,area)!="":
			var spell=u.skill in b.arts.RANGE
			h.draw_colored_polygon(shape(p,43),Color("ffad4627") if spell else Color("ed273745"))
			outline(h,p,44,Color("ffba61") if spell else style.target_line,3.)
	if ok and u.skill in b.arts.RANGE and b.arts.target(b,u,hover):
		for tile in b.arts.cells(b,u,hover):
			var color=Color(b.arts.COLORS[u.skill])
			h.draw_colored_polygon(shape(tile,43.),Color(color,.23))
			outline(h,tile,43.,color,3.)
	elif ok and u.skill=="射将":
		if b.target(u,hover,area)=="射将":
			h.draw_dashed_line(scene.point(u.p),scene.point(hover),Color("ffe080"),2.6,9.)
	elif ok and hover in paths and (u.skill!="斩将" or b.target(u,hover,area)=="斩将"):
		var a=hover
		while a in paths:
			if b.door_step(paths[a],a):
				style.path_segment(h,path_point(paths[a]),scene.point(b.gate))
				style.path_segment(h,scene.point(b.gate),path_point(a))
			else:style.path_segment(h,path_point(paths[a]),path_point(a))
			a=paths[a]
	if u!=null:
		outline(h,u.p,46,Color(1.,.8,.25,.23+.15*sin(Time.get_ticks_msec()*.004)),12.)
		style.focus(h,self,u.p)
	if hover!=b.VOID:outline(h,hover,43,h.white,1.8)
	scene.fx.ground(h,scene)
	scene.tokens(h,selected)
	if b.ladder.present:
		var badge=stage.terrain.project(stage.ladder_model.position)+Vector2(-27,5) if b.ladder.raised else stage.terrain.project(stage.ladder_model.position)+Vector2(-20,-24)
		var tint=Color("ffd383") if b.army.attacker==0 else Color("ffa38b")
		h.draw_circle(badge,12,Color("362718"))
		h.draw_arc(badge,12,0,TAU,24,tint,1.8,true)
		h.center(badge.x,badge.y-11,"梯",16,tint)
	if ok and u.k==7 and not u.skill and not scene.active():
		for troop in b.units.values():
			if troop.k>=7 or troop.s!=u.s or b.army.count[troop.id]<=0:continue
			var rank=b.grade(u,troop)
			var at=path_point(troop.p)+Vector2(-29,-24)
			var ink=Color(["adbaca","bce3bc","7bd7ff","ffd681","ffae58"][rank])
			h.draw_circle(at,12,Color("102133"))
			h.draw_arc(at,12,0,TAU,26,ink,1.5,true)
			h.center(at.x,at.y-11,b.Corps.GRADES[rank],16,ink)
	scene.effects(h)
	tower_overlay(h,stage,hover)
	if ok and u.k<7 and not scene.active():
		for d in b.DIR:
			var p=u.p+d
			if b.swap_plan(u,p).has("other"):
				style.swap_mark(h,path_point(p),hover==p)
	h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	style.panel(h,self,display_state(u,hover,ok))
	if b.ladder.present and b.winner<0:
		var info="梯顶驻兵" if b.ladder.rider>=0 else "攀登中" if b.ladder.climber>=0 else "已架设" if b.ladder.raised else "未绑定" if b.ladder.bound<0 else b.units[b.ladder.bound].title
		style.plaque(h,LADDER_BUTTON,Color("70502c") if selected==LADDER else style.backing,style.GOLD,6.)
		h.center(60,680,"敌方云梯" if b.army.attacker else "云梯" if b.ladder.raised else "云梯  Y",15,style.GOLD)
		h.center(60,700,info if b.ladder.raised else "%s · %d点"%[info,b.ladder.mp],14,style.LIGHT)
		if ready() and b.ladder.ready(b):h.buttons.append([LADDER_BUTTON,"云梯"])
		if b.ladder.climber>=0:
			var panel=Rect2(119,679,246,44)
			var stop=Rect2(371,679,96,44)
			style.plaque(h,panel,style.backing,style.GOLD,6.)
			h.center(242,683,b.ladder.status(b),15,style.LIGHT)
			h.draw_rect(Rect2(132,710,220,5),Color("465856"))
			var fraction=minf(1.,float(b.ladder.progress)/maxi(1,b.army.count[b.ladder.climber]))
			h.draw_rect(Rect2(132,710,220*fraction,5),Color("69dfba"))
			if ready() and b.army.attacker==0:
				style.plaque(h,stop,Color("63362b"),style.GOLD,6.)
				h.center(419,690,"停止登墙",16,style.LIGHT)
				h.buttons.append([stop,"停止登墙"])
	scene.fx.banner(h,scene)
	if stats_visible and not confirm and b.winner<0:
		var fps=Engine.get_frames_per_second()
		var draws=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var triangles=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		h.plate(482,90,476,32)
		h.center(720,96,"%.1f FPS    战场绘制 %d 次    %.1f 万图元    F12 关闭"%[fps,draws,triangles*.0001],15,h.white)
	h.hint=""
	if confirm or (b.winner>=0 and not scene.active()):
		h.buttons=[]
		h.plate(420,285,600,218)
		h.center(720,307,"确定撤退？" if confirm else ("我军获胜" if b.winner==0 else "我军战败"),26,h.gold)
		h.center(720,363,("撤退将损失剩余兵力的 "+("10%" if b.spec.siege else "5%")) if confirm else b.reason,18,h.white)
		if confirm:
			h.button(515,429,190,"继续作战","取消",h.jade)
			h.button(735,429,190,"确认撤退","确认撤退",h.red)
		else:h.button(590,429,260,"返回选国" if trial else "返回大地图","完成",h.jade)
