extends SceneTree
const Rules=preload("res://game/battle/formation.gd")
const Contract=preload("res://game/shared/contract.gd")
func run_case(r,first):
	var m=Rules.new(r,first)
	var step=0
	while m.winner<0:
		var t=m.choose()
		var applied=m.act(t)
		assert(applied)
		step+=1
		assert(step<=1200)
	var answer=m.result()
	assert(Contract.valid(r,answer))
	for s in 2:
		for i in 7:
			var n=0
			for g in r.groups:
				if g.side==s:n+=answer.survivors[g.slot][i]
			assert(n==m.count[s*7+i])
	return [m.winner,m.round_no]

func _init():
	var s=load("res://game/strategy/campaign.gd").new()
	var rng=RandomNumberGenerator.new()
	rng.seed=471
	var req=s.encounter.build(s,3)
	req.practice=false
	req.ticket=1
	var m=Rules.new(req)
	assert(m.targets(4)==[] and m.targets(1)==[14] and m.targets(3).size()==6)
	assert(m.targets(6).size()==8 and m.targets(7)==[0,1,2])
	m.count[1]=m.count[6]
	assert(m.damage(6,14)>m.damage(1,14)*5)
	m.wall=0
	assert(m.targets(5)==[7,8,9,10,11,12])
	for i in [7,8,9]:m.count[i]=0
	assert(m.targets(5)==[10,11,12])
	m.count[11]=0
	m.count[12]=0
	assert(m.targets(5)==[10,13])
	req.groups[0].mix=[0,0,0,0,1000,0,0]
	req.groups[0].names=[]
	assert(run_case(req,0)[0]==1)
	for case_id in 11:
		rng.seed=471
		var wins=0
		var rounds=0
		var capped=0
		for i in 400:
			var r=s.encounter.build(s,[1,1,1,3,4,2,3,3,3,3,3][case_id])
			r.practice=false
			r.ticket=i+1
			var mix=[]
			for j in 7:mix.append(rng.randi_range(100,900))
			for g in r.groups:
				g.power=1.
				g.names=[]
				if g.slot>=0:continue
				g.mix=mix.duplicate()
				if case_id in [1,2] and not g.side:
					for j in 7:g.mix[j]=roundi(g.mix[j]*[1.,1.5,2.][case_id])
				if case_id>=7 and not g.side:
					for j in 7:g.mix[j]=roundi(g.mix[j]*(1.25 if case_id<9 else 1.5))
				if case_id in [6,8,10] and not g.side:
					g.mix[0]+=g.mix[6]
					g.mix[6]=0
			var result=run_case(r,i%2)
			wins+=int(result[0]==0)
			rounds+=result[1]
			capped+=int(result[1]==30)
		print("CASE ",case_id," wins=",wins," rounds=",rounds/400.," cap=",capped)
	print("PASS 4400 simulated battles")
	quit()
