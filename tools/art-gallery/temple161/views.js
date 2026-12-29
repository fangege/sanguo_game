function templeViews(stage,div,restore,camera,ctrl){
 if(stage!==9&&stage!==10)return
 const select=div.querySelector('select'),mt=stage===9
 const sites=mt?[['大雄宝殿 · 三尊金身',0,-14,6,8.4,3.35],['弥勒殿 · 入山',0,28,2.09,4.8,2.45],['观音阁 · 松影',0,-50,8.41,6.9,3.28]]:[['大雄宝殿 · 白石造像',0,-25,.74,7.28,3.99],['三圣殿 · 弥勒',0,9,.44,5.1,2.71],['毗卢殿 · 罗汉',0,-64,.44,6.4,3.21],['大悲殿 · 观音',65,0,.74,8.5,4.07]]
 const group=document.createElement('optgroup');group.label='殿内近览'
 sites.forEach(([name],i)=>group.append(new Option(name,'hall'+i)))
 select.insertBefore(group,select.options[1])
 select.addEventListener('change',e=>{
  if(!select.value.startsWith('hall'))return
  e.stopImmediatePropagation()
  let v=select.value,[name,x,z,y,d,h]=sites[+v.slice(4)]
  ctrl.maxPolarAngle=Math.PI*.586;restore({kaifu:true,stage,currentView:1,walking:false,camera:[x,y+h*.7,z+d],aim:[x,y+h,z-1]})
  camera.zoom=Math.min(.75,.54*camera.aspect);camera.updateProjectionMatrix();ctrl.maxPolarAngle=Math.PI*.586
  div.querySelectorAll('[data-view]').forEach(n=>n.setAttribute('aria-pressed','false'))
  select.value=v;select.blur()
  div.querySelector('.ktip').innerHTML='<b>'+name+'</b>拖动环看，滚轮缩放。选择「漫游」或导览中的步行地点继续行走。'
 },true)
}
