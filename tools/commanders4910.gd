extends SceneTree
const Battle=preload("res://game/battle/formation.gd")
const Protocol=preload("res://game/shared/contract.gd")
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var rng=RandomNumberGenerator.new()
	var titles=["mirror","double","siege","defense","renown","outnumbered","siege150","officers","one","aid","balanced_mix","renown_mix","officers_mix","weaker_mix"]
	for j in titles.size():
		rng.seed=4910
		var wins=0
		var rounds=0
		var timeout=0
		var direct=0
		var dead=0
		var used={}
		var r=s.encounter.build(s,[1,1,3,4,1,1,3,1,1,2,1,1,1,1][j])
		r.practice=false
		r.ticket=1
		var mix=[]
		var alternate=[]
		for k in 1000:
			if k%2==0 or j>=10:
				mix=[]
				for i in 7:mix.append(rng.randi_range(280,1100))
			if j>=10:
				var v=[]
				for i in 7:v.append(rng.randi_range(120,1200))
				alternate=Protocol.portion(v,mini(Protocol.total(v),5000))
				mix=Protocol.portion(mix,Protocol.total(alternate))
				alternate=Protocol.portion(alternate,Protocol.total(mix))
			for g in r.groups:
				g.power=1.
				if j==9 and g.slot>=0:g.names=["徐晃"]
				if g.slot>=0:continue
				g.names=["张飞","赵云","诸葛亮"]
				if j in [4,5,11,13] and g.side:g.names=["张虎","满奋","杜袭"]
				if j in [7,12]:g.names=["张飞","赵云","诸葛亮","曹操","郭嘉"] if not g.side else ["张飞","诸葛亮"]
				if j==8:g.names=["张飞"]
				for n in g.names:r.heroes[n]=s.encounter.officer(s,n,true)
				g.mix=alternate.duplicate() if j>=10 and g.side else mix.duplicate()
				if not g.side:
					for i in 7:g.mix[i]=roundi(g.mix[i]*[1.,2.,1.,1.,1.,.8,1.5,1.,1.,1.,1.,1.,1.,.8][j])
			var m=Battle.new(r,k%2)
			var steps=0
			var acted={}
			while m.winner<0:
				var id=m.queue[0]
				var key=m.round_no*1000+id
				assert(not acted.has(key))
				acted[key]=true
				var t=m.choose()
				if t>=0:
					if m.protected_gun(t):assert(id<14 and id%7==6)
					if id>=15:
						used[m.order]=true
						assert(m.officers[id].hp>0 and m.officers[id].mp>=m.COST[m.order])
						if m.order=="冲击":assert(not m.wall and m.ROW[t%7]==m.front(m.side(t)))
						if m.order=="射箭":assert(t not in [6,13])
				var ok=m.act(t)
				assert(ok)
				steps+=1
				assert(steps<1200)
			var result=m.result()
			assert(Protocol.valid(r,result))
			for u in m.officers.values():assert(u.mp>=0 and u.hp>=0 and u.hp<=u.max_hp)
			direct+=m.skill_losses[0]+m.skill_losses[1]
			dead+=m.capacity[0]+m.capacity[1]-m.total(0)-m.total(1)
			rounds+=m.round_no
			wins+=int(m.winner==0)
			timeout+=int(m.round_no==30)
		print(titles[j]," ",wins," /1000 skills %.2f%% rounds %.2f timeout "%[100.*direct/dead,rounds/1000.],timeout," ",used.keys())
	print("PASS 14000 officer battles")
	quit()
