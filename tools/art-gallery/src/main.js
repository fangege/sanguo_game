import {createApp,reactive,computed,ref,onMounted,nextTick,onUnmounted,watch} from 'vue'
import {viewer} from './view.js'
import {render} from './template.js'
const offline=!!window.pack
import catalog from '../catalog.json'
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
createApp({render,setup(){
 const initial=Math.max(0,findId(items,location.hash.slice(1)))
 let sequence=1
 function makePane(id,tab=-1){return {id,tabs:tab<0?[]:[tab],selected:tab,ready:false,err:'',mode:0,cam:{angle:0,zoom:100,spin:false,wire:false},request:0}}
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
    return p
   })
   if(groups.every(g=>g.tabs.length)||groups.length===1){
    panes.splice(0,1,...groups);sequence=groups.length
    const requested=findId(items,location.hash.slice(1))
    let focus=panes[Math.max(0,Math.min(panes.length-1,Number(saved.active)||0))]
    if(requested>=0){focus=panes.find(p=>p.tabs.includes(requested))||focus;if(!focus.tabs.includes(requested))focus.tabs.push(requested);focus.selected=requested}
    activeId.value=focus.id
   }
  }
 }catch{}
 watch(()=>({active:panes.findIndex(p=>p.id===activeId.value),groups:panes.map(p=>({tabs:p.tabs.map(i=>items[i].id),selected:items[p.selected]?.id||''}))}),data=>{
  try{sessionStorage.setItem(workspaceKey,JSON.stringify(data))}catch{}
 },{deep:true,flush:'post'})

 const activePane=computed(()=>panes.find(p=>p.id===activeId.value)||panes[0])
 const ix=computed(()=>activePane.value.selected),cur=computed(()=>items[ix.value])
 const ready=computed(()=>activePane.value.ready),views=new Map(),savedViews=new Map()
 const drag=ref(null)
 function cache(p){if(!savedViews.has(p.id))savedViews.set(p.id,new Map());return savedViews.get(p.id)}
 function stash(p){const v=views.get(p.id);if(p.ready&&v&&p.selected>=0)cache(p).set(p.selected,{view:v.snapshot(),mode:p.mode})}
 function disposePane(p){p.request++;views.get(p.id)?.destroy();views.delete(p.id);savedViews.delete(p.id);p.ready=false}
 const allTabs=computed(()=>panes.flatMap(p=>p.tabs))
 const allRows=ref([]),showRefs=ref(false),showArchived=ref(false)
 const archived=computed(()=>allRows.value.filter(r=>cur.value?.references?.some(a=>a.id!==cur.value.id&&r.asset===a.id+'@v'+a.version)))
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
  p.ready=false;p.err=''
  if(index<0){disposePane(p);return}
  await nextTick()
  if(p.request!==request||!panes.includes(p))return
  try{
   let v=views.get(p.id)
   if(!v){const el=document.getElementById('view-'+p.id);if(!el)return;v=viewer(el,p.cam);views.set(p.id,v);v.init()}
   v.reset();p.mode=0
   const shown=await v.show(items[index])
   if(shown&&request===p.request){const state=cache(p).get(index);if(state){v.restore(state.view);p.mode=state.mode}p.ready=true}
  }catch(e){if(request===p.request)p.err='模型加载失败 · '+e.message}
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
 function pick(i,push=true){selectTab(activePane.value,i,push)}
 function closeTab(p,i){
  if(busy.value)return
  let at=p.tabs.indexOf(i);if(at<0)return
  const current=p.selected===i;if(current)stash(p)
  p.tabs.splice(at,1);cache(p).delete(i)
  if(!current)return
  if(p.tabs.length){p.selected=p.tabs[Math.min(at,p.tabs.length-1)];loadPanel(p);updateFocus(p);msg.value='';log.value=false;showRefs.value=false;showArchived.value=false}
  else if(panes.length>1){disposePane(p);panes.splice(panes.indexOf(p),1);updateFocus(panes[0])}
  else{p.selected=-1;disposePane(p);updateFocus(p)}
 }
 function closeAllTabs(){
  if(busy.value||!allTabs.value.length)return
  const keep=panes[0]
  for(const p of panes)disposePane(p)
  keep.tabs=[];keep.selected=-1;keep.err='';keep.mode=0
  panes.splice(1);drag.value=null;updateFocus(keep)
  msg.value='';log.value=false;showRefs.value=false;showArchived.value=false
 }
 function splitActive(){
  if(busy.value||panes.length>1||ix.value<0)return
  const left=panes[0],i=left.selected
  stash(left);const state=cache(left).get(i)
  panes.push(makePane('panel-'+(++sequence),i));const right=panes[1]
  if(state)cache(right).set(i,state)
  if(left.tabs.length>1){const at=left.tabs.indexOf(i);left.tabs.splice(at,1);left.selected=left.tabs[Math.max(0,at-1)];loadPanel(left)}
  updateFocus(right);loadPanel(right)
 }
 function mergePanes(){
  if(busy.value||panes.length!==2)return
  const keep=activePane.value,other=panes.find(p=>p!==keep)
  stash(other);for(const i of other.tabs){if(!keep.tabs.includes(i))keep.tabs.push(i);if(!cache(keep).has(i)&&cache(other).has(i))cache(keep).set(i,cache(other).get(i))}
  disposePane(other);panes.splice(panes.indexOf(other),1);updateFocus(keep)
 }
 function syncCamera(){
  const source=activePane.value,target=panes.find(p=>p!==source)
  if(source.ready&&target?.ready)views.get(target.id)?.restore(views.get(source.id).snapshot(),true)
 }
 function beginDrag(p,i,e){if(busy.value)return;drag.value={pane:p.id,index:i};e.dataTransfer.effectAllowed='move';e.dataTransfer.setData('text/plain',items[i].id)}
 function dropTab(p,i,e){
  e.preventDefault();const d=drag.value;drag.value=null
  if(!d||busy.value)return
  const source=panes.find(x=>x.id===d.pane);if(!source)return
  if(source===p){const from=p.tabs.indexOf(d.index),to=p.tabs.indexOf(i);if(from<0||from===to)return;p.tabs.splice(from,1);p.tabs.splice(to<0?p.tabs.length:to,0,d.index);return}
  stash(source);const state=cache(source).get(d.index);if(state)cache(p).set(d.index,state)
  selectTab(p,d.index);closeTab(source,d.index);updateFocus(p)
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
 return {...library,archived,showArchived,showRefs,refName,items,cur,ix,labels,status,refresh,warning,badge,ready,busy,msg,log,offline,pick,save,download,time,
 panes,activeId,activePane,allTabs,drag,updateFocus,selectTab,closeTab,closeAllTabs,splitActive,mergePanes,syncCamera,beginDrag,dropTab,loadPanel,change,invoke,
 full:()=>document.fullscreenElement?document.exitFullscreen():document.querySelector('main').requestFullscreen?.()}

}}).mount('#app')
