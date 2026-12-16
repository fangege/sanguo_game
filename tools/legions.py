import json
from pathlib import Path
read=lambda name:json.loads(Path('data/'+name+'.json').read_text())
sites=read('cities')
profiles=read('growth')['profiles']
rules=read('city_rules')
names=['民兵','盾兵','枪兵','弓箭兵','轻骑兵','重骑兵','投石兵']
for n,extra,food,pay,drill,power in zip(names,[0,250,170,220,600,950,1100],[18,26,23,22,36,45,42],[8,15,14,15,22,29,28],[1,2,2,2,3,4,4],[.72,1.12,1,1.04,1.13,1.37,1.2]):
 rules['units'][n]=dict(extra=extra,food=food,pay=pay,drill=drill,power=power)
Path('data/city_rules.json').write_text(json.dumps(rules,ensure_ascii=False,indent=2)+'\n')
cities={}
for k,c in sites.items():
 r=c['region']; n=c['name']
 iron=0 if r=='南中' or n in ['临海','桂林','苍梧','建安','零陵','会稽','南海'] else 2 if r in ['关中','中原','河北'] or n in ['成都','建业','襄阳','武威','晋阳'] else 1
 horse=3 if r in ['西凉','辽东','幽州'] else 2 if r in ['关中','河北'] else 1 if r in ['中原','淮南'] or n in ['汉中','襄阳'] else 0
 cap=[10000,4000,4500,5500,0,0,1500]
 if horse==3:cap=[10000,2000,2500,2500,7500,4000,500]
 elif horse==2:cap=[10000,4500,4000,3500,4000,2500,2000]
 elif horse==1:cap=[10000,5000,5000,5000,1500,500,3000 if iron==2 else 1000]
 if not iron:cap=[10000,0,0,6000,0,0,0]
 cities[k]=dict(name=n,iron=iron,horses=horse,limits=cap)
heroes={}
for n,v in profiles.items():
 sk=v['skill']
 tier={'骁勇':[100,62,75,30,40,25,0],'统御':[100,75,65,55,25,15,25],'筹谋':[100,38,38,72,0,0,55],'治政':[100,0,0,40,0,0,0]}[sk][:]
 if v['base'][0]<70:tier[4:6]=[0,0]
 if n in ['马超','马岱','公孙瓒','吕布','庞德','张辽','夏侯渊']:tier=[100,38,45,35,100,80,0]
 if n=='赵云':tier=[100,40,70,38,80,60,0]
 if n=='关羽':tier=[100,70,65,30,55,65,0]
 if n=='张飞':tier=[100,65,80,15,35,35,0]
 if n=='黄忠':tier=[100,42,40,100,25,15,0]
 if n in ['曹操','周瑜','诸葛亮','司马懿','陆逊']:tier=[100,58,53,75,30 if n=='曹操' else 0,20 if n=='曹操' else 0,60]
 if sk not in ['统御','筹谋'] and n not in ['曹操','周瑜','诸葛亮','司马懿','陆逊']:tier[6]=0
 heroes[n]=tier
Path('data/legions.json').write_text(json.dumps(dict(branches=names,cities=cities,officers=heroes),ensure_ascii=False,indent=1)+'\n')
