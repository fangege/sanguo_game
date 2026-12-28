extends RefCounted

# The simulation retains the complete world. Only observations are shared.
const SITE_RADIUS=4
const ARMY_RADIUS=3
var enabled=false
var allies=[]
var lit={}
var sources=[]
var revision=0

func seen(p):
	return not enabled or lit.has(p)

func army(s,a):
	return not enabled or a.side==s.player or a.side in allies or seen(tile(s,a))

func tile(s,a):
	return s.nearest(a.pos) if a.port>=0 else a.p

func shared(s,side):
	return side==s.player or side in allies

func count_sites(s,side):
	if not enabled:return s.total(side)
	var count=0
	for c in s.cities.values():
		if c.side==side and seen(c.p):count+=1
	return count

func refresh(s):
	var on=s.state.get("fog",false) and s.player!=""
	var friends=s.alliance.partners(s,s.player) if on else []
	var key=[s.player,friends] if on else []
	if on:
		for c in s.cities.values():
			if c.side==s.player or c.side in friends:key.append(c.p)
		key.append(-1)
		for a in s.armies.values():
			if a.side==s.player or a.side in friends:key.append(tile(s,a))
		key.append(-2)
		for p in s.state.get("fords",{}):
			if s.state.fords[p].side in [s.player]+friends:key.append(p)
	if enabled==on and key==sources:return
	enabled=on
	allies=friends
	sources=key
	revision+=1
	lit.clear()
	var radius=SITE_RADIUS
	for i in range(2,key.size()):
		if key[i]==-1:radius=ARMY_RADIUS
		elif key[i]==-2:radius=0
		else:reveal(s,key[i],radius)

# Odd rows are offset by half a cell. Sight ignores road and terrain costs.
func reveal(s,p,radius):
	var row=int(p/s.w)
	var q=p%s.w-(row>>1)
	for dy in range(-radius,radius+1):
		var y=row+dy
		if y<0 or y>=s.h:continue
		for dx in range(maxi(-radius,-dy-radius),mini(radius,-dy+radius)+1):
			var x=q+dx+(y>>1)
			if x>=0 and x<s.w:lit[y*s.w+x]=true
