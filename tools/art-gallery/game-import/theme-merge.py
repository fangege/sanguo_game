"""Retain existing model and legacy IDs; merge canonical GLB duplicates, independent baked variants get new IDs."""
from pathlib import Path
import json,hashlib,struct,shutil,sys,collections
src=Path(sys.argv[1]); root=Path('.'); assets=root/'assets'
def load(p):return json.loads(p.read_text())
def signature(path):
    b=path.read_bytes(); n=struct.unpack_from('<I',b,12)[0]; j=json.loads(b[20:20+n])
    def clean(x):
        if isinstance(x,dict):return {k:clean(v) for k,v in x.items() if k not in ['name','generator']}
        if isinstance(x,list):return [clean(v) for v in x]
        return x
    return hashlib.sha256(json.dumps(clean(j),sort_keys=True).encode()+b[20+n:]).hexdigest()
catalog=load(root/'game-import/catalog-v1.4.json')
jobs=load(src/'theme-jobs.json')
byhash={}
themes={'classic':'青绿沙盘','hero':'英雄战纪','scroll':'千里江山'}
for m in catalog:
    m['themes']=[];m['usage']=[]
    byhash[signature(assets/(m['id']+'.glb'))]=m
    if m['id'].startswith('HERO'):
        m['themes']=list(themes)
        m['usage']=[dict(theme=t,context='主地图',source='game/mount.gd',entities=[dict(name=r['name'],source=r['source']) for r in m['references']]) for t in themes]
        # The hex theme uses the same generator, with leader role and side dye applied at runtime.
        for t in ['classic','scroll']:
            m['usage'].append(dict(theme=t,context='六角战场',source='game/mount.gd（主将/势力配色运行时生成）'))
        m['desc']+=' · 三种主地图主题共用骑马模型生成器。'
    elif m['id'].startswith('CITY'):
        m['desc']+=' · 原馆藏设计，尚未核实当前游戏引用。'
    else:
        m['desc']+=' · 旧版索引保留；当前主题以使用关系为准。'
counters={'MAP':100,'PASS':100,'PORT':1,'ENV':1,'HEX':1}
for key,j in jobs.items():
    path=src/'exported'/(key+'.glb')
    digest=signature(path)
    if digest not in byhash:
        prefix='MAP' if j['kind']=='landmark' and j['site_type']=='city' else 'PASS' if j['kind']=='landmark' and j['site_type']=='gate' else 'PORT' if j['kind']=='landmark' else 'HEX' if j.get('context')=='六角战场' else 'ENV'
        id=f'{prefix}-{counters[prefix]:03}';counters[prefix]+=1
        m=dict(id=id,name=j['name'],folder=j['folder'],version=1,desc='M5.18.1 游戏渲染器生成的静态高细节模型。',check='检查模型轮廓、配色与比例。',references=[],themes=[],usage=[])
        catalog.append(m);byhash[digest]=m;shutil.copyfile(path,assets/(id+'.glb'))
    m=byhash[digest]
    for t in j['themes']:
        if t not in m['themes']:m['themes'].append(t)
        usage=dict(theme=t,context=j.get('context','主地图'),source=key)
        if 'entityRefs' in j:usage['entities']=j['entityRefs']
        if 'level' in j:usage['level']=j['level']
        m['usage'].append(usage)
    if j['kind']=='craft' and j['variant']==11:
        for t in ['classic','scroll']:
            u=dict(theme=t,context='六角战场',source='game/hex/themes/landscape.gd · 战场村落')
            if u not in m['usage']:m['usage'].append(u)
for m in catalog:
    m['themes']=[t for t in themes if t in m['themes']]
    if not m['themes']:
        m['desc']+=' 当前没有已验证的主题使用关系。'
    elif not m['id'].startswith('HERO'):
        m['desc']=' / '.join(themes[t] for t in m['themes'])+' · 静态高细节模型；势力配色、LOD、场景光照由游戏运行时处理。'
    if m['id'].startswith(('MAP-1','PASS-1','PORT-','ENV-','HEX-')):
        # Unambiguous tabs for similarly named variants.
        m['name']+=' · '+('共用' if len(m['themes'])>1 else themes[m['themes'][0]])
# Validate no alias was repurposed.
assert len({m['id'] for m in catalog})==len(catalog)
assert len(byhash)==len(catalog)
(root/'catalog.json').write_text(json.dumps(catalog,ensure_ascii=False,indent=2))
print('total',len(catalog),'active',sum(bool(m['themes']) for m in catalog),'archive',sum(not m['themes'] for m in catalog),'new',len(catalog)-58)
print('themes',collections.Counter(t for m in catalog for t in m['themes']))
print('prefixes',collections.Counter(m['id'].split('-')[0] for m in catalog))
