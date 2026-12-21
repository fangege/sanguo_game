extends RefCounted

const PEOPLE=[["武将","name",304],["势力","side",395],["等级","level",458],["武力","war",518],["统率","lead",578],["智力","wit",638],["政治","politics",698],["魅力","charm",758],["忠诚","loyal",818],["统军","command",889],["健康","hp",968],["体力","energy",1046],["驻地 / 队伍","place",1172]]
const CITIES=[["城池","name",277],["势力","side",357],["太守","governor",436],["人口","pop",536],["净金","net",639],["净粮","harvest",728],["战马","horses",813],["铁矿","iron",891],["木材","wood",969],["预备兵","guard",1072],["城防","wall",1193]]

var faction=""
var field="level"
var desc=true
func action(g,k):
	if k=="势力地图":
		g.panel=k
		faction=""
	elif k.begins_with("辖区/"):
		g.panel="全国城池"
		field="pop"
		desc=true
		faction=k.get_slice("/",1)
	elif k in ["全国武将","全国城池"]:
		if g.panel not in ["全国武将","全国城池"] or faction=="other":faction=""
		g.panel=k
		desc=true
		field="level" if k=="全国武将" else "pop"
	elif k.begins_with("筛国/"):
		var options=[""]+g.sim.cfg.starts.keys()
		if g.panel=="全国武将":options.append("other")
		faction=options[posmod(options.find(faction)+int(k.get_slice("/",1)),options.size())]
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
		if not s.sight.seen(c.p):continue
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
			if not s.sight.army(s,a):continue
			for n in a.names:posts[n]=[a.side,a.names[0]+"队"]
		for n in s.heroes:
			if s.sight.enabled and n not in posts and n not in s.recruits.available(s,s.player):continue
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
	var map_view=g.panel=="势力地图"
	h.window("可见情报" if h.s.sight.enabled else "细作情报",112)
	h.button(330,133,126,"武将榜","全国武将",h.jade if people else h.pale)
	h.button(465,133,126,"城池榜","全国城池",h.jade if not people and not map_view else h.pale)
	h.button(602,133,103,"势力地图","势力地图",h.jade if map_view else h.pale)
	if map_view:
		territory(h)
		return
	var data=rows(h,people)
	var cols=PEOPLE if people else CITIES
	if not people:h.button(1049,133,103,"全境择优","全境择优",h.jade)
	if h.s.cfg.starts.size()==3:
		var sides=["","wei","shu","wu","other"]
		for j in (5 if people else 4):
			h.button(714+84*j,133,78,["全部","魏","蜀","吴","其他"][j],"细作/"+sides[j],h.jade if sides[j]==faction else h.pale)
	else:
		h.button(714,133,64,"全部","细作/",h.jade if not faction else h.pale)
		h.button(784,133,46,"‹","筛国/-1")
		h.button(836,133,145,"全部势力" if not faction else "其他" if faction=="other" else h.s.side_name(faction),"筛国/1",h.jade)
		h.button(987,133,46,"›","筛国/1")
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
			if key=="side":v=h.s.side_name(row.side) if row.side!="other" else "—"
			if key in ["biz","agri"]:v+="%"
			var x=col[2]+(10 if people and key=="name" else 0)
			var bar=key in ["hp","energy"]
			h.center(x,y+(5 if bar else 11),v,16,h.gold if key==field else h.white)
			if bar:h.gauge(x-29,y+31,58,6,row[key],100 if key=="hp" else row.max_energy,h.HP if key=="hp" else h.STAMINA)
	h.officer_footer(pages)
	h.text(185,648,"共 %d %s   ·   点击表头排序"%[data.size(),"人" if people else "处"],16,h.muted)
	h.text(955,648,"其他含在野、被俘及阵亡将领" if people else "特产 0 至 5 星 · 点行查城",15,h.muted)

func totals(s):
	var result={}
	for side in s.cfg.starts:
		result[side]={sites=0,cities=0,pop=0,officers={},troops=0}
	for c in s.cities.values():
		if not s.sight.seen(c.p):continue
		var r=result[c.side]
		r.sites+=1
		r.cities+=int(c.type=="city")
		r.pop+=c.pop
		r.troops+=c.guard
		for n in c.pool:r.officers[n]=true
	for a in s.armies.values():
		if not s.sight.army(s,a):continue
		var r=result[a.side]
		r.troops+=a.men
		for n in a.names:r.officers[n]=true
	for p in s.state.fords:
		if not s.sight.seen(p):continue
		var ford=s.state.fords[p]
		if ford.side in result:result[ford.side].troops+=ford.men
	return result

func territory(h):
	var s=h.s
	var stats=totals(s)
	var area=Rect2(180,216,720,370)
	h.layout()
	h.draw_texture_rect(h.realm,area,false,h.atlas_tint)
	h.g.world.fog_map.overlay(h,area)
	var colors={}
	var sides=s.cfg.starts.keys()
	for side in sides:
		var ink=h.Insignia.tint(side)
		for swatch in h.Insignia.SWATCH:
			if ink not in colors.values():break
			ink=Color(swatch)
		colors[side]=ink
	var hover=""
	var step=mini(74,int(391./sides.size()))
	for col in [[970,"势力"],[1031,"据点"],[1092,"人口"],[1158,"将领"],[1215,"兵力"]]:h.center(col[0],195,col[1],14,h.gold)
	for j in sides.size():
		var side=sides[j]
		var r=stats[side]
		var y=222+j*step
		var card=Rect2(921,y,334,step-2)
		var active=card.has_point(h.g.mouse)
		if active:hover=side
		h.buttons.append([card,"辖区/"+side])
		h.draw_rect(card,Color(colors[side],.38 if active else .14))
		h.draw_rect(Rect2(921,y,6,step-2),colors[side])
		var line=y+(step-24)*.5
		h.center(970,line,s.side_name(side),15,h.gold if s.player==side else h.white)
		h.center(1031,line,str(r.sites),15)
		h.center(1092,line,str(r.pop),14)
		h.center(1158,line,str(r.officers.size()),14)
		h.center(1215,line,str(r.troops),14)
		h.explain(card,"%s · %d 城 %d 港关 · 点击查看辖区"%[s.side_name(side),r.cities,r.sites-r.cities])
	for c in s.cities.values():
		if not s.sight.seen(c.p):continue
		var color=colors[c.side]
		for outline in h.domains[c.p]:
			if outline.size()<3:continue
			var points=PackedVector2Array()
			for p in outline:points.append(area.position+p*.5)
			h.draw_colored_polygon(points,Color(color,.64 if not hover or hover==c.side else .12))
			h.draw_polyline(points,Color(h.charcoal,.35),1.,true)
	var closest=null
	var distance=11.
	for c in s.cities.values():
		if not s.sight.seen(c.p):continue
		var p=area.position+h.chart(s.point(c.p))*.5
		var size=5 if c.type=="city" else 3
		h.draw_circle(p,size+1,h.charcoal)
		h.draw_circle(p,size,colors[c.side])
		if c.id==s.cfg.starts[c.side].capital:
			h.draw_circle(p,9,h.paper,false,2.,true)
			h.print_name(p+Vector2(0,-20),c.title,15,h.charcoal)
		var d=p.distance_to(h.g.mouse)
		if d<distance:closest=c;distance=d
	if closest:
		var rect=Rect2(area.position+h.chart(s.point(closest.p))*.5-Vector2(11,11),Vector2(22,22))
		h.buttons.append([rect,"查城/"+str(closest.p)])
		h.explain(rect,"%s · %s军    人口 %d    驻军 %d    点击查城"%[closest.title,s.side_name(closest.side),closest.pop,closest.guard])
	h.center(540,603,"点击城点查看详情    ·    悬停势力高亮版图，点击查看辖区",16,h.gold)
	h.text(183,649,"仅统计我方与盟友视野内的据点、兵力及将领。未发现的势力显示为零。" if s.sight.enabled else "据点含城市、港口和关隘。将领按驻将与部队武将去重，不含俘虏。兵力含城内预备兵、部队和渡口守军。",16,h.mist)
