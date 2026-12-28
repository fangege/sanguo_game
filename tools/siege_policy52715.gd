extends SceneTree
var checks=0
var failed=0
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var Board=load("res://game/hex/board.gd")
	s.reset("wei","228")
	for mode in [3,4]:
		for lv in [3,4,5]:
			var spec=s.encounter.build(s,mode)
			spec.city_level=lv
			spec.gate_hp=550.+9.*[0,40,60,75,90,100][lv]
			for n in [0,1,2,3]:
				spec.tower_level=n
				var b=Board.new(spec)
				var gun=b.units[b.army.attacker*7+6]
				var orders=b.brain.orders
				check(b.Works.BOLTS[n]==[0,35,55,75][n],"tower damage")
				check(b.tower_range()==5 and b.radius(gun)==4,"range")
				check(b.tower_ready()==(n>0),"tower presence")
				if not n:continue
				gun.p=b.at(5,3)
				var before=b.forts.duplicate()
				for tier in 3:
					orders.gun_goal(b,tier)
					check(b.forts==before and not gun.done and not gun.moved,"forecast is read only")
				b.forts[b.tower]=1
				for tier in 3:check(orders.gun_goal(b,tier)==b.tower,"finish damaged tower")
				gun.moved=true
				check(orders.battery_target(b,2,b.gate)==b.VOID,"no second shot")
				gun.moved=false
				b.forts[b.tower]=b.wall_max[b.tower]
				b.forts[b.gate]=1
				for tier in [1,2]:check(orders.gun_goal(b,tier)==b.gate,"finish damaged gate")
				b.forts[b.gate]=0
				b.forts[b.tower]=1
				check(orders.gun_goal(b,1)==b.tower,"one shot after breach")
				b.turn=b.limit
				check(orders.battery_target(b,2,b.gate)==b.VOID,"deadline capture")
				b.forts[b.tower]=0
				check(orders.battery_target(b,2,b.gate)==b.VOID,"no phantom")
				var march=Board.new(spec)
				var stone=march.units[march.army.attacker*7+6]
				march.brain.siege_move(march,stone,false,null,2)
				check(march.dist(stone.p,march.gate)==4,"max range")
				check(march.land[stone.p]!=march.bridge_name(),"clear bridge")
				if march.moat:
					var rider=march.units[march.army.attacker*7+5]
					var guard=march.units[march.army.attacker*7+1]
					guard.p=march.at(5,3)
					rider.p=march.at(5,5)
					march.brain.siege_move(march,rider,false,null,2)
					check(march.column(rider.p)<march.BRIDGE_X,"let infantry pass")
	print("SIEGE POLICY checks=",checks," failed=",failed)
	quit(int(failed>0))
