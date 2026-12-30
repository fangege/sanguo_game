// name, season, seed price, days, yield, unit sale, repeat days, silhouette, colours
const crops189={},seed189={},fert189={humus:'堆肥',manure:'农家肥',ash:'草木灰'}
for(const [i,row] of [
 ['小白菜',0,8,4,2,9,0,'leaf',0x94cc44,0xe0f1a3],
 ['萝卜',0,10,5,2,12,0,'root',0x68a43d,0xdc3954],
 ['菠菜',0,12,5,3,9,0,'leaf',0x267342,0x65ac38],
 ['豌豆',0,20,7,3,10,4,'vine',0x53943c,0x99d535],
 ['草莓',0,40,8,3,16,4,'fruit',0x37794b,0xf33136],
 ['早稻',1,10,7,6,4,0,'rice',0x84af32,0xf3bd39],
 ['黄瓜',1,20,6,3,11,3,'vine',0x378244,0x228d46],
 ['茄子',1,25,7,3,13,4,'fruit',0x387846,0x692887],
 ['西瓜',1,45,12,1,110,0,'gourd',0x458f49,0x6cc346],
 ['辣椒',1,18,5,4,7,3,'fruit',0x43762b,0xf42c18],
 ['晚稻',2,15,9,9,4,0,'rice',0x739533,0xcc7d23],
 ['红薯',2,16,7,4,10,0,'root',0x548d37,0xb7474a],
 ['南瓜',2,30,10,1,80,0,'gourd',0x337b43,0xf98712],
 ['花生',2,15,7,5,7,0,'bean',0x539341,0xe3b162],
 ['大豆',2,12,6,4,7,0,'bean',0x6d9d34,0xf2cc60],
 ['冬白菜',3,8,7,2,10,0,'leaf',0x72a931,0xe6ed9d],
 ['白萝卜',3,10,8,2,13,0,'root',0x539b4e,0xfff6d5],
 ['大蒜',3,15,10,4,9,0,'allium',0x4e903f,0xffead9],
 ['细葱',3,10,6,3,7,4,'allium',0x308648,0xe2f1ae],
 ['油菜',3,12,9,3,10,0,'leaf',0x6e9a30,0xffd025]
].entries()){
 const [name,month,cost,days,qty,value,again,form,green,color]=row
 const k='crop'+i,seed=i===0?'seed':i===5?'grain':'sow'+i
 seed189[seed]=crops189[k]={i,k,seed,name,month,cost,days,qty,value,again,form,green,color,
  life:form==='rice'||form==='bean'?28:form==='leaf'?4:form==='root'||i===12?10:6,
  months:i===18||i===16?'30':String(month)}
}
const place189=j=>[928.035+2*Math.floor(j/12)+.436*(j%4),590.56+.576*(Math.floor(j%12/4)-1)]
const stages189=['播种','出芽','展叶','开花','成熟','枯萎']
const products189={roast189:[0xaa4527,'roast'],chips189:[0xe7a148,'chips'],pickle189:[0x759446,'jar'],tofu189:[0xfff1c4,'block'],milk189:[0xffeed3,'drink'],oil189:[0xf4ac25,'oil'],pepper189:[0xcb4122,'jar'],jam189:[0x941d48,'jar'],pumpRice189:[0xff9421,'soup'],pumpCake189:[0xfba832,'cake']}
