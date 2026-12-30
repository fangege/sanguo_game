 // The game clock keeps counting past 24:00 until dawn().
 const dangerAreas=[
  ['西坡柴林',910,580,8.6],['山坳',906,587,7.6],['向阳果林',936,581,7.4],
  ['塘后乱石',922,575,6],['芦苇塘',926,578,4.7],['林间小道',914,591,4.6],
  ['岳麓山道',447,624,10],['山间竹林',463,630,7.6],['墓外荒坡',752,506,12]
 ]
 const refuges=Object.keys(spots).filter(k=>!nodes[k]&&k!=='tomb')
 function wildPlace(p){
  if(room167(p)||refuges.some(k=>dist(p,xy(k))<({home:6,field:4,city:26,town:9,road:3.5}[k]||5)))return ''
  const area=dangerAreas.find(([,x,d,r])=>Math.hypot(p[0]-x,p[1]-d)<=r)
  if(area)return area[0]
  if(p[0]>845&&p[0]<905&&Math.abs(p[1]-589-(p[0]-920)*.404)<6)return '新桥野径'
  return ''
 }
 function night(s){
  if(s.rescue)return 'rescue'
  if(s.end||s.t<1440||s.passedNight===s.day||s.embark?.ride?.land>s.t)return ''
  return wildPlace(s.pos)?'bandit':''
 }
 // Combat progression can replace this resolution without changing dawn or save handling.
 function winsDuel(s){return false}
 function settleNight(s,choice){
  const site=wildPlace(s.pos),lost=s.cash
  if(choice==='fight'&&winsDuel(s)){
   s.passedNight=s.day
   return site+' · 击退强盗'
  }
  s.cash=0
  if(choice==='pay'){
   s.passedNight=s.day
   return lost?'交出钱袋，强盗让开了路。':'强盗见钱袋空空，放你过去了。'
  }
  s.pos=xy('home');s.stay=false;s.walk=0;delete s.embark
  s.visits.home=true
  dawn(s,'home',false)
  s.rescue={lost}
  return site+' · 不敌强盗，好心人把你抬回了家。'
 }
