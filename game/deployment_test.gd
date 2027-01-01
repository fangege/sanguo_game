extends RefCounted

# Frontline distance is measured in hops. A cheaper road may use more tiles.
func within_six(s,src,dst,side):
	var seen={src:true}
	var front=[src]
	for step in 6:
		var next=[]
		for p in front:
			for q in s.graph.get_point_connections(p):
				if q in seen:continue
				if q==dst:return true
				seen[q]=true
				if q in s.cities and s.cities[q].side!=side:continue
				next.append(q)
		front=next
	return false

func check(g):
	var s=g.sim
	for side in s.cfg.starts:
		g.begin(side)
		var posts={}
		var capitals=[]
		for f in s.cfg.starts:
			var start=s.cfg.starts[f]
			var home=s.by_id[start.capital]
			capitals.append(home)
			assert(s.heroes[s.cfg.captains[s.cities[home].id]].politics>=90)
			for n in start.reserve:assert(n in s.cities[home].pool)
			for n in start.reinforcements:
				var base=s.cities[s.by_id[start.reinforcements[n]]]
				assert(base.side==f and n in base.pool)
			for i in 2:
				var group=start.troops[i]
				var base=s.cities[s.by_id[group.base]]
				assert(base.side==f and base.p!=home and start.troops[1-i].base!=group.base)
				if f==side:
					var a=s.armies[i]
					assert(a.p==base.p and a.pos==s.point(base.p) and a.men<=s.capacity(a.names))
					for n in a.names:
						assert(not posts.has(n))
						posts[n]=base.p
				else:
					for n in group.names:assert(n in base.pool)
		assert(g.focus==s.armies[0].pos and s.armies[0].men+s.armies[1].men==11900)
		var fronts=[]
		for c in s.cities.values():
			assert(not c.gov and (c.pool.is_empty() if c.id in s.eras.WEST_PORTS else s.cfg.captains[c.id] in c.pool) and s.economy.team_limit(c)>0)
			for n in c.pool:
				assert(not posts.has(n))
				posts[n]=c.p
			for enemy in s.cities.values():
				if c.side==enemy.side or s.point(c.p).distance_to(s.point(enemy.p))>128:continue
				if within_six(s,c.p,enemy.p,c.side):
					fronts.append(c.p)
					break
		assert(posts.size()==107 and posts.size()+s.state.ready.size()==s.heroes.size())
		for n in s.state.ready:assert(not posts.has(n))
		var martial=0
		var civil=0
		for n in posts:
			var u=s.heroes[n]
			if u.war>=80 and posts[n] in fronts:martial+=1
			if u.war<80 and u.politics>=80 and (posts[n] not in fronts or posts[n] in capitals):civil+=1
		for a in s.armies.values():assert(a.p in fronts)
		print("PASS frontlines ",side," martial ",martial," civil ",civil)
		assert(martial>=38 and civil>=30)
	g.begin("wei")
