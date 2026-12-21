extends "res://game/hex/themes/classic.gd"

const GOLD=Color("f1c366")
const LIGHT=Color("fff1c6")
const NAVY=Color("0d2747f5")
const BLUE=Color("194879")
const RED=Color("852934")
const SHADOW=Color("07182bc9")
const SIDE=[BLUE,RED]
const BRIGHT=[Color("9de9ff"),Color("ffc4ab")]
const TILES=["民","盾","枪","弓","轻","重","投","将","城"]

func _init():
	region=Rect2(0,0,1440,810)
	soil=preload("res://game/hex/themes/meadow.gdshader")
	stream=preload("res://game/hex/themes/azure.gdshader")
	sky=Color("cfe4ff")
	ambient=.49
	sun_power=.97
	sun=Color("fff0ce")
	dyes=["155ad1","dc2924"]
	flags=["184dba","bf2017"]
	unit_scale=1.08
	grid_tint=Color("fff6c635")
	move_fill=Color("21d8cd54")
	move_line=Color("a6f8e7")
	target_line=Color("ff812e")

func decorate(t,ground):
	preload("res://game/hex/themes/landscape.gd").new().paint(t,ground)
	return true

func blocks(p):
	return p.y<66 or p.y>=736 or (p.x<125 and p.y<376) or (p.x>1300 and p.y>680)

func path_segment(h,a,z):
	var d=(z-a).normalized()
	h.draw_dashed_line(a,z,SHADOW,5.,10.,true,true)
	h.draw_dashed_line(a,z,LIGHT,3.,10.,true,true)
	var v=a.lerp(z,.66)
	h.draw_colored_polygon(PackedVector2Array([v+d*8,v-d*5+d.orthogonal()*6,v-d*5-d.orthogonal()*6]),GOLD)

func focus(h,ui,p):
	ui.outline(h,p,46,Color("fff2ac45"),10.)
	ui.outline(h,p,46,Color("ffc53a"),5.)
	ui.outline(h,p,46,Color("fff7d5"),2.)

func plaque(h,r,tint,rim=GOLD,cut=9.):
	var a=r.position
	var z=r.end
	var points=PackedVector2Array([a+Vector2(cut,0),Vector2(z.x-cut,a.y),Vector2(z.x,a.y+cut),z-Vector2(0,cut),z-Vector2(cut,0),Vector2(a.x+cut,z.y),Vector2(a.x,z.y-cut),a+Vector2(0,cut)])
	h.draw_colored_polygon(points,tint)
	points.append(points[0])
	h.draw_polyline(points,SHADOW,4.,true)
	h.draw_polyline(points,rim,1.55,true)
	h.draw_line(a+Vector2(cut,2),Vector2(z.x-cut,a.y+2),Color("ffeca44f"),1.5)

func coin(h,p,r,tint,rim):
	h.draw_circle(p+Vector2(0,2),r+2.,SHADOW,true,-1,true)
	h.draw_circle(p,r,tint,true,-1,true)
	h.draw_arc(p,r,0,TAU,48,rim,1.85,true)
	h.draw_arc(p,r-2.,PI,TAU,24,Color("ffffff45"),1.,true)

func face(h,name,c,r,tint):
	coin(h,c,r+3,tint,GOLD)
	if not h.portraits.has(name):
		h.center(c.x,c.y-r*.53,name.left(1),int(r*.85),LIGHT)
		return
	var entry=h.portraits[name]
	var sheet=h.sheets[int(entry[0])]
	var columns=2 if int(entry[0])==3 else 6
	var k=int(entry[1])
	var cell=sheet.get_width()/float(columns)
	var src=Vector2(k%columns+.5,int(k/columns)+.48)*cell
	var pos=PackedVector2Array()
	var uv=PackedVector2Array()
	for i in 48:
		var dir=Vector2.from_angle(TAU*i/48.)
		pos.append(c+dir*r)
		uv.append((src+dir*cell*.46)/sheet.get_size())
	h.draw_colored_polygon(pos,Color.WHITE,uv,sheet)
	h.draw_arc(c,r,0,TAU,48,LIGHT,1.,true)

func tag(h,scene,u,c,nums,selected,alive):
	var mid=c+Vector2(0,-30 if scene.stage.zoom==1. else -40)
	var fill=SIDE[u.s] if alive else SIDE[u.s].darkened(.48)
	var buff=u.k<7 and scene.stage.aura_fx[u.id].visible
	var rim=LIGHT if selected==u.id else GOLD if alive else Color("9c9681")
	if buff:rim=GOLD if scene.stage.command_fx[u.id].visible else Color("7ffaff")
	if u.k==7:
		plaque(h,Rect2(mid.x-32,mid.y-11,64,22),fill,rim,6.)
		h.center(mid.x,mid.y-10,u.title,14,LIGHT)
		return
	var width=48 if nums[u.id]<10000 else 54
	plaque(h,Rect2(mid.x-20,mid.y-11,width,21),fill,rim,4.)
	coin(h,mid-Vector2(21,1),13.,fill,rim)
	h.center(mid.x-21,mid.y-11,TILES[u.k],14,LIGHT)
	h.center(mid.x+width*.5-14,mid.y-12,nums[u.id],15,LIGHT if alive else Color("a5acb5"))
	h.draw_rect(Rect2(mid.x-12,mid.y+9,width-8,4),SHADOW)
	h.draw_rect(Rect2(mid.x-11,mid.y+10,(width-10)*nums[u.id]/float(scene.board.army.initial[u.id]),2.5),Color("93e67d"))
	if buff:scene.buff_badge(h,mid+Vector2(60,11),scene.stage.command_fx[u.id].visible)
	elif u.guard:h.center(mid.x+33,mid.y-10,"守",13,LIGHT)

func button(h,r,title,key,enabled=true,lit=false):
	var hot=enabled and r.has_point(h.g.mouse)
	if enabled:h.buttons.append([r,key])
	var tint=Color("256679") if lit else BLUE
	plaque(h,r,tint.lightened(.16) if hot else tint if enabled else Color("293846e5"),LIGHT if hot else GOLD if enabled else Color("818786"),7.)
	h.center(r.get_center().x,r.position.y+(r.size.y-21)*.5,title,16,LIGHT if enabled else Color("a2a9a9"))

func general(h,b,i):
	var s=b.army.attacker if i==0 else 1-b.army.attacker
	var x=18 if not i else 1140
	var names=b.spec.names[s]
	var name=names[0] if names else ""
	var tint=SIDE[s]
	plaque(h,Rect2(x,12,282,47),tint)
	face(h,name,Vector2(x+29 if not i else x+253,35),29,tint)
	var left=x+70 if not i else x+15
	h.text(left,18,name,19,LIGHT,85)
	h.text(left+95,19,("我" if s==0 else "敌")+("攻" if i==0 else "守"),15,BRIGHT[s])
	h.text(left+139,15,b.army.total(s),21,Color.WHITE,73)
	var base=0
	for j in 7:base+=b.army.initial[s*7+j]
	h.draw_rect(Rect2(left,45,194,5),SHADOW)
	h.draw_rect(Rect2(left,45,194.*b.army.total(s)/maxi(1,base),3),BRIGHT[s])

func panel(h,ui,state):
	var b=ui.b
	var u=state.shown
	var stage=ui.scene.stage
	for i in 2:general(h,b,i)
	plaque(h,Rect2(530,11,380,44),NAVY)
	h.center(643,19,"第 %d / %d 轮"%[b.turn,b.limit],20,LIGHT)
	h.draw_line(Vector2(736,19),Vector2(736,47),GOLD)
	h.center(820,20,"已暂停" if ui.paused else ("我方行动" if b.phase==0 else "敌方行动"),18,BRIGHT[b.phase])
	button(h,Rect2(319,15,91,37),"换主题 F8","战场换肤")
	button(h,Rect2(419,15,95,37),"全景 V" if stage.cinematic else "近景 V","镜头")
	button(h,Rect2(925,15,60,37),"继续" if ui.paused else "暂停","暂停")
	button(h,Rect2(992,15,58,37),"%d 倍"%ui.pace,"倍速")
	button(h,Rect2(1057,15,65,37),"接管" if ui.auto_play else "托管","托管",true,ui.auto_play)
	button(h,Rect2(16,81,100,35),"隐藏格线" if ui.grid else "显示格线","网格")
	if ui.trial:
		for i in 4:button(h,Rect2(16,144+i*43,78,35),ui.TRIALS[i],ui.TRIALS[i])
		button(h,Rect2(16,333,100,36),"退出演武","退出")
	elif state.retreat:button(h,Rect2(16,143,94,37),"撤退","撤退",state.ready)
	plaque(h,Rect2(14,739,456,62),NAVY)
	if u:
		var cid=b.companion(u) if u.k<7 else -1
		var leader=b.units[cid].title if cid>=0 else ""
		if u.k==7 or leader:face(h,u.title if u.k==7 else leader,Vector2(53,770),28,SIDE[u.s])
		elif u.k<7:ui.scene.sprite(h,u.k,u.s,0,Vector2(53,770),.6)
		else:h.center(53,756,"城",21,GOLD)
		var title=(leader+" · " if leader else "")+u.title
		if u.k<7:title+="   %d / %d"%[b.army.count[u.id],b.army.initial[u.id]]
		if u.k==8:title+="  耐久 %d"%b.forts[b.city]
		if u.k==7 and u.bound>=0:title+=" · 随"+b.units[u.bound].title
		h.text(97,744,title,18,LIGHT,361)
		var desc="行动 %d   射程 %d"%[u.mp,b.radius(u)]
		if u.done:desc+="   已行动"
		if cid>=0:
			desc+="   攻防 +%d%%"%b.aura(u)
			if b.command_bonus(u):desc+="   攻 +%d%%"%b.command_bonus(u)
		elif u.k==6:desc+="   移动后无法投石"
		elif u.k==7:desc+="   同格攻防 +%d%%"%u.aura
		h.text(97,773,desc,15,BRIGHT[u.s],358)
	else:
		h.text(36,744,b.spec.arena+"   ·   "+("破墙后近战占领主城" if b.spec.siege else "击溃对方主力"),17,LIGHT,410)
		h.text(36,773,"左键选择   右键行动   同格再点切换武将",15,BRIGHT[0])
	button(h,Rect2(487,749,116,44),"下一队 Tab","下一队",state.ready)
	button(h,Rect2(612,749,86,44),"待命","待命",state.ok)
	if state.tactic:button(h,Rect2(707,749,100,44),("普攻" if state.unit.skill else state.unit.tactic)+" Q","将技",state.ok,true)
	else:button(h,Rect2(707,749,100,44),"驻防","驻防",state.guard)
	var label=state.label
	var hint=state.hint
	if state.combat:
		var pos=ui.point(state.hover)
		var y=pos.y-120 if pos.y>203 else pos.y+55
		var x=clampf(pos.x,160,1280)
		plaque(h,Rect2(x-128,y,256,56),NAVY)
		h.center(x,y+3,label,15,LIGHT)
		h.center(x,y+26,hint,18,GOLD)
	if not label:label=("破墙后近战占城" if b.spec.siege else "击溃对方主力")+"  ·  到期攻方败"
	if ui.paused:label="战斗暂停"
	if not hint and u and (u.k>=7 or u.skill):hint=ui.unit_detail(u)
	if not hint:hint=b.note if b.note else "蓝罩加攻防 · 金环额外加攻"
	plaque(h,Rect2(823,739,473,62),NAVY)
	h.text(843,744,label,17,LIGHT,431)
	h.text(843,772,hint,15,GOLD,431)
	var center=Vector2(1365,744)
	var r=Rect2(1307,686,116,116)
	var enabled=state.ready
	if enabled:h.buttons.append([r,"结束"])
	coin(h,center,57,BLUE.lightened(.16) if enabled and r.has_point(h.g.mouse) else BLUE if enabled else NAVY,GOLD)
	h.draw_arc(center,51,0,TAU,64,GOLD,1.,true)
	for i in 2:
		var v=center+Vector2(i*13.-10.,-14.)
		h.draw_polyline(PackedVector2Array([v-Vector2(6,10),v+Vector2(6,0),v+Vector2(-6,10)]),GOLD,4.,true)
	h.center(center.x,center.y+3,"结束回合",17,LIGHT if enabled else h.muted)
