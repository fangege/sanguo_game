 const recipes={
  rice:['白米饭',20,'bowl','只用米和柴'],
  veg:['青菜饭',30,'greens','每碗加冬菜 1'],
  egg:['鸡蛋饭',40,'eggs','每碗加鸡蛋 1'],
  fish:['鱼肉饭',50,'soup','每碗加鲜鱼 1']
 }
 const dishes={}
 for(const r of Object.values(recipes)){dishes[r[2]]=r;items[r[2]]=[r[0],8]}
 const dishKey=r=>r?.dish==='鱼汤饭'?'fish':r?.dish==='野菜稀粥'?'veg':Object.keys(recipes).find(k=>recipes[k][0]===r?.dish)||'rice'
 function foodState(s){
  s.power=Math.max(0,Math.min(100,s.power))
  if(s.simple170)return s
  const old=Array.isArray(s.lunch)?s.lunch.slice():[]
  if(s.me?.place==='饭盒')old.push(s.me)
  for(const meal of old)give(s.bag,recipes[dishKey(meal)][2],1)
  if(s.me?.place==='饭盒'||s.me?.place==='吃过')s.me=null
  if(s.me)s.me={dish:recipes[dishKey(s.me)][0],n:1,at:s.me.at??s.t}
  if(!Object.hasOwn(recipes,s.recipe))s.recipe='rice'
  s.made??=!!s.me
  for(const k of ['lunch','meals','lastMeal','buff','snacks','boxCap','mom','momMiss','momTired','over','missed','thin','shared'])delete s[k]
  s.advice=''
  s.simple170=true
  return s
 }
 function cook(s,manual=false){
  if(!s.met||s.end||s.me||(!manual&&(s.ready>s.t||s.t>=1260||s.made))||!rice(s)||!wood(s))return false
  let n=Math.min(rice(s),2),key=s.recipe
  if(key!=='rice'&&count(s.store,key)<n)key='rice'
  if(key!=='rice')take(s.store,key,n)
  use(s,'rice',n);use(s,'wood',1)
  s.me={dish:recipes[key][0],at:s.t,n};s.made=true;s.ready=s.t;s.pot++
  s.log.unshift('冬'+(14+s.day)+'  '+time(s.t)+'  '+(manual?'你':'娘')+'煮了'+s.me.dish+' × '+n)
  return true
 }
 function serve(s,recipe){
  const n=Math.min(100-s.power,recipe[1])
  s.power+=n;s.ate=true
  return recipe[0]+' · 精力 +'+n
 }
 function recover(s,sleep){
  return sleep>=420?100:sleep>=300?85:sleep>=180?65:sleep?50:40
 }
 function work(s,n,ep){
  check(s.power>=ep,'精力不够，吃点东西或睡一觉')
  s.power-=ep;spend(s,n)
 }
