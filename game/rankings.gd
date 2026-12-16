extends RefCounted

const PEOPLE=[["武将","name",304],["势力","side",395],["等级","level",458],["武力","war",518],["统率","lead",578],["智力","wit",638],["政治","politics",698],["魅力","charm",758],["忠诚","loyal",818],["统军","command",889],["健康","hp",968],["体力","energy",1046],["驻地 / 队伍","place",1172]]
const CITIES=[["城池","name",277],["势力","side",357],["太守","governor",436],["人口","pop",536],["净金","net",639],["净粮","harvest",728],["战马","horses",813],["铁矿","iron",891],["木材","wood",969],["预备兵","guard",1072],["城防","wall",1193]]
const SIDES=["","wei","shu","wu","other"]
var faction=""
var field="level"
var desc=true
func action(g,k):
	if k in ["全国武将","全国城池"]:
		if g.panel not in ["全国武将","全国城池"] or faction=="other":faction=""
		g.panel=k
		desc=true
		field="level" if k=="全国武将" else "pop"
	elif k.begins_with("细作/"):faction=k.get_slice("/",1)
	elif k.begins_with("榜序/"):
		var col=k.get_slice("/",1)
		desc=not desc if field==col else col not in ["name","side","place"]
		field=col
	elif k.begins_with("查城/"):
		g.open_city(int(k.get_slice("/",1)))
		return true
	else:return false
	g.page=0
	return true

func rows(h,people):
	var s=h.s
	var result=[]
	var posts={}
	for c in s.cities.values():
		if people:
			for n in c.pool:posts[n]=[c.side,c.title]
			for n in c.captives:posts[n]=["other",c.title+" · 被俘"]
		elif not faction or c.side==faction:
			var site=s.economy.sites[c.id]
			var row=c.duplicate()
			var book=s.economy.ledger(s,c)
			var profile=s.corps.db.cities[c.id]
			row.merge({net=book.gold,name=c.title,governor=c.gov if c.gov else "—",harvest=book.food,horses=profile.horses,iron=profile.iron,wood=profile.wood})
			result.append(row)
	if people:
		for a in s.armies.values():
			for n in a.names:posts[n]=[a.side,a.names[0]+"队"]
		for n in s.heroes:
			var row=s.heroes[n].duplicate()
			var post=posts.get(n,["other","在野" if n in s.state.ready else row.status])
			if faction and post[0]!=faction:continue
			row.merge({name=n,side=post[0],place=post[1],hp=h.health(row)})
			row.energy=h.stamina(row)
			result.append(row)
	result.sort_custom(func(a,b):
		if a[field]==b[field]:return a.name<b.name
		return a[field]>b[field] if desc else a[field]<b[field])
	return result

func draw(h):
	var g=h.g
	var people=g.panel=="全国武将"
	var data=rows(h,people)
	var cols=PEOPLE if people else CITIES
	h.window("细作情报" if people else "城池总览",112)
	if not people:h.button(602,133,103,"全境择优","全境择优",h.jade)
	h.button(330,133,126,"武将榜","全国武将",h.jade if people else h.pale)
	h.button(465,133,126,"城池榜","全国城池",h.pale if people else h.jade)
	for j in (5 if people else 4):
		h.button(714+84*j,133,78,["全部","魏","蜀","吴","其他"][j],"细作/"+SIDES[j],h.jade if SIDES[j]==faction else h.pale)
	h.center(202,198,"排名",15,h.muted)
	for j in cols.size():
		var col=cols[j]
		var left=(cols[j-1][2]+col[2])*.5 if j else 232
		var right=(cols[j+1][2]+col[2])*.5 if j+1<cols.size() else 1260
		var rect=Rect2(left,189,right-left,38)
		h.buttons.append([rect,"榜序/"+col[1]])
		h.explain(rect,"按"+col[0]+"排序，再点一次反向")
		var active=field==col[1]
		if rect.has_point(g.mouse) or active:h.draw_rect(rect,h.jade)
		h.center(col[2],198,col[0]+((" ↓" if desc else " ↑") if active else ""),15,h.gold if active else h.white)
	var pages=maxi(1,ceili(data.size()/8.0))
	g.page=clampi(g.page,0,pages-1)
	if not data:h.center(720,394,"暂无符合条件的情报",20,h.muted)
	for i in mini(8,data.size()-g.page*8):
		var rank=g.page*8+i
		var row=data[rank]
		var y=231+i*48
		var rect=Rect2(178,y,1084,46)
		h.draw_rect(rect,h.pale if rect.has_point(g.mouse) else Color("182c35") if i%2==0 else Color("13242c"))
		h.center(202,y+11,str(rank+1),17,h.gold if rank<3 else h.muted)
		if people:
			h.portrait(row.name,235,y+5,36)
			h.explain(rect,("名将 · " if row.name in h.s.economy.rules.renowned else "")+"%s · %s    健康 %d / 100    体力 %d / %d"%[row.name,row.status,row.hp,row.energy,row.max_energy])
		else:
			h.buttons.append([rect,"查城/"+str(row.p)])
			var site=h.s.economy.sites[row.id]
			h.explain(rect,site.region+" · "+row.name+"  "+site.trait+"    点击查看城池与兵源")
		for col in cols:
			var key=col[1]
			var v=str(row[key])
			if key=="side":v=h.s.cfg.factions.get(row.side,"—")
			if key in ["biz","agri"]:v+="%"
			var x=col[2]+(10 if people and key=="name" else 0)
			var bar=key in ["hp","energy"]
			h.center(x,y+(5 if bar else 11),v,16,h.gold if key==field else h.white)
			if bar:h.gauge(x-29,y+31,58,6,row[key],100 if key=="hp" else row.max_energy,h.HP if key=="hp" else h.STAMINA)
	h.officer_footer(pages)
	h.text(185,648,"共 %d %s   ·   点击表头排序"%[data.size(),"人" if people else "处"],16,h.muted)
	h.text(955,648,"其他含在野、被俘及阵亡将领" if people else "特产 0 至 5 星 · 点行查城",15,h.muted)
