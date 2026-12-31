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
	var e=s.economy
	var w=s.war
	var works=s.Works
	s.reset("cao","190",true,false)
	var c=s.cities[s.by_id.n7]
	c.side="dong"
	c.pop=187000
	c.guard=15895
	c.mix=[15895,0,0,0,0,0,0]
	w.update(c)
	s.state.court={}
	var u=s.armies[s.spawn(c.p,["董卓"],15000,"dong","普通步兵",16200)]
	u.mix=[0,15000,0,0,0,0,0]
	s.regent.stand(s,u,c)
	var p=s.links[c.p].filter(func(q):return w.land_edge(s,q,c.p) and q not in s.cities)[0]
	var a=s.armies[s.spawn(p,["曹操"],15000,"cao","普通步兵",16200)]
	a.mix=[0,15000,0,0,0,0,0]
	for level in 4:
		c.structures={"粮仓":level} if level else {}
		for stars in [1,5]:
			c.agri=stars
			check(works.storage(c)==3769*(10+level) and works.safe_food(c)==3769*(4+level),"limits")
		for load_grain in [0,16200]:
			c.grain=works.storage(c)
			u.grain=load_grain
			a.grain=16200
			w.start(s,a,c)
			var turns=w.supply_rounds_left(s,c)
			var full=0
			var n=0
			while w.stock(s,c)>0 and n<50:
				var prior=w.stock(s,c)
				var ledger=e.ledger(s,c)
				check(ledger.stage and ledger.food==0 and ledger.decay==int(maxi(0,prior-3769-3769*(4+level))/4),"siege forecast")
				if prior>=3769:full+=1
				w.consume(s,c)
				w.age_reserve(s,c)
				n+=1
				check(w.stock(s,c)==maxi(0,prior-3769-ledger.decay),"siege conservation")
			print("LUOYANG ",[level,works.storage(c),load_grain,full,n])
			check(n==turns and full==([7,8,9,10][level] if not load_grain else [9,10,11,12][level]),"duration")
			w.cancel(s,a)
	c.structures={}
	check(works.decay(c,30000)==3731 and works.decay(c,15076)==0,"threshold")
	var rng=RandomNumberGenerator.new()
	rng.seed=53611
	for i in 500:
		var city=rng.randi_range(0,130000)
		var bags={2:rng.randi_range(0,50000),3:rng.randi_range(0,50000),4:0}
		var expected=int(maxi(0,city+bags[2]+bags[3]-15076)/4)
		var loss=works.losses(c,city,bags)
		var total=loss.city
		for id in loss.units:
			check(loss.units[id]>=0 and loss.units[id]<=bags[id],"bag debit")
			total+=loss.units[id]
		check(total==expected and loss.city<=city,"no duplication")
	for start in [0,10000,37690,117600]:
		c.grain=start
		u.grain=16200
		var l=e.ledger(s,c)
		var flow=l.crop-l.army-l.mouths-l.spoilage
		var before=start+u.grain
		var loss=0 # Outside a siege neither city nor baggage spoils.
		check(l.decay==loss and c.grain+u.grain==before,"read only")
		var books=e.close_books(s)
		s.feed_armies(books)
		check(c.grain+u.grain==before+flow-loss and not u.empty_days,"normal conservation")
	var f=s.freight.supply
	c.side="cao"
	c.id="test"
	s.state.plans32={"cao":{jobs={},bases=[],quota=8000}}
	var q=s.state.plans32.cao
	for job in ["发展","兵源","前线","都城","急防","集结"]:
		q.jobs[c.p]=job
		if job=="集结":q.bases=[c.p]
		check(f.target_food(s,c,1000)=={"发展":3000,"兵源":4000,"前线":5000,"都城":6000,"急防":8000,"集结":13000}[job],job)
	print("GRANARY ",checks," checks ",failed," errors")
	quit(int(failed>0))
