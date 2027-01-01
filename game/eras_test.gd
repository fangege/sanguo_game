extends "res://game/controls_test.gd"

func check(g):
	var s=g.sim
	var before=s.save_path
	s.save_path="user://eras15.test"
	var count=0
	for year in s.eras.YEARS:
		var scenarios=s.eras.campaigns[year].starts
		assert(scenarios.size()==(5 if year=="228" else 12))
		for side in scenarios:
			g.begin(side,year)
			assert(s.armies.size()==2 and s.state.era==year)
			var assigned=s.state.ready.duplicate()
			for c in s.cities.values():
				assert(c.side in scenarios and c.gov=="" and (c.pool.is_empty() if c.id in s.eras.WEST_PORTS else s.cfg.captains[c.id] in c.pool))
				assigned.append_array(c.pool)
			for a in s.armies.values():
				assert(a.side==side and a.men>0 and s.cities[a.p].side==side)
				assigned.append_array(a.names)
			assert(assigned.size()==s.heroes.size())
			for n in assigned:assert(assigned.count(n)==1 and s.heroes.has(n))
			for faction in scenarios:
				assert(s.cities[s.by_id[scenarios[faction].capital]].side==faction)
			assert(s.save_game())
			s.reset()
			assert(s.load_game() and s.state.era==year and s.player==side and s.cfg.starts.keys()==scenarios.keys())
			s.daily()
			assert(s.state.ai_status.size()==scenarios.size()-1)
			count+=1
		g.action("重新出征")
		await draw(g)
		click(g,Vector2(330+381*s.eras.YEARS.find(year),570))
		await draw(g)
		assert(not g.era_pick and g.hud.era_scroll.selected==s.eras.YEARS.find(year))
		click(g,Vector2(720,743))
		await draw(g)
		assert(g.panel=="选国" and g.era_pick==year)
		key(g,KEY_ESCAPE)
		assert(not g.era_pick)
		g.choose_opening(s.eras.YEARS.find(year))
		await draw(g)
		hit_button(g,"诸侯/"+str(scenarios.size()-1))
		assert(g.panel=="选国")
		hit_button(g,"起兵出征")
		assert(not g.panel and s.player==scenarios.keys().back())
		if year=="228":
			assert(s.player=="nan" and s.armies[0].names[0]=="孟获")
			assert(s.cities[s.by_id.n20].side=="liao" and s.total("liao")==3 and s.total("nan")==4)
		g.action("势力地图")
		await draw(g)
		assert(g.hud.ranks.totals(s).size()==scenarios.size())
		click(g,Vector2(1002,245))
		await draw(g)
		assert(g.hud.ranks.faction==scenarios.keys().front())
		g.action("筛国/1")
		assert(g.hud.ranks.faction==scenarios.keys()[1])
		g.action("战局")
		await draw(g)
		key(g,KEY_ESCAPE)
		s.rng.seed=1234
		for j in 160:
			if s.event:
				if s.event.kind=="提示":assert(s.resolve())
				s.event={}
			s.run(.25)
		assert(s.state.ai_orders>0 and s.state.ai_battles>0)
		print("PASS era ",year," factions=",scenarios.size()," AI battles=",s.state.ai_battles)
	assert(count==29)
	s.reset()
	s.state.erase("era")
	assert(s.save_game())
	g.begin("bu","196")
	assert(s.load_game() and s.cfg.starts.size()==3 and s.total("wei")==36)
	DirAccess.remove_absolute(s.save_path)
	s.save_path=before
	g.begin("wei")
	print("PASS scenarios 29 openings, 81 sites, unique rosters, AI, menu, filters and cross-era saves")
