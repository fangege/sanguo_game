extends RefCounted
const VERSION=1
const WIN_THRESHOLD=80
static func total(v):
	return int(v.reduce(func(a,b):return a+b,0))

static func portion(v,count):
	var out=[0,0,0,0,0,0,0]
	var base=total(v)
	var left=clampi(count,0,base)
	for j in 7:
		out[j]=roundi(float(v[j])*left/maxi(1,base))
		left-=out[j]
		base-=v[j]
	return out

static func result(spec,mode,win,lost,kill):
	return {version=VERSION,ticket=spec.ticket,mode=mode,win=win,lost=lost,kill=kill,
		seconds=0,withdraw=false,reason="",survivors={},officers={},rounds=[]}

static func valid(spec,r):
	if not r is Dictionary or spec.practice or r.get("version")!=VERSION or r.get("ticket")!=spec.ticket:return false
	if not r.get("mode") is String or r.mode.is_empty() or not r.get("win") is bool or not r.get("withdraw") is bool:return false
	if not r.get("reason") is String or not r.get("seconds") is int or r.seconds<0 or r.seconds>spec.seconds+1:return false
	if r.withdraw and r.win:return false
	if not r.get("lost") is int or not r.get("kill") is int or r.lost<0 or r.kill<0:return false
	if not r.get("survivors") is Dictionary or r.survivors.size()!=spec.groups.size():return false
	for group in spec.groups:
		var v=r.survivors.get(group.slot)
		if not v is Array or v.size()!=7:return false
		for j in 7:
			if not v[j] is int or v[j]<0 or v[j]>group.mix[j]:return false
		if group.slot<0 and total(group.mix)-total(v)!=(r.lost if group.side==0 else r.kill):return false
	var zero=total(r.survivors[-1 if r.win else -2])==0
	if r.has("wall_held"):
		if not zero or not r.wall_held is bool or not r.wall_held:return false
		if r.mode!="hex" or not spec.get("siege",false) or spec.gate_hp<=0 or r.win!=spec.defending:return false
	elif zero:return false
	if r.win and not spec.defending and total(r.survivors[-2])>0:return false
	if spec.defending and not r.win and total(r.survivors[-1])>0:return false
	if r.has("captured"):
		if r.mode not in ["hex","rts"] or r.withdraw or not r.captured is Dictionary:return false
		var loser=int(r.win)
		var count=0
		var groups=0
		for group in spec.groups:
			if group.side!=loser:continue
			groups+=1
			if total(r.survivors[group.slot])!=0:return false
			var taken=r.captured.get(group.slot)
			if not taken is Array or taken.size()!=7:return false
			for j in 7:
				if not taken[j] is int or taken[j]<0 or taken[j]>group.mix[j]:return false
			count+=total(taken)
		if count==0 or groups!=r.captured.size():return false
	if r.has("routed"):
		if r.mode not in ["hex","rts"] or r.withdraw or not r.routed is Array or r.routed.size()!=2:return false
		var living=[0,0]
		for g in spec.groups:living[g.side]+=total(r.get("captured",{}).get(g.slot,r.survivors[g.slot]))
		for side in 2:
			if not r.routed[side] is int or r.routed[side]<0 or r.routed[side]>living[side]:return false
	if not r.get("officers") is Dictionary:return false
	for n in r.officers:
		var h=r.officers[n]
		if n not in spec.heroes or not h is Dictionary or not h.get("earned") is int or h.earned<0 or h.earned>100000:return false
	if not r.get("rounds") is Array:return false
	if r.rounds:
		if r.mode!="auto" or not spec.odds.has("lines") or r.rounds.size()>spec.odds.lines.size():return false
		var lost=0
		var kill=0
		for i in r.rounds.size():
			var row=r.rounds[i]
			if not row is Dictionary or not row.get("lost") is int or not row.get("kill") is int:return false
			var n=spec.odds.lines[i].men
			if row.lost<0 or row.kill<0 or row.kill>n:return false
			if i+1<r.rounds.size() and row.kill!=n:return false
			if i+1==r.rounds.size() and row.kill==n and i+1<spec.odds.lines.size():return false
			lost+=row.lost
			kill+=row.kill
		if [lost,kill]!=([r.kill,r.lost] if spec.defending else [r.lost,r.kill]):return false
	return true
