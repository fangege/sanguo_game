extends RefCounted
# Keep civilian selection separate from army IDs, including across saved games.
var selected=null

func active(g):
	if selected!=null and (g.selected or g.hud.menu.city>=0 or not is_same(g.sim.freight.find(g.sim,selected.id),selected)):
		selected=null
	return selected

func choose(g,id,center=false):
	var t=g.sim.freight.find(g.sim,id)
	if not t:return
	selected=t
	g.selected=[]
	g.hud.menu.city=-1
	g.hud.menu.target=""
	g.hud.menu.opened=""
	g.follow=false
	g.drag=null
	if center:
		g.leave_map()
		g.focus=g.sim.point(t.p)
		g.smooth=g.focus
	g.hud.buttons=[]
	g.hud.queue_redraw()

func pick(g,pos):
	var best=clampf(970./g.distance,13.,46.)
	var result=-1
	for t in g.sim.state.convoys:
		if t.side!=g.sim.player:continue
		var n=g.world.freight_view.fleet.get(t.id)
		if not is_instance_valid(n):continue
		var base=g.screen(n.position)
		var top=g.screen(n.position+Vector3.UP*2.7)
		if base.x<0:continue
		var d=Geometry2D.get_closest_point_to_segment(pos,base,top).distance_to(pos)
		if d<best:
			result=t.id
			best=d
	return result

func click(g,pos,twice):
	var id=pick(g,pos)
	if id<0:
		selected=null
		return false
	choose(g,id,twice)
	if twice:g.action("运队/"+str(id))
	return true

func target(g,pos):
	var id=g.pick(pos)
	if id>=10000:return id%10000
	if id in g.sim.armies:
		var a=g.sim.armies[id]
		return g.sim.nearest(a.pos) if a.port>=0 else a.p
	return g.hit(pos)

func send_food(g,uid):
	var t=active(g)
	if not t:return
	var s=g.sim
	if not s.freight.recipient(s,t.side,uid):s.msg("只能给己方有兵的部队送粮")
	elif not t.cargo[4]:s.msg("车上没有粮食，请先装粮")
	elif not s.freight.food_order(s,t.id,uid):s.msg("暂时无法会合，请检查通路和围城状态")
	elif t.has("recipient"):s.msg("已下令向%s运粮 · 随目标改道"%goal(s,t) if t.status!="欠费停运" else "欠费停运")

func order(g,p):
	var t=active(g)
	if not t:return false
	var s=g.sim
	if not s.freight.order(s,t.id,p):
		s.msg("无法前往，请检查通路和据点归属")
	elif not active(g):s.msg("物资已卸入本城")
	elif s.freight.parked(s,t):s.msg("已驻"+s.cities[t.p].title+"，可在驻城装卸中处理余货")
	elif t.dest<0:s.msg("运输队原地待命")
	else:s.msg("已下令前往 "+goal(s,t)+"  ·  退格键停下")
	return true

func action(g,k):
	if g.panel or g.sim.event or g.turns.active or g.sim.state.ends:return false
	if k.begins_with("选运/"):
		choose(g,int(k.get_slice("/",1)))
		return true
	var t=active(g)
	if not t:return false
	var s=g.sim
	match k:
		"停止","运输停":
			if s.freight.hold(s,t.id):s.msg("运输队原地待命，继续支付运费")
		"运输详情":g.action("运队/"+str(t.id))
		"运输销毁":
			g.action("运队/"+str(t.id))
			g.action("运销毁")
		"运输返":
			if not s.freight.redirect(s,t.id,t.origin):s.msg("无法返回，请检查原城归属和通路")
			else:s.msg("已下达返程令" if active(g) else "已在原城卸货")
		"取消选择":selected=null
		"居中":choose(g,t.id,true)
		_:return false
	return true

func goal(s,t):
	if t.has("recipient"):return s.freight.army_label(s,t.side,t.recipient)
	if s.freight.parked(s,t):return s.cities[t.p].title
	if t.dest<0:return "原地待命"
	if t.dest in s.cities:return s.cities[t.dest].title
	var p=t.dest%s.freight.SEA
	return ("水面" if t.dest>=s.freight.SEA else "地块")+" (%d, %d)"%[p%s.w+1,int(p/s.w)+1]

func footer(h,t):
	var s=h.s
	var f=s.freight
	var home=f.at_origin(s,t)
	h.text(300,668,"%s  %03d"%["货船" if t.node>=f.SEA else "马车",t.id],22,h.gold)
	h.text(473,671,t.status+"   ·   "+goal(s,t) if t.dest>=0 else t.status,17,h.white,311)
	h.text(796,671,"行动 %d / %d"%[f.ap(t),f.AP],17,h.gold)
	h.gauge(933,681,130,6,f.ap(t),f.AP,h.jade)
	for i in 5:
		var x=300+i*154
		h.skin("quiet",x,704,146,43)
		h.center(x+73,714,f.NAMES[i]+"  "+str(t.cargo[i]),16,h.gold if t.cargo[i] else h.mist)
	h.text(300,757,"右键送粮或待命 · 车粮每月损耗5%，夏季7% · 停靠补给周围一格",15,h.mist)
	h.text(300,782,"已付 %d 金   ·   本轮%s %d 金"%[t.paid,"已扣" if t.get("charged",false) else "预计",t.last_fee if t.get("charged",false) else f.price(t,s.economy.court.rebate(s,t.side))],14,h.gold)
	h.button(1105,665,150,"待命  退格","运输停",h.jade,t.dest>=0)
	h.button(1269,665,152,"返回原城" if not home else "原城停靠","运输返")
	h.button(1105,712,150,"驻城装卸" if f.parked(s,t) else "运输详情","运输详情")
	h.button(1269,712,152,"销毁","运输销毁",h.red,not home and not f.parked(s,t))
	h.button(1105,759,150,"居中","居中")
	h.button(1269,759,152,"取消选择","取消选择")

func trace(h,t):
	var g=h.g
	var s=g.sim
	var n=g.world.freight_view.fleet.get(t.id)
	if not is_instance_valid(n):return
	var p=g.screen(n.position)
	if p.x>=0 and p.y>=80 and p.y<=635:
		h.draw_arc(p,clampf(1380./g.distance,14.,48.),0.,TAU,48,Color("3a2819"),6.,true)
		h.draw_arc(p,clampf(1380./g.distance,14.,48.),0.,TAU,48,h.gold,3.,true)
	var left=s.freight.ap(t)
	var node=t.node
	for q in t.path:
		left-=s.freight.graph.weights[node][q]
		var xy=g.world.place(q%s.freight.SEA)
		if q>=s.freight.SEA:xy.y=g.world.level(s.point(q%s.freight.SEA))+.34
		var point=g.screen(xy+Vector3.UP*.45)
		if point.x>=0 and point.y>72 and point.y<644:
			var ink=h.gold if left>=0 else h.mist
			if p.x>=0 and p.y>65 and p.y<650 and p.distance_to(point)>.1:
				h.draw_line(p,point,Color("122132b0"),4.,true)
				h.draw_dashed_line(p,point,ink,2.,9.)
			h.draw_circle(point,5. if q==t.dest else 2.8,ink)
		node=q
		p=point
