extends SceneTree
# Recreate a defended road between a strong border city and a soft target.
# Pick adjacent land approaches from the campaign graph, not dummy coordinates.
const Campaign=preload("res://game/strategy/campaign.gd")
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize():run.call_deferred()
func run():
	for difficulty in 4:
		dispatch(difficulty)
	print("DISPATCH checks=",checks," failures=",failures)
	quit(int(failures>0))

func dispatch(level):
	var s=Campaign.new()
	s.reset("ma","190")
	s.state.difficulty=level
	s.armies.clear()
	var side="dong"
	var origin=s.cities[s.by_id[s.cfg.starts[side].capital]]
	var name=origin.pool.back()
	var front=s.cities[s.home()]
	origin.guard=9000
	origin.mix=[9000,0,0,0,0,0,0]
	s.economy.funds[side]=90000
	s.economy.grain[side]=90000
	for town in s.cities.values():
		if town==origin:continue
		town.side="ma"
		town.guard=0
		town.mix=s.corps.ZERO.duplicate()
	var target=null
	var mix=[1200,0,0,0,0,0,0]
	for city in s.cities.values():
		if city==origin:continue
		var path=s.path(origin.p,city.p,side,mix)
		if path.size()>12:continue
		for p in path:
			if p==city.p:continue
			for q in s.links[p]:
				if q not in s.cities or q in [origin.p,city.p] or s.edge(p,q) in s.crossings:continue
				if not s.cities[q].pool or not s.path(origin.p,q,side,mix):continue
				front=s.cities[q]
				target=city
				break
			if target:break
		if target:break
	check(target!=null,"route exists")
	if not target:return
	front.guard=5200
	front.mix=[5200,0,0,0,0,0,0]
	var bad=s.regent.policy.candidate(20,origin,target,1200,[name],target.p)
	var snapshot=[origin.guard,origin.pool.duplicate(),s.economy.grain[side],s.economy.funds[side]]
	var r=s.economy.rules.ai
	var result=s.regent.execute(s,side,r,99999,[bad],"skip")
	check(result=="skip" and s.armies.is_empty(),"reject at level "+str(level))
	check(snapshot==[origin.guard,origin.pool,s.economy.grain[side],s.economy.funds[side]],"no side effects")
	# With the same source/target and a demobilized garrison the road is safe.
	front.guard=0
	front.mix=s.corps.ZERO.duplicate()
	result=s.regent.execute(s,side,r,99999,[bad],"skip")
	check(result=="已出征" and s.armies.size()==1,"raid allowed at level "+str(level))
	print(level," ",origin.title," via ",front.title," to ",target.title," ",result)
