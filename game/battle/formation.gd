extends RefCounted
# IDs 0..6 belong to the player, 7..13 to the opponent. Side is independent of attack direction.
const Protocol=preload("res://game/shared/contract.gd")
const WALL=14
const ROW=[0,0,0,2,1,1,2]
const SPEED=[45,50,60,75,100,85,30]
const RATE=[.145,.145,.206,.175,.195,.21,.205]
const ARMOR=[1.18,.72,1.,1.14,1.,.82,1.12]
# Rows attack, columns defend. Armor and temporary modifiers apply separately.
const MATCH=[
	[100,100,100,100,40,50,100],
	[100,100,100,100,50,60,100],
	[100,100,100,100,180,100,100],
	[100,40,100,100,100,100,100],
	[130,100,70,130,100,100,100],
	[140,140,100,130,120,100,100],
	[100,100,100,100,60,70,100]]
const BREAK=[.22,.22,.34,0.,0.,0.,1.65]
const PASSIVE={"赵云":"龙胆 · 骑兵减伤3%","张飞":"燕人 · 步兵攻击4%","诸葛亮":"八阵 · 全军减伤2%","关羽":"武圣 · 攻前排加3%","曹操":"魏武 · 全军攻击2%","黄忠":"神射 · 弓兵攻击4%","马超":"铁骑 · 骑兵攻击4%","周瑜":"火攻 · 投石攻击5%","吕布":"无双 · 近战攻击3%","孙权":"据守 · 守城减伤3%","刘备":"仁德 · 全军减伤2%","于禁":"治军 · 盾兵减伤4%"}
var spec
var names=[[],[]]
var count=[]
var initial=[]
var power=[0.,0.]
var guard={}
var queue=[]
var round_no=0
var attacker=0
var wall=0
var winner=-1
var reason=""
var last={}
var first=0

func _init(request,initiative=0):
	spec=request
	attacker=int(request.defending)
	first=initiative
	wall=roundi(request.gate_hp) if request.siege else 0
	count.resize(14)
	count.fill(0)
	for g in spec.groups:
		for j in 7:count[g.side*7+j]+=int(g.mix[j])
		power[g.side]+=g.power*Protocol.total(g.mix)
		for n in g.names:
			if n not in names[g.side]:names[g.side].append(n)
	initial=count.duplicate()
	for s in 2:power[s]=maxf(.01,power[s]/maxi(1,total(s)))
	setup_officers()
	next_actor()

func total(s):
	var sum_=0
	for i in 7:sum_+=count[s*7+i]
	return sum_

func front(s):
	var row=3
	for i in 7:
		if count[s*7+i]>0:row=mini(row,ROW[i])
	return row

func label(id):
	if id>=15:return officers[id].title
	return "城墙" if id==WALL else str(spec.branches[id%7])

func side(id):
	if id>=15:return officers[id].side
	return 1-attacker if id==WALL else int(id>=7)

const COST={"冲击":0,"射箭":0,"回血":20,"瘟疫":35,"火攻":30,"水击":35,"离间":25,"雷击":40}
const ORDERS={
	"诸葛亮":["回血","火攻","水击","雷击"],"司马懿":["瘟疫","离间","雷击"],
	"贾诩":["瘟疫","离间"],"郭嘉":["离间","瘟疫","雷击"],"庞统":["火攻","离间","雷击"],
	"华佗":["回血","瘟疫"],"周瑜":["冲击","射箭","火攻","水击"],
	"曹操":["冲击","射箭","离间"],"刘备":["冲击","射箭","回血"]}
var officers={}
var commanders=[[],[]]
var sick={}
var weakened={}
var order=""
var skill_losses=[0,0]
var capacity=[0,0]

func setup_officers():
	for s in 2:
		capacity[s]=total(s)
		for n in names[s]:
			var stats=spec.heroes.get(n,{})
			var war=int(stats.get("war",70))
			var wit=int(stats.get("wit",65))
			var skills=["冲击","射箭"]
			if wit>=80 and wit>war+12:skills=["离间","火攻"] if n.hash()%2 else ["水击","回血"]
			elif wit>=78:skills=skills+["火攻" if war>=wit else "离间"]
			skills=ORDERS.get(n,skills)
			var id=15+officers.size()
			var hp=80+war
			var mp=0 if skills==["冲击","射箭"] else clampi(wit,50,100)
			officers[id]={title=n,side=s,war=war,wit=wit,hp=hp,max_hp=hp,mp=mp,max_mp=mp,skills=skills}
			commanders[s].append(id)

func protected_gun(t):
	return t in [6,13] and front(side(t))<2

func options(id,skill):
	var v=[]
	var h=officers[id]
	if h.hp<=0 or skill not in h.skills or h.mp<COST[skill]:return v
	var enemy=1-h.side
	if skill in ["回血","雷击"]:
		for t in commanders[h.side if skill=="回血" else enemy]:
			var u=officers[t]
			if u.hp>0 and (skill=="雷击" or u.hp<u.max_hp):v.append(t)
		return v
	var row=front(enemy)
	if skill=="冲击" and wall>0:return v
	for k in 7:
		var t=enemy*7+k
		if count[t]<=0 or protected_gun(t):continue
		if skill=="冲击" and ROW[k]!=row:continue
		if skill=="射箭" and k==6:continue
		if skill=="瘟疫" and sick.has(t):continue
		v.append(t)
	if skill=="射箭" or (skill=="冲击" and row==3):
		for t in commanders[enemy]:
			if officers[t].hp>0:v.append(t)
	return v

func cavalry(s):
	return count[s*7+4]+count[s*7+5]

func flank(id,t):
	return wall==0 and id>=0 and id<14 and id%7 in [4,5] and t in [3,10] and side(t)!=side(id) and front(side(t))<2

func interception(id,t):
	if not flank(id,t):return 0.
	var defending=cavalry(side(t))
	return float(defending)/maxi(1,defending+cavalry(side(id)))

func targets(id):
	if id>=15:return options(id,order)
	var s=side(id)
	var k=id%7
	var out=[]
	if wall>0:
		if k in [4,5]:return out
		if s==attacker:
			if BREAK[k]>0:out.append(WALL)
			if k<3:return out
	var row=front(1-s)
	for i in 7:
		var t=(1-s)*7+i
		if k!=6 and protected_gun(t):continue
		if count[t]>0 and (k in [3,6] or ROW[i]==row or (k in [4,5] and i in [3,4,5])):out.append(t)
	return out

# Officers share the same formation. More leaders divide its striking strength.
func share(s):
	var n=commanders[s].size()
	return minf(1.,(2.6 if n<=3 else 2.3)/maxi(1,n))

func passive_note(id):
	var text=PASSIVE.get(label(id),"")
	if not text:return ""
	var part=text.trim_suffix("%")
	var start=part.length()
	while start>0 and part[start-1].is_valid_int():start-=1
	return part.left(start)+"%.1f%%"%(float(part.substr(start))*share(side(id)))

func cover(s):
	return .75 if wall>0 and s==attacker else 1.

# Positive values are losses. Negative values restore officer HP only.
func preview(id,skill,t):
	var h=officers[id]
	var hits={}
	var s=h.side
	var factor=clampf(float(total(s))/maxi(1,capacity[s]),.2,1.)*minf(1.,capacity[s]/4200.)
	var shield=cover(s)
	var scale=share(s)
	if skill=="回血":
		var u=officers[t]
		hits[t]=-mini(u.max_hp-u.hp,roundi(u.max_hp*.25*scale))
	elif skill in ["冲击","射箭"]:
		var melee=skill=="冲击"
		var amount=(37.+h.war*.53 if melee else 14.+h.war*.26)*factor
		if t>=15:amount=h.war*(.34 if melee else .19)
		amount*=scale
		if shield<1.:amount*=.5
		if guard.has(t):amount*=.6
		hits[t]=mini(officers[t].hp if t>=15 else count[t],maxi(1,roundi(amount)))
	else:
		var group=options(id,skill)
		if skill=="火攻":group=group.filter(func(x):return ROW[x%7]==ROW[t%7])
		var budget=(30.+h.wit*.76)*shield*scale
		if skill=="雷击":budget*=.56
		else:budget*=factor*(1.65 if skill=="火攻" else .92)
		for other in group:
			var amount=budget/group.size()
			if skill in ["瘟疫","离间"]:amount=0.
			if guard.has(other):amount*=.6
			hits[other]=mini(officers[other].hp if other>=15 else count[other],roundi(amount))
	return hits

func strike(id,t,move):
	var h=officers[id]
	move.skill=order
	move.hits=preview(id,order,t)
	h.mp-=COST[order]
	for x in move.hits:
		var n=move.hits[x]
		if x>=15:
			officers[x].hp-=n
			if officers[x].hp==0:
				queue.erase(x)
				names[side(x)].erase(label(x))
		else:
			count[x]-=n
			skill_losses[h.side]+=n
			if not count[x]:queue.erase(x)
			if order=="瘟疫" and not sick.has(x):sick[x]={ticks=2,scale=cover(h.side)*share(h.side)}
			if order in ["水击","离间"]:
				weakened[x]=maxf(weakened.get(x,0.),share(h.side)*(.2 if order=="离间" else .1))
		move.hit+=n

# A narrow target limits how many horses can make contact in one pass.
# The reserve still contributes to screening and replaces casualties.
func charge_strength(id,t):
	var riders=count[id]
	var frontage=maxf(capacity[side(id)]*.15,count[t]*.70)
	return minf(riders,frontage)+.1*maxf(0.,riders-frontage)

func damage(id,t):
	if id>=15:return preview(id,order,t).get(t,0) if t in options(id,order) else 0
	var s=side(id)
	var k=id%7
	var j=t%7
	var men=charge_strength(id,t) if k in [4,5] and t<WALL else count[id]
	var strength=men*clampf(sqrt(power[s]/power[1-s]),.55,1.85)
	if weakened.has(id):strength*=1.-weakened[id]
	if t==WALL:return mini(wall,maxi(1,roundi(strength*BREAK[k])))
	var bonus=0.
	var resist=0.
	var a=names[s]
	var b=names[1-s]
	if "曹操" in a:bonus+=.02
	if "张飞" in a and k<3:bonus+=.04
	if "关羽" in a and ROW[j]==front(1-s):bonus+=.03
	if "黄忠" in a and k==3:bonus+=.04
	if "马超" in a and k in [4,5]:bonus+=.04
	if "周瑜" in a and k==6:bonus+=.05
	if "吕布" in a and k not in [3,6]:bonus+=.03
	if "赵云" in b and j in [4,5]:resist+=.03
	if "诸葛亮" in b:resist+=.02
	if "刘备" in b:resist+=.02
	if "于禁" in b and j==1:resist+=.04
	if "孙权" in b and spec.siege and s==attacker:resist+=.03
	bonus*=share(s)
	resist*=share(1-s)
	var hit=1.45*strength*RATE[k]*ARMOR[j]*(1.+minf(.4,bonus))*(1.-minf(.35,resist))
	hit*=MATCH[k][j]*.01
	hit*=1.-interception(id,t)
	if k==4 and round_no==1:hit*=1.5
	if guard.has(t):hit*=.6
	if wall>0:
		if s==attacker:hit*=.5 if k==3 else .75
		elif k<3:hit*=.55
	# Speed up the last exchanges when only fragments of both lines remain.
	if round_no>6:hit*=1.+.18*(round_no-6)
	return mini(count[t],maxi(1,roundi(hit)))

func choose_order(id):
	var high=0.
	var best=-1
	var selected=""
	var h=officers[id]
	for skill in h.skills:
		var seen=[]
		for t in options(id,skill):
			if skill=="火攻":
				if ROW[t%7] in seen:continue
				seen.append(ROW[t%7])
			var hits=preview(id,skill,t)
			var score=0.
			for x in hits:
				if x>=15:
					score+=absf(hits[x])*2.1
					if hits[x]>=officers[x].hp:score+=80.
					if skill=="回血" and officers[x].hp<officers[x].max_hp*.4:score+=75.
				else:
					score+=hits[x]*(1.3 if x%7 in [3,6] else 1.)
					if skill=="瘟疫" and not sick.has(x):score+=count[x]*.032*cover(h.side)*share(h.side)
					if skill in ["水击","离间"] and not weakened.has(x):score+=count[x]*RATE[x%7]*share(h.side)*(.2 if skill=="离间" else .1)
			if score>high:
				high=score
				best=t
				selected=skill
			if skill in ["雷击","水击","离间","瘟疫"]:break
	order=selected
	return best

func choose():
	var id=queue[0]
	if id>=15:return choose_order(id)
	var best=-1
	var high=-1.
	for t in targets(id):
		var loss=damage(id,t)
		var score=0.
		if t==WALL:
			score=loss*(1.5 if loss==wall else .85)
		else:
			score=loss*[.8,1.,1.15,1.4,1.25,1.45,1.22][t%7]
			if count[t]==loss:score*=1.45
			if id%7 in [4,5] and t%7 in [4,5] and count[7*side(t)+3]>0:
				score*=1.+.35*interception(id,7*side(t)+3)
			if wall>0 and t%7==6 and side(id)!=attacker:score*=3.
			if wall>0 and t%7==6 and side(id)==attacker:score*=1.15
		if score>high:
			best=t
			high=score
	return best

# Split each branch separately. Round the primary contingent up so a remaining
# soldier can hold the field for the main army, never transferring an aid-only branch.
func split(s):
	var left=count.slice(7*s,7*s+7)
	var base=initial.slice(7*s,7*s+7)
	var out={}
	for g in spec.groups:
		if g.side!=s:continue
		var v=[]
		for i in 7:
			var share=float(left[i])*g.mix[i]/maxi(1,base[i])
			var n=ceili(share) if g.slot<0 else roundi(share)
			v.append(n)
			left[i]-=n
			base[i]-=g.mix[i]
		out[g.slot]=v
	return out

func end(side_won,why):
	winner=side_won
	reason=why
	queue.clear()

func can_attack_wall_side():
	for j in [0,1,2,3,6]:
		if count[attacker*7+j]>0:return true
	for x in commanders[attacker]:
		for skill in ["射箭","火攻","水击","瘟疫"]:
			if options(x,skill):return true
	return false

func next_actor():
	for s in 2:
		if total(s)==0 or (spec.groups.size()>2 and Protocol.total(split(s)[-1-s])==0):
			end(1-s,"主力溃败")
			return
	if wall>0 and not can_attack_wall_side():
		end(1-attacker,"无兵可攻，攻方撤退")
		return
	order=""
	if not queue:
		if round_no>=30:
			end(1-attacker,"三十回合未突破，守方获胜")
			return
		round_no+=1
		for k in [4,5,-1,3,2,1,0,6]:
			if k==-1:
				for j in maxi(commanders[0].size(),commanders[1].size()):
					for a in 2:
						var list=commanders[(first+round_no-1+a)%2]
						if j<list.size() and officers[list[j]].hp>0:queue.append(list[j])
				continue
			for i in 2:
				var id=k+7*((first+round_no-1+i)%2)
				if count[id]>0:queue.append(id)
	var actor=queue[0]
	guard.erase(actor)
	if actor>=15:
		for skill in officers[actor].skills:
			if options(actor,skill):
				order=skill
				break

func act(t):
	if winner>=0 or (t!=-1 and t not in targets(queue[0])):return false
	var id=queue.pop_front()
	last={id=id,target=t,flank=flank(id,t),blocked=interception(id,t),hit=0,skill="",hits={},collapse=false,tick=0}
	if t==-1:guard[id]=true
	elif id>=15:strike(id,t,last)
	else:
		last.hit=damage(id,t)
		last.hits[t]=last.hit
		if t==WALL:
			wall-=last.hit
			last.collapse=wall==0
		else:
			count[t]-=last.hit
			if not count[t]:queue.erase(t)
	weakened.erase(id)
	if sick.has(id):
		var disease=sick[id]
		last.tick=mini(count[id],roundi(count[id]*.02*disease.scale))
		count[id]-=last.tick
		skill_losses[1-side(id)]+=last.tick
		disease.ticks-=1
		if disease.ticks<=0:sick.erase(id)
	next_actor()
	return true

func result():
	if winner<0:return {}
	var survivors=split(0)
	survivors.merge(split(1))
	var losses=[0,0]
	for g in spec.groups:
		if g.slot<0:losses[g.side]=Protocol.total(g.mix)-Protocol.total(survivors[g.slot])
	var r=Protocol.result(spec,"formation",winner==0,losses[0],losses[1])
	r.survivors=survivors
	r.reason="军阵 %d 回合 · "%round_no+reason
	return r
