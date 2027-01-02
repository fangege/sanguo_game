function workerBtn197(){
 const h=s.hire197
 return b(!h?'雇佣长工':!W.hired197(s)?'长工 · 续雇':h.end===h.last?'长工 · 已收工':'长工 · 余 '+(h.end-h.last)+' 班',':worker197')
}
function workerPage197(id){
 const h=s.hire197,active=W.hired197(s),local=near('home')||near('manor')
 const order=(label,key,on=false)=>(on?hot:b)(label,'hire197 '+key)
 const back=()=>row(soft('庄园主线',':estate196'),soft('家仓与布包',':bag'),soft('农事',':farm189'))
 const history=h?.notes.length?head('近七次出工')+h.notes.map(a=>line(a)).join(''):''
 const policy=tip('次日开工，每早 08:00 照料一块田，共 12 格。先收成熟作物入家仓，再按吩咐翻地播种，最后补浇。杂草、石头和枯株要先清掉。')
 if(!active){
  const confirm=id==='week197'||id==='month197',n=id==='week197'?7:28
  if(local&&confirm)return show('与罗满仓立工契',say('「明早我就来。家里有要留的种，您尽管交代。」')+
   line(n+' 天　·　'+W.date184(s.day+1)+' 到 '+W.date184(s.day+n))+policy+
   tip('一次付清 '+W.wages197[n]+' 文，工钱从随身钱扣，期满自行停工。默认收获、补浇，播种和喂猪需另行指定。')+
   row(hot('确认付 '+W.wages197[n]+' 文','hire197 '+n),soft('暂不签',':worker197')))
  return show(h?'工契已到期':'雇佣长工',say('罗满仓说，「您去城里做生意，田里交给我。哪块田、下什么种，都照您的意思来。」')+
   policy+tip('可另托喂猪。随身钱预付，到期不续扣。长工照料的地不占娘的帮工名额。')+
   (!s.met?row(b('先回家见娘',':walk-home')):local?row(hot('雇 7 天 · 56 文',':week197'),hot('雇 28 天 · 196 文',':month197')):row(b('回老宅签约',':walk-home'),b('到沈家田庄',':walk-manor')))+back()+history)
 }
 const status=h.end===h.last?'末班已完，明日可续约':(h.last===s.day?'明早':'今早')+' 08:00 出工'
 const label=k=>W.items[k][0]+' × '+st(k)
 if(id==='seed197'||id==='feed197'){
  const seeds=id==='seed197',current=seeds?h.seed:h.food
  const choices=(seeds?W.seedList:W.feed197).filter(k=>st(k)||k===current)
  return show(seeds?'指定家仓种子':'指定猪食',tip(seeds?'只种这一种，最多 12 份。季节不合或来不及成熟时会留种。':'每天从家仓取指定食物 1 份。你已喂过时跳过，缺货时不会拿别的顶替。')+
   (choices.length?row(...choices.map(k=>order(label(k),k,k===current))):say('家仓里暂无合适的东西，先从布包存入。'))+
   row(order(seeds?'不播种':'不喂猪',seeds?'noSeed':'noFeed',!current),soft('返回',':worker197')))
 }
 let jobs=''
 if(h.last<h.end){
  jobs=head('下一班 · '+W.plots197[h.plot])+row(...W.plots197.slice(0,s.farm.length/12).map((t,j)=>order(t,'plot'+j,h.plot===j)))+
   row(order('代收进仓','pick',h.reap),order('留给我收','leave',!h.reap))+
   row(b(h.seed?'播种 · '+label(h.seed):'指定种子 · 当前不播',':seed197'),s.estate196.pen?b(h.food?'喂猪 · '+label(h.food):'指定猪食 · 当前不喂',':feed197'):'')+
   tip('金色为已选。可在外出时调整，已做过的活当天不会重做。仓满时收不下的作物留在田里。')
 }
 show('长工 · 罗满仓',line('还剩 '+(h.end-h.last)+' 班　'+status)+tip(W.date184(h.start)+' 至 '+W.date184(h.end)+'　·　工钱已付，到期不续扣')+jobs+back()+history+policy)
}
