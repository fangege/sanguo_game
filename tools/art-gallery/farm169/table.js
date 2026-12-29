farmStyle.textContent+=`
#zx .serving{display:flex;align-items:center;gap:12px;padding:10px 12px;border:1px solid #b5945d75;border-radius:10px;background:#fffae6;margin:8px 0;flex-wrap:wrap}
#zx .serving .sprite{width:3.8em;height:3.8em}
#zx .serving>div{flex:1;min-width:9em}
#zx .serving strong{font:700 1.15em var(--brush);color:#773e26}
#zx .recipeTray{display:grid;grid-template-columns:repeat(4,1fr);gap:8px;margin:.9em 0}
#zx .recipeTray button{display:grid;justify-items:center;align-content:start;gap:5px;border:1px solid #cab789;border-radius:8px;background:#eae0c5;color:#413522;padding:9px 5px}
#zx .recipeTray .sprite{width:clamp(48px,8vw,95px);height:clamp(48px,8vw,95px)}
#zx .recipeTray button.gold{color:#fff4ce;background:#25554a;border-color:#bc8d47;box-shadow:0 0 0 2px #c88d48}
#zx .recipeTray b{font:700 1.04em var(--brush)}
#zx .recipeTray span{font-size:.84em}
#zx .track{position:relative;overflow:hidden}
#zx .track em{position:absolute;height:100%;top:0;right:0;background:#fbc652}
#zx #belt button.gold{background:#ffdf92;outline:2px solid #ffdb7c}
@media(max-width:520px){#zx .recipeTray{grid-template-columns:repeat(2,1fr)}}
`
function foodLine(){
 let k=W.buff(s),h=W.hunger(s)
 return (s.meals?'正餐 '+s.meals+'/2':h?'空腹 +'+h+'%':s.me&&s.ready>s.t?'正在焖饭':s.me?'饭在桌上':'未用饭')+(s.lunch.length?' · 盒饭 '+s.lunch.length:'')+(k?' · '+(k==='veg'?'轻步':'有劲'):'')
}
function plate(r,i=-1){
 if(!r)return ''
 let [,base,ic,,,effect]=W.recipes[W.dishKey(r)],wait=Math.max(0,r.at-s.t),at=s.lastMeal+240
 let action=s.meals>=2?'今日已吃两顿':at>s.t+wait?'下餐 '+W.time(at):hot((wait?'等 '+wait+' 分再':'')+'吃','eat'+(i<0?'':' '+i))
 return '<div class="serving">'+sprite(ic)+'<div><strong>'+r.dish+'</strong>　精力 +'+W.gain(s,r)+tip((i<0?'饭桌':'饭盒 '+(i+1))+' · '+(effect?effect+' 4 小时':base+' 点，最多补到 120'))+'</div>'+action+(i<0&&s.lunch.length<s.boxCap?b(wait?'等熟装盒':'装盒','box'):'')+'</div>'
}
function familyMeal(){
 const can=!s.me&&(!WFull()||!s.mom)
 return plate(s.me)+s.lunch.map(plate).join('')+
 (W.lone(s)?row(b('一份米留给娘','cook mom'),soft('我先吃','cook me')):can&&s.ready<=s.t&&W.rice(s)&&W.wood(s)?row(b('自己开火 · '+W.recipes[s.recipe][0],'cook')):'')+
 row(soft('灶房食单',':kitchen'),soft('饭盒 '+s.lunch.length+'/'+s.boxCap,':lunchbox'))+
 tip('每日一餐可免空腹加耗，第二顿间隔四小时。金色精力先用，睡醒重算。')
}
function WFull(){return s.meals+s.lunch.length>=2}
function lunchPanel(){
 show('随身饭盒　'+s.lunch.length+' / '+s.boxCap,tip('今日正餐 '+s.meals+'/2　·　两餐相隔四小时，盒饭隔夜清空。')+
 (s.lunch.map(plate).join('')||say('饭盒还是空的，在家吃饭前可以留一份。'))+
 (near('home')?row(b('饭桌',':home'),s.boxCap===1?soft('双层饭盒 · 家仓木料 2、60 文','upgradeBox'):''):'')+row(soft('回布包',':bag')))
}
function kitchenPanel(){
 let cards=Object.entries(W.recipes).slice(0,4).map(([k,[label,g,icon,mins,side,bonus]])=>b(sprite(icon)+'<b>'+label+'</b><span>+'+g+' 精力</span><span>'+mins+' 分</span>','recipe '+k,k===s.recipe?'gold':'')).join('')
 let [,g,ic,mins,side,bonus]=W.recipes[s.recipe]
 const demo=structuredClone(s)
 let preview=''
 try{
  demo.forMe=true
  if(W.cook(demo,true))preview='现在开火可做 '+(demo.me||demo.mom).dish+'　·　'+W.time(demo.ready)+' 饭熟'
 }catch{}
 show('灶房 · 下一锅',tip('家仓　米 '+W.rice(s)+'　柴 '+W.wood(s)+'　冬菜 '+st('veg')+'　鸡蛋 '+st('egg')+'　鱼 '+st('fish')+'　野菜 '+st('wild'))+
 '<div class="recipeTray">'+cards+'</div>'+head(W.recipes[s.recipe][0]+'　+'+g+' 精力')+
 tip('每人米 1，每锅柴 1'+(s.recipe==='rice'?'':'，另加'+side)+(bonus?'。'+bonus+' 4 小时。':'。'))+
 tip('缺配菜改做白饭。只剩一份米和两份野菜时，可熬两碗稀粥，每碗 +12。')+
 (preview?row(hot(preview,'cook')):tip(s.me?'饭桌还有一碗，吃掉或装盒再开火。':s.ready>s.t?'锅里还有饭在焖。':'已记下食单。'))+row(b('回饭桌',':home'),soft('家仓',':bag')))
}
function sleepUI(fee){
 const hours=Math.max(0,1800-s.t),value=W.recover(s,hours)
 return head('歇一晚')+tip('明早精力 '+value+'　·　'+(fee?'房钱 '+fee+' 文':'在家免费')+'　·　'+(s.ate?s.thin?'只喝稀粥 −10':'已用正餐':s.missed?'连续空腹 −40':'未用正餐 −25')+(s.over?'　透支 −10':'')+(s.lunch.length?'　盒饭将清空':''))+
 row(b('睡到明早','sleep'),hours<420?soft('睡足七小时 · '+W.recover(s,420),'sleep long'):'',fee&&s.cash<fee?soft('记账抵房钱','sleep work'):'')
}
