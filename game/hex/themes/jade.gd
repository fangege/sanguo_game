extends RefCounted

const GOLD=Color("dbb978")
const LIGHT=Color("fff1c6")
var backing=Color("0b202cf9")
const BLUE=Color("184877")
const RED=Color("812e2e")
const SHADOW=Color("07182bc9")
var side_ink=[BLUE,RED]
const BRIGHT=[Color("9de9ff"),Color("ffc4ab")]
const TILES=["民","盾","枪","弓","轻","重","投","将","城"]

const Legion=preload("res://game/hex/themes/legion.gd")
static var textures={}

static func artwork(key):
	if not textures.has(key):
		var pic=Image.new()
		var path="res://game/hex/"+key+".bin"
		if not FileAccess.file_exists(path):return null
		var data=FileAccess.get_file_as_bytes(path)
		if pic.load_webp_from_buffer(data)!=OK:return null
		pic.generate_mipmaps()
		textures[key]=ImageTexture.create_from_image(pic)
	return textures[key]

func ranks(kind):return Legion.ranks(kind)
func equip(parts,kind,side):Legion.equip(parts,kind,dyes[side])
func ground_detail(mat):mat.set_shader_parameter("pasture",artwork("pasture"))

# Both renderers use the same board, camera and order controls.
var detailed_riders=true
var rider_scale=1.42
var figure_scale=[.86,.83,.82,.84,.77,.79,1.]
var region=Rect2(0,0,1440,810)
var soil=preload("res://game/hex/themes/meadow.gdshader")
var stream=preload("res://game/hex/themes/azure.gdshader")
var sky=Color("becfef")
var ambient=.55
var sun_power=.84
var sun=Color("ffe4be")
var dyes=["245faf","ba3026"]
var flags=["203e82","a11c1c"]
var unit_scale=1.08
var standard_scale=.83
var standard_types=[0,1,2,3,4,5,6]
var crop_colors=["848540","a87a35","607541"]
var grid_tint=Color("fff2ce33")
var move_fill=Color("107c9539")
var move_line=Color("a9f4ded7")
var target_line=Color("ff5343")
var wash_shader:Shader
var turn_color=Color("144c53")
var turn_hover=Color("297a75")

# Banks vary between hex rows. Keep all bridge and ford centers fixed.
func channel_offset(z):
	return sin(z*PI*.1)*(.77*cos(z*.142)+.22*sin(z*.83))

func channel_scale(z):
	return 3.22/(3.22+.36*sin(z*.271)+.17*cos(z*.737))

func crossing(standard,row):
	if row==1:return standard
	return preload("res://game/hex/themes/landscape.gd").span(row)

func decorate(t,ground):
	preload("res://game/hex/themes/landscape.gd").new().paint(t,ground)

func blocks(p):
	return p.y<66 or p.y>=735 or (p.x<125 and p.y<376) or (p.x>1300 and p.y>680)

# Clockwise neighbour across each edge of a point-up axial hexagon.
const ACROSS=[Vector2i(1,-1),Vector2i(1,0),Vector2i(0,1),Vector2i(-1,1),Vector2i(-1,0),Vector2i(0,-1)]
func movement(h,ui,p):
	var ring=ui.shape(p,47.95)
	h.draw_colored_polygon(ring,Color("3679dfa0") if ui.b.units[ui.selected].skill=="" else move_fill)
	var steps=ring.size()/6
	ring.append(ring[0])
	for i in 6:
		var edge=ring.slice(i*steps,(i+1)*steps+1)
		if p+ACROSS[i] in ui.area:
			h.draw_polyline(edge,Color("87e5e551"),.82,true)
		else:
			h.draw_polyline(edge,Color("04344289"),3.6,true)
			h.draw_polyline(edge,move_line,1.9,true)

# Fade only the outer scenery. The overlay is drawn before tactical lines and units.
func light_edges(h):
	var dark=Color("07192a68")
	var clear=Color("07192a00")
	for x in [0.,1440.]:
		var inner=238. if x==0. else 1202.
		var corners=PackedVector2Array([Vector2(x,0),Vector2(inner,0),Vector2(inner,810),Vector2(x,810)])
		h.draw_polygon(corners,PackedColorArray([dark,clear,clear,dark]))
	for y in [0.,810.]:
		var inner=164. if y==0. else 646.
		var edge=Color("22313e72") if y==0. else Color("081a27a9")
		var corners=PackedVector2Array([Vector2(0,y),Vector2(1440,y),Vector2(1440,inner),Vector2(0,inner)])
		h.draw_polygon(corners,PackedColorArray([edge,edge,clear,clear]))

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
	var ring=ui.shape(p,46)
	for i in 6:jewel(h,ring[i*(ring.size()/6)],4.1)

func plaque(h,r,tint,rim=GOLD,cut=9.):
	var a=r.position
	var z=r.end
	var points=PackedVector2Array([a+Vector2(cut,0),Vector2(z.x-cut,a.y),Vector2(z.x,a.y+cut),z-Vector2(0,cut),z-Vector2(cut,0),Vector2(a.x+cut,z.y),Vector2(a.x,z.y-cut),a+Vector2(0,cut)])
	var colors=PackedColorArray()
	for v in points:colors.append(tint.lightened(.075).lerp(tint.darkened(.31),(v.y-a.y)/r.size.y))
	h.draw_polygon(points,colors)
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
	var sheet
	var cell
	var src
	if h.portraits.has(name):
		var entry=h.portraits[name]
		sheet=h.sheets[int(entry[0])]
		var columns=2 if int(entry[0])==3 else 6
		var k=int(entry[1])
		cell=sheet.get_width()/float(columns)
		src=Vector2(k%columns+.5,int(k/columns)+.48)*cell
	else:
		sheet=preload("res://game/portraits5277.gd").texture(name)
		if not sheet:
			h.center(c.x,c.y-r*.72,name.left(1),maxi(14,int(r*.88)),LIGHT)
			return
		cell=sheet.get_width()
		src=Vector2(.5,.48)*cell
	var pos=PackedVector2Array()
	var uv=PackedVector2Array()
	for i in 48:
		var dir=Vector2.from_angle(TAU*i/48.)
		pos.append(c+dir*r)
		uv.append((src+dir*cell*.46)/sheet.get_size())
	h.draw_colored_polygon(pos,Color.WHITE,uv,sheet)
	h.draw_arc(c,r,0,TAU,48,LIGHT,1.,true)

# Brushed edge and a single light source shared by the frame and command tabs.
func band(h,r,tint):
	var a=r.position
	var z=r.end
	var hi=tint.lightened(.08)
	h.draw_polygon(PackedVector2Array([a,Vector2(z.x,a.y),z,Vector2(a.x,z.y)]),PackedColorArray([hi,hi,tint.darkened(.22),tint.darkened(.22)]))

func fillet(h,a,z):
	h.draw_line(a+Vector2.DOWN*2,z+Vector2.DOWN*2,SHADOW,2.)
	h.draw_line(a,z,Color("9b7139"),3.)
	h.draw_line(a-Vector2.DOWN*.55,z-Vector2.DOWN*.55,Color("eed49a"),1.,true)

func jewel(h,c,r):
	h.draw_colored_polygon(PackedVector2Array([c+Vector2.UP*r,c+Vector2.RIGHT*r,c+Vector2.DOWN*r,c+Vector2.LEFT*r]),GOLD)
	h.draw_colored_polygon(PackedVector2Array([c+Vector2.UP*r,c+Vector2.RIGHT*r,c+Vector2.LEFT*r]),LIGHT)

func silk(h,r,row,tint=Color.WHITE):
	var sheet=artwork("brocade")
	if sheet==null:return
	var rect=Rect2(0,sheet.get_height()*row*.25,sheet.get_width(),sheet.get_height()*.25)
	h.draw_texture_rect_region(sheet,r,rect,tint)

func strip(h,r):
	band(h,r,backing)
	silk(h,r,0 if r.position.y>500 else 1,Color(1.28,1.29,1.31,.98))
	fillet(h,r.position,Vector2(r.end.x,r.position.y))
	fillet(h,Vector2(r.position.x,r.end.y),r.end)
	h.draw_rect(r.grow(-5),Color("d1b0703f"),false,1.)

func divider(h,x,y,span):
	h.draw_line(Vector2(x,y-span),Vector2(x,y+span),Color("c2aa744c"),1.)
	jewel(h,Vector2(x,y),2.7)

func health(h,c,u,w):
	h.draw_rect(Rect2(c.x-w*.5-1,c.y-1,w+2,5),SHADOW)
	h.draw_rect(Rect2(c.x-w*.5,c.y,w*u.hp*.01,3),Color("fee497") if u.hp>35 else Color("ff6351"))

func tag(h,scene,u,c,nums,selected,alive):
	var fill=side_ink[u.s] if alive else side_ink[u.s].darkened(.47)
	var buff=u.k<7 and scene.stage.aura_fx[u.id].visible
	var rim=LIGHT if selected==u.id else Color("d9be82") if alive else Color("8c8f89")
	if buff:rim=GOLD if scene.stage.command_fx[u.id].visible else Color("7ffaff")
	var zoom=scene.stage.zoom
	var mid=c+Vector2(0,26 if zoom==1. else 32)
	if scene.board.urban() and not scene.stage.cinematic:
		# Adjacent staggered rows project almost vertically at 26 degrees.
		# Keep the plaque near its own feet and leave the next rider visible.
		mid.y=c.y+(19. if u.k==7 else 20.)
		if scene.board.wall_hp(u.p)>0:mid.y+=6.
	if u.k==7:
		plaque(h,Rect2(mid.x-31,mid.y-10,62,21),fill,rim,8.)
		h.center(mid.x,mid.y-11,u.title,15,LIGHT)
		for dx in [-1,1]:jewel(h,mid+Vector2(30*dx,0),3.3)
		var offset=28 if zoom==1. else 39
		if u.s==scene.board.army.attacker:offset=-offset
		face(h,u.title,c+Vector2(offset,-12),12,fill)
		health(h,mid+Vector2(0,10),u,44)
		return
	var width=49 if nums[u.id]<10000 else 55
	var x=mid.x-19
	plaque(h,Rect2(x,mid.y-11,width,21),fill,rim,4.)
	coin(h,mid-Vector2(21,1),13.,fill,rim)
	h.center(mid.x-21,mid.y-11,TILES[u.k],15,LIGHT)
	h.center(x+width*.5+3,mid.y-12,nums[u.id],16,Color.WHITE if alive else Color("a5acb5"))
	h.draw_rect(Rect2(x+6,mid.y+9,width-8,4),SHADOW)
	h.draw_rect(Rect2(x+7,mid.y+10,(width-10)*nums[u.id]/float(scene.board.army.initial[u.id]),2.4),Color("94dd98"))
	h.draw_rect(Rect2(x+6,mid.y+13,width-8,4),SHADOW)
	h.draw_rect(Rect2(x+7,mid.y+14,(width-10)*u.resolve*.01,2.5),scene.board.Lead.tint(u.resolve))
	var fire=scene.board.fire_support(u,scene.before if scene.active() and scene.action!="行军" and scene.time()<scene.impact else null)
	var marks="火箭" if fire else ""
	for key in u.effects:marks+={"离间":"乱","迷阵":"迷","水淹":"淹","瘟疫":"疫"}[key]+str(u.effects[key].left)
	if marks:
		var w=marks.length()*14+10
		plaque(h,Rect2(c.x-w*.5,c.y-40,w,19),Color("923615") if fire else Color("451c2b"),GOLD,4.)
		h.center(c.x,c.y-41,marks,14,LIGHT)
	if buff:scene.buff_badge(h,mid+Vector2(61,11),scene.stage.command_fx[u.id].visible)
	elif u.guard:h.center(mid.x+35,mid.y-10,"守",13,LIGHT)

func button(h,r,title,key,enabled=true,lit=false):
	var hot=enabled and r.has_point(h.g.mouse)
	if enabled:h.buttons.append([r,key])
	var c=r.get_center()
	if hot or lit:
		band(h,r.grow(-2),Color("286467") if lit else Color("2f5361"))
		h.draw_rect(r.grow(-2),GOLD,false,1.)
	if r.position.y>700 and r.size.x>=76:
		var p=Vector2(r.position.x+20,c.y)
		var ink=GOLD if enabled else Color("828782")
		coin(h,p,14,BLUE if enabled else backing,ink)
		match key:
			"下一队":
				for i in 2:
					var a=p+Vector2(i*5-4,0)
					h.draw_polyline(PackedVector2Array([a+Vector2(0,-5),a+Vector2(5,0),a+Vector2(0,5)]),ink,2.,true)
			"射将":
				h.draw_arc(p+Vector2(-6,6),12.,-PI*.5,0.,15,ink,1.8,true)
				h.draw_line(p+Vector2(-6,-6),p+Vector2(6,6),ink,1.,true)
				h.draw_line(p+Vector2(-6,6),p+Vector2(7,-7),ink,2.,true)
			"斩将":
				for d in [-1.,1.]:
					h.draw_line(p+Vector2(-6*d,6),p+Vector2(6*d,-6),ink,2.3,true)
					h.draw_line(p+Vector2(-6*d,1),p+Vector2(-1*d,6),ink,1.8,true)
			"驻防":
				h.draw_colored_polygon(PackedVector2Array([p+Vector2(-6,-5),p+Vector2(0,-7),p+Vector2(6,-5),p+Vector2(5,3),p+Vector2(0,8),p+Vector2(-5,3)]),ink)
				h.draw_line(p+Vector2(0,-5),p+Vector2(0,5),BLUE,1.)
			"待命":
				for i in [-3,3]:h.draw_line(p+Vector2(i,-6),p+Vector2(i,6),ink,3.)
			_:jewel(h,p,8)
		c.x+=15
	h.center(c.x,c.y-11,title,16,LIGHT if hot or lit else Color("e0e4db") if enabled else Color("87969a"))

func general(h,b,i,roster):
	var s=b.army.attacker if i==0 else 1-b.army.attacker
	var names=b.spec.names[s]
	var name=""
	for hero in roster.values():
		if hero.k==7 and hero.s==s:
			name=hero.title
			break
	if not name and names:name=names[0]
	var tint=side_ink[s]
	var x=0 if not i else 1136
	var c=Vector2(46 if not i else 1394,36)
	band(h,Rect2(x,0,304,57),tint.darkened(.12))
	silk(h,Rect2(x,0,304,57),3 if s else 1,Color(1.36,1.28,1.17,.63))
	fillet(h,Vector2(x,57),Vector2(x+304,57))
	coin(h,c,35,backing,GOLD)
	face(h,name,c,28,tint)
	var left=x+90 if not i else x+17
	h.text(left,8,name,20,LIGHT,82)
	h.text(left+78,13,("我方" if s==0 else "敌方")+("攻" if not i else "守"),14,BRIGHT[s])
	h.text(left+133,8,b.army.total(s),20,Color.WHITE,76)
	var base=0
	for j in 7:base+=b.army.initial[s*7+j]
	if b.arts.wind[s]>0:
		var bx=left+94
		plaque(h,Rect2(bx-46,54,92,25),backing,Color("83ffe7"),5.)
		h.center(bx,55,"东风 "+str(b.arts.wind[s])+" 轮",15,Color("83ffe7"))
	h.draw_rect(Rect2(left,40,193,6),SHADOW)
	h.draw_rect(Rect2(left,41,193.*b.army.total(s)/maxi(1,base),3),BRIGHT[s])

func morale_panel(h,item):
	var r=item.rect
	var x=r.position.x
	var y=r.get_center().y
	var tint=side_ink[item.side]
	plaque(h,r,tint.darkened(.39),GOLD,8.)
	# Banner tab, sword and shield stay legible without relying on side colours.
	var pts=PackedVector2Array([Vector2(x+9,y-12),Vector2(x+83,y-12),Vector2(x+93,y),
		Vector2(x+83,y+12),Vector2(x+9,y+12),Vector2(x+2,y+6),Vector2(x+2,y-6)])
	h.draw_colored_polygon(pts,tint.lightened(.08))
	h.draw_polyline(PackedVector2Array([pts[1],pts[2],pts[3]]),GOLD,1.3,true)
	h.center(x+46,y-12,item.title,18,Color.WHITE)
	var blade=Vector2(x+109,y)
	h.draw_line(blade+Vector2(-7,7),blade+Vector2(6,-6),GOLD,2.2,true)
	h.draw_line(blade+Vector2(-7,0),blade+Vector2(0,7),GOLD,2.,true)
	h.draw_colored_polygon(PackedVector2Array([blade+Vector2(-4,2),blade+Vector2(4,-7),
		blade+Vector2(8,-8),blade+Vector2(7,-4),blade+Vector2(-2,4)]),LIGHT)
	var shield=Vector2(x+199,y)
	var edge=PackedVector2Array()
	for v in [Vector2(0,-8),Vector2(7,-6),Vector2(6,2),Vector2(0,8),Vector2(-6,2),Vector2(-7,-6)]:
		edge.append(shield+v)
	h.draw_colored_polygon(edge,GOLD)
	h.draw_colored_polygon(PackedVector2Array([shield+Vector2(0,-6),shield+Vector2(5,-4),
		shield+Vector2(4,1),shield+Vector2(0,5)]),tint)
	if item.get("marshal",0.)>0:
		h.center(x+152,y-11,"攻+%.1f%%"%item.bonus.x,14,LIGHT)
		h.center(x+240,y-11,"防+%.1f%%"%item.bonus.y,14,LIGHT)
		plaque(h,Rect2(x+72,y+16,134,23),tint.darkened(.5),GOLD,5.)
		h.center(x+139,y+17,"含太尉 +%.1f%%"%item.marshal,14,LIGHT)
	else:
		h.center(x+152,y-12,"攻+%.1f%%"%item.bonus.x,14,LIGHT)
		h.center(x+240,y-12,"防+%.1f%%"%item.bonus.y,14,LIGHT)

func command_row(h,info):
	var applied=info.applied>0
	var tint=Color("8aefca") if applied else GOLD
	if info.disabled or info.status=="未匹配":tint=Color("ffb494")
	var title=info.status
	if applied:title="指挥生效"
	h.text(78,783,title,16,tint,103)
	for i in info.names.size():
		var x=202+i*39
		var match_now=info.names[i]==info.current
		if match_now:
			h.draw_rect(Rect2(x-18,783,36,21),tint)
		h.center(x,783,info.names[i],16,backing if match_now else LIGHT)

func panel(h,ui,state):
	var b=ui.b
	var u=state.shown
	var stage=ui.scene.stage
	strip(h,Rect2(0,-6,1440,57))
	var morale=ui.morale_state()
	for i in 2:
		general(h,b,i,morale.roster)
		morale_panel(h,morale.sides[i])
	plaque(h,Rect2(532,-16,376,65),Color("0e2431"),GOLD,19.)
	silk(h,Rect2(535,0,370,47),2,Color(1.43,1.5,1.55,.9))
	for x in [554,886]:
		jewel(h,Vector2(x,28),5.)
		h.draw_arc(Vector2(x,28),9,0,TAU,24,Color("ad8750"),1.,true)
	h.center(638,12,"第 %d / %d 轮"%[b.turn,b.limit],21,LIGHT)
	var tag="AI "+["简单","普通","困难"][b.brain.level(b)]
	if b.romance:tag+="  ·  演绎 %d%%"%b.romance
	var switchable=ui.trial and b.winner<0 and not ui.confirm
	var inspect_ai=ui.AI_TAG.has_point(ui.pointer)
	if switchable:
		h.buttons.append([ui.AI_TAG,"切换难度"])
		if not b.romance:tag+="  ·  切换"
	plaque(h,ui.AI_TAG,Color("286467") if inspect_ai else backing,GOLD,6.)
	h.center(720,53,tag,16,GOLD)
	divider(h,718,27,18)
	h.center(798,14,"已暂停" if ui.paused else ("我方行动" if b.phase==0 else "敌方行动"),19,BRIGHT[b.phase])
	button(h,Rect2(308,2,115,46),"换主题 F8","战场换肤")
	divider(h,424,25,13)
	button(h,Rect2(425,2,100,46),"全景 V" if stage.cinematic else "近景 V","镜头")
	button(h,Rect2(918,2,71,46),"继续" if ui.paused else "暂停","暂停")
	divider(h,990,25,13)
	button(h,Rect2(991,2,68,46),"%d 倍"%ui.pace,"倍速")
	divider(h,1060,25,13)
	button(h,Rect2(1061,2,71,46),"接管" if ui.auto_play else "托管","托管",true,ui.auto_play)
	plaque(h,Rect2(-17,68,123,461 if ui.trial and b.spec.siege else 422 if ui.trial else 136 if state.retreat else 88),backing,Color("b89962"),12.)
	button(h,Rect2(2,71,99,36),"音效 "+ui.sound.LABELS[ui.sound.level]+" M","音效")
	silk(h,Rect2(0,106,99,43),2,Color(1.4,1.48,1.6,.84))
	button(h,Rect2(2,109,99,38),"格线 开 G" if ui.grid else "格线 关 G","网格")
	if ui.trial:
		var sample=(3 if b.spec.defending else 2) if b.spec.siege else ui.samples.find(b.spec)
		fillet(h,Vector2(10,153),Vector2(94,153))
		jewel(h,Vector2(52,153),4.5)
		for i in ui.TRIALS.size():
			var title=ui.TRIALS[i]
			if i==sample and b.spec.siege:title+=" · "+["村寨","小城","郡城","大城","都市"][b.spec.get("city_level",3)-1]
			button(h,Rect2(3,163+i*39,96,37),title,ui.TRIALS[i],true,i==sample)
		fillet(h,Vector2(10,438),Vector2(94,438))
		jewel(h,Vector2(52,438),4.5)
		if b.spec.siege:button(h,Rect2(2,445,99,37),"换城重开","换城重开")
		button(h,Rect2(2,484 if b.spec.siege else 445,99,38),"退出演武","退出")
	elif state.retreat:button(h,Rect2(2,156,99,40),"撤退","撤退",state.ready)
	strip(h,Rect2(0,735,1440,82))
	for x in ([467,840] if state.unit and state.unit.k==7 else [467,604,710,840]):divider(h,x,773,23)
	if u:
		var cid=b.companion(u) if u.k<7 else -1
		var leader=b.units[cid].title if cid>=0 else ""
		if u.k==7 or leader:face(h,u.title if u.k==7 else leader,Vector2(38,771),26,side_ink[u.s])
		elif u.k<7:
			coin(h,Vector2(53,771),32,backing,GOLD)
			coin(h,Vector2(53,771),28,side_ink[u.s].darkened(.47),Color("987645"))
			ui.scene.sprite(h,u.k,u.s,0,Vector2(53,771),.86)
		else:h.center(53,756,"城",21,GOLD)
		var title=(leader+" · " if leader else "")+u.title
		if u.k<7:title+="  %d/%d  士气%d"%[b.army.count[u.id],b.army.initial[u.id],floori(u.resolve)]
		if b.ladder.aboard(u):title+=" · 梯顶"
		elif b.ladder.occupied_by(u):title+=" · 攀梯中"
		elif b.ladder.carries(u):title+=" · 云梯"
		if u.k==8:title+="  耐久 %d"%b.forts[b.city]
		if u.k==7:
			title+="  命%d 武%d 智%d 统%d"%[u.hp,u.war,u.wit,u.lead]
			if b.romance:title+=" 防%d"%b.duel_defense(u)
			if u.bound>=0:title+=" · 随"+b.units[u.bound].title
		if state.command:h.text(78,739,title,17,LIGHT,382)
		else:h.text(97,742,title,20,LIGHT,361)
		var pace=mini(u.mp,b.ladder.mp) if b.ladder.carries(u) else u.mp
		var desc=("行动%d  射程%d" if state.command else "行动 %d   射程 %d")%[pace,b.radius(u)]
		if u.skill=="射将" and not u.done:desc="射将  %d 点"%u.mp
		if u.skill=="斩将" and not u.done:desc="冲锋  %d 点"%u.mp
		if u.skill in b.arts.RANGE and not u.done:desc="全军" if u.skill=="东风" else "施法 %d 格"%b.radius(u)
		if state.command and u.done:desc="已行动  射程%d"%b.radius(u)
		elif u.done:desc+=" 已行动"
		if u.k<7:
			var escort=b.commander(u)
			var origin="直" if escort and escort.p==u.p else "邻" if escort else "无"
			var buffs=b.orders_bonus(u)
			desc+="  %s 攻+%.1f%% 防+%.1f%% 气%+d%%"%[origin,buffs.x,buffs.y,b.Lead.percent(u.resolve)]
		elif u.k==7:
			desc+="  军心+%.1f"%(u.spirit if b.ready(u) else 0.)
			desc+="  同格暂停" if state.command.disabled else ("  "+b.bonus_label(b.bound_grade(b.units[u.bound])) if u.bound>=0 else "")
			if u.wit>=80:desc+=" 识破"
		if b.high_bow(u):desc+="  墙上+1"
		if b.fire_support(u):desc+="  火箭 · 射门" if u.k==3 else "  火箭 · 攻城+%d%%"%b.FIRE_ENGINE_PERCENT
		if state.command:
			h.text(78,761,desc,15,BRIGHT[u.s],382)
			command_row(h,state.command)
		else:h.text(97,773,desc,16,BRIGHT[u.s],358)
	else:
		h.text(36,744,b.spec.arena+"   ·   "+("登墙或破门后进占主城" if b.ladder.present else "破墙后近战占领主城" if b.spec.siege else "击溃对方主力"),17,LIGHT,410)
		h.text(36,773,"左键选择   右键行动   同格再点切换武将",15,BRIGHT[0])
	if state.unit and state.unit.k==7:
		var skill=state.unit.skill
		var y=736 if state.tactic else 749
		var height=32 if state.tactic else 46
		button(h,Rect2(471,y,100,height),"下队 Tab","下一队",state.ready)
		button(h,Rect2(573,y,78,height),"待命","待命",state.ok)
		button(h,Rect2(653,y,91,height),"斩将 E","斩将",state.ok and state.unit.mp>0 and b.charge_origin(state.unit),state.ok and skill=="斩将")
		if state.archer:
			button(h,Rect2(746,y,92,height),"射将 R","射将",state.ok and state.unit.mp>0,state.ok and skill=="射将")
		for i in state.unit.plans.size():
			var name=state.unit.plans[i]
			var spent=name in state.unit.used
			var r=Rect2(472+i*184,771,180,36)
			var lit=skill==name and state.ok
			var tint=Color(b.arts.COLORS[name]) if not spent else Color("87969a")
			h.draw_rect(r,Color(tint,.25 if lit else .065))
			h.draw_rect(r,Color(tint,1. if lit else .52),false,2. if lit else 1.)
			if state.ok and not spent:h.buttons.append([r,["将技","次计"][i]])
			if state.ok and not spent and r.has_point(ui.pointer):h.draw_rect(r,Color(tint,.16))
			h.center(r.position.x+23,777,["Q","W"][i],16,tint)
			h.center(r.position.x+78,775,name,18,LIGHT if not spent else tint)
			h.center(r.position.x+148,777,"已用" if spent else "1/1",15,tint)
	else:
		button(h,Rect2(470,749,131,46),"下一队 Tab","下一队",state.ready)
		button(h,Rect2(606,749,101,46),"待命","待命",state.ok)
		button(h,Rect2(713,749,124,46),"驻防","驻防",state.guard)
	var label=state.label
	var hint=state.hint
	if state.combat and not state.duel:
		var pos=ui.point(state.hover)
		var height=84 if state.risk else 56
		var y=pos.y-height-64 if pos.y>147+height else pos.y+55
		var x=clampf(pos.x,160,1280)
		plaque(h,Rect2(x-150,y,300,height),backing)
		h.center(x,y+3,label,15,LIGHT)
		h.center(x,y+26,hint,18,GOLD)
		if state.risk:
			h.center(x,y+54,state.risk,17,Color("ff7968") if state.lethal else Color("ffcfb2"))
			label="右键执行  ·  Esc 取消"
		hint="红框选定目标，金框为当前部队" if not state.tactic else "查看影响范围后再下令"
	if not label:label=("登墙或破门后占城" if b.ladder.present else "破墙后近战占城" if b.spec.siege else "击溃对方主力")+"  ·  到期攻方败"
	if ui.paused:label="战斗暂停"
	if not hint and u and (u.k>=7 or u.skill or b.commander(u) or "离间" in u.effects or b.urban() and u.k in [3,4,5,6]):hint=ui.unit_detail(u)
	if not state.combat and state.unit and state.tactic and not state.unit.skill:
		for i in state.unit.plans.size():
			if Rect2(472+i*184,771,180,36).has_point(ui.pointer):
				var name=state.unit.plans[i]
				label=name+(" · 本场已用" if name in state.unit.used else " · 每场一次")
				hint=b.arts.detail(b,state.unit,name)
	if b.urban() and not hint and not b.note:
		hint="由"+b.bridge_name()+"过河 · 城门较弱" if b.moat else "从城内登墙 · 沿墙换防"
	if not hint:hint=b.note if b.note else "上条兵力 · 下条士气 · 归零溃退"

	if inspect_ai:
		label="点击切换难度 · 下一步生效" if switchable else "战斗 AI · "+["简单","普通","困难"][b.brain.level(b)]
		hint=b.brain.orders.description(b)
	elif not state.combat and (b.phase==1 or ui.auto_play) and b.note:
		hint=b.note
	ui.readout.orders(h,ui,state)
	if state.duel:ui.readout.forecast(h,ui,state)
	else:
		h.text(864,744,label,17,LIGHT,414)
		h.text(864,772,hint,15,Color("ff7968") if state.lethal else GOLD,414)
	var center=Vector2(1365,744)
	var r=Rect2(1307,686,116,116)
	var enabled=state.ready
	if enabled:h.buttons.append([r,"结束"])
	coin(h,center,59,backing,GOLD)
	for i in 40:
		var ray=Vector2.from_angle(i*TAU/40.)
		h.draw_line(center+ray*52.,center+ray*(58. if i%5==0 else 55.),GOLD,1.,true)
	coin(h,center,50,turn_hover if enabled and r.has_point(h.g.mouse) else turn_color if enabled else backing,GOLD)
	h.draw_arc(center,46,0,TAU,64,GOLD,1.,true)
	for i in 4:jewel(h,center+Vector2.from_angle(i*PI*.5)*53.,4.1)
	for i in 12:
		var a=i*PI/6.
		h.draw_arc(center+Vector2.from_angle(a)*34.,8.,a-1.33,a+1.33,12,Color("dfc18140"),1.,true)
	for i in 2:
		var v=center+Vector2(i*13.-10.,-14.)
		h.draw_polyline(PackedVector2Array([v-Vector2(6,10),v+Vector2(6,0),v+Vector2(-6,10)]),GOLD,4.,true)
	h.center(center.x,center.y+3,"结束回合",17,LIGHT if enabled else h.muted)

# Paired arrows mark a direct exchange, distinct from open movement cells.
func swap_mark(h,center,focused):
	var c=center+Vector2(0,-27)
	var ink=Color("112c35")
	var tone=Color.WHITE if focused else GOLD
	h.draw_circle(c,11.,ink)
	h.draw_arc(c,11.,0.,TAU,24,tone,1.6,true)
	for direction in [-1.,1.]:
		var tip=c+Vector2(6,-2.5)*direction
		h.draw_line(c+Vector2(-6,-2.5)*direction,tip,tone,2.,true)
		h.draw_line(tip,tip+Vector2(-4,-4)*direction,tone,2.,true)

func medium_rank(k,side):
	var rank=preload("res://game/themes/medium.gd").new()
	var slots=[Vector3.ZERO] if k==6 else ranks(k)
	if rank.build(k,slots,figure_scale[k],dyes[side]):return rank
	rank.free()
	return null
