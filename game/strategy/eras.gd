extends RefCounted

const YEARS=["190","196","228"]
var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/eras.json"))
var campaigns={}
var owners={}

func setup(base,original,sites):
	# Unversioned campaign30 saves keep their original three sides.
	campaigns["legacy"]=base
	owners["legacy"]=original
	var ports=[]
	for site in sites:
		if site.type=="port":ports.append(site.id)
	for year in YEARS:
		var era=data.eras[year]
		var cfg=base.duplicate(true)
		var land=original.duplicate() if year=="228" else {}
		if year!="228":
			cfg.starts={}
			cfg.factions={none="中立"}
			cfg.captains={}
			cfg.initial.unrecruited=era.free
		for side in era.forces:
			var r=era.forces[side]
			var ids=r.lands.keys()
			var capital=ids.front()
			var port=capital
			for id in ids:
				cfg.captains[id]=r.lands[id]
				land[id]=side
				if port==capital and id in ports:port=id
			cfg.factions[side]=r.banner
			var second=ids[1] if ids.size()>1 else capital
			cfg.starts[side]={capital=capital,port=port,reserve=[],troops=[
				{names=r.team.slice(0,2),men=4800,kind="骑兵",base=capital},
				{names=[r.team[2]],men=2200,kind="普通步兵",base=second}]}
		campaigns[year]=cfg
		owners[year]=land

func title(year):
	return data.eras[year].title if year in YEARS else "旧版三国"

func label(year,side):
	if year in YEARS and side in data.eras[year].forces:return data.eras[year].forces[side].lord
	return campaigns[year].factions.get(side,"中立")

func year_of(state):
	return state.get("era","legacy")

func year_number(state):
	return 228 if year_of(state)=="legacy" else int(year_of(state))
