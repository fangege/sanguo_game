extends RefCounted
const Board=preload("res://game/hex/board.gd")
const TRIALS=["野战","援军","攻城","守城"]
var scene=preload("res://game/hex/scene.gd").new()
var grid=true
signal completed(answer)
var field=Node3D.new()
var view
var drag
const Stage=preload("res://game/hex/stage.gd")
const REGION=Rect2(0,66,1140,694)
var trial=false
var samples=[]
var pointer=Vector2.ZERO
var paused=false
var confirm=false
var auto_play=false
var pace=1
var timer=0.
var selected=-1
var b
var area={}
var paths={}

func add_sample(s):
	samples.append(s)

func start(request,mouse):
	trial=request.practice
	pointer=mouse
	b=Board.new(request)
	if view==null:
		view=SubViewport.new()
		view.own_world_3d=true
		view.size=Vector2i(1710,1041)
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		field.add_child(view)
	if scene.stage:scene.stage.free()
	scene.stage=Stage.new()
	view.add_child(scene.stage)
	scene.stage.setup(b)
	scene.reset(b)
	scene.stage.update_units(scene)
	drag=null
	paused=false
	confirm=false
	auto_play=false
	timer=0.
	select(-1)

func select(id):
	selected=id
	area={}
	paths={}
	if id in b.units and ready() and b.active(b.units[id]):
		area=b.reach(b.units[id])
		paths=b.prev.duplicate()

func ready():
	return not paused and not auto_play and not confirm and b.phase==0 and b.winner<0

func advance(dt,_edge):
	step_view(dt)
	scene.stage.update_units(scene)

func step_view(dt):
	if paused or confirm:return
	scene.tick(dt*pace)
	if b.winner>=0:return
	timer=maxf(0.,timer-dt*pace)
	if timer>0 or (not auto_play and b.phase==0):return
	var saved=scene.snapshot()
	b.brain.step(b)
	timer=scene.animate(saved)
	select(-1)

func command(key):
	if key=="退出" and trial:
		completed.emit({})
		return
	if key=="完成" and b.winner>=0:
		completed.emit({} if trial else b.result())
		return
	if confirm:
		if key=="确认撤退":b.lose(0,"主动撤退")
		confirm=false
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
			elif b.city!=b.VOID:stage.close_up(stage.terrain.place(b.city)-Vector3.RIGHT*12.)
			else:stage.close_up(stage.terrain.place(b.at(3 if b.army.attacker==0 else 9,4)))
		"网格":grid=not grid
		"暂停":paused=not paused
		"托管":auto_play=not auto_play
		"倍速":pace=1 if pace==4 else pace*2
		"结束":
			if ready():
				b.finish()
				timer=maxf(timer,.25)
				select(-1)
		"撤退":
			if ready() and not trial and b.army.attacker==0:confirm=true
		"将技":
			var u=b.units.get(selected)
			if ready() and u!=null and b.active(u) and u.tactic:
				u.skill="" if u.skill else u.tactic
		"驻防","待命":
			if ready() and selected in b.units:
				b.hold(b.units[selected],key=="驻防")
				select(-1)
		"下一队":
			if ready():
				var ids=b.units.keys().filter(func(i):return b.active(b.units[i]))
				if ids:select(ids[(ids.find(selected)+1)%ids.size()])

func point(p):
	return scene.stage.canvas(scene.point(p))

func pick():
	if not REGION.has_point(pointer):return b.VOID
	var hit=b.VOID
	var stage=scene.stage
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
			drag=pointer if e.pressed and REGION.has_point(pointer) else null
			return
		if REGION.has_point(pointer) and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			scene.stage.set_lens(pointer,1.19 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.19)
			return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ENTER,KEY_KP_ENTER:command("完成" if b.winner>=0 else "结束")
			KEY_HOME:scene.stage.overview()
			KEY_V:command("镜头")
			KEY_G:command("网格")
			KEY_Q:command("将技")
			KEY_TAB:command("下一队")
			KEY_SPACE:command("待命")
			KEY_P:command("暂停")
			KEY_ESCAPE:
				if b.winner>=0:command("完成")
				elif confirm:confirm=false
				elif selected!=-1:select(-1)
				else:command("暂停")
	if not e is InputEventMouseButton or not e.pressed:return
	if e.button_index==MOUSE_BUTTON_LEFT:
		for btn in buttons:
			if btn[0].has_point(pointer):
				command(btn[1])
				return
	var p=pick()
	if p==b.VOID or not ready():return
	if e.button_index==MOUSE_BUTTON_LEFT:
		var ids=[]
		for u in b.units.values():
			if u.p==p:ids.append(u.id)
		select(-1 if not ids else ids[(ids.find(selected)+1)%ids.size()])
	elif e.button_index==MOUSE_BUTTON_RIGHT and selected in b.units:
		var u=b.units[selected]
		var saved=scene.snapshot()
		if b.attack(u,p) or b.move(u,p):
			timer=scene.animate(saved)
			select(-1 if u.done else u.id)
		else:b.note="无法执行 · 请检查射程、遮挡或行动状态"

func hex_flat(center,r):
	var poly=PackedVector2Array()
	for i in 6:poly.append(center+Vector2.UP.rotated(i*PI/3.)*r)
	return poly

func shape(p,r):
	var poly=PackedVector2Array()
	var map=scene.stage.terrain
	var pos=map.flat(p)
	for i in 6:
		var v=Vector2.UP.rotated(i*PI/3.)*r*.1
		poly.append(map.project(Vector3(pos.x+v.x,0,pos.y+v.y/map.PITCH)))
	return poly

func outline(h,p,r,color,w):
	var poly=shape(p,r)
	poly.append(poly[0])
	h.draw_polyline(poly,color,w,true)

func bar(h,x,y,w,value,tint):
	h.draw_rect(Rect2(x-1,y-1,w+2,9),Color("0a1014"))
	h.draw_rect(Rect2(x,y,w,7),Color("384145"))
	h.draw_rect(Rect2(x,y,w*value,7),tint)
	h.draw_rect(Rect2(x,y,w*value,2),tint.lightened(.34))

func status(h):
	h.plate(0,0,1440,66)
	h.text(22,16,"六角战场",22,h.gold)
	h.text(150,19,b.spec.arena,17,h.white,196)
	var left=b.army.attacker
	for i in 2:
		var s=left if not i else 1-left
		var x=369+386*i
		var max_units=0
		for j in 7:max_units+=b.army.initial[s*7+j]
		scene.banner(h,Vector2(x,29),s)
		h.text(x+24,10,("敌军" if s else "我军")+(" · 守" if i else " · 攻"),15,scene.GLOW[s])
		h.text(x+110,8,b.army.total(s),19,h.white)
		bar(h,x+24,38,154,float(b.army.total(s))/maxi(1,max_units),Color("267ec8") if not s else Color("c64331"))
	h.center(649,6,"第 %d / %d 轮"%[b.turn,b.limit],17,h.gold)
	h.center(649,29,"已暂停" if paused else ("我方行动" if not b.phase else "敌方行动"),18,scene.GLOW[b.phase])
	h.button(992,13,101,"继续" if paused else "暂停","暂停",h.pale)
	h.button(1100,13,100,"%d 倍"%pace,"倍速",h.pale)
	h.button(1207,13,203,"接管" if auto_play else "自动托管","托管",h.jade)

func unit_card(h,u):
	var s=u.s
	var x=1203
	var y=309
	h.draw_circle(Vector2(x,y),40,h.brass)
	h.draw_circle(Vector2(x,y),38,scene.RED if s else scene.BLUE)
	h.draw_circle(Vector2(x,y),34,Color("141c22"))
	if u.k==7:h.portrait(u.title,x-25,y-25,50)
	else:scene.sprite(h,u.k,s,0,Vector2(x,y),.95)
	h.text(1258,265,u.title,21,h.gold)
	h.text(1258,296,("敌方" if s else "我方")+"  "+("已结束" if u.done else "可用"),15,scene.GLOW[s])
	if u.k<7:
		bar(h,1258,324,128,float(b.army.count[u.id])/b.army.initial[u.id],scene.GLOW[s])
		h.text(1258,334,"%d / %d 人"%[b.army.count[u.id],b.army.initial[u.id]],14,h.white)
	elif u.k==7:h.text(1258,325,u.skill if u.skill else "刀 · 弓",17,h.amber)
	else:h.text(1258,325,"耐久 %d"%b.forts[b.city],16,h.amber)
	h.text(1172,357,"行动 %d  射程 %d  激励 +%d%%"%[u.mp,b.radius(u),b.aura(u)],15,h.white)
	var detail="再次点击切换同格单位"
	if b.protected_site(b.city,u.s) and u.k in [0,1,2,4,5]:
		if u.k in [4,5]:detail="骑兵破墙同民兵"
		if b.army.count[u.id]>3000:detail+=" · 破墙最多计3000人"
	if u.k==6:detail="移动后不能投石"
	if u.k==7:detail="邻格用刀 · 两格射箭 · 骑行"
	if u.skill:detail={"回血":"恢复友军，最多 90 人","离间":"目标下次行动攻击减弱","雷击":"远程单体打击"}.get(u.skill,"波及相邻敌军，最多各 25 人")
	if u.k<7 and b.occupant(u.p,true)>=0:
		var leader=b.units[b.occupant(u.p,true)]
		detail=leader.title+(" 随军 · 攻击 +%d%%"%leader.war if b.leads(leader,u) else " 随军 · 仅激励")
	if u.k==7 and not u.skill:
		var names=[]
		for k in u.types:names.append(["民","盾","枪","弓","轻","重","投"][k])
		detail="同格攻 +%d%% · "%u.war+" ".join(names)
		if u.bound>=0:detail="随 "+b.units[u.bound].title+" · 手动移出解绑"
	if u.k==8:detail="城防独立射击，破墙后停用"
	h.text(1172,385,detail,14,h.mist,232)

func draw(h):
	h.draw_rect(Rect2(0,0,1440,810),Color("142b30"))
	var hover=pick()
	var u=b.units.get(selected)
	var ok=ready() and u!=null and b.active(u)
	var stage=scene.stage
	h.draw_texture_rect(view.get_texture(),REGION,false)
	h.draw_set_transform(Stage.MID-stage.shift*stage.zoom,0.,Vector2.ONE*stage.zoom)
	if grid:
		for p in b.land:
			outline(h,p,47.8,Color("f7ecc341"),.85)
	scene.refresh_projection()
	scene.buildings(h)
	for p in b.land:
		if ok and p in area and p!=u.p:
			h.draw_colored_polygon(shape(p,45),Color("70e8da55"))
			outline(h,p,45,Color("97e6cf"),2.)
		if ok and b.target(u,p)!="":outline(h,p,44,Color("ffab63"),4.)
	if ok and hover in paths:
		var a=hover
		while a in paths:
			h.draw_line(scene.point(a),scene.point(paths[a]),h.gold,4.,true)
			a=paths[a]
	scene.tokens(h,selected)
	if u!=null:
		outline(h,u.p,46,h.gold,4.)
		if u.k==7:
			for v in b.units.values():
				if v.s==u.s and v.k<7 and b.dist(u.p,v.p)<=2:
					h.draw_circle(scene.point(v.p)+Vector2(-28,-16),4,h.gold)
	if hover!=b.VOID:outline(h,hover,43,h.white,1.8)
	scene.effects(h)
	h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	h.draw_rect(Rect2(1140,66,300,694),Color("142b30"))
	status(h)
	h.box(0,66,1140,694,Color.TRANSPARENT,h.brass)
	h.plate(1143,75,285,678)
	h.button(1227,87,72,"全景 V" if stage.cinematic else "近景 V","镜头",h.pale,true,32)
	h.button(1301,87,108,"格线 开 G" if grid else "格线 关 G","网格",h.pale,true,32)
	h.text(1159,94,"演武" if trial else "军令",18,h.gold)
	if trial:
		for i in 4:h.button(1156+i*65,133,61,TRIALS[i],TRIALS[i],h.jade,true,35)
	else:h.text(1164,133,"攻方先行  ·  双方行动为一轮",16,h.white)
	h.text(1164,183,"主城破墙后近战占领" if b.spec.siege else "击溃对方主力",17,h.gold)
	h.text(1164,211,"到期攻方败，撤离损失 "+("10%" if b.spec.siege else "5%"),15,h.mist)
	h.text(1164,233,"金环：领兵加攻",13,Color("ffd36a"))
	h.text(1288,233,"蓝罩：攻防激励",13,Color("83deff"))
	h.box(1158,252,254,162,h.ink,h.brass)
	var shown=u
	if shown==null and hover!=b.VOID:
		shown=b.units.get(b.occupant(hover))
		if shown==null:shown=b.units.get(b.occupant(hover,true))
	if shown!=null:unit_card(h,shown)
	else:
		for i in 3:scene.sprite(h,[1,5,6][i],0,0,Vector2(1203+80*i,285),.88)
		h.text(1172,310,"左键选兵  ·  右键执行",17,h.gold)
		h.text(1172,334,"青框移动  ·  橙框攻击",16,h.white)
		h.text(1172,358,"Tab 选择下一队",16,h.white)
		h.text(1172,382,"Enter 直接结束全军行动",15,h.mist)
	if hover!=b.VOID:
		var label=b.land[hover]
		if hover in b.forts:label+="  耐久 "+str(b.forts[hover])
		var id=b.occupant(hover)
		if id>=0:label+="  "+b.units[id].title
		h.text(1164,425,label,17,h.gold)
		var row=b.preview(u,hover) if ok else []
		if row:
			if u.k==7 and row[0]=="攻击":row[0]=b.weapon(u,hover)
			h.text(1164,456,"%s %d   反击 %d"%row,16,h.white)
		elif ok and u.k==7 and b.hostile(hover,u.s):
			var why="超出两格范围" if b.dist(u.p,hover)>2 else "视线受阻"
			if u.skill=="回血":why="请选择受伤的友军"
			elif b.protected_site(hover,u.s):why="城防未破，无法攻击驻军"
			h.text(1164,456,why,16,h.amber)
		elif ok and hover in area and u.k==7 and id>=0:
			h.text(1164,456,"领兵攻击 +%d%%"%u.war if b.leads(u,b.units[id]) else "兵种不匹配，仅有激励",16,h.amber)
		elif ok and hover in area:h.text(1164,456,"移动消耗 %d"%area[hover]+("  到达即停" if b.stopped(u,hover) else ""),16,h.white)
	h.button(1158,504,254,"下一队    Tab","下一队",h.pale,ready())
	h.button(1158,551,122,"待命","待命",h.pale,ok)
	if u!=null and u.tactic:
		h.button(1290,551,122,("普攻" if u.skill else u.tactic)+"  Q","将技",h.jade,ok)
	else:h.button(1290,551,122,"驻防","驻防",h.pale,ok and not u.moved and u.k<7)
	h.button(1158,601,254,"结束回合    Enter","结束",h.red,ready(),55)
	h.center(1285,663,"立即放弃全部剩余行动",14,h.mist)
	if trial:h.button(1158,700,254,"退出演武","退出",h.pale)
	elif not b.army.attacker:h.button(1158,700,254,"撤退","撤退",h.pale,ready())
	h.plate(0,760,1440,50)
	h.text(25,773,"平地 1  丘陵 步2/骑3  山沼耗尽  浅河即停",16,h.mist)
	h.text(1160,773,"滚轮缩放 · 中键拖动 · Home 复位",16,h.amber)
	h.text(490,772,b.note,17,h.gold,630)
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
