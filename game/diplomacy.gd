extends RefCounted

var side=""
var mode=0
var amount=0
var notice=""
var preview={}
var stats={}
var overview=false

func rivals(s):
	return s.cfg.starts.keys().filter(func(x):return x!=s.player and x not in s.state.defeated and s.total(x)>0)

func open(g):
	var list=rivals(g.sim)
	if not list:return
	overview=false
	g.panel="外交"
	stats=g.sim.alliance.situation(g.sim)
	select_side(g.sim.alliance.pending(g.sim).get("side",list[0]))

func select_side(x):
	preview={}
	side=x
	mode=0
	amount=0
	notice=""

func action(g,k):
	var s=g.sim
	if s.alliance.pending(s):
		if k in ["接受盟约","拒绝盟约","关闭"]:
			s.alliance.answer(s,k=="接受盟约")
			if s.alliance.pending(s):
				g.hud.buttons.clear()
				open(g)
				return
			g.panel="处置俘将" if s.prisoners() else ""
			g.chosen=""
			g.execution=""
			g.page=0
		return
	if k=="关闭":g.panel="";return
	if k=="天下关系" or k=="返回交涉":
		overview=k=="天下关系"
		return
	if overview:return
	if k.begins_with("议和/"):
		select_side(k.get_slice("/",1))
		return
	if g.turns.active:return
	if not s.peace.fighting(s,s.player,side):
		if k=="提出结盟":
			notice=s.alliance.propose(s,side,amount)
		elif k.begins_with("赠金/"):
			amount=clampi(amount+int(k.get_slice("/",1)),0,2500)
			notice=""
		return
	notice=""
	if k in ["无偿","给钱","索要"]:
		mode={"无偿":0,"给钱":1,"索要":-1}[k]
		amount=500 if mode else 0
	elif k.begins_with("金额/") and mode:
		amount=clampi(amount+int(k.get_slice("/",1)),100,999900)
	elif k=="提出议和":
		notice=s.peace.propose(s,side,mode*amount)

func strength(h,side,amount):
	var s=h.s
	if not s.sight.enabled or s.sight.shared(s,side):return "对方 %d 兵"%amount
	return "已见 %d 兵"%h.ranks.totals(s)[side].troops

func draw(h):
	var s=h.s
	var q=s.alliance.pending(s)
	if q.get("peace32",false):
		h.window("议和请求",112)
		h.center(720,236,s.side_name(q.side)+"遣使求和",28,h.gold)
		h.center(720,310,"停战十二个月    ·    对方奉上 %d 金"%q.gift,22)
		h.center(720,383,"签约后双方撤销冲突的行军与围城命令，和约优先于盟约。",18)
		h.center(720,430,"双方均可保留现有领地。关闭视为拒绝。",17,h.muted)
		h.button(474,535,220,"同意议和","接受盟约",h.jade)
		h.button(746,535,220,"拒绝议和","拒绝盟约")
		return
	if q:
		h.window("续盟请求" if q.renew else "结盟请求",112)
		h.center(720,236,s.side_name(q.side)+("的盟约已到期" if q.renew else "提议与我方结盟"),28,h.gold)
		h.center(720,306,"我方 %d 兵      %s      盟约 10 回合"%[stats[s.player].men,strength(h,q.side,stats[q.side].men)],20)
		var decision=s.alliance.renewal(s,q.side,s.player,stats) if q.renew else {}
		var willing=decision.willing if q.renew else s.alliance.score(s,q.side,s.player,stats)>=45
		h.center(720,362,"同盟共享视野、借道和援战，已有和约优先。" if s.sight.enabled else "双方共享战争、允许借道、自动援战。已有和约优先。",19)
		h.center(720,414,"续盟考量　"+decision.reason if q.renew else risk_text(s,q.side),17,h.gold)
		h.center(720,464,"对方愿意签约" if willing else "对方决定不续盟" if q.renew else "对方已撤回提议",18)
		if willing:h.button(474,535,220,"同意续盟" if q.renew else "接受结盟","接受盟约",h.jade)
		h.button(746 if willing else 610,535,220,("不再续盟" if q.renew else "拒绝结盟") if willing else "知道了","拒绝盟约")
		h.center(720,615,"关闭视为拒绝",16,h.muted)
		return
	if overview:
		draw_relations(h)
		return
	h.window("外交",112)
	h.button(962,133,168,"天下关系","天下关系",h.jade)
	h.text(354,141,"我方盟友 %d / %d    ·    盟期 10 回合，独立续盟"%[s.alliance.partners(s,s.player).size(),s.alliance.LIMIT],17,h.muted)
	var y=204
	for x in rivals(s):
		var days=s.peace.remaining(s,s.player,x)
		var status="和约剩 %d 回合"%days if days else "交战中" if s.peace.fighting(s,s.player,x) else "未交战"
		var friends=s.alliance.partners(s,x)
		if s.player in friends:status="同盟剩 %d 回合"%s.alliance.remaining(s,x,s.player)
		elif friends:status+=" · %d盟"%friends.size()
		h.button(180,y,348,"%s    %s%d 城    %s"%[s.side_name(x),"见" if s.sight.enabled and not s.sight.shared(s,x) else "",s.sight.count_sites(s,x),status],"议和/"+x,h.jade if side==x else h.pale,true,36)
		y+=41
	if not s.peace.fighting(s,s.player,side):
		treaty(h)
		return
	# The campaign is paused while this panel is open. Recheck on submission.
	var token=[s.revision,amount*mode]
	if preview.get("token")!=token:preview={token=token,result=s.peace.assess(s,side,amount*mode)}
	var result=preview.result
	h.text(578,211,"与%s议和"%s.side_name(side),26,h.gold)
	h.text(578,265,"我方兵力  %d      %s      我方国库  %d 金"%[result.ours,strength(h,side,result.theirs),s.economy.funds[s.player]],19)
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
	h.button(578,526,646,"提出议和    ·    "+terms,"提出议和",h.jade,not result.block)
	h.text(578,603,notice if notice else "直接交战持续至议和。签约后撤销冲突军令，停战 10 回合。",18,h.gold if notice else h.muted)

func risk_text(s,y):
	var names=s.alliance.risks(s,s.player,y)
	return "新增交战势力　"+("、".join(names) if names else "无")

func treaty(h):
	var s=h.s
	var me=s.player
	var a=s.alliance
	var left=s.peace.remaining(s,me,side)
	h.text(578,211,s.side_name(side)+"   ·   "+("盟约生效" if a.linked(s,me,side) else "和约剩 %d 回合"%left if left else "未交战"),25,h.gold)
	h.text(578,267,"我方 %d 兵      %s      国库 %d 金"%[stats[me].men,strength(h,side,stats[side].men),s.economy.funds[me]],19)
	if a.linked(s,me,side):
		h.text(578,339,"同盟剩余 %d 回合，到期双方重新决定是否续盟"%a.remaining(s,me,side),21,h.gold)
		h.text(578,407,"正在共享视野，可借道盟城与海港，相邻盟军自动援战。" if s.sight.enabled else "可借道盟城、海港，相邻盟军自动支援共同战争。",18)
		h.text(578,460,"各自议和，和约优先。盟友的胜仗不能用于索款。",18)
		h.text(578,566,notice,18,h.gold)
		return
	var why=a.blocked(s,me,side)
	if why:
		h.text(578,342,why,20,h.gold)
		for x in [me,side]:
			var names=a.partners(s,x).map(func(y):return s.side_name(y))
			if names:h.text(578,402 if x==me else 454,s.side_name(x)+"的盟友　"+"、".join(names),19,h.white,657)
		return
	h.text(578,322,risk_text(s,side),17,h.gold,665)
	h.text(578,365,"共享视野、战争、借道和援战。十二个月后可续盟。" if s.sight.enabled else "共享战争、借道和援战。独立议和，十二个月后可续盟。",17)
	h.button(578,420,128,"-500","赠金/-500",h.pale,amount>0)
	h.center(899,426,"赠送 %d 金"%amount if amount else "无偿结盟",21,h.gold)
	h.button(1088,420,128,"+500","赠金/500",h.pale,amount<2500)
	var willing=a.score(s,side,me,stats,amount)>=45
	h.text(578,491,"对方愿意结盟" if willing else "对方认为共同威胁不足或参战风险过高",18,h.gold)
	h.button(578,542,638,"提出结盟 · 10 回合","提出结盟",h.jade,amount<=s.economy.funds[me])
	h.text(578,606,notice if notice else "赠金仅在同意后支付。已有双方和约将升级为同盟。",17,h.muted)

func relation(s,a,b):
	if s.alliance.linked(s,a,b):return "同盟 "+str(s.alliance.remaining(s,a,b))
	var days=s.peace.remaining(s,a,b)
	if days:return "和约 "+str(days)
	return "交战" if s.peace.fighting(s,a,b) else "未交战"

func draw_relations(h):
	var s=h.s
	var sides=[s.player]+rivals(s)
	h.window("天下关系",112)
	h.button(962,133,168,"返回交涉","返回交涉",h.jade)
	h.text(387,142,"行列交叉处查看关系，数字为剩余回合。",17,h.muted)
	var width=mini(145,int(960/sides.size()))
	var height=mini(61,int(420/sides.size()))
	var base=720-(width*sides.size()+112)*.5
	var start=base+112
	var mouse=h.g.mouse
	var focus="金色名称为我方，悬停格子查看双方势力。"
	var colors={"交战":Color("772f29"),"未交战":Color("273a42"),"同盟":Color("175d47"),"和约":Color("214f78")}
	for i in sides.size():
		var a=sides[i]
		var y=233+i*height
		var col=h.gold if a==s.player else h.white
		h.center(base+54,y+(height-20)*.5,s.side_name(a),16,col)
		h.center(start+(i+.5)*width,198,s.side_name(a),16,col)
		for j in sides.size():
			var x=start+j*width
			var rect=Rect2(x,y,width-3,height-3)
			if i==j:
				h.center(rect.get_center().x,y+(height-21)*.5,"—",15,h.dim)
				continue
			var b=sides[j]
			var label=relation(s,a,b)
			var kind=label.get_slice(" ",0)
			h.draw_rect(rect,colors[kind])
			h.center(rect.get_center().x,y+(height-21)*.5,label,15,h.muted if kind=="未交战" else h.white)
			if rect.has_point(mouse):
				h.draw_rect(rect,h.gold,false,2)
				focus=s.side_name(a)+"  ·  "+s.side_name(b)+"     "+label.replace(" ","剩 ")+(" 回合" if " " in label else "")
	h.center(720,657,focus,16,h.gold)
