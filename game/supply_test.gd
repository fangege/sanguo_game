extends RefCounted
func check(g):
	g.begin("wu")
	var s=g.sim
	var c=s.cities[s.by_id.xk]
	var n=c.pool.front()
	var uid=s.dispatch(c,[n],1000,"普通步兵")
	var a=s.armies[uid]
	for i in s.armies.keys():
		if i!=uid:s.armies.erase(i)
	var use=s.economy.ration(a)
	var donor=s.cities.values().filter(func(t):return t.side==c.side and t!=c).front()
	for t in s.cities.values():
		if t.side==c.side:t.food=0
	c.food=2000
	donor.food=500
	var before=s.economy.ledger(s,c)
	assert(s.command(a,c.p,false,"入城"))
	a.grain=0
	var book=s.economy.ledger(s,c)
	assert(book.posted_food==use and book.food==before.food-use)
	s.economy.collect(s,c,book)
	s.feed_armies()
	assert(c.food==2000+book.food and a.grain==0 and a.empty_days==0 and donor.food==500)
	c.food=0
	a.grain=250
	s.feed_armies()
	assert(a.empty_days==1 and donor.food==500 and a.grain==250)
	a.men=1000
	s.corps.sync(a)
	a.erase("station")
	a.camp=true
	c.food=500
	a.grain=50+use
	s.feed_armies()
	assert(a.empty_days==0 and a.men==1000 and a.grain==50 and c.food==500)
	a.grain=49+use
	s.feed_armies()
	assert(a.men==975 and a.grain==49 and s.corps.total(a.mix)==975)
	a.grain=0
	s.feed_armies()
	assert(a.empty_days==1 and s.armies.has(uid))
	a.grain=250
	s.feed_armies()
	assert(a.empty_days==0)
	a.grain=0
	s.feed_armies()
	assert(s.command(a,c.p,false,"入城"))
	s.feed_armies()
	assert(a.empty_days==0)
	a.erase("station")
	var guard=c.guard
	s.feed_armies()
	s.feed_armies()
	assert(a.empty_days==2 and s.armies.has(uid))
	assert(s.command(a,c.p,false,"入城"))
	c.food=0
	s.feed_armies()
	assert(donor.food==500 and not s.armies.has(uid) and c.pool.count(n)==1 and guard==c.guard)
	print("PASS supply local only, three rounds, camp, 20 percent, reset, return and disband")
	g.begin("wei")
