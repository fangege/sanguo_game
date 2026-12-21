extends RefCounted

# Theme contract: camera bounds, art resources and drawing, no combat orders.
var region=Rect2(0,66,1140,694)
var soil=preload("res://game/hex/soil.gdshader")
var stream=preload("res://game/hex/stream.gdshader")
var sky=Color("c4d6fa")
var ambient=.55
var sun=Color("ffe5b6")
var sun_power=1.28
var dyes=["2288ff","fa4739"]
var flags=["1958bf","b92820"]
var unit_scale=1.
var standard_scale=.76
var standard_types=[1,4,5,6]
var crop_colors=["afb138","bf9434","748d31"]
var grid_tint=Color("f7ecc341")
var move_fill=Color("70e8da55")
var move_line=Color("97e6cf")
var target_line=Color("ffab63")
var detailed_riders=false
var rider_scale=1.18
var figure_scale=[1.,1.,1.,1.,1.,1.,1.]
func ranks(_kind):return []
func equip(_parts,_kind,_side):pass
func light_edges(_h):pass
func ground_detail(_mat):pass
func crossing(standard,_row):return standard

func channel_offset(_z):
	return 0.

func channel_scale(_z):
	return 1.

func decorate(_terrain,_ground):
	return false

func blocks(_point):
	return false

func movement(h,ui,p):
	h.draw_colored_polygon(ui.shape(p,45),move_fill)
	ui.outline(h,p,45,move_line,2.)

func path_segment(h,a,z):
	h.draw_line(a,z,h.gold,4.,true)

func focus(h,ui,p):
	ui.outline(h,p,46,h.gold,4.)

func tag(h,scene,u,c,nums,selected,alive):
	var stage=scene.stage
	var board=scene.board
	var label=u.title if u.k==7 else ["民","盾","枪","弓","轻","重","投"][u.k]+" "+str(nums[u.id])
	var col=Color("143452") if u.s==0 else Color("721f18")
	var mid=c+Vector2(0,31 if stage.zoom>1. else 25)
	var rim=Color("ffea92") if selected==u.id else Color("ccab68") if alive else Color("8b8b7b")
	var buffed=u.k<7 and stage.aura_fx[u.id].visible
	if buffed and selected!=u.id:rim=Color("ffda60") if stage.command_fx[u.id].visible else Color("82faff")
	var tab=PackedVector2Array([mid+Vector2(-35,0),mid+Vector2(-28,-10),mid+Vector2(28,-10),mid+Vector2(35,0),mid+Vector2(28,10),mid+Vector2(-28,10),mid+Vector2(-35,0)])
	h.draw_colored_polygon(tab.slice(0,6),col if alive else col.darkened(.44))
	h.draw_polyline(tab,rim,2.2 if buffed else 1.3,true)
	if buffed:scene.buff_badge(h,mid,stage.command_fx[u.id].visible)
	h.center(mid.x,mid.y-9,label,13,scene.LIGHT)
	if u.k<7:
		h.draw_rect(Rect2(mid.x-24,mid.y+9,48,3),scene.INK)
		h.draw_rect(Rect2(mid.x-24,mid.y+9,48.*nums[u.id]/board.army.initial[u.id],2),Color("7ae3ae"))
	if u.guard:h.center(mid.x+27,mid.y-10,"守",11,scene.GOLD)

func bar(h,x,y,w,value,tint):
	h.draw_rect(Rect2(x-1,y-1,w+2,9),Color("0a1014"))
	h.draw_rect(Rect2(x,y,w,7),Color("384145"))
	h.draw_rect(Rect2(x,y,w*value,7),tint)
	h.draw_rect(Rect2(x,y,w*value,2),tint.lightened(.34))

func status(ui,h):
	var b=ui.b
	var scene=ui.scene
	h.plate(0,0,1440,66)
	h.text(22,16,"六角战场",22,h.gold)
	h.text(150,19,b.spec.arena,17,h.white,196)
	var left=b.army.attacker
	for i in 2:
		var s=left if not i else 1-left
		var x=369+386*i
		var max_units=0
		for j in 7:max_units+=b.army.initial[s*7+j]
		scene.banner(h,Vector2(x,29),s)
		h.text(x+24,10,("敌军" if s else "我军")+(" · 守" if i else " · 攻"),15,scene.GLOW[s])
		h.text(x+110,8,b.army.total(s),19,h.white)
		bar(h,x+24,38,154,float(b.army.total(s))/maxi(1,max_units),Color("267ec8") if not s else Color("c64331"))
	h.center(649,6,"第 %d / %d 轮"%[b.turn,b.limit],17,h.gold)
	h.center(649,29,"已暂停" if ui.paused else ("我方行动" if not b.phase else "敌方行动"),18,scene.GLOW[b.phase])
	h.button(992,13,101,"继续" if ui.paused else "暂停","暂停",h.pale)
	h.button(1100,13,100,"%d 倍"%ui.pace,"倍速",h.pale)
	h.button(1207,13,203,"接管" if ui.auto_play else "自动托管","托管",h.jade)

func unit_card(ui,h,u):
	var b=ui.b
	var scene=ui.scene
	var s=u.s
	var x=1203
	var y=309
	h.draw_circle(Vector2(x,y),40,h.brass)
	h.draw_circle(Vector2(x,y),38,scene.RED if s else scene.BLUE)
	h.draw_circle(Vector2(x,y),34,Color("141c22"))
	if u.k==7:h.portrait(u.title,x-25,y-25,50)
	else:scene.sprite(h,u.k,s,0,Vector2(x,y),.95)
	h.text(1258,265,u.title,21,h.gold)
	h.text(1258,296,("敌方" if s else "我方")+"  "+("已结束" if u.done else "可用"),15,scene.GLOW[s])
	if u.k<7:
		bar(h,1258,324,128,float(b.army.count[u.id])/b.army.initial[u.id],scene.GLOW[s])
		h.text(1258,334,"%d / %d 人"%[b.army.count[u.id],b.army.initial[u.id]],14,h.white)
	elif u.k==7:h.text(1258,325,u.skill if u.skill else "刀 · 弓",17,h.amber)
	else:h.text(1258,325,"耐久 %d"%b.forts[b.city],16,h.amber)
	var stats="行动 %d  射程 %d"%[u.mp,b.radius(u)]
	if u.k==7:stats+="  同格攻防 +%d%%"%u.aura
	elif b.aura(u)>0:stats+="  攻防 +%d%%"%b.aura(u)
	h.text(1172,357,stats,15,h.white)
	h.text(1172,385,ui.unit_detail(u),14,h.mist,232)

func panel(h,ui,state):
	var b=ui.b
	var u=state.unit
	var scene=ui.scene
	var stage=scene.stage
	var ok=state.ok
	h.draw_rect(Rect2(1140,66,300,694),Color("142b30"))
	status(ui,h)
	h.box(0,66,1140,694,Color.TRANSPARENT,h.brass)
	h.plate(1143,75,285,678)
	h.button(1227,87,72,"全景 V" if stage.cinematic else "近景 V","镜头",h.pale,true,32)
	h.button(1301,87,108,"格线 开 G" if ui.grid else "格线 关 G","网格",h.pale,true,32)
	h.text(1159,94,"演武" if ui.trial else "军令",18,h.gold)
	if ui.trial:
		for i in 4:h.button(1156+i*65,133,61,ui.TRIALS[i],ui.TRIALS[i],h.jade,true,35)
	else:h.text(1164,133,"攻方先行  ·  双方行动为一轮",16,h.white)
	h.text(1164,183,"主城破墙后近战占领" if b.spec.siege else "击溃对方主力",17,h.gold)
	h.text(1164,211,"到期攻方败，撤离损失 "+("10%" if b.spec.siege else "5%"),15,h.mist)
	h.text(1164,233,"金环：领兵加攻",13,Color("ffd36a"))
	h.text(1288,233,"蓝罩：同格攻防",13,Color("83deff"))
	h.box(1158,252,254,162,h.ink,h.brass)
	var shown=state.shown
	if shown!=null:unit_card(ui,h,shown)
	else:
		for i in 3:scene.sprite(h,[1,5,6][i],0,0,Vector2(1203+80*i,285),.88)
		h.text(1172,310,"左键选兵  ·  右键执行",17,h.gold)
		h.text(1172,334,"青框移动  ·  橙框攻击",16,h.white)
		h.text(1172,358,"Tab 选择下一队",16,h.white)
		h.text(1172,382,"Enter 直接结束全军行动",15,h.mist)
	h.text(1164,425,state.label,17,h.gold)
	h.text(1164,456,state.hint,15,h.white if state.combat else h.amber)
	h.button(1158,504,254,"下一队    Tab","下一队",h.pale,state.ready)
	h.button(1158,551,122,"待命","待命",h.pale,ok)
	if state.tactic:
		h.button(1290,551,122,("普攻" if u.skill else u.tactic)+"  Q","将技",h.jade,ok)
	else:h.button(1290,551,122,"驻防","驻防",h.pale,state.guard)
	h.button(1158,601,254,"结束回合    Enter","结束",h.red,state.ready,55)
	h.center(1285,663,"立即放弃全部剩余行动",14,h.mist)
	if ui.trial:h.button(1158,700,254,"退出演武","退出",h.pale)
	elif state.retreat:h.button(1158,700,254,"撤退","撤退",h.pale,state.ready)
	h.plate(0,760,1440,50)
	h.text(25,773,"平地 1  丘陵 步2/骑3  山沼耗尽  浅河即停",16,h.mist)
	h.text(1160,773,"滚轮缩放 · 中键拖动 · Home 复位",16,h.amber)
	h.text(490,772,b.note,17,h.gold,510)
	h.button(1017,768,125,"换主题 F8","战场换肤",h.pale,true,33)
