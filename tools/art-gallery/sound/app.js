'use strict'
const $=id=>document.getElementById(id)
const audio=new Audio(), canvas=document.querySelector('canvas'), ctx=canvas.getContext('2d')
const labels={pending:'待审核',approved:'已通过',revise:'需修改'}
const icons={
  界面:'M4 18v-4l6-2-1-7q3-3 6 0l-1 7 6 2v4ZM4 21h16',
  弓:'M4 4q11-4 16 16L4 4Zm2 14L18 6m-5 0h5v5',
  兵种:'M8 21q0-5 5-9l-8 3-2-3 5-6 5-1 2-3q8 7 5 19ZM10 9h.1',
  攻城:'M3 21V8l5-3h8l5 3v13h-6v-5a3 3 0 0 0-6 0v5ZM3 10h18M8 5V2m8 3V2',
  军师:'M14 2 4 14h7l-1 8 10-13h-7Z',
  环境:'M2 7q3-3 7 0t7 0q3-3 6 0M2 12q3-3 7 0t7 0q3-3 6 0M2 17q3-3 7 0t7 0q3-3 6 0'
}
const icon=d=>'<svg viewBox="0 0 24 24" aria-hidden="true"><path d="'+d+'"/></svg>'
let items=[],reviews=[],shown=[],active,objectURL,peaks=[],loading=0,frame,busy=false
const drafts=new Map(), key=m=>m.id+'@v'+m.version
const historyFor=m=>reviews.filter(r=>r.asset===key(m))
const statusOf=m=>historyFor(m)[0]?.state||'pending'
const el=(tag,s)=>{const e=document.createElement(tag);e.textContent=s;return e}
function error(message) {
  const link=el('a','刷新重试')
  link.href=location.href
  link.onclick=e=>{e.preventDefault();location.reload()}
  $('message').replaceChildren(message+'　',link)
  $('message').hidden=false
}
async function onlineRequest(path,opts) {
  const res=await fetch('/sounds/'+path,opts)
  if(!res.ok)throw Object.assign(new Error(res.status===401?'设备配对已失效，请重新配对':'请求失败，请检查连接'),{code:res.status})
  return res
}
const request=window.localSoundAPI || onlineRequest
const rows=async opts=>(await (await request('reviews',opts)).json()).reviews
function badge(e,state) {
  e.textContent=labels[state]
  e.className='pill '+state
  return e
}
function list() {
  const q=$('search').value.trim().toUpperCase(),cat=$('category').value,state=$('status').value
  shown=items.filter(m=>(!q||(m.id+' '+m.name).toUpperCase().includes(q))&&(!cat||cat===m.category)&&(!state||statusOf(m)===state))
  $('count').textContent=shown.length+' / '+items.length+' 条'
  $('list').replaceChildren(...shown.map(m=>{
    const b=el('button',''),label=el('span','')
    b.innerHTML=icon(m.id==='SFX-003'?icons.弓:icons[m.category]||icons.环境)
    label.append(el('b',m.name),el('small',m.id+'  ·  '+m.seconds.toFixed(1)+' 秒'))
    b.append(label,badge(el('span',''),statusOf(m)))
    b.setAttribute('aria-current',m===active)
    b.onclick=()=>select(m)
    return b
  }))
  if(!shown.length)$('list').append('没有匹配的音效')
  $('prev').disabled=$('next').disabled=!shown.length||(shown.length===1&&shown[0]===active)
}
function panel() {
  const entries=historyFor(active)
  badge($('badge'),statusOf(active))
  $('entries').replaceChildren(...entries.map(r=>{
    const div=el('div','')
    const date=new Date(r.updated.replace(' ','T')+'Z').toLocaleString('zh-CN',{hour12:false})
    div.append(badge(el('span',''),r.state),'　'+date,el('p',r.note))
    return div
  }))
  if(!entries.length)$('entries').textContent='本版本暂无审核记录'
  $('approved').disabled=$('revise').disabled=$('note').disabled=busy
}
async function review(state) {
  const m=active,note=$('note').value.trim(),base=historyFor(m)[0]?.seq||0
  if(busy)return
  if(!note&&state==='revise'){
    $('feedback').textContent='请填写修改建议'
    $('note').focus()
    return
  }
  busy=true
  panel()
  let msg='已保存'
  try{
    const result=await rows({method:'POST',headers:{'Content-Type':'application/json'},
      body:JSON.stringify({state,note,base,asset:key(m)})})
    reviews=[...result,...reviews.filter(x=>x.asset!==key(m))].sort((a,b)=>b.seq-a.seq)
    drafts.delete(m)
    if(m===active)$('note').value=''
  }catch(e){
    msg=e.message
    if(e.code===409) {
      try {reviews=await rows();msg='记录已更新，请核对后重新提交'} catch(err){error(err.message)}
    }else error(msg)
  }finally{
    busy=false
    list()
    panel()
    if(m===active)$('feedback').textContent=msg
  }
}
function draw() {
  const w=canvas.width,h=canvas.height
  if(!w||!h||!active)return
  const fraction=audio.currentTime/(audio.duration||active.seconds)||0
  $('seek').value=Math.round(1000*fraction)
  $('time').textContent=audio.currentTime.toFixed(1)+' / '+active.seconds.toFixed(1)+' 秒'
  ctx.clearRect(0,0,w,h)
  const step=5*devicePixelRatio,n=Math.max(1,Math.floor(w/step))
  for(let i=0;i<n;i++){
    const vals=peaks.slice(Math.floor(i*peaks.length/n),Math.ceil((i+1)*peaks.length/n))
    const size=Math.max(.04,Math.sqrt(Math.max(0,...vals))*.96)*h
    ctx.fillStyle=i/n<fraction?'#ffd38a':'#a2cebb'
    ctx.fillRect(i*w/n,(h-size)/2,step*.59,size)
  }
  ctx.fillStyle='#ffdc97'
  ctx.fillRect(Math.min(w-3,fraction*w),0,3,h)
}
new ResizeObserver(()=>{
  canvas.width=canvas.clientWidth*devicePixelRatio
  canvas.height=canvas.clientHeight*devicePixelRatio
  draw()
}).observe(canvas)
function playback() {
  const playing=!audio.paused
  $('play').innerHTML=icon(playing?'M6 4h4v16H6ZM14 4h4v16h-4Z':'M7 4v16l13-8Z')
  $('play').setAttribute('aria-label',playing?'暂停':'播放')
  cancelAnimationFrame(frame)
  function tick(){draw();if(!audio.paused)frame=requestAnimationFrame(tick)}
  tick()
}
audio.onplay=audio.onpause=audio.onended=playback
audio.ontimeupdate=draw
audio.onerror=()=>{if(audio.hasAttribute('src'))error('浏览器无法播放此音效')}
audio.volume=.7
$('volume').oninput=e=>audio.volume=e.target.value/100
$('loop').onclick=()=>{$('loop').setAttribute('aria-pressed',audio.loop=!audio.loop)}
$('seek').oninput=e=>{audio.currentTime=e.target.value/1000*(audio.duration||active.seconds);draw()}
$('play').onclick=()=>{
  if(!audio.paused)return audio.pause()
  if(audio.ended)audio.currentTime=0
  audio.play().catch(e=>{if(e.name!=='AbortError')error('播放失败，请重新选择音效')})
}
async function select(m) {
  if(!m||m===active)return
  const token=++loading
  audio.pause()
  audio.removeAttribute('src')
  audio.load()
  if(objectURL)URL.revokeObjectURL(objectURL)
  active=m
  history.replaceState(null,'','#'+m.id)
  $('message').hidden=true
  $('name').textContent=m.name
  $('kind').textContent=m.category
  $('version').textContent='v'+m.version
  $('copy').innerHTML=m.id+icon('M4 4h11v4H8v8H4ZM8 8h12v13H8Z')
  $('scene').textContent=m.scene
  $('feedback').textContent=''
  $('note').value=drafts.get(m)||''
  $('seek').disabled=$('play').disabled=true
  peaks=[]
  list()
  panel()
  playback()
  showActive()
  try{
    const bytes=await (await request('file/'+m.id+'-v'+m.version+'.mp3')).arrayBuffer()
    if(token!==loading)return
    const data=await new OfflineAudioContext(1,1,24000).decodeAudioData(bytes.slice(0))
    if(token!==loading)return
    const pcm=data.getChannelData(0), buckets=new Float32Array(1024)
    for(let i=0;i<pcm.length;i++){
      const j=Math.floor(i*1024/pcm.length)
      buckets[j]=Math.max(buckets[j],Math.abs(pcm[i]))
    }
    const peak=Math.max(.001,...buckets)
    peaks=buckets.map(p=>p/peak)
    audio.src=objectURL=URL.createObjectURL(new Blob([bytes],{type:'audio/mpeg'}))
    $('seek').disabled=$('play').disabled=false
    draw()
  }catch(e){if(token===loading)error(e.message)}
}
function step(dir) {
  const idx=shown.indexOf(active)
  select(shown[idx<0?0:(idx+dir+shown.length)%shown.length])
}
$('prev').onclick=()=>step(-1)
$('next').onclick=()=>step(1)
$('search').oninput=$('category').onchange=$('status').onchange=list
$('note').oninput=()=>drafts.set(active,$('note').value)
$('approved').onclick=()=>review('approved')
$('revise').onclick=()=>review('revise')
$('copy').onclick=async()=>{
  try{await navigator.clipboard.writeText(active.id);$('feedback').textContent='已复制编号'}
  catch{$('feedback').textContent='音效编号 '+active.id}
}
$('export').onclick=()=>{
  const a=el('a','')
  a.href=URL.createObjectURL(new Blob([JSON.stringify({items,reviews},null,2)],{type:'application/json'}))
  a.download='三国音效审核.json'
  a.click()
  setTimeout(()=>URL.revokeObjectURL(a.href),2000)
}
window.onkeydown=e=>{
  if(e.code==='Space'&&!e.repeat&&e.target===document.body){e.preventDefault();$('play').click()}
}
function showActive(){
  const list=$('list'),button=list.querySelector('[aria-current=true]')
  if(!button)return
  for(const [axis,dim] of [['Left','Width'],['Top','Height']]){
    const a=axis.toLowerCase(),offset=button.getBoundingClientRect()[a]-list.getBoundingClientRect()[a]
    list['scroll'+axis]+=offset<0?offset:Math.max(0,offset+button['offset'+dim]-list['client'+dim])
  }
}
new ResizeObserver(showActive).observe($('list'))
window.onhashchange=()=>select(items.find(m=>m.id===location.hash.slice(1)))
async function init() {
  try {
    ;[items,reviews]=await Promise.all([request('catalog').then(r=>r.json()),rows()])
    if(!items.length||!Array.isArray(reviews))throw Error('目录或审核记录不可用')
    for(const cat of new Set(items.map(m=>m.category)))$('category').add(new Option(cat,cat))
    document.querySelector('main').hidden=false
    $('export').disabled=false
    select(items.find(m=>m.id===location.hash.slice(1))||items[1]||items[0])
  }catch(e){error(e.message)}
}
init()
