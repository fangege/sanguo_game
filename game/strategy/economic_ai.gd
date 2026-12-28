extends RefCounted
var style
func _init(kind="v1"):
	style=kind

func budget(cash,totals,budget):
	var runway=cash/float(maxi(1,totals.salary+totals.custody+totals.field))
	if runway<3:budget=0
	elif runway<6:budget=int(budget*.5)
	elif runway>=12:budget+=mini(int(cash/20),900)
	return budget

func crisis(b,cash):
	return b.net<0 and cash<=-b.net*8

func reinforce(s,a,c,room):
	var e=s.economy
	return mini(s.capacity(a.names)-a.men,mini(c.guard-int(e.rules.ai.reserve),int(room*1000/e.PAY.min())))

func value(u,c,fee):
	var bonus=0.
	if style=="rush":bonus=u.lead*.3
	if style=="guard":bonus=u.politics*.4
	return (200+u.wit if not c.pool else u.command/50.+u.lead*.3)-fee*.012-c.pool.size()*15+bonus

func recruit(s,towns,cash,b):
	return not (not towns.any(func(t):return t.type=="city" and not t.pool) and (b.count>=towns.size()*(3 if cash>20*(b.salary+b.custody+b.field) else 2)+2 or (b.count>=towns.size()+2 and s.state.day%3!=0)))

func margin(s,side,b):
	var cash=s.economy.funds[side]
	var reserve=ceili(b.gross*.1)
	if cash>=b.gross*3 and s.armies.values().any(func(a):return a.side!=side and a.get("objective",-1) in s.cities and s.cities[a.objective].side==side):
		reserve=-mini(int(cash/12),180)
	if style=="guard":reserve+=ceili(b.gross*.1)
	if style=="rush" and cash>b.gross*6:reserve-=ceili(b.gross*.05)
	return b.net-reserve
