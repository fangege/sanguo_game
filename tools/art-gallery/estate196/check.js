const ok=(a,k)=>{if(!a)throw Error(k)}
const move=p=>{s.pos=typeof p==='string'?W.xy(p):p.slice();land();close();draw(s,.01);refresh()}
const paper=()=>$('paper').textContent
const op=a=>doIt(a)
const step=i=>ok(W.step196(s)===i,W.step196(s)+' expected '+i+' '+$('note').textContent)
move('home');panel('home');op('meet');close();$('quest').click();step(1)
ok(paper().includes('翻开父亲'),'journal')
op('chest');op('estate196 full');step(3)
move('manor');op(':estate196');op('deed');op('estate196 book');step(5)
move('road');op(':estate196');op('estate196 stub');step(6)
move('town');op(':to192 '+W.mill196.i);ok(trip?.store192,'mill path');cancelWalk()
move(W.mill196.stop);use();ok(paper().includes('核对木牌'),'shop link');op(':estate196');op('estate196 double');step(7)
move('home');s.store.push({k:'log',n:10,exp:0},{k:'rock',n:2,exp:0});s.cash=650
op(':estate196');op('repair');step(8);op('estate196 half');op('coins in 60');op('estate196 sign');step(11)
move('manor');op(':estate196');op('estate196 ask');step(12)
move('home');s.estate196.picked=true;op(':estate196');op('extend');step(14);op('estate196 pen');step(15)
move([W.pen196[0],W.pen196[1]+1.13]);use();ok(paper().includes('买猪仔'),'pig menu')
op('estate196 pig');op('estate196 feed_veg');ok(s.estate196.feeds===1,'pig feed')
s.estate196.feeds=5;op('estate196 sell');step(16)
move('manor');op(':estate196');op(':confirm196');ok(paper().includes('付 300 文'),'confirm')
op('estate196 redeem');step(17);ok(valid(s)&&read()?.farm?.length===48,'saved')
op(':west196');ok(trip?.hidden195==='西田','west path');cancelWalk()
for(let i=36;i<48;i++){
 const [x,y]=W.place189(i)
 ok(f.floor(x,y)!=null&&!f.solid177(x,y,.16)&&!f.afloat(x,y),'bad cell '+i)
}
const [x0,d0]=W.water196
ok(f.floor(x0,d0)!=null&&!f.afloat(x0,d0),'water tank ground')
move([x0,d0-.48]);s.hand='pail';ok(W.targets(s,0)?.id==='fill189','water tank access')
for(const [a,b] of [['home','manor'],['manor','road'],['road','town'],['town','home'],['home','field']]){
 const route=routes.plan({...s,pos:W.xy(a)},b)
 ok(route&&W.dist(route.at(1).p,W.xy(b))<2.1,'route '+a+' '+b)
}
move(W.west196);op(':farm189');ok(paper().includes('48 格'),'farm count');close()
s.estate196.westPick=true;move('home');op(':estate196');op('estate196 close');step(19)
ok(read()?.estate196?.closed,'saved close');op(':book');ok(paper().includes('山中故人'),'side')
op(':estate196')
return [paper().slice(0,164),$('quest').textContent]
