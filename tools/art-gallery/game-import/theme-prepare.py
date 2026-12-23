"""Build finite high-detail asset jobs from M5.18.1 built-in renderers."""
import json,sys
from pathlib import Path
src=Path(sys.argv[1]); data=lambda n:json.loads((src/'data'/f'{n}.json').read_text())
jobs={}; campaign=data('campaign'); world=data('world'); eras=data('eras')
themes=['classic','hero','scroll']; names={'classic':'青绿沙盘','hero':'英雄战纪','scroll':'千里江山'}
def add(key,kind,name,folder,theme,**kwargs):
    jobs[key]=dict(kind=kind,name=name,folder=folder,themes=theme if isinstance(theme,list) else [theme],**kwargs)
sites=world['sites']; capitals={x['capital'] for x in campaign['starts'].values()}
for era in eras['eras'].values():
    for f in era['forces'].values():
        if 'capital' in f:capitals.add(f['capital'])
for theme in themes:
    for level in range(1,6):
        for capital in [False,True]:
            for special in [False,True] if capital and level>=4 else [False]:
                region='cd' if special else 'north'
                refs=[dict(name=s['name'],source=s['id'],level=level) for s in sites if s['type']=='city' and campaign['levels'].get(s['id'],2)==level and (s['id'] in {x['capital'] for x in campaign['starts'].values()})==capital and (not capital or level<4 or (s['id'] in ('cd','jy','n8'))==special)]
                add(f'{theme}-city-{level}-{int(capital)}-{int(special)}','landmark',f'{level}级'+('都城' if capital else '城郭')+('（专属庭院）' if special else ''),'地图城市/等级城郭',theme,level=level,capital=capital,region=region,site_type='city',entityRefs=refs)
    for kind,title,folder in [('gate','关隘','地图关隘'),('port','港口','地图港口')]:
        add(f'{theme}-{kind}','landmark',title,'地图'+title+'/'+names[theme],theme,level=2,capital=False,region='north',site_type=kind,entityRefs=[dict(name=s['name'],source=s['id']) for s in sites if s['type']==kind])
for i,title in enumerate(['阔叶林','深绿阔叶林','秋色阔叶林','雪松','针叶树','棕榈','山岩','野花','芦苇','灌木','村落甲','村落乙','村落丙']):
    add(f'jade-{i}','craft',title,'地图环境/青绿沙盘','classic',variant=i)
for i,title in enumerate(['阔叶树甲','阔叶树乙','秋树','松树','松树变体','垂柳','岸边芦苇','岸边石','野花']):
    if i!=4:add(f'scroll-{i}','garden',title,'地图环境/千里江山','scroll',variant=i)
for i in range(10,13):add(f'scroll-{i}','craft',f'村落{chr(65+i-10)}','地图环境/共用村落','scroll',variant=i)
for i in range(4):add(f'scroll-peak-{i}','peak',f'山峰变体 {i+1}','地图环境/千里江山','scroll',variant=i)
for i,title in enumerate(['阔叶树','针叶树']):
    add(f'hero-tree-{i}','hero_tree',title,'地图环境/英雄战纪','hero',variant=i)
add('hero-rock','hero_rock','岩石','地图环境/英雄战纪','hero')
for name,title in [('grain','田地谷物'),('reed','芦苇'),('flowers','野花'),('tuft','草丛'),('scree','碎石'),('palm','棕榈')]:
    add('field-'+name,'field',title,'地图环境/通用植被',['classic','hero'] if name=='reed' else ['hero'],variant=name)
for theme,tag in [('classic','青绿沙盘'),('scroll','千里江山')]:
    for i in range(4):add(f'hex-{theme}-tree-{i}','hex_tree',f'战场树林 {i+1}','六角战场/环境',theme,variant=i,context='六角战场')
    add(f'hex-{theme}-ridge','hex_ridge','战场山地','六角战场/环境',theme,context='六角战场')
for kind,title in [('fort','城池'),('camp','军营'),('debris','城防废墟'),('engine','投石车')]:
    add('hex-'+kind,'hex_'+kind,title,'六角战场/建筑与器械',['classic','scroll'],context='六角战场')
for i,title in enumerate(['民兵','刀盾兵','长枪兵','弓兵','轻骑兵','重骑兵']):
    add(f'hex-unit-{i}','hex_unit',title,'六角战场/兵种',['classic','scroll'],variant=i,context='六角战场')
for kind,title in [('market','集市'),('iron','铁矿场'),('wood','伐木场'),('horses','养马场'),('rice','水稻田'),('wheat','麦田')]:
    add('resource-'+kind,'produce',title,'地图环境/资源设施',['classic','scroll'],variant=kind)
    add('resource-hero-'+kind,'produce',title,'地图环境/资源设施','hero',variant=kind)
for i,title in enumerate(['石桥','浮桥','普通木桥']):
    add(f'hex-bridge-{i}','hex_bridge',title,'六角战场/建筑与器械',['classic','scroll'],variant=i,context='六角战场')
for level,size in [(2,3),(4,5),(5,7)]:
    for i in range(size):
        add(f'hex-district-{level}-{i}','hex_district',f'{level}级城防区块 · '+('主城' if i==0 else f'城区{i}'),'六角战场/城防区块',['classic','scroll'],variant=i,level=level,size=size,context='六角战场')
for i,title in enumerate(['浅色帆船','红色帆船']):
    add(f'ship-{i}','ship',title,'地图环境/船只',themes,variant=i)
(src/'theme-jobs.json').write_text(json.dumps(jobs,ensure_ascii=False,indent=2))
print('jobs',len(jobs))
