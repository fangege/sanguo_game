extends RefCounted

const AUTO=6
const COUNT=AUTO+1
var origin=""
var slots=[]
var pending=""
var notice=""
var auto_error=""

func autosave(g):
	var s=g.sim
	if not s.player or s.event or s.state.ends or g.rts or g.demo>=0:return
	auto_error=""
	if not g.save_campaign(path_for(s,AUTO)):
		auto_error="自动存档失败，请检查磁盘空间并手动保存"
		s.msg(auto_error)
		g.turns.until_day=s.state.day

func path_for(s,i):
	if i==AUTO:return s.save_path+".auto"
	return s.save_path if i==0 else s.save_path+".slot"+str(i)

func label(i):
	if i==AUTO:return "自动档"
	return "快速档" if i==0 else "档案 %02d"%i

func refresh(s):
	slots.clear()
	for i in COUNT:
		var path=path_for(s,i)
		var present=FileAccess.file_exists(path)
		var info=s.read_campaign(path) if present else {}
		var description="档案损坏或不兼容" if present else "空档位"
		var stamp=""
		if info:
			var count=0
			for c in info.cities.values():
				if c.side==info.player:count+=1
			var year=s.eras.year_of(info)
			description="%s · %s    第 %d 回合    %d 据点"%[s.eras.title(year),s.eras.label(year,info.player),info.day+1,count]
			if info.get("fog",false):description+=" · 迷雾"
			var offset=Time.get_time_zone_from_system().bias*60
			stamp=Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(path)+offset,true).left(16)
		slots.append({romance=info.get("hex_romance",0),present=present,valid=not info.is_empty(),description=description,stamp=stamp})

func open(g):
	origin=g.panel
	pending=""
	notice=auto_error
	refresh(g.sim)
	g.panel="战役档案"

func cancel(g):
	if pending:pending=""
	else:g.panel=origin

func action(g,k):
	if k=="关闭" or k=="取消操作":
		cancel(g)
		return
	if k=="档案确认":
		if not pending:return
		k=pending
	elif pending:return
	var op=k.get_slice("/",0)
	if op not in ["写档","读档"]:return
	var i=int(k.get_slice("/",1))
	if i<0 or i>=COUNT:return
	var writing=op=="写档"
	if writing and (origin=="选国" or i==AUTO):return
	if not writing and not slots[i].valid:return
	if not pending and ((writing and slots[i].present) or (not writing and origin!="选国")):
		pending=k
		return
	pending=""
	var path=path_for(g.sim,i)
	if writing:
		notice="已保存到"+label(i) if g.save_campaign(path) else "写入失败，请检查磁盘空间"
		refresh(g.sim)
	elif not g.restore_campaign(path):
		notice="无法读取档案，当前战局已保留"
		refresh(g.sim)

func draw(h):
	var menu=origin=="选国"
	h.window("加载档案" if menu else "战役档案",112)
	if pending:
		var i=int(pending.get_slice("/",1))
		var write=pending.begins_with("写档/")
		h.center(720,273,("确定覆盖" if write else "确定加载")+label(i)+"？",26,h.gold)
		h.center(720,338,slots[i].description+"    "+slots[i].stamp,18)
		h.center(720,397,"此档位原有进度将被替换" if write else "当前未保存的进度将丢失",18,h.coral)
		h.button(503,488,200,"取消","取消操作")
		h.button(737,488,200,"确认覆盖" if write else "确认加载","档案确认",h.red)
		return
	h.text(408,142,"选择要继续的战役" if menu else "快速档与手动档案独立保留" if h.g.Profile.lite else "F5 快速保存    F9 快速读取    手动档案独立保留",17,h.muted)
	for index in COUNT:
		var i=AUTO if index==0 else index-1
		var row=slots[i]
		var y=196+index*62
		h.skin("quiet",180,y,1078,56)
		h.text(205,y+16,label(i),18,h.gold)
		h.text(314,y+16,row.description,16,h.white if row.valid else h.dim)
		if not h.g.Profile.lite and row.valid:
			h.text(706,y+5,row.stamp,15,h.muted)
			h.text(706,y+27,"演绎程度 %d%%"%row.romance,15,h.gold if row.romance else h.muted)
		else:h.text(706,y+16,row.stamp,16,h.muted)
		if i==AUTO:h.center(999,y+16,"每回合更新",16,h.muted)
		elif not menu:h.button(931,y+9,137,"覆盖存档" if row.present else "保存至此","写档/"+str(i),h.pale)
		h.button(1084,y+9,148,"加载档案","读档/"+str(i),h.jade,row.valid)
	h.center(720,642,notice if notice else "Esc 返回    ·    自动档保留最近一次回合结算，手动档不会被替换",16,h.gold if notice else h.muted)
