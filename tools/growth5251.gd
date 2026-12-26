extends SceneTree
var ec=preload("res://game/city_rules.gd").new()
const S=preload("res://game/strategy/settlements.gd")
const Works=preload("res://game/strategy/construction.gd")
var bonus
func simulate(c,start,build):
	c.pop=start
	c.structures={}
	c.erase("trained")
	ec.war.update(c)
	var cap=ec.limits(c).pop
	var steps=[]
	var turns=0
	var first=0
	for goal in [30000,50000,70000,100000]:
		if cap<goal:
			steps.append(-1)
			continue
		if start>=goal:
			steps.append(0)
			continue
		while c.pop<goal:
			if build:c.structures["民居"]=Works.ceiling(c)
			var l={stage=0,bonus=bonus,birth_factor=Works.factor(c,"民居"),z={pop=cap}}
			var out=ec.city_outlook(c,l,"发展","",ec.corps.ZERO,ec.corps.limits(c))
			if turns==0:first=out.net
			assert(turns<2000)
			assert(out.net>0 and out.men==0)
			c.pop+=out.net
			c.trained=out.trained
			ec.war.update(c)
			turns+=1
		steps.append(turns)
		assert(c.level=={30000:2,50000:3,70000:4,100000:5}[goal])
	return [first,steps]
func _initialize():
	ec.modern=true
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var wit=JSON.parse_string(FileAccess.get_file_as_string("res://data/growth.json")).profiles["诸葛亮"].base[2]
	bonus=ec.governor_bonus(wit)
	var result=[]
	for site in data.sites:
		if site.type!="city":continue
		var d=ec.corps.db.cities[site.id]
		var c={type="city",level=1,id=site.id,agri=d.agri,guard=0,wall=0,p=int(site.at[1])*data.grid.rows[0].length()+int(site.at[0]),pop=0}
		var cap=ec.potential(d)
		var a={id=site.id,name=site.name,region=ec.sites[site.id].region,cap=cap,agri=d.agri,commerce=d.commerce,other=d.horses+d.iron+d.wood,rate=ec.natural_rate(d),runs={}}
		for yr in ["190","196","228","20000","25000"]:
			var n=int(yr) if yr.length()>3 else S.population(yr,c,cap)
			var ordinary=simulate(c,n,false)
			a.runs[yr]=[n,ordinary,simulate(c,n,true)]
			if yr=="20000":
				var prev=0
				for i in 4:
					var cumulative=ordinary[1][i]
					if cap<Works.POP[i+1]:
						assert(cumulative==-1)
						continue
					var t=cumulative-prev
					assert(t>=[10,16,20,30][i] and t<=[16,24,32,48][i],str([site.name,i,t]))
					prev=cumulative
				if cap>=100000:assert(prev>=76 and prev<=120)
		result.append(a)
	FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE).store_string(JSON.stringify(result))
	print("Cities ",result.size()," bonus ",bonus)
	quit()
