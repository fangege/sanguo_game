 // A paid term includes both dates. Day changes settle any skipped shift before growth.
 const wages197={7:56,28:196},plots197=['家田一','家田二','家田三','西田']
 const hired197=s=>!!s.hire197&&s.hire197.end>=s.day
 const due197=s=>hired197(s)&&s.hire197.start<=s.day&&s.hire197.last<s.day
 const feed197=fodder196.filter(k=>k!=='rice')
 function valid197(s){
  if(!Object.hasOwn(s,'hire197'))return true
  const h=s.hire197
  if(!s.met||!h||typeof h!=='object'||Array.isArray(h)||!s.farm)return false
  const index=n=>Number.isInteger(n)&&n>=0&&n<s.farm.length/12
  const date=d=>Number.isSafeInteger(d)&&d>=1&&d<=1000028
  return date(h.start)&&date(h.end)&&h.start<=s.day+1&&[7,28].includes(h.end-h.start+1)&&
   date(h.last)&&h.last>=h.start-1&&h.last<=Math.min(h.end,s.day)&&index(h.plot)&&index(h.worked)&&
   typeof h.reap==='boolean'&&(h.seed===''||seedList.includes(h.seed))&&(h.food===''||feed197.includes(h.food))&&
   Array.isArray(h.notes)&&h.notes.length<=7&&h.notes.every(x=>typeof x==='string'&&x.length<=420&&!/[<>]/.test(x))
 }
 function contract197(s,k,pay){
  check(s.met,'先回家见娘')
  const h=s.hire197
  if(k==='7'||k==='28'){
   check(near(s,'home')||near(s,'manor'),'回老宅或去沈家田庄签约')
   check(!hired197(s),'现有工契还没到期')
   pay(wages197[k])
   const plot=s.estate196.west?3:0
   s.hire197={start:s.day+1,end:s.day+Number(k),last:s.day,plot,worked:plot,reap:true,food:'',seed:'',notes:h?.notes||[]}
   return '与罗满仓签了 '+k+' 天工契，明早开始照料'+plots197[plot]
  }
  check(hired197(s),'工契已到期，请先续雇')
  check(h.last<h.end,'最后一班已收工，明早可续雇')
  if(/^plot[0-3]$/.test(k)){
   const n=Number(k[4]);check(n*12<s.farm.length,'西田尚未赎回');h.plot=n
  }else if(k==='pick'||k==='leave')h.reap=k==='pick'
  else if(k==='noSeed'||seedList.includes(k))h.seed=k==='noSeed'?'':k
  else if(k==='noFeed'||feed197.includes(k)){
   check(s.estate196.pen,'先搭猪圈')
   h.food=k==='noFeed'?'':k
  }else throw Error('请选择要交代的农活')
  return '下次出工照料'+plots197[h.plot]+'，已记下安排'
 }
 function shift197(s,time=s.t){
  if(time<480||!due197(s))return
  const h=s.hire197,e=s.estate196,start=h.plot*12
  h.last=s.day;h.worked=h.plot
  const notes=[],bed=s.farm.slice(start,start+12)
  let reaped=0,full=0,sown=0,wet=0,short=false
  if(h.reap)for(let j=start;j<start+12;j++){
   const b=s.farm[j]
   if(!ready189(b))continue
   // Only commit crop state and the fractional fertilizer bonus if the entire yield fits.
   const copy={...s,estate196:{...e},bonus189:{...s.bonus189},farm:s.farm.slice(),store:s.store.map(v=>({...v}))}
   copy.farm[j]={...b}
   tend189(copy,{id:'reap189',j},copy.store)
   if(slots(copy.store)>s.size){full++;continue}
   s.store=copy.store;s.bonus189=copy.bonus189
   Object.assign(e,copy.estate196)
   bed[j-start]=s.farm[j]=copy.farm[j];reaped++
  }
  if(reaped)notes.push('收 '+reaped+' 格入仓')
  if(full)notes.push('仓满，留田 '+full+' 格')
  const c=seed189[h.seed]
  let noSeason=false
  if(c)for(const b of bed){
   if(b.wild||b.crop||b.dead)continue
   const days=c.days-Number(b.fert==='ash')
   if(!canSow(s,c)||!c.months.includes(String(season(s.day+days)))){noSeason=true;continue}
   if(!count(s.store,h.seed)){short=true;break}
   take(s.store,h.seed,1)
   Object.assign(b,{soil:true,crop:c.k,age:0,days});sown++
  }
  if(sown)notes.push('播'+c.name+' '+sown+' 格')
  if(short)notes.push('家仓缺'+items[h.seed][0])
  if(noSeason)notes.push('季节不合，已留种')
  for(const b of bed)if(needsWater194(s,b)){b.wet=s.day;wet++}
  notes.push(wet?'浇 '+wet+' 格':skyDay(s.day)===2?'雨天免浇':'无缺水作物')
  if(h.food&&e.pig&&e.feeds<5&&e.last!==s.day){
   if(count(s.store,h.food)){
    take(s.store,h.food,1);e.last=s.day;e.feeds++;notes.push('喂猪用'+items[h.food][0]+' 1 份')
   }else notes.push('缺'+items[h.food][0]+'，猪未喂')
  }
  if(s.tag&&!count(s.store,s.tag))s.tag=null
  if(s.day===h.end)notes.push('工契期满')
  const line=date184(s.day)+' · '+plots197[h.plot]+' · '+notes.join('，')
  h.notes.unshift(line);h.notes.length=Math.min(7,h.notes.length)
  s.log.unshift('罗满仓 · '+line)
 }
