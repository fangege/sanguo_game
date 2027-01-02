extends RefCounted

const PEOPLE=[["武将","name",304],["势力","side",395],["等级","level",458],["武力","war",518],["统率 / 上限","lead",624],["智力","wit",727],["政治","politics",785],["魅力","charm",843],["忠诚","loyal",903],["健康","hp",968],["体力","energy",1046],["驻地 / 队伍","place",1172]]
const PAGE=8
const OWN=[["武将","name",306],["身份","role",392],["等级","level",453],["武力","war",517],["统率 / 上限","lead",612],["智力","wit",708],["政治","politics",772],["魅力","charm",836],["忠诚","loyal",900],["健康","hp",968],["体力","energy",1046],["驻地 / 队伍","place",1172]]
const CITIES=[["城池","name",268],["势力","side",348],["太守","governor",430],["人口","pop",515],
	["净金","net",598],["净粮","harvest",676],["存粮 / 仓容","grain_fill",790],
	["战马","horses",901],["铁矿","iron",964],["木材","wood",1027],["预备兵","guard",1110],["城防","wall",1208]]

var scope="全部"
var faction=""
var field="level"
var desc=true
func action(g,k):
	if k=="己方武将":
		g.panel=k
		scope="全部"
		field="war"
		desc=true
	elif g.panel=="己方武将" and k.begins_with("将籍/"):
		scope=k.get_slice("/",1)
	elif g.panel=="己方武将" and k.begins_with("查将/"):
		var name=k.get_slice("/",1)
		if own_rows(g.hud).any(func(row):return row.name==name):
			g.hero=name
			g.hud.person.open(g)
			g.hud.buttons.clear()
		return true
	elif k=="势力地图":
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
		var columns=OWN if g.panel=="己方武将" else PEOPLE if g.panel=="全国武将" else CITIES
		if not columns.any(func(c):return c[1]==col):return true
		desc=not desc if field==col else col not in ["name","side","place","role","grain_fill"]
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
	var books={} if people else s.economy.accounts(s,faction if faction else null)
	for c in s.cities.values():
		if not s.sight.seen(c.p):continue
		if people:
			for n in c.pool:posts[n]=[c.side,c.title]
			for n in c.captives:posts[n]=["other",c.title+" · 被俘"]
		elif not faction or c.side==faction:
			var row=c.duplicate()
			var book=books[c.p]
			# The siege reserve is the same granary. Posted squads keep their own bars.
			row.stored=c.grain+c.get("siege_food",0)
			row.grain_limit=book.capacity
			row.grain_fill=float(row.stored)/maxi(1,row.grain_limit)
			row.grain_low=row.stored<=maxi(0,-2*book.food)
			row.besieged=s.economy.modern and book.stage>0
			if row.besieged:
				row.defense_stock=s.war.stock(s,c)
				row.grain_low=row.defense_stock<=2*maxi(1,book.mouths+book.army)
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
	return ordered(result)

# Follow the equipment roster, independent of fog, captives and national filters.
func own_rows(h):
	var s=h.s
	var posts={}
	if scope!="随军":
		for c in s.cities.values():
			if c.side!=s.player:continue
			for n in c.pool:
				posts[n]=[c.title,"太守" if n==c.gov else "守将" if n in c.leaders else "驻将"]
	if scope!="驻将":
		for a in s.armies.values():
			if a.side!=s.player:continue
			for n in a.names:posts[n]=[a.names[0]+"队","主将" if n==a.names[0] else "随军"]
	var result=[]
	for n in s.armory.roster(s,s.player):
		if n not in posts:continue
		var u=s.heroes[n]
		result.append({name=n,place=posts[n][0],role=posts[n][1],level=u.level,war=u.war,lead=u.lead,
			wit=u.wit,politics=u.politics,charm=u.charm,loyal=u.loyal,status=u.status,
			hp=h.health(u),energy=h.stamina(u),max_energy=u.max_energy})
	return ordered(result)

func ordered(result):
	result.sort_custom(func(a,b):
		if a[field]==b[field]:return a.name<b.name
		return a[field]>b[field] if desc else a[field]<b[field])
	return result

func draw(h):
	var g=h.g
	if g.panel=="己方武将":
		h.window("己方武将",112)
		var tabs=["全部","驻将","随军"]
		for i in tabs.size():
			var tab=tabs[i]
			h.button(336+102*i,133,94,tab,"将籍/"+tab,h.jade if scope==tab else h.pale)
		h.button(882,133,113,"武将录","武将")
		h.button(1005,133,138,"全国武将榜","全国武将")
		table(h,own_rows(h),OWN,true,true)
		return
	var people=g.panel=="全国武将"
	var map_view=g.panel=="势力地图"
	h.window("可见情报" if h.s.sight.enabled else "细作情报",112)
	h.button(330,133,126,"武将榜","全国武将",h.jade if people else h.pale)
	h.button(465,133,126,"城池榜","全国城池",h.jade if not people and not map_view else h.pale)
	h.button(602,133,103,"势力地图","势力地图",h.jade if map_view else h.pale)
	if map_view:
		territory(h)
		return
	if h.s.cfg.starts.size()==3:
		var sides=["","wei","shu","wu","other"]
		for j in (5 if people else 4):
			h.button(714+84*j,133,78,["全部","魏","蜀","吴","其他"][j],"细作/"+sides[j],h.jade if sides[j]==faction else h.pale)
	else:
		h.button(714,133,64,"全部","细作/",h.jade if not faction else h.pale)
		h.button(784,133,46,"‹","筛国/-1")
		h.button(836,133,145,"全部势力" if not faction else "其他" if faction=="other" else h.s.side_name(faction),"筛国/1",h.jade)
		h.button(987,133,46,"›","筛国/1")
	table(h,rows(h,people),PEOPLE if people else CITIES,people)

func table(h,data,cols,people,own=false):
	var g=h.g
	h.center(202,198,"排名",15,h.muted)
	for j in cols.size():
		var col=cols[j]
		var left=(cols[j-1][2]+col[2])*.5 if j else 232
		var right=(cols[j+1][2]+col[2])*.5 if j+1<cols.size() else 1260
		var rect=Rect2(left,189,right-left,38)
		h.buttons.append([rect,"榜序/"+col[1]])
		h.explain(rect,"按仓库装满比例排序，首次从低到高，再点反向" if col[1]=="grain_fill" else "按"+col[0]+"排序，再点一次反向")
		var active=field==col[1]
		if rect.has_point(g.mouse) or active:h.draw_rect(rect,h.jade)
		h.center(col[2],198,col[0]+((" ↓" if desc else " ↑") if active else ""),15,h.gold if active else h.white)
	var pages=maxi(1,ceili(data.size()/float(PAGE)))
	g.page=clampi(g.page,0,pages-1)
	if not data:h.center(720,394,"暂无随军武将" if own and scope=="随军" else "暂无驻将" if own and scope=="驻将" else "暂无武将" if own else "暂无符合条件的情报",20,h.muted)
	for i in mini(PAGE,data.size()-g.page*PAGE):
		var rank=g.page*PAGE+i
		var row=data[rank]
		var y=231+i*48
		var rect=Rect2(178,y,1084,46)
		if own:
			h.buttons.append([rect,"查将/"+row.name])
			h.Art.row(h,rect,false,rect.has_point(g.mouse),i)
		else:h.draw_rect(rect,h.pale if rect.has_point(g.mouse) else Color("182c35") if i%2==0 else Color("13242c"))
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
			if key=="grain_fill":
				var cx=col[2]
				h.grain_meter(cx,y+4,116,row.stored,row.grain_limit,row.grain_low)
				var area=Rect2(cx-64,y,128,46)
				if not area.has_point(g.mouse):continue
				var info="%s · 城仓 %d / %d（%d%%）"%[row.name,row.stored,row.grain_limit,floori(row.grain_fill*100)]
				if row.besieged:
					var total=row.defense_stock
					info+="\n围城守粮 %d · 含驻队携粮 %d"%[total,total-row.stored]
				else:info+=" · 每轮净粮 %+d"%row.harvest
				h.explain(area,info)
				continue
			var v="—" if key=="pop" and row.get("type","")=="gate" else str(row[key])
			if key=="lead":v="%d / %d"%[row.lead,h.s.growth.troop_limit(row)]
			if key=="side":v=h.s.side_name(row.side) if row.side!="other" else "—"
			if key in ["biz","agri"]:v+="%"
			var x=col[2]+(10 if people and key=="name" else 0)
			var bar=key in ["hp","energy"]
			var color=h.gold if key==field else h.white
			if own and key=="name" and row.hp<100:color=h.coral
			var size=16
			if not people and key in ["name","side","governor","net","harvest"]:
				while size>12 and h.font.get_string_size(v,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>76:size-=1
			h.center(x,y+(5 if bar else 11)+(16-size)*.5,v,size,color)
			if bar:h.gauge(x-29,y+31,58,6,row[key],100 if key=="hp" else row.max_energy,h.HP if key=="hp" else h.STAMINA)
	h.officer_footer(pages)
	h.text(185,648,"共 %d %s   ·   点击表头排序"%[data.size(),"人" if people else "处"],16,h.muted)
	if own:h.text(966,648,"点武将查看详情    ·    红名为负伤",15,h.muted)
	elif people:h.button(1064,640,184,"己方武将","己方武将",h.jade)
	else:h.text(955,648,"特产 0 至 5 星 · 点行查城",15,h.muted)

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

const AREA=Rect2(180,216,720,370)
const INK=Color("1a343a")
var captions={}
var caption_key=[]
func badge(h,p,tint,kind,big):
	var r=5. if big else 3.4 if kind=="city" else 3.
	if big:
		h.draw_circle(p,9.,Color("4a2c1a63"),true,-1,true)
		h.draw_circle(p,8.,h.paper,true,-1,true)
		h.draw_circle(p,8.,Color("83552f"),false,1.,true)
	if kind=="gate":
		var diamond=PackedVector2Array([p+Vector2.UP*4.5,p+Vector2.RIGHT*4.5,p+Vector2.DOWN*4.5,p+Vector2.LEFT*4.5])
		h.draw_colored_polygon(diamond,tint)
		diamond.append(diamond[0])
		h.draw_polyline(diamond,INK,1.35,true)
	elif kind=="port":
		h.draw_circle(p,4.,INK,true,-1,true)
		h.draw_circle(p,2.9,h.paper,true,-1,true)
		h.draw_circle(p,1.9,tint,true,-1,true)
	else:
		h.draw_circle(p,r+1.4,INK,true,-1,true)
		h.draw_circle(p,r,tint,true,-1,true)
		if big:h.draw_circle(p,1.65,h.paper,true,-1,true)

func place_caption(h,c,p,used):
	var size=Vector2(h.font.get_string_size(c.title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+8,19)
	var best=INF
	var label=Rect2()
	# Search a ring around each seat, preferring short, unobstructed leaders.
	for dy in [0,-21,21,-12,12,-30,30,-40,40,-53,53,-66,66,-79,79]:
		for dx in [0,-10,10,-20,20,-31,31,-43,43,-55,55,-66,66,-80,80]:
			var mid=(p+Vector2(dx,dy)).round()
			var rect=Rect2(mid-size*.5,size)
			var score=p.distance_to(mid)+absf(dx)*.12
			if score>=best or not AREA.grow(-3).encloses(rect):continue
			var clear=true
			for r in used:
				if rect.intersects(r):
					clear=false
					break
				if r.has_point(p):continue
				var on_line=Geometry2D.get_closest_point_to_segment(r.get_center(),p,mid)
				if r.has_point(on_line):score+=28.
			if clear and score<best:
				label=rect
				best=score
	if not label.has_area():return
	used.append(label.grow(2))
	captions[c.p]=label

func draw_caption(h,c,p,label,highlight):
	var mid=label.get_center()
	if mid.distance_to(p)>25:
		var start=p+p.direction_to(mid)*8.
		var end=mid+mid.direction_to(p)*7.
		h.draw_line(start,end,h.paper,2.6,true)
		h.draw_line(start,end,INK,1.,true)
	h.print_name(mid,c.title,14,INK if highlight else Color("837767"),4)

func cartouche(h):
	var era=h.s.eras.title(h.s.eras.year_of(h.s.state))
	var plate=Rect2(198,446,34,116)
	h.draw_rect(plate,Color("f6ebccc9"))
	h.draw_rect(plate,Color("896733"),false,1.)
	h.draw_rect(plate.grow(-3),Color("aa905b"),false,.65)
	for j in mini(era.length(),4):h.title(206,452+j*19,era[j],18,INK)
	h.draw_rect(Rect2(204,535,22,20),Color("a43e2b"))
	h.center(215,534,"图",14,h.paper)

func territory(h):
	var s=h.s
	var stats=totals(s)
	h.layout()
	h.draw_rect(AREA.grow(4),Color("0d191e"))
	h.draw_rect(AREA.grow(3),Color("bb9662"),false,1.)
	h.draw_texture_rect(h.realm,AREA,false,h.atlas_tint)
	h.g.world.fog_map.overlay(h,AREA)
	var colors={}
	var sides=s.cfg.starts.keys()
	for side in sides:colors[side]=h.Insignia.tint(side)
	var hover=""
	var step=mini(64,int(390./sides.size()))
	var cols=[970,1030,1091,1158,1217]
	for j in 5:h.center(cols[j],194,["势力","据点","人口","将领","兵力"][j],14,h.gold)
	h.draw_line(Vector2(921,217),Vector2(1255,217),Color("be9d6a88"))
	var visible={}
	var used=[]
	var capitals=[]
	var closest=null
	var distance=10.
	for c in s.cities.values():
		if not s.sight.seen(c.p):continue
		var p=AREA.position+h.chart(s.point(c.p))*.5
		visible[c.p]=p
		var big=c.id==s.cfg.starts[c.side].capital
		if big:capitals.append(c.p)
		var radius=10 if big else 5
		used.append(Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2))
		var d=p.distance_to(h.g.mouse)
		if d<distance:closest=c;distance=d
	var key=[visible.keys(),capitals]
	if key!=caption_key:
		caption_key=key
		captions.clear()
		for i in capitals:place_caption(h,s.cities[i],visible[i],used)
	for site in captions:
		if captions[site].has_point(h.g.mouse):
			closest=null
			hover=s.cities[site].side
			break
	if closest:hover=closest.side
	for j in sides.size():
		var side=sides[j]
		var r=stats[side]
		var y=222+j*step
		var card=Rect2(921,y,334,step-1)
		if card.has_point(h.g.mouse):hover=side
		h.buttons.append([card,"辖区/"+side])
		var active=hover==side
		var color=colors[side]
		if active:h.draw_rect(card,Color(color,.23))
		elif j%2==0:h.draw_rect(card,Color("d1ead90d"))
		h.draw_line(Vector2(921,card.end.y),card.end,h.hair)
		var mid=card.get_center().y
		h.draw_circle(Vector2(934,mid),6.3,Color("e8dcba9c"),true,-1,true)
		h.draw_circle(Vector2(934,mid),5.6,color,true,-1,true)
		if s.player==side:h.draw_circle(Vector2(934,mid),8.,h.gold,false,1.3,true)
		var values=[s.side_name(side),r.sites,r.pop,r.officers.size(),r.troops]
		for i in 5:
			h.center(cols[i],mid-10,str(values[i]),15 if i==0 else 14,h.gold if i==0 and s.player==side else h.white)
		h.explain(card,"%s · %d 城 %d 港关 · 点击查看辖区"%[s.side_name(side),r.cities,r.sites-r.cities])
	h.territories.draw(h,AREA,colors,hover)
	cartouche(h)
	for site in captions:
		var rect=captions[site]
		var c=s.cities[site]
		draw_caption(h,c,visible[site],rect,not hover or hover==c.side)
		h.buttons.append([rect,"查城/"+str(site)])
		h.explain(rect,s.cities[site].title+" · "+s.side_name(s.cities[site].side)+"军 · 点击查城")
	for i in visible:
		var c=s.cities[i]
		var ink=colors[c.side]
		if hover and hover!=c.side:ink=ink.lerp(h.paper,.65)
		badge(h,visible[i],ink,c.type,c.id==s.cfg.starts[c.side].capital)
	if closest:
		var rect=Rect2(visible[closest.p]-Vector2(10,10),Vector2(20,20))
		h.draw_circle(visible[closest.p],10.,h.paper,false,2.,true)
		h.buttons.append([rect,"查城/"+str(closest.p)])
		if closest.type=="gate":h.explain(rect,"%s · %s军    驻军 %d    点击查关"%[closest.title,s.side_name(closest.side),closest.guard])
		else:h.explain(rect,"%s · %s军    人口 %d    驻军 %d    点击查城"%[closest.title,s.side_name(closest.side),closest.pop,closest.guard])
	for j in 4:
		var p=Vector2(191+j*77,612)
		badge(h,p,Color("dea85e"),["city","city","gate","port"][j],j==0)
		h.text(p.x+13,602,["都城","城市","关隘","港口"][j],14,h.mist)
	h.text(540,601,"点击据点查城　·　悬停右侧势力查看疆域",15,h.gold)
	h.draw_line(Vector2(180,636),Vector2(1255,636),h.hair)
	h.text(180,649,"仅显示我方与盟友视野内的辖区和兵力。未发现的势力显示为零。" if s.sight.enabled else "西部灰暗边境禁止行军。未着色处不计入辖区。兵力含城内预备兵、部队和海港守军。",15,h.mist)
