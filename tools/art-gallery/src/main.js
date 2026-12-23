import {createApp,reactive,computed,ref,onMounted} from 'vue'
import {viewer} from './view.js'
import {render} from './template.js'
const offline=!!window.pack
const items=reactive([
 {id:'CITY-001',name:'重檐城门',desc:'石砌拱券托起两层飞檐，朱栏与双旗标出城门主轴。',check:'检查门洞通行宽度、屋脊线和门扇开合角度。'},
 {id:'CITY-002',name:'雉堞城墙',desc:'青灰长墙配连续垛口，端部设一座小型值守楼。',check:'检查墙体两端的拼接、箭孔间隔和垛口高度。'},
 {id:'CITY-003',name:'烽火瞭望塔',desc:'赭色台身向上收分，四面设望窗，外侧搭木梯。',check:'检查木梯与平台衔接、远景旗帜和塔身比例。'}
].map(o=>({...o,key:o.id+'@v1',note:'',history:[],state:'pending'})))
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
 const ix=ref(Math.max(0,items.findIndex(o=>o.id===location.hash.slice(1)))),cur=computed(()=>items[ix.value])
 const mode=ref(0),err=ref(''),ready=ref(false),cam=reactive({angle:0,zoom:100}),msg=ref(''),busy=ref(false),log=ref(false)
 function apply(it,h){it.history=h;it.state=h[0]?.state||'pending';it.note=h[0]?.note||''}
 const localKey='sg-art-offline-v1'
 const status=ref('loading'),warning=ref('')
 async function refresh(){
  status.value='loading';warning.value='';msg.value=''
  try{
   const rows=offline?unpack(JSON.parse(localStorage.getItem(localKey)??'[]')):
     await readResponse(await fetch(endpoint,{cache:'no-store',signal:AbortSignal.timeout(12000)}))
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
   await view.init(items)
   view.show(ix.value);ready.value=true
  }catch(e){err.value='模型加载失败 · '+e.message;console.error(e);return}
  await refresh()
 })
 function badge(it){return status.value==='ok'?labels[it.state]:status.value==='error'?'未同步':'读取中'}
 function pick(i){if(!ready.value||busy.value)return;ix.value=i;location.hash=cur.value.id;view.show(i);msg.value='';log.value=false}
 async function save(state){
  if(!ready.value||busy.value||status.value!=='ok')return
  const o=cur.value,note=o.note.trim()
  if(state==='revise'&&!note){msg.value='请先填写修改意见';return}
  if(!confirm('将「'+o.name+'」V1 标记为「'+labels[state]+'」？'))return
  busy.value=true
  try{
   const row={asset:o.key,state,note,base:o.history[0]?.seq||0}
   if(offline){
    apply(o,[{...row,updated:new Date().toISOString(),seq:Date.now()},...o.history])
    try{localStorage.setItem(localKey,JSON.stringify(items.flatMap(i=>i.history)));msg.value='已在本机保存'}catch{msg.value='本机禁用存储，请导出记录'}
   }else{
    const r=await fetch(endpoint,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(row)})
    if(r.status===409)throw Error('其他设备已更新记录，请重试并核对')
    const history=await readResponse(r)
    const latest=history[0]
    if(!latest||history.some(r=>r.asset!==o.key)||latest.seq<=row.base||latest.state!==state||latest.note!==note)
     throw Error('无法确认保存结果')
    apply(o,history);msg.value='审核已记录'
   }
  }catch(e){
   status.value='error'
   warning.value=e.message.startsWith('其他设备')?e.message:'提交结果未确认，请先重新读取记录再核对。'
  }finally{busy.value=false}
 }
 function download(){
  const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([JSON.stringify(items.flatMap(i=>i.history),null,2)],{type:'application/json'}));a.download='sanguo-reviews.json';a.click();setTimeout(()=>URL.revokeObjectURL(a.href),3000)
 }
 function time(str){return new Date(str.includes('T')?str:str.replace(' ','T')+'Z').toLocaleString('zh-CN',{hour12:false})}
 return {items,cur,ix,labels,status,refresh,warning,badge,mode,cam,err,ready,busy,msg,log,offline,pick,save,download,time,
 change:i=>{mode.value=i;view.mode(i)},look:i=>view.look(i),zoom:v=>view.zoom(v),spin:()=>cam.spin=view.spin(),wire:()=>view.edges(),light:()=>view.light(),full:()=>document.fullscreenElement?document.exitFullscreen():document.querySelector('main').requestFullscreen?.()}
}}).mount('#app')
