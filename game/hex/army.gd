extends RefCounted
# IDs 0..6 belong to the player, 7..13 to the opponent. Side is independent of attack direction.
const Protocol=preload("res://game/shared/contract.gd")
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

var spec
var count=[]
var initial=[]
var power=[0.,0.]
var attacker=0
var wall=0

func _init(request):
	spec=request
	attacker=int(request.defending)
	wall=roundi(request.gate_hp) if request.siege else 0
	count.resize(14)
	count.fill(0)
	for g in spec.groups:
		for j in 7:count[g.side*7+j]+=int(g.mix[j])
		power[g.side]+=g.power*Protocol.total(g.mix)
	initial=count.duplicate()
	for s in 2:power[s]=maxf(.01,power[s]/maxi(1,total(s)))

func total(s):
	var sum_=0
	for i in 7:sum_+=count[s*7+i]
	return sum_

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

func result(winner):
	if winner<0:return {}
	var survivors=split(0)
	survivors.merge(split(1))
	var losses=[0,0]
	for g in spec.groups:
		if g.slot<0:losses[g.side]=Protocol.total(g.mix)-Protocol.total(survivors[g.slot])
	var r=Protocol.result(spec,"hex",winner==0,losses[0],losses[1])
	r.survivors=survivors
	return r
