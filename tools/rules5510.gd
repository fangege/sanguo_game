extends SceneTree

func _initialize():
	var s=preload("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var e=s.economy
	var c=s.cities[s.by_id.n7]
	c.gov=""
	c.pop=80000
	c.mix=s.corps.ZERO.duplicate()
	c.guard=0
	var d=s.corps.db.cities[c.id]
	assert(e.potential(d)==187000 and is_equal_approx(e.natural_rate(d),.0047))
	assert(e.forecast(s,c).growth==215)
	assert(s.war.store_turns(c)==14)
	var row=e.raw_ledger(s,c)
	row.bonus=.5
	assert(e.outlook(s,c,row).growth==323)
	c.pop=50000
	s.war.update(c)
	for site in s.cities.values():
		if site.type!="city":continue
		var r=s.corps.db.cities[site.id]
		for name in ["agri","commerce","iron","wood","horses"]:assert(r[name]>=1 and r[name]<=5)
		assert(r.pasture>=0 and r.pasture<=r.agri)
		var sample=site.duplicate(true)
		sample.pop=50000
		var z=e.limits(sample)
		assert(z.coin==100+60*r.commerce and z.crop==400+200*r.agri-100*r.pasture)
	for pair in [["发展",0],["均衡",75],["征兵",150]]:
		c.focus=pair[0]
		var f=e.forecast(s,c)
		assert(f.men==pair[1] and s.corps.total(f.additions)==pair[1])
		assert((f.growth==0)==(pair[0]=="征兵"))
		assert(s.corps.total(f.trained)>0)
		var ledger=e.raw_ledger(s,c)
		ledger.stage=1
		var blocked=e.outlook(s,c,ledger)
		assert(not blocked.growth and not blocked.men and not s.corps.total(blocked.trained))
	c.pop=e.limits(c).pop-1
	c.focus="发展"
	assert(e.forecast(s,c).growth==1)
	c.pop+=1
	assert(not e.forecast(s,c).growth)
	e.funds.wei=9999999
	e.grain.wei=9999999
	var before=s.recruits.balance(s,"wei")
	assert(before.net==0 and before.food<=0)
	print("PASS rules5510")
	quit()
