extends SceneTree
# godot --headless --main-pack build/SanGuo-M5.12.4.exe -s <absolute path to this file>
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
	g.begin("dong","190")
	g.panel="选国"
	check(g.battles.open(g,"hex",1),"打开六角演武")
	var ui=g.rts
	var b=ui.b
	var a=b.at(4,4)
	var z=b.at(9,4)
	var other=b.units[15]
	other.p=a
	b.units[18].p=z
	ui.select(15)
	ui.command("射将")
	check(other.skill=="" and not ui.display_state(other,z,true).archer,"赵云无射将按钮，快捷键无效")
	other.skill="射将"
	check(not b.attack(other,z) and not other.done,"结算层拒绝非射手")
	check(not b.can_snipe(b.units[3]),"弓兵不能发动武将技")
	for title in ["黄忠","太史慈","吕布","庞德","董卓","韩当"]:
		other.title=title
		check(title in g.sim.heroes and b.preview(other,z)[0]=="射将",title+"在武将库且可射将")
	ui.command("援军")
	b=ui.b
	var u=b.units[16]
	var v=b.units[18]
	check(u.title=="黄忠" and ui.samples[0].names[0][1]=="张飞","仅援军演武更换黄忠")
	u.p=a
	v.p=z
	ui.select(16)
	var key=InputEventKey.new()
	key.keycode=KEY_R
	key.pressed=true
	ui.input(key,[])
	check(u.skill=="射将" and ui.area[z]==5,"按 R 选射将，跨桥五格")
	var lone=b.preview(u,z)
	ui.input(key,[])
	check(u.skill=="" and not b.preview(u,z),"取消后仍为两格普攻")
	ui.command("斩将")
	var route=ui.area.duplicate()
	var solo=b.preview(u,z)
	ui.command("射将")
	check(lone==["射将",floori(solo[1]*.65),0] and ui.area==route,"孤将受伤按斩将六成五，范围一致")
	check(not b.preview(u,b.units[15].p) and not b.preview(u,a),"不能射队友或自己")
	u.mp=4
	check(not b.attack(u,z) and not u.done,"剩余四点不足")
	u.mp=0
	check(not b.attack(u,z),"无行动点不可射将")
	u.mp=5
	for tile in ["主城","军营","碉堡","山峰","山地"]:
		var m=b.at(6,4)
		var ground=b.land[m]
		b.land[m]=tile
		check(not b.preview(u,z),tile+"阻隔或耗尽行动点")
		b.land[m]=ground
	b.forts[z]=0
	check(not b.preview(u,z),"已破据点中的武将仍不可射")
	b.forts.erase(z)
	click(ui,b.at(5,4),MOUSE_BUTTON_RIGHT)
	check(u.p==a and not u.done and u.mp==5,"误点空地不移动、不消耗")
	var t=b.units[8]
	t.p=z
	check(not b.preview(u,b.units[7].p),"不能选择无将部队")
	b.bind_at(v)
	b.units[4].p=a
	b.bind_at(u)
	u.hp=1
	ui.command("斩将")
	var charge=b.preview(u,z)
	ui.command("射将")
	var shot=b.preview(u,z)
	check(charge[2]==1 and shot[2]==0 and shot[1]==floori(charge[1]*.65) and shot[1]<lone[1],"同格护卫减伤，射手免反击")
	t.guard=true
	check(b.preview(u,z)[1]<shot[1],"驻防进一步减伤")
	t.guard=false
	var state=ui.display_state(u,z,true)
	check(state.archer and str(shot[1]) in state.hint and "不受反击" in state.risk and not state.lethal,"伤害预览与无反击提示")
	ui.advance(.1,Vector2.ZERO)
	var origin=ui.scene.stage.bodies[16][0].position
	var counts=b.army.count.duplicate()
	click(ui,z,MOUSE_BUTTON_RIGHT)
	check(u.hp==1 and v.hp==100-shot[1] and b.army.count==counts and u.done,"只伤敌将且本轮结束")
	check(ui.scene.action=="射将" and b.charge_path.is_empty() and not ui.ready(),"射击期间锁定操作，无冲锋路径")
	ui.advance(ui.scene.duration*.38,Vector2.ZERO)
	check(ui.scene.stage.shots[1].visible and not ui.scene.stage.shots[2].visible,"单箭在飞行")
	check(origin.is_equal_approx(ui.scene.stage.bodies[16][0].position),"随军射手模型停留在原位")
	ui.command("战场换肤")
	check(ui.scene.stage.shots[1].visible and ui.themes.current=="ink","飞行中切换千里江山")
	ui.advance(1.,Vector2.ZERO)
	check(u.p==a and u.bound==4 and u.hp==1 and v.hp==100-shot[1] and ui.ready(),"不脱离原部队，换肤不重复结算")
	check(not b.attack(u,z),"不能二次出手")
	b.begin()
	check(u.skill=="","新一轮复位")
	b.units[15].done=true
	v.hp=1
	var morale=b.morale(1)
	b.brain.step(b)
	check(u.skill=="射将" and u.hp==1 and u.done and not b.units.has(18),"托管选择射将，避开致命反击")
	check(b.units.has(8) and b.aura(t)==0 and b.morale(1)==morale-v.spirit,"退场仅移除目标增益")
	for side in 2:
		var field=ui.Board.new(ui.samples[0])
		if side:field.finish()
		var shooter=field.units[15+3*side]
		var enemy=field.units[18-3*side]
		shooter.title="太史慈" if side==0 else "吕布"
		shooter.p=a
		enemy.p=z
		var middle=field.at(5,4)
		check(field.move(shooter,middle) and shooter.mp==4,"先走一格后剩四点 %d"%side)
		shooter.skill="射将"
		enemy.p=field.at(10,4)
		check(not field.attack(shooter,enemy.p),"移动后五格目标不可射 %d"%side)
		enemy.p=z
		check(field.attack(shooter,z) and shooter.p==middle and enemy.hp<100 and shooter.hp==100,"移动后四格可射且留在新格 %d"%side)
	print("ARCHER checks=",checks," failures=",failures)
	g.free()
	quit(1 if failures else 0)
