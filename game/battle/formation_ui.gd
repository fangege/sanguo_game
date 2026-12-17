extends RefCounted
const Battle=preload("res://game/battle/formation.gd")
const Field=preload("res://game/battle/formation_field.gd")
const Colors=preload("res://game/shared/insignia.gd")
const TRAITS=["人多价廉，能够破门","抵御六成弓箭伤害","对骑兵伤害提高80%","可射击任一敌军方阵","首轮伤害提高50%","对民兵和盾兵伤害提高40%","可轰击全场，擅长破门"]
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
var hero_info=""
var confirm=false

func start(request,mouse):
	trial=request.practice
	pointer=mouse
	model=Battle.new(request,randi_range(0,1))
	field.arrange(model)
	message="左键查看详情，右键攻击金框目标。空格防御。"
	timer=0.
	inspect=-1
	hero_info=""
	confirm=false
	auto_play=false
	paused=false

func ready():
	return model.winner<0 and not confirm and not paused and timer<=0 and not auto_play and model.queue[0]<7

func launch(target):
	if not model.act(target):return
	inspect=-1
	hero_info=""
	var a=model.last
	message=("我军 " if a.id<7 else "敌军 ")+model.label(a.id)
	if target<0:message+="  ·  防御至下次行动"
	elif target==14:message+="  ·  破坏城门 %d"%a.hit+("  ·  城门已破" if not model.gate else "")
	else:message+="  →  %s  击退 %d 人"%[model.label(target),a.hit]
	timer=1.

func advance(dt,_edge):
	if paused or confirm:return
	if timer>0:
		timer=maxf(0.,timer-dt*pace*(4. if model.last.target<0 else 1.6))
		field.play(model.last,1.-timer)
		if not timer:field.refresh()
		return
	if model.winner>=0:return
	var id=model.queue[0]
	if auto_play or id>=7 or not model.targets(id):launch(model.choose())

func point(id):
	return field.screen(field.spots[id])
func pick():
	if model.gate>0 and Rect2(646,275,148,176).has_point(pointer):return 14
	for id in 14:
		if model.count[id] and Rect2(point(id)-Vector2(74,74),Vector2(148,121)).has_point(pointer):return id
	return -1

func general_at():
	for s in 2:
		var x=57 if s==model.attacker else 1383
		for i in mini(4,model.names[s].size()):
			if Rect2(x-46,146+i*125,92,113).has_point(pointer):return model.names[s][i]
	return ""

func command(key):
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
			KEY_ESCAPE:
				if hero_info or inspect>=0 or confirm:
					hero_info=""
					inspect=-1
					confirm=false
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
		hero_info=general_at()
	elif e.button_index==MOUSE_BUTTON_RIGHT and ready():
		var t=pick()
		if t in model.targets(model.queue[0]):launch(t)

func describe(t):
	if paused:return "暂停中  ·  按 P 继续"
	if ready() and inspect!=t and t in model.targets(model.queue[0]):
		return "右键攻击 %s   ·   预计%s %d"%[model.label(t),"破坏" if t==14 else "杀伤",model.damage(model.queue[0],t)]
	if hero_info:return hero_info+"  ·  "+Battle.PASSIVE.get(hero_info,"随队战力已计入")
	if inspect>=0:
		if inspect==14:return "城门 %d  ·  步兵与投石兵可破门，骑兵与弓兵无效"%model.gate
		return "%s %d  ·  速度 %d  ·  "%[model.label(inspect),model.count[inspect],Battle.SPEED[inspect%7]]+TRAITS[inspect%7]
	if not ready():return message
	if t>=0 and model.side(t)==1:
		if t==14:return "只有步兵和投石兵可以破门"
		if model.gate and not model.attacker:return "城门未破  ·  步兵请先攻击城门"
		return "近战只能攻击当前最前排"
	return message

func draw_move(h):
	var a=model.last
	if not timer or a.target<0:return
	var t=1.-timer
	var src=point(a.id)
	var dst=point(a.target)
	if a.id%7 in [3,6] and t<.58:
		var flight=t/.58
		var center=src.lerp(dst,flight)-Vector2(0,110*sin(flight*PI))
		if a.id%7==6:
			h.draw_circle(center,10,h.ink)
			h.draw_arc(center,10,0,TAU,24,h.gold,2)
		else:
			for j in 9:
				var p=center+Vector2((j%3-1)*14,(floori(j/3.)-1)*12)
				h.draw_line(p,p-src.direction_to(dst)*23,h.gold,2)
	if t>.48:
		h.print_name(dst-Vector2(0,65+t*38),"−%d"%a.hit,26,h.coral,3)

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
		for i in mini(4,m.names[s].size()):
			var n=m.names[s][i]
			var gx=57 if s==m.attacker else 1383
			var y=146+i*125
			h.box(gx-44,y,88,109,h.ink,colors[s])
			h.portrait(n,gx-34,y+6,68)
			h.center(gx,y+79,n,16,h.gold)
	h.center(720,8,"%s    ·    第 %d 回合"%[m.spec.arena,m.round_no],22,h.gold)
	h.text(32,56,"行动顺序",17,h.amber)
	for i in m.queue.size():
		var id=m.queue[i]
		var x=137+91*i
		h.box(x,49,85,37,colors[m.side(id)].darkened(.53),h.gold if not i else h.brass)
		h.center(x+42,56,("我" if id<7 else "敌")+" "+m.label(id),15,h.gold if not i else h.white)
	for id in 15:
		var number=m.gate if id==14 else m.count[id]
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
		h.center(p.x,y+3,m.label(id)+" "+str(number),17,h.gold if selected else h.white)
		var maximum=m.spec.gate_hp if id==14 else m.initial[id]
		h.draw_rect(Rect2(x+2,y+29,136.*number/maximum,4),tint)
		if id in m.guard:
			h.box(x+48,y-25,45,24,h.ink,h.brass)
			h.center(x+70,y-24,"防御",15,h.amber)
		if selected:
			h.box(p.x-51,p.y+33,102,28,h.ink,h.gold)
			h.center(p.x,p.y+36,"当前行动",16,h.gold)
	draw_move(h)
	h.plate(0,646,1440,164)
	h.title(28,661,("我军  " if current<7 else "敌军  ")+m.label(current) if current>=0 else "战斗结束",25)
	h.text(224,667,describe(hover),18,h.gold,685)
	h.text(28,707,"左键查看  ·  右键攻击金框目标  ·  空格防御  ·  P 暂停  ·  Esc 关闭详情",16,h.mist)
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
