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
	c.grain=2000
	var before=s.economy.ledger(s,c)
	assert(s.command(a,c.p,false,"入城"))
	a.grain=0
	var book=s.economy.ledger(s,c)
	assert(book.posted_food==use and book.food==before.food-use)
	s.economy.deposit(c,book.gold,book.food)
	s.feed_armies()
	assert(c.grain==2000+book.food and a.grain==0 and a.empty_days==0)
	c.grain=0
	a.grain=250
	s.feed_armies()
	assert(a.empty_days==0 and a.grain==250-use)
	a.men=1000
	s.corps.sync(a)
	a.erase("station")
	a.camp=true
	use=s.economy.ration(a)
	c.grain=500
	assert(use==100 and s.grain_base(a)==800)
	a.grain=160+use
	s.feed_armies()
	assert(a.empty_days==0 and a.men==1000 and a.grain==160 and c.grain==500)
	a.grain=159+use
	s.feed_armies()
	assert(a.men==975 and a.grain==159 and s.corps.total(a.mix)==975)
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
	c.grain=0
	s.feed_armies()
	assert(not s.armies.has(uid) and c.pool.count(n)==1 and guard==c.guard)
	print("PASS supply local and field, three rounds, camp, 20 percent, reset, return and disband")
	g.begin("wei")
