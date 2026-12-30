function seekPlant(k){
 if(!W.forage(k)||me().ride)return
 if(Math.abs(s.pos[0]-923)<2.1&&Math.abs(s.pos[1]-584.95)<1.14)return note('先走出正门再找山货')
 for(const p of W.nearby(s,k)){
  if(W.dist(p,s.pos)<1.45){cancelWalk();close();return note('就在脚边 · 按 E 采集')}
  let route=routes.plan(s,k,p)
  if(!route||W.dist(route.at(1).p,p)>1.45)continue
  cancelWalk();trip=me().path=route;me().travel=0;goalKey='';close()
  note('去找'+W.items[k][0]+' · 按 E 停步')
  return
 }
 note('附近没有可采的'+W.items[k][0]+'，换个地方走走吧')
}
function marketTrail(){
 let fruit=W.price(s,'fruit'),wild=W.price(s,'wild'),amt=W.quote(s,['fruit','wild'])
 return '<div class="trail171">'+['fruit','wild'].map(k=>soft(sprite(k)+'找'+W.items[k][0],':seek '+k)).join('')+
 b('去东屯渡集',':walk-town')+'</div>'+tip('野果 '+fruit+' 文／枚　野菜 '+wild+' 文／份'+(amt?'　·　包里共值 '+amt+' 文':'　·　走近按 E 采集'))
}
