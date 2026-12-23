import {createApp,reactive,computed,ref,onMounted} from 'vue'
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
let view
createApp({render,setup(){
 const ix=ref(Math.max(0,findId(items,location.hash.slice(1)))),cur=computed(()=>items[ix.value])
 const allRows=ref([]),showRefs=ref(false),showArchived=ref(false)
 const archived=computed(()=>allRows.value.filter(r=>cur.value.references?.some(a=>a.id!==cur.value.id&&r.asset===a.id+'@v'+a.version)))
 function refName(r){return cur.value.references?.find(a=>r.asset===a.id+'@v'+a.version)?.name||r.asset}
 const mode=ref(0),err=ref(''),ready=ref(false),cam=reactive({angle:0,zoom:100}),msg=ref(''),busy=ref(false),log=ref(false)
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
 onMounted(async()=>{
  try{
   view=viewer(document.querySelector('#view'),cam)
   view.init();await loadModel();library.syncPick()
  }catch(e){err.value='模型加载失败 · '+e.message;console.error(e);return}
  await refresh()
 })
 let modelRequest=0
 async function loadModel(){
  if(!view)return
  const request=++modelRequest;ready.value=false;err.value=''
  try{if(await view.show(cur.value)&&request===modelRequest)ready.value=true}
  catch(e){if(request===modelRequest)err.value='模型加载失败 · '+e.message}
 }
 function badge(it){return status.value==='ok'?labels[it.state]:status.value==='error'?'未同步':'读取中'}
 function pick(i,push=true){
  if(busy.value||!items[i])return
  ix.value=i
  if(push)location.hash=cur.value.id
  loadModel()
  msg.value='';log.value=false;showRefs.value=false;showArchived.value=false
 }
 async function save(state){
  if(!ready.value||busy.value||status.value!=='ok')return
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
 return {...library,archived,showArchived,showRefs,refName,items,cur,ix,labels,status,refresh,warning,badge,mode,cam,err,ready,busy,msg,log,offline,pick,save,download,time,
 change:i=>{mode.value=i;view.mode(i)},look:i=>view.look(i),zoom:v=>view.zoom(v),spin:()=>cam.spin=view.spin(),wire:()=>view.edges(),light:()=>view.light(),full:()=>document.fullscreenElement?document.exitFullscreen():document.querySelector('main').requestFullscreen?.()}
}}).mount('#app')
