extends SceneTree
# Exercise the released brain, preview, effects, escorts and morale on the same board.
var checks=0
var failures=0

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var board=load("res://game/hex/board.gd")
	var req=s.encounter.build(s,1)
	var b=board.new(req)
	var z=b.units[15]
	var c=b.units[18]
	var h=b.units[17]
	for p in b.land:b.land[p]="平地"
	check(b.morale(0)==Vector2i(20,28) and b.morale(1)==Vector2i(12,10),"trial morale")
	print("Stats ",z.war," ",c.war," ",h.wit)
	var shield=b.units[8]
	c.p=shield.p
	b.bind_at(c)
	var mild=z.duplicate()
	mild.war=70
	mild.wit=71
	var fierce=z.duplicate()
	fierce.war=100
	for degree in [0,25,50,75,100]:
		b.romance=degree
		check(b.personal_attack(fierce)>b.personal_attack(z) and b.personal_attack(z)>b.personal_attack(mild),"strong attack")
		check(b.duel_damage(fierce,c)>b.duel_damage(mild,c),"charge")
		check(b.duel_defense(fierce)>b.duel_defense(mild),"defense")
		check(b.officer_hit(shield,fierce)<b.officer_hit(shield,mild),"survival")
		print("Degree ",degree," hits ",b.officer_hit(shield,fierce)," ",b.officer_hit(shield,mild)," ",b.duel_damage(z,c)," ",b.escort_hit(z,c))
	b.romance=0
	for row in [[-1,0,false],[7,300,false],[8,300,false],[8,900,false],[8,900,true],[9,600,false]]:
		c.bound=row[0]
		if c.bound>=0:
			c.p=b.units[c.bound].p
			b.units[c.bound].guard=row[2]
			b.army.count[c.bound]=row[1]
		print("Escort ",row," damage ",b.duel_damage(z,c)," back ",b.escort_hit(z,c))
	b=board.new(req)
	h=b.units[17]
	h.skill="迷阵"
	h.p=b.at(5,4)
	var v=b.units[10]
	var u=b.units[3]
	v.p=b.at(7,4)
	u.p=b.at(6,4)
	b.land[u.p]="平地"
	b.land[v.p]="平地"
	var atk=b.damage(v,u)
	var take=b.damage(u,v)
	var state=b.arts.rng.state
	var r=b.arts.forecast(b,h,v.p)
	var weak=b.arts.forecast(b,h,v.p,true)
	check(r.rows[0].id==v.id and b.arts.rng.state==state and not v.effects,"pure forecast")
	var amount=r.rows[0].effect.penalty
	check(amount>0 and amount<=.8 and weak.rows[0].effect.penalty==amount*.5,"counter halves")
	check(weak.rows[0].effect.range_loss==0 and r.duration==3,"counter preserves range")
	check("攻防" in b.arts.summary(r) and "攻防" in b.arts.detail(b,h,"迷阵"),"preview")
	b.arts.resolve(b,h,r)
	check(b.damage(v,u)<atk and b.damage(u,v)>take and b.radius(v)==1,"maze combat")
	v.effects["离间"]={penalty=.3,left=2}
	check(b.disruption(v)==amount,"no stacking")
	h.done=false
	check(not b.attack(h,v.p),"once per battle")
	for i in 3:b.arts.tick(b,1)
	check(not v.effects and b.damage(v,u)==atk and b.damage(u,v)==take and b.radius(v)==2,"expiry")
	b.units.erase(h.id)
	check(b.morale(0)==Vector2i(14,11),"lost spirit")
	print("Balance checks=",checks," failures=",failures)
	quit(1 if failures else 0)
