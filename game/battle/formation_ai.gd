extends RefCounted
var styles=["v1","v1"]
var officer_styles={}
func _init(groups):
	for g in groups:
		var ai=g.get("ai",{})
		if g.index<0:styles[g.side]=ai.get("style","v1")
		for n in g.names:officer_styles[[g.side,n]]=ai.get("officers",{}).get(n,ai.get("style","v1"))

func choose_order(m,id):
	var style=officer_styles.get([m.side(id),m.officers[id].title],styles[m.side(id)])
	var high=0.
	var best=-1
	var selected=""
	var h=m.officers[id]
	for skill in h.skills:
		var seen=[]
		for t in m.options(id,skill):
			if skill=="火攻":
				if m.ROW[t%7] in seen:continue
				seen.append(m.ROW[t%7])
			var hits=m.preview(id,skill,t)
			var score=0.
			for x in hits:
				if x>=15:
					score+=absf(hits[x])*2.1
					if hits[x]>=m.officers[x].hp:score+=80.
					if skill=="回血" and m.officers[x].hp<m.officers[x].max_hp*.4:score+=75.
				else:
					score+=hits[x]*(1.3 if x%7 in [3,6] else 1.)
					if skill=="瘟疫" and not m.sick.has(x):score+=m.count[x]*.032*m.cover(h.side)*m.share(h.side)
					if skill in ["水击","离间"] and not m.weakened.has(x):score+=m.count[x]*m.RATE[x%7]*m.share(h.side)*(.2 if skill=="离间" else .1)
			if style=="guard" and skill=="回血":score*=1.8
			if style=="rush" and t>=15 and skill!="回血":score*=1.55
			if style=="ally" and skill in ["瘟疫","离间","水击"]:score*=1.6
			if style=="ride" and skill=="冲击":score*=1.45
			if score>high:
				high=score
				best=t
				selected=skill
			if skill in ["雷击","水击","离间","瘟疫"]:break
	m.order=selected
	return best

func choose(m):
	var id=m.queue[0]
	var style=styles[m.side(id)]
	if id>=15:return choose_order(m,id)
	var best=-1
	var high=-1.
	for t in m.targets(id):
		var loss=m.damage(id,t)
		var score=0.
		if t==m.WALL:
			score=loss*(1.5 if loss==m.wall else .85)
		else:
			score=loss*[.8,1.,1.15,1.4,1.25,1.45,1.22][t%7]
			if m.count[t]==loss:score*=1.45
			if id%7 in [4,5] and t%7 in [4,5] and m.count[7*m.side(t)+3]>0:
				score*=1.+.35*m.interception(id,7*m.side(t)+3)
			if m.wall>0 and t%7==6 and m.side(id)!=m.attacker:score*=3.
			if m.wall>0 and t%7==6 and m.side(id)==m.attacker:score*=1.15
		if style=="balanced" and t!=m.WALL and t%7 in [3,6]:score*=1.2
		if style=="rush" and t==m.WALL:score*=2.
		if style=="guard" and t!=m.WALL and t%7 in [4,5]:score*=1.5
		if style=="ride" and t!=m.WALL and t%7==3:score*=1.6
		if style=="ally" and t!=m.WALL and loss==m.count[t]:score*=1.5
		if score>high:
			best=t
			high=score
	return best
