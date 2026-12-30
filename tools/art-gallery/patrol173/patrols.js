 // Each location belongs to at most one patrol. Keep the existing safe areas.
 const ransom=100
 function wildPlace(p){
  const [x,d]=p
  let site='',best=Infinity
  for(const [name,u,v,r] of dangerAreas){
   const sq=(x-u)**2+(d-v)**2
   if(sq<=r*r&&sq<best){best=sq;site=name}
  }
  if(!site&&x>845&&x<905&&Math.abs(d-589-(x-920)*.404)<6)site='新桥野径'
  if(!site||room167(p))return ''
  for(const k of refuges){
   const [,a,b]=spots[k],r=refugeRadius[k]||5
   if((x-a)**2+(d-b)**2<r*r)return ''
  }
  return site
 }
 const refugeRadius={home:6,field:4,city:26,town:9,road:3.5}
 const patrolNames=[...dangerAreas.map(a=>a[0]),'新桥野径']
 function cleared(s,site){return !!site&&s.patrols?.[site]===s.day}
 function grantPass(s,site){
  if(site)(s.patrols??={})[site]=s.day
 }
 function night(s){
  if(s.rescue)return 'rescue'
  if(s.end||s.t<1440||s.embark?.ride?.land>s.t)return ''
  const site=wildPlace(s.pos)
  return site&&!cleared(s,site)?'bandit':''
 }
 function mustFight(s,choice){return choice==='fight'||s.cash<ransom}
 // Until martial training is available, the scholar loses every duel.
 function winsDuel(s){return false}
 function settleNight(s,choice){
  const site=wildPlace(s.pos),lost=s.cash
  if(!mustFight(s,choice)){
   s.cash=0;grantPass(s,site)
   return '交出全部铜钱，今夜可在'+site+'通行。'
  }
  if(winsDuel(s)){
   grantPass(s,site)
   return '击退强盗，今夜可在'+site+'通行。'
  }
  s.cash=0
