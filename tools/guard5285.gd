extends SceneTree
const Board=preload("res://game/hex/board.gd")
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var checks=0
	for tier in 3:
		for rank in range(1,6):
			for reverse in [false,true]:
				var req=s.encounter.build(s,4 if reverse else 3)
				var attacker=int(reverse)
				var home=1-attacker
				req.difficulty=tier
				req.city_level=rank
				for g in req.groups:
					g.names=[]
					g.mix=[0,0,0,1200,1200,0,0] if g.side==attacker else [400,1000,600,0,500,300,0]
				var b=Board.new(req)
				b.forts[b.gate]=0
				b.land[b.gate]="缺口"
				b.units[attacker*7+4].p=b.at(7,4)
				b.units[attacker*7+3].p=b.at(5,6)
				b.finish()
				for step in 90:
					if b.winner>=0 or b.phase==attacker:break
					b.brain.step(b)
					for u in b.units.values():
						assert(b.land[u.p]!="护城河")
						if b.on_wall(u.p):assert(u.k in [3,6])
				assert(b.phase==attacker and b.winner<0)
				var anchor=b.occupant(b.city)
				assert(anchor>=0 and b.units[anchor].s==home)
				assert(b.city not in b.reach(b.units[attacker*7+4]))
				checks+=1
	print("PASS keep defense, moat and wall restrictions ",checks)
	quit()
