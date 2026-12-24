extends RefCounted
# Presentation only. All clocks come from the hex animation, never the simulation RNG.
const PATH="user://hex_sound.cfg"
const LEVELS=[0.,.34,.82]
const LABELS=["关","轻","开"]
const VOICES=8
const SPELLS={
	"火攻":[12,1.0],"水淹":[15,1.0],"雷击":[5,1.0],"东风":[13,1.0],
	"离间":[17,.76],"迷阵":[13,.72],"瘟疫":[13,.58],"救治":[6,1.28]
}
var level=2
var clips={}
var voices=[]
var cues=[]
var phase=-1
var ended=false
var suspended=false
var serial=0
var settings_path=PATH
signal played(index,cell_x)

func attach(field):
	if voices:return
	if "--test" in OS.get_cmdline_user_args():settings_path=""
	if settings_path:
		var cfg=ConfigFile.new()
		if cfg.load(settings_path)==OK:
			var n=cfg.get_value("hex","volume",2)
			if typeof(n)==TYPE_INT and n in [0,1,2]:level=n
	for i in range(1,18):
		var path="res://game/hex/SFX-%03d.bin"%i
		if not FileAccess.file_exists(path):continue
		var sample=AudioStreamMP3.new()
		sample.data=FileAccess.get_file_as_bytes(path)
		if sample.get_length()>0.:clips[i]=sample
	# These live in the main viewport, not the 3D theme's replaceable subviewport.
	for i in VOICES:
		var p=AudioStreamPlayer2D.new()
		p.name="BattleSound%d"%i
		p.max_distance=8000.
		p.panning_strength=.72
		field.add_child(p)
		voices.append({node=p,gain=0.,priority=0,left=0.,stamp=0,walking=false,deferred_start=false,offset=0.})

func stop():
	cues.clear()
	for v in voices:
		v.node.stop()
		v.walking=false
		v.deferred_start=false

func reset(board):
	stop()
	suspend(false)
	ended=false
	phase=board.phase
	play(17,720.,-9.)

func suspend(value):
	if suspended==value:return
	suspended=value
	for v in voices:
		var p=v.node
		if value:
			if not p.playing:continue
			p.stream_paused=true
			# AudioStreamPlayer2D queues playback until the next physics frame.
			# Pause in that same frame must cancel and retain the pending start.
			if not p.stream_paused:
				p.stop()
				v.deferred_start=true
		elif v.deferred_start:
			v.deferred_start=false
			if level:p.play(v.offset)
		else:p.stream_paused=false

func cycle():
	level=(level+1)%LEVELS.size()
	if settings_path:
		var cfg=ConfigFile.new()
		cfg.set_value("hex","volume",level)
		cfg.save(settings_path)
	if level==0:
		stop()
		return
	for v in voices:v.node.volume_db=v.gain+linear_to_db(LEVELS[level])
	play(1,720.,-7.)

func play(index,x,db=0.,pitch=1.,priority=1,limit=0.,walking=false):
	if not level or suspended or not clips.has(index):return
	var slot=null
	for v in voices:
		if not v.node.playing:
			slot=v
			break
		if v.priority>priority:continue
		if slot==null or v.priority<slot.priority or (v.priority==slot.priority and v.stamp<slot.stamp):slot=v
	if slot==null or not slot.node.is_inside_tree():return
	var p=slot.node
	p.stop()
	serial+=1
	slot.gain=db
	slot.priority=priority
	slot.stamp=serial
	slot.left=limit
	slot.walking=walking
	p.stream=clips[index]
	p.global_position=Vector2(clampf(x,165.,1275.),405.)
	p.pitch_scale=pitch*[1.,.977,1.024,.989][serial%4]
	p.volume_db=db+linear_to_db(LEVELS[level])
	# The gallery volley includes a quiet bow draw before the actual release.
	slot.offset=.395 if index==3 else 0.
	p.play(slot.offset)
	played.emit(index,x)

func schedule(at,id,cell,gain,pitch=1.,rank=1,length=0.,walk=false):
	cues.append([at,id,cell,gain,pitch,rank,length,walk])

func dispatch(ui,time):
	while cues and cues[0][0]<=time:
		var c=cues.pop_front()
		var quick=ui.pace>1
		var gain=c[3]-(3. if quick and c[5]<3 else 0.)
		var length=c[6]
		if quick and c[5]<3:
			length=minf(length if length>0 else 1.5,.9 if ui.pace==2 else .49)
		play(c[1],ui.point(c[2]).x,gain,c[4]*(1.06 if quick else 1.),c[5],length,c[7])

func clip_steps():
	for v in voices:
		if v.walking and v.node.playing:
			v.left=.055
			v.walking=false

# Called once per accepted order, including AI commands. Positions are projected
# when the cue fires so that zoom or theme changes do not move a hit to the wrong side.
func order(ui):
	var s=ui.scene
	var b=ui.b
	if not b.trace or b.trace_actor<0 or not s.active():return
	# Rapid player input may replace an unfinished visual before the contact frame.
	# Resolve its principal hit exactly once, without replaying delayed launch cues.
	for c in cues:
		if c[5]>=2:play(c[1],ui.point(c[2]).x,c[3]-4.,c[4],c[5],.38)
	cues.clear()
	clip_steps()
	if not level:return
	var u=s.before[s.actor]
	var src=u.p
	var dst=s.cell
	var action=s.action
	var hit=s.impact
	var duration=s.duration
	if action=="行军":
		var travel=duration-(.42 if s.joining else 0.)
		var horse=b.mounted(u)
		schedule(0.,2 if horse else 8,src,-4. if horse else -6.,.88 if u.k in [5,6] else 1.,1,travel,true)
		for i in range(1,s.cells.size()):
			if b.land[s.cells[i]]=="浅河":
				schedule((i-.65)*travel/duration/(s.cells.size()-1),15,s.cells[i],-10.,1.25,0,.48,true)
				break
		if s.joining:schedule(travel/duration,1,dst,-7.,1.12)
	elif action in SPELLS:
		var spec=SPELLS[action]
		var blocked=b.arts.last.get("blocked",false)
		schedule(.03,17,src,-12.,1.2,0,.45)
		var lead=.28 if action=="雷击" else .1 if action in ["火攻","水淹"] else .24
		schedule(maxf(.05,hit-lead/duration),spec[0],dst,-8. if blocked else -2.,spec[1],2,1.7)
		if blocked:schedule(.62,9,dst,-3.,1.19)
	else:
		var wall=b.wall_hp(dst,s.walls)>b.wall_hp(dst)
		var broken=wall and b.wall_hp(dst)==0
		if action in ["冲击","斩将"]:
			schedule(0.,2,src,-4.,1.14,1,duration if action=="斩将" else duration*hit,true)
		if action in ["射箭","射将"]:schedule(.12,3,src,0.,1.19 if action=="射将" else 1.)
		if action=="投石":schedule(.18,10,src,-3.,.89)
		if wall and b.fire_support(u,s.before):schedule(hit-.09,12,dst,-7.,1.17,1,.92)
		if broken:
			schedule(hit,4 if dst==b.gate else 11,dst,0.,1.0 if dst==b.gate else .76,3)
			schedule(hit+.16,11,dst,-7.,.84 if dst==b.gate else 1.14)
		elif wall:
			schedule(hit,9 if dst==b.gate else 11,dst,-2.,.82 if dst==b.gate else 1.18,2,.6)
		elif action=="投石":schedule(hit,11,dst,-2.,1.,2)
		elif action in ["射箭","射将"]:schedule(hit,14,dst,-4.,1.,2,.21 if action=="射将" else .65)
		elif action in ["盾击","冲击"]:
			schedule(hit,9,dst,-2.,.84 if action=="冲击" else 1.,2)
			if action=="冲击":schedule(hit+.06,7,dst,-7.,.81)
		else:
			schedule(hit,7,dst,-2.,1.18 if action=="长枪" else .85 if action=="斩将" else 1.,2)
			if action=="斩将":schedule(hit+.04,9,dst,-6.,.87)
	cues.sort_custom(func(a,b):return a[0]<b[0])
	dispatch(ui,0.)

func tick(ui,dt):
	if suspended:return
	for v in voices:
		if v.left<=0. or not v.node.playing:continue
		v.left-=dt
		if v.left<=0.:
			v.node.stop()
		elif v.left<.085:v.node.volume_db=v.gain+linear_to_db(LEVELS[level]*v.left/.085)
	if cues:dispatch(ui,ui.scene.time())
	var b=ui.b
	if b.winner>=0:
		if not ended and not ui.scene.active():
			ended=true
			play(16 if b.winner==0 else 17,720.,-4.,1. if b.winner==0 else .67,3)
	elif b.phase!=phase:
		phase=b.phase
		if phase==0 and not ui.auto_play:play(17,720.,-8.,1.13)
