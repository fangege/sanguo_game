extends SceneTree
# Fixed positions use selected snapshots, then all orders use the production board.
const Board=preload("res://game/hex/board.gd")
var s
func fight(tier,rank,example,reverse):
	var request=s.encounter.build(s,4 if reverse else 3)
	request.city_level=rank
	request.difficulty=tier
	request.tower_level=0
	var left=int(reverse)
	var right=1-left
	var gap=example in ["gate","flank","escort","moat","infantry","pike"]
	for g in request.groups:
		g.names=[]
		if g.side==left:g.mix=[0,500 if example in ["escort","decoy"] else 0,650 if example=="pike" else 0,1200,0,0,0]
		else:g.mix=[300,900,600,0 if gap else 800,0 if example=="infantry" else 500,300 if example!="infantry" else 0,0]
	var b=Board.new(request)
	var bow=left*7+3
	var guard=right*7+3
	var y=7 if example in ["flank","decoy"] else 4
	var x=5 if example in ["moat","decoy","open"] else 7
	b.units[bow].p=b.at(x,y)
	if example=="indoor":b.units[guard].p=b.at(9,3)
	if example=="decoy":b.units[left*7+1].p=b.at(7,2)
	if example=="escort":b.units[left*7+1].p=b.at(7,5)
	if example=="pike":b.units[left*7+2].p=b.at(7,5)
	if gap:
		var p=b.at(b.WALL_X,y)
		b.forts[p]=0
		b.land[p]="缺口"
		b.army.wall=0
	var first=0
	var outside=0
	var shots=0
	var damage=0
	var went_up=false
	
	for round_id in range(1,6):
		if b.winner>=0 or bow not in b.units:break
		var shooter=b.units[bow]
		var best=null
		var value=-1
		for v in b.units.values():
			if v.s!=right:continue
			var row=b.preview(shooter,v.p)
			if not row or row[0]!="攻击":continue
			var score=row[1]+(1000 if v.k==3 else 0)
			if score>value:
				value=score
				best=v
		if best:
			shots+=1
			var ok=b.attack(shooter,best.p)
			assert(ok)
		if b.winner>=0 or bow not in b.units:break
		b.finish()
		var start=b.army.count[bow]
		for step in 90:
			if b.phase==left or b.winner>=0:break
			b.brain.step(b)
			if guard in b.units and b.on_wall(b.units[guard].p):went_up=true
			for v in b.units.values():
				if v.s==right and v.k in [0,1,2,4,5] and b.column(v.p)<b.WALL_X and not outside:outside=round_id
		assert(b.phase==left or b.winner>=0)
		if b.army.count[bow]<start and not first:first=round_id
		if round_id==1:damage=start-b.army.count[bow]
	print("CASE ",tier," ",rank," ",example," ",int(reverse)," ",first," ",damage," ",outside," ",shots," ",1200-b.army.count[bow]," ",int(went_up))
func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	for tier in 3:
		for rank in range(1,6):
			for example in ["open","indoor","decoy","gate","flank","escort","moat","infantry","pike"]:
				for reverse in [false,true]:fight(tier,rank,example,reverse)
	print("PASS scripted defense")
	quit()
