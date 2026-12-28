import {placeholder,detailCache,forestPages} from './stream.js'
import {templeViewer} from './kaifu-view.js'
import {roam,exploreStage} from './roam.js'
import {pavingFunctions} from './paving.js'
import {schoolStage,schoolUI} from './school-ui.js'
import {visits,cityAssets,world} from './changsha.js'
import {buildWalls} from './linxiang.js'
import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {OrbitControls} from 'three/addons/controls/OrbitControls.js'
import {unpackModel} from './assemble.mjs'
import {makePalette} from './palette.js'

// All noise is generated from a repeatable seed. No remote textures.
function randomSource(seed){
 return ()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
}
function noiseTile(){
 const n=512,rand=randomSource(65),pixels=new Uint8Array(n*n*4)
 for(let channel=0;channel<3;channel++){
  const layer=new Float32Array(n*n)
  for(const [width,gain] of [[8,.32],[16,.24],[32,.19],[64,.12],[128,.08],[256,.05],[512,.04]]){
   const grid=Float32Array.from({length:width*width},rand)
   for(let j=0;j<n;j++){
    const y=j/n*width,row=Math.floor(y)*width,next=(row+width)%grid.length
    let v=y%1;v=v*v*(3-2*v)
    for(let i=0;i<n;i++){
     const x=i/n*width,a=Math.floor(x),b=(a+1)%width
     let u=x%1;u=u*u*(3-2*u)
     layer[j*n+i]+=gain*((1-v)*(grid[row+a]*(1-u)+grid[row+b]*u)+v*(grid[next+a]*(1-u)+grid[next+b]*u))
    }
   }
  }
  for(let i=0;i<n*n;i++)pixels[i*4+channel]=Math.max(0,Math.min(255,Math.round((layer[i]-.52)*382+128)))
 }
 const tex=new T.DataTexture(pixels,n,n)
 tex.wrapS=tex.wrapT=T.RepeatWrapping
 tex.generateMipmaps=true;tex.minFilter=T.LinearMipmapLinearFilter;tex.magFilter=T.LinearFilter;tex.needsUpdate=true
 return tex
}

function skyDome(uniforms){
 const m=new T.ShaderMaterial({uniforms,side:T.BackSide,depthWrite:false,
 vertexShader:`varying vec3 dir;
 void main(){dir=position;gl_Position=projectionMatrix*viewMatrix*vec4(position+cameraPosition,1.);}`,
 fragmentShader:`varying vec3 dir;
 uniform float night,time,storm;
 uniform sampler2D grain,town; uniform float streets,burial; uniform vec4 yard;
 uniform vec3 haze;
 void main(){
  vec3 ray=normalize(dir);
  float h=max(ray.y,0.);
  vec3 zenith=mix(vec3(.029,.286,.69),vec3(.132,.198,.266),storm);
  vec3 sky=mix(haze,zenith,smoothstep(.002,.27,h));
  vec2 p=ray.xz/(h+.026);
  vec3 n=texture2D(grain,p*.009+vec2(time*.00085,0.)).rgb;
  float cloud=smoothstep(.48,.62,n.x*.74+n.y*.26+.13*storm)*smoothstep(.01,.13,h);
  sky=mix(sky,mix(vec3(.93,.975,1.),vec3(.54,.62,.65),storm),.8*cloud);
  sky=mix(sky,vec3(.012,.026,.067),night*.982);gl_FragColor=vec4(sky,1.);
  #include <colorspace_fragment>
 }`})
 const sky=new T.Mesh(new T.SphereGeometry(244,36,22),m)
 sky.frustumCulled=false;sky.renderOrder=-5
 return sky
}
const textures={
 Loam:`
 if(dot(yard.zw,yard.zw)>.5){
   vec2 r=(vSite.xz-yard.xy)/.032;
   vec2 q=vec2(dot(r,vec2(yard.z,-yard.w)),dot(r,yard.wz));
   if(burial>.5){
    if(q.y>=-8.15&&q.y<=12.64&&abs(q.x)<(q.y>4.75?1.985:6.37))discard;
   }else if(q.y>-9.94&&q.y<12.08&&abs(q.x)<8.05)discard;
 }
 vec3 n=texture2D(grain,vSite.xz*.19).rgb;
 vec3 detail=texture2D(grain,vSite.xz*.85).rgb;
 vec3 big=texture2D(grain,vSite.xz*.028).rgb;
 float soil=smoothstep(.48,.72,big.g*.72+n.b*.28);
 diffuseColor.rgb*=mix(vec3(.74,1.,.89),vec3(1.23,1.01,.71),soil);
 diffuseColor.rgb*=.51+.48*n.x+.28*detail.y+.23*big.r;
 if(changsha>.5){
   float face=1.-clamp(normalize(vFace).y,0.,1.);
   float stone=smoothstep(.32,.68,face+.45*(n.r-.51)+.38*(detail.b-.48))*smoothstep(.75,2.,vSite.y);
   vec3 slab=texture2D(grain,vec2(vSite.x+vSite.z*.32,vSite.y*.43)*.67).rgb;
   diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.34,.365,.32)*(.23+.91*slab.g+.25*detail.g+.23*texture2D(grain,vec2(vSite.x+vSite.z*.85,vSite.y*.4)*2.1).b),stone*.81);
   // Use oblique jointing and warm planes on the cliffs. Grass follows
   // the slope and collects on ledges rather than coating vertical rock.
   vec3 surf=cross(dFdx(vSite),dFdy(vSite));
   float incline=1.-abs(normalize(surf).y);
   float mass=smoothstep(.4,1.03,vSite.y);
   if(mass>.001){
    vec2 wall=vec2(vSite.x*.83+vSite.z*.71,vSite.y);
    vec3 split=texture2D(grain,wall*vec2(.62,.085)+slab.r*.024).rgb;
    vec3 fleck=texture2D(grain,vSite.xz*1.72+vSite.y*.47).rgb;
    float f=wall.y*6.4+wall.x*.54+1.6*slab.b+.45*split.b;
    float seam=abs(fract(f)-.5);
    float joint=1.-smoothstep(.012,.087,seam);
    float ledge=smoothstep(.29,.55,face*.42+incline*.58+.34*(split.b-.5)+.22*(fleck.r-.5));
    float tone=.58*split.r+.27*fleck.g+.15*n.b;
    vec3 slate=mix(vec3(.105,.142,.163),vec3(.445,.419,.319),smoothstep(.24,.79,tone));
    slate*=.81+.21*smoothstep(.36,.6,split.g)+.11*fract(f)-.22*joint;
    float turf=smoothstep(.32,.68,.48*n.g+.25*slab.b+.27*detail.x);
    vec3 grass=mix(vec3(.047,.178,.065),vec3(.285,.475,.078),turf);
    grass*=.68+.46*fleck.y+.19*split.g;
    vec3 lichens=texture2D(grain,wall*vec2(4.5,2.4)).rgb;
    float moss=smoothstep(.43,.64,lichens.g*.39+split.r*.38+.23*slab.b-.29*incline+.12);
    slate=mix(slate*(.73+.53*lichens.r),grass*vec3(.75,.74,.91),moss*.87);
    vec3 rock=mix(grass,slate,ledge);
    diffuseColor.rgb=mix(diffuseColor.rgb,rock,mass*.94);
   }
   diffuseColor.rgb=mix(diffuseColor.rgb,mix(vec3(.64,.73,.35),vec3(.26,.46,.25),smoothstep(.0,4.8,vSite.y)),iso*.83);
   if(streets>.5){
     diffuseColor.rgb=mix(diffuseColor.rgb,streetFinish(diffuseColor.rgb,vSite,n),1.-iso*.68);
   }
   float elev=(vSite.y/.019+27.)/20.;
   float line=abs(fract(elev+.5)-.5)/max(fwidth(elev),.001);
   diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.045,.092,.032),iso*(1.-smoothstep(.36,1.22,line))*.86);
 }
 `,
 Karst:`
 vec2 face=vec2(vSite.x+vSite.z*.76,vSite.y);
 vec3 large=texture2D(grain,face*vec2(.064,.021)).rgb;
 vec3 f=texture2D(grain,face*vec2(.22,.094)+large.xy*.018).rgb;
 float stratum=abs(fract(.69*vSite.y+.31*large.b+.34*f.g+.21*vSite.z)-.5);
 float vein=1.-smoothstep(.02,.087,stratum);
 float cracks=smoothstep(.48,.76,.58*large.g+.42*f.b);
 float striae=texture2D(grain,face*vec2(.68,.23)).r;
 diffuseColor.rgb*=vec3(.95,.97,1.065)*(.28+.62*large.r+.49*f.r-.115*vein-.29*cracks+.36*striae);
 diffuseColor.rgb*=mix(.69,1.,smoothstep(.42,2.,vSite.y));
 float moss=smoothstep(.46,.79,vFace.y+.37*(large.b-.43)+.4*(f.b-.5));
 diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.106,.212,.048),moss*.71);
 `,
 Canopy:`
 vec3 l=texture2D(grain,(vSite.xz+vSite.y*vec2(.56,-.63))*.52).rgb;
 float points=texture2D(grain,(vSite.xz+vSite.y*vec2(.9,-.85))*1.74).r;
 diffuseColor.rgb*=.32+.59*l.x+.22*l.b+.32*smoothstep(.36,.68,l.g)+.37*points;
 `,
 Grain:`
 vec3 n=texture2D(grain,vSite.xz*.6).rgb;
 diffuseColor.rgb*=.77+.39*n.r+.08*sin(vSite.z*45.);
 `,
 Mud:`diffuseColor.rgb*=.7+.51*texture2D(grain,vSite.xz*.48).r;`,
 Brook:`
 vec2 flow=vec2(vSite.x,vSite.z+time*mix(-.76,.36,changsha));
 vec3 n=texture2D(grain,flow*vec2(.17,.28)).rgb;
 vec3 n2=texture2D(grain,vec2(vSite.x-time*.04,vSite.z+time*.38)*vec2(.11,.61)).rgb;
 float d=min(sUV.x,1.-sUV.x);
 float foam=(1.-smoothstep(.078,.149,d+.11*(n.g-.5)))*(.68+.32*n.r);
 float ripple=smoothstep(.58,.8,n.r*.48+n2.b*.52);
 foam*=mix(1.,.52,changsha);ripple*=mix(1.,.38,changsha);
 diffuseColor.rgb*=.86+.44*n.g;
 diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.93,.98,.85),foam);
 totalEmissiveRadiance+=vec3(.42,.79,.91)*(.99*ripple+.019+.055*n2.r);
 if(changsha>.5){
  vec3 sparkle=texture2D(grain,vec2(vSite.x*.41,vSite.z*3.1+time*.28)).rgb;
  float crest=smoothstep(.64,.77,sparkle.b*.7+.30*n.r);
  diffuseColor.rgb*=vec3(.62,.85,.96);
  totalEmissiveRadiance+=vec3(.47,.63,.66)*crest;
 }
 `
}
function scenicMaterial(type,uniforms,tufts=false){
 const m=new T.MeshLambertMaterial({vertexColors:true,side:T.DoubleSide})
 m.name=type
 m.customProgramCacheKey=()=>type+(tufts?'leaf':'')
 m.onBeforeCompile=shader=>{
  Object.assign(shader.uniforms,uniforms)
  const vars='varying vec3 vSite,vFace; varying vec2 sUV; uniform float time,storm,iso,changsha; uniform sampler2D grain,town; uniform float streets,burial; uniform vec4 yard;\n'
  const wind=['Canopy','Bamboo','Grain','Meadow','Bloom'].includes(type)?
   `float wind=(sin(position.z*.78+time*1.6)+.38*cos(position.x*1.7+time*3.1))*(1.+storm*.92);
    transformed.x+=wind*${type==='Canopy'?'.051':'.023'};
    transformed.z+=.016*sin(time*2.+position.x*.94+position.z); `:''
  shader.vertexShader=vars+(type==='Loam'?'attribute float surveyY;\n':'')+(tufts?'attribute vec2 spread;\n':'')+shader.vertexShader
    .replace('#include <begin_vertex>',`#include <begin_vertex>
     vSite=position;
     ${type==='Loam'?'if(changsha>.5)vSite.y=surveyY;':''}
     vFace=normal;sUV=uv;
     ${wind}
     ${tufts?'transformed+=vec3(vec4(spread,0.,0.)*viewMatrix);':''}`)
  shader.fragmentShader=vars+(type==='Loam'?pavingFunctions:'')+shader.fragmentShader
    .replace('#include <emissivemap_fragment>',`#include <emissivemap_fragment>
    ${tufts?`vec2 st=sUV*2.-1.;
       vec3 nn=texture2D(grain,st*.66+vSite.xy*.22).rgb;
       if(dot(st,st)>.62+2.01*(nn.x-.5)+.97*(nn.b-.5)) discard;
       diffuseColor.rgb*=.41+.88*nn.y+.44*nn.b+.15*st.y;`:textures[type]||''}
    `)
  if(tufts)shader.fragmentShader=shader.fragmentShader.replace('#include <normal_fragment_begin>',`#include <normal_fragment_begin>
   normal*=faceDirection;`)
 }
 return m
}

// Offset small leaf clusters from crown vertices and orient them toward the viewer.
// Normals still follow the underlying volume under every light direction.
function leafFringe(source,uniforms){
 const rand=randomSource(104),p=source.attributes.position,n=source.attributes.normal
 const pos=[],sizes=[],norm=[],uv=[],ix=[],refs=[]
 for(let i=0;i<p.count;i++){
  const x=p.getX(i),y=p.getY(i),z=p.getZ(i)
  const isMap=uniforms.changsha.value
  if(!isMap&&(Math.abs(x)>28||Math.abs(z)>32))continue
  if(isMap&&i%12===0)continue
  const w=isMap?(.089+rand()*.132):(.158+rand()*.21)*(y>4?1.28:.78)
  const j=refs.length,t=rand()*6.28,cs=Math.cos(t)*w,sn=Math.sin(t)*w
  for(const [a,b] of [[-1,-1],[1,-1],[1,1],[-1,1]]){
   pos.push(x,y,z);uv.push(.5+.5*a,.5+.5*b);refs.push(i)
   sizes.push(a*cs-b*sn,b*cs+a*sn)
   norm.push(n.getX(i),n.getY(i),n.getZ(i))
  }
  ix.push(j,j+1,j+2,j,j+2,j+3)
 }
 const g=new T.BufferGeometry(),color=new T.Float32BufferAttribute(new Float32Array(refs.length*3),3)
 for(const [name,arr,k] of [['position',pos,3],['normal',norm,3],['uv',uv,2],['spread',sizes,2]])g.setAttribute(name,new T.Float32BufferAttribute(arr,k))
 g.setAttribute('color',color);g.setIndex(ix)
 const mesh=new T.Mesh(g,scenicMaterial('Canopy',uniforms,true))
 mesh.receiveShadow=true
 function sync(){
  const a=source.attributes.color
  for(let j=0;j<refs.length;j++){const i=refs[j];color.setXYZ(j,a.getX(i),a.getY(i),a.getZ(i))}
  color.needsUpdate=true
 }
 sync()
 return {mesh,sync,refs}
}
function rainCurtain(){
 const rand=randomSource(727),positions=[]
 for(let i=0;i<3200;i++){
  const x=(rand()-.5)*68,y=rand()*30,z=(rand()-.5)*78
  positions.push(x,y,z,x-.039,y+.39,z)
 }
 const geo=new T.BufferGeometry()
 geo.setAttribute('position',new T.Float32BufferAttribute(positions,3))
 const rain=new T.LineSegments(geo,new T.LineBasicMaterial({color:0xc2e8ff,transparent:true,opacity:.39,depthWrite:false}))
 return rain
}

export function valleyViewer(el,cam,id){
 const cs=id==='SCENE-002'
 const scene=new T.Scene(),camera=new T.PerspectiveCamera(42,1,cs?.033:.14,430)
 const renderer=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true})
 renderer.setPixelRatio(Math.min(1.6,window.devicePixelRatio))
 renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFShadowMap;renderer.shadowMap.autoUpdate=false
 const canvas=renderer.domElement
 el.append(canvas)
 const ctl=new OrbitControls(camera,canvas)
 Object.assign(ctl,{enablePan:cs,screenSpacePanning:!cs,minDistance:cs?.21:11,maxDistance:cs?280:94,maxPolarAngle:1.425,minPolarAngle:.025,autoRotateSpeed:.54})
 const uniforms={yard:{value:new T.Vector4()},burial:{value:0},night:{value:0},countyTrails:{value:null},streetMap:{value:null},town:{value:null},streets:{value:0},iso:{value:0},changsha:{value:cs?1:0},time:{value:0},storm:{value:0},grain:{value:noiseTile()},haze:{value:new T.Color()}}
 const light=new T.DirectionalLight(),hemi=new T.HemisphereLight(),rain=rainCurtain()
 light.position.set(-24,30,19);if(cs)light.position.set(-43,52,27);light.castShadow=true
 light.shadow.mapSize.set(2048,2048)
 Object.assign(light.shadow.camera,{left:-27,right:27,top:26,bottom:-26,near:.4,far:90})
 Object.assign(light.shadow,{bias:-.00022,normalBias:.032,radius:2.1})
 if(cs)Object.assign(light.shadow.camera,{left:-47,right:47,top:48,bottom:-48,far:170})
 const sky=skyDome(uniforms)
 scene.add(sky,light,hemi,rain)
 if(cs)scene.background=new T.Color(0xe4e9d8)
 scene.fog=new T.Fog(0x9bd5ed,23,101)
 let temple,life,journey,walls,dead=false,model,palette,tufts,frame=0,last=0,stage=0,weatherIndex=0,playing=true,base=1
 const poses=cs?[[0,0,0,0,0,0],[0,0,0,0,0,0],[1,28,30,-1,1,-1],[5,11,15,-9,2,5],[2,14,1,6,1,-17],[0,133,4,0,.4,0]]:[[0,12.4,34,0,6.51,-1],[5.65,4.38,12.5,1.7,3.54,-1],[1,37,29,0,1.6,-1.5],[1,55,44,0,2.8,-3]]
 function fog(){
  const d=camera.position.distanceTo(ctl.target)
  scene.fog.near=d*(weatherIndex===0?.55:.42)
  scene.fog.far=d+[49,47,32][weatherIndex]
  if(cs){scene.fog.near=d*(weatherIndex?.71:.79);scene.fog.far=d+[50,44,35][weatherIndex]}
 }
 function draw(){
  if(dead)return
  fog()
  if(cs){
   const overview=stage===5
   sky.visible=!overview
   if(overview){scene.fog.near=270;scene.fog.far=350}
  }
  if(cs&&walls&&stage!==exploreStage)walls.district.stream.exhibit(ctl.target)
  renderer.render(scene,camera)
  journey?.annotate()
  walls?.annotate(el,camera,cam.period,stage)
  cam.angle=Math.round(ctl.getAzimuthalAngle()*180/Math.PI)
  cam.zoom=Math.round(100*base/camera.position.distanceTo(ctl.target))
 }
 function tick(t){
  frame=0
  if(dead||temple)return
  if(playing&&t-last<31){redraw();return}
  const dt=Math.min(.09,(t-last)*.001);last=t
  if(playing){
   journey?.advance(dt);life?.advance(dt)
   uniforms.time.value+=dt
   if(rain.visible){
    const p=rain.geometry.attributes.position
    for(let i=0;i<p.count;i+=2){
     const y=(p.getY(i)-dt*14+30)%30
     p.setY(i,y);p.setY(i+1,y+.39)
    }
    p.needsUpdate=true
   }
  }
  if(ctl.autoRotate)ctl.update(dt)
  draw()
  if((playing&&!journey?.held()&&!life?.held())||ctl.autoRotate)redraw()
 }
 function redraw(){if(!frame&&!dead)frame=requestAnimationFrame(tick)}
 ctl.addEventListener('change',redraw)
 function weather(i){
  weatherIndex=i;cam.weather=i
  uniforms.storm.value=[0,.58,1][i]
  scene.fog.color.setHex([0x8acff1,0xbcdbdd,0x88afbe][i])
  uniforms.haze.value.copy(scene.fog.color)
  light.color.setHex([0xffefce,0xeaf0ff,0xd3e0f6][i]);light.intensity=[2.72,.98,.49][i]
  hemi.color.setHex([0xc4e6ff,0xe2edff,0xc0d9ef][i]);hemi.groundColor.setHex(0x7d99a3)
  hemi.intensity=[1.20,1.78,1.58][i]
  rain.visible=i===2
  redraw()
 }
 function size(){
  const w=Math.max(1,el.clientWidth),h=Math.max(1,el.clientHeight)
  renderer.setSize(w,h)
  camera.aspect=w/h
  camera.fov=T.MathUtils.clamp(40/Math.pow(camera.aspect/1.53,.59),34,74)
  camera.updateProjectionMatrix();if(cs&&stage===5)look();journey?.refit();life?.paint();redraw()
 }
 const observer=new ResizeObserver(size);observer.observe(el)
 function routeShadow(focus,span){
  light.target.position.copy(focus);light.target.updateMatrixWorld()
  light.position.set(light.position.x>0?43:-43,52,27).add(focus)
  Object.assign(light.shadow.camera,{left:-span,right:span,top:span,bottom:-span})
  light.shadow.camera.updateProjectionMatrix();light.shadow.normalBias=.002
  light.shadow.bias=-.000014;renderer.shadowMap.needsUpdate=true
 }
 function look(i=0){
  if(cs&&stage===exploreStage&&life){life.paint();redraw();return}
  if(cs&&stage===schoolStage&&journey){journey.active(true,journey.snapshot());base=ctl.getDistance();redraw();return}
  if(cs&&stage===5)poses[5][1]=Math.min(274,1.055*Math.max(46,48/camera.aspect)/Math.tan(camera.fov*Math.PI/360))
  if(cs&&stage<2){
   const target=[.38,.34,2.77]
   const range=17.1*Math.max(1,1.08/camera.aspect)*.38/Math.tan(camera.fov*Math.PI/360)
   poses[0]=[target[0]-range*.16,target[1]+range*.805,target[2]+range*.57,...target]
   const z=6.95
   const x=-.377
   poses[1]=[x-.58,1.025,z+1.46,x,.645,z]
  }
  if(cs&&walls&&stage>=6){
   const [,x,z,dx,dy,dz,offset]=visits[stage-6],v=world([x,z])
   v.y=walls.base(x,z)+offset
   poses[stage]=[v.x+dx,v.y+dy,v.z+dz,...v.toArray()]
  }
  if(cs){
   const tight=stage>=6||stage===1||stage===0,span=tight?(stage===0?7:[13,15,16,19].includes(stage)?.78:stage===17?1.12:stage===6?1.35:2.55):48
   const focus=new T.Vector3().fromArray(poses[stage],3)
   if(!tight)focus.set(0,0,0)
   light.target.position.copy(focus);light.target.updateMatrixWorld()
   light.position.set(light.position.x>0?43:-43,52,27).add(focus)
   Object.assign(light.shadow.camera,{left:-span,right:span,top:span,bottom:-span})
   light.shadow.camera.updateProjectionMatrix();light.shadow.normalBias=tight?.003:.032
   light.shadow.bias=tight?-.000014:-.00022;renderer.shadowMap.needsUpdate=true
  }
  const coords=cs&&stage===3&&cam.period===0?[-7.45,5.75,10.22,-11.72,2.77,6.14]:poses[stage]
  ctl.target.fromArray(coords,3);camera.position.fromArray(coords)
  base=camera.position.distanceTo(ctl.target)
  if(i)camera.position.copy(ctl.target).add(new T.Vector3(...[[0,cs?.53:0,1],[0,.44,1],[1,.64,0],[.01,1,.02],[0,.54,-1]][i]).normalize().multiplyScalar(base))
  ctl.update();redraw()
 }
 function openTemple(fromStreet,place=10){
  if(temple)return
  if(fromStreet)life.active(false)
  ctl.enabled=false
  temple=templeViewer(el,{},()=>{
   temple.destroy();temple=null;ctl.enabled=true
   if(fromStreet){life.active(true);redraw();return}
   const menu=el.parentNode.querySelector('select[aria-label="访古地点"]')
   if(menu){menu.value=menu.id==='visit'?'0':'';menu.dispatchEvent(new Event('change',{bubbles:true}))}
   else mode(0)
  },place)
  temple.show()
  if(fromStreet)temple.mode(2,place===8?2:0)
 }
 function mode(i){
  if(temple){temple.destroy();temple=null;ctl.enabled=true}
  if(cs&&i>=6)period(0)
  if(stage===exploreStage&&life){life.active(false);weather(weatherIndex)}
  journey?.active(false)
  if(cs&&walls&&[8,9,10].includes(i)){stage=i;openTemple(false,i);return}
  if(cs&&walls&&i===exploreStage){
   stage=i;ctl.autoRotate=cam.spin=false;playing=true;cam.paused=false
   life??=roam(el,walls.district,ctl,camera,redraw,routeShadow,light,hemi,uniforms,renderer,()=>{
    const menu=el.parentNode.querySelector('select[aria-label="访古地点"]')
    if(menu){menu.value=menu.id==='visit'?'0':'';menu.dispatchEvent(new Event('change',{bubbles:true}))}
    else mode(0)
   },place=>openTemple(true,place))
   life.active(true);base=ctl.getDistance();redraw();return
  }
  if(journey&&i===schoolStage){
   stage=i;ctl.autoRotate=false;cam.spin=false
   journey.active(true,{hold:!playing});base=ctl.getDistance();redraw();return
  }
  stage=poses[i]||(cs&&walls&&visits[i-6])?i:0;look()
 }
 function period(i){
  if(!cs)return
  cam.period=i;uniforms.streets.value=i===0?1:0
  walls?.select(i)
  renderer.shadowMap.needsUpdate=true
  if(stage<2)look()
  redraw()
 }
 function zoom(f){camera.position.lerp(ctl.target,1-1/f);ctl.update();redraw()}
 function contour(value=!cam.isolines){
  cam.isolines=value;uniforms.iso.value=value?1:0
  if(cs&&model){model.getObjectByName('Canopy').visible=!value;tufts.mesh.visible=!value&&!cam.wire;renderer.shadowMap.needsUpdate=true}
  redraw()
 }
 function reset(){
  if(cs){period(0);contour(false)}
  cam.wire=false;cam.spin=false;cam.paused=false;playing=true;ctl.autoRotate=false;weather(0);mode(0)
 }
 function snapshot(){return {valley:true,temple:temple?.snapshot(),journey:journey?.snapshot(),life:stage===exploreStage?life?.snapshot():null,period:cam.period,isolines:!!cam.isolines,focus:cs?ctl.target.toArray():null,direction:camera.position.clone().sub(ctl.target).normalize().toArray(),zoom:base/ctl.getDistance(),stage,weather:weatherIndex,paused:!playing,wire:cam.wire,spin:ctl.autoRotate,light:light.position.x}}
 function restore(state,viewOnly=false){
  if(!state||(!state.valley&&!viewOnly))return
  if(!viewOnly){if(cs)period(state.period??0);mode(state.stage);if(state.stage===schoolStage)journey?.active(true,state.journey);if(cs)contour(!!state.isolines);weather(state.weather);playing=!state.paused;cam.paused=!playing;cam.spin=ctl.autoRotate=state.spin;light.position.x=state.light;renderer.shadowMap.needsUpdate=true;wire(state.wire)}
  if(stage===exploreStage){life?.restore(state.life);if(state.temple)openTemple(true,state.temple.stage);temple?.restore(state.temple);redraw();return}
  if(temple){temple.restore(state.temple);return}
  if(state.kaifu)return
  if(cs&&state.focus)ctl.target.fromArray(state.focus)
  camera.position.copy(ctl.target).add(new T.Vector3(...state.direction).multiplyScalar(base/state.zoom));ctl.update();redraw()
 }
 function wire(value){cam.wire=value;model?.traverse(o=>{if(o.isMesh)o.material.wireframe=value});if(tufts)tufts.mesh.visible=!value&&!(cs&&cam.isolines);redraw()}
 async function show(it){
  const load=it=>window.pack?unpackModel(window.pack,it):fetch('/models/'+it.id+'.glb').then(r=>{if(!r.ok)throw Error('请刷新页面确认设备授权');return r.arrayBuffer()})
  const all=await Promise.all([it,...(cs?cityAssets.map(id=>({id})):[])].map(item=>cs&&placeholder(item.id)||load(item)))
  const [gltf,...parts]=await Promise.all(all.map(buf=>buf.scene?buf:new GLTFLoader().parseAsync(buf,'')))
  const buffer=all[0]
  if(dead){for(const obj of [gltf,...parts])obj.scene.traverse(o=>{o.geometry?.dispose();o.material?.dispose()});return false}
  model=gltf.scene
  let tris=0
  palette=makePalette(model,redraw,it.paletteLabels)
  model.traverse(o=>{
   if(!o.isMesh)return
   tris+=o.geometry.index.count/3
   const type=o.material.name
   o.material.dispose();o.material=scenicMaterial(type,uniforms)
   o.castShadow=!['Loam','Brook','Mud','Grain','Meadow','Bloom'].includes(type)
   o.receiveShadow=true
   if(type==='Canopy')tufts=leafFringe(o.geometry,uniforms)
  })
  if(cs){
   walls=buildWalls(model,tufts,parts.map(p=>p.scene))
   walls.district.forest=forestPages(model,tufts,walls.district,uniforms)
   walls.district.stream=detailCache(walls.district.group,load,()=>{renderer.shadowMap.needsUpdate=true;life?.paint();redraw()})
   journey=schoolUI(el,walls.district,ctl,camera,redraw,routeShadow,()=>{playing=true;cam.paused=false})
   uniforms.town.value=walls.district.surface
   uniforms.countyTrails.value=walls.district.paving.trails
   uniforms.streetMap.value=walls.district.paving.map
   model.add(walls.group)
   walls.select(cam.period)
  }
  scene.add(model,tufts.mesh)
  renderer.shadowMap.needsUpdate=true
  size();draw()
  it.tris=tris.toLocaleString('en-US');it.mb=(buffer.byteLength/1048576).toFixed(2);it.dim='青绿沙盘 2.0'
  it.img=canvas.toDataURL('image/webp',.78)
  redraw()
  return true
 }
 function destroy(){
  dead=true;temple?.destroy();life?.destroy();journey?.destroy();walls?.district?.forest?.dispose();walls?.district?.stream?.dispose();walls?.dispose();observer.disconnect();cancelAnimationFrame(frame);ctl.dispose()
  scene.traverse(o=>{o.geometry?.dispose();o.material?.dispose()})
  light.shadow.map?.dispose();uniforms.grain.value.dispose();renderer.dispose();renderer.forceContextLoss();canvas.remove()
 }
 return {isValley:true,period,contour,init:size,show,look,zoom,mode,reset,weather,snapshot,restore,destroy,
  clips:()=>[],paletteRows:()=>palette?.rows||[],applyPalette(colors){const out=palette?.apply(colors)||{};tufts?.sync();return out},
  pause(){playing=!playing;cam.paused=!playing;journey?.pause(!playing);redraw()},spin(){ctl.autoRotate=!ctl.autoRotate;redraw();return ctl.autoRotate},
  light(){light.position.x*=-1;renderer.shadowMap.needsUpdate=true;redraw()},edges(){wire(!cam.wire)}}
}
