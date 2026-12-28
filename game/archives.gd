extends RefCounted

const AUTO=6
const HISTORY=5
const COUNT=AUTO+HISTORY
var origin=""
var slots=[]
var pending=""
var notice=""
var auto_error=""

var history=false
var auto_ids=[]
var last_session=null
var last_day=-1
var last_path=""

func path_for(s,i):
	if i>=AUTO:return s.save_path+".auto"+("" if i==AUTO else str(i-AUTO))
	return s.save_path if i==0 else s.save_path+".slot"+str(i)

# A valid pre-rotation save is older than every numbered snapshot.
# Never infer age from game day (rollback) or file mtime (fast turns).
func order(info):
	if not info:return -1
	var seq=info.get("archive_sequence",0)
	return seq if seq is int and seq>=0 and seq<9223372036854775807 else 0

func autosave(g):
	var s=g.sim
	if not s.player or s.event or s.state.ends or g.rts or g.demo>=0:return
	if last_session and last_session.get_ref()==g.turns and last_day==s.state.day and last_path==s.save_path:return
	var newest=0
	var oldest=9223372036854775807
	var dest=""
	for i in range(AUTO,COUNT):
		var path=path_for(s,i)
		var seq=order(s.read_campaign(path))
		newest=maxi(newest,seq)
		if seq<oldest:
			oldest=seq
			dest=path
	# Existing save_campaign writes and verifies a temporary file before
	# replacing one slot. No renaming chain and no separate index to corrupt.
	s.state.archive_sequence=newest+1
	var ok=g.save_campaign(dest)
	s.state.erase("archive_sequence")
	if ok:
		last_session=weakref(g.turns)
		last_day=s.state.day
		last_path=s.save_path
		auto_error=""
	else:
		auto_error="自动存档失败，请检查磁盘空间并手动保存"
		s.msg(auto_error)
		g.turns.until_day=s.state.day

# Local, explicit export. Include only known, readable auto slots.
func export_zip(s):
	refresh(s)
	var entries={}
	var index=ProjectSettings.get_setting("application/config/name","三国乱世")+"\n由新到旧排列，时间为本地保存时间。\n"
	for i in auto_ids:
		var row=slots[i]
		if not row.valid:continue
		var bytes=FileAccess.get_file_as_bytes(path_for(s,i))
		if bytes.is_empty():return ""
		var name="%02d_%s"%[entries.size()+1,path_for(s,i).get_file()]
		entries[name]=bytes
		index+="%s   %s   %s\n"%[name,row.stamp,row.description]
	if not entries:return ""
	entries["index.txt"]=index.to_utf8_buffer()
	var folder=s.save_path.get_base_dir().path_join("反馈存档")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return ""
	var base=folder.path_join("SanGuo-"+Time.get_datetime_string_from_system().replace(":","-"))
	var path=base+".zip"
	var suffix=1
	while FileAccess.file_exists(path):
		suffix+=1
		path=base+"-"+str(suffix)+".zip"
	var tmp=path+".tmp"
	var pack=ZIPPacker.new()
	if pack.open(tmp)!=OK:return ""
	var ok=true
	for name in entries:
		if pack.start_file(name)!=OK:
			ok=false
			break
		var written=pack.write_file(entries[name])
		if pack.close_file()!=OK or written!=OK:
			ok=false
			break
	if pack.close()!=OK:ok=false
	var reader=ZIPReader.new()
	if ok and reader.open(tmp)==OK:
		for name in entries:
			if reader.read_file(name)!=entries[name]:ok=false
		reader.close()
	else:ok=false
	if ok and DirAccess.rename_absolute(tmp,path)==OK:return path
	DirAccess.remove_absolute(tmp)
	return ""


func label(i):
	if i>=AUTO:
		var rank=auto_ids.find(i)
		if rank<0 or not slots[i].valid:return "自动档"
		return "自动档" if rank==0 else "自动 %02d"%(rank+1)
	return "快速档" if i==0 else "档案 %02d"%i

func refresh(s):
	slots.clear()
	auto_ids.clear()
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
		if i>=AUTO:auto_ids.append(i)
		slots.append({order=order(info),romance=info.get("hex_romance",0),present=present,valid=not info.is_empty(),description=description,stamp=stamp})

	auto_ids.sort_custom(func(i,j):
		if slots[i].order!=slots[j].order:return slots[i].order>slots[j].order
		return i<j)

func rows():
	return auto_ids if history else [auto_ids[0],0,1,2,3,4,5]

func open(g):
	history=false
	origin=g.panel
	pending=""
	notice=auto_error
	refresh(g.sim)
	g.panel="战役档案"

func cancel(g):
	if pending:pending=""
	elif history:history=false;notice=auto_error
	else:g.panel=origin

func action(g,k):
	if k=="关闭" or k=="取消操作":
		cancel(g)
		return
	if k=="档案确认":
		if not pending:return
		k=pending
	elif pending:return
	elif k=="自动历史":
		history=not history
		notice=auto_error
		return
	elif k=="导出存档包" and history and not OS.has_feature("web"):
		var file=export_zip(g.sim)
		if file.is_empty():
			notice="导出失败，请检查存档是否有效及磁盘剩余空间"
		else:
			notice="已导出至存档目录的「反馈存档」文件夹  ·  "+file.get_file()
			if DisplayServer.get_name()!="headless":OS.shell_show_in_file_manager(ProjectSettings.globalize_path(file))
		return
	var op=k.get_slice("/",0)
	if op not in ["写档","读档"]:return
	var i=int(k.get_slice("/",1))
	if i<0 or i>=COUNT:return
	var writing=op=="写档"
	if writing and (origin=="选国" or i>=AUTO):return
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
	h.window("自动存档" if history else "加载档案" if menu else "战役档案",112)
	if pending:
		var i=int(pending.get_slice("/",1))
		var write=pending.begins_with("写档/")
		h.center(720,273,("确定覆盖" if write else "确定加载")+label(i)+"？",26,h.gold)
		h.center(720,338,slots[i].description+"    "+slots[i].stamp,18)
		h.center(720,397,"此档位原有进度将被替换" if write else "当前未保存的进度将丢失",18,h.coral)
		h.button(503,488,200,"取消","取消操作")
		h.button(737,488,200,"确认覆盖" if write else "确认加载","档案确认",h.red)
		return
	if history:
		h.text(402,142,"各战役共用，按保存时间从新到旧排列",17,h.muted)
		h.button(979,133,156,"返回档案","自动历史",h.pale)
	else:
		h.text(408,142,"选择要继续的战役" if menu else "快速档与手动档案独立保留" if h.g.Profile.lite else "F5 快速保存    F9 快速读取    手动档案独立保留",17,h.muted)
	var visible=rows()
	for index in visible.size():
		var i=visible[index]
		var row=slots[i]
		var y=196+index*(70 if history else 62)
		h.skin("quiet",180,y,1078,56)
		h.text(205,y+16,label(i),18,h.gold)
		h.text(314,y+16,row.description,16,h.white if row.valid else h.dim)
		if not h.g.Profile.lite and row.valid:
			h.text(706,y+5,row.stamp,15,h.muted)
			h.text(706,y+27,"演绎程度 %d%%"%row.romance,15,h.gold if row.romance else h.muted)
		else:h.text(706,y+16,row.stamp,16,h.muted)
		if i>=AUTO:
			if not history:h.button(931,y+9,137,"近 5 回合","自动历史",h.pale)
			elif row.valid:h.center(999,y+16,"最新" if index==0 else "较早 %d 次"%index,16,h.gold if index==0 else h.muted)
		elif not menu:h.button(931,y+9,137,"覆盖存档" if row.present else "保存至此","写档/"+str(i),h.pale)
		h.button(1084,y+9,148,"加载档案","读档/"+str(i),h.jade,row.valid)
	if history and not OS.has_feature("web"):
		h.text(206,573,"仅打包上方有效自动档，含不同战役。保存到本机，供你自行发送。",16,h.muted)
		h.button(1010,562,220,"导出存档包","导出存档包",h.jade,slots[auto_ids[0]].valid,44)
	h.center(720,642,notice if notice else "每次回合结算自动保存，满 5 份后替换最早一份。快速档和手动档独立保留。",16,h.gold if notice else h.muted)
