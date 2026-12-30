const farmStyle189=document.createElement('style')
farmStyle189.textContent=`
#zx .book184 .var189,#zx .book184 .phases189{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:.55em;margin:8px 0}
#zx #paper .var189 button{padding:.3em;background:linear-gradient(#fff7dc,#efcf93);color:#663917;border:1px solid #b7884f;box-shadow:inset 0 0 0 2px #ffefcb}
#zx #paper .var189 .picked189{background:linear-gradient(#377661,#164237);color:#fff4c9;box-shadow:inset 0 0 0 2px #dfba73}
#zx #paper .var189 i.sprite{display:block;width:100%;height:clamp(45px,10vh,92px)}
#zx #paper .var189 button small{color:inherit;font-size:.84em}
#zx .phases189{background:linear-gradient(98deg,#f9edd1aa,#fff9e9);border:1px solid #c4a168;border-radius:9px;padding:8px 2px;color:#5b4027}
#zx .phases189 div{text-align:center;font-size:.89em;position:relative}
#zx .phases189 div+div:before{content:'›';position:absolute;left:-.25em;top:27%;color:#b68240;font-size:1.75em}
#zx .phases189 img{display:block;margin:auto;height:clamp(42px,11vh,92px);max-width:100%;object-fit:contain;filter:drop-shadow(0 2px 2px #76380e44)}
#zx .book184 .sale189{display:flex;align-items:center;gap:.6em;flex-wrap:wrap}
#zx .book184 .sale189>div{flex:1;min-width:10em}
#zx #paper .sale189 i.sprite{height:3.1em;width:3.1em}
#zx .book184 .sale189 strong{color:#813817;font-size:1.13em}
#zx .book184 .sale189 small{font-size:.86em}
#zx #paper .book184 .nav189{display:flex;gap:.38em;align-items:center;flex-wrap:wrap}
#zx .nav189 button:last-child{margin-left:auto}
#zx .book184 .info189{border-top:1px solid #d7bb88;margin-top:9px;padding-top:7px;font-size:.92em;line-height:1.65}
#zx .book184 .info189 b{color:#975024}
@media(max-height:510px){
 #zx #paper .var189 button small{display:none}
 #zx .book184 .var189,#zx .book184 .phases189{margin:5px 0}
 #zx .book184 .phases189{padding:3px}
 #zx .book184 .info189{line-height:1.3}
}
@media(max-width:540px){
 #zx #paper .book184 .var189 button{font-size:12px;padding:4px 0}
 #zx .book184 .var189,#zx .book184 .phases189{gap:3px}
 #zx #paper .var189 button small{display:none}
 #zx .book184 .nav189 button{padding:.36em .58em}
}`
document.head.append(farmStyle189)
const months189=c=>[...c.months].map(i=>seasons184[i]).join('')
for(const c of W.cropList){
 chestTips[c.seed]=months189(c)+'播种 · '+c.days+' 天成熟，每格收 '+c.qty+' 份。'
 chestTips[c.k]='掌柜收 '+c.value+' 文 / 份 · 保鲜 '+c.life+' 天。'
}
Object.assign(chestTips,{humus:'播种前施用，收成累计加两成。',manure:'播种前施用，收成累计加三成。',ash:'播种前施用，提早一天成熟。',rice:'淘米下锅，做两人的家常饭。',hoe:'清完杂草，按 E 翻一垄。',pail:'在井边或芦苇塘打水，每次浇一垄。'})
let bookSeason189=0,chosen189=0
function farmPanel189(){
 const c=W.cropList[chosen189],today=W.season(s.day),sale=near('city')||near('town')||trade167.some(t=>near(t))
 const tabs=seasons184.map((t,i)=>(i===bookSeason189?hot:soft)(t+(today===i?' · 今':''),':month189 '+i)).join('')
 const cards=W.cropList.filter(t=>t.month===bookSeason189).map(t=>b(sprite(t.k)+t.name+tip(t.days+'天 · 种 '+t.cost+'文'),':var189 '+t.i,c===t?'picked189':'')).join('')
 const names=['播种','出芽','展叶',({rice:'抽穗',leaf:'长成',allium:'抽薹',root:'膨大'})[c.form]||'开花','成熟']
 const stages=names.map((name,i)=>'<div><img alt="'+c.name+name+'" src="'+goods184.icon('plot_'+c.k+'_'+i)+'">'+name+'</div>').join('')
 const stock=W.count(s.bag,c.seed),sprouts=s.farm.filter(b=>b.crop&&!b.dead)
 const ripe=sprouts.filter(W.ready189).length,dry=sprouts.filter(b=>!W.ready189(b)&&!W.wet189(s,b)).length
 const can=W.canSow(s,c),soon=W.canSow({...s,day:s.day+c.days},c)
 const hint=!can?'当前不宜播种':!soon?'本季余日不足':'最早 '+W.date184(s.day+c.days)+' 收'
 const help=W.skyDay(s.day)===2?'今日雨水已浇田':s.met?'娘今天已浇 '+s.help189.length+' / 3 格':'先回家见娘'
 const act=stock?hot('拿种子 × '+stock,':palm189 '+c.seed):''
 show(sale?'四季种铺':'竹溪农事','<div class="book184"><div class="nav189">'+tabs+soft('背包',':bag')+b(sale?'回铺子':'去田边',sale?':use':':walk-field')+'</div>'+
  '<div class="var189">'+cards+'</div><div class="phases189">'+stages+'</div>'+
  '<div class="sale189">'+sprite(c.seed)+'<div><strong>'+c.name+'种</strong>　'+months189(c)+' · '+c.cost+' 文'+tip(hint+' · 每格 '+c.qty+' 份 × '+W.price(s,c.k)+' 文'+(c.again?' · '+c.again+' 天再收':''))+'</div>'+act+(sale?b('买 1','buy '+c.seed)+b('买 6','buy '+c.seed+' 6'):soft('去集市',':walk-town'))+'</div>'+
  '<div class="info189"><b>三亩田</b>　已种 '+sprouts.length+' / 36　缺水 '+dry+'　可收 '+ripe+'　'+help+'<br>柴刀除草，镐清石，斧砍树，锄头翻垄。背包拿种子或肥料，井边装水。按 E 操作，长按可连续干活。<br>缺水会暂停生长。换季时，不适应新季节的作物会枯萎。</div></div>')
}
function farmDispatch189(op,k){
 if(op==='palm189'){
  if((seed189[k]||fert189[k])&&num(k)>0){
   s.palm=k;close();refresh();note(W.items[k][0]+' · 在翻好的地上按 E，数字键换回工具')
  }else note('先把物品放进背包')
 }else if(op==='farm189'){
  bookSeason189=W.season(s.day);chosen189=5*bookSeason189;panel('farm189')
 }else if(op==='month189'){bookSeason189=+k;chosen189=5*bookSeason189;panel('farm189')}
 else if(op==='var189'){chosen189=+k;panel('farm189')}
 else return false
 return true
}
function handLabel189(k){
 if(k==='hoe'&&!s.tool.hoe&&s.gift189)return '旧锄头'
 if(k==='pail')return (s.tool.pail?'水桶':'旧木桶')+' '+s.water189+'/'+W.cap189(s)
 return W.items[k]?.[0]||W.hands[k][0]
}
