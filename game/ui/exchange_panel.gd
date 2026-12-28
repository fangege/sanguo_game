extends RefCounted
var rules=preload("res://game/strategy/exchange.gd").new()
var previous=""
var uid=-1
var d={}
var page=0
var step=100
var sliding=-1

func slide(g,e):
	if g.panel!="队间互调" or not d or d.has("merge_to") or g.sim.event:
		sliding=-1
		return false
	if not e is InputEventMouse:return false
	if sliding<0:
		if not e is InputEventMouseButton or not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT:return false
		for i in 8:
			if d.total[i] and Rect2(626,279+i*39,185,36).has_point(e.position):
				sliding=i
				break
	if sliding<0:return false
	var n=d.total[sliding]
	var ratio=clampf((e.position.x-636.)/168.,0.,1.)
	var amount=roundi(n*ratio)
	if step and n>step and ratio>0 and ratio<1:amount=roundi(float(amount)/step)*step
	d.left[sliding]=n-clampi(amount,0,n)
	if e is InputEventMouseButton and not e.pressed:sliding=-1
	return true

func open(g,x,y=-1):
	var s=g.sim
	if g.turns.active or s.event or s.state.ends:return
	var choices=rules.partners(s,x)
	if not choices:
		s.msg("请先让两支己方部队同城驻扎或在相邻陆地停下")
		return
	if y>=0 and not choices.any(func(b):return b.id==y):
		s.msg("两队需同城驻扎或在相邻陆地停下")
		return
	previous=g.panel
	uid=x
	page=0
	step=100
	if y<0 and choices.size()==1:y=choices[0].id
	d=rules.draft(s,x,y) if y>=0 else {}
	g.panel="队间互调"
	g.drag=null
	g.hud.menu.target=""
	g.hud.buttons=[]

func change(i,dir):
	var value=d.left[i]
	var qty=step if step else d.total[i]
	d.left[i]=clampi(value+dir*qty,0,d.total[i])

func action(g,k):
	var s=g.sim
	if g.panel!="队间互调":
		if not k.begins_with("互调/"):return false
		open(g,int(k.get_slice("/",1)))
		return true
	var v=int(k.get_slice("/",1))
	if k=="关闭" or k=="互取消":
		g.panel=previous
		d={}
	elif k=="互前":page=maxi(0,page-1)
	elif k=="互后":page+=1
	elif k=="互选队":d={}
	elif k.begins_with("互选/"):d=rules.draft(s,uid,v)
	elif d:
		if k=="互重置":d=rules.draft(s,uid,d.y)
		elif k in ["互并左","互并右"]:
			d=rules.merged(d,d.x if k=="互并左" else d.y)
		elif k==("互并确认" if d.has("merge_to") else "互确认"):
			if not g.turns.active and rules.commit(s,d):
				if d.has("merge_to"):
					if d.x in g.selected or d.y in g.selected:
						g.selected=[d.merge_to]
						g.follow=false
					g.pool_page=0
					g.squad_page=0
				g.panel=previous
				d={}
				g.hud.buttons=[]
		elif d.has("merge_to"):return true
		elif k.begins_with("互量/"):step=v
		elif k.begins_with("互兵/") and v>=0 and v<8:change(v,int(k.get_slice("/",2)))
		elif k.begins_with("互将/"):
			var n=k.get_slice("/",1)
			if n in d.team:
				d.team.erase(n)
				d.peer.append(n)
			elif n in d.peer:
				d.peer.erase(n)
				d.team.append(n)
	return true

func draw(h):
	var s=h.s
	h.window("互调与合并",112)
	var choices=rules.partners(s,uid)
	if not d:
		var pages=maxi(1,ceili(choices.size()/6.))
		page=clampi(page,0,pages-1)
		h.title(191,205,"为"+s.armies[uid].names[0]+"队选择互调或合并对象",21)
		for j in mini(6,choices.size()-6*page):
			var b=choices[page*6+j]
			var y=255+57*j
			h.skin("quiet",184,y,1068,51)
			h.portrait(b.names[0],198,y+4,42)
			h.text(255,y+11,"、".join(b.names),19,h.gold)
			h.text(608,y+11,"%d / %d 兵     携粮 %d     行动 %d"%[b.men,s.capacity(b.names),b.grain,s.points(b)],18)
			h.button(1090,y+6,142,"选择","互选/"+str(b.id),h.jade)
		h.button(180,630,150,"取消","互取消")
		h.button(845,630,127,"上一页","互前",h.pale,page>0)
		h.center(1025,639,"%d / %d"%[page+1,pages],17,h.gold)
		h.button(1080,630,142,"下一页","互后",h.pale,page+1<pages)
		return
	var a=s.armies[d.x]
	var b=s.armies[d.y]
	var right=rules.right(d)
	var merging=d.has("merge_to")
	if merging:
		h.center(687,140,"合并预览   ·   保留%s队的主将、位置和编号"%("左" if d.merge_to==d.x else "右"),18,h.gold)
	else:
		h.text(397,141,"每次",16,h.mist)
		var scales=[1,100,500,1000,0]
		for i in scales.size():
			var n=scales[i]
			h.button(459+89*i,133,81,str(n) if n else "全部","互量/"+str(n),h.jade if step==n else h.pale)
	if choices.size()>1:h.button(953,133,186,"更换队伍","互选队")
	for side in 2:
		var x=185+side*643
		var ns=d.team if not side else d.peer
		var v=d.left if not side else right
		var men=s.corps.total(v.slice(0,7))
		if merging and not ns:
			h.text(x+6,196,("左队" if not side else "右队")+"    确认后撤销",19,h.mist)
			continue
		var capacity=s.capacity(ns)
		h.text(x+6,196,("左队" if not side else "右队")+"    %d / %d 兵"%( [men,capacity] ),19,h.coral if men>capacity else h.gold)
		if merging:
			h.text(x+6,233,"、".join(ns),16 if ns.size()>3 else 18,h.gold)
			continue
		for j in ns.size():
			var n=ns[j]
			var width=420./ns.size()
			h.button(x+j*width,229,width-5,n,"互将/"+n,h.pale,true,36)
	h.center(720,196,"整队合并" if merging else "直接交接",19,h.gold)
	h.center(720,233,"重置可返回互调" if merging else "点击武将换队",15,h.mist)
	for i in 8:
		var y=278+i*39
		h.skin("quiet",185,y,1067,37)
		h.center(720,y+1,s.corps.K[i] if i<7 else "粮食",15,h.gold)
		if not merging and d.total[i]:h.troop_bar(636,y+29,168,right[i],d.total[i],0,d.total[i])
		h.center(350,y+6,"%d  →  %d"%[d.old[i],d.left[i]],17,h.white if d.old[i]==d.left[i] else h.amber)
		h.center(1084,y+6,"%d  →  %d"%[d.other[i],right[i]],17,h.white if d.old[i]==d.left[i] else h.amber)
		if merging:continue
		h.button(516,y+1,107,"← 左调","互兵/%d/1"%i,h.jade,right[i]>0,35)
		h.button(812,y+1,107,"右调 →","互兵/%d/-1"%i,h.jade,d.left[i]>0,35)
	var error=rules.issue(s,d)
	var tip="拖动兵种下方滑条，或点箭头调配 · 兵种随队转移"
	if merging:
		var keep=a if d.merge_to==d.x else b
		var drop=b if d.merge_to==d.x else a
		tip="%s队并入%s队，保留全部武将、兵种和随军粮"%[drop.names[0],keep.names[0]]
	h.center(720,594,error if error else tip,17,h.amber if error else h.gold)
	h.button(184,634,105,"取消","互取消")
	h.button(300,634,105,"重置","互重置")
	h.button(435,634,149,"并入左队","互并左",h.jade if d.get("merge_to",-1)==d.x else h.pale)
	h.button(595,634,149,"并入右队","互并右",h.jade if d.get("merge_to",-1)==d.y else h.pale)
	h.center(890,645,("合并后剩余" if merging else "互调后各余")+" %d 行动"%mini(s.points(a),s.points(b)),16,h.mist)
	h.button(1035,634,215,"确认合并" if merging else "确认互调","互并确认" if merging else "互确认",h.jade,not error,42)
