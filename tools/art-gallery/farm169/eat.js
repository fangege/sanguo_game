case 'cook':
   s.forMe=true
   check(cook(s,true,k),s.ready>s.t?'先等这一锅熟':s.me?'饭桌上还有一碗':full(s)&&s.mom?'今日两餐已备好':'请检查家中的米和柴')
   msg='已下锅 · '+time(s.ready)+' 饭熟';break
  case 'upgradeBox':here('home');check(s.boxCap===1,'已是双层饭盒');pay(60);take(s.store,'log',2);s.boxCap=2;msg='换成双层饭盒';break
  case 'snack':{
   check(s.snacks<4,'今天已吃四份点心');check(s.power<100,'精力已足，冬果留到累了再吃')
   take(s.bag,'fruit',1,undefined,batch)
   const n=Math.min(5,100-s.power);s.power+=n;s.snacks++
   msg='冬果 · 精力 +'+n+'，还可吃 '+(4-s.snacks)+' 份';break}
  case 'box':case 'eat':{
   const i=k===undefined||k===null?-1:Number(k)
   const r=i===-1?s.me:s.lunch[i]
   check(r&&r.place!=='吃过','没有可用的饭')
   check(i>=0||home,'饭还在家里')
   if(s.t<r.at)spend(s,r.at-s.t)
   if(op==='box'){
    check(i===-1&&s.lunch.length<s.boxCap,'饭盒已满')
    r.place='饭盒';s.lunch.push(r);s.me=null;msg='已装好，路上按 B 打开饭盒。';break
   }
   msg=breakfast(s,r)
   if(i>=0)s.lunch.splice(i,1);else s.me=null
   if(home){s.shared=true;events(s)}
   if(s.both&&!state.both)msg='娘把热饭端到你面前。'+msg
   break}
