import json,pathlib
d=lambda n:json.load(open('data/'+n+'.json'))
w,c,e=d('world'),d('campaign'),d('eras')
cities=d('cities')
names=set(e['profiles'])|set(d('visitors'))|set(d('debuts'))|set(c['captains'].values())
sides={};leaders=set()
for era in e['eras'].values():
 for side,f in era['forces'].items():
  ns=set(f['lands'].values())|set(f['team'])|{f['lord']}; names|=ns
  leaders.add(f['lord']); sides.update({n:side if side in ['wei','wu','shu'] else {'cao':'wei','jian':'wu','bei':'shu','sun':'wu'}.get(side,'none') for n in ns})
for side,f in c['starts'].items():
 ns=set(f['reserve'])|set(f['reinforcements'])|set(x for t in f['troops'] for x in t['names']); names|=ns;sides.update({n:side for n in ns})
# historical main factions for key named commanders
for side,ns in {'shu':'刘备 关羽 张飞 赵云 马超 黄忠 诸葛亮 姜维 魏延 庞统','wei':'曹操 曹丕 司马懿 张辽 许褚 夏侯惇 夏侯渊 徐晃 张郃 郭嘉 荀彧 邓艾 钟会','wu':'孙坚 孙策 孙权 周瑜 鲁肃 吕蒙 陆逊 甘宁 黄盖 太史慈 孙尚香'}.items():
 for n in ns.split(): names.add(n);sides[n]=side
leaders|={'刘备','曹操','曹丕','孙权','孙策','孙坚'}
items=[]; jobs={}
def add(id,name,folder,model,desc,check,source):
 items.append(dict(id=id,name=name,folder=folder,version=1,model=model,desc=desc,check=check,source=source))
for i,s in enumerate([s for s in w['sites'] if s['type'] in ('city','gate')],1):
 kind=s['type'];id=('MAP-' if kind=='city' else 'PASS-')+f'{i:03}';k=s['id'];level=int(c['levels'].get(k,2));capital=k in [x['capital'] for x in c['starts'].values()]
 region=k if k in ('cd','jy','n8') else ''
 model='MAPMODEL-'+(k.upper() if k in ('cd','n7','n8') else f'{kind.upper()}-{level if kind=="city" else 0}-{int(capital)}-{region.upper() or "GEN"}')
 if k in ('cd','n7','n8'): jobs[model]=dict(kind='binary',path='data/city_'+k+'.bin')
 else:jobs[model]=dict(kind=kind,level=level,capital=capital,region=region)
 add(id,s['name'],('地图城市/' if kind=='city' else '地图关隘/')+cities[k]['region'],model,f'游戏地图 {k} · '+(f'开局 {level} 级城市' if kind=='city' else '关隘'), '核对地图模型建筑轮廓、道路朝向和城防结构。',k)
for i,name in enumerate(sorted(n for n in names if isinstance(n,str) and n),1):
 side=sides.get(name,'none');model=f'RIDER-{i:03}'
 jobs[model]=dict(kind='rider',hero=name,side=side,chief=name in leaders)
 add(f'HERO-{i:03}',name,'武将模型/'+{'wei':'魏','shu':'蜀','wu':'吴','none':'其他及在野'}[side],model,'游戏现有骑马武将模型 · 静态姿态','检查甲胄、坐骑、武器与角色比例。',name)
json.dump(items,open('entries.json','w'),ensure_ascii=False,indent=2)
json.dump(jobs,open('jobs.json','w'),ensure_ascii=False,indent=2)
print(len(items),len(jobs),len(names))
