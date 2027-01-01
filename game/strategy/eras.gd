extends RefCounted

const YEARS=["190","196","228"]
var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/eras.json"))
# Auxiliary harbors follow the opening owner only. They consume no officer slot.
const WEST_PORTS={"nzp":"nz","hzp":"hz","tsp":"n4","hxp":"n5"}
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
		else:
			# Only the new 228 campaign swaps the three premature deployments.
			cfg.starts.wei.reserve=["陈泰","司马懿"]
			cfg.starts.wei.reinforcements["蒋济"]=cfg.starts.wei.reinforcements["邓艾"]
			cfg.starts.wei.reinforcements.erase("邓艾")
			cfg.starts.wu.reserve=["黄权","朱然","张昭","张纮"]
			cfg.initial.unrecruited.append_array(["钟会","陆抗","邓艾"])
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
		for id in WEST_PORTS:
			land[id]=land[WEST_PORTS[id]]
			cfg.captains[id]=""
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

# Calendar offset is separate from the monotonically increasing command clock.
# Old spring/summer/autumn/winter saves resume in March/June/September/December.
static func migrate(st):
	if not st.has("month_offset"):st.month_offset=2*st.day+2
	return typeof(st.month_offset)==TYPE_INT and st.month_offset>=0 and st.month_offset<=2*st.day+2

static func month(st,delta=0):
	return posmod(st.day+st.get("month_offset",0)+delta,12)+1

static func season(m):
	return int(m/3)%4 # winter, spring, summer, autumn

func calendar_year(st):
	return year_number(st)+int((st.day+st.get("month_offset",0))/12)

func date_label(st):
	var m=month(st)
	return "%d年%d月·%s"%[calendar_year(st),m,["冬","春","夏","秋"][season(m)]]

func season_hint(st):
	return ["冬 · 行军慢15%，野外耗粮多15%，产粮少25%","春 · 人口增长快20%，产粮多5%","夏 · 雨季行军慢10%，车粮损耗7%，产粮少10%","秋 · 产粮多30%，适宜出征"][season(month(st))]
