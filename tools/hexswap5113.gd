extends SceneTree
# godot --headless --main-pack build/SanGuo-M5.11.3.exe -s <absolute path to this file>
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
	var z=b.at(5,4)
	var u=b.units[4]
	var v=b.units[1]
	var h=b.units[15]
	var j=b.units[16]
	var foe=b.units[9]
	u.p=a
	v.p=z
	b.land[a]="平原"
	b.land[z]="丘陵"
	h.p=a
	j.p=z
	b.bind_at(h)
	b.bind_at(j)
	b.hold(h,false)
	click(ui,a,MOUSE_BUTTON_LEFT)
	check(ui.selected==4 and z not in ui.area,"左键选中部队，友军格不进入普通寻路")
	check("本队 3 点，友军 1 点" in ui.display_state(u,z,true).hint,"换位预览按各自目的地计费")
	v.mp=0
	var snap=b.units.duplicate(true)
	click(ui,z,MOUSE_BUTTON_RIGHT)
	check(snap==b.units and "需 1 点" in b.note,"友军行动力耗尽时整单拒绝")
	v.mp=2
	u.mp=2
	check(not b.move(u,z) and u.p==a and v.p==z and v.mp==2,"骑兵行动力不够进入丘陵")
	u.mp=5
	v.done=true
	check(not b.move(u,z),"待命部队不能换位")
	v.done=false
	b.forts[z]=100
	check(not b.move(u,z),"不能绕过未破城防")
	b.forts.clear()
	b.land[z]="山峰"
	check(not b.move(u,z),"不能换入山峰")
	b.land[z]="丘陵"
	check(not b.move(u,b.units[5].p),"不能远距离换位")
	check(b.swap_plan(h,z).is_empty(),"武将不能独立换位")
	click(ui,z,MOUSE_BUTTON_RIGHT)
	check(u.p==z and v.p==a and u.mp==2 and v.mp==1 and u.moved and v.moved and ui.selected==4,"青绿沙盘右键换位并保持原选中")
	check(h.p==z and j.p==a and h.done and h.mp==0 and j.mp==4 and b.companion(u)==15 and b.companion(v)==16,"双将随行且不恢复已用行动")
	check(b.aura(u)==h.aura and b.aura(v)==j.aura,"武将增益仍随原部队")
	check(ui.scene.cells==[a,z] and ui.scene.partner==1 and ui.scene.partner_escort==16,"动画双向路径")
	ui.advance(ui.timer*.5,Vector2.ZERO)
	var s=ui.scene.stage
	check(s.bodies[4][0].position.distance_to(s.bodies[1][0].position)>2.,"中点两队分开让行")
	ui.command("战场换肤")
	check(ui.themes.current=="ink" and ui.scene.active() and ui.selected==4,"动画中切换千里江山")
	ui.advance(1.,Vector2.ZERO)
	check(ui.scene.partner==1 and ui.scene.stage.bodies[1][0].position.is_equal_approx(ui.scene.stage.terrain.place(a)),"动画结束另一队准确落位")
	b.land[z]="平原"
	click(ui,a,MOUSE_BUTTON_RIGHT)
	check(u.p==a and v.p==z and v.mp==0 and u.mp==1 and not v.done,"千里江山右键换回，行动耗尽仍保留攻击")
	ui.advance(1.,Vector2.ZERO)
	foe.p=z+Vector2i.RIGHT
	check(b.target(v,foe.p)=="攻击" and not b.move(v,foe.p),"相邻敌军仍为攻击目标")
	b.begin()
	check(b.move(u,z) and u.mp==0 and v.mp==1,"进入敌枪兵控制区只停下对应部队")
	foe.p=b.at(10,5)
	b.begin()
	b.land[a]="浅河"
	check(b.move(u,a) and u.mp==0 and v.mp==1,"浅河到达即停")
	b.begin()
	b.land[a]="平原"
	var cat=b.units[6]
	cat.p=z+Vector2i.RIGHT
	foe.p=z+Vector2i.RIGHT*2
	check(b.move(v,cat.p) and cat.moved and b.target(cat,foe.p)=="","被动换位也算移动，投石车不能开火")
	var open=a+Vector2i.LEFT
	b.land[open]="平原"
	check(b.move(u,open) and u.p==open and h.p==open,"原有普通行军和随军")
	b.finish()
	check(not b.move(u,a),"非本方阶段禁行")
	ui.command("托管")
	for tick in 2000:
		if b.winner>=0:break
		ui.advance(2.,Vector2.ZERO)
	check(b.winner>=0,"换位后托管可完成战斗")
	print("SWAP checks=",checks," failures=",failures)
	g.free()
	quit(1 if failures else 0)
