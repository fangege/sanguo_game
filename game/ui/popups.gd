extends RefCounted
const Profile=preload("res://game/shared/profile.gd")

const Tactics=preload("res://game/hex/stratagems.gd")
const PAGE_SIZE=8
var tactics=Tactics.new()

func pick_action(s,key):
	if not s.muster.can_choose(s):return
	var e=s.event
	var c=s.cities[e.p]
	if not e.has("defense_picker"):
		if key=="守城选将":
			var slots=e.left.duplicate()
			slots.erase(c.gov)
			e.defense_picker={slots=slots,index=0,page=0,places=s.muster.choices(s,c)}
		elif key=="推荐守将":s.muster.choose(s,s.muster.recommend(s,s.muster.choices(s,c)))
		return
	var d=e.defense_picker
	match key:
		"取消选将":e.erase("defense_picker")
		"确认选将":
			if s.muster.choose(s,d.slots):e.erase("defense_picker")
		"推荐守将":
			d.slots=s.muster.recommend(s,d.places)
			d.index=0
		"选将上一页":d.page=maxi(0,d.page-1)
		"选将下一页":d.page=mini(maxi(0,ceili(d.places.size()/float(PAGE_SIZE))-1),d.page+1)
		_:
			if key.begins_with("守位/"):
				var i=int(key.get_slice("/",1))
				if i>=0 and i<d.slots.size():d.index=i
			elif key.begins_with("替将/"):
				var n=key.get_slice("/",1)
				if n not in d.places or not d.slots:return
				if n in d.slots:d.index=d.slots.find(n)
				else:
					d.slots[d.index]=n
					d.index=(d.index+1)%d.slots.size()

func pick_view(h,c,d):
	h.window(c.title+"  ·  守城选将",112)
	h.text(507,140,"先点上方要替换的武将，再点下方人选。仅本场生效。",17,h.mist)
	h.button(1096,130,158,"推荐","推荐守将",h.jade,not d.places.is_empty(),42)
	var gov=c.gov if h.s.economy.governed(h.s,c) else ""
	for j in 4:
		var x=179+j*273
		var n=gov if j==0 else d.slots[j-1] if j<=d.slots.size() else ""
		var chosen=j>0 and j-1==d.index and not n.is_empty()
		var r=Rect2(x,201,259,90)
		if j and n:h.buttons.append([r,"守位/"+str(j-1)])
		h.box(x,201,259,90,h.jade if chosen else h.pale if n and j and r.has_point(h.g.mouse) else h.ink,h.gold if chosen else h.brass if not j else h.hair)
		if not n:
			h.center(x+129,233,"太守缺席" if not j else "无可用武将",17,h.dim)
			continue
		h.portrait(n,x+14,215,62)
		h.text(x+91,215,n,21,h.gold if not j or chosen else h.white)
		h.text(x+91,252,"太守 · 固定" if not j else "当前替换位" if chosen else d.places[n],15,h.mist)
	var pool=d.places.keys()
	var pages=maxi(1,ceili(pool.size()/float(PAGE_SIZE)))
	h.text(181,304,"可选武将  %d"%pool.size(),17,h.gold)
	h.text(852,304,"驻军、驻城队伍和援军的兵力保持不变",16,h.muted)
	if not pool:h.center(720,459,"城内暂无其他可出战武将",20,h.mist)
	for i in range(d.page*PAGE_SIZE,mini(pool.size(),(d.page+1)*PAGE_SIZE)):
		var x=179+(i%2)*546
		var y=338+int((i%PAGE_SIZE)/2)*69
		var n=pool[i]
		var u=h.s.heroes[n]
		var picked=n in d.slots
		var r=Rect2(x,y,532,64)
		h.buttons.append([r,"替将/"+n])
		h.draw_rect(r,h.pale if r.has_point(h.g.mouse) else Color("244e4e") if picked else Color("162e39"))
		h.portrait(n,x+10,y+10,44)
		h.text(x+68,y+6,n,18,h.gold if picked else h.white)
		h.text(x+68,y+33,d.places[n],14,h.muted,122)
		h.text(x+195,y+6,"武 %d     统 %d     智 %d"%[u.war,u.lead,u.wit],16,h.white)
		var plans={title=n,plans=[]}
		tactics.learn(plans,u.wit)
		h.text(x+195,y+33," · ".join(plans.plans) if plans.plans else "体力 %d"%u.energy,15,h.amber if plans.plans else h.mist)
		h.center(x+474,y+20,"已上阵" if picked else "换入",16,h.gold if picked else h.white)
	h.officer_footer(pages,d.page,"选将")
	h.button(179,638,170,"取消","取消选将",h.pale,true,40)
	h.button(1064,638,192,"确认上阵","确认选将",h.jade,true,40)

func meet(h):
	var e=h.s.event
	var result=e.kind=="战报"
	var site=h.s.cities.get(e.p)
	var loc=site.title if site else "野外 %d，%d"%[e.p%h.s.w,int(e.p/h.s.w)]
	if e.p in h.s.state.fords:loc=h.s.state.fords[e.p].title
	if e.has("defense_picker"):pick_view(h,site,e.defense_picker);return
	if e.has("escape"):breakout(h,e.escape,loc);return
	if e.kind=="宣战":h.g.dialogs.draw(h,e,loc);return
	if result:
		h.window(("手动战报  ·  " if e.has("manual") else "战报  ·  ")+loc+"    "+e.sides[0 if e.win else 1]+"胜",112)
		h.text(724,140,"第 %d 回合   ·   %s 对 %s"%[e.day+1,e.sides[0],e.sides[1]],17,h.amber)
		if e.has("plan"):h.text(1000,140,h.s.growth.PLANS[e.plan]+" 对 "+h.s.growth.PLANS[e.enemy_plan],16,h.white)
	else:
		h.window(("守粮耗尽 · 野战" if e.get("starved",false) else "出城野战" if e.get("sortie",false) else "攻粮耗尽 · 攻城" if e.get("forced_assault",false) else "据点遇袭" if e.get("protect",false) else "两军相遇" if e.f>=0 else "兵临城下")+"    /    "+loc,112)
		if h.s.muster.can_choose(h.s):
			h.button(464,132,138,"守城选将","守城选将",h.jade,true,42)
			h.button(611,132,98,"推荐","推荐守将",h.pale,true,42)
		if e.has("plan"):
			h.text(726,140,"我方 "+h.s.growth.PLANS[e.plan]+"   ·   敌方 "+h.s.growth.PLANS[e.enemy_plan],16,h.amber)
			h.button(974,132,279,"战术  "+h.s.growth.RULE[e.plan]+"  ›","战术",h.jade,e.rank>0,42)
	if not result:h.s.muster.scan(h.s,e)
	if e.get("aids",[]):
		var ready=e.aids.filter(func(a):return a.on)
		var separate=not result and not Profile.lite
		h.button(1054 if separate else 178,640 if separate else (593 if result else 610),202,("援军战报" if result else "选择援军")+" %d / %d"%[ready.size(),e.aids.size()],"集结",h.jade,true,32)
	var participants=e.left+e.get("left_bench",[])+e.right+e.get("bench",[])
	var pages=maxi(1,ceili(participants.size()/8.0))
	var page=clampi(e.get("list_page",0),0,pages-1)
	var places={}
	for n in e.left:places[n]="我军"
	for n in e.right:places[n]="敌军"
	for n in e.get("bench",[]):places[n]="预备"
	var siege=not result and site and site.type=="city" and h.s.economy.modern and not e.get("sortie",false) and (e.f==-1 or e.get("protect",false))
	var defender=0 if e.get("protect",false) else 1
	if siege and site.gov in (e.left if defender==0 else e.right):
		places[site.gov]="我军 · 太守" if defender==0 else "敌军 · 太守"
	if result:
		for n in participants:
			var dest=e.get("fates",{}).get(n,{}).get("where","")
			places[n]=e.sides[0 if n in e.left or n in e.get("left_bench",[]) else 1]+(" · "+dest if dest else "")
	h.officer_table(h.sorted_names(participants,"battle",places).slice(page*8,page*8+8),places,"battle")
	h.officer_footer(pages,page,"战")
	for i in 2:
		var y=201+i*164 if result else 208+i*129
		var total=e.own if i==0 else e.other
		h.box(178,y,202,156 if result else 116,Color("1b3649") if i==0 else Color("492b2a"))
		if result:
			var lost=e.lost if i==0 else e.kill
			var counts=e.totals[i]
			h.center(279,y+7,e.sides[i]+("  ·  胜" if e.win==(i==0) else "  ·  败"),18,h.gold)
			h.center(279,y+37,"%d  →  %d 兵"%[total,total-lost],17)
			h.center(279,y+65,("主力减员  %d" if e.has("surrender") else "兵力损失  %d")%lost,17,h.coral)
			h.center(279,y+97,"阵亡 %d    负伤 %d"%[counts["阵亡"],counts["负伤"]],15,h.white)
			h.center(279,y+125,"被俘 %d    投降 %d"%[counts["被俘"],counts["投降"]],15,h.amber)
		else:
			h.center(279,y+10,"我军" if i==0 else e.title,20,h.gold)
			if siege and i==defender:
				var main=h.s.muster.strength_at(h.s,site)
				var relief=0
				for r in e.aids:
					if r.on and r.side==i:relief+=r.n
				h.center(279,y+43,"守城合计  %d"%(main+relief),17)
				h.explain(Rect2(178,y+35,202,70),"驻军 %d  ·  驻城队伍 %d  ·  援军 %d"%[site.guard,main-site.guard,relief])
			else:h.center(279,y+46,"兵力  %d"%total,17)
			h.center(279,y+79,"%d 名武将"%(e.left.size() if i==0 else e.right.size()),16,h.muted)
	if result:
		if e.get("rescued",[]):
			var names="、".join(e.rescued)
			var short=names if names.length()<=7 else e.rescued[0]+"等%d人"%e.rescued.size()
			h.box(130,701,250,41)
			h.center(255,710,"解救 · "+short,16,h.gold)
			h.explain(Rect2(130,701,250,41),"归队武将 · "+names)
		var gear=e.get("gear_result",{})
		if gear and (gear.taken or gear.broken or gear.inherited):
			var labels=[]
			for key in ["taken","inherited","broken"]:
				if gear[key]:
					labels.append({"taken":"缴获","inherited":"接收","broken":"战损"}[key]+" "+gear[key][0]+(" 等%d件"%gear[key].size() if gear[key].size()>1 else ""))
			h.box(390,746,660,38)
			h.center(720,754,"    ".join(labels),16,h.gold)
		if e.get("impact",""):
			h.box(390,700,660,42)
			h.center(720,710,e.impact,16,h.gold)
		if e.has("surrender"):
			var row=e.surrender
			if row.has("alive"):
				var rate="无战损" if not row.loss else "%.1f%%"%(row.rate*100.)
				var title=e.sides[0 if e.win else 1]
				h.center(279,523,"%s俘兵 %d"%[title,row.total],15,h.gold)
				h.center(279,545,"余兵 %d   伤俘 %d"%[row.alive,row.wounded],14,h.white)
				var summary="胜方救回 %d"%row.recovered if row.has("recovered") else "伤俘率 "+rate
				if row.get("sent",0):summary+="  押送 %d"%row.sent
				h.center(279,566,summary+" · 详情",14,h.amber)
				var detail="含援军 · 胜方战损 %d    败方战损 %d    其中阵亡 %d"%[row.winner_loss,row.loss,row.dead]
				if row.has("recovered"):
					detail="胜方战损 %d    救回 %d（%.1f%%）    阵亡 %d"%[row.winner_loss,row.recovered,100.*row.winner_rate,row.winner_dead]
					detail+="\n败方战损 %d    伤俘 %d（%s）    阵亡 %d"%[row.loss,row.wounded,rate,row.dead]
					detail+="\n含援军。双方分别按本方战损占比 × 40% 救治，最低 10%。"
				else:detail+="\n败方余兵全部被俘。伤俘率为败方战损占比 × 40%，最低 10%。"
				detail+="\n俘兵 %d    补队 %d    预备 %d    解散 %d"%[row.total,row.joined,row.reserve,row.dismissed]
				if row.get("winner_routed",0)+row.get("loser_routed",0):
					detail+="\n溃兵归队 %d    被俘 %d（已计入余兵）"%[row.winner_routed,row.loser_routed]
				if row.get("sent",0):detail+="\n运输队 %03d    押送 %d → %s"%[row.convoy_id,row.sent,row.destination]
				if e.has("waves"):detail+="\n攻城 %d 轮    城防 −%d"%[e.waves,e.wall_loss]
				h.explain(Rect2(178,523,202,64),detail)
			else:
				h.center(279,529,("我军" if e.win else "敌军")+"俘兵 %d  补队 %d"%[row.total,row.joined],15,h.gold)
				h.center(279,557,"预备 %d  解散 %d"%[row.reserve,row.dismissed],15,h.white)
		else:
			h.center(279,530,e.get("escape_result",e.get("manual",{}).get("reason","兵损含伤亡与溃散")),14,h.gold if e.has("escape_result") else h.muted)
		if e.has("waves") and not e.has("surrender"):
			h.center(279,561,"%d 轮 · 城防 −%d"%[e.waves,e.wall_loss],16,h.gold)
			h.explain(Rect2(178,553,202,36),e.detail.left(64) if e.detail else "空城接管")
		h.button(178,634,202,"继续结算" if h.g.turns.active and not h.s.state.ends else "返回地图","返回地图",h.jade,true,46)
	else:
		var estimate=h.s.encounter.estimate(h.s,e)
		var sure=estimate>=h.s.encounter.WIN_THRESHOLD
		h.center(279,469,"自动胜率  %d%%"%estimate,20,h.gold)
		if e.has("reserve") and not siege:h.center(1095,685 if not Profile.lite and e.get("aids",[]) else 647,"预备 %d 兵 · 手动合战"%e.reserve,16,h.amber)
		var playable=e.own>0 and e.other>0
		h.button(178,505,202,"六角战场  ·  推荐","六角战场",h.red,playable,50)
		h.button(178,560,202,"即时战斗  RTS","手动战斗",h.jade,playable,39)
		h.button(178,604,202,"自动结算 · 必胜" if sure else "自动结算","自动战斗",h.jade if sure or not playable else h.pale,true,38)
		h.explain(Rect2(178,604,202,38),"自动胜率达到 80% 时自动结算必胜，仍有战损。六角与即时战斗按实际战况结算。")
		if e.get("sortie",false):
			if h.s.war.can_cancel_sortie(h.s):
				h.button(178,648,202,"取消出击" if h.g.mobile.enabled else "取消出击  Esc","取消出击",h.pale,true,38)
				h.explain(Rect2(178,648,202,38),"继续守城，保留本回合出击机会")
			return
		if not e.get("protect",false) and not e.get("forced_assault",false):h.button(178,648,202,"撤退")
		elif site and e.get("protect",false):
			h.button(178,648,202,"突围","突围",h.pale,true,36)
			h.explain(Rect2(178,648,202,36),"弃城撤军，点击查看成功率、预计损失与撤往据点。")

func popup(h):
	if h.s.event:h.meet();return
	if h.s.state.ends:
		h.window(h.s.state.ends)
		h.center(720,311,"第 %d 回合    已占领 %d 处据点"%[h.s.state.day+1,h.s.cities.values().filter(func(c):return c.side==h.s.player).size()],23)
		h.button(612,537,216,"重新出征","",h.red)
		return
	match h.g.panel:
		"围城就绪":h.g.dialogs.draw_siege(h)
		"征召武将","遣散确认":h.hiring.draw(h)
		"菜单设置":h.menu.settings(h)
		"敌情":h.news_panel()
		"驻城调配":h.g.transfer.draw(h)
		"部队列表":h.squad_book()
		"解散确认":h.confirm_dismiss()
		"军务":h.agenda_panel()
		"己方武将","全国武将","全国城池","势力地图":h.ranks.draw(h)
		"战局":h.standings()
		"城池":h.city()
		"处置俘将":h.prisoner_panel()
		"出征":h.dispatch()
		"渡口":
			var p=h.g.selected_build
			var side=h.s.river.owner(h.s,p)
			var river=h.s.river
			var neutral=river.public_bank(h.s,p)
			h.window(river.docks[p]+"    ·    "+("公共渡口" if neutral else h.s.side_name(side)+"军"))
			if neutral:
				h.center(720,231,river.bank_label(h.s,p),21,h.gold)
				h.center(720,304,"右键"+river.docks[river.opposite[p]]+"过河。遇敌军驻守时需交战。",20,h.white)
				h.center(720,359,"己方部队停在岸边即可驻防。长途水运请前往港口。",19,h.mist)
			elif p in river.seaports:
				h.center(720,231,"海港守军 %d 人"%h.s.state.fords[p].men,22,h.gold)
				h.center(720,304,river.coasts[p]+" · "+h.s.cities[river.seaports[p]].title+"方向",20,h.white)
				h.center(720,359,"抵达己方海港后，右键另一座海港直航。敌港需先攻占。",19,h.mist)
			else:
				h.center(720,231,"所在据点 · "+h.s.cities[p].title,22,h.gold)
				if p in river.opposite:h.center(720,304,"可渡至"+river.docks[river.opposite[p]]+"，无需造船。",20,h.white)
				h.center(720,359,"己方港口造船后可远航，右键其他港口登陆。" if p in river.ports else "此处只通对岸，长途水运请前往港口。",19,h.mist)
			h.center(720,407,"上岸后本回合行动点归零。",20,h.gold)
			h.button(620,517,200,"返回地图","关闭")
		"帮助":
			h.window("军令    ·    主地图操作")
			if not Profile.lite:
				h.style_choices(404,626)
				h.text(303,634,"主题 F10",16,h.gold)
			var lines=["左键选队，右键立即移动。每队每回合 64 点，耗尽后下回合续行。","右键友军跟随。右键己城入驻，入城后可恢复体力、养伤、调兵。Z 查看队伍。","普通渡口只通对岸，空岸直接过河，有敌军驻守才交战。港口可远航。","登陆清空本回合行动点，余程下轮续行。F 定位起始港，港口直航消耗一艘船。","WASD 或方向键平移，滚轮缩放。Q/E 旋转，PgUp/PgDn 俯仰，退格键停止行军。","I 敌军，L 军务，V 范围，青色当轮，金色后续。空格待命队，回车结束回合。","左下小地图左键定位、右键下令。Home 本营，N 回正，M 全图，G 天下，R 重开。","Shift + 回车连行至多五轮。行动中空格加速，Esc 本轮停。J 回看战报。","B 查看己方城池，U 查看天下。城市自动发展，预估胜率达 80% 时自动战斗必胜。"]
			lines.append("系统可单独换菜单皮肤。势力栏左键定位、右键外交。点城关窗后可用城令。")
			if Profile.lite:
				lines[4]="WASD 或方向键平移，中键拖图，滚轮缩放。触屏点按查看，长按下令，双指缩放。"
				lines[-1]="势力栏左键定位、右键外交。点城关窗后可用城令。"
			for i in lines.size():h.text(301,196+i*37,lines[i],18)
			h.button(301,572,174,"保存 / 加载","档案")
			h.button(494,572,174,"势力地图","势力地图",h.jade)
			h.button(690,572,174,"返回本营","本营")
			h.button(881,572,124,"重新开始","重开")
			h.button(1016,572,134,"配色 F11","配色",h.jade)
		"重开":
			h.window("重新开始")
			h.center(720,322,"未保存的进度将丢失，确定重新出征？",23)
			h.button(612,514,216,"重新出征","",h.red)
		"设施":
			var t=h.s.state.buildings[h.g.selected_build]
			h.window(t+"    ·    野外设施")
			h.center(720,293,{"市集":"交易获得 240 金","营寨":"士气恢复至 100","矿场":"采掘获得 240 金","农田":"最多补给 300 粮草","兵营":"野外兵营不补兵，请先入城，再点队伍旁的调配","烽火台":"查阅军报"}[t],22,h.gold)
			h.center(720,374,"先右键前往此处，再选中部队并点击设施。每处每日可用一次。",18)
			if t!="兵营":h.button(618,517,204,"利用","",h.jade)
		"军报":
			h.window("军报    ·    最近军情")
			for i in mini(9,h.s.state.log.size()):h.text(306,204+i*47,h.s.state.log[i],17)
		"宝库":h.vault.draw(h)
		"人物":h.person.draw(h)
		"成长":h.career()
		"武将","军情":
			h.officer_book()

func breakout(h,plan,loc):
	h.window("弃城突围  ·  "+loc)
	var available=plan.to>=0 and plan.odds>0
	h.center(720,218,"突围成功率  %d%%"%plan.odds,31,h.gold)
	h.center(720,280,"城内 %d 兵  ·  %d 将       对阵       攻城主力 %d 兵"%[plan.own,plan.names.size(),plan.enemy],20)
	h.center(720,324,"城内各队共同突围，双方外围援军均不参战。",17,h.muted)
	h.box(315,370,810,144,h.ink,h.brass)
	if available:
		h.center(720,388,"成功  ·  损失 %d 兵，%d 兵生还，武将与队伍撤至%s"%[plan.lost,plan.own-plan.lost,h.s.cities[plan.to].title],19,h.gold)
		h.center(720,429,"驻城队伍保留编制，本轮无法再行动。驻军就近补入己方据点。",16)
		h.center(720,465,"兵营满员，另有 %d 人卸甲归民。"%plan.retired if plan.retired else "驻军按兵种转移，优先补充最近的据点。",16,h.muted)
	else:
		h.center(720,425,"没有其他安全的己方据点，无法突围。" if plan.to<0 else "敌军兵力过强，无法突围。",21,h.coral)
	h.center(720,539,"无论成败都会失城。失败则全军溃散，武将按城破规则处置。",18,h.coral)
	h.button(403,604,278,"返回守城","取消突围",h.jade,true,49)
	h.button(759,604,278,"确认弃城突围","确认突围",h.red,available,49)
