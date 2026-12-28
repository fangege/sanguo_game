// Add the procedural exhibition without redistributing the private catalog.
export function withMawangdui(records){
 const a=records.filter(o=>o.id!=='SCENE-006').map(o=>o.id==='SCENE-002'?{...o,version:Math.max(39,o.version),desc:'在马王堆封土前按 E 进入盗洞，或从访古菜单直达一号汉墓。'+o.desc}:o)
 for(const [j,o] of a.entries()){
  if(o.id==='CS-124')a[j]={...o,version:Math.max(o.version,2),name:'旅人 · 青衫书生与学子',
   desc:'玩家为独立造型，青衫交领，身背书箱。选择旅人预览走、跑、跳、持刀和挥砍。其他学子保留原造型。',
   check:'切换动作和精度，可暂停拖动进度。长沙府漫游中按空格跳跃，K 持刀或收刀，J 挥砍。'}
  if(['SCENE-003','SCENE-004','SCENE-005'].includes(o.id))a[j]={...o,version:Math.max(o.version,2)}
 }
 const i=a.findLastIndex(o=>o.id.startsWith('SCENE-'))
 a.splice(i+1,0,{id:'SCENE-006',name:'马王堆一号汉墓',folder:'山水场景',version:6,procedural:true,
  desc:'循灯下行，白发的辛追悬在中央棺盖上方。走到井椁旁，按 F 或点「与辛追交谈」。也可直达井椁，或切换剖面逐层查看封护和套棺。',
  check:'WASD 行走，拖动转向，按 E 近看。幽魂、对白、盗洞与灯火为游戏虚构，考古结构请看剖面。可从长沙府进入并返回原位。',
  themes:['classic'],usage:[{theme:'classic',context:'长沙府 · 访古与漫游',source:'独立三维考古展示'}],references:[]})
 return a
}
