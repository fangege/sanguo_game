// 竹溪归乡 P1 · one clock, one inventory and one settlement per action
export function Winter(){
 const items={rice:['大米',8,6],wood:['灶柴',1,8,6],veg:['冬菜',8,3,2,7],rock:['石料',1,0,8],fruit:['冬果',3,0,4,3],wild:['野菜',8,0,0,3],fish:['鲜鱼',3,0,16,2],egg:['鸡蛋',8,7,6,7],seed:['春菜种',12,8],grain:['早稻种',12,10],log:['木料',1,10,7],rot:['堆肥料',12],free:['拾来的柴',1],letter:['代笔米',8]}
 const tools={hoe:['旧锄',96],pail:['田桶',80],saw:['木锯',30]}
 const tasks=[['劈柴入棚',240,32,54],['西院补墙',300,40,70],['重算短工钱',240,18,70],['替佃户写收据',180,15,70],['雨棚下抄单',60,5,22],['搬货',180,25,42],['点仓',180,18,46],['理草席',150,15,36]]
 const nodes={wood:[6,15,6,1],rock:[4,20,7,1],fruit:[2,15,4,3],wild:[2,10,2,2],log:[2,30,8,2],fish:[1,35,6,1]}
 const spots={home:['竹溪老宅',923,587,0],wood:['西坡枯木',910,580,15],rock:['塘后乱石',922,575,20],fruit:['向阳果林',936,581,25],wild:['路边野菜',914,591,10],fish:['芦苇塘',926,578,15],log:['山坳倒木',908,586,20],field:['三亩荒田',930,590,10],road:['新桥路口',860,564.8,50],town:['东屯渡集',837,556,120],manor:['沈家田庄',843,551,125],inn:['东埠客店',840,560,125],city:['太平街',565.85,581.36,300]}
 Object.assign(spots,{
  office:['巡抚署',582,540.5,321],school:['岳麓书院',457,625,395],peak:['麓山寺',438.45,623,425],
  temple:['开福寺',586,456.6,366],tomb:['马王堆',752,505.7,193],dock:['湘江货栈',553.9,570.4,315],
  east:['文津渡',554,630,333],west:['道岸渡',510,630,350],pier:['东屯渡西埠',819,556,142],port:['浏阳河东埠',833,556,126]
 })
 const time=t=>[Math.floor(t/60)%24,Math.floor(t%60)].map(n=>String(n).padStart(2,'0')).join(':'),count=(b,k)=>b.reduce((a,x)=>a+(x.k===k?x.n:0),0),slots=b=>b.reduce((a,x)=>a+Math.ceil(x.n/items[x.k][1]),0)
 function check(ok,msg){if(!ok)throw Error(msg)}
 function give(b,k,n,exp=0){if(!n)return;let r=b.find(v=>v.k===k&&v.exp===exp);if(r)r.n+=n;else b.push({k,n,exp});b.sort((a,b)=>(a.exp||999)-(b.exp||999))}
 function take(b,k,n,to,index=null){
  const rows=index===null?[...b]:[b[index]]
  check(n>0&&(index===null?n<=count(b,k):rows[0]?.k===k&&rows[0].n>=n),'数量不够，先去备货')
  for(const r of rows)if(r.k===k&&n){let m=Math.min(n,r.n);r.n-=m;n-=m;if(to)give(to,k,m,r.exp);if(!r.n)b.splice(b.indexOf(r),1)}}
 const rice=s=>count(s.store,'rice')+count(s.store,'letter'),wood=s=>count(s.store,'wood')+count(s.store,'free')
 function use(s,k,n){let alt=k==='rice'?'letter':'free',a=Math.min(count(s.store,alt),n);if(a)take(s.store,alt,a);if(n>a)take(s.store,k,n-a)}
 function cook(s,force=false){
  if(!s.met||s.end||(!force&&s.t>=1260)||s.ready>s.t)return
  let who=['mom','me'].filter(k=>!s[k]&&(k==='mom'||s.forMe&&!s.ate))
  if(!who.length||!rice(s)||!wood(s))return
  let por=who.length===2&&rice(s)===1&&count(s.store,'wild')>=2
  if(rice(s)===1&&!por)who=who.slice(0,1)
  let n=who.length,dish='白米饭',add=0,mins=30
  if(por){take(s.store,'wild',2);dish='野菜稀粥';add=-10;mins=25}
  else if(s.recipe==='fish'&&count(s.store,'fish')&&count(s.store,'veg')){take(s.store,'fish',1);take(s.store,'veg',1);dish='鱼汤饭';add=10;mins=40}
  else if(s.recipe==='egg'&&count(s.store,'egg')>=n&&count(s.store,'veg')){take(s.store,'egg',n);take(s.store,'veg',1);dish='鸡蛋饭';add=8}
  else if(s.recipe==='veg'&&count(s.store,'veg')>=n){take(s.store,'veg',n);dish='青菜饭';add=5}
  use(s,'rice',por?1:n);use(s,'wood',1);s.ready=s.t+mins;s.pot++
  for(let k of who)s[k]={dish,add,at:s.ready,pot:s.pot,place:'桌上'}
  s.log.unshift('冬'+(14+s.day)+'  '+time(s.t)+'  '+(force?'你':'娘')+'煮了'+dish+' × '+n)
 }
 function advice(s){
  if(!s.hints||!s.forMe||s.t>=720)return ''
  let [why,say]=!s.me||!s.mom?(!rice(s)&&!wood(s)?['both','米和柴都见底了。先去门前拾捆柴，再替街坊写封信吧。']:!wood(s)?['fuel','米淘好了。去屋后抱捆柴来，我这就生火。']:['food','米缸空了，去东埠买些米吧。']):rice(s)<2?['low','今日够吃。明儿的米，还得劳你往镇上跑一趟。']:!wood(s)?['lowfuel','灶下只剩灰了，今儿记得留捆柴。']:s.bag.some(r=>r.exp===s.day)?['expire','包里的鲜货搁不住，今天顺路卖了吧。']:s.day>=11&&!count(s.store,'seed')&&!count(s.bag,'seed')?['seed','天要暖了，去东埠捎些菜种回来吧。']:['','']
  if(!why||s.day-(s.said[why]||-10)<3)return ''
  s.said[why]=s.day;return say
 }
 const energy=s=>Math.max(0,s.power-(!s.ate&&s.t>=840?15:0))
 function events(s){if(s.mom&&s.mom.at<=s.t&&s.t>=660)s.mom.place='吃过';if(s.ate&&s.mom?.place==='吃过')s.both=true}
 function spend(s,n){check(n>=0&&s.t+n<=1560,'太晚了，先休息到明早');s.t+=n;events(s)}
 function work(s,n,ep,force){check(energy(s)>=ep||force&&!s.over,'精力不够，可吃饭或休息');if(energy(s)<ep)s.over=true;s.power=Math.max(0,s.power-ep);spend(s,n)}
 function dawn(s,bed,long){
  const home=bed==='home'||bed==='awake',sleep=(bed==='none'||bed==='awake')?0:Math.max(0,1800-s.t,long?420:0),wake=(bed==='none'||bed==='awake')?360:s.t+sleep-1440
  let loss=(sleep>=420?0:sleep>=300?15:sleep>=180?35:sleep?50:60)+(s.ate?s.thin?10:0:25)+(s.over?10:0)
  s.t=1560;events(s);s.days.push({day:s.day,cash:s.cash,food:s.ate,mom:s.mom?.place==='吃过',energy:Math.max(25,100-loss),rice:rice(s),wood:wood(s)})
  s.momTired=s.mom?.place!=='吃过';s.rested||=home&&sleep>0
  s.day++;s.power=Math.max(25,100-loss);s.t=360;s.forMe=home;s.over=s.ate=s.thin=false;s.job=-1;s.mom=s.me=null;s.ready=0;s.advice='';s.travelled=0
  for(let bag of [s.store,s.bag,s.locker])for(let row of [...bag])if(row.exp&&row.exp<s.day){bag.splice(bag.indexOf(row),1);give(bag,'rot',row.n)}
  if(s.day>14){s.end=true;return}
  if(s.settle===s.day)s.log.unshift('账房捎信，周婶的半日工钱已补齐。')
  cook(s);s.t=wake;events(s);s.advice=sleep?advice(s):''
 }
 function fresh(hard=false){return {rev:159,day:1,t:780,cash:30,power:100,life:100,forMe:true,bag:[],locker:[],store:[{k:'rice',n:4,exp:0},{k:'veg',n:4,exp:7},{k:'wood',n:2,exp:0}],cap:10,size:24,tool:{},pos:spots.home.slice(1,3),job:-1,done:{},log:[],days:[],took:{},pot:0,recipe:'rice',hints:true,said:{},plants:[4,4,4],hard,lock:true,walk:0,ready:0,story:{},visits:{home:true}}}
 function left(s,k){return nodes[k][0]-(s.took[k]||[]).filter(d=>d>s.day).length}
 const dist=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]),xy=id=>spots[id].slice(1,3)
 function nearest(s){return Object.keys(spots).sort((a,b)=>dist(s.pos,xy(a))-dist(s.pos,xy(b)))[0]}
 function near(s,id){return dist(s.pos,xy(id))<({home:4.7,town:3.3,city:8,manor:3.4,inn:3}[id]||2.6)}
 function trip(s,id){
  let a=nearest(s),len=dist(s.pos,xy(id)),m=near(s,a)?Math.abs(spots[a][3]-spots[id][3]):0
  if(near(s,a)&&a!==id&&spots[a][3]<50&&spots[id][3]<50)m=a==='home'||id==='home'?m:Math.max(10,Math.round(len*.8))
  else if(!m)m=Math.round(len*1.14)
  if([a,id].every(k=>['town','inn','manor'].includes(k)))m=5
  return [Math.max(1,m),len<3?0:len>150?10:len>45?6:len>23?3:len>7?2:1]
 }
 function zone(x){return x<533?0:x<826?1:2}
 function fare(s,k){return 4*Math.abs(zone(s.pos[0])-zone(xy(k)[0]))}
 function price(s,k){return Math.floor((items[k][3]||0)*(s.hard&&['wood','rock','fruit'].includes(k)?.8:1))}
 const qlist=[['推门','回老宅与母亲相见',s=>s.met],['两只碗','在家吃团圆饭',s=>s.both],['一夜安睡','在家睡下，次晨查看米缸',s=>s.rested&&s.looked],['山里有物','采集两类山货',s=>Object.keys(s.took).length>=2],['东埠开市','卖出山货，买回米或菜',s=>s.bought&&s.sold],['手上有活','完成一份沈家差事',s=>Object.keys(s.done).length],['半页旧契','看家中旧账，去沈家查契',s=>s.deed],['有种可下','备齐锄、桶和至少三份菜种',s=>s.tool.hoe&&s.tool.pail&&count(s.store,'seed')+count(s.bag,'seed')>=3]]
 function mark(s){qlist.forEach(([,_,f],i)=>{if(f(s))(s.goals??={})[i]=true})}
 function act(state,op,k,n=1,force=false,batch=null){
  const s=structuredClone(state);check(!s.end,'已到立春');check(Number.isInteger(n)&&n>0&&n<1000,'无效数量')
  s.story??={};s.visits??={home:true};let h=s.story;let msg='',start=s.cash,home=near(s,'home'),city=near(s,'city'),shop=near(s,'town')||city,inn=city||near(s,'inn'),here=id=>check(near(s,id),'请先到'+spots[id][0]),pay=a=>{check(s.cash>=a,'钱不够，试试领活或卖山货');s.cash-=a}
  function receive(b,k,n){give(b,k,n,items[k][4]?s.day+items[k][4]-1:0)}
  function eat(){check(!s.ate,'今天已经吃过了');s.ate=true}
  if(['meet','chest','porcelain','ink','talk','take','put','unload','cook','recipe','rescue','debt','repair','extend','jar','help','box'].includes(op))here('home')
  if(['buy','sell','basket','gear','bulk'].includes(op)){check(shop,'请先到东屯渡集或太平街');check(s.t>=480&&s.t<1080,'铺子每日 08:00 至 18:00 营业')}
  switch(op){
  case 'meet':if(k==='veg')s.recipe='veg';s.met=true;cook(s);msg='娘把米淘好了。饭熟后，一起坐下吧。';break
  case 'jar':s.looked=!!s.rested;msg='家有米 '+rice(s)+' 份，柴 '+wood(s)+' 捆';break
  case 'ink':s.ink=true;msg='父亲留下的砚台，收在书箱里了。';break
  case 'chest':s.read=true;msg='旧账里夹着半页田契。落款是东屯渡沈家。';break
  case 'talk':check(s.chat!==s.day,'娘正忙着，明天再聊吧');spend(s,20);s.chat=s.day;msg=h.incense===s.day?'「你还惦记着娘。等开春，我们一道去看荷塘。」':['你爹以前总留一捆干柴，雨天也不愁。','你在外头念书那年，院里这树结了好些果子。','沈家的账房，和你爹一块儿念过书。','米缸见底前就得动身，别等天黑了再赶路。'][s.day%4];break
  case 'recipe':check(['rice','veg','egg','fish'].includes(k),'菜谱有误');s.recipe=k;msg='下一锅按这张食单。缺配菜时照常煮白饭。';break
  case 'cook':s.forMe=true;cook(s,true);check(s.me||s.ate,'等上一锅熟，或补齐米柴再添饭');msg='灶火已看过';break
  case 'box':case 'eat':{
   let r=s.me;check(r&&r.place!=='吃过','没有可用的饭');check(home||r.place==='饭盒','饭还在家里');if(s.t<r.at)spend(s,r.at-s.t)
   if(op==='box'){r.place='饭盒';msg='已装好，路上打开布包就能吃。';break}
   eat();r.place='吃过';s.thin=r.add<0;s.power=Math.min(100,s.power+Math.max(0,r.add));events(s);msg=!state.both&&s.both?'你把娘拨来的饭分回去一半。她笑着给你披上旧棉袄。':'吃过了 · '+r.dish;break}
  case 'stash':here('city');take(s.bag,k,n,s.locker,batch);check(slots(s.locker)<=24,'寄仓已满');break
  case 'retrieve':here('city');take(s.locker,k,n,s.bag,batch);break
  case 'take':take(s.store,k,n,s.bag,batch);break
  case 'put':take(s.bag,k,n,s.store,batch);cook(s);break
  case 'unload':for(let x of [...new Set(s.bag.map(r=>r.k))])if(k==='rice'?['rice','letter'].includes(x):k==='all'||['rice','wood','free','letter','veg','egg','seed','grain'].includes(x))take(s.bag,x,count(s.bag,x),s.store);cook(s);msg='收进家仓了';break
  case 'tag':here('home');check(count(s.store,k)>0,'仓里已没有这批货');s.tag=s.tag===k?null:k;break
  case 'loadtag':here('home');check(s.tag&&count(s.store,s.tag),'这批货已用尽');take(s.store,s.tag,count(s.store,s.tag),s.bag);s.tag=null;msg='已把备好的货装包';break
  case 'plan':here('field');check(s.goals?.[7]&&[0,1,2].includes(+k)&&n<=12,'先备好春耕用具和菜种');s.plan=[+k,n];msg='开春先种'+['东畦','南畦','北畦'][k]+n+'格。预排不消耗种子。';break
  case 'lock':check(shop||home,'请先到家或铺子');s.lock=!s.lock;break
  case 'extend':check(s.size<96,'已扩满');if(s.size===24){pay(120);take(s.store,'log',6);s.size=48}else{pay(360);take(s.store,'log',12);take(s.store,'rock',6);s.size=96}break
  case 'repair':check(!s.roof,'屋顶已经补好');take(s.store,'log',2);take(s.store,'rock',1);work(s,60,10,force);s.roof=true;msg='漏雨的瓦缝补好了';break
  case 'rescue':
   check(s[k]!==s.day,'今天已做过');if(k==='twig'){check(!wood(s),'还有柴，留给别人吧');give(s.store,'free',1)}
   else if(k==='scribe'){check(rice(s)<2,'米缸还有存粮');spend(s,60);give(s.store,'letter',1)}
   else {check(k==='borrow'&&!s.owe&&(!s.me||!s.mom),'上次借饭的人情还没还，或今天已有饭');s.owe=true;for(let p of ['me','mom'])if(!s[p]&&!(p==='me'&&s.ate))s[p]={dish:'邻家饭',at:s.t,place:'桌上',add:0}}
   s[k]=s.day;if(k!=='borrow'&&!(rice(s)===1&&s.forMe&&!s.mom&&!count(s.store,'wild')))cook(s);msg='街坊的人情记在心里';break
  case 'debt':check(s.owe,'不欠工');work(s,240,12,force);s.owe=false;msg='半日帮工，还清人情';break
  case 'clear':here('field');check(s.plants[k]>0,'已清好');work(s,15,h.learn?2:4,force);s.plants[k]--;msg='这亩田还剩 '+s.plants[k]+' 处杂草，来春再翻土';break
  case 'gather':{
   here(k);const [,mins,ep,amt]=nodes[k];check(left(s,k)>=n,'这一处要歇一歇');if(k==='log')check(s.tool.saw,'到镇上买一把木锯')
   work(s,n*mins,n*ep,force);receive(s.bag,k,n*amt);(s.took[k]??=[]).push(...Array(n).fill(s.day+(k==='fish'?1:2)));msg=items[k][0]+' +'+(n*amt);break}
  case 'water':here('home');check(h.water!==s.day,'今日已打水');spend(s,10);s.power=Math.min(100,s.power+4);h.water=s.day;msg='井水洗面，精神一振';break
  case 'pledge':{
   const [place,mins,ep,fee]=({incense:['temple',15,0,0],porridge:['temple',40,5,12],copy:['school',80,9,22],learn:['school',45,4,0],herb:['peak',35,7,0],spring:['peak',15,0,0],file:['office',30,4,0],write:['office',50,5,18],ghost:['tomb',15,0,0],song:['dock',20,0,0],returnSong:['tomb',15,0,0],tea:['home',10,0,0],parcel:['town',10,0,16],roadwork:['road',25,6,9]})[k]||[]
   check(place,'找不到这桩事');here(place)
   check(h[k]!==s.day,'今天已经做过了')
   if(['ghost','song','returnSong','learn','file','parcel'].includes(k))check(!h[k],'这桩事情已办妥')
   if(['copy','porridge','write'].includes(k))check(s.job<0&&s.t>=420&&s.t<960,'每日只领一份长工，七时至十六时前接')
   if(k==='porridge'){check(h.incense,'先到大雄宝殿进香');take(s.bag,'rice',1);if(!s.ate)eat();msg='帮斋堂施粥，师父留下一碗热粥。'}
   if(k==='incense'){h.bless=true;msg='为娘点一炷香。今日回家可陪她说起寺中见闻。'}
   if(k==='copy'){msg='校抄一页书，先生认出了你。'}
   if(k==='learn'){check(h.copy,'先去讲堂校抄一页书');msg='读完《农桑札记》，从此清草每处节省 2 点精力。'}
   if(k==='herb'){h.herbs=(h.herbs||0)+1;msg='在松下采得一束山草，回家可以煮茶。'}
   if(k==='tea'){check(h.herbs>0,'先到麓山寺六朝松下采一束山草');h.herbs--;s.power=Math.min(100,s.power+15);msg='陪娘饮一盏山茶，恢复至多 15 点精力。'}
   if(k==='spring'){s.power=Math.min(100,s.power+12);msg='白鹤泉边歇脚，恢复至多 12 点精力。'}
   if(k==='file'){check(s.read,'先看父亲书桌上的旧账');s.deed=true;msg='案卷上留着旧田的四至，原来是沈家西田。'}
   if(k==='write'){check(s.deed,'先查田契，书吏才肯托付案卷');msg='为邻里代写呈文，书吏照例付了润笔。'}
   if(k==='ghost')msg='辛追托你去湘江货栈听一回船歌。'
   if(k==='song'){check(h.ghost,'先听辛追的托付');msg='你记住了船夫唱的词，回马王堆告诉辛追。'}
   if(k==='returnSong'){check(h.song,'去湘江货栈听过船歌再回话');msg='辛追终于等到了归舟的消息，赠你一片漆绘书签。';h.bookmark=true}
   if(k==='roadwork'){check(!h.post,'粮车已扶正，记得把信送到米行');h.post=true;msg='帮车夫扶起粮车，他托你将书信捎到东屯渡米行。'}
   if(k==='parcel'){check(s.t>=480&&s.t<1080,'米行还没开门');check(h.post,'到新桥路口问问车夫');msg='信交到掌柜手里，收下车夫的谢礼。'}
   if(['copy','porridge','write'].includes(k))s.job=8
   work(s,mins,ep,force);h[k]=s.day;s.cash+=fee;break}
  case 'ride':case 'go':{
   check(spots[k]&&(op==='ride'||s.visits[k]),'初访请先沿路走一趟')
   if(op==='ride'){check(near(s,'town')||near(s,'city')||near(s,'manor')||near(s,'inn')||near(s,'dock'),'请到集镇车行乘车');check(['town','city','temple','office','school','peak','tomb','dock','home'].includes(k),'这条路没有客车');check(s.t>=360&&s.t<=1020,'卯时发车，十七时收车');pay(8)}
   
   let [dt,de]=trip(s,k);let crossing=fare(s,k)
   if(crossing){check(s.t>=360&&s.t+((s.pos[0]<826)?150:Math.max(0,dt-180))<=1050,'末班渡船已过，明早再走');pay(crossing)}
   if(['city','office'].includes(k))check(s.t+dt<1140,'预计抵达时城门已关')
   spend(s,dt);s.power=Math.max(0,s.power-de);s.pos=xy(k);s.visits[k]=true;msg='抵达'+spots[k][0]+' · '+dt+' 分钟';break}
  case 'sell':case 'bulk':{
   let amt=0;for(let item of op==='bulk'?['wood','rock','fruit','fish','log']:[k]){
    let a=op==='bulk'?count(s.bag,item):n;if(!a)continue
    let safe=s.lock&&['rice','wood','veg'].includes(item)?Math.max(0,(item==='wood'?2:4)-count(s.store,item)):0
    if(op==='bulk')a=Math.max(0,a-safe);else check(a<=count(s.bag,item)-safe,'已留两天口粮和柴，可在铺子解除保护')
    if(!a)continue;check(price(s,item)>0,'掌柜不收这件东西');take(s.bag,item,a);amt+=price(s,item)*a;if(item==='rock')s.stone=true
   }check(amt,'没有可售山货，或已保护家用份额');s.cash+=amt;s.sold=true;msg='售出山货';break}
  case 'basket':case 'buy':{
   let list=op==='basket'?(k==='rice'?['rice']:['rice','veg']):[k]
   for(let id of list){let a=n*(op==='basket'?2:1);check(items[id][2],'此物不卖');pay(a*items[id][2]);receive(s.bag,id,a);if(['rice','veg'].includes(id))s.bought=true}msg='货在布包里，回家记得入仓';break}
  case 'gear':check(!s.tool[k],'已有此物');pay(tools[k][1]);s.tool[k]=true;msg='买下'+tools[k][0];break
  case 'tailor':here('city');check(s.t>=480&&s.t<1080,'布庄打烊了');check(s.cap<32&&!s.tailor,'已有订单或已扩满');pay(({10:180,16:520,24:1100})[s.cap]);if(s.cap===10)s.cap=16;else s.tailor=(s.day-1)*1440+s.t+360;break
  case 'claim':here('city');check(s.tailor&&s.tailor<=(s.day-1)*1440+s.t,'尚未做好');s.cap+=8;s.tailor=0;break
  case 'deed':here('manor');check(s.read,'先看家里父亲的旧账');s.deed=true;msg='父亲当年卖掉的水田，正是沈家西田。';break
  case 'job':{
   here('manor');k=+k;let [name,mins,ep,wage]=tasks[k]
   check(s.job<0,'今天的工钱已经领过了');check(s.t>=480&&s.t<(k===4?960:660),'错过开工时辰。轻差可在 16 时前接')
   if([1,2,3].includes(k))check(!s.done[k],'这份差事已交割')
   if(k===1)check(s.stone,'先把石料卖给掌柜')
   if(k===2)check(s.done[1]<s.day||s.day>=7,'补墙次日，或归家第七日可来')
   if(k===3)check(s.done[2]&&s.day>=s.done[2]+4,'核账后隔三日再来')
   if(k>4)check(k===5+Math.floor((s.day-1)/5)%3,'今日没有这份工')
   work(s,mins,ep,force);s.job=k;s.done[k]=s.day;if(k===2){s.choice=n;if(n===2)s.settle=s.day+1}
   if(s.hard&&s.day===4)wage=0;s.cash+=wage;msg=name+(wage?' · 已交工':' · 东家未付工钱');break}
  case 'meal':check(inn||shop,'附近没有饭铺');eat();pay(12);msg='吃了碗热饭';break
  case 'kitchen':check(inn,'去客店借灶');eat();if(!s.stay)pay(3);take(s.bag,'rice',1);take(s.bag,'wood',1);spend(s,30);break
  case 'neighbor':check(!s.owe&&!s.mom,'娘已有饭或人情未还');s.owe=true;s.mom={dish:'邻里饭',place:'在路上',at:s.t,add:0};break
  case 'send':check(inn&&s.t<=720&&!s.mom,'家里已有饭，或过了送餐时辰');pay(8);take(s.bag,'rice',1);s.mom={dish:'脚夫送餐',place:'在路上',at:1080,add:0};break
  case 'wait':spend(s,n);break
  case 'sleep':{
   let bed=home?'home':city?'city':'inn';if(k==='none')bed='none';else if(!home){check(inn,'先回家或到客店');if(k==='work'){check(s.credit!==s.day,'今天已经抵过房费');s.credit=s.day;spend(s,90)}else pay(city?20:12)}
   s.stay=bed==='city'||bed==='inn';dawn(s,bed==='none'&&home?'awake':bed,k==='long');msg=s.end?'立春 · 一冬家书':s.advice||'新的一天 · '+time(s.t);break}
  case 'hint':s.hints=!s.hints;break
  default:throw Error('没有这个动作')
  }
  check(slots(s.bag)<=s.cap,'布包装不下，先腾出格子');check(slots(s.store)<=s.size,'家仓装不下，先取出些东西')
  events(s);mark(s)
  if(!s.first&&['put','unload'].includes(op)){
   let first=op==='put'?k:state.bag.find(r=>count(s.bag,r.k)<count(state.bag,r.k))?.k
   if(first){s.first=first;msg=first==='wood'?'娘接过柴。「灶下刚好空了。」':first==='rice'?'娘把米缸往屋里推了推，避开漏雨的瓦缝。':'娘记下了你第一次带回的'+items[first][0]+'。'}
  }
  if(s.tag&&!count(s.store,s.tag))s.tag=null
  if(s.goals?.[7]&&!state.goals?.[7])s.log.unshift('娘说，开春先种向阳的东畦。去三亩荒田排一排菜种吧。')
  if(s.cash!==start)msg+=' '+(s.cash>start?'+':'')+(s.cash-start)+' 文'
  if(msg)s.log.unshift((s.end?'立春':'冬'+(14+s.day))+'  '+time(s.t)+'  '+msg)
  return [s,msg]
 }
 return {fresh,act,fare,energy,count,items,slots,left,spots,near,nearest,trip,price,nodes,time,qlist,tasks,tools,dist,rice,wood,xy}
}
