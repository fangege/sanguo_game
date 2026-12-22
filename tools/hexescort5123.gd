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
	var a=b.at(4,4)
	var z=b.at(9,4)
	var u=b.units[15]
	var v=b.units[18]
	var t=b.units[8]
	var horse=b.units[4]
	u.p=a
	v.p=z
	u.war=97
	v.war=75
	u.skill="斩将"
	var lone=b.preview(u,z)
	check(lone==["斩将",70,0],"独立武将按自身防御承伤，无护卫反击")
	check(b.duel_defense(v)==40,"武力与全军防御士气共同提供抗伤")
	v.war=100
	check(b.preview(u,z)[1]<lone[1],"武力越高，斩将承伤越低")
	v.war=75
	var spirit=v.spirit
	v.spirit=Vector2i(4,0)
	check(b.preview(u,z)[1]>lone[1],"防御士气下降时承伤上升")
	v.spirit=spirit
	t.p=z+Vector2i.RIGHT
	check(b.preview(u,z)==lone,"邻格军队不反击")
	t.p=z
	b.bind_at(v)
	var row=b.preview(u,z)
	check(row==["斩将",25,12],"900 盾兵掩护，敌将损失 25，我将损失 12")
	horse.p=a
	b.bind_at(u)
	check(b.preview(u,z)==row,"冲出时原部队不代替武将受伤")
	b.army.count[8]=300
	var thin=b.preview(u,z)
	check(thin[1]>row[1] and thin[2]<row[2],"兵力减少同时削弱掩护与反击")
	b.army.count[8]=1
	check(b.preview(u,z)[2]==1,"残存一人仍有最低反击")
	b.army.count[8]=900
	t.guard=true
	check(b.preview(u,z)[1]<row[1] and b.preview(u,z)[2]>row[2],"驻防提高掩护效果和反击伤害")
	t.guard=false
	t.weak=true
	check(b.preview(u,z)[2]<row[2],"离间削弱反击")
	t.weak=false
	var land=b.land[z]
	for ground in ["树林","丘陵"]:
		b.land[z]=ground
		check(b.duel_damage(u,v)<row[1],ground+"减伤")
	b.land[z]=land
	var old=b.units[9].p
	t.p=b.at(10,4)
	b.units[9].p=z
	b.bind_at(v)
	check(b.escort_hit(u,v)>row[2],"600 枪兵对单骑的还击强于 900 盾兵")
	b.units[9].p=old
	t.p=z
	b.bind_at(v)
	u.war=20
	check(b.escort_hit(u,v)>row[2],"冲锋者武力越低，承受的护卫伤害越高")
	u.war=97
	var soldiers=b.army.count.duplicate()
	ui.select(15)
	var panel=ui.display_state(u,z,true)
	check("防御 40" in panel.label and "25" in panel.hint and "12" in panel.risk and not panel.lethal,"预览双方伤害与防御")
	click(ui,z,MOUSE_BUTTON_RIGHT)
	check(u.hp==88 and v.hp==75 and soldiers==b.army.count,"正常冲锋按预览扣血，不扣双方兵力")
	ui.advance(.8,Vector2.ZERO)
	ui.command("战场换肤")
	ui.advance(2.,Vector2.ZERO)
	check(u.hp==88 and v.hp==75 and u.p==a and b.companion(horse)==15,"回程与切换主题不重复扣血，随军不变")
	b.begin()
	ui.select(15)
	ui.command("斩将")
	u.hp=8
	var risk=ui.display_state(u,z,true)
	check(risk.lethal and "我将败退" in risk.risk and "8" in risk.risk,"致命反击预警和伤害上限")
	var own=b.morale(0)
	var foe=b.morale(1)
	click(ui,z,MOUSE_BUTTON_RIGHT)
	check(not b.units.has(15) and b.units.has(18) and v.hp==50,"反击可击败冲锋武将，命中仍然有效")
	check(b.aura(horse)==0 and b.morale(0)==own-u.spirit and b.morale(1)==foe,"攻击方失去同格激励和个人士气，敌方不变")
	check(ui.scene.action=="斩将" and ui.scene.before[15].hp==8 and ui.selected==-1,"败退不丢失冲锋快照")
	ui.advance(.5,Vector2.ZERO)
	ui.command("战场换肤")
	check(ui.scene.stage.bodies[15]!=null and ui.scene.stage.bodies[15][0].visible,"致命反击前换肤仍显示冲锋武将")
	check(ui.scene.position(ui.scene.before[15]).is_finite(),"致命反击前的武将投影有效")
	ui.advance(1.6,Vector2.ZERO)
	check(not ui.scene.stage.bodies[15][0].visible and ui.ready(),"冲锋武将败退后不回场，恢复操作")
	for side in 2:
		var f=ui.Board.new(ui.samples[0])
		if side:f.finish()
		var hero=f.units[15+3*side]
		var target=f.units[18-3*side]
		var guard=f.units[8-7*side]
		hero.p=a
		target.p=z
		guard.p=z
		f.bind_at(target)
		hero.skill="斩将"
		target.hp=1
		hero.hp=1
		var before_a=f.morale(side)
		var before_b=f.morale(1-side)
		check(f.attack(hero,z) and hero.hp==0 and target.hp==0,"同时败退 %d"%side)
		check(not f.units.has(hero.id) and not f.units.has(target.id) and f.units.has(guard.id),"护卫存活 %d"%side)
		check(f.morale(side)==before_a-hero.spirit and f.morale(1-side)==before_b-target.spirit,"双方士气各扣一次 %d"%side)
	var field=ui.Board.new(ui.samples[0])
	field.units[15].p=a
	field.units[15].hp=1
	field.units[18].p=z
	field.units[18].hp=5
	field.units[8].p=z
	field.bind_at(field.units[18])
	field.brain.step(field)
	check(field.units.has(15) and field.units.has(18),"托管避开必败反击")
	field.hurt(8,field.army.count[8])
	check(field.escort_hit(field.units[15],field.units[18])==0,"护卫覆灭后不再反击")
	print("ESCORT checks=",checks," failures=",failures)
	g.free()
	quit(1 if failures else 0)
