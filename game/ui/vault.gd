extends RefCounted
const Gear=preload("res://game/strategy/armory.gd")
var origin=""
var hero=""
var tab=-1
var page=0
var people=0
var notice=""

func handle(g,key):
	var s=g.sim
	var sys=s.armory
	var op=key.get_slice("/",0)
	var value=key.get_slice("/",1)
	if op in ["宝库","太守典籍"]:
		if g.turns.active or g.rts or not sys.unlocked(s):return true
		var selected=g.hero if g.panel=="成长" else ""
		if op=="太守典籍":
			if g.panel!="城池":return true
			var c=s.cities.get(g.city_id)
			if not c or c.type!="city" or c.side!=s.player or not s.economy.governed(s,c):return true
			selected=c.gov
			value="3"
		elif g.panel not in ["","成长"]:return true
		origin=g.panel
		var names=sys.roster(s,s.player)
		hero=selected if selected in names else names.front() if names else ""
		people=maxi(0,names.find(hero))/8
		tab=int(value) if value else -1
		page=0
		notice=""
		g.panel="宝库"
		return true
	if g.panel!="宝库":return false
	if key in ["关闭","取消操作","返回成长","返回城池"]:
		g.panel=origin
		return true
	if not sys.unlocked(s) or g.turns.active or g.rts:return true
	notice=""
	match op:
		"库将":
			if value in sys.roster(s,s.player):hero=value
		"库页":page=maxi(0,int(value))
		"将页":people=maxi(0,int(value))
		"库类":
			tab=int(value)
			page=0
		"卸下":
			if sys.swap(s,hero,int(value),0):notice="已卸下，原物归库"
		"赏赐":
			for i in s.state.vaults[s.player]:
				if i.id!=int(value):continue
				var old=s.heroes[hero].loadout.get(Gear.slot(i))
				if sys.swap(s,hero,Gear.slot(i),i.id):
					notice=hero+" 获赐 "+Gear.title(i)+("，"+Gear.title(old)+" 已归库" if old else "")
				break
		"自动赏赐":
			var count=sys.assign(s,s.player)
			notice="已为全势力补齐 %d 件普通、精良装备"%count if count else "没有适合空位的普通、精良装备"
	return true

func life(item):
	return "永久" if item.q==3 else "余%d战"%item.left

func pager(h,x,y,w,index,count,key):
	h.button(x,y,62,"上页",key+str(index-1),h.pale,index>0,32)
	h.center(x+w*.5,y+5,"%d / %d"%[index+1,count],15,h.muted)
	h.button(x+w-62,y,62,"下页",key+str(index+1),h.pale,index<count-1,32)

func draw(h):
	var s=h.s
	var names=s.armory.roster(s,s.player)
	var stock=s.state.vaults[s.player]
	var towns=s.armory.governors(s,s.player)
	var items=stock.filter(func(i):return tab==-1 or Gear.slot(i)==tab)
	items.sort_custom(func(a,b):return a.q>b.q if a.q!=b.q else a.left>b.left)
	var pages=maxi(1,ceili(items.size()/6.))
	var groups=maxi(1,ceili(names.size()/8.))
	people=clampi(people,0,groups-1)
	page=clampi(page,0,pages-1)
	h.window("势力宝库",112)
	h.text(328,142,"城市献宝、战场缴获自动入库    ·    换装后原物归库",17,h.muted)
	if origin:h.button(995,133,146,"返回"+origin)
	h.title(181,205,"我方武将  %d"%names.size(),19)
	for j in mini(8,names.size()-people*8):
		var n=names[j+people*8]
		var label=n+"  "+towns[n].title+"太守" if tab==3 and n in towns else "%s     %d / 4"%[n,s.heroes[n].loadout.size()]
		h.button(179,247+43*j,204,label,"库将/"+n,h.jade if n==hero else h.pale,true,38)
	pager(h,179,602,204,people,groups,"将页/")
	if hero in names:
		var u=s.heroes[hero]
		h.title(413,205,hero,21)
		h.text(540,207,"武 %d     智 %d"%[u.war,u.wit],18,h.gold)
		for k in 4:
			var y=246+86*k
			var item=u.loadout.get(k)
			h.skin("quiet",410,y,333,80)
			h.text(420,y+10,Gear.SLOTS[k],16,h.muted)
			if item:
				h.text(465,y+8,Gear.title(item),17,Color(Gear.COLORS[item.q]))
				h.text(575,y+10,life(item),14,h.muted)
				var label=Gear.detail(item)
				if item.key in Gear.CIVIC:
					label=label.replace("太守",towns[hero].title if hero in towns else "未任太守 · 无效")
				h.text(420,y+46,label,15,h.white if hero in towns or item.key not in Gear.CIVIC else h.coral)
				h.explain(Rect2(410,y,249,80),Gear.hint(item))
				h.button(660,y+7,72,"卸下","卸下/"+str(k),h.pale,true,31)
			else:h.button(465,y+20,261,"选择"+Gear.SLOTS[k],"库类/"+str(k))
	h.button(410,599,333,"全军补空位 · 仅普通和精良","自动赏赐",h.jade,stock.any(func(i):return i.q<2))
	for i in 5:
		h.button(770+98*i,200,94,["全部","武器","防具","坐骑","典籍"][i],"库类/"+str(i-1),h.jade if tab==i-1 else h.pale)
	for j in mini(6,items.size()-page*6):
		var item=items[j+page*6]
		var y=246+58*j
		h.skin("quiet",770,y,486,55)
		h.text(782,y+4,Gear.QUALITY[item.q]+"  "+Gear.title(item),17,Color(Gear.COLORS[item.q]))
		h.text(1030,y+5,life(item),14,h.coral if item.left==1 else h.muted)
		var desc=Gear.detail(item)
		if item.key in Gear.CIVIC and hero not in towns:desc+="  ·  当前无效"
		h.text(782,y+29,desc,15,h.white)
		h.explain(Rect2(770,y,358,55),Gear.hint(item))
		var full=hero in names and Gear.slot(item) in s.heroes[hero].loadout
		h.button(1134,y+8,112,"替换" if full else "赏赐","赏赐/"+str(item.id),h.jade,hero in names,39)
	if not items:
		h.center(1012,374,"暂无可赏赐的装备",21,h.gold)
		h.center(1012,420,"城市每回合有机会献宝，也可俘将缴获",16,h.muted)
	pager(h,833,602,364,page,pages,"库页/")
	h.center(720,653,notice if notice else "每参战一次消耗 1 战，耗尽自动损毁。传世装备不损毁，被俘或阵亡时会被缴获。",16,h.gold if notice else h.muted)
