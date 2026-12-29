 const recipes={
  rice:['白米饭',20,'bowl',30,'米、柴'],
  veg:['青菜饭',26,'greens',30,'每人冬菜 1','赶路省力一半'],
  egg:['鸡蛋饭',32,'eggs',30,'每人鸡蛋 1，冬菜 1'],
  fish:['鱼汤饭',28,'soup',40,'鲜鱼 1，冬菜 1','伐木采石省力两成'],
  thin:['野菜稀粥',12,'porridge',25,'两人共用米 1、野菜 2']
 }
 function foodState(s){
  s.lunch??=[]
  if(s.me?.place==='饭盒'){s.lunch.push(s.me);s.me=null}
  if(s.me?.place==='吃过')s.me=null
  s.meals??=s.ate?1:0
  s.lastMeal??=s.ate?s.t:-500
  s.snacks??=0
  s.missed??=streak(s.days,'food')
  s.momMiss??=streak(s.days,'mom')
  s.boxCap??=1
  s.made??=!!s.mom
  return s
 }
 function streak(days,k){
  let n=0
  for(let i=days.length-1;i>=0&&days[i][k]===false;i--)n++
  return n
 }
 const dishKey=r=>Object.keys(recipes).find(k=>recipes[k][0]===r?.dish)||'rice'
 const gain=(s,r)=>Math.min(120-s.power,recipes[dishKey(r)][1])
 const full=s=>s.meals+s.lunch.length+Number(!!s.me)>=2
 const lone=s=>s.forMe&&!s.ate&&!s.me&&!s.lunch.length&&!s.mom&&rice(s)===1&&wood(s)>0&&count(s.store,'wild')<2
 function cook(s,force=false,choice=''){
  if(!s.met||s.end||(!force&&(s.t>=1260||s.made))||s.ready>s.t||!rice(s)||!wood(s))return false
  let who=[]
  if(!s.mom)who.push('mom')
  if(s.forMe&&!s.me&&!full(s)&&(force||!s.ate&&!s.lunch.length))who.push('me')
  if(!who.length)return false
  let por=who.length===2&&rice(s)===1&&count(s.store,'wild')>=2
  if(who.length===2&&rice(s)===1&&!por){
   if(!['me','mom'].includes(choice))return false
   who=[choice]
  }
  let n=who.length,key='rice',stock=k=>count(s.store,k)
  if(por){take(s.store,'wild',2);key='thin'}
  else if(s.recipe==='fish'&&stock('fish')&&stock('veg')){take(s.store,'fish',1);take(s.store,'veg',1);key='fish'}
  else if(s.recipe==='egg'&&stock('egg')>=n&&stock('veg')){take(s.store,'egg',n);take(s.store,'veg',1);key='egg'}
  else if(s.recipe==='veg'&&stock('veg')>=n){take(s.store,'veg',n);key='veg'}
  const [dish,,,mins]=recipes[key],at=s.t+mins+(!force&&s.momMiss>=2?15:0)
  if(at>1560)throw Error('夜深了，明早再开火')
  use(s,'rice',por?1:n);use(s,'wood',1);s.ready=at;s.pot++;s.made=true
  for(let k of who)s[k]={dish,at,pot:s.pot,place:'桌上'}
  s.log.unshift('冬'+(14+s.day)+'  '+time(s.t)+'  '+(force?'你':'娘')+'煮了'+dish+' × '+n)
  return true
 }
 const hunger=s=>s.ate||s.t<840?0:s.t<1200?20:50
 const buff=s=>s.buff?.end>s.t?s.buff.k:''
 function cost(s,ep,k){
  const discount=buff(s)==='fish'&&['wood','rock','log'].includes(k)?.8:1
  return Math.round(ep*(100+hunger(s))*discount/100)
 }
 function breakfast(s,r){
  check(s.meals<2,'今日已吃两顿正餐')
  check(s.t>=s.lastMeal+240,'下一餐要等到 '+time(s.lastMeal+240))
  const k=dishKey(r),n=gain(s,r)
  s.power+=n;s.thin=k==='thin'&&!s.ate;s.ate=true;s.meals++;s.lastMeal=s.t
  s.buff=recipes[k][5]?{k,end:s.t+240}:null
  return r.dish+' · 精力 +'+n+(s.buff?' · '+recipes[k][5]+'至 '+time(s.buff.end):'')
 }
 function recover(s,sleep){
  const base=sleep>=420?100:sleep>=300?85:sleep>=180?65:sleep?50:40
  return Math.max(25,base-(s.ate?s.thin?10:0:s.missed?40:25)-(s.over?10:0))
 }
 function nextFood(s){
  s.missed=s.ate?0:s.missed+1
  s.momMiss=s.mom?.place==='吃过'?0:s.momMiss+1
  s.momTired=s.momMiss>0
  if(s.lunch.length)s.log.unshift('隔夜的盒饭已倒掉 · '+s.lunch.length+' 份')
  s.made=false;s.meals=s.snacks=0;s.lastMeal=-500;s.lunch=[];s.buff=null
 }
 function helpMom(s){
  if(!s.mom&&s.momMiss>=3&&!s.owe){
   s.owe=true;s.mom={dish:'邻里饭',place:'在路上',at:660}
   s.log.unshift('街坊送来一碗饭给娘，记下半日帮工。')
  }
 }
