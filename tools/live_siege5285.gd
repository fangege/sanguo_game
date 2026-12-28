extends SceneTree
# Keep full officer rosters. Catapults open a real lane before the attacking bow
# fires from the bridge. All subsequent orders are standard board operations.
const Board=preload("res://game/hex/board.gd")
var s
func run(tier,rank,with_bows):
	seed(528500+rank*10+tier)
	var request=s.encounter.build(s,3)
	request.city_level=rank
	request.difficulty=tier
	request.tower_level=0
	request.gate_hp=520
	request.groups[0].mix=[0,500,0,1500,0,0,250]
	request.groups[1].mix=[300,900,600,800 if with_bows else 0,500,300,0]
	var b=Board.new(request)
	b.units[3].p=b.at(6,4)
	b.units[6].p=b.at(5,4)
	b.units[1].p=b.at(5,3)
	var fired=b.attack(b.units[6],b.gate)
	assert(fired and b.breached())
	var returned=0
	var attacks=0
	var losses=0
	var strike=0
	for k in range(1,7):
		if b.winner>=0 or 3 not in b.units:break
		var bow=b.units[3]
		var best=null
		var value=0
		for enemy in b.units.values():
			if enemy.s==0:continue
			var row=b.preview(bow,enemy.p)
			if not row or row[0]!="攻击":continue
			var score=int(enemy.k==3)*1000+row[1]
			if score>value:
				value=score
				best=enemy
		if best:
			attacks+=1
			var before=b.army.total(1)
			var ok=b.attack(bow,best.p)
			assert(ok)
			losses+=before-b.army.total(1)
		b.finish()
		var start=b.army.count[3]
		for step in 90:
			if b.phase==0 or b.winner>=0:break
			b.brain.step(b)
			if not strike and b.units.values().any(func(v):return v.s==1 and v.k in [0,1,2,4,5] and b.column(v.p)<b.WALL_X):strike=k
		assert(b.phase==0 or b.winner>=0)
		if not returned and b.army.count[3]<start:returned=k
	print("LIVE ",tier," ",rank," ",int(with_bows)," ",returned," ",attacks," ",losses," ",1500-b.army.count[3]," ",strike)
func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	for tier in 3:
		for rank in range(1,6):
			for with_bows in [true,false]:run(tier,rank,with_bows)
	print("PASS live siege")
	quit()
