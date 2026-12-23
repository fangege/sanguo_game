extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
var failures=0
func _initialize():
	run.call_deferred()
func run():
	for year in ["190","196","228"]:
		var s=Campaign.new()
		s.reset("ma" if year!="228" else "wei",year)
		s.rng.seed=5191
		var own=s.cities[s.home()]
		own.steward=true
		var builders={}
		var started=0
		var upgrades=0
		var outlay=0
		for i in 40:
			s.daily()
			if s.alliance.pending(s):s.alliance.answer(s,false)
			for c in s.cities.values():
				if not s.Works.valid(c) or s.economy.funds[c.side]<0:failures+=1
				if c.has("project") and c.project.days==c.project.left:
					started+=1
					if c.project.tier>1:upgrades+=1
					builders[c.side]=true
					outlay+=s.Works.PRICE[c.project.tier]
				if c.side==s.player and c.p!=own.p and (c.has("project") or c.has("structures")):failures+=1
		var finished=0
		var types={}
		for c in s.cities.values():
			for k in c.get("structures",{}):
				finished+=c.structures[k]
				types[k]=types.get(k,0)+1
		if not s.player in builders or builders.size()<2 or not upgrades or not finished:failures+=1
		print(year," builders=",builders.size(),"/",s.cfg.starts.size()," started=",started," upgrades=",upgrades," completed=",finished," gross=",outlay," home=",own.get("structures",{})," types=",types)
	print("AI failures=",failures)
	quit(int(failures>0))
