extends RefCounted
# Only the selected inventory id and navigation belong to the UI.
# Armory remains the sole authority for ownership, swaps and stat changes.
const Gear=preload("res://game/strategy/armory.gd")
const COUNT=4
var origin=""
var slot=0
var page=0
var selected=-1
var notice=""
var names=[]
var in_growth=false

func reset(k):
	slot=k
	page=0
	selected=-1
	notice=""

func open(g):
	var s=g.sim
	if g.panel not in ["","武将","宝库","己方武将"] or g.turns.active or g.rts or not s.armory.unlocked(s):return
	origin=g.panel
	if origin=="己方武将":
		names=g.hud.ranks.own_rows(g.hud).map(func(row):return row.name)
	else:
		var places=g.hud.officer_places(false)
		var own=s.armory.roster(s,s.player)
		names=g.hud.sorted_names(places.keys(),"book",places).filter(func(n):return n in own)
		if origin=="武将" and g.hero in places and g.hero not in own:names=[g.hero]
	var hero=g.hero
	if origin=="宝库":hero=g.hud.vault.hero
	if origin=="":
		hero=""
		for id in g.selected:
			var a=s.armies.get(id)
			if a and a.side==s.player and a.names:
				hero=a.names[0]
				break
	if not names:
		s.msg("暂无可以查看的武将")
		return
	g.hero=hero if hero in names else names[0]
	g.panel="人物"
	in_growth=false
	reset(0)

func stock(s):
	var out=s.state.vaults.get(s.player,[]).filter(func(i):return Gear.slot(i)==slot)
	out.sort_custom(func(a,b):return a.q>b.q if a.q!=b.q else a.id<b.id)
	return out

func chosen(s):
	for item in s.state.vaults.get(s.player,[]):
		if item.id==selected and Gear.slot(item)==slot:return item
	return null

func can_edit(g):
	var s=g.sim
	return not g.turns.active and not g.rts and s.armory.unlocked(s) and g.hero in s.armory.roster(s,s.player)

func handle(g,key):
	if key=="人物":
		open(g)
		return true
	if g.panel=="成长" and in_growth and key in ["返回武将","返回人物"]:
		g.panel="人物"
		in_growth=false
		return true
	if g.panel!="人物":return false
	var s=g.sim
	if key in ["关闭","人物返回","武将录"]:
		g.panel="武将" if key=="武将录" else origin
		if g.panel=="武将":g.seek_hero=true
		if g.panel=="己方武将":
			var index=g.hud.ranks.own_rows(g.hud).find_custom(func(row):return row.name==g.hero)
			g.page=maxi(0,index)/g.hud.ranks.PAGE
		if g.panel=="宝库":
			var v=g.hud.vault
			v.hero=g.hero
			v.people=maxi(0,s.armory.roster(s,s.player).find(g.hero))/8
			v.notice=""
		reset(0)
		return true
	if key=="成长详情":
		in_growth=true
		g.panel="成长"
		reset(0)
		return true
	if key in ["上个人物","下个人物"] and names.size()>1:
		g.hero=names[posmod(names.find(g.hero)+(1 if key=="下个人物" else -1),names.size())]
		reset(slot)
		return true
	if not can_edit(g):return true
	var op=key.get_slice("/",0)
	var arg=key.get_slice("/",1)
	var number=int(arg) if arg.is_valid_int() else -1
	match op:
		"人物部位":
			if number in range(4):reset(number)
		"人物翻页":
			if number>=0 and number*COUNT<stock(s).size():
				page=number
				selected=-1
				notice=""
		"人物比较":
			selected=number
			if not chosen(s):selected=-1
			notice=""
		"人物换装","人物卸下":
			var old=s.heroes[g.hero].loadout.get(slot)
			var remove=op=="人物卸下"
			var item=chosen(s)
			if remove:
				if not old or old.id!=number:return true
			elif not item or item.id!=number:return true
			if s.armory.swap(s,g.hero,slot,0 if remove else number):
				s.revision+=1
				selected=-1
				notice="已卸下"+Gear.title(old)+"，已归库" if remove else "已装备"+Gear.title(item)+("，"+Gear.title(old)+"已归库" if old else "")
	return true

func effects(i):
	if not i:return {}
	if i.key in Gear.CIVIC:return {i.key:Gear.CIVIC_RATE[i.q]}
	return Gear.effects(i)

# Signs come from the game description, e.g. less incoming damage is good.
func diff(old,item):
	var a=effects(old)
	var b=effects(item)
	var keys=a.keys()
	for k in b:
		if k not in keys:keys.append(k)
	var out=[]
	for k in keys:
		var d=b.get(k,0)-a.get(k,0)
		if not d:continue
		var label=Gear.LABELS.get(k,Gear.CIVIC.get(k,""))
		var unit="" if k in ["war","wit","politics","move","def"] else "%"
		var v=-d if k in ["guard","armor","evade"] else d
		var desc=label+("%+d"%v)+unit
		if k=="flammable":desc="新增惧火" if d>0 else "移除惧火"
		out.append([desc,d<0 if k=="flammable" else d>0])
	return out

func draw(h):
	var g=h.g
	var s=h.s
	var n=g.hero
	if n not in s.heroes:
		g.panel=""
		return
	var u=s.heroes[n]
	var editable=can_edit(g)
	var towns=s.armory.governors(s,s.player)
	var place=towns[n].title+"太守" if n in towns else h.officer_places(false).get(n,"")
	var sys=s.growth
	var p=sys.profile(n)
	h.window("人物",112)
	h.button(290,133,91,"上一人","上个人物",h.pale,names.size()>1)
	h.center(441,141,"%d / %d"%[names.find(n)+1,names.size()],16,h.gold)
	h.button(501,133,91,"下一人","下个人物",h.pale,names.size()>1)
	h.button(879,133,121,"成长详情","成长详情",h.pale)
	var back={"宝库":"返回宝库","己方武将":"返回列表"}
	h.button(1010,133,135,back.get(origin,"武将录"),"人物返回" if origin in back else "武将录",h.jade)
	h.skin("quiet",177,203,243,458)
	h.portrait(n,194,219,209)
	h.center(298,441,n,26,h.gold)
	h.center(298,479,"%s  ·  %s"%[place,u.status],16,h.mist)
	h.center(298,511,"等级 %d     忠诚 %d"%[u.level,u.loyal],17,h.white)
	for i in 3:
		var y=548+36*i
		var limit=[100,u.max_energy,sys.need(u)][i]
		var val=[h.health(u),h.stamina(u),u.xp][i]
		var full=i==2 and u.level>=sys.MAX_LEVEL
		h.text(194,y,["健康","体力","经验"][i],15,h.mist)
		h.center(350,y,"满级" if full else "%d / %d"%[val,limit],15,h.white)
		h.gauge(194,y+23,209,6,limit if full else val,limit,[h.HP,h.STAMINA,h.amber][i])
	h.title(442,205,"能力",21)
	h.text(532,208,"带兵上限  %d 兵"%sys.troop_limit(u),17,h.gold)
	for j in 5:
		var x=476+j*73
		var attr=sys.data.fields[j]
		h.center(x,246,["武力","统率","智力","政治","魅力"][j],15,h.mist)
		h.center(x,268,u[attr],23,h.gold if u[attr]>=90 else h.white)
		if attr=="lead":h.explain(Rect2(x-33,243,66,53),"统率影响战力，每点可带 50 兵。多将带兵上限相加。")
		var bonus=Gear.bonus(u).get(attr,0)
		if bonus:h.explain(Rect2(x-33,243,66,53),"含装备加成 +%d"%bonus)
	h.text(444,307,"天赋  "+p.skill+"  ·  "+(sys.SKILL[p.skill]+" +%d"%sys.passive(u) if sys.passive(u) else "3 级生效"),16,h.amber)
	h.title(442,344,"随身装备",20)
	h.text(664,349,"已穿戴 %d / 4"%u.loadout.size(),15,h.muted)
	for k in 4:
		var item=u.loadout.get(k)
		var y=382+70*k
		var rect=Rect2(440,y,367,65)
		var hot=h.control(rect,"人物部位/"+str(k),editable)
		h.skin("select" if slot==k or hot else "quiet",440,y,367,65)
		if k==slot:h.draw_rect(Rect2(440,y+3,4,59),h.gold)
		h.text(455,y+8,Gear.SLOTS[k],16,h.muted)
		h.text(509,y+6,Gear.title(item) if item else "未装备",18,Color(Gear.COLORS[item.q]) if item else h.mist)
		if item:
			h.text(741,y+8,Gear.QUALITY[item.q],15,Color(Gear.COLORS[item.q]))
			h.text(455,y+35,h.vault.worn_detail(item,n,towns),15,h.white,341)
			h.explain(rect,Gear.hint(item))
		elif editable:h.text(455,y+36,"选择此部位查看可用装备",14,h.muted)
	h.skin("quiet",825,203,437,458)
	if not editable:
		h.center(1043,377,"仅可查看",22,h.gold)
		h.center(1043,424,"只能为己方在役武将更换装备",16,h.mist)
		return
	draw_stock(h,u,towns)

func draw_stock(h,u,towns):
	var s=h.s
	var items=stock(s)
	var pages=maxi(1,ceili(float(items.size())/COUNT))
	page=clampi(page,0,pages-1)
	var old=u.loadout.get(slot)
	h.title(842,213,"宝库  ·  "+Gear.SLOTS[slot],20)
	h.button(1042,211,59,"上页","人物翻页/"+str(page-1),h.pale,page>0,32)
	h.center(1145,216,"%d / %d"%[page+1,pages],15,h.mist)
	h.button(1189,211,58,"下页","人物翻页/"+str(page+1),h.pale,page+1<pages,32)
	for j in mini(COUNT,items.size()-page*COUNT):
		var i=items[j+page*COUNT]
		var y=255+j*60
		var rect=Rect2(839,y,409,56)
		var hot=h.control(rect,"人物比较/"+str(i.id))
		h.skin("select" if selected==i.id or hot else "quiet",839,y,409,56)
		if selected==i.id:h.draw_rect(Rect2(839,y+3,4,50),h.gold)
		h.text(852,y+4,Gear.title(i),17,Color(Gear.COLORS[i.q]))
		h.text(852,y+29,Gear.detail(i),15,h.mist,375)
		h.text(1189,y+5,Gear.QUALITY[i.q],15,Color(Gear.COLORS[i.q]))
		h.explain(rect,Gear.hint(i))
	if not items:
		h.center(1043,341,"暂无可换的"+Gear.SLOTS[slot],20,h.gold)
		h.center(1043,384,"可通过城池献宝或战场缴获获得",15,h.muted)
	h.draw_line(Vector2(842,501),Vector2(1245,501),h.hair)
	var pick=chosen(s)
	if pick:
		var delta=diff(old,pick)
		h.text(846,512,"换装后",16,h.gold)
		if not delta:h.text(936,512,"效果相同",16,h.mist)
		for j in delta.size():
			h.text(926+155*(j%2),512+24*int(j/2),delta[j][0],15,Color("93e4bd") if delta[j][1] else h.coral)
		if pick.key in Gear.CIVIC and h.g.hero not in towns:
			h.text(846,567,"任太守后生效",15,h.amber)
		else:h.text(846,567,Gear.title(old)+" 将归还宝库" if old else "将装备"+Gear.title(pick),15,h.muted)
	else:
		h.center(1043,530,notice if notice else "选择库中装备，查看换装变化" if items else "卸下的装备将存入势力宝库",16,h.gold if notice else h.muted)
	h.button(842,602,133,"卸下","人物卸下/"+str(old.id if old else -1),h.pale,old!=null,42)
	h.button(986,602,259,"确认替换" if old else "确认装备","人物换装/"+str(selected),h.jade,pick!=null,42)
