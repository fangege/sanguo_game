extends SceneTree
# godot --headless --main-pack build/SanGuo-M5.12.2.exe -s <absolute path to this file>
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
	var start=b.at(4,4)
	var end=b.at(9,4)
	var mid=b.at(6,4)
	var step1=b.at(5,4)
	var shield=b.units[8]
	var horse=b.units[4]
	var spear=b.units[9]
	u.p=start
	enemy.p=end
	shield.p=end
	horse.p=start
	b.bind_at(enemy)
	b.bind_at(u)
	ui.select(15)
	check(b.preview(u,end).is_empty(),"普攻仍限两格")
	ui.command("斩将")
	check(ui.area.get(end)==5 and b.target(u,end)=="斩将","满行动力沿桥五格可达随军武将")
	check("路耗 5" in ui.display_state(u,end,true).label,"悬停提示预计点数")
	ui.command("斩将")
	check(end not in ui.area,"取消技能恢复移动范围")
	ui.command("斩将")
	var initial_hp=enemy.hp
	click(ui,end,MOUSE_BUTTON_RIGHT)
	var sc=ui.scene
	var full=sc.duration
	check(sc.action=="斩将" and sc.cells==[start,step1,mid,b.at(7,4),b.at(8,4),end],"动画使用完整五格路径")
	check(u.done and u.p==start and u.mp==0 and b.companion(horse)==15 and horse.p==start,"原格与绑定不变，本轮行动结束")
	ui.advance(full*.25,Vector2.ZERO)
	var going=sc.stage.bodies[15][0].position
	check(going.distance_to(sc.stage.terrain.place(start))>5. and not ui.ready(),"冲出原格且不可打断")
	ui.advance(full*.25,Vector2.ZERO)
	check(sc.stage.bodies[15][0].position.distance_to(sc.stage.terrain.place(end))<4.,"冲到敌将身旁")
	ui.command("战场换肤")
	ui.advance(full*.25,Vector2.ZERO)
	check(sc.stage.bodies[15][0].position.distance_to(going)<.01,"换肤后原路折返")
	ui.advance(full*.26,Vector2.ZERO)
	# A bound rider stands beside the formation, not at the tile centre's height.
	var resting=sc.stage.terrain.place(start)+Vector3(1.38,0,-1.52)
	resting.y=sc.stage.terrain.contact_height(resting.x,resting.z)
	check(sc.stage.bodies[15][0].position.distance_to(resting)<.01 and ui.ready(),"返回原队的武将站位并恢复操作")
	check(enemy.hp==initial_hp-b.duel_damage(u,enemy) and shield.p==end,"往返伤害只结算一次")
	b.begin()
	u.skill="斩将"
	u.mp=4
	check(not b.attack(u,end) and not u.done and u.mp==4,"少一点也不可冲锋")
	u.mp=5
	b.land[end]="丘陵"
	check(not b.attack(u,end),"目标丘陵费用也计入路线")
	b.land[end]="平原"
	b.land[mid]="浅河"
	check(not b.attack(u,end),"不可穿过浅河")
	b.land[mid]="桥梁"
	spear.p=b.at(7,3)
	check(not b.attack(u,end),"沿途敌枪兵拦截生效")
	spear.p=b.at(10,5)
	for label in ["主城","城市","碉堡","军营"]:
		b.land[mid]=label
		check(not b.attack(u,end),label+"不能穿过")
		b.land[mid]="桥梁"
		b.land[end]=label
		check(not b.attack(u,end),label+"不能选中")
		b.land[end]="平原"
	b.forts[end]=0
	check(not b.attack(u,end),"工事已破仍不可斩将")
	b.forts.clear()
	enemy.p=step1
	b.bind_at(enemy)
	u.mp=0
	check(not b.attack(u,step1),"零行动力不能攻击邻格")
	u.mp=1
	check(b.target(u,step1)=="斩将","剩一点可冲击邻格")
	b.land[step1]="丘陵"
	check(not b.attack(u,step1),"一点不足以冲上邻格丘陵")
	b.land[step1]="平原"
	u.mp=5
	enemy.p=end
	b.bind_at(enemy)
	b.units[19].p=mid
	check(not b.attack(u,end),"不可穿过其他敌将")
	b.units[19].p=b.at(11,4)
	horse.p=mid
	b.bind_at(u)
	check(b.target(u,end)=="斩将" and mid in b.reach(u),"与普通行军一致，可通过未携将的友军")
	horse.p=start
	b.bind_at(u)
	b.land[step1]="山峰"
	enemy.p=b.at(8,4)
	b.bind_at(enemy)
	for p in b.land:
		if p!=step1:b.land[p]="平原"
	check(b.movement(u,{},true).get(enemy.p)==5,"四格直线受阻可绕行五格")
	u.mp=4
	check(not b.attack(u,enemy.p),"绕行必须付足实际消耗")
	u.mp=5
	check(b.attack(u,enemy.p) and b.charge_path.size()==6 and step1 not in b.charge_path,"绕行路径避开山峰")
	for trial in [3,4]:
		var siege=ui.Board.new(ui.samples[trial-1])
		var officer=siege.units[15+siege.phase*3]
		var victim=siege.units[15+(1-siege.phase)*3]
		officer.skill="斩将"
		for p in siege.forts:
			officer.p=p+Vector2i.LEFT
			victim.p=p
			siege.forts[p]=0
			check(not siege.attack(officer,p),"攻守演武禁冲工事 %d %s"%[trial,str(p)])
	ui.start(ui.samples[0],Vector2.ZERO)
	var live=ui.b
	u=live.units[15]
	u.p=start
	live.units[18].p=end
	ui.select(15)
	click(ui,step1,MOUSE_BUTTON_RIGHT)
	ui.advance(1.,Vector2.ZERO)
	ui.command("斩将")
	check(u.p==step1 and u.mp==4 and ui.area.get(end)==4,"先移动一格，斩将只用剩余四点")
	live.units[18].p=live.at(10,4)
	ui.select(15)
	click(ui,live.units[18].p,MOUSE_BUTTON_RIGHT)
	check(u.mp==4 and not u.done and live.units[18].hp==100,"移动后五格目标不能攻击且不扣点")
	live.units[18].p=end
	ui.select(15)
	click(ui,end,MOUSE_BUTTON_RIGHT)
	check(u.done and u.p==step1 and live.units[18].hp<100 and ui.scene.cells.front()==step1,"移动后发动从新位置冲出并返回")
	var ai=ui.Board.new(ui.samples[0])
	ai.units[15].p=start
	ai.units[18].p=end
	ai.units[18].hp=5
	ai.brain.step(ai)
	check(18 not in ai.units and ai.charge_path.size()==6,"托管能发动五格斩将")
	print("CHARGE checks=",checks," failures=",failures)
	g.free()
	quit(1 if failures else 0)
