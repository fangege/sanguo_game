extends RefCounted
const Battle=preload("res://game/battle/formation.gd")
const Field=preload("res://game/battle/formation_field.gd")
const Colors=preload("res://game/shared/insignia.gd")
const TRAITS=["对轻骑造成40%，对重骑50%，能破墙","抵御六成箭伤，对轻骑50%、重骑60%","对轻骑伤害 +80%，对重骑正常","可射击未受保护的敌军","首轮 +50%，擅长绕后，怕枪兵","破盾、克制轻骑，不受枪兵克制","擅长破墙，对轻骑60%、重骑70%"]
const TRIALS=["野战","援军","攻城","守城"]
signal completed(answer)
var field=Field.new()
var trial=false
var samples=[]
var model
var pointer=Vector2.ZERO
var paused=false
var drag
var pan
var auto_play=false
var pace=1
var timer=0.
var inspect=-1
var message=""
var duration=1.
var confirm=false

func start(request,mouse):
	trial=request.practice
	pointer=mouse
	model=Battle.new(request,randi_range(0,1))
	field.arrange(model)
	message="左键查看详情，右键攻击金框目标。空格防御。"
	timer=0.
	inspect=-1
	confirm=false
	auto_play=false
	paused=false

func ready():
	return model.winner<0 and not confirm and not paused and timer<=0 and not auto_play and model.side(model.queue[0])==0

func launch(target):
	if not model.act(target):return
	inspect=-1
	var a=model.last
	message=("我军 " if model.side(a.id)==0 else "敌军 ")+model.label(a.id)
	if target<0:message+="  ·  防御至下次行动"
	elif a.skill:message+="  ·  "+a.skill+"  ·  "+summary(a.hits)
	elif target==14:message+="  ·  破坏城墙 %d"%a.hit+("  ·  城墙已破，骑兵上马" if not model.wall and model.cavalry(model.attacker) else "  ·  城墙已破" if not model.wall else "")
	else:message+="  →  %s  击退 %d 人"%[model.label(target),a.hit]
	if a.flank:message+="  ·  绕后  拦截 %.1f%%"%(100.*a.blocked)
	duration=1.35 if a.flank else 2. if a.collapse else .19 if target<0 else 1.25 if a.skill else .63
	timer=1.
	if a.id>=15:reveal(a.id)
	if target>=15:reveal(target)


func reveal(id):
	var s=model.side(id)
	field.pages[s]=floori(model.commanders[s].find(id)/5.)
	sync_pages()

func sync_pages():
	for id in model.officers:field.bodies[id][0].visible=field.shown(id) and model.officers[id].hp>0

func finish_animation():
	timer=0.
	field.refresh()
	if model.queue and model.queue[0]>=15:reveal(model.queue[0])

func advance(dt,_edge):
	if paused or confirm:return
	if timer>0:
		timer=maxf(0.,timer-dt*pace/duration)
		field.play(model.last,1.-timer)
		if not timer:finish_animation()
		return
	if model.winner>=0:return
	var id=model.queue[0]
	if auto_play or model.side(id)==1:launch(model.choose())
	elif not model.targets(id) and (id<15 or not model.officers[id].skills.any(func(k):return model.options(id,k).size()>0)):launch(-1)

func point(id):
	return field.screen(field.spots[id])
func pick():
	if pointer.y<102 or pointer.y>=646:return -1
	if model.wall>0 and absf(pointer.x-720)<59:return 14
	for id in model.officers:
		if field.shown(id) and model.officers[id].hp and Rect2(point(id)-Vector2(62,74),Vector2(124,98)).has_point(pointer):return id
	for id in 14:
		if model.count[id] and Rect2(point(id)-Vector2(70,76),Vector2(140,121)).has_point(pointer):return id
	return -1

func command(key):
	if key=="跳过" and timer and not confirm:
		finish_animation()
		return
	if key.begins_with("列/") and not timer:
		var s=int(key.get_slice("/",1))
		field.pages[s]=(field.pages[s]+1)%ceili(model.commanders[s].size()/5.)
		sync_pages()
		return
	if key.begins_with("技/") and ready():
		var id=model.queue[0]
		var k=key.get_slice("/",1)
		if id>=15 and model.options(id,k):
			model.order=k
			inspect=-1
		return
	if key=="完成" and model.winner>=0:
		completed.emit({} if trial else model.result())
		return
	if key.begins_with("演/") and trial:
		var parent=field.get_parent()
		field.queue_free()
		field=Field.new()
		parent.add_child(field)
		start(samples[int(key.get_slice("/",1))],pointer)
		return
	if key=="退出" and trial:completed.emit({});return
	if key=="撤军" and not trial and not model.attacker and ready():confirm=true;return
	if confirm:
		if key=="确认撤军":model.end(1,"主动撤退")
		confirm=false
		return
	match key:
		"防御":
			if ready():launch(-1)
		"托管":auto_play=not auto_play
		"倍速":pace=1 if pace==4 else pace*2
		"暂停":paused=not paused

func input(e,buttons):
	if e is InputEventMouse:pointer=e.position
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE:command("防御")
			KEY_P:command("暂停")
			KEY_ENTER:command("跳过")
			KEY_ESCAPE:
				if inspect>=0 or confirm:
					inspect=-1
					confirm=false
				elif ready() and model.order:model.order=""
				elif trial:command("退出")
				elif model.winner>=0:command("完成")
				else:command("暂停")
	if not e is InputEventMouseButton or not e.pressed:return
	if e.button_index==MOUSE_BUTTON_LEFT:
		for btn in buttons:
			if btn[0].has_point(pointer):
				command(btn[1])
				return
		inspect=pick()
	elif e.button_index==MOUSE_BUTTON_RIGHT and ready():
		var t=pick()
		if t in model.targets(model.queue[0]):launch(t)

const HELP={"冲击":"仅打当前前排，城墙阻隔冲击","射箭":"可射将领及非投石兵团","回血":"恢复一名在场将领生命","瘟疫":"两次行动后各损失约 2% 兵力","火攻":"同排分摊杀伤","水击":"群体伤害，下次行动攻击降低","离间":"敌军下次行动攻击降低","雷击":"所有敌将分摊伤害"}
func summary(hits):
	var amount=0
	for v in hits.values():amount+=v
	if amount<0:return "恢复 %d HP"%-amount
	if not amount:return "影响 %d 队"%hits.size()
	return "%d 个目标  ·  合计 %d "%[hits.size(),amount]+("HP" if hits.keys()[0]>=15 else "人")

func describe(t):
	if paused:return "暂停中  ·  按 P 继续"
	if ready():
		var id=model.queue[0]
		if t in model.targets(id) and inspect!=t:
			if id>=15:return model.order+"   ·   右键确认   ·   "+summary(model.preview(id,model.order,t))
			if model.role(id) in [4,5]:
				var tag="绕后" if model.flank(id,t) else "骑战" if t%7 in [4,5] else "正面"
				var note="  ·  拦截 %.1f%%"%(100.*model.interception(id,t)) if model.flank(id,t) else ""
				if model.charge_strength(id,t)<model.count[id]:note+="  ·  阵面受限"
				return "%s %s  ·  兵种 %d%%%s  ·  预计杀伤 %d"%[tag,model.label(t),Battle.MATCH[model.role(id)][model.role(t)],note,model.damage(id,t)]
			return "右键攻击 %s   ·   预计%s %d"%[model.label(t),"破坏" if t==14 else "杀伤",model.damage(id,t)]
		if model.protected_gun(t) and id%7!=6:return "前军掩护中，仅投石兵可攻击"
		if id>=15 and t in [6,13] and model.order=="射箭":return "武将射箭不能攻击投石兵"
	if inspect>=15:
		var u=model.officers[inspect]
		return "%s   武%d 智%d   生命%d/%d   技力%d/%d   "%[u.title,u.war,u.wit,u.hp,u.max_hp,u.mp,u.max_mp]+model.passive_note(inspect)
	if inspect==14:return "城墙 %d  ·  步兵与投石兵可破墙，下马骑兵破墙效率七成"%model.wall
	if inspect>=0:return "%s %d  ·  速度 %d  ·  "%[model.label(inspect),model.count[inspect],Battle.SPEED[model.role(inspect)]]+TRAITS[model.role(inspect)]
	if ready() and model.queue[0]>=15:
		return HELP.get(model.order,"左键选择招式，右键确认金框目标")
	if ready() and model.queue[0] in [4,5]:
		if model.role(model.queue[0])<3:return "下马攻城 · 破墙效率七成，墙破自动上马"
		if t>=15:return "骑兵不能直接攻击将领"
		return "绕后可打弓兵  ·  敌骑越多，拦截越强  ·  集中冲锋受阵面限制"
	if ready() and t>=0 and model.side(t)==1:
		if t==14:return "步兵、下马骑兵与投石兵可以破墙"
		if model.wall and not model.attacker:return "城墙未破  ·  步兵请先攻击城墙"
		return "近战只能攻击当前最前排"
	return message

func draw_move(h):
	var a=model.last
	if not timer or a.target<0:return
	var t=1.-timer
	var src=point(a.id)
	var dst=point(a.target)
	if a.flank:
		var marker=field.screen(field.flank_path(a,.66))
		if t<.85:h.print_name(marker-Vector2(0,32),"骑兵拦截 %.1f%%"%(100.*a.blocked) if a.blocked>0 else "绕后突袭",18,h.gold,2)
	if a.id<14 and a.id%7 in [3,6] and t<.58:
		var flight=t/.58
		var center=src.lerp(dst,flight)-Vector2(0,110*sin(flight*PI))
		if a.id%7==6:
			h.draw_circle(center,10,h.ink)
			h.draw_arc(center,10,0,TAU,24,h.gold,2)
		else:
			for j in 9:
				var p=center+Vector2((j%3-1)*14,(floori(j/3.)-1)*12)
				h.draw_line(p,p-src.direction_to(dst)*23,h.gold,2)
	if a.skill=="射箭":
		for j in (3 if model.label(a.id)=="黄忠" else 1):
			var f=clampf((t-.16-.08*j)*2.,0.,1.)
			if f>0 and f<1:
				var p=src.lerp(dst,f)-Vector2(0,32+90*sin(f*PI))
				h.draw_line(p,p-src.direction_to(dst)*36,h.amber,3)
				h.draw_circle(p,3,h.white)
	if a.tick:h.print_name(src-Vector2(0,90),"瘟疫 −%d"%a.tick,17,Color("b5d983"),2)
	for x in a.hits:
		if not field.shown(x):continue
		var p=point(x)
		if a.skill:effect(h,p,a.skill,t)
		if t>.5 and a.hits[x]:
			var heal=a.hits[x]<0
			h.print_name(p-Vector2(0,62+t*36),("+" if heal else "−")+str(absi(a.hits[x])),23,Color("7ceab0") if heal else h.coral,3)

func effect(h,p,k,t):
	var alpha=sin(PI*t)
	if k=="雷击" and t>.23 and t<.76:
		var prev=p-Vector2(0,220)
		for i in 11:
			var end=p+Vector2(12*sin(i*44+floori(t*22)),i*20-200)
			h.draw_line(prev,end,Color(.43,.65,1.,.55),9,true)
			h.draw_line(prev,end,h.white,2,true)
			prev=end
	if k=="水击":
		for i in 8:
			var v=p+Vector2((t-.5)*150,i*6.-30.)
			h.draw_arc(v,36,-1.3,1.3,16,Color(.42,.84,1.,.8*alpha),5.,true)
	if k=="离间":
		for i in [-1,1]:
			var tip=p+Vector2(i*26,-25-22*t)
			h.draw_line(p,tip,h.amber,3)
			h.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(i*19,5),tip+Vector2(0,12)]),h.coral)
	if k in ["火攻","回血","瘟疫","冲击"]:
		var col={"火攻":Color("ff6028"),"回血":Color("6ef5bd"),"瘟疫":Color("92bd53"),"冲击":Color("ffce72")}[k]
		for i in 27:
			var f=fmod(i*.37+t*1.6,1.)
			var v=p+Vector2(sin(i*15.+t)*54,cos(i*7.)*22-f*57)
			var r=(1.-f)*(22 if k=="瘟疫" else 12 if k=="火攻" else 5)
			h.draw_circle(v,r,Color(col,alpha*(.32 if k=="瘟疫" else .81)))
			if k=="火攻":h.draw_circle(v,r*.55,Color(1.,.85,.29,alpha))
	if k in ["离间","瘟疫","水击"]:h.print_name(p+Vector2(0,22),k,17,h.gold,2)

func draw(h):
	var m=model
	var current=m.last.id if timer>0 else m.queue[0] if m.queue else -1
	var hover=pick()
	var valid=m.targets(current) if ready() else []
	var colors=[Colors.battle(m.spec.factions,0),Colors.battle(m.spec.factions,1)]
	h.plate(0,0,1440,101)
	for s in 2:
		var x=160 if s==m.attacker else 1280
		h.center(x,8,("我军" if s==0 else "敌军")+" · "+("攻" if s==m.attacker else "守")+"    "+str(m.total(s)),23,colors[s].lightened(.34))
		if m.commanders[s].size()>5 and not timer and not (trial and h.g.mobile.enabled):
			h.button(316 if s==m.attacker else 1010,4,116,"换将列 %d"%(field.pages[s]+1),"列/"+str(s),h.pale,true,36)
	h.center(720,8,"%s    ·    第 %d 回合"%[m.spec.arena,m.round_no],22,h.gold)
	h.text(32,56,"行动顺序",17,h.amber)
	for i in mini(14,m.queue.size()):
		var id=m.queue[i]
		var x=137+91*i
		h.box(x,49,85,37,colors[m.side(id)].darkened(.53),h.gold if not i else h.brass)
		h.center(x+42,56,("我" if m.side(id)==0 else "敌")+" "+m.label(id),15,h.gold if not i else h.white)
	for id in m.officers:
		var u=m.officers[id]
		if not u.hp or not field.shown(id):continue
		var p=point(id)
		var col=colors[u.side]
		var edge=h.gold if id==current or id in valid else col
		if id==current or id in valid or hover==id:h.draw_arc(p,35,0,TAU,48,edge,3,true)
		var pos=p-Vector2(61,74)
		h.box(pos.x,pos.y,122,32,col.darkened(.68),edge)
		h.center(p.x,pos.y+1,u.title+" "+str(u.hp),15,h.white)
		h.draw_rect(Rect2(pos.x+2,pos.y+22,118.*u.hp/u.max_hp,4),h.coral)
		if u.max_mp:h.draw_rect(Rect2(pos.x+2,pos.y+27,118.*u.mp/u.max_mp,3),Color("6bcbff"))
	for id in 15:
		var number=m.wall if id==14 else m.count[id]
		if not number:continue
		var p=point(id)
		var tint=colors[m.side(id)]
		var selected=id==current and timer<=0
		var active=id in valid
		var edge=h.gold if selected or active else tint
		if selected or hover==id or active:
			h.draw_arc(p,54,0,TAU,48,edge,4 if selected or hover==id else 1.5,true)
		var x=p.x-70
		var y=p.y-(125 if id==14 else 76)
		h.box(x,y,140,35,tint.darkened(.61),edge)
		h.center(p.x,y+3,m.label(id)+" "+str(number),21 if h.g.mobile.enabled else 17,h.gold if selected else h.white)
		var maximum=m.spec.gate_hp if id==14 else m.initial[id]
		h.draw_rect(Rect2(x+2,y+29,136.*number/maximum,4),tint)
		if m.protected_gun(id):
			h.center(p.x,y-23,"◆ 掩护",16,h.gold)
		var status=("瘟疫 " if id in m.sick else "")+("削弱" if id in m.weakened else "")
		if status:h.print_name(p+Vector2(0,28),status,16,h.amber,2)
		if id in m.guard and not m.protected_gun(id):
			h.box(x+48,y-25,45,24,h.ink,h.brass)
			h.center(x+70,y-24,"防御",15,h.amber)
		if selected:
			h.box(p.x-51,p.y+33,102,28,h.ink,h.gold)
			h.center(p.x,p.y+36,"当前行动",16,h.gold)
	draw_move(h)
	if h.g.mobile.enabled:
		h.g.mobile.battle(h,self,current)
		return
	h.plate(0,646,1440,164)
	h.title(28,661,("我军  " if m.side(current)==0 else "敌军  ")+m.label(current) if current>=0 else "战斗结束",25)
	h.text(224,667,describe(hover),18,h.gold,685)
	if current>=15:
		var u=m.officers[current]
		h.portrait(u.title,26,699,44)
		h.text(78,708,"HP %d   MP %d"%[u.hp,u.mp],16,h.amber)
		for i in u.skills.size():
			var k=u.skills[i]
			var label=k+(" %d"%Battle.COST[k] if Battle.COST[k] else "")
			h.button(242+i*122,700,115,label,"技/"+k,h.jade if m.order==k else h.pale,ready() and not m.options(current,k).is_empty(),40)
		if ready():h.text(744,707,"右键释放",16,h.gold)
	elif h.g.Profile.lite:h.text(28,707,"点按查看  ·  长按或右键攻击金框目标  ·  空格防御",16,h.mist)
	else:h.text(28,707,"左键查看  ·  右键攻击金框目标  ·  空格防御  ·  P 暂停  ·  Esc 取消",16,h.mist)
	if timer:h.button(758,700,144,"跳过  Enter","跳过",h.pale,true,40)
	if trial:
		for i in 4:h.button(28+i*111,748,104,TRIALS[i],"演/"+str(i),h.jade,true,40)
		h.text(496,755,"演武不影响战役",16,h.muted)
	else:h.text(28,754,"军阵回合按实战结算，托管不享受自动必胜。",16,h.muted)
	if m.winner>=0 and timer<=0:
		h.box(484,282,472,194)
		h.center(720,304,"胜利" if m.winner==0 else "战败",31,h.gold)
		h.center(720,357,m.reason,20)
		h.center(720,407,"我方余兵 %d    敌方余兵 %d"%[m.total(0),m.total(1)],19,h.amber)
		h.button(1180,700,216,"退出演武" if trial else "查看战报","完成",h.jade,true,55)
	elif confirm:
		h.center(1100,677,"确认撤退？本场将判负并结算战损。",17,h.coral)
		h.button(940,725,200,"确认撤退","确认撤军",h.red)
		h.button(1160,725,200,"取消","取消撤军")
	else:
		h.button(930,672,148,"防御  空格","防御",h.jade,ready(),48)
		h.button(1088,672,148,"恢复手动" if auto_play else "交给 AI","托管",h.jade,true,48)
		h.button(1246,672,148,"速度 ×%d"%pace,"倍速",h.pale,true,48)
		h.button(930,738,148,"继续  P" if paused else "暂停  P","暂停",h.jade,true,46)
		if trial:h.button(1088,738,306,"退出演武","退出",h.pale,true,46)
		elif not m.attacker:h.button(1088,738,306,"撤退","撤军",h.pale,ready(),46)
		else:h.center(1241,749,"守军不能撤退",17,h.muted)

func add_sample(sample):
	if sample.siege:
		sample.groups[int(sample.defending)].mix=[450,950,850,900,600,350,300]
	samples.append(sample)
