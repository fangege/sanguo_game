extends RefCounted
const Board=preload("res://game/hex/board.gd")
const TRIALS=["野战","援军","攻城","守城"]
const PALETTE={"平原":"77935b","树林":"416c50","丘陵":"a18a55","山峰":"606664","浅河":"357a92","桥梁":"36798b","主城":"b39669","碉堡":"ad895c"}
signal completed(answer)
var field=Node3D.new()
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
	if paused or confirm or b.winner>=0:return
	timer=maxf(0.,timer-dt*pace)
	if timer>0 or (not auto_play and b.phase==0):return
	b.brain.step(b)
	timer=.38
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
		"暂停":paused=not paused
		"托管":auto_play=not auto_play
		"倍速":pace=1 if pace==4 else pace*2
		"结束":
			if ready():
				b.finish()
				timer=.25
				select(-1)
		"撤退":
			if ready() and not trial and b.army.attacker==0:confirm=true
		"驻防","待命":
			if ready() and selected in b.units:
				b.hold(b.units[selected],key=="驻防")
				select(-1)
		"下一队":
			if ready():
				var ids=b.units.keys().filter(func(i):return b.active(b.units[i]))
				if ids:select(ids[(ids.find(selected)+1)%ids.size()])

func point(p):
	return Vector2(59.+83.*(p.x+p.y*.5),124.+72.*p.y)

func pick():
	var hit=b.VOID
	var best=49.
	for p in b.land:
		var d=point(p).distance_to(pointer)
		if d<best:
			best=d
			hit=p
	return hit

func input(e,buttons):
	if e is InputEventMouse:pointer=e.position
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ENTER,KEY_KP_ENTER:command("完成" if b.winner>=0 else "结束")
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
		if b.attack(u,p) or b.move(u,p):
			timer=.45
			select(-1 if u.done else u.id)
		else:b.note="无法执行 · 请检查射程、遮挡或行动状态"

func shape(c,r):
	var poly=PackedVector2Array()
	for i in 6:poly.append(c+Vector2.UP.rotated(i*PI/3.)*r)
	return poly

func outline(h,c,r,color,w):
	var poly=shape(c,r)
	poly.append(poly[0])
	h.draw_polyline(poly,color,w,true)

func terrain(h,p,c):
	var t=b.land[p]
	var seed_=absi(p.x*53+p.y*109)
	var base=Color(PALETTE[t]).lightened(.014*(seed_%5))
	h.draw_colored_polygon(shape(c,47.3),base)
	for i in 5:
		var v=c+Vector2((seed_+i*17)%49-24,(seed_*3+i*37)%43-21)
		h.draw_line(v,v+Vector2(5,-2),base.lightened(.11),1.6,true)
	if t=="树林":
		for d in [Vector2(-16,-5),Vector2(9,-10),Vector2(4,12),Vector2(-14,12),Vector2(21,8)]:
			h.draw_circle(c+d+Vector2(2,4),12,Color("28483f"))
			h.draw_circle(c+d,11,Color("54834a"))
			h.draw_circle(c+d-Vector2(3,4),7,Color("85a454"))
	elif t in ["丘陵","山峰"]:
		for x in [-12,11]:
			var v=c+Vector2(x,5)
			var top=v-Vector2(2,31 if t=="山峰" else 18)
			h.draw_colored_polygon(PackedVector2Array([v+Vector2(-23,12),top,v+Vector2(22,12)]),base.darkened(.32))
			h.draw_colored_polygon(PackedVector2Array([v+Vector2(-23,12),top,v+Vector2(1,5)]),base.lightened(.39))
	elif t in ["浅河","桥梁"]:
		for i in 4:
			var v=c+Vector2(-24,i*12-18)
			h.draw_line(v,v+Vector2(43,-5),Color("77b8c5"),2,true)
		if t=="桥梁":
			for i in 9:h.box(c.x-40+9*i,c.y-14,9,28,Color("bc915f"),Color("775637"))
	elif p in b.forts:
		var intact=b.forts[p]>0
		h.box(c.x-31,c.y-19,62,38,Color("544c45"),h.gold)
		for i in 4:h.box(c.x-31+i*17,c.y-26,11,10 if intact else 4,Color("68594a"),h.amber)
		if intact or p==b.city:
			h.box(c.x-35,c.y-37,70,19,h.ink,h.brass)
			h.center(c.x,c.y-36,t+str(b.forts[p]),12,h.gold)

func token(h,u):
	var c=point(u.p)
	var color=Color("164e79") if u.s==0 else Color("8c3229")
	var active=b.active(u)
	if u.k==8:
		if b.forts[u.p]<=0:return
		if b.occupant(u.p)!=-1:
			if active:h.draw_circle(c+Vector2(34,-23),5,h.gold)
			return
	if u.k==7:
		var stacked=b.occupant(u.p)!=-1 or u.p in b.forts
		if not stacked:h.portrait(u.title,c.x-19,c.y-27,38)
		var y=c.y+(16 if stacked else 10)
		h.box(c.x-29,y,58,22,color,h.gold if active else h.brass)
		h.center(c.x,y+1,u.title,14,h.white)
		return
	var troops=u.k<7
	h.box(c.x-32,c.y-16,64,33,color if active or b.phase!=u.s else color.darkened(.43),h.gold if active else h.mist)
	h.center(c.x,c.y-17,u.title,14,h.white)
	if troops:
		h.center(c.x,c.y-1,b.army.count[u.id],13,h.gold)
		h.draw_rect(Rect2(c.x-30,c.y+14,60.*b.army.count[u.id]/b.army.initial[u.id],3),Color("72e3bd"))
	if u.guard:h.center(c.x+26,c.y-14,"守",12,h.gold)

func draw(h):
	h.draw_rect(Rect2(0,0,1440,810),Color("142b30"))
	var hover=pick()
	var u=b.units.get(selected)
	var ok=ready() and u!=null and b.active(u)
	for p in b.land:terrain(h,p,point(p))
	for p in b.land:
		var c=point(p)
		if ok and p in area and p!=u.p:
			h.draw_colored_polygon(shape(c,45),Color("70e8da55"))
			outline(h,c,45,Color("97e6cf"),2.)
		if ok and b.target(u,p)!="":outline(h,c,44,Color("ffab63"),4.)
	if ok and hover in paths:
		var a=hover
		while a in paths:
			h.draw_line(point(a),point(paths[a]),h.gold,4.,true)
			a=paths[a]
	for v in b.units.values():token(h,v)
	if u!=null:
		outline(h,point(u.p),46,h.gold,4.)
		if u.k==7:
			for v in b.units.values():
				if v.s==u.s and v.k<7 and b.dist(u.p,v.p)<=2:
					h.draw_circle(point(v.p)+Vector2(-28,-16),4,h.gold)
	if hover!=b.VOID:outline(h,point(hover),43,h.white,1.8)
	if b.trace and timer>0:
		h.draw_line(point(b.trace[0]),point(b.trace[1]),h.gold,3.,true)
		h.draw_circle(point(b.trace[1]),7,h.white)
	h.plate(0,0,1440,66)
	h.text(22,16,"六角战场",22,h.gold)
	h.text(145,18,b.spec.arena,18,h.white,250)
	h.center(485,18,"第 %d / %d 轮"%[b.turn,b.limit],18,h.gold)
	h.center(683,15,"已暂停" if paused else ("我方" if not b.phase else "敌方")+("进攻" if b.phase==b.army.attacker else "防守"),22,h.white)
	h.text(812,18,"我军 %d     敌军 %d"%[b.army.total(0),b.army.total(1)],18,h.gold)
	h.button(1070,13,87,"继续" if paused else "暂停","暂停",h.pale)
	h.button(1165,13,86,"%d 倍"%pace,"倍速",h.pale)
	h.button(1259,13,155,"接管" if auto_play else "自动托管","托管",h.jade)
	h.plate(1143,75,285,678)
	h.text(1164,94,"演武场" if trial else "军令",20,h.gold)
	if trial:
		for i in 4:h.button(1156+i*65,133,61,TRIALS[i],TRIALS[i],h.jade,true,35)
	else:h.text(1164,133,"攻方先行  ·  双方行动为一轮",16,h.white)
	h.text(1164,183,"主城破墙后近战占领" if b.spec.siege else "击溃对方主力",17,h.gold)
	h.text(1164,211,"到期攻方败，撤离损失 "+("10%" if b.spec.siege else "5%"),15,h.mist)
	h.box(1158,252,254,162,h.ink,h.brass)
	if u!=null:
		h.text(1172,264,("我方 " if not u.s else "敌方 ")+u.title,20,h.gold)
		h.text(1172,298,"行动 %d    射程 %d    %s"%[u.mp,b.radius(u),"已结束" if u.done else "可用"],16,h.white)
		h.text(1172,334,u.skill+"  ·  两格统率 +%d%%"%u.aura if u.k==7 else "统率加成 +%d%%"%b.aura(u),16,h.amber)
		var detail="再次点击切换同格单位"
		if u.k==6:detail="移动后不能投石"
		if u.k==7:detail={"回血":"恢复友军，最多 90 人","冲击":"近身攻击，无反击","射箭":"两格射击","离间":"目标下次行动攻击减弱","雷击":"远程单体打击"}.get(u.skill,"波及相邻敌军，最多各 25 人")
		if u.k==8:detail="城防独立射击，破墙后停用"
		h.text(1172,370,detail,15,h.mist)
	else:
		h.text(1172,268,"左键选兵  ·  右键执行",18,h.gold)
		h.text(1172,307,"青框移动  ·  橙框攻击",16,h.white)
		h.text(1172,343,"Tab 选择下一队",16,h.white)
		h.text(1172,375,"Enter 直接结束全军行动",15,h.mist)
	if hover!=b.VOID:
		var label=b.land[hover]
		if hover==b.city:label+="  ·  连点切换城防"
		h.text(1164,425,label,17,h.gold)
		var row=b.preview(u,hover) if ok else []
		if row:h.text(1164,456,"%s %d   反击 %d"%row,16,h.white)
		elif ok and hover in area:h.text(1164,456,"移动消耗 %d"%area[hover]+("  到达即停" if b.stopped(u,hover) else ""),16,h.white)
	h.button(1158,504,254,"下一队    Tab","下一队",h.pale,ready())
	h.button(1158,551,122,"待命","待命",h.pale,ok)
	h.button(1290,551,122,"驻防","驻防",h.pale,ok and not u.moved and u.k<7)
	h.button(1158,601,254,"结束回合    Enter","结束",h.red,ready(),55)
	h.center(1285,663,"立即放弃全部剩余行动",14,h.mist)
	if trial:h.button(1158,700,254,"退出演武","退出",h.pale)
	elif not b.army.attacker:h.button(1158,700,254,"撤退","撤退",h.pale,ready())
	h.text(25,766,"平原 1   林丘 2 / 骑 3   浅河即停   山峰禁行",16,h.mist)
	h.text(490,765,b.note,17,h.gold,630)
	h.hint=""
	if confirm or b.winner>=0:
		h.buttons=[]
		h.plate(420,285,600,218)
		h.center(720,307,"确定撤退？" if confirm else ("我军获胜" if b.winner==0 else "我军战败"),26,h.gold)
		h.center(720,363,("撤退将损失剩余兵力的 "+("10%" if b.spec.siege else "5%")) if confirm else b.reason,18,h.white)
		if confirm:
			h.button(515,429,190,"继续作战","取消",h.jade)
			h.button(735,429,190,"确认撤退","确认撤退",h.red)
		else:h.button(590,429,260,"返回选国" if trial else "返回大地图","完成",h.jade)
