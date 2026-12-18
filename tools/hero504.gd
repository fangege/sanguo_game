extends SceneTree

func _initialize():
	call_deferred("run")

func right(ui,p):
	var e=InputEventMouseButton.new()
	e.position=ui.point(p)
	e.button_index=MOUSE_BUTTON_RIGHT
	e.pressed=true
	ui.input(e,[])

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.panel="选国"
	assert(g.battles.open(g,"hex",1))
	var ui=g.rts
	var b=ui.b
	var hero=b.units[15]
	var archer=b.units[3]
	var enemy=b.units[8]
	assert(hero.mp==5 and hero.mp==b.units[4].mp)
	hero.p=b.at(3,4)
	archer.p=hero.p
	enemy.p=b.at(5,4)
	var middle=b.at(4,4)
	for obstacle in ["山峰","树林","丘陵","平原"]:
		b.land[middle]=obstacle
		assert(b.target(hero,enemy.p)==b.target(archer,enemy.p))
		assert((b.target(hero,enemy.p)!="")==(obstacle=="平原"))
	b.land[hero.p]="丘陵"
	b.land[middle]="树林"
	assert(b.target(hero,enemy.p)=="攻击" and b.target(archer,enemy.p)=="攻击")
	assert(b.reach(hero)[middle]==3)
	enemy.p=b.at(6,4)
	assert(not b.attack(hero,enemy.p))
	enemy.p=b.at(5,4)
	ui.select(15)
	right(ui,enemy.p)
	assert(ui.scene.action=="射箭" and hero.done)
	assert(not b.attack(hero,enemy.p))
	ui.command("野战")
	b=ui.b
	hero=b.units[17]
	hero.p=b.at(3,4)
	enemy=b.units[7]
	enemy.p=b.at(4,4)
	ui.select(hero.id)
	assert(hero.tactic=="火攻" and not hero.skill)
	ui.command("将技")
	assert(hero.skill=="火攻")
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	assert(g.hud.buttons.any(func(z):return z[1]=="将技"))
	ui.command("将技")
	right(ui,enemy.p)
	assert(ui.scene.action=="短兵" and hero.done)
	ui.command("攻城")
	b=ui.b
	hero=b.units[15]
	hero.p=b.at(11,4)
	assert(not b.attack(hero,b.city))
	for id in [4,5,15]:
		ui.command("攻城")
		b=ui.b
		var rider=b.units[id]
		rider.p=b.at(12,1)
		var dest=b.at(12,4)
		var artillery=b.units[13]
		artillery.p=b.at(12,5)
		b.units[9].p=b.at(11,4)
		ui.select(id)
		right(ui,dest)
		assert(rider.p==dest and rider.mp==0 and not rider.done)
		var n=b.army.count[13]
		right(ui,artillery.p)
		assert(rider.done and b.army.count[13]<n)
	print("PASS hero504 sword, arrow, terrain, Q, wall, cavalry flank and zero movement attack")
	quit()
