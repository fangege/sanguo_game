import * as THREE from 'three'
import {start} from './winter/start.js'
import {loc} from './walk.js'
import {wardrobe} from './cast.js'
import {exploreStage} from './roam.js'
import {unpackModel} from './assemble.mjs'
import {useMotion} from './motion.js'
import {createApp,reactive,computed,ref,onMounted,nextTick,onUnmounted,watch} from 'vue'
import {templeViewer} from './kaifu-view.js'
import {valleyViewer} from './valley.js'
import {viewer} from './view.js'
import {render} from './template.js'
const offline=!!window.pack
import records from '../catalog.json'
import {withMawangdui} from './mawangdui-record.mjs'
import {mawangdui} from './mawangdui.js'
const catalog=withMawangdui(records)
import {useCatalog,findId} from './folders.js'
const items=reactive(catalog.map((o,index)=>({...o,index,key:o.id+'@v'+o.version,note:'',history:[],state:'pending'})))
const labels={pending:'待审核',revise:'需修改',approved:'已通过'}
const endpoint='/_gallery/history-v2'
function unpack(payload){
 const list=Array.isArray(payload)?payload:payload?.reviews??payload?.results??payload?.data
 if(payload?.error||payload?.success===false||!Array.isArray(list)||!list.every(r=>
  r&&typeof r.asset==='string'&&Number.isSafeInteger(r.seq)&&r.seq>0&&
  ['revise','approved'].includes(r.state)&&typeof r.note==='string'&&typeof r.updated==='string'
 ))throw Error('审核数据格式异常')
 return list.slice().sort((a,b)=>b.seq-a.seq)
}
async function readResponse(r){
 if(!r.ok)throw Error([401,403].includes(r.status)?'请刷新页面确认设备授权':'审核服务暂不可用')
 return unpack(await r.json())
}
if(location.search.includes('zhuxi')||window.ZXoffline){
 start({scene:valleyViewer,mode:exploreStage,vec:loc,Group:THREE.Group,Mesh:THREE.Mesh,box:THREE.BoxGeometry,sphere:THREE.SphereGeometry,cylinder:THREE.CylinderGeometry,rock:THREE.DodecahedronGeometry,mat:THREE.MeshLambertMaterial,basic:THREE.MeshBasicMaterial,people:wardrobe,inst:THREE.InstancedMesh,obj:THREE.Object3D,color:THREE.Color,scaleX:.08182,scaleZ:.08312})
}else createApp({render,setup(){
 const initial=Math.max(0,findId(items,location.hash.slice(1)))
 let sequence=1
 function makePane(id,tab=-1){return {id,lod:0,member:0,motion:null,tabs:tab<0?[]:[tab],selected:tab,ready:false,err:'',mode:0,cam:{angle:0,zoom:100,spin:false,wire:false},request:0,colors:{},paletteRows:[],paletteOpen:false,paletteTarget:'',schemeName:'',schemeChoice:''}}
 const workspaceKey='sanguo.gallery.workspace.v1'
 const panes=reactive([makePane('panel-1',initial)]),activeId=ref('panel-1')
 try{
  const saved=JSON.parse(sessionStorage.getItem(workspaceKey)||'null')
  if(saved&&Array.isArray(saved.groups)&&saved.groups.length>=1&&saved.groups.length<=2){
   const groups=saved.groups.map((g,n)=>{
    const p=makePane('panel-'+(n+1))
    if(!Array.isArray(g.tabs))throw Error('invalid tabs')
    p.tabs=[...new Set(g.tabs.map(id=>findId(items,id)).filter(i=>i>=0))]
    const selected=findId(items,g.selected||'')
    p.selected=p.tabs.includes(selected)?selected:p.tabs[0]??-1
    if(g.colors&&typeof g.colors==='object')for(const i of p.tabs){const id=items[i].id;const v=g.colors[id];if(v&&typeof v==='object')p.colors[id]=Object.fromEntries(Object.entries(v).filter(([k,c])=>k.length<100&&typeof c==='string'&&/^#[a-f0-9]{6}$/i.test(c)).slice(0,512))}
    return p
   })
   if(groups.every(g=>g.tabs.length)||groups.length===1){
    panes.splice(0,1,...groups);sequence=groups.length
    const requested=findId(items,location.hash.slice(1))
    let focus=panes[Math.max(0,Math.min(panes.length-1,Number(saved.active)||0))]
    if(requested>=0){focus=focus.tabs.includes(requested)?focus:panes.find(p=>p.tabs.includes(requested))||focus;if(!focus.tabs.includes(requested))focus.tabs.push(requested);focus.selected=requested}
    activeId.value=focus.id
   }
  }
 }catch{}
 watch(()=>({active:panes.findIndex(p=>p.id===activeId.value),groups:panes.map(p=>({tabs:p.tabs.map(i=>items[i].id),selected:items[p.selected]?.id||'',colors:p.colors}))}),data=>{
  try{sessionStorage.setItem(workspaceKey,JSON.stringify(data))}catch{}
 },{deep:true,flush:'post'})

 const activePane=computed(()=>panes.find(p=>p.id===activeId.value)||panes[0])
 const ix=computed(()=>activePane.value.selected),cur=computed(()=>items[ix.value])
 const ready=computed(()=>activePane.value.ready),views=new Map(),savedViews=new Map()
 const motion=useMotion(panes,views)
 const drag=ref(null)
 function cache(p){if(!savedViews.has(p.id))savedViews.set(p.id,new Map());return savedViews.get(p.id)}
 function stash(p){const v=views.get(p.id);if(p.ready&&v&&p.selected>=0)cache(p).set(p.selected,{view:v.snapshot(),member:p.member,lod:p.lod,mode:p.mode,motion:p.motion?{...p.motion}:null})}
 function disposePane(p){motion.detach(p);motion.linked.value=false;p.request++;views.get(p.id)?.destroy();views.delete(p.id);savedViews.delete(p.id);p.ready=false}
 const allTabs=computed(()=>panes.flatMap(p=>p.tabs))
 const allRows=ref([]),showRefs=ref(false),showArchived=ref(false)
 const archived=computed(()=>allRows.value.filter(r=>cur.value?.references?.some(a=>r.asset!==cur.value.key&&r.asset===a.id+'@v'+a.version)))
 function refName(r){return cur.value?.references?.find(a=>r.asset===a.id+'@v'+a.version)?.name||r.asset}
 const msg=ref(''),busy=ref(false),log=ref(false)
 function apply(it,h){it.history=h;it.state=h[0]?.state||'pending';it.note=h[0]?.note||''}
 const library=useCatalog({items,cur,offline,ready,busy,pick})
 const localKey='sg-art-offline-v1'
 const status=ref('loading'),warning=ref('')
 async function refresh(){
  status.value='loading';warning.value='';msg.value=''
  try{
   const rows=offline?unpack(JSON.parse(localStorage.getItem(localKey)??'[]')):
     await readResponse(await fetch(endpoint,{cache:'no-store',signal:AbortSignal.timeout(12000)}))
   allRows.value=rows
   items.forEach(it=>{
    const draft=it.note,edited=draft!==(it.history[0]?.note??'')
    apply(it,rows.filter(r=>r.asset===it.key))
    if(edited)it.note=draft
   })
   status.value='ok'
  }catch(e){
   status.value='error'
   warning.value=offline?'本机审核记录无法读取，已保留原数据。':'审核记录暂时无法读取。可继续查看模型。'
  }
 }
 onMounted(async()=>{await Promise.all(panes.map(p=>loadPanel(p)));if(cur.value)library.syncPick();await refresh()})
 onUnmounted(()=>{for(const p of panes)disposePane(p)})
 function updateFocus(p,push=true){
  if(busy.value)return false
  const previous=cur.value?.id;activeId.value=p.id
  if(push&&p.selected>=0&&location.hash.slice(1)!==items[p.selected].id)location.hash=items[p.selected].id
  else if(push&&p.selected<0)history.replaceState(null,'',location.pathname+location.search)
  if(previous!==cur.value?.id){msg.value='';log.value=false;showRefs.value=false;showArchived.value=false}
  nextTick(()=>{const bar=document.querySelector('[data-pane="'+p.id+'"] .editor-tabs'),tab=bar?.querySelector('.editor-tab.selected');if(bar&&tab){const a=bar.getBoundingClientRect(),b=tab.getBoundingClientRect();if(b.right>a.right)bar.scrollLeft+=b.right-a.right;else if(b.left<a.left)bar.scrollLeft+=b.left-a.left}})
  return true
 }
 async function loadPanel(p){
  const request=++p.request,index=p.selected
  motion.detach(p);p.ready=false;p.err='';p.paletteRows=[]
  if(index<0){disposePane(p);return}
  await nextTick()
  if(p.request!==request||!panes.includes(p))return
  try{
   let v=views.get(p.id)
   const valley=['SCENE-001','SCENE-002','SCENE-003','SCENE-004','SCENE-005','SCENE-006'].includes(items[index].id)
   if(v&&(valley||v.isValley)){v.destroy();views.delete(p.id);v=null}
   if(!v){const el=document.getElementById('view-'+p.id);if(!el)return;const id=items[index].id,stage={'SCENE-003':10,'SCENE-004':8,'SCENE-005':9}[id]
    v=id==='SCENE-006'?mawangdui(el,p.cam):stage?templeViewer(el,p.cam,null,stage):(valley?valleyViewer:viewer)(el,p.cam,id);views.set(p.id,v);v.init()}
   v.reset();p.mode=0
   const state=cache(p).get(index)
   p.lod=state?.lod??0;p.member=state?.member??0
   const shown=await v.show(items[index],p.lod,p.member)
   if(shown&&request===p.request){if(state?.view){v.restore(state.view);p.mode=state.mode}p.paletteRows=v.paletteRows();p.paletteTarget=p.paletteRows.find(x=>x.id==='roof')?.id||p.paletteRows[0]?.id||'';p.schemeChoice='';p.schemeName='';v.applyPalette(p.colors[items[index].id]||{});p.ready=true;motion.attach(p,v,state?.motion)}
  }catch(e){if(request===p.request)p.err='模型加载失败 · '+e.message}
 }
 function changeExhibit(p,key,value){
  if(!p.ready)return
  stash(p)
  const state=cache(p).get(p.selected)
  state[key]=Number(value)
  if(key==='member')state.motion=null
  loadPanel(p)
 }
 function badge(it){return status.value==='ok'?labels[it.state]:status.value==='error'?'未同步':'读取中'}
 function selectTab(p,i,push=true){
  if(busy.value||!items[i])return
  const previous=cur.value?.id
  if(!p.tabs.includes(i))p.tabs.push(i)
  if(p.selected!==i){stash(p);p.selected=i;p.ready=false;loadPanel(p)}
  else if(!p.ready&&p.err)loadPanel(p)
  updateFocus(p,push)
  if(previous!==cur.value?.id){msg.value='';log.value=false;showRefs.value=false;showArchived.value=false}
 }
 function pick(i,push=true,member=-1){
  const p=activePane.value
  if(member>=0&&p.selected!==i){
   const state=cache(p).get(i)||{}
   cache(p).set(i,{...state,member,motion:null})
  }else if(member>=0&&member!==p.member)changeExhibit(p,'member',member)
  selectTab(p,i,push)
 }
 function closeTab(p,i){
  if(busy.value)return
  let at=p.tabs.indexOf(i);if(at<0)return
  const current=p.selected===i;if(current)stash(p)
  p.tabs.splice(at,1);cache(p).delete(i);delete p.colors[items[i].id]
  if(!current)return
  if(p.tabs.length){p.selected=p.tabs[Math.min(at,p.tabs.length-1)];loadPanel(p);updateFocus(p);msg.value='';log.value=false;showRefs.value=false;showArchived.value=false}
  else if(panes.length>1){disposePane(p);panes.splice(panes.indexOf(p),1);updateFocus(panes[0])}
  else{p.selected=-1;disposePane(p);updateFocus(p)}
 }
 function closeAllTabs(){
  if(busy.value||!allTabs.value.length)return
  const keep=panes[0]
  for(const p of panes)disposePane(p)
  keep.tabs=[];keep.colors={};keep.paletteRows=[];keep.selected=-1;keep.err='';keep.mode=0
  panes.splice(1);drag.value=null;updateFocus(keep)
  msg.value='';log.value=false;showRefs.value=false;showArchived.value=false
 }
 function splitActive(){
  if(busy.value||panes.length>1||ix.value<0)return
  const left=panes[0],i=left.selected
  stash(left);const state=cache(left).get(i)
  panes.push(makePane('panel-'+(++sequence),i));const right=panes[1]
  if(state)cache(right).set(i,state);right.colors[items[i].id]={...(left.colors[items[i].id]||{})}
  if(left.tabs.length>1){const at=left.tabs.indexOf(i);left.tabs.splice(at,1);delete left.colors[items[i].id];left.selected=left.tabs[Math.max(0,at-1)];loadPanel(left)}
  updateFocus(right);loadPanel(right)
 }
 function mergePanes(){
  if(busy.value||panes.length!==2)return
  const keep=activePane.value,other=panes.find(p=>p!==keep)
  if(other.tabs.some(i=>keep.tabs.includes(i)&&JSON.stringify(keep.colors[items[i].id]||{})!==JSON.stringify(other.colors[items[i].id]||{}))&&!confirm('合并将保留活动侧配色；另一侧不同配色请先保存为方案。确定合并？'))return
  stash(other);for(const i of other.tabs){if(!keep.tabs.includes(i)){keep.tabs.push(i);keep.colors[items[i].id]={...(other.colors[items[i].id]||{})}};if(!cache(keep).has(i)&&cache(other).has(i))cache(keep).set(i,cache(other).get(i))}
  disposePane(other);panes.splice(panes.indexOf(other),1);updateFocus(keep)
 }
 function syncCamera(){
  const source=activePane.value,target=panes.find(p=>p!==source)
  if(source.ready&&target?.ready){
   const a=views.get(source.id),b=views.get(target.id)
   if(a.isValley&&b.isValley&&items[source.selected].id===items[target.selected].id){target.mode=source.mode;b.mode(source.mode)}
   b.restore(a.snapshot(),true)
  }
 }
 function beginDrag(p,i,e){if(busy.value)return;drag.value={pane:p.id,index:i};e.dataTransfer.effectAllowed='move';e.dataTransfer.setData('text/plain',items[i].id)}
 function dropTab(p,i,e){
  e.preventDefault();const d=drag.value;drag.value=null
  if(!d||busy.value)return
  const source=panes.find(x=>x.id===d.pane);if(!source)return
  if(source===p){const from=p.tabs.indexOf(d.index),to=p.tabs.indexOf(i);if(from<0||from===to)return;p.tabs.splice(from,1);p.tabs.splice(to<0?p.tabs.length:to,0,d.index);return}
  if(p.tabs.includes(d.index)&&!confirm('目标标签已有同款模型，是否以拖入侧配色覆盖？'))return
  stash(source);const state=cache(source).get(d.index);if(state)cache(p).set(d.index,state);p.colors[items[d.index].id]={...(source.colors[items[d.index].id]||{})}
  selectTab(p,d.index);if(p.selected===d.index&&p.ready)views.get(p.id)?.applyPalette(p.colors[items[d.index].id]);closeTab(source,d.index);updateFocus(p)
 }
 const presets=[['蓝','#2854c3'],['红','#ab3736'],['绿','#48834d'],['金','#c99b42'],['紫','#8056a5'],['黑','#343a44']]
 const schemeKey='sanguo.gallery.color-schemes.v1'
 const schemes=ref({})
 const schemeNotice=ref('')
 try{const data=JSON.parse(localStorage.getItem(schemeKey)||'{}');if(data&&typeof data==='object')schemes.value=data}catch{}
 function paletteColors(p){return p.colors[items[p.selected]?.id]||{}}
 function setColor(p,id,color){if(!p.ready||!p.paletteRows.some(x=>x.id===id)||!/^#[0-9a-f]{6}$/i.test(color))return
  const next={...paletteColors(p)},row=p.paletteRows.find(x=>x.id===id)
  if(color.toLowerCase()===row.original.toLowerCase())delete next[id];else next[id]=color.toLowerCase()
  p.colors[items[p.selected].id]=views.get(p.id).applyPalette(next);p.schemeChoice=''
 }
 function resetColors(p){if(!p.ready)return;p.colors[items[p.selected].id]=views.get(p.id).applyPalette({});p.schemeChoice=''}
 function preset(p,color){if(!p.ready)return;const keys=p.paletteTarget==='roof'?['roof','flag'].filter(k=>p.paletteRows.some(r=>r.id===k)):[p.paletteTarget];for(const k of keys)setColor(p,k,color)}
 function compareColors(p){
  if(busy.value||!p.ready)return
  const index=p.selected,id=items[index].id;stash(p);const state=cache(p).get(index)
  let target=panes.find(x=>x!==p)
  if(!target){target=makePane('panel-'+(++sequence),index);panes.push(target);target=panes[panes.length-1]}
  else if(target.tabs.includes(index)&&JSON.stringify(target.colors[id]||{})!==JSON.stringify(p.colors[id]||{})&&!confirm('另一侧已有此模型的不同配色。是否以当前配色覆盖？'))return
  if(state)cache(target).set(index,state)
  if(p.motion)motion.linked.value=true
  target.colors[id]={...paletteColors(p)};target.paletteOpen=true;p.paletteOpen=true
  selectTab(target,index);if(target.ready)views.get(target.id)?.applyPalette(target.colors[id]);else if(!target.request)loadPanel(target)
  if(target.ready&&p.motion){motion.linked.value=false;motion.control(p,'sync')}
  updateFocus(target)
 }
 function schemeNames(p){return Object.keys(schemes.value[items[p.selected]?.id]||{}).sort()}
 function saveScheme(p){const name=p.schemeName.trim();if(!name||name.length>40||['__proto__','constructor','prototype'].includes(name)||!p.ready)return
  const id=items[p.selected].id,old=schemes.value[id]||{}
  if(Object.hasOwn(old,name)&&!confirm('覆盖同名配色方案？'))return
  const next={...schemes.value,[id]:{...old,[name]:{...paletteColors(p)}}}
  try{localStorage.setItem(schemeKey,JSON.stringify(next));schemes.value=next;p.schemeChoice=name;schemeNotice.value='已保存至本浏览器'}catch{schemeNotice.value='保存失败：本地存储不可用'}
 }
 function loadScheme(p){const value=schemes.value[items[p.selected]?.id]?.[p.schemeChoice];if(!value||!p.ready)return;p.colors[items[p.selected].id]=views.get(p.id).applyPalette(value)}
 function deleteScheme(p){const id=items[p.selected]?.id,name=p.schemeChoice;if(!name||!Object.hasOwn(schemes.value[id]||{},name)||!confirm('删除配色方案「'+name+'」？'))return
  const list={...schemes.value[id]};delete list[name];const next={...schemes.value,[id]:list}
  try{localStorage.setItem(schemeKey,JSON.stringify(next));schemes.value=next;p.schemeChoice='';schemeNotice.value='已删除本地方案'}catch{schemeNotice.value='删除失败：本地存储不可用'}
 }
 function change(p,i){if(!p.ready)return;p.mode=i;views.get(p.id)?.mode(i)}
 function invoke(p,method,...args){if(p.ready)return views.get(p.id)?.[method](...args)}
 async function save(state){
  if(!ready.value||!cur.value||busy.value||status.value!=='ok')return
  const o=cur.value,note=o.note.trim()
  if(state==='revise'&&!note){msg.value='请先填写修改意见';return}
  if(!confirm('将「'+o.name+'」V'+o.version+' 标记为「'+labels[state]+'」？'))return
  busy.value=true
  try{
   const row={asset:o.key,state,note,base:o.history[0]?.seq||0}
   if(offline){
    apply(o,[{...row,updated:new Date().toISOString(),seq:Date.now()},...o.history])
    allRows.value=[...o.history,...allRows.value.filter(r=>r.asset!==o.key)]
    try{localStorage.setItem(localKey,JSON.stringify(allRows.value));msg.value='已在本机保存'}catch{msg.value='本机禁用存储，请导出记录'}
   }else{
    const r=await fetch(endpoint,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(row)})
    if(r.status===409)throw Error('其他设备已更新记录，请重试并核对')
    const history=await readResponse(r)
    const latest=history[0]
    if(!latest||history.some(r=>r.asset!==o.key)||latest.seq<=row.base||latest.state!==state||latest.note!==note)
     throw Error('无法确认保存结果')
    apply(o,history);allRows.value=[...history,...allRows.value.filter(r=>r.asset!==o.key)];msg.value='审核已记录'
   }
  }catch(e){
   status.value='error'
   warning.value=e.message.startsWith('其他设备')?e.message:'提交结果未确认，请先重新读取记录再核对。'
  }finally{busy.value=false}
 }
 function download(){
  const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([JSON.stringify(allRows.value,null,2)],{type:'application/json'}));a.download='sanguo-reviews.json';a.click();setTimeout(()=>URL.revokeObjectURL(a.href),3000)
 }
 function time(str){return new Date(str.includes('T')?str:str.replace(' ','T')+'Z').toLocaleString('zh-CN',{hour12:false})}
 async function exportModel(){
  const m=cur.value
  if(!offline||!m?.portrait)return
  try{
   const url=URL.createObjectURL(new Blob([await unpackModel(window.pack,m)],{type:'model/gltf-binary'}))
   const a=document.createElement('a')
   a.href=url;a.download=m.id+'.glb';a.click()
   setTimeout(()=>URL.revokeObjectURL(url),30000)
  }catch{msg.value='模型导出失败，请重新打开离线包'}
 }
 return {changeExhibit,exportModel,linked:motion.linked,control:motion.control,...library,archived,showArchived,showRefs,refName,items,cur,ix,labels,status,refresh,warning,badge,ready,busy,msg,log,offline,pick,save,download,time,
 panes,activeId,activePane,allTabs,drag,updateFocus,selectTab,closeTab,closeAllTabs,splitActive,mergePanes,syncCamera,beginDrag,dropTab,loadPanel,change,invoke,presets,paletteColors,setColor,resetColors,preset,compareColors,schemeNames,saveScheme,loadScheme,deleteScheme,schemeNotice,
 full:()=>document.fullscreenElement?document.exitFullscreen():document.querySelector('main').requestFullscreen?.()}

}}).mount('#app')

