extends SceneTree

# Compare the same fixed fronts on both releases. Run the normal economic
# close and convoy movement. Hold deployments, ownership and construction fixed.
func _initialize():run.call_deferred()

func run():
	var s=load("res://game/strategy/campaign.gd").new()
	for year in ["190","196","228"]:
		s.reset("wei" if year=="228" else "cao",year)
		for side in s.cfg.starts:
			if side!=s.player:s.peace.engage(s,side,s.player)
		var fresh=load(get_script().resource_path.get_base_dir().path_join("../game/strategy/front_supply.gd")).new()
		var ranks=fresh.classify(s)
		var pressure="stress" in OS.get_cmdline_user_args()
		var field=0
		var special=0
		var total=[0,0,0,0,0]
		var sent=0
		var peak=0
		var grouped=0
		var to={}
		var paid=0
		var delivered=0
		for i in 40:
			s.state.day+=1
			var moving=s.state.convoys.duplicate()
			s.freight.advance(s)
			for t in moving:
				if t.dest not in s.cities or s.cities[t.dest].type!="city":continue
				paid+=t.last_fee
				if t not in s.state.convoys and t.node==t.dest:delivered+=1
			var books=s.economy.close_books(s)
			for c in s.cities.values():s.economy.collect(s,c,books[c.p])
			# Model repeated losses by drawing a local loadout every
			# eight turns, without invoking combat, changing cities or adding loot.
			if pressure and i%8==0:
				for p in ranks:
					var d=s.cities[p]
					var group=d.pool.slice(0,3)
					if not group:continue
					var count=clampi(d.guard-500,0,2500)
					if count<500:continue
					var v=s.corps.plan(s,d,null,group,count)
					var men=s.corps.total(v)
					if not men or s.corps.conflict(d,v):continue
					field+=men
					special+=men-v[0]
					s.corps.equip(d,v)
					d.guard-=men
					d.grain=maxi(0,d.grain-s.economy.provisions(men,v))
					s.corps.refresh(d)
			var before=s.state.next_cart
			s.freight.supply.plan(s)
			var active=0
			var moving_count={}
			var new_count={}
			var destinations={}
			for t in s.state.convoys:
				if t.dest not in s.cities or s.cities[t.dest].type!="city":continue
				active+=1
				moving_count[t.side]=moving_count.get(t.side,0)+1
				if moving_count[t.side]>3 or t.dest in destinations:
					print("FAIL too many convoys or duplicate destination")
					quit(1)
					return
				destinations[t.dest]=true
				if t.id<before:continue
				new_count[t.side]=new_count.get(t.side,0)+1
				if new_count[t.side]>2:
					print("FAIL dispatch limit")
					quit(1)
					return
				if t.origin in ranks or t.dest not in ranks or t.side==s.player or not s.freight.valid_cargo(t.cargo):
					print("FAIL invalid order ",t)
					quit(1)
					return
				to[t.dest]=true
				sent+=1
				if t.cargo.filter(func(n):return n>0).size()>1:grouped+=1
				for j in 5:total[j]+=t.cargo[j]
			peak=maxi(peak,active)
		print(JSON.stringify({era=year,stress=pressure,field=field,special=special,fronts=ranks.size(),sent=sent,delivered=delivered,peak=peak,received_sites=to.size(),mixed=grouped,paid=paid,goods=total}))
	quit()
