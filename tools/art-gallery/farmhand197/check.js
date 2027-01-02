const ok=(a,k)=>{if(!a)throw Error(k+' / '+$('note').textContent)}
const visit=k=>{s.pos=W.xy(k);land();close();refresh()}
const paper=()=>$('paper').textContent
const tap=op=>{const el=$('paper').querySelector('[data-op="'+op+'"]');ok(el,'missing '+op+' '+paper().slice(0,100));el.click()}
visit('home');s.cash=270;panel('home');tap('meet')
s.store.push({k:'sow15',n:12,exp:0});s.estate196.pen=s.estate196.pig=true
tap(':worker197');tap(':week197');ok(s.cash===270,'charged before confirmation')
tap('hire197 7');ok(s.cash===214&&read().hire197.start===2,'contract')
tap('hire197 plot1');tap(':seed197');tap('hire197 sow15');tap(':feed197');tap('hire197 veg')
ok(s.hire197.food==='veg'&&s.hire197.plot===1,'orders')
close();doIt('sleep long',false,true);ok(s.day===2,'sleep')
doIt('wait x 112');draw(s,.1)
ok(s.hire197.last===1,'early')
close();doIt('wait x 8');draw(s,.1)
ok(s.hire197.last===2&&s.estate196.feeds===1&&s.farm[14].crop==='crop15','shift')
close();startGame(read(),true);close();draw(s,.1)
$('quest').click();tap(':worker197');ok(paper().includes('冬白菜')&&s.estate196.feeds===1,'save')
const summary=paper().slice(0,220)
visit('manor');panel('manor');tap(':worker197');tap('hire197 leave')
ok(!s.hire197.reap,'manor dispatch')
return [summary,valid(s)]
