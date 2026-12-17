extends RefCounted

var side=""
var mode=0
var amount=0
var notice=""

func rivals(s):
	return s.cfg.starts.keys().filter(func(x):return x!=s.player and x not in s.state.defeated and s.total(x)>0)

func open(g):
	var list=rivals(g.sim)
	if not list:return
	g.panel="外交"
	select_side(list[0])

func select_side(x):
	side=x
	mode=0
	amount=0
	notice=""

func action(g,k):
	if k=="关闭":g.panel="";return
	if k.begins_with("议和/"):
		select_side(k.get_slice("/",1))
		return
	var s=g.sim
	if g.turns.active or s.at_peace(s.player,side):return
	notice=""
	if k in ["无偿","给钱","索要"]:
		mode={"无偿":0,"给钱":1,"索要":-1}[k]
		amount=500 if mode else 0
	elif k.begins_with("金额/") and mode:
		amount=clampi(amount+int(k.get_slice("/",1)),100,999900)
	elif k=="提出议和":
		notice=s.peace.propose(s,side,mode*amount)

func draw(h):
	var s=h.s
	h.window("外交 · 议和",112)
	h.text(427,141,"和约持续 10 回合，双方不能交战或借道，期满自动解除",17,h.muted)
	var y=204
	for x in rivals(s):
		var days=s.peace.remaining(s,s.player,x)
		var status="和约剩 %d 回合"%days if days else "可议和"
		h.button(180,y,348,"%s    %d 城    %s"%[s.side_name(x),s.total(x),status],"议和/"+x,h.jade if side==x else h.pale,true,36)
		y+=41
	var left=s.peace.remaining(s,s.player,side)
	var result=s.peace.assess(s,side,amount*mode)
	h.text(578,211,"与%s议和"%s.side_name(side),26,h.gold)
	h.text(578,265,"我方兵力  %d      对方兵力  %d      我方国库  %d 金"%[result.ours,result.theirs,s.economy.funds[s.player]],19)
	if left:
		h.text(578,355,"和约生效中 · 还剩 %d 回合"%left,24,h.gold)
		h.text(578,412,"第 %d 回合开始时解除。期满前不能毁约或重复议和。"%[s.state.day+left+1],18)
	else:
		var options=["无偿","给钱","索要"]
		for i in 3:
			h.button(578+i*220,326,206,options[i],"",h.jade if mode==1-i else h.pale)
		if mode:
			for i in 4:
				var step=[-1000,-100,100,1000][i]
				h.button(578+i*109+(214 if i>=2 else 0),390,98,"%+d"%step,"金额/"+str(step))
			h.center(897,396,"%d 金"%amount,22,h.gold)
		else:h.text(578,396,"双方无需支付金钱",18,h.muted)
		h.text(578,466,("愿意签约" if result.accept else "不愿签约")+"  ·  "+result.reason,18,h.gold)
		var terms="无偿" if not mode else ("支付 " if mode>0 else "索要 ")+str(amount)+" 金"
		h.button(578,526,646,"提出议和    ·    "+terms,"提出议和",h.jade)
	h.text(578,603,notice if notice else "签约后立即结算，撤销冲突军令。被拒不扣钱。",18,h.gold if notice else h.muted)
