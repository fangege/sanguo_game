// Add the procedural exhibition without redistributing the private catalog.
export function withMawangdui(records){
 const a=records.filter(o=>o.id!=='SCENE-006').map(o=>o.id==='SCENE-002'?{...o,version:Math.max(34,o.version),desc:'在马王堆封土前按 E 观展，或从访古菜单直达一号汉墓。'+o.desc}:o)
 const i=a.findLastIndex(o=>o.id.startsWith('SCENE-'))
 a.splice(i+1,0,{id:'SCENE-006',name:'马王堆一号汉墓',folder:'山水场景',version:1,procedural:true,
  desc:'辛追墓的三维考古剖面。循北侧墓道观察四级收分，逐层查看封护材料、杉木井椁与四重套棺。',
  check:'转动模型、缩放细看。分区陈列和纹样为示意。可从长沙府进入并返回原位。',
  themes:['classic'],usage:[{theme:'classic',context:'长沙府 · 访古与漫游',source:'独立三维考古展示'}],references:[]})
 return a
}
