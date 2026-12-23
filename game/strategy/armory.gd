extends RefCounted
# Only the item identity, grade and remaining battles travel with the item.
const SLOTS=["武器","防具","坐骑","典籍"]
const KIND={"刀":0,"枪":0,"剑":0,"弓":0,"木甲":1,"铁甲":1,"马":2,"兵书":3,"农书":3,"民书":3,"商书":3}
const CIVIC={"农书":"产粮","民书":"人口增长","商书":"产金"}
const CIVIC_RATE=[5,10,15]
const QUALITY=["普通","精良","珍稀","传世"]
const LIFE=[3,6,10,-1]
const COLORS=["eee8d6","79cfff","e0a0ff","ffcf65"]
const NAMES={
	"农书":["农时录","耕作要诀","农桑经"],"民书":["编户录","安民策","养民经"],
	"商书":["市易录","通商策","货殖经"],
	"刀":["环首刀","百炼刀","偃月刀"],"枪":["长枪","精钢枪","虎头枪"],
	"剑":["长剑","青锋剑","七星剑"],"弓":["木弓","角弓","雕弓"],
	"木甲":["木甲","漆木甲","乌木甲"],"铁甲":["铁甲","鱼鳞甲","玄铁甲"],
	"马":["军马","良驹","汗血宝马"],"兵书":["兵书","六韬","三略"]}
# Family, first holder (or faction treasury), special effect overrides.
const RELICS={
	"方天画戟":["刀","吕布",{charge=25}],"青龙偃月刀":["刀","关羽",{charge=20}],
	"丈八蛇矛":["枪","张飞",{guard=40}],"龙胆亮银枪":["枪","赵云",{guard=50}],
	"青釭剑":["剑","夏侯恩",{pierce=50}],"倚天剑":["剑","曹操",{def=12,charge=10}],
	"雌雄双股剑":["剑","刘备",{def=18}],"麒麟弓":["弓","黄忠",{shot=30}],
	"赤兔马":["马","董卓",{charge=15}],"的卢":["马","刘备",{escape=25}],
	"绝影":["马","曹操",{evade=25}],"爪黄飞电":["马","@cao",{guard=20}],
	"藤甲":["木甲","兀突骨",{armor=35,flammable=1}],"明光铠":["铁甲","曹仁",{armor=30}],
	"八阵图":["兵书","诸葛亮",{read=8,plan=10}],"孙子兵法":["兵书","孙坚",{read=15}],
	"太平要术":["兵书","张角",{plan=15}],"孟德新书":["兵书","曹操",{read=10}]}
const LEGACY={"旧兵书":[3,{wit=5}],"旧战马":[2,{war=5}],"旧印绶":[3,{politics=5}]}
const LABELS={"war":"武力","wit":"智力","politics":"政治","def":"防御","move":"行动",
	"charge":"斩将","guard":"护卫反击","armor":"物伤","shot":"射将","escape":"逃脱",
	"read":"识破","pierce":"穿甲","evade":"受射将","plan":"计策","flammable":"惧火"}

static func slot(item):
	if item.key in LEGACY:return LEGACY[item.key][0]
	return KIND[RELICS[item.key][0] if item.key in RELICS else item.key]

static func title(item):
	return NAMES[item.key][item.q] if item.key in NAMES else item.key

static func effects(item):
	var t=item.key
	if t in LEGACY:return LEGACY[t][1]
	var q=item.q
	var k=RELICS[t][0] if q==3 else t
	var f={}
	match k:
		"刀":f={war=[2,4,6,10][q],charge=[5,10,15,20][q]}
		"枪":f={war=[2,4,6,10][q],guard=[10,20,30,40][q]}
		"剑":f={war=[1,3,5,8][q],def=[3,6,9,12][q]}
		"弓":f={war=[1,3,5,8][q],shot=[5,10,20,30][q]}
		"木甲":f={armor=[5,10,15,20][q]}
		"铁甲":f={armor=[10,15,22,30][q],move=-1}
		"马":f=[{charge=5},{move=1},{move=1,charge=15},{move=2}][q].duplicate()
		"兵书":f={wit=[2,4,6,10][q],read=[0,3,5,0][q]}
	if q==3:f.merge(RELICS[t][2],true)
	return f

static func bonus(u):
	var f={}
	for item in u.get("loadout",{}).values():
		var add=effects(item)
		for k in add:f[k]=f.get(k,0)+add[k]
	return f

static func civic_book(u):
	var item=u.get("loadout",{}).get(3)
	return item if item and item.key in CIVIC else null

static func multiplier(book,kind):
	return 1.+CIVIC_RATE[book.q]*.01 if book and book.key==kind else 1.

static func detail(item):
	if item.key in CIVIC:return "太守 · %s +%d%%"%[CIVIC[item.key],CIVIC_RATE[item.q]]
	var f=effects(item)
	var values=[]
	for k in f:
		if not f[k]:continue
		if k=="flammable":values.append("怕火")
		else:
			var v=-f[k] if k in ["guard","armor","evade"] else f[k]
			values.append(LABELS[k]+("%+d"%v)+("" if k in ["war","wit","politics","move","def"] else "%"))
	return "  ".join(values)

static func hint(item):
	var f=effects(item)
	var info=detail(item)
	if item.key in CIVIC:
		var scope={"农书":"每回合粮食产量","商书":"每回合产金","民书":"每回合新增人口，仍受人口上限约束"}
		return info+" · 仅提高任职城市的"+scope[item.key]+"。治理不消耗耐久"
	if f.has("shot"):return info+" · 获得射将，非神射武将基础伤害较低"
	if f.has("armor"):return info+" · 仅减少自身物理伤害，无法抵消计策"
	if f.has("move"):return info+" · 只改变武将单独行动，不改变部队和水运"
	if f.has("guard"):return info+" · 斩将时减轻敌方护卫反击"
	if f.has("wit"):return info+" · 每条计策仍限每战一次"
	return info

func roster(s,side):
	var names=[]
	for a in s.armies.values():
		if a.side==side:names.append_array(a.names)
	for c in s.cities.values():
		if c.side==side:names.append_array(c.pool)
	return names.filter(func(n):return n in s.heroes and s.heroes[n].status not in ["阵亡","被俘"])

func create(st,key,q):
	st.gear_serial+=1
	return {id=st.gear_serial,key=key,q=q,left=LIFE[q]}

func governors(s,side):
	var towns={}
	for c in s.cities.values():
		if c.side==side and c.type=="city" and s.economy.governed(s,c):towns[c.gov]=c
	return towns

func init(s):
	var st=s.state
	if not st.has("vaults"):init_vaults(s)
	if s.eras.year_of(st)=="legacy" or st.get("civic_grant",false):return
	# A single starter per surviving faction, including saves from before civic books.
	st.civic_grant=true
	for side in st.vaults:
		if side in st.defeated:continue
		var d=s.corps.db.cities[s.cfg.starts[side].capital]
		var farm=d.get("agri",0)
		var trade=d.get("commerce",0)
		var kind="农书" if farm>trade else "商书" if trade>farm else "民书"
		st.vaults[side].append(create(st,kind,0))

func init_vaults(s):
	var st=s.state
	st.vaults={}
	st.gear_serial=0
	st.heirlooms={}
	st.forged_day=st.day
	st.gear_seed=st.get("seed_state",s.rng.state)
	for side in s.cfg.starts:st.vaults[side]=[]
	for n in s.heroes:
		var u=s.heroes[n]
		if u.get("kit",0) in [1,2,3] and u.status not in ["阵亡","被俘"]:
			var item=create(st,LEGACY.keys()[u.kit-1],1)
			u.loadout[slot(item)]=item
		u.erase("kit")
		u.erase("kit_day")
		s.growth.refresh(n,u)
	if s.eras.year_of(st)=="legacy":return
	var hosts={"赤兔马":{"190":"董卓","196":"吕布","228":"关羽"}[st.era],
		"青釭剑":"赵云" if st.era=="228" else "夏侯恩",
		"孙子兵法":{"190":"孙坚","196":"孙策","228":"孙权"}[st.era],
		"太平要术":"@shao" if st.era!="228" else "@wei",
		"藤甲":"孟获" if st.era=="228" else "@yan" if st.era=="190" else "@zhang"}
	if st.era=="228":
		hosts["爪黄飞电"]="@wei"
		hosts["方天画戟"]="@wei"
	for key in RELICS:
		var n=hosts.get(key,RELICS[key][1])
		if n in st.pending_debuts:
			st.heirlooms[key]=n
			continue
		grant(s,key,n)

func grant(s,key,n):
	var st=s.state
	var owner=n.trim_prefix("@") if n.begins_with("@") else ""
	if owner in st.vaults and owner not in st.defeated:
		st.vaults[owner].append(create(st,key,3))
	elif n in s.heroes and s.heroes[n].status not in ["阵亡","被俘"]:
		var u=s.heroes[n]
		var item=create(st,key,3)
		var k=slot(item)
		if not u.loadout.has(k):
			u.loadout[k]=item
			s.growth.refresh(n,u)
			return
		for side in s.cfg.starts:
			if n in roster(s,side):
				st.vaults[side].append(item)
				return

func debut(s,n):
	for key in s.state.get("heirlooms",{}).keys():
		if s.state.heirlooms[key]==n:
			s.state.heirlooms.erase(key)
			grant(s,key,n)

func valid(st,starts):
	if not st.get("civic_grant",false) is bool:return false
	if not st.has("vaults"):
		if st.has("gear_serial"):return false
		for u in st.heroes.values():
			if not u is Dictionary or u.get("loadout",{})!={}:return false
		return true
	if not st.vaults is Dictionary or not st.get("gear_serial") is int or not st.get("gear_seed") is int or not st.get("forged_day") is int or not st.get("heirlooms") is Dictionary:return false
	if st.vaults.size()!=starts.size():return false
	var seen={}
	var unique={}
	for key in st.heirlooms:
		if key not in RELICS or st.heirlooms[key] not in st.get("pending_debuts",{}):return false
		unique[key]=true
	for side in starts:
		if not st.vaults.get(side) is Array:return false
		for item in st.vaults[side]:
			if not valid_item(item,seen,unique,st.gear_serial):return false
	for u in st.heroes.values():
		if not u is Dictionary or not u.get("loadout",{}) is Dictionary:return false
		for k in u.get("loadout",{}):
			var item=u.loadout[k]
			if not valid_item(item,seen,unique,st.gear_serial) or slot(item)!=k:return false
	return true

func valid_item(item,seen,unique,last):
	if not item is Dictionary or not item.get("id") is int or item.id<1 or item.id>last or item.id in seen:return false
	if not item.get("q") is int or item.q<0 or item.q>3 or not item.get("left") is int or not item.get("key") is String:return false
	seen[item.id]=true
	if item.q<3:return (item.key in KIND or item.key in LEGACY) and item.left>0 and item.left<=LIFE[item.q]
	if item.key not in RELICS or item.key in unique or item.left!=-1:return false
	unique[item.key]=true
	return true

func unlocked(s):
	return s.player in s.state.vaults and not s.state.ends and not s.event and not s.encounter.pending

func swap(s,n,k,id):
	if not unlocked(s) or k not in range(4) or n not in roster(s,s.player):return false
	var items=s.state.vaults[s.player]
	var u=s.heroes[n]
	var old=u.loadout.get(k)
	if id:
		var index=items.find_custom(func(i):return i.id==id and slot(i)==k)
		if index<0:return false
		u.loadout[k]=items.pop_at(index)
	elif old:u.loadout.erase(k)
	else:return false
	if old:items.append(old)
	s.growth.refresh(n,u)
	return true

func assign(s,side):
	if side==s.player and not unlocked(s):return 0
	var items=s.state.vaults[side]
	var names=roster(s,side)
	var count=0
	var towns=governors(s,side)
	var stock=items.duplicate()
	stock.sort_custom(func(a,b):return a.q>b.q)
	for item in stock:
		if side==s.player and item.q>=2:continue
		var k=slot(item)
		var best=""
		var score=-1
		for n in names:
			var u=s.heroes[n]
			if k in u.loadout or (item.key in CIVIC and n not in towns):continue
			var value=u.wit if k==3 else u.war
			if item.key in CIVIC:
				var c=towns[n]
				var z=s.economy.limits(c)
				if item.key=="民书" and (c.pop>=z.pop or s.economy.city_focus(s,c)=="征兵"):continue
				value=z.crop if item.key=="农书" else z.coin if item.key=="商书" else z.pop-c.pop
			if value>score:
				score=value
				best=n
		if best:
			items.erase(item)
			s.heroes[best].loadout[k]=item
			s.growth.refresh(best,s.heroes[best])
			count+=1
	return count

const CHANCE=[0,1,2,3,5,8]
const QUALITY_ROLL=[[0,0],[90,100],[90,100],[75,98],[60,95],[45,90]]
const POOLS=[["刀","枪","剑","铁甲"],["弓","木甲","枪"],["马"],["兵书","剑","商书"],["农书","民书"]]
func rate(stars,idle):
	return CHANCE[stars]*(1. if idle<=10 else .5 if idle<=20 else .2 if idle<=30 else 0.)

func produce(s,c,idle,rng):
	if c.type!="city":return {}
	var d=s.corps.db.cities[c.id]
	var stars=[int(d.iron),int(d.wood),int(d.horses),int(d.commerce),int(d.agri)]
	var weights=PackedFloat32Array(stars)
	weights[2]+=d.agri*.15+d.get("pasture",0)*.25
	var ix=rng.rand_weighted(weights)
	var level=clampi(stars[ix],1,5)
	if rng.randf()*100.>=rate(level,idle):return {}
	var roll=rng.randi_range(0,99)
	var q=int(roll>=QUALITY_ROLL[level][0])+int(roll>=QUALITY_ROLL[level][1])
	var pool=POOLS[ix]
	return create(s.state,pool[rng.randi_range(0,pool.size()-1)],q)

func daily(s):
	var st=s.state
	if st.day<=st.forged_day:return
	st.forged_day=st.day
	var rng=RandomNumberGenerator.new()
	rng.state=st.gear_seed
	var idle={}
	for side in st.vaults:idle[side]=st.vaults[side].filter(func(i):return i.q<3).size()
	for c in s.cities.values():
		if c.side not in idle or idle[c.side]>30:continue
		var item=produce(s,c,idle[c.side],rng)
		if not item:continue
		st.vaults[c.side].append(item)
		idle[c.side]+=1
		if c.side==s.player:s.bulletin(c.p,"内政",c.title+"献上"+QUALITY[item.q]+title(item)+"，已入宝库")
	st.gear_seed=rng.state
	for side in st.vaults:
		if side!=s.player and st.vaults[side] and side not in st.defeated:assign(s,side)

# Resolve once, before visibility can suppress the report. Benched captives
# forfeit equipment too, but only participants pay a battle of durability.
func settle(s,e,left,right):
	if e.has("gear_result"):return
	var result={broken=[],taken=[],inherited=[]}
	e.gear_result=result
	var winner=left if e.win else right
	var loser=right if e.win else left
	var st=s.state
	var fought={}
	var fates=e.get("fates",{}).duplicate()
	if not e.has("escape_result") and e.get("own",1)>0 and e.get("other",1)>0:
		for n in e.left:fought[n]=left
		for n in e.right:fought[n]=right
		for r in e.get("manual",{}).get("aids",e.get("aids",[])):
			if not r.get("on",true):continue
			for n in r.names:fought[n]="" if r.get("allied",false) else left if r.side==0 else right
			fates.merge(r.get("fates",{}),true)
	var targets=fought.duplicate()
	for n in fates:targets[n]=true
	for n in targets:
		if n not in s.heroes:continue
		var u=s.heroes[n]
		var loot=fates.get(n,{}).get("status","") in ["阵亡","被俘"] and winner in st.vaults
		var changed=false
		for k in u.loadout.keys():
			var item=u.loadout[k]
			if n in fought and item.q<3:item.left-=1
			if item.left==0:
				if fought.get(n)==s.player:result.broken.append(n+"·"+title(item))
			elif loot:
				st.vaults[winner].append(item)
				if winner==s.player:result.taken.append(title(item))
			else:continue
			u.loadout.erase(k)
			changed=true
		if changed:s.growth.refresh(n,u)
	if loser in st.vaults and winner in st.vaults and winner!=loser and s.total(loser)==0:
		for item in st.vaults[loser]:
			if winner==s.player:result.inherited.append(title(item))
			st.vaults[winner].append(item)
		st.vaults[loser].clear()
	for key in result:
		var names=result[key]
		if names:s.bulletin(e.p,"内政",{"broken":"战损","taken":"缴获","inherited":"接收宝库"}[key]+"  "+"、".join(names.slice(0,4))+(" 等%d件"%names.size() if names.size()>4 else ""))
