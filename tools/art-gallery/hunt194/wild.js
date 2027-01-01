 // Stable slot numbers live outside the original seasonal patch indices.
 // Coordinates and rarity are tied to the save; ordinary species turn with the day.
 const step194=12,first194=1000
 const relics194=[
  [88,144,'西北山口','关山铜铃','守关人听风辨路，铃舌上还刻着归字。'],
  [384,258,'麓北荒岭','青瓷执壶','壶底的窑记被山土填平了。'],
  [587,218,'捞刀河北野','渔人骨哨','一声短哨，是唤小船靠岸的信号。'],
  [785,130,'北岸荒坡','驿马铜牌','背面刻着驿卒走过的七处铺站。'],
  [862,223,'东北林地','猎户扳指','磨平的边缘留着弓弦的细痕。'],
  [1096,244,'东陲北山','山神小印','印面上的两头小鹿正隔涧相望。'],
  [219,401,'西山荒径','药农秤砣','秤砣里还夹着一叶晒干的药草。'],
  [484,466,'河西北坡','残墨砚','砚背的题名像是书院旧生。'],
  [658,440,'开福郊野','莲纹瓦当','莲瓣上留着旧寺檐下的烟灰。'],
  [797,471,'城东北野','漆耳杯','一缕朱漆沿着杯沿，弯得像流水。'],
  [906,359,'浏阳河北野','木梭','梭眼上绕着一根褪色的红丝。'],
  [1015,392,'东陲林道','行商算盘','最后一档珠子停在一个满数。'],
  [323,632,'西岭山道','刻星罗盘','盘上最亮的一颗是北辰。'],
  [420,616,'岳麓郊野','书院竹简','简上写着读万卷书，行万里路。'],
  [648,704,'城外田野','谷纹铜镜','镜背上，稻穗压弯了细细的茎。'],
  [726,683,'东郊旷野','石匠墨斗','墨线已经干透，手柄却油亮。'],
  [870,628,'竹溪郊野','竹溪路引','纸上从老宅出发的路，一直画到了岳麓。'],
  [1049,567,'东陲荒野','桐木小匣','匣底藏着一张旧日的渡船票。'],
  [164,882,'西南山口','虎纹带钩','带钩上有一道修补过的断痕。'],
  [409,775,'河西南岭','窑工试片','烧成的青釉像一汪春水。'],
  [610,878,'城南荒地','铁犁小样','一件巴掌大的农具，犁尖还很锋利。'],
  [721,800,'南郊山野','绣花针筒','竹筒两端刻着一对喜鹊。'],
  [912,865,'茶岭荒坡','采茶银簪','簪头是两片刚展开的嫩芽。'],
  [1057,993,'东南荒野','山河残卷','卷轴尽头，有人补上了来时的路。']
 ]
 const rare194=['zhi194','ginseng194','crystal194','pearl194']
 const wildKinds194=[
  ['shepherd','purslane','berry','fern','toon','springCap','ear'],
  ['wild','mulberry','bayberry','plum','peach','summerCap'],
  ['chestnut','haw','grape','pear','pineNut','persimmon','autumnCap'],
  ['branch','cone','fruit','wild','ear','winterCap']
 ]
 const count194=s=>relics194.reduce((n,_,i)=>n+Number(!!s.found194?.[i]),0)
 const minutes194=(s,k)=>Math.max(1,flora[k].minutes-Number(count194(s)>=3&&!flora[k].tool))
 function region194(x,z){return (z<355?0:z<530?1:z<710?2:3)*6+(x<350?0:x<533?1:x<685?2:x<826?3:x<980?4:5)}
 function chestSites194(dry){
  return relics194.map(([x,z],j)=>{
   for(let i=0;i<2000;i++){
    const r=Math.sqrt(i)*.78,p=[x+r*Math.cos(i*2.4),z+r*Math.sin(i*2.4)]
    if(region194(...p)===j&&dry(...p)&&terrain?.track?.(...p)==null&&wildPlace(p)===relics194[j][2])return p
   }
   return null
  })
 }
 function wild194(s,out,dry){
  const grid=new Map(),fixed={day:1,seed174:s.seed174},seasonNow=season(s.day)
  const sites=chestSites194(dry),wet=(x,z)=>!!terrain?.afloat(x,z)
  function cell(i,b){
   const j=first194+i*128+b
   if(grid.has(j))return grid.get(j)
   const result=[]
   grid.set(j,result)
   const rng=salt=>roll(fixed,'wild194',j,salt)
   for(let t=0;t<10;t++){
    const x=(i+.13+.74*rng(2*t))*step194,z=(b+.13+.74*rng(2*t+1))*step194,p=[x,z]
    if(x<3||z<3||x>1149||z>1077||insideCity178(x,z)||Math.hypot(x-923,z-587)<17||
       terrain?.track?.(x,z)!=null||!wildPlace(p)||!dry(x,z))continue
    if(out.all.some(a=>dist(a.p,p)<2.3)||sites.some(q=>q&&dist(p,q)<3))continue
    const bank=[[-3,0],[3,0],[0,-3],[0,3]].some(([u,v])=>wet(x+u,z+v))
    const hill=(terrain?.base?.(x,z)||0)>.55
    const woods=hill||terrain?.trees194?.(x,z)
    const far=!Object.values(spots).some(([,a,c])=>(a-x)**2+(c-z)**2<48**2)
    const road=[[0,6],[0,-6],[6,0],[-6,0],[0,3],[0,-3],[3,0],[-3,0]].some(([u,v])=>terrain?.track?.(x+u,z+v)!=null)
    const rare=rng(60)<(far&&!road?(hill?.105:.071):.009)
    const bankList=[['clam'],['clam','caltrop','pod'],['clam','lotus'],['clam','reed']]
    let pool=bank?bankList[seasonNow]:wildKinds194[seasonNow]
    if(!bank&&woods&&rainAfter(s.day)&&rng(62)<.54)pool=[['springCap','summerCap','autumnCap','winterCap'][seasonNow]]
    else if(!bank&&woods&&rng(63)<.25)pool=[['shoot','teaLeaf','fern'],['honey','bayberry','summerCap'],['yam','pineNut','chestnut'],['winterShoot','yam','cone']][seasonNow]
    if(rare)pool=bank?['pearl194']:hill?['crystal194','ginseng194','zhi194']:woods?['zhi194','ginseng194']:['ginseng194']
    const k=pool[Math.floor(pool.length*(rare?rng(64):roll(s,'kind194',j,60)))]
    result.push({k,p,j,rare})
    break
   }
   return result
  }
  out.sites=sites
  out.window194=(p,r)=>{
   const list=[]
   for(let i=Math.max(0,Math.floor((p[0]-r)/step194));i<=Math.min(95,Math.floor((p[0]+r)/step194));i++)
    for(let b=Math.max(0,Math.floor((p[1]-r)/step194));b<=Math.min(89,Math.floor((p[1]+r)/step194));b++)
     for(const a of cell(i,b))if(dist(a.p,p)<=r)list.push(a)
   sites.forEach((q,j)=>{if(q&&dist(p,q)<=r)list.push({k:'cache194',j,p:q,rare:true})})
   return list
  }
  return out
 }
