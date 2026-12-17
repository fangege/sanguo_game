extends SceneTree
const Battle=preload("res://game/battle/formation.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	var input=load("res://game/controls_test.gd").new()
	g.panel="选国"
	input.key(g,KEY_F4)
	var ui=g.rts
	for sample in [2,3]:
		var m=Battle.new(ui.samples[sample])
		for id in [4,5,11,12]:assert(m.targets(id).is_empty())
		m.wall=0
		for id in [4,5,11,12]:
			var s=1-m.side(id)
			var base=s*7
			var bow=base+3
			assert(m.targets(id).size()==6 and bow in m.targets(id))
			assert(base+6 not in m.targets(id) and m.commanders[s][0] not in m.targets(id))
			for j in [0,1,2,4,5]:assert(m.interception(id,base+j)==0.)
	var req=ui.samples[0].duplicate(true)
	for group in req.groups:
		group.mix=[500,500,500,2000,500,500,500]
		group.names=[]
		group.power=1.
	var b=Battle.new(req)
	assert(b.MATCH[2][4]==180 and b.MATCH[2][5]==100 and b.MATCH[4][2]==70)
	assert(b.MATCH[0][4]==40 and b.MATCH[0][5]==50 and b.MATCH[1][4]==50 and b.MATCH[1][5]==60)
	assert(b.MATCH[6][4]==60 and b.MATCH[6][5]==70)
	assert(b.MATCH[5][4]==120 and b.MATCH[5][0]==140 and b.MATCH[5][1]==140)
	assert(b.MATCH[4][3]==130 and b.MATCH[5][3]==130)
	assert(b.damage(2,11)>b.damage(2,12)*2)
	for id in [4,5]:
		b.count[11]=0
		b.count[12]=0
		var full=b.damage(id,10)
		assert(b.flank(id,10) and b.interception(id,10)==0)
		for n in [1,100,500,1000,2000,4000]:
			b.count[11]=n/2
			b.count[12]=n-b.count[11]
			assert(is_equal_approx(b.interception(id,10),float(n)/(1000+n)))
			assert(abs(b.damage(id,10)-full*1000./(1000+n))<=1)
	b.count[11]=500
	b.count[12]=500
	b.queue=[4,5,10]
	assert(not b.act(13) and b.act(11))
	assert(b.interception(5,10)<.5)
	var left=b.cavalry(1)
	assert(b.act(10) and b.cavalry(1)==left)
	for j in [7,8,9,11,12]:b.count[j]=0
	assert(not b.flank(4,10) and b.targets(4)==[10,13])
	for skin in ["ink","dark","pixel","hero","classic"]:
		g.styles.apply(skin,false)
		ui.command("演/0")
		var m=ui.model
		m.queue=[4,5,10]
		await input.draw(g)
		for id in [4,5]:
			var pos=ui.point(10)
			ui.pointer=pos
			assert("拦截 50.0%" in ui.describe(10))
			var start=ui.field.bodies[id][0].position
			var expected=m.damage(id,10)
			input.click(g,pos,MOUSE_BUTTON_RIGHT)
			assert(m.last.flank and m.last.hit==expected and m.last.blocked==.5)
			ui.advance(.45,Vector2.ZERO)
			await input.draw(g)
			assert(absf(ui.field.bodies[id][0].position.z)>17.)
			ui.finish_animation()
			assert(ui.field.bodies[id][0].position.is_equal_approx(start))
	for c in "拦截绕后阵面受限骑战":assert(g.hud.font.has_char(c.unicode_at(0)))
	print("PASS cavalry4911 formation, UI, live interception, matchups and animation")
	quit()
