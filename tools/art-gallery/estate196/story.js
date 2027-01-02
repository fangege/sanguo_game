 // 持久化已经发生的事，任务顺序由事实推导。老存档没有庄园字段。
 const pen196=[918.55,587.65],west196=[842.22,553.28],water196=[840.65,551.81]
 const mill196=market192.find(m=>m.title==='丰年米行')
 const fodder196=['veg','wild','greens184',...cropList.map(c=>c.k),'rice'].filter(k=>items[k])
 function init196(s){
  if(!s.estate196){
   const picked=Object.keys(s.bonus189||{}).length>0||s.log.some(l=>/收获 [1-9]\d* 格 · 共/.test(l))
   s.estate196={picked,saved:false,feeds:0,last:0,sales:0}
  }
  if(s.savings>=60)s.estate196.saved=true
 }
 const byPen196=s=>dist(s.pos,pen196)<1.76
 function valid196(s){
  const e=s.estate196
  if(e===undefined)return true
  if(!e||typeof e!=='object'||Array.isArray(e))return false
  const flags=['picked','saved','sieve','book','stub','ticket','signed','asked','pen','pig','west','westPick','closed']
  return flags.every(k=>!(k in e)||typeof e[k]==='boolean')&&
   [e.last,e.sales,e.feeds].every(v=>Number.isSafeInteger(v)&&v>=0)&&e.last<=s.day&&e.sales<=s.day&&e.feeds<=5&&
   (!e.grain||['rice','half','seed'].includes(e.grain))&&
   (!e.feeds||e.pig)&&(!e.pig||e.pen)&&(!e.sales||e.pen)&&(!e.west||e.sales>0&&e.asked)&&
   (!e.westPick||e.west)&&(!e.closed||e.westPick)
 }
 const titles196=['冬日归家','两只碗，一本账','娘的手艺','半页旧契','朱印旁的一笔','雨夜送谷','第十七只木牌','屋里接雨的盆','谷入家仓','第一笔余钱','这回写你的名字','再问西田','第一茬收成','西厢扩仓','院外搭圈','养大第一头猪','赎回西田','西田新穗','田契归家','旧田新主']
 function step196(s){
  const e=s.estate196
  return !s.met?0:!s.read?1:!e.sieve?2:!s.deed?3:!e.book?4:!e.stub?5:!e.ticket?6:!s.roof?7:!e.grain?8:!e.saved?9:!e.signed?10:!e.asked?11:!e.picked?12:s.size<48?13:!e.pen?14:!e.sales?15:!e.west?16:!e.westPick?17:!e.closed?18:19
 }
 function estateAct196(s,k,pay){
  const e=s.estate196,i=step196(s)
  const here=id=>check(near(s,id),'请先到'+spots[id][0])
  const need=j=>check(i===j,'翻开庄园账，按当下的事来办')
  check(s.met,'先回家见娘')
  if(['thin','mould','full'].includes(k)){
   need(2);here('home')
   check(k==='full',k==='thin'?'娘捻开谷壳，里面是空的。再挑挑。':'闻到霉气了么？这种谷下地也要烂。')
   e.sieve=true;return '娘把竹筛递给你。沈家每年付她一斗谷做选种工钱。'
  }
  if(k==='book'){
   need(4);here('manor');e.book=true
   return '兑粮簿里有两枚手印，周婶替娘代领了一斗谷。'
  }
  if(k==='stub'){
   check(!e.stub,'存根已经夹进账本');here('road');e.stub=true
   return '周婶留下半张存根。东屯渡丰年米行，末尾是个「七」。'
  }
  if(['double','single','three'].includes(k)){
   need(6);check(counter192(s)===mill196,'到东屯渡丰年米行柜台前核对木牌')
   check(open192(s,mill196),'米行打烊了，明早 '+time(mill196.open)+' 再来')
   check(k==='double',k==='single'?'这一袋已经舂成米了，咱们存的是谷。':'三斗？你娘只托人存了一斗。')
   e.ticket=true;give(s.store,'log',1)
   return '乙十七 · 谷留在上层。父亲预订的一份木料已送入家仓。'
  }
  if(k==='rice'||k==='half'||k==='seed'){
   need(8);here('home')
   const n=k==='half'?3:k==='rice'?6:0
   if(n)give(s.store,'rice',n)
   if(n<6)give(s.store,'grain',6-n)
   e.grain=k;return '米行送来大米 '+n+' 份，早稻种 '+(6-n)+' 份，已入家仓。'
  }
  if(k==='sign'){
   need(10);here('home');e.signed=true
   return '今日，娘的谷已取回。明日，去问西田。'
  }
  if(k==='ask'){
   need(11);here('manor');e.asked=true
   return '沈家愿按旧价三百文卖回西田，不限日子。'
  }
  if(k==='pen'){
   need(14);here('home')
   check(dist(s.pos,pen196)>1.35,'先走回院内，给木匠腾块地方')
   take(s.store,'log',3);take(s.store,'rock',1);work(s,60,8)
   e.pen=true;return '院墙外搭好了猪圈。乡邻捎信说有猪仔可买。'
  }
  if(k==='pig'||k==='sell'||k.startsWith('feed_')){
   check(e.pen&&(near(s,'home')||byPen196(s)),'回老宅或到猪圈旁照料')
   if(k==='pig'){
    check(!e.pig,'圈里已经有猪了');pay(45);e.pig=true
    return '乡邻送来一头小花猪。每天喂一份菜或粮，五回就能出栏。'
   }
   check(e.pig,'先买一头猪仔')
   if(k==='sell'){
    check(e.feeds===5,'猪还没长大')
    e.pig=false;e.feeds=0;e.sales++;s.cash+=125
    return '猪贩上门收猪。娘在账上添了一笔。'
   }
   const food=k.slice(5)
   check(e.feeds<5&&e.last!==s.day,'今天不用再喂了')
   check(fodder196.includes(food),'选一份菜或谷物')
   take(count(s.store,food)?s.store:s.bag,food,1)
   e.last=s.day;e.feeds++
   return '喂了'+items[food][0]+' · '+e.feeds+'/5'+(e.feeds===5?'，可以出栏了。':'')
  }
  if(k==='redeem'){
   need(16);here('manor')
   check(s.cash>=300,'赎田需随身带足 300 文，钱箱存款可回家取出')
   pay(300);e.west=true
   s.farm.push(...Array.from({length:12},()=>({wild:'',soil:false,wet:0})))
   return '西田过户。田在沈家西南，田边的水缸也归你。'
  }
  need(18);check(k==='close','请翻开庄园账');here('home')
  e.closed=true;return '旧田新主 · 娘把两张田契叠好，将新的一张放在了上头。'
 }
