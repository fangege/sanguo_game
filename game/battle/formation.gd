extends RefCounted
# IDs 0..6 belong to the player, 7..13 to the opponent. Side is independent of attack direction.
const Protocol=preload("res://game/shared/contract.gd")
const GATE=14
const ROW=[0,0,0,2,1,1,2]
const SPEED=[45,50,60,75,100,85,30]
const RATE=[.145,.145,.206,.175,.225,.26,.205]
const ARMOR=[1.18,.72,1.,1.14,1.,.82,1.12]
const BREAK=[.22,.22,.34,0.,0.,0.,1.65]
const PASSIVE={"赵云":"龙胆 · 骑兵减伤20%","张飞":"燕人 · 步兵攻击25%","诸葛亮":"八阵 · 全军减伤12%","关羽":"武圣 · 攻前排加20%","曹操":"魏武 · 全军攻击10%","黄忠":"神射 · 弓兵攻击25%","马超":"铁骑 · 骑兵攻击25%","周瑜":"火攻 · 投石攻击30%","吕布":"无双 · 近战攻击15%","孙权":"据守 · 守城减伤20%","刘备":"仁德 · 全军减伤8%","于禁":"治军 · 盾兵减伤25%"}
var spec
var names=[[],[]]
var count=[]
var initial=[]
var power=[0.,0.]
var guard={}
var queue=[]
var round_no=0
var attacker=0
var gate=0
var winner=-1
var reason=""
var last={}
var first=0

func _init(request,initiative=0):
	spec=request
	attacker=int(request.defending)
	first=initiative
	gate=roundi(request.gate_hp) if request.siege else 0
	count.resize(14)
	count.fill(0)
	for g in spec.groups:
		for j in 7:count[g.side*7+j]+=int(g.mix[j])
		power[g.side]+=g.power*Protocol.total(g.mix)
		for n in g.names:
			if n not in names[g.side]:names[g.side].append(n)
	initial=count.duplicate()
	for s in 2:power[s]=maxf(.01,power[s]/maxi(1,total(s)))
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
	return "城门" if id==GATE else str(spec.branches[id%7])

func side(id):
	return 1-attacker if id==GATE else int(id>=7)

func targets(id):
	var s=side(id)
	var k=id%7
	var out=[]
	if gate>0:
		if k in [4,5]:return out
		if s==attacker:
			if BREAK[k]>0:out.append(GATE)
			if k<3:return out
	var row=front(1-s)
	for i in 7:
		var t=(1-s)*7+i
		if count[t]>0 and (k in [3,6] or ROW[i]==row):out.append(t)
	return out

func damage(id,t):
	var s=side(id)
	var k=id%7
	var j=t%7
	var strength=count[id]*clampf(sqrt(power[s]/power[1-s]),.55,1.85)
	if t==GATE:return mini(gate,maxi(1,roundi(strength*BREAK[k])))
	var bonus=0.
	var resist=0.
	var a=names[s]
	var b=names[1-s]
	if "曹操" in a:bonus+=.1
	if "张飞" in a and k<3:bonus+=.25
	if "关羽" in a and ROW[j]==front(1-s):bonus+=.2
	if "黄忠" in a and k==3:bonus+=.25
	if "马超" in a and k in [4,5]:bonus+=.25
	if "周瑜" in a and k==6:bonus+=.3
	if "吕布" in a and k not in [3,6]:bonus+=.15
	if "赵云" in b and j in [4,5]:resist+=.2
	if "诸葛亮" in b:resist+=.12
	if "刘备" in b:resist+=.08
	if "于禁" in b and j==1:resist+=.25
	if "孙权" in b and spec.siege and s==attacker:resist+=.2
	var hit=1.45*strength*RATE[k]*ARMOR[j]*(1.+minf(.4,bonus))*(1.-minf(.35,resist))
	if k==3 and j==1:hit*=.4
	if k==2 and j in [4,5]:hit*=1.8
	if k==5 and j in [0,1]:hit*=1.4
	if k==4 and round_no==1:hit*=1.5
	if guard.has(t):hit*=.6
	if gate>0:
		if s==attacker:hit*=.75
		elif k<3:hit*=.55
	# Speed up the last exchanges when only fragments of both lines remain.
	if round_no>6:hit*=1.+.18*(round_no-6)
	return mini(count[t],maxi(1,roundi(hit)))

func choose():
	var id=queue[0]
	var best=-1
	var high=-1.
	for t in targets(id):
		var loss=damage(id,t)
		var score=0.
		if t==GATE:
			score=loss*(1.5 if loss==gate else .85)
		else:
			score=loss*[.8,1.,1.15,1.4,1.25,1.45,1.22][t%7]
			if count[t]==loss:score*=1.45
			if gate>0 and t%7==6 and side(id)!=attacker:score*=2.6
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

func next_actor():
	for s in 2:
		if total(s)==0 or (spec.groups.size()>2 and Protocol.total(split(s)[-1-s])==0):
			end(1-s,"主力溃败")
			return
	if gate>0:
		var can_hit=false
		for j in [0,1,2,3,6]:
			if count[attacker*7+j]>0:can_hit=true
		if not can_hit:
			end(1-attacker,"无兵可破城，攻方撤退")
			return
	while queue and not count[queue[0]]:queue.pop_front()
	if not queue:
		if round_no>=30:
			end(1-attacker,"三十回合未突破，守方获胜")
			return
		round_no+=1
		for k in [4,5,3,2,1,0,6]:
			for i in 2:
				var id=k+7*((first+round_no-1+i)%2)
				if count[id]>0:queue.append(id)
	guard.erase(queue[0])

func act(t):
	if winner>=0 or (t!=-1 and t not in targets(queue[0])):return false
	var id=queue.pop_front()
	var hit=0
	if t==-1:guard[id]=true
	else:
		hit=damage(id,t)
		if t==GATE:gate-=hit
		else:count[t]-=hit
		if t!=GATE and not count[t]:queue.erase(t)
	last={id=id,target=t,hit=hit}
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
