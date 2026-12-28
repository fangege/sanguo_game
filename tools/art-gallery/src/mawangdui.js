import {pitWalk} from './mawangdui-walk.js'
import * as T from 'three'
import {OrbitControls} from 'three/addons/controls/OrbitControls.js'
import {excavation} from './mawangdui-model.js'

const pages=[
 ['墓坑剖面',['开口剖面','封土复原'],[
  ['竖穴土坑墓','南半部剖开，北侧斜坡墓道通向坑底。墓口南北长 19.5 米，东西宽 17.8 米，坑深约 16 米。四级台阶逐层向内收分。'],
  ['回填与封土','安置棺椁后，墓坑与下葬所用的墓道一并回填夯实。地表覆以封土，墓底至封土顶约 20 米。']]],
 ['封护结构',['五花土','白膏泥','木炭','杉木椁'],[
  ['五花土','最外侧为层层夯实的回填土。按从外到内的顺序揭开各层，查看木椁如何受到保护。'],
  ['白膏泥','浅色黏土包在木炭层外，厚约 1 至 1.3 米。致密的泥层减少了水和空气渗入。'],
  ['木炭','木椁周围和上方填入约 0.4 至 0.5 米厚的木炭，起到吸湿作用。剖开后可见内侧的杉木板。'],
  ['杉木井椁','三根枕木承托底板，壁板扣接，顶部覆盖厚重的木板。剖面中的棺与随葬品按位置简化。']]],
 ['井椁与边箱',['开椁俯视','合上椁盖','北边箱','东边箱','南边箱','西边箱'],[
  ['一室四箱','杉木椁长约 6.73 米，宽 4.88 米，高 2.8 米。隔板围成中央棺室，四周为边箱。初始视角上方为北，点击分区可近看。'],
  ['井椁的盖板','盖板覆盖整个椁室和四个边箱。木板相互扣接，椁内没有供人步行的走廊。'],
  ['北边箱 · 宴饮','漆案上摆放耳杯和饮食器，木俑侍立两旁。帷幔、乐器与宴饮用具让人联想到汉代贵族的厅堂。'],
  ['东边箱 · 侍从','成列彩绘木俑与竹笥表现侍从劳作。东、南边箱都曾放置盛装食物的器具。'],
  ['南边箱 · 食器','陶器与竹笥成组放置。出土的食物与容器，记录了西汉长沙国的饮食生活。'],
  ['西边箱 · 储藏','竹笥、竹篓是这一侧的主要器物。箱中曾存放丝帛衣物、食品和明器等。']]],
 ['四重套棺',['套合关系','黑漆素棺','黑地彩绘','朱地彩绘','锦饰内棺','T 形帛画'],[
  ['四重相套','移去外三层棺盖，从外至内可见黑漆素棺、黑地彩绘棺、朱地彩绘棺和锦饰内棺。选择任一层可单独查看。'],
  ['第一重 · 黑漆素棺','最外一层髹黑漆，表面素净。其内依次套入另外三重木棺。'],
  ['第二重 · 黑地彩绘棺','以深色漆地衬托流动的云气纹。原器还描绘了仙人、神怪和动物。这里用卷云纹示意。'],
  ['第三重 · 朱地彩绘棺','朱红漆地上绘有龙、虎、朱雀和仙山等图像。模型以朱、青、金色纹带表现装饰层次。'],
  ['第四重 · 锦饰内棺','最内层用织物与羽毛等装饰。内棺上覆盖一幅 T 形帛画。这里用几何纹模拟织锦。'],
  ['T 形帛画','帛画平铺在内棺盖板上。日月、人物和交缠的龙形提示画面的不同层次。图案为示意绘制。']]]
]
const css=`
.mwd{position:absolute;inset:0;z-index:8;container-type:size;display:flex;flex-direction:column;background:radial-gradient(ellipse at 49% 46%,#fffdf5,#efeada 80%);color:#282c24;font:14px/1.55 system-ui,sans-serif;isolation:isolate;text-align:left;user-select:none}
.view-surface:has(.mwd)~.top,.view-surface:has(.mwd)~.foot,.view-surface:has(.mwd)~.wall-eras,.view-surface:has(.mwd)~.side,body:has(#land .mwd)>header,body:has(#land .mwd)>footer{display:none!important}
.mwd *{box-sizing:border-box}
.mwd .md-head,.mwd .md-nav,.mwd .md-foot,.mwd .md-tools,.mwd .md-pages{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
.mwd .md-head{position:static;padding:14px 20px 11px;background:#1c3731;color:#fff8e4;gap:12px;justify-content:space-between;height:auto}
.mwd .md-head b{display:flex;align-items:center;font:600 21px/1.4 serif;letter-spacing:2px;color:#fff6df}
.mwd .md-head i{font:12px/1.35 serif;width:22px;background:#a6422d;border:1px solid #ddad7c;padding:2px 3px;color:#fff3ce;margin-right:9px}
.mwd button{pointer-events:auto;font:inherit;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;color:inherit;background:none;padding:6px 11px;border:1px solid transparent;min-height:32px;border-radius:4px;white-space:nowrap;box-shadow:none}
.mwd .md-head button{color:#e6e8dc}
.mwd button:hover{border-color:#b99e73}
.mwd .md-head button[aria-pressed=true]{background:#efdfb8;color:#24372e;font-weight:600}
.mwd .md-exit{border-color:#ccb88b99}
.mwd .md-pages{justify-content:center;padding:8px 6px;border-bottom:1px solid #877e6338}
.mwd .md-pages button[aria-pressed=true]{background:#9c402c;color:#fff8e8}
.mwd .md-stage{position:relative;min-height:0;flex:1;overflow:hidden}
.mwd .md-stage canvas{position:absolute;inset:0;display:block;touch-action:none;width:100%;height:100%;outline:none}
.mwd .md-tools{position:absolute;right:13px;bottom:10px;gap:4px}
.mwd .md-tools button{background:#fffaf1ea;border-color:#c2b391;min-width:31px;padding:3px 8px}
.mwd .md-tools button:hover{background:#fff}
.mwd .md-meta{position:absolute;left:18px;top:15px;color:#676453;font-size:12px;pointer-events:none}
.mwd .md-meta strong{display:block;color:#384d42;font:600 17px/1.6 serif;letter-spacing:2px}
.mwd .md-tag{position:absolute;top:0;left:0;transform:translate(-50%,-50%);background:#253930ed;color:#fff3d6;font-size:12px;padding:4px 9px;min-height:0;border:1px solid #ffe9ab8c;border-radius:3px;box-shadow:0 2px 5px #24140726}
.mwd .md-tag:before{content:'';width:5px;height:5px;background:#f7c978;border-radius:100%;margin-right:6px}
.mwd .md-tag:hover{background:#93452f}
.mwd .md-tag[hidden]{display:none}
.mwd .md-foot{position:static;display:flex;padding:13px 21px 15px;background:#f9f5eaff;border-top:1px solid #c9bea5;color:#433a30;height:auto;gap:14px;flex-wrap:nowrap}
.mwd .md-foot .md-info{flex:1;min-width:0}
.mwd .md-foot strong{font:600 18px/1.55 serif;letter-spacing:1px;color:#803521}
.mwd .md-foot p{margin:3px 0;max-width:65em;line-height:1.6}
.mwd small{font-size:11px;color:#746e60}
.mwd .md-foot button{background:#224237;color:#fff8df;padding:8px 13px}
.mwd .md-help{pointer-events:none;position:absolute;bottom:14px;left:16px;font-size:12px;color:#706956}
@container(max-width:850px){.mwd .md-head{padding:8px 12px;gap:6px}.mwd .md-head b{font-size:17px}.mwd button{padding:5px 7px;font-size:12px}.mwd .md-nav,.mwd .md-pages{gap:1px}.mwd .md-help,.mwd .md-meta{display:none}.mwd .md-foot{padding:8px 12px;font-size:12px}.mwd .md-pages{padding:4px}.mwd .md-tools{right:5px;bottom:4px}}
@container(max-width:620px){.mwd .md-nav{order:3;width:100%;justify-content:center}.mwd .md-foot{gap:5px}.mwd .md-pages button{min-height:27px}.mwd .md-foot strong{font-size:15px}.mwd .md-tag{font-size:11px;padding:3px 5px}}
@container(max-height:490px){.mwd .md-head b,.mwd .md-meta,.mwd .md-help,.mwd .md-foot small{display:none}.mwd .md-head,.mwd .md-pages{padding:2px 6px}.mwd .md-nav{order:0;width:auto}.mwd button{padding:4px 6px;font-size:12px;min-height:26px}.mwd .md-foot{padding:5px 9px;font-size:12px}.mwd .md-foot strong,.mwd .md-foot p{display:inline;font-size:12px;line-height:1.4;margin-right:6px}}
.mwd .md-head .md-switch{background:#eed69e;color:#27382b;border:1px solid #b99a5b;font-weight:bold}
.mwd .md-walk,.mwd .md-pad{display:none}
.mwd.walking .md-pages,.mwd.walking .md-tools,.mwd.walking .md-foot,.mwd.walking .md-help,.mwd.walking .md-meta,.mwd.walking .md-nav{display:none}
.mwd.walking .md-walk{display:flex;align-items:center;gap:6px}
.mwd .md-head .md-walk{margin-left:auto}
.mwd .md-walk button{background:#274942;border-color:#e4c9944d;color:#fff7dc}
.mwd .md-walk button:hover{background:#42675b}
.mwd .md-walk.md-tip{position:absolute;bottom:15px;left:15px;padding:9px 12px;background:#142f2df0;border-left:3px solid #debc73;border-radius:4px;color:#f9edcc;font-size:13px;pointer-events:none;flex-wrap:wrap;max-width:62%}
.mwd .md-point{font:600 17px serif;color:#fcd797}
.mwd .md-keys{display:block;font-size:12px;width:100%;color:#e7e9d9}
.mwd .md-walk.md-inspect{position:absolute;right:14px;bottom:16px;color:#292f20;background:#f7dd9e;box-shadow:0 2px 10px #301e0b55;border-color:#fff7e4}
.mwd .md-pad{position:absolute;left:16px;bottom:16px;width:92px;height:92px;border:2px solid #fff8;border-radius:50%;background:#14372c88;touch-action:none}
.mwd .md-pad i{position:absolute;left:28px;top:28px;width:32px;height:32px;background:#fff0cc;border-radius:50%}
@media(pointer:coarse){.mwd.walking .md-pad{display:block}.mwd .md-walk.md-tip{bottom:auto;top:9px;left:9px}.mwd .md-keys{display:none}}
@container(max-width:720px){.mwd.walking .md-head b,.mwd .md-keys{display:none}.mwd .md-head .md-walk{margin-left:0;gap:3px}.mwd .md-head{padding:6px;gap:4px}.mwd .md-head button{padding:4px 5px}.mwd .md-walk.md-tip{font-size:11px;padding:6px;left:6px;bottom:8px}.mwd .md-point{font-size:13px}.mwd .md-walk.md-inspect{right:6px;bottom:8px}}
`
export function mawangdui(el,cam,exit){
 const root=document.createElement('div'),abort=new AbortController()
 const buttons=(a,k)=>a.map((s,i)=>'<button data-'+k+'="'+i+'">'+s+'</button>').join('')
 root.className='mwd'
 root.innerHTML='<style>'+css+'</style><div class="md-head"><b><i>西汉</i>马王堆一号汉墓</b><div class="md-walk"><button class="md-top">盗洞</button><button class="md-bottom">直达井椁</button><button class="md-center">回正</button></div><button class="md-switch">进入漫游</button><div class="md-nav">'+buttons(pages.map(a=>a[0]),'chapter')+'</div>'+(exit?'<button class="md-exit">返回长沙府</button>':'')+'</div><div class="md-pages"></div><div class="md-stage"><div class="md-walk md-tip"><b class="md-point"></b><span class="md-route"></span><span class="md-keys">WASD / 方向键行走　Shift 快走　拖动转向　滚轮缩放</span></div><div class="md-pad"><i></i></div><button class="md-walk md-inspect"></button><div class="md-meta"><strong>长沙 · 辛追墓</strong>三维考古示意</div><span class="md-help">拖动旋转　滚轮缩放　右键平移</span><div class="md-tools"><button title="缩小">−</button><button title="放大">＋</button><button title="回到初始视角">复位</button><button title="显示或隐藏标注">标注</button></div></div><div class="md-foot"><div class="md-info"><strong></strong><p></p><small>结构按资料复原，器物、纹样与陈列位置为示意</small></div><button></button></div>'
 el.append(root)
 const $=q=>root.querySelector(q),area=$('.md-stage'),scene=new T.Scene(),eye=new T.OrthographicCamera(-1,1,1,-1,.02,220)
 const renderer=new T.WebGLRenderer({alpha:true,antialias:true,preserveDrawingBuffer:true})
 renderer.setPixelRatio(Math.min(devicePixelRatio,1.7))
 const canvas=renderer.domElement;area.prepend(canvas);canvas.tabIndex=-1
 const ctl=new OrbitControls(eye,canvas),model=excavation()
 ctl.minZoom=.54;ctl.maxZoom=7;ctl.maxPolarAngle=1.52
 scene.add(...model.groups)
 const sky=new T.HemisphereLight(0xfff8ed,0xffe8cc,1.82),sun=new T.DirectionalLight(0xfff0d9,2.02)
 scene.add(sky,sun,sun.target)
 renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFShadowMap;renderer.shadowMap.autoUpdate=false
 sun.castShadow=true;sun.shadow.mapSize.set(1536,1536);sun.shadow.normalBias=.009;sun.shadow.bias=-.00025
 const shadowMap=new T.CanvasTexture((()=>{
  const c=document.createElement('canvas');c.width=c.height=128;const q=c.getContext('2d'),g=q.createRadialGradient(64,64,7,64,64,64)
  g.addColorStop(0,'#38231985');g.addColorStop(1,'#36251900');q.fillStyle=g;q.fillRect(0,0,128,128);return c
 })())
 const shade=new T.Mesh(new T.PlaneGeometry(1,1),new T.MeshBasicMaterial({map:shadowMap,transparent:true,depthWrite:false}))
 shade.rotation.x=-Math.PI/2;scene.add(shade)
 const {pit,cut,lime,carbon,sealed,base,lid,goods,coffins,banner}=model
 let chapter=0,step=0,labels=true,tags=[],w=0,h=0,dead=false,frame=0,span=1,width=1
 let walking=false
 const tour=pitWalk({canvas,root,scene,outerLid:coffins[0][1],signal:abort.signal,redraw,inspect:pick})
 function switchMode(on){
  // Only the cutaway has daylight. The low, warm bounce simulates the oil lamps.
  sky.intensity=on?.21:1.82;sun.visible=!on
  renderer.shadowMap.enabled=!on
  walking=on;ctl.enabled=!on;tour.activate(on)
  $('.md-switch').textContent=on?'看剖面':'进入漫游'
  if(!on)return
  for(const [b] of tags)b.remove()
  tags=[]
  for(const g of model.groups)g.visible=false
  for(const g of [model.walk,base,...goods,...coffins[0]])g.visible=true
  shade.visible=false
  canvas.focus({preventScroll:true});resize()
 }
 $('.md-switch').onclick=()=>walking?pick():switchMode(true)
 function add(word,x,y,z,c,i){
  const b=document.createElement('button');b.className='md-tag';b.textContent=word
  b.onclick=()=>pick(c,i);area.insertBefore(b,$('.md-tools'))
  tags.push([b,new T.Vector3(x,y,z)])
 }
 function paint(){
  frame=0;if(dead||!w||!h)return
  if(walking){renderer.render(scene,tour.tick());return}
  renderer.render(scene,eye)
  const placed=[]
  for(const [el,pos] of tags){
   const p=pos.clone().project(eye),px=(p.x+1)*w/2,py=(1-p.y)*h/2
   el.hidden=true
   if(!labels||px<0||px>w||py<0||py>h)continue
   // Nudge neighbouring hotspots on short screens instead of losing the case link.
   const x=T.MathUtils.clamp(px,40,w-40),y=T.MathUtils.clamp(py,16,h-18)
   for(const [u,v] of [[0,0],[35,0],[-35,0],[0,-32],[0,32]]){
    const a=x+u,b=y+v
    if(a<37||a>w-37||b<15||b>h-16||a>w-184&&b>h-53)continue
    if(placed.some(([l,t])=>Math.abs(l-a)<79&&Math.abs(t-b)<30))continue
    el.hidden=false;el.style.left=a+'px';el.style.top=b+'px';placed.push([a,b]);break
   }
  }
  cam.angle=Math.round(ctl.getAzimuthalAngle()*180/Math.PI);cam.zoom=Math.round(eye.zoom*100)
 }
 function redraw(){if(!frame&&!dead)frame=requestAnimationFrame(paint)}
 function resize(){
  w=Math.max(1,area.clientWidth);h=Math.max(1,area.clientHeight)
  const r=w/h,k=Math.max(span,width/r)*.5
  Object.assign(eye,{left:-k*r,right:k*r,top:k,bottom:-k});eye.updateProjectionMatrix()
  tour.size(w,h);renderer.setSize(w,h,false);redraw()
 }
 const obs=new ResizeObserver(resize);obs.observe(area)
 ctl.addEventListener('change',redraw)
 function pick(c=0,i=0){
  if(!pages[c]?.[2]?.[i])return
  switchMode(false)
  chapter=c;step=i
  const [title,items,notes]=pages[c]
  root.querySelectorAll('[data-chapter]').forEach((a,j)=>a.setAttribute('aria-pressed',c===j))
  $('.md-pages').innerHTML=buttons(items,'step')
  root.querySelectorAll('[data-step]').forEach((a,j)=>{a.setAttribute('aria-pressed',i===j);a.onclick=()=>pick(c,j)})
  $('.md-foot strong').textContent=notes[i][0];$('.md-foot p').textContent=notes[i][1]
  $('.md-foot button').textContent=c===3?'回到墓坑 ↺':pages[c+1][0]+' →'
  for(const [b] of tags)b.remove()
  tags=[]
  for(const g of model.groups)g.visible=false
  const show=(...a)=>a.forEach(g=>g.visible=true)
  let target=[0,0,0],direction=[.65,.74,1],scale=1
  if(c===0){
   show(pit,cut,lime,carbon)
   if(i)show(sealed)
   target=[0,i?8.7:7.5,-5.6];direction=[.41,i?.46:.63,1];scale=14
   span=i?30.5:27.5;width=29
   if(!i){add('北侧墓道',0,13,-10.35,0,1);add('四级台阶',6.91,10.7,-2.3,0,1)}
   else add('夯实封土',0,19,-4,0,0)
   add('井椁',1.7,1.75,.15,2,0);add('封护层',-3.51,3,.1,1,1)
  }else if(c===1){
   show(cut)
   if(i<3)show(carbon)
   if(i<2)show(lime)
   if(!i)show(soilCap)
   target=[0,1.95-i*.19,-1.92];direction=[.44,.52,1];scale=6
   span=9.65-i*.96;width=11.65-i*1.54
   if(!i)add('五花土',-.55,5.46,-2,1,1)
   if(i<2)add('白膏泥',-3.52,2.67,0,1,2)
   if(i<3)add('木炭',1,3.35,0,1,3)
   add('椁板',2.35,1,0,2,0)
  }else if(c===2){
   if(i<2)show(base,...goods,coffins[0][0],coffins[0][1])
   if(i===1)show(lid)
   target=[0,1.29,0];direction=i===1?[.67,.9,1]:[0,1,.065];scale=5
   span=i===1?9.3:8.25;width=i===1?9.7:6.95
   if(!i){
    add('北边箱',0,2.53,-3.56,2,2);add('南边箱',0,2.53,3.56,2,4)
    add('西边箱',-2.83,2,0,2,5);add('东边箱',2.83,2,0,2,3);add('中央棺室',0,2.18,0,3,0)
   }
   if(i>=2){
    const side=i===3||i===5
    target=[[0,.91,-2.55],[1.62,.99,0],[0,.9,2.56],[-1.64,.98,0]][i-2]
    scale=2.5
    show(goods[i-2],model.trays[i-2])
    direction=side?[1,.83,.58]:[.25,.78,1]
    span=side?4.04:3.72;width=side?4.96:5.68
   }
  }else{
   const n=Math.min(i,4)-1
   if(i===0){for(const [body] of coffins)show(body);show(coffins[3][1])}
   else show(...coffins[n])
   if(i===5)show(banner)
   const z=i===0?0:Math.max(0,n)
   target=[0,1.18,0];direction=i===0?[.095,1,.18]:i===5?[0,1,.035]:[.8,1.13,.81];scale=3
   span=(i===0?4.25:i===5?3:5.22-z*.56);width=span
  }
  shade.visible=true
  shade.position.set(target[0],c===0?-1.58:c===1?-.03:c===2?-.31:.26,target[2])
  shade.scale.set(scale*2.9,scale*2.38,1)
  ctl.target.fromArray(target);eye.zoom=1
  eye.position.fromArray(direction).normalize().multiplyScalar(48).add(ctl.target)
  ctl.update()
  sun.target.position.copy(ctl.target);sun.position.set(-.35,1,.45).multiplyScalar(36).add(ctl.target)
  const b=scale*1.37
  Object.assign(sun.shadow.camera,{left:-b,right:b,top:b,bottom:-b,near:.5,far:89})
  sun.shadow.camera.updateProjectionMatrix();renderer.shadowMap.needsUpdate=true
  resize()
 }
 const soilCap=new T.Group()
 const capGeo=new T.BoxGeometry(8.06,.28,4.97)
 for(let n=0;n<4;n++){
  const m=new T.Mesh(capGeo,new T.MeshStandardMaterial({color:[0xba8052,0x955c3c,0xa97547,0xca9466][n]}))
  m.position.set(0,4.79+n*.28,-2.48);soilCap.add(m)
 }
 model.groups.push(soilCap);scene.add(soilCap)
 const zoom=f=>{if(walking)return tour.zoom(f);eye.zoom=T.MathUtils.clamp(eye.zoom*f,.54,7);eye.updateProjectionMatrix();redraw()}
 const reset=()=>pick(chapter,step)
 const toggle=()=>{labels=!labels;$('.md-tools button:last-child').setAttribute('aria-pressed',labels);redraw()}
 root.querySelectorAll('[data-chapter]').forEach((a,j)=>a.onclick=()=>pick(j))
 root.querySelectorAll('.md-tools button').forEach((a,j)=>a.onclick=[()=>zoom(.8),()=>zoom(1.25),reset,toggle][j])
 $('.md-foot button').onclick=()=>pick((chapter+1)%4)
 if(exit)$('.md-exit').onclick=exit
 window.addEventListener('keydown',e=>{
  const panel=el.closest('.model-pane')
  if(panel&&document.querySelectorAll('.model-pane').length>1&&!panel.classList.contains('active'))return
  if(e.target.matches?.('input,textarea,select'))return
  if(e.key==='Escape'){
   if(walking&&tour.closeDialog()){e.preventDefault();return}
   if(exit)exit()
   else if(!walking)switchMode(true)
   return
  }
  if(e.metaKey||e.ctrlKey||e.altKey||e.isComposing)return
  if(walking){tour.press(e);return}
  if(e.key==='ArrowRight'||e.key==='ArrowLeft'){
   e.preventDefault();pick((chapter+(e.key==='ArrowRight'?1:3))%4)
  }
 },{signal:abort.signal})
 function show(item={}){
  switchMode(true);paint()
  if(exit)canvas.focus({preventScroll:true})
  else{
   item.tris=model.groups.reduce((a,g)=>{g.traverse(o=>{if(o.isMesh)a+=(o.geometry.index?.count||o.geometry.attributes.position.count)/3});return a},0).toLocaleString('en-US')
   item.dim='一号墓 · 漫游';item.img=canvas.toDataURL('image/webp',.8)
  }
  return true
 }
 const snapshot=()=>({stage:23,mawangdui:true,...tour.snapshot(),chapter,step,labels,eye:eye.position.toArray(),focus:ctl.target.toArray(),zoom:eye.zoom})
 function restore(s){
  if(!s?.mawangdui)return
  tour.restore(s)
  labels=s.labels;$('.md-tools button:last-child').setAttribute('aria-pressed',labels)
  if(s.walking){switchMode(true);return}
  pick(s.chapter,s.step);eye.position.fromArray(s.eye);ctl.target.fromArray(s.focus);eye.zoom=s.zoom;eye.updateProjectionMatrix();ctl.update();redraw()
 }
 function destroy(){
  dead=true;cancelAnimationFrame(frame);obs.disconnect();abort.abort();ctl.dispose()
  tour.dispose();sun.shadow.dispose();model.dispose();soilCap.children.forEach(o=>o.material.dispose())
  shade.geometry.dispose();shade.material.dispose();shadowMap.dispose()
  renderer.dispose();renderer.forceContextLoss();root.remove()
 }
 return {show,init:resize,reset:()=>{tour.place();switchMode(true)},look:()=>walking?tour.place():reset(),zoom,mode:i=>pick(i),restore,snapshot,destroy,isValley:true,
  clips:()=>[],paletteRows:()=>[],applyPalette:()=>({})}
}
