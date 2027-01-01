extends RefCounted
const Works=preload("res://game/strategy/construction.gd")
const Drill=preload("res://game/strategy/training.gd")
const INFO=[
	"增强城墙与城门耐久，不占普通用地。",
	"每级增加一轮仓容和一轮围城安全量。",
	"提高本城粮产，实际入库受本城余量限制。",
	"增加本城税收，实际收入需扣除损耗和军费。",
	"提高自然增长速度，人口上限不变。",
	"民兵可转盾、枪、弓兵，加快民兵补充。",
	"民兵可转轻、重骑兵，提高战马产量及储量。",
	"太守、城内武将及驻城队伍中的武将受益。",
	"守方每轮自动射击一次，墙段被破即停火。",
	"提高本城铁的产量和储量上限，叠加铁星级。","民兵可转为投石兵，升级增加容量。"]
const SEALS=["防","储","农","商","民","军","骑","学","弩","铁","械"]
const TINT=["b98153","a08647","388781","b58b47","498770","9a5142","86584c","517d98","9e5135","536e84","936347"]
var chosen=""
var replace=""
var remove=false
var abandon=false
var notice=""

func select(k):
	chosen=k
	abandon=false
	remove=false
	notice=""

func open(g,c):
	replace=""
	select(c.get("project",{}).get("kind","城墙"))
	g.panel="城市建设"

func action(g,key):
	var s=g.sim
	var c=s.cities.get(g.city_id)
	if not c or c.side!=s.player or c.type!="city" or s.event or g.turns.active or s.state.ends:
		g.panel=""
		return
	g.hud.buttons.clear()
	if key=="城市建设" and g.panel=="城池":open(g,c);return
	if g.panel!="城市建设":return
	if key in ["关闭","取消建设"]:
		if replace or remove or abandon:select(replace if replace else chosen);replace=""
		else:g.panel="城池"
		return
	if key=="太守建设":
		c.steward=not c.get("steward",false)
		notice=("委任太守建造、升级，保留军费，绝不拆改。" if s.economy.governed(s,c) else "太守空缺，任命后自动建设。") if c.steward else "已转为手动，在建工程继续施工。"
		s.revision+=1
		return
	if key.begins_with("建筑/"):
		var k=key.get_slice("/",1)
		if k not in Works.KINDS:return
		if replace and (k==Works.WALL or k in c.get("structures",{})):return
		select(k)
		return
	if key=="放弃停工" and Works.paused(s,c)=="城级不足":
		abandon=true
		notice="放弃后已付金钱不退，升级前的等级保留。"
		return
	if key=="确认放弃" and abandon and Works.paused(s,c)=="城级不足":
		abandon=false
		c.erase("project")
		s.revision+=1
		notice="已放弃停工项目，原有建筑保留。"
		return
	if c.has("project") or s.economy.siege(s,c):return
	var owned=chosen in c.get("structures",{}) and chosen!=Works.WALL
	if key=="拆除建筑" and owned:
		remove=true
		notice=""
	elif key=="改建建筑" and owned:
		replace=chosen
		select("")
	elif key=="确认工程" and chosen:
		var old=chosen if remove else replace
		var target="" if remove else chosen
		var q=Works.quote(s,c,target,old)
		if q.error:notice=q.error;return
		if Works.order(s,c,s.player,target,old):
			notice="已拆除%s，返还 %d 金。"%[chosen,q.back] if remove else "%s开工，预计 %d 回合完工。"%[chosen,q.days]
			if remove:chosen=""
			replace=""
			remove=false

func badge(h,x,y,i):
	var col=Color(TINT[i])
	var p=Vector2(x,y)
	var points=PackedVector2Array()
	for j in 8:points.append(p+Vector2.from_angle(PI*(.125+.25*j))*32.)
	h.draw_colored_polygon(points,col.darkened(.24))
	points.append(points[0])
	h.draw_polyline(points,h.gold,1.3,true)
	h.draw_arc(p,24,0,TAU,40,Color(h.white,.32),1,true)
	h.center(x,y-17,SEALS[i],27,h.white)

func effect(i,tier):
	if i==1:return "仓容%d轮 · 围城安全%d轮"%[10+tier,4+tier]
	if i==10:return "容纳 %d 人"%[0,200,400,800][tier] if tier else "训练投石兵"
	if Works.KINDS[i]=="弩塔":return "基础杀伤 %d"%Works.BOLTS[tier] if tier else "城墙自动射击"
	return Works.EFFECT[i]+(" +%d%%"%(Works.RATE[i]*tier) if tier else "")

func draw(h):
	var s=h.s
	var c=s.cities.get(h.g.city_id)
	if not c or c.side!=s.player or c.type!="city":h.g.panel="";return
	var v=c.get("structures",{})
	var p=c.get("project",{})
	var stopped=Works.paused(s,c)
	var n=Works.occupied(c)
	var cap=Works.slots(c)
	var auto=c.get("steward",false)
	var waiting=auto and not h.s.economy.governed(h.s,c)
	h.draw_rect(Rect2(0,0,1440,810),Color("061416bb"))
	h.plate(94,71,1252,668)
	h.title(135,96,c.title+" · 城市建设",32,h.gold)
	h.text(519,105,"国库  %d 金"%s.economy.funds[c.side],20,h.white)
	h.button(939,94,189,"太守自动建设  "+("待任" if waiting else "开" if auto else "关"),"太守建设",h.jade if auto else h.pale,true,46)
	h.explain(Rect2(939,94,189,46),"太守空缺时暂停新建和升级，在建工程照常。")
	h.button(1146,94,157,"返回城池" if not replace and not remove and not abandon else "取消操作","关闭",h.pale,true,46)
	h.draw_line(Vector2(133,155),Vector2(1305,155),h.brass,1)
	h.text(136,169,"用地 %d / %d    ·    城墙独立    ·    最高 %d 级"%[n,cap,Works.ceiling(c)],18,h.amber)
	h.text(612,169,"本城储粮  %d / %d"%[c.grain,Works.storage(c)],18,h.white)
	h.text(956,169,"太守 "+(c.gov if c.gov else "空缺")+"   ·   木材 %d 星"%s.corps.db.cities[c.id].wood,17,h.mist)
	for i in Works.KINDS.size():
		var k=Works.KINDS[i]
		var x=134+(i%2)*353
		var y=212+int(i/2)*73
		var r=Rect2(x,y,340,67)
		var enabled=not replace or (k!=Works.WALL and k not in v)
		var sel=chosen==k
		var hot=enabled and r.has_point(h.g.mouse)
		var lv=v.get(k,0)
		var real=Works.level(c,k)
		h.Art.keycap(h,r,false,sel,enabled,1. if hot else 0.)
		if enabled:h.buttons.append([r,"建筑/"+k])
		badge(h,x+48,y+34,i)
		h.title(x+93,y+6,k,24,h.white)
		var status="未建" if not lv else "%d 级"%lv
		if lv>real:status="仅 %d 级生效"%real if real else "停用"
		if p and p.kind==k:status=stopped if stopped else "施工 · %d 回合"%p.left
		elif k==replace:status="待改建"
		h.center(x+263,y+12,status,16,h.gold if lv or (p and p.kind==k) else h.mist)
		h.text(x+94,y+36,"仓容 %d 轮"%(10+real) if i==1 else effect(i,real),17,h.mist)
		for j in 3:h.draw_rect(Rect2(x+230+j*28,y+47,23,6),h.gold if j<real else h.brass if j<lv else Color("476168"))
		if not enabled:h.draw_rect(r,Color("07161b99"))
	h.Art.facet(h,Rect2(851,218,454,421),Color("193749"),Color("0a1a2c"),h.brass,12)
	detail(h,c,v,p,stopped)
	var hint=notice
	if not hint:
		if p:hint="%s %d 级  ·  "%[p.kind,p.tier]+(stopped+"，工程暂停" if stopped else "还需 %d 回合，完工后自动生效"%p.left)
		elif replace:hint="选择新建筑，确认后拆除%s并自动抵扣返款。"%replace
		elif stopped:hint="围城期间暂停建设、拆除和改建。"
		elif n>cap:hint="城级下降，超额建筑暂时停用。城市恢复后自动启用。"
		else:hint="选择左侧建筑查看详情。每城同时施工一项，太守政治和木材可缩短工期。"
	h.draw_line(Vector2(134,662),Vector2(1305,662),h.hair)
	h.text(140,681,hint,18,h.gold if notice or stopped else h.mist)

func detail(h,c,v,p,stopped):
	var s=h.s
	if not chosen and not replace:
		h.title(882,249,"用地已腾出",28,h.gold)
		h.text(882,316,"从左侧选择要建造或升级的建筑。",20)
		return
	if not chosen:
		h.title(882,249,replace+"改建",28,h.gold)
		h.text(882,316,"从左侧选择一座未建的普通建筑。",20)
		h.text(882,367,"旧建筑返还 %d 金，新建筑从一级建起。"%Works.refund(v[replace]),17,h.amber)
		h.button(882,556,392,"取消改建","取消建设",h.pale,true,51)
		return
	var i=Works.KINDS.find(chosen)
	var lv=v.get(chosen,0)
	var verb="拆除" if remove else "改建" if replace else "升级" if lv else "建造"
	var old=chosen if remove else replace
	var q=Works.quote(s,c,"" if remove else chosen,old)
	h.title(882,235,(replace+"  →  " if replace else "")+chosen,29,h.gold)
	h.text(882,278,INFO[i],16,h.mist)
	if chosen in Drill.SCHOOLS:h.text(882,300,"升级仅降低本城对应兵种的转兵费，材料不变。",15,h.amber)
	if chosen=="粮仓":h.text(882,300,"平时无霉损。围城时超出安全量的部分每轮损失 25%。",15,h.amber)
	if chosen=="弩塔":h.text(882,300,"射程同城墙投石车 · 自动结算守城战力每级 +5%",15,h.amber)
	for j in range(1,4):
		var y=325+(j-1)*38
		var col=h.gold if j==Works.level(c,chosen) else h.white if j<=Works.ceiling(c) else h.dim
		var line="%d 级  %s"%[j,effect(i,j)]
		if chosen in Drill.SCHOOLS:
			line+="  转兵费 -%d%%"%Drill.DISCOUNT[j] if Drill.DISCOUNT[j] else "  转兵原价"
		h.text(884,y,line,16 if chosen in Drill.SCHOOLS else 18,col)
		var status="已建" if j<=lv else "城级不足" if j>Works.ceiling(c) else "%d 金"%Works.price(s,c,j)
		h.center(1221,y,status,17,col)
	h.draw_line(Vector2(882,441),Vector2(1276,441),h.hair)
	if p:
		h.text(882,462,"%s %d 级  ·  "%[p.kind,p.tier]+(stopped if stopped else "剩余 %d 回合"%p.left),21,h.amber)
		h.draw_rect(Rect2(884,509,385,8),Color("334f55"))
		h.draw_rect(Rect2(884,509,385.*(p.days-p.left)/p.days,8),h.gold)
		if stopped=="城级不足":
			if abandon:
				h.button(882,547,192,"确认放弃","确认放弃",h.red,true,50)
				h.button(1084,547,190,"取消","取消建设",h.pale,true,50)
			else:h.button(882,555,392,"放弃停工项目（不退费）","放弃停工",h.red,true,51)
		return
	if stopped:h.text(882,474,"围城期间暂停建设",20,h.coral);return
	if old:
		var loss=Works.RATE[Works.KINDS.find(old)]*Works.level(c,old)
		var fee=Works.refund(v[old])
		h.text(882,454,"拆除粮仓 · 围城安全量减%d轮 · 返还 %d 金"%[Works.level(c,old),fee] if old=="粮仓" else "撤去弩塔 · 返还 %d 金"%fee if old=="弩塔" else "拆除%s · 失去 %d%% 加成 · 返还 %d 金"%[old,loss,fee],18,h.coral)
		var tip="仓容降至 %d，立即损失 %d 粮。"%[Works.base_storage(c),maxi(0,c.grain-Works.base_storage(c))] if old=="粮仓" else "原有战马保留，超额时暂停入库。" if old=="马厩" else "保留现有铁，超额时暂停入库。" if old=="铁匠铺" else "确认后原建筑立即拆除。"
		h.text(882,485,tip,16,h.mist)
	elif q.has("days"):
		h.text(882,462,"工期 %d 回合     费用 %d 金"%[q.days,q.price],20,h.amber)
	var label=q.error
	if not label:
		label="确认拆除  ·  返还 %d 金"%q.back if remove else "确认改建  ·  %s  ·  %d 回合"%[("支付 %d 金"%q.net if q.net>=0 else "返还 %d 金"%-q.net),q.days] if replace else "%s%s  ·  %d 级"%[verb,chosen,q.tier]
	h.button(882,514,392,label,"确认工程",h.red if old else h.jade,not q.error,50)
	if old:h.button(882,574,392,"取消","取消建设",h.pale,true,45)
	elif lv and chosen!=Works.WALL:
		h.button(882,574,190,"改建","改建建筑",h.pale,Works.occupied(c)<=Works.slots(c),45)
		h.button(1084,574,190,"拆除","拆除建筑",h.red,true,45)
