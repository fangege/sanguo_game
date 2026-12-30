function familyMeal(){
 const r=s.me,recipe=W.recipes[W.dishKey(r)]
 const meal=r?'<div class="serving">'+sprite(recipe[2])+'<div><strong>'+recipe[0]+' × '+r.n+'</strong>'+tip('精力 +'+Math.min(100-s.power,recipe[1]))+'</div>'+hot('吃一碗','eat')+b('带走','pack')+'</div>':''
 return meal+row(!r&&W.rice(s)&&W.wood(s)?hot('做饭','cook'):'',soft('灶房食单',':kitchen'))
}
function kitchenPanel(){
 const cards=Object.entries(W.recipes).map(([k,[label,g,icon,side]])=>b(sprite(icon)+'<b>'+label+'</b><span>精力 +'+g+'</span><span>'+side+'</span>','recipe '+k,k===s.recipe?'gold':'')).join('')
 const demo=structuredClone(s)
 const can=W.cook(demo,true)
 show('灶房 · 下一锅',tip('家仓　米 '+W.rice(s)+'　柴 '+W.wood(s)+'　冬菜 '+st('veg')+'　鸡蛋 '+st('egg')+'　鱼 '+st('fish'))+
 '<div class="recipeTray">'+cards+'</div>'+tip('娘每天做一锅。每碗一份米，每锅一捆柴，配菜不够就做白饭。')+
 row(can?hot('做'+demo.me.dish+' × '+demo.me.n,'cook'):'',b('回饭桌',':home'),soft('家仓',':bag')))
}
function sleepUI(fee){
 const hours=Math.max(0,1800-s.t)
 return head('歇一晚')+row(b('睡到明早 · 精力 '+W.recover(s,hours)+(fee?' · '+fee+' 文':''),'sleep'),hours<420?soft('睡足七小时 · 精力 100','sleep long'):'',fee&&s.cash<fee?soft('记账抵房钱','sleep work'):'')
}
