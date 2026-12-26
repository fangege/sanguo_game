import {nextTick,ref,computed,onMounted,onUnmounted,watch} from 'vue'
const clean=s=>s.normalize('NFKC').trim().toUpperCase().replace(/[\s_‐‑–—-]/g,'')
const endpoint='/_gallery/folders',storage='sanguo.gallery.folders.v1'
export const findId=(items,hash)=>items.findIndex(m=>clean(m.id)===clean(hash)||m.references?.some(r=>clean(r.id)===clean(hash)||clean(r.source)===clean(hash)))
export function useCatalog({items,cur,offline,ready,busy,pick}){
 const themeNames={classic:'青绿沙盘',hero:'英雄纪元',scroll:'千里江山',changsha:'长沙府'}
 const search=ref(''),editing=ref(false),path=ref(''),folderError=ref(''),notice=ref(''),loaded=ref(false)
 let timer
 const folders=computed(()=>{
  const all=new Map()
  for(const it of items){
   const parts=it.folder.split('/')
   parts.forEach((_,k)=>{
    const p=parts.slice(0,k+1).join('/')
    all.set(p,(all.get(p)||0)+1)
   })
  }
  return [...all].sort(([a],[b])=>a.localeCompare(b,'zh-CN')).map(([name,n])=>({name,n}))
 })
 const treeKey='sanguo.gallery.tree.v1'
 const groups=[...Object.entries(themeNames),['shared','跨主题共用'],['archive','旧馆藏']]
 const categoryOrder=['城市','人物','兵种','关隘','港口','环境','资源设施','船只','六角战场','城市建筑']
 function category(m){
  const [top,sub]=m.folder.split('/')
  if(top==='长沙府'&&sub)return sub
  if(top==='地图环境')return ['资源设施','船只'].includes(sub)?sub:'环境'
  return ({地图城市:'城市',武将模型:'人物',地图关隘:'关隘',地图港口:'港口',六角战场:'六角战场',城市建筑:'城市建筑'})[top]||m.folder
 }
 const shown=computed(()=>{
  const q=clean(search.value)
  return items.filter(m=>!q||[m.name,m.id,m.folder,category(m),...m.themes.map(t=>themeNames[t]),m.themes.includes('hero')?'英雄战纪':'',m.themes.length>1?'跨主题共用':'',m.themes.length?'':'旧馆藏',...(m.references||[]).flatMap(r=>[r.name,r.id,r.source,r.folder]),...m.usage.flatMap(u=>[u.context,u.source,...(u.entities||[]).flatMap(r=>[r.name,r.source])])].some(s=>clean(s||'').includes(q)))
 })
 const tree=computed(()=>groups.map(([id,label])=>{
  const categories=new Map()
  for(const m of shown.value){
   const use=id==='shared'?m.themes.length>1:id==='archive'?!m.themes.length:m.themes.includes(id)
   if(!use)continue
   const name=category(m)
   if(!categories.has(name))categories.set(name,[])
   categories.get(name).push(m)
  }
  const branches=[...categories].map(([name,models])=>({key:id+'/'+name,name,models})).sort((a,b)=>{
   const rank=n=>categoryOrder.includes(n)?categoryOrder.indexOf(n):categoryOrder.length
   return rank(a.name)-rank(b.name)||a.name.localeCompare(b.name,'zh-CN')
  })
  return {id,label,key:id,branches,count:branches.reduce((n,b)=>n+b.models.length,0)}
 }).filter(g=>g.count))
 const expanded=ref(new Set()),searchClosed=ref(new Set())
 try{const stored=JSON.parse(sessionStorage.getItem(treeKey)||'[]');if(Array.isArray(stored))expanded.value=new Set(stored.filter(s=>typeof s==='string'))}catch{}
 watch(expanded,values=>{try{sessionStorage.setItem(treeKey,JSON.stringify([...values]))}catch{}},{deep:true})
 const activePath=ref('')
 function isOpen(key){return search.value.trim()?!searchClosed.value.has(key):expanded.value.has(key)}
 function toggle(key){
  const set=search.value.trim()?searchClosed.value:expanded.value
  if(set.has(key))set.delete(key);else set.add(key)
 }
 function collapseAll(){
  if(search.value.trim())searchClosed.value=new Set(tree.value.flatMap(g=>[g.key,...g.branches.map(b=>b.key)]))
  else expanded.value=new Set()
 }
 function reveal(it=cur.value){
  if(!it)return
  const preferred=activePath.value.split('/')[0]
  const group=tree.value.find(g=>g.id===preferred&&g.branches.some(b=>b.models.includes(it)))||tree.value.find(g=>g.branches.some(b=>b.models.includes(it)))
  const branch=group?.branches.find(b=>b.models.includes(it))
  if(!branch)return
  activePath.value=branch.key
  expanded.value.add(group.key);expanded.value.add(branch.key)
  searchClosed.value.delete(group.key);searchClosed.value.delete(branch.key)
  if(it.cast)nextTick(()=>document.querySelector('.tree-model.current')?.scrollIntoView({block:'nearest'}))
 }
 function matchMember(it){
  const q=clean(search.value)
  return q&&it.cast?.members?it.cast.members.findIndex(o=>clean(o.id)===q||clean(o.name).includes(q)||clean(o.job)===q):-1
 }
 function selectModel(it,branch){
  activePath.value=branch.key;pick(it.index,true,matchMember(it))
 }
 function locate(){
  search.value='';searchClosed.value=new Set();reveal()
  requestAnimationFrame(()=>document.querySelector('.tree-model.current')?.scrollIntoView({block:'nearest'}))
 }
 function syncPick(){
  const it=shown.value.includes(cur.value)?cur.value:shown.value[0]
  if(it&&(it!==cur.value||matchMember(it)>=0))pick(it.index,false,matchMember(it))
 }
 function filter(){searchClosed.value=new Set()}
 function reset(){search.value='';searchClosed.value=new Set();reveal()}
 watch(()=>[cur.value?.id,cur.value?.folder],()=>reveal(),{immediate:true})
 function follow(){
  const idx=findId(items,location.hash.slice(1))
  if(idx<0){if(location.hash)notify('找不到这个模型 ID');return}
  if(location.hash.slice(1)!==items[idx].id)history.replaceState(null,'','#'+items[idx].id)
  if(idx===cur.value?.index)return
  if(busy.value){history.replaceState(null,'','#'+cur.value?.id);return}
  reset();pick(idx,false)
 }
 function notify(message){
  clearTimeout(timer);notice.value=message
  timer=setTimeout(()=>notice.value='',2400)
 }
 async function copyId(){
  const id=cur.value?.id
  try{await navigator.clipboard.writeText(id);notify('已复制 '+id)}
  catch{
   const node=document.querySelector('#model-id')
   if(!node||node.textContent!==id)return
   const sel=getSelection();sel.selectAllChildren(node)
   let ok=false
   try{ok=document.execCommand('copy')}catch{}
   notify(ok?'已复制 '+id:'已选中 ID，请手动复制')
  }
 }
 function localEntries(){return JSON.parse(localStorage.getItem(storage)||'[]')}
 async function loadFolders(){
  try{
   let rows
   if(offline)rows=localEntries()
   else{
    const response=await fetch(endpoint,{cache:'no-store',signal:AbortSignal.timeout(12000)})
    if(!response.ok)throw Error()
    rows=(await response.json()).entries
   }
   if(!Array.isArray(rows)||rows.some(r=>!r||typeof r.folder!=='string'||!r.folder||!Number.isSafeInteger(r.revision)))throw Error()
   for(const it of items){
    const entry=rows.find(r=>r.model_id===it.id)
    if(entry){it.folder=entry.folder;it.revision=entry.revision}
   }
   loaded.value=true;folderError.value=''
   reveal()
  }catch{folderError.value='文件夹未同步，请重试'}
 }
 function edit(){
  if(!loaded.value)return loadFolders()
  path.value=cur.value.folder;folderError.value='';editing.value=true
 }
 async function move(){
  const it=cur.value,folderName=path.value.trim().split('/').map(s=>s.trim()).join('/')
  if(busy.value||!loaded.value)return
  if(folderName.length>80||folderName.split('/').some(s=>!s||s==='.'||s==='..'||/[\\\x00-\x1f]/.test(s))){
   folderError.value='请输入有效的文件夹名，用 / 分层';return
  }
  if(folderName===it.folder){editing.value=false;folderError.value='';return}
  busy.value=true
  const base=it.revision||0
  try{
   const entry={model_id:it.id,folder:folderName,revision:base+1}
   if(offline){
    const old=localEntries()
    if((old.find(r=>r.model_id===it.id)?.revision||0)!==base)throw Error()
    localStorage.setItem(storage,JSON.stringify([...old.filter(r=>r.model_id!==it.id),entry]))
   }else{
    const response=await fetch(endpoint,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({id:it.id,folder:folderName,base}),signal:AbortSignal.timeout(12000)})
    if(!response.ok)throw Error()
    const saved=await response.json()
    if(saved.model_id!==it.id||saved.folder!==folderName||saved.revision!==base+1)throw Error()
   }
   it.folder=folderName;it.revision=base+1;reset();editing.value=false
   folderError.value='';notify('已移动 '+it.id)
  }catch{
   loaded.value=false;editing.value=false;folderError.value='移动未确认，请重新读取'
  }finally{busy.value=false}
 }
 watch(()=>cur.value?.id,()=>{editing.value=false;if(loaded.value)folderError.value='';notice.value=''})
 onMounted(()=>{window.addEventListener('hashchange',follow);follow();loadFolders()})
 onUnmounted(()=>{window.removeEventListener('hashchange',follow);clearTimeout(timer)})
 return {themeNames,folders,shown,search,editing,path,notice,loaded,folderError,filter,reset,syncPick,edit,move,copyId,tree,isOpen,toggle,collapseAll,activePath,selectModel,locate}
}

