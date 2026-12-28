extends SceneTree
# Set the cash-flow threshold by varying an unpaid caravan in one-gold increments.
func target(s,side,net):
	s.state.convoys.clear()
	var fee=s.economy.governor_net(s,side)-net-10
	assert(fee>3)
	var odd=fee%2
	s.state.convoys.append({side=side,auto_store=false,node=0,path=[],cargo=[100*odd,0,0,0,1000*int((fee-3*odd)/2)]})
	assert(s.economy.governor_net(s,side)==net)
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var e=s.economy
	var t=e.court
	var side="wei"
	for role in t.JOBS:
		for governor in [true,false]:
			s.reset(side,"228")
			var c=s.cities[s.home()]
			var n=c.pool[0]
			if governor:assert(e.govern(s,c,n))
			var needed=(1000 if role=="丞相" else 600)-(200 if governor else 40)
			var before=e.funds[side]
			target(s,side,needed-1)
			assert(not t.appoint(s,side,role,n))
			target(s,side,needed)
			assert(t.appoint(s,side,role,n))
			assert(e.funds[side]==before)
			if governor:
				target(s,side,159)
				assert(not t.appoint(s,side,role,c.pool[1]))
				target(s,side,160)
				assert(t.appoint(s,side,role,c.pool[1]))
				assert(c.gov==n)
			target(s,side,-50)
			assert(t.appoint(s,side,role,""))
			print("PASS ",role," governor=",governor," gate=",needed)
	s.reset("wu","228")
	assert(t.appoint(s,side,"司空",t.available(s,side).keys()[0]))
	s.state.day+=2
	target(s,side,-10)
	t.ai(s,side)
	assert(not t.appointments(s,side))
	print("PASS deficit relief")
	s.reset("wu","228")
	var n=t.available(s,side).keys()[0]
	assert(t.appoint(s,side,"司空",n))
	s.state.day+=2
	s.peace.engage(s,side,s.player)
	target(s,side,180)
	t.ai(s,side)
	var result=t.appointments(s,side)
	print("war transition ",result)
	assert(result.size()==1 and result.has("太尉"))
	print("PASS budget-neutral war switch")
	quit()
