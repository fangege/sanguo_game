extends SceneTree
# godot --headless --main-pack build/SanGuo-M5.12.3.exe -s <absolute path to this file>
var checks=0
var failures=0

func _initialize():
	call_deferred("run")

func check(value,label):
	checks+=1
	if not value:
		failures+=1
		push_error(label)
	else:print("PASS ",label)

func click(ui,p,key):
	var e=InputEventMouseButton.new()
	e.button_index=key
	e.pressed=true
	e.position=ui.point(p)
	ui.input(e,[])

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.battles.themes.choose("jade")
	g.begin("wu","228")
	g.panel="选国"
	check(g.battles.open(g,"hex",1),"打开六角演武")
	var ui=g.rts
	var b=ui.b
	var u=b.units[15]
	var enemy=b.units[18]
	var shield=b.units[8]
	var v=b.units[7]
	var a=b.at(5,4)
	var z=b.at(7,4)
	var mid=b.at(6,4)
	u.p=a
	enemy.p=z
	var old_spirit=b.morale(1)
	check(b.morale(0)==Vector2i(12,10) and old_spirit==Vector2i(12,10),"独立站位也叠加全军士气")
	check(b.units[16].spirit.x>b.units[17].spirit.x and b.units[17].spirit.y>b.units[16].spirit.y,"张飞偏攻，诸葛亮偏防")
	ui.select(15)
	var e=InputEventKey.new()
	e.keycode=KEY_E
	e.pressed=true
	ui.input(e,[])
	check(u.skill=="斩将" and b.target(u,z)=="斩将","E 选择斩将，两格过桥")
	check(b.preview(u,v.p).is_empty() and b.preview(u,b.units[16].p).is_empty(),"不可攻击纯兵种或友将")
	enemy.war=75
	u.war=50
	check(b.cover(enemy)==0 and b.preview(u,z)[1]==43 and b.preview(u,z)[2]==0,"落单只计自身防御，无反击")
	u.war=100
	check(b.preview(u,z)[1]==71,"武力影响斩将伤害")
	b.land[mid]="山峰"
	check(not b.attack(u,z) and not u.done,"山峰阻挡")
	b.land[mid]="浅河"
	check(not b.attack(u,z),"浅河阻挡")
	b.land[mid]="桥梁"
	v.p=mid
	check(not b.attack(u,z),"不可冲过前排")
	v.p=b.at(10,3)
	b.forts[z]=100
	check(not b.attack(u,z),"工事未破不能直击")
	b.forts.clear()
	click(ui,mid,MOUSE_BUTTON_RIGHT)
	check(u.p==a and not u.done,"斩将模式点空格不误移动")
	enemy.p=b.at(8,4)
	check(b.preview(u,enemy.p)[0]=="斩将","三格且行动力足够可斩将")
	enemy.p=z
	shield.p=z
	b.bind_at(enemy)
	var full=b.preview(u,z)[1]
	check(full==26 and b.cover(enemy)==64,"900 盾兵减伤 64%")
	b.army.count[8]=300
	var reduced=b.preview(u,z)[1]
	check(reduced==45 and reduced>full,"残兵掩护变弱")
	shield.p=b.at(10,4)
	v.p=z
	b.bind_at(enemy)
	check(b.preview(u,z)[1]==52 and b.preview(u,z)[1]>reduced,"同为 300 人，民兵掩护弱于盾兵")
	v.p=b.at(10,3)
	shield.p=z
	b.bind_at(enemy)
	b.army.count[8]=900
	check(b.morale(1)==old_spirit,"同格不重复加全军士气")
	var panel=ui.display_state(u,z,true)
	check("64%" in panel.label and "26" in panel.hint and "12" in panel.risk,"预览生命、掩护与伤害")
	var army=b.army.count.duplicate()
	click(ui,z,MOUSE_BUTTON_RIGHT)
	check(enemy.hp==74 and u.hp==88 and army==b.army.count and u.done and u.p==a,"直击武将不扣士兵，回到原格并结束行动")
	check(ui.scene.action=="斩将" and ui.scene.before[18].hp==100,"动画保留命中前快照")
	ui.advance(.48,Vector2.ZERO)
	ui.command("战场换肤")
	ui.advance(1.5,Vector2.ZERO)
	check(enemy.hp==74 and u.hp==88 and ui.themes.current=="ink","换肤不重算战损")
	check(not b.attack(u,z),"不能重复发动")
	b.begin()
	check(enemy.hp==74 and u.hp==88 and u.skill=="","跨轮保留生命，技能复位")
	ui.select(17)
	ui.command("斩将")
	ui.command("将技")
	check(b.units[17].skill=="火攻","军师 Q 仍可切换计策")
	ui.select(15)
	ui.command("斩将")
	ui.command("斩将")
	check(u.skill=="" and b.preview(u,z)[0]=="攻击","取消斩将恢复普通攻击部队")
	var own=b.units[1]
	var opponent=b.units[9]
	var atk=b.damage(opponent,own)
	var def=b.damage(own,opponent)
	enemy.hp=20
	ui.command("斩将")
	click(ui,z,MOUSE_BUTTON_RIGHT)
	check(not b.units.has(18) and b.units.has(8) and b.aura(shield)==0 and b.command_bonus(shield)==0,"消灭武将不消灭宿主，同格增益立即清除")
	check(b.morale(1)==old_spirit-enemy.spirit and b.morale(0)==Vector2i(12,10),"只移除被斩武将的士气")
	check(b.damage(opponent,own)<atk and b.damage(own,opponent)>def,"远处友军攻击和防御随士气降低")
	ui.advance(2.,Vector2.ZERO)
	ui.command("托管")
	for i in 1800:
		if b.winner>=0:break
		ui.advance(2.,Vector2.ZERO)
	check(b.winner>=0 and b.result().mode=="hex","托管收尾与结算")
	var next=ui.Board.new(b.spec)
	check(next.units[18].hp==100 and next.morale(1)==old_spirit,"新战斗重建生命和士气")
	var h=next.units[15]
	h.p=a
	next.units[18].p=z
	check(next.attack(h,z) and next.units[18].hp==80,"普通攻击不再直接移除落单武将")
	next.begin()
	next.units[18].hp=1
	next.brain.step(next)
	check(not next.units.has(18),"托管可击败低生命落单武将")
	ui.start(ui.samples[0],Vector2.ZERO)
	b=ui.b
	b.units[15].p=a
	b.units[18].p=z
	b.units[8].p=z
	b.bind_at(b.units[18])
	b.units[18].hp=10
	ui.command("托管")
	ui.advance(.1,Vector2.ZERO)
	check(18 not in b.units and ui.scene.action=="斩将" and ui.scene.before[15].skill=="","托管斩将动画与实际技能一致")
	for trial in [2,3,4]:
		var spec=ui.samples[trial-1]
		var field=ui.Board.new(spec)
		var expected=Vector2i(10,12) if trial==2 else Vector2i(12,10) # 黄忠代替张飞参加援军演武
		check(field.morale(0)==expected and field.morale(1)==old_spirit,"援军、攻守方不额外叠加士气 %d"%trial)
		var off=field.units[18]
		var guard=field.units[8]
		off.p=guard.p
		field.bind_at(off)
		field.hurt(guard.id,field.army.count[guard.id])
		check(field.cover(off)==0 and field.morale(1)==old_spirit,"掩护部队覆灭只取消掩护 %d"%trial)
		for i in 1800:
			if field.winner>=0:break
			field.brain.step(field)
		check(field.winner>=0 and field.result().mode=="hex","双方托管有结算 %d"%trial)
	print("DUEL checks=",checks," failures=",failures)
	g.free()
	quit(1 if failures else 0)
