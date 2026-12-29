extends SceneTree
# Exercise a manual finishing shot independently of the AI's shelter priorities.
const Board=preload("res://game/hex/board.gd")
func _initialize():
	var sim=load("res://game/strategy/campaign.gd").new()
	sim.reset("wei","228")
	var errors=0
	for side in 2:
		var b=Board.new(sim.encounter.build(sim,1))
		b.phase=side
		b.begin()
		var hero=b.units[15+side*3]
		hero.title="黄忠"
		hero.hp=1
		hero.p=b.at(4,4)
		hero.skill="射将"
		var enemy=b.units[18-side*3]
		enemy.p=b.at(9,4)
		enemy.hp=1
		var guard=b.units[(1-side)*7+1]
		guard.p=enemy.p
		b.bind_at(enemy)
		var morale=b.morale(1-side)
		var stock=b.army.count.duplicate()
		var row=b.preview(hero,enemy.p)
		var ok=row==["射将",1,0] and b.attack(hero,enemy.p)
		ok=ok and not b.units.has(enemy.id) and b.army.count==stock and b.units.has(guard.id)
		ok=ok and b.aura(guard)==0 and b.morale(1-side)==morale-enemy.spirit and hero.done and hero.hp==1
		if not ok:errors+=1
		print("MANUAL side=",side," row=",row," ok=",ok)
	quit(int(errors>0))
