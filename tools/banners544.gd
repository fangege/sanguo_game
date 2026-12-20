extends SceneTree
const Cloth=preload("res://game/themes/standard_cloth.gd")
const Colors=preload("res://game/shared/insignia.gd")

func _initialize():
	call_deferred("run")

func has_key(h,key):
	for b in h.buttons:
		if b[1]==key:return true
	return false

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	var d=g.diplomacy
	var s=g.sim
	var expected={"190":"董 曹 袁 袁 孙 汉 刘 刘 马 公孙 陶 王","196":"袁 曹 汉 袁 刘 马 公孙 吕 孙 刘 张 李","228":"魏 蜀 吴 燕 孟"}
	for year in expected:
		g.begin("wei" if year=="228" else "cao",year)
		var words=[]
		var atlas=Image.create(112*6,224,false,Image.FORMAT_RGBA8)
		for a in s.cfg.starts:
			var word=Cloth.title(s,a)
			words.append(word)
			var color=Colors.tint(a)
			var mark=Cloth.lettering(word,color)
			assert(mark.get_used_rect().size.y>24)
			var img=Cloth.weave(color,Colors.color(a,s.player),a==s.player,true,word)[0].get_image()
			img.clear_mipmaps()
			var n=words.size()-1
			atlas.blit_rect(img,Rect2i(0,0,112,112),Vector2i(n%6*112,int(n/6)*112))
		assert(" ".join(words)==expected[year])
		if "--preview" in OS.get_cmdline_user_args():atlas.save_png("user://flags"+year+".png")
		g.action("外交")
		assert(g.panel=="外交" and not d.overview)
		var target=d.side
		var list=d.rivals(s)
		var a=list[0]
		var b=list[1]
		var pair=s.peace.key(a,b)
		s.state.fronts={pair:{day=s.state.day}}
		assert(d.relation(s,a,b)=="交战")
		s.state.truces={pair:s.state.day+4}
		assert(d.relation(s,b,a)=="和约 4")
		s.state.truces={}
		s.state.fronts={}
		assert(d.relation(s,a,b)=="未交战")
		s.state.allies={a:{side=b,end=s.state.day+7},b:{side=a,end=s.state.day+7}}
		assert(d.relation(s,b,a)=="同盟 7")
		var snapshot=s.state.duplicate(true)
		g.action("天下关系")
		assert(d.overview)
		g.action("议和/"+b)
		assert(d.side==target)
		for style in ["classic","hero"]:
			g.styles.apply(style,false)
			g.hud.queue_redraw()
			await process_frame
			await process_frame
			assert(has_key(g.hud,"返回交涉") and not has_key(g.hud,"提出结盟"))
		g.action("返回交涉")
		assert(not d.overview and d.side==target and s.state==snapshot)
		g.action("关闭")
		assert(g.panel=="")
		print(year," ",words)


	print("PASS banners544")
	quit()
