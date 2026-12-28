extends SceneTree
# Run against M5.28.1 first. Use an isolated user data directory for both runs.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("shu")
	var a=s.armory
	var st=s.state
	for row in [["刀",0],["铁甲",1],["马",2],["兵书",2],["农书",0],["旧印绶",1]]:
		var item=a.create(st,row[0],row[1])
		assert(item.left==[3,6,10][row[1]])
		item.left=1
		st.vaults.shu.append(item)
		if item.id<=4:assert(a.swap(s,"关羽",a.slot(item),item.id))
	var spare=a.create(st,"弓",1)
	spare.left=1
	st.vaults.wei.append(spare)
	assert(s.save_game("user://gear5282-old.dat"))
	print("PASS old release saved 7 items with one battle left")
	quit()
