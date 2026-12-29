// 竹溪 V1.67.1 · 局部植被使用行走坐标。院落陈设沿用 V1.67.0。
export function grove(T,z,W,hidden=()=>false){
 const {group,f}=z,TH=z.three,root=new T.Group(),C=new T.color(),sl=new T.obj(),pi=Math.PI
 group.add(root);root.userData.noDye=true
 const origin=T.vec([923,587,0]),unit=.082,sx=T.scaleX,sz=T.scaleZ
 root.position.copy(origin);root.scale.set(sx,unit,sz)
 const level=(x,d)=>(f.floor(x+923,d+587)??f.base(x+923,d+587))/unit
 const val=(a,b,x)=>Math.max(0,Math.min(1,(x-a)/(b-a)))
 let seed=26003,R=()=>((seed=seed*16807%2147483647)/2147483647),F=(a,b)=>a+R()*(b-a),I=a=>a[Math.floor(R()*a.length)]
 const u={zxNow:{value:0},zxYr:{value:3},zxRain:{value:0},zxNight:{value:0},zxWarm:{value:0},zxGrain:z.uniforms.grain,zxSnow:{value:0},zxBlend:{value:1}}
 const shaderVars='varying vec3 zxPos; uniform sampler2D zxGrain; uniform float zxBlend,zxNow,zxYr,zxRain,zxNight,zxWarm,zxSnow;\n'
 const colorCode=`
 vec3 zxC=outgoingLight;
 vec3 zxDim=vec3(.10,.17,.235)*dot(zxC,vec3(.22,.62,.16));
 zxC+=zxDim*(1.-zxNight*.55);
 zxC*=mix(vec3(1.025,1.015,.95),vec3(1.23,.94,.76),zxWarm);
 zxC+=vec3(.006,.013,.022)*(.5+zxNight);
 float zxDist=length(zxPos-cameraPosition);
 vec3 zxFog=mix(vec3(.42,.655,.695),vec3(.96,.675,.435),zxWarm*.67);
 zxFog=mix(zxFog,vec3(.052,.108,.182),zxNight);
 zxC=mix(zxC,zxFog,smoothstep(.54,4.95-zxRain*.88,zxDist)*.95);
 outgoingLight=mix(outgoingLight,zxC,zxBlend);
 `
 const coord='vec2 zxPlot=(zxPos.xz-vec2('+origin.x.toFixed(7)+','+origin.z.toFixed(7)+'))/vec2(.08182,.08312);'
 function paint(m,style='',body='',sway=0){
  const old=m.onBeforeCompile,sig=m.customProgramCacheKey()
  m.customProgramCacheKey=()=>sig+'zx609'+style
  m.onBeforeCompile=function(sh,r){
   old.call(this,sh,r);Object.assign(sh.uniforms,u)
   sh.vertexShader=shaderVars+sh.vertexShader.replace('#include <project_vertex>',`
    vec4 zxL=vec4(transformed,1.);
    #ifdef USE_INSTANCING
     zxL=instanceMatrix*zxL;
    #endif
    zxPos=(modelMatrix*zxL).xyz;
    ${sway?('transformed.x+=('+sway.toFixed(4)+')*pow(max(0.,uv.y),2.)*(sin(zxPos.x*13.+zxPos.z*5.+zxNow*2.)+.38*sin(zxNow*4.1+zxPos.z*35.))*(1.+zxRain);'):''}
    #include <project_vertex>`)
   sh.fragmentShader=shaderVars+sh.fragmentShader.replace('#include <opaque_fragment>',coord+'\n'+body+'\n'+colorCode+'\n#include <opaque_fragment>')
  }
  m.needsUpdate=true;return m
 }
 const grainCode=`
 vec2 wallUV=vec2(zxPos.x+zxPos.z,zxPos.y);
 float fleck=texture2D(zxGrain,wallUV*vec2(6.,2.4)).g;
 float timber=texture2D(zxGrain,wallUV*vec2(8.,.77)+fleck*.006).x;
 outgoingLight*=.74+.38*timber+.18*fleck;
 outgoingLight+=vec3(.022,.012,.004)*smoothstep(.56,.74,timber);
 float arc=length(zxPlot-vec2(1.27,-.48));
 outgoingLight+=vec3(.074,.017,.003)*(1.-smoothstep(.17,.68,arc))*zxNight;
 `
 const foliage=`
 if(length(zxPos-cameraPosition)<.127)discard;
 float noiseLeaf=texture2D(zxGrain,zxPos.xz*.84).g;
 float warmLeaf=smoothstep(.29,.74,noiseLeaf);
 vec3 shade=vec3(.32,.74,.45);
 if(zxYr<.5)shade=mix(vec3(.78,1.05,.20),vec3(.135,.84,.41),warmLeaf);
 else if(zxYr<1.5)shade=mix(vec3(.068,.59,.32),vec3(.53,.82,.22),warmLeaf);
 else if(zxYr<2.5)shade=mix(vec3(1.3,.30,.06),vec3(1.46,.95,.16),warmLeaf);
 else shade=mix(vec3(.20,.52,.46),vec3(1.06,.74,.31),warmLeaf);
 float luminosity=dot(outgoingLight,vec3(.25,.6,.15));
 outgoingLight=mix(outgoingLight,shade*luminosity*1.61,.79);
 float zxKey=smoothstep(.35,.68,noiseLeaf+.08*sin(6.*zxPos.y+zxPos.x*4.));
 outgoingLight+=shade*(.021+.085*zxKey)*(.99-zxNight*.91);
 outgoingLight=mix(outgoingLight,vec3(.77,.89,.94)*(.22+luminosity),zxSnow*smoothstep(.46,.78,noiseLeaf));
 `
 const rockCode=`
 float zxVein=texture2D(zxGrain,vec2(zxPos.x+zxPos.z*.88,zxPos.y)*vec2(3.,8.)).r;
 outgoingLight*=.67+.58*zxVein;
 outgoingLight+=vec3(.026,.057,.046)*smoothstep(.59,.75,zxVein);
 `
 const box=new T.box,ball=new T.sphere(.5,8,6),stone=new T.rock(.5),tube=new T.cylinder(.405,.50,1,8)
 const bark=paint(new T.mat,'bark',grainCode),rock=paint(new T.mat,'rock',rockCode),leaf=paint(new T.mat,'leaf',foliage)
 const solid=new T.mat,shine=new T.basic
 // Match woodland.js's sight range. Work in plot units, so zooming or
 // turning the camera cannot switch a tree. Keep depth writes and alpha cutouts.
 const focus={value:new Float32Array(2)},layers=[]
 function rangeMaterial(mat,key,start,end,shape=''){
  const compile=mat.onBeforeCompile,prior=mat.customProgramCacheKey()
  mat.customProgramCacheKey=()=>prior+'-zx671-'+key
  mat.onBeforeCompile=function(sh,r){
   compile.call(this,sh,r)
   sh.uniforms.zxFocus=focus
   sh.vertexShader='uniform vec2 zxFocus; varying float zxVeil;\n'+sh.vertexShader.replace('#include <begin_vertex>',`
    #include <begin_vertex>
    vec2 zxAnchor=vec2(3.,-11.); // pond mesh, all other batches are instanced
    #ifdef USE_INSTANCING
     zxAnchor=instanceMatrix[3].xz;
    #endif
    float zxRange=length(zxAnchor-zxFocus);
    zxVeil=smoothstep(${start}.,${end}.,zxRange);
    ${shape}`)
   sh.fragmentShader='varying float zxVeil;\n'+sh.fragmentShader.replace('#include <color_fragment>',`
    #include <color_fragment>
    if(zxVeil>0. && fract(52.982*fract(dot(floor(gl_FragCoord.xy),vec2(.06711056,.00583715))))<zxVeil)discard;`)
  }
  mat.userData.rangeEnd=end
  mat.needsUpdate=true
  return mat
 }
 // Preserve each original branch and crown centre. The six solid leaf clusters
 // fill out while the fine, wind-blown leaf cards retract into the crown.
 const trunks=pool(tube,rangeMaterial(paint(new T.mat,'trunk',grainCode),'trunk',173,200),true)
 const canopy=pool(stone,rangeMaterial(paint(new T.mat,'canopy',foliage),'canopy',173,200,
  'transformed*=mix(vec3(1.),vec3(1.86,2.38,1.86),smoothstep(26.,58.,zxRange));'))
 for(const m of [solid,shine,bark,leaf])rangeMaterial(m,'yard',34,55)
 rangeMaterial(rock,'rocks',60,96)
 function pool(geo,material,cast=false,parent=root){
  let data=[]
  let put=(x,y,d,w,h,l,color,rx=0,ry=0,rz=0)=>{
   sl.position.set(x,y,d);sl.rotation.set(rx,ry,rz,'YXZ');sl.scale.set(w,h,l);sl.updateMatrix()
   data.push([sl.matrix.clone(),color])
  }
  put.end=()=>{
   if(!data.length)return
   const m=new T.inst(geo,material,data.length)
   data.forEach(([mx,col],i)=>{m.setMatrixAt(i,mx);m.setColorAt(i,C.setHex(col))})
   m.userData.noDye=true;m.castShadow=cast;m.receiveShadow=true;parent.add(m)
   // Cache until the last instance has completely faded, even on the near side.
   let radius=0
   for(const [mx] of data)radius=Math.max(radius,Math.hypot(mx.elements[12],mx.elements[14]))
   layers.push([m,material.userData.rangeEnd+radius+1])
   data=null
   return m
  }
  return put
 }
 const beams=pool(box,bark,true),logs=pool(tube,bark,true),pebbles=pool(stone,rock,true),fruit=pool(ball,solid),gold=pool(ball,shine),tuft=pool(stone,leaf),lamps=pool(box,shine)
 function rod(pool,a,b,w,c){
  let [x,y,d]=a,X=b[0]-x,Y=b[1]-y,D=b[2]-d
  pool(x+X/2,y+Y/2,d+D/2,w,Math.hypot(X,Y,D),w,c,Math.atan2(Math.hypot(X,D),Y),Math.atan2(X,D))
 }
 // Individually painted, irregular silhouettes. Alpha-cut cards still cast leaf shadows.
 function texture(kind){
  const cv=document.createElement('canvas'),ctx=cv.getContext('2d')
  cv.width=cv.height=256
  const mark=(x,y,w,h,a,c)=>{
   ctx.save();ctx.translate(x,y);ctx.rotate(a);ctx.fillStyle=c;ctx.beginPath()
   ctx.moveTo(-w,0);ctx.quadraticCurveTo(-w*.16,-h*1.35,w,-h*.2);ctx.quadraticCurveTo(w*.32,h*1.32,-w,0);ctx.fill();ctx.restore()
  }
  if(kind==='grass'||kind==='reed'){
   for(let i=0;i<22;i++){
    let x=F(26,229),dx=F(-47,47),y=F(15,163),k=kind==='reed'
    let g=ctx.createLinearGradient(x,255,x,y);g.addColorStop(0,'#555555');g.addColorStop(1,I(['#ddd','#fff','#bbb']))
    ctx.fillStyle=g;ctx.beginPath();ctx.moveTo(x-6,256);ctx.quadraticCurveTo(x-1,165,x+dx,y);ctx.quadraticCurveTo(x+12,179,x+6,256);ctx.fill()
    if(k&&i%4===0)mark(x+dx,y+3,25,7,1.52+dx*.006,'#fdf2ca')
   }
  }else if(kind==='plume'){
   for(let j=0;j<6;j++){
    const x=F(27,216),dx=F(-24,24),y=F(32,147)
    ctx.strokeStyle='#ccc';ctx.lineWidth=2;ctx.beginPath();ctx.moveTo(x,256);ctx.lineTo(x+dx,y);ctx.stroke()
    for(let i=0;i<16;i++)mark(x+dx+(i%2?4:-4),y+i*2,9,3,i%2?-.97:-2,'#fff')
   }
  }else{
   for(let i=0;i<400;i++){
    let a=R()*2*pi,r=Math.sqrt(R())*(99+11*Math.sin(a*6)),x=128+Math.cos(a)*r,y=129+Math.sin(a)*r*.89
    let l=Math.floor(232-y*.53+F(-34,59))
    mark(x,y,F(7,22),F(4,14),x*.012-1.5+F(-.69,.69),'rgb('+l+','+l+','+l+')')
   }
  }
  let tex=new TH.texture(cv);tex.anisotropy=2;return tex
 }
 const card=new TH.plane(1,1),cardMat=(kind,sw,code)=>paint(new T.mat({map:texture(kind),side:2,alphaTest:.39,depthWrite:true}),'card'+kind,code,sw)
 const crownMaterial=cardMat('leaf',.031,foliage),grassMaterial=cardMat('grass',.13,foliage)
 const reedMaterial=cardMat('reed',.082,'outgoingLight*=vec3(1.13,.99,.74);'),plumeMaterial=cardMat('plume',.12,'outgoingLight+=vec3(.11,.074,.036);')
 const crown=pool(card,crownMaterial,true),grasses=pool(card,grassMaterial),straw=pool(card,reedMaterial),plume=pool(card,plumeMaterial)
 rangeMaterial(crownMaterial,'sprays',32,60,'transformed*=1.-zxVeil; zxVeil=0.;')
 for(const m of [grassMaterial,reedMaterial,plumeMaterial])rangeMaterial(m,'grass',16,36,
  'transformed=(transformed+vec3(0.,.5,0.))*(1.-zxVeil)-vec3(0.,.5,0.); zxVeil=0.;')
 const ao=document.createElement('canvas');ao.width=ao.height=96
 const ctx=ao.getContext('2d'),g=ctx.createRadialGradient(48,48,0,48,48,48)
 g.addColorStop(0,'#ffffffff');g.addColorStop(.63,'#ffffff79');g.addColorStop(1,'#ffffff00');ctx.fillStyle=g;ctx.fillRect(0,0,96,96)
 const dark=new T.basic({map:new TH.texture(ao),transparent:true,opacity:.45,depthWrite:false,side:2})
 const shadow=pool(card,rangeMaterial(dark,'contact',20,42))
 function foot(x,d,w,h,c=0x38261a){shadow(x,level(x,d)+.018,d,w,h,1,c,-pi/2)}
 function fan(pool,x,y,d,w,h,c,n=3){
  for(let i=0;i<n;i++)pool(x,y+h*.46,d,w,h,1,c,F(-.17,.17),i*pi/n+F(-.39,.39),F(-.09,.09))
 }
 function tree(x,d,size,blossom=false){
  let y=level(x,d),lean=F(-.24,.24),s=size
  const pos=(a,h,b)=>[x+a*s,y+h*s,d+b*s]
  foot(x,d,2.25*s,1.89*s)
  const base=pos(0,-.09,0),fork=pos(lean*.38,.92,0),head=pos(lean,1.8,-.14)
  rod(trunks,base,fork,.225*s,0x50372a);rod(trunks,fork,head,.16*s,0x5a3d2b)
  for(let i=0;i<6;i++){
   let a=i*2.4+lean,c=Math.cos(a),b=Math.sin(a)
   rod(trunks,pos(.27*c,-.079,.27*b),pos(0,.19,0),.087*s,0x503824)
   let j=pos(lean*.5+c*.31,1.34+i*.09,b*.34),l=pos(lean+c*.69,1.71+i*.113,b*.69)
   rod(trunks,i<4?fork:head,j,.093*s,0x59402c);rod(trunks,j,l,.058*s,0x533d29)
   for(let k=0;k<5;k++){
    let p=pos(lean+c*.69+F(-.45,.45),1.86+i*.124+F(-.18,.26),b*.69+F(-.39,.4))
    let w=F(.64,1.13)*s,t=I([0x5f8859,0x91a948,0x517c51,0x719950,0x97aa5f])
    if(k===0)canopy(...p,w*.73,w*.39,w*.72,t,.2,i)
    for(let m=0;m<2;m++)crown(...p,w*1.44,w*1.16,1,t,F(-.74,.42),m*1.56+i*.43,F(-.43,.42))
    if(blossom&&k<2)fruit(p[0],p[1]-.28*s,p[2],.123,.129,.125,0xe57927)
   }
  }
 }
 for(let a of [[-3.74,-1.47,1.21],[3.78,-1.15,1.12,true],[-4.28,3.22,1.45],[3.36,5.27,1.21],[6.41,-5.63,1.32],[-1.23,-8.32,1.1],[-.45,-12.41,1.78],[7.8,-11.7,1.51],[11.45,-4.52,1.44,true],[14.68,-7.47,1.57,true],[-13.9,-8.68,1.46],[-10.55,-9.6,1.81],[-4.9,-6.2,1.65],[13.9,9.8,1.18],[-16,-9.4,1.52],[-17.4,-11.8,1.9],[-15.1,-13,1.52],[-19,-7.1,1.6],[-18.4,-5.7,1.45],[-13.4,-14.2,1.87],[8.7,-15,1.6],[5.3,-15.8,1.54]])tree(...a)
 for(let i=0;i<35;i++){
  let a=i*2.401,r=F(15.4,25),x=Math.cos(a)*r,d=Math.sin(a)*r
  if(Math.abs(d-.404*x-.8)>1.5)tree(x,d,F(1.12,2.27))
 }
 // Ground cover follows actual height samples, with gaps for desire paths, field work and porches.
 function aisle(x,d){
  return Math.min(Math.abs(x)-.55+Math.max(0,-2-d,d-2.8),Math.abs(d-.404*x-.8)-.46+Math.max(x+2,0),Math.abs(d-.33*x-1.04)-.46+Math.max(-x,0),Math.abs(x-3.25+.46*(d+8))-.42+Math.max(-8-d,d+1.95,0))
 }
 for(let i=0;i<6900;i++){
  let x=F(-17,17),d=F(-15,14),r=Math.hypot(x,d),way=aisle(x,d)
  if((Math.abs(x)<2.69&&d>-3.29&&d<2.23)||(x>4.38&&x<11.02&&d>2.48&&d<4.98)||Math.hypot((x-3)/2.63,(d+11)/1.94)<1||way<0)continue
  let v=Math.sin(x*1.29)*Math.sin(d*1.76)+Math.sin((x+d)*2.66)*.41
  if(v<-.5&&R()<.75||r>10&&R()<.43)continue
  let h=F(.084,.252)*(.94+v*.35)*(.54+.46*val(0,1,way)),y=level(x,d)
  fan(R()<.21?straw:grasses,x,y-.023,d,h*1.73,h,I([0x729549,0x8aab51,0xa8b850,0x57864d]),r>9?1:2)
  if(v>.14&&R()<.089){
   if(R()<.64)fan(plume,x,y,d,.33,.36,0xffedbf,2)
   else for(let k=0;k<6;k++)fruit(x+F(-.135,.135),y+h*F(.74,1.27),d+F(-.127,.13),.054,.043,.058,k%3?0xf1db8a:0xf3b689)
  }
 }
 for(let j=0;j<194;j++){
  let a=F(0,6.28),r=F(1.23,6.3),x=-13+Math.sin(a)*r,d=-7+Math.cos(a)*r,y=level(x,d)
  if(x>-11.5&&d>-6.4)continue
  fan(grasses,x,y-.019,d,.56,F(.16,.38),0x8ba448,3)
  if(j%5===0)fan(plume,x,y,d,.35,.54,0xe9d197,2)
  if(x<-14.7&&j%3===0)pebbles(x,y+.24,d,.94,.83,.71,0x647369,.5,a,.14)
 }
 for(let i=0;i<140;i++){
  let side=i%2?1:-1,x=side*F(1.08,2.65),d=F(.18,2.2)
  if(x<0&&d<1.05)continue
  fan(i%3===0?straw:grasses,x,level(x,d)-.018,d,.28,.14,0x8ea957,2)
 }
 // Irregular rock shelves recede from the stream and wrap around the woodcutting slope.
 for(let i=0;i<115;i++){
  let a=i*.354,r=F(9.9,19.2),x=i<30?F(-8,-3):Math.sin(a)*r,d=i<30?F(-12,-9):Math.cos(a)*r
  if(aisle(x,d)<1.4||Math.hypot(x+13,d+7)<2.8||Math.abs(d)<6||Math.hypot(x-3,d+11)<4.1||Math.hypot(x-13,d+6)<2)continue
  let w=F(.45,1.68),h=w*F(.47,1.9)*(i<30?1.38:1)
  pebbles(x,level(x,d)+h*.22,d,w,h,w*.77,I([0x606e68,0x888674,0x586364,0x878775]),F(-.3,.29),F(0,3),F(-.25,.25))
  if(R()<.64)tuft(x,level(x,d)+h*.55,d,w*.79,h*.26,w*.73,0x647936,0,a)
 }
 // Each ridge has a different contour. Tint fades to mist at the valley floor.
 let hills=[]
 for(let n=0;n<3;n++){
  const geo=new TH.plane(1,1,176,12),p=geo.getAttribute('position')
  for(let i=0;i<p.count;i++){
   let a=(i%177)/176*2*pi,k=1-Math.floor(i/177)/12,r=33+n*16+9*k+Math.sin(5*a)*2
   let h=6+4.8*n+Math.sin(6*a+n*2.2)*2.6+Math.sin(15*a+3*n)*1.35+Math.sin(32*a+n)*.86+Math.cos(57*a)*.33
   p.setXYZ(i,r*Math.sin(a),level(0,0)-3+(h+4)*k,r*Math.cos(a))
  }
  geo.computeVertexNormals()
  let mat=new T.basic({color:[0x487d73,0x73a69d,0x96bbb4][n],side:2,fog:false,transparent:true,depthWrite:false})
  mat.onBeforeCompile=sh=>{
   Object.assign(sh.uniforms,u)
   sh.vertexShader='varying float ridgeH;\n'+sh.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\nridgeH=uv.y;')
   sh.fragmentShader='varying float ridgeH;uniform float zxNight,zxWarm,zxRain;\n'+sh.fragmentShader.replace('#include <opaque_fragment>',`
     vec3 hazeColor=mix(vec3(.53,.76,.75),vec3(.98,.7,.49),zxWarm*.63);
     outgoingLight=mix(hazeColor,outgoingLight,smoothstep(.14,1.,ridgeH)*(.94-zxRain*.4));
     outgoingLight=mix(outgoingLight,vec3(.032,.068,.115)+outgoingLight*.072,zxNight);
     #include <opaque_fragment>`)
  }
  let mesh=new T.Mesh(geo,mat);mesh.renderOrder=-10-n;mesh.userData.noDye=true;root.add(mesh);hills.push(mesh)
 }
 // Three fallow plots, with baked-in ridges and independently clearable vegetation.
 for(let j=0;j<3;j++){
  for(let a=0;a<4;a++)for(let i=0;i<12;i++){
   let x=5+j*2+a*.438,d=2.75+i*.15,h=level(x,d)
   pebbles(x,h+.023,d,.421,.137,.284,I([0x98633e,0x976344,0x8b5639,0x935d41]),.05,F(-.13,.13),0)
   for(let k=0;k<2;k++)pebbles(x+F(-.15,.15),h+.087,d+F(-.067,.067),.047,.034,.041,0x604432)
  }
  for(let i=0;i<21;i++){
   let x=4.66+j*2,d=2.55+i*.101
   pebbles(x,level(x,d)+.049,d,.214,.134,.188,i%3?0x9c854e:0x89824d,.1,i)
  }
 }
 for(let i=0;i<14;i++){
  let x=4.4+i*.52,y=level(x,2.23)
  logs(x,y+.247,2.23,.066,.54,.066,0x6c452f,.075,.16,F(-.15,.15))
  for(let h of [.23,.38])if(i<13)rod(logs,[x,y+h,2.23],[x+.52,level(x+.52,2.23)+h,2.23],.045,0xaa8150)
  if(i%2)fan(plume,x,y,2.14,.43,.46,0xf6cb7e,2)
 }
 const post=level(9.8,2.6)
 logs(9.8,post+.65,2.6,.068,1.4,.063,0x755232)
 rod(logs,[9.31,post+.89,2.58],[10.26,post+.93,2.63],.055,0x85573b)
 fruit(9.8,post+1.09,2.6,.23,.25,.23,0xffd599)
 logs(9.8,post+1.21,2.6,.55,.04,.55,0xc89743);logs(9.8,post+1.28,2.6,.27,.12,.29,0x936335)
 beams(9.8,post+.78,2.6,.275,.47,.175,0x566e79,0,.07)
 beams(9.8,post+.96,2.6,.72,.163,.17,0x566e79,0,0,.066)
 for(let i=0;i<5;i++)beams(9.8+Math.sin(i)*.11,post+.91-i*.033,2.715,.224,.08,.04,0xba4924,0,.12,-.2)
 // Water is a separate shallow basin with a scalloped margin and animated sky reflections.
 let cy=level(3,-11)+.053
 const waterGeo=new TH.circle(1,112)
 const wp=waterGeo.getAttribute('position')
 for(let i=1;i<wp.count;i++){
  let a=(i-1)*2*pi/112,r=1+.038*Math.sin(7*a)+.027*Math.cos(11*a)
  wp.setXYZ(i,Math.cos(a)*2.62*r,Math.sin(a)*1.77*r,0)
 }
 const wet=paint(new T.basic({side:2}),'water',`
 vec2 basin=(zxPlot-vec2(3.,-11.))/vec2(2.62,1.77);
 float radius=length(basin);
 vec2 stream=zxPlot*vec2(.16,.48);
 float wr=texture2D(zxGrain,stream*.32+vec2(.021*zxNow,.011*zxNow)).r;
 float ripple=texture2D(zxGrain,stream*.67+vec2(.035*zxNow+wr*.041,-.017*zxNow)).g;
 float skyPatch=smoothstep(.53,.84,wr+.27*(ripple-.5)+basin.y*.17);
 vec3 sea=mix(vec3(.021,.109,.139),vec3(.082,.319,.292),smoothstep(.14,.94,radius+.11*wr));
 sea=mix(sea,vec3(.31,.63,.64),skyPatch*.39);
 float treeLine=sin(zxPlot.x*6.1+wr*.72+ripple)*.11+cos(zxPlot.x*2.6)*.19;
 float reflection=smoothstep(.41,.55,-basin.y+treeLine+.32*(wr-.48)+.19*ripple);
 sea=mix(sea,vec3(.017,.096,.088)+.065*ripple,reflection*.79);
 sea+=vec3(.67,.82,.73)*smoothstep(.78,.87,ripple)*.64;
 sea+=vec3(.54,.87,.79)*smoothstep(.89,.94,radius+.042*wr)*.44;
 for(int i=0;i<4;i++){
  float t=fract(zxNow*.325+float(i)*.247);
  vec2 center=vec2(sin(float(i)*32.),cos(float(i)*19.))*.56;
  float wave=abs(length((basin-center)*vec2(1.45,1.))-.23*t);
  sea+=vec3(.59,.83,.82)*(1.-smoothstep(.002,.009,wave))*(1.-t);
 }
 outgoingLight=mix(sea*.87,sea*vec3(.10,.22,.33),zxNight);
 `)
 rangeMaterial(wet,'pond',45,70)
 const pond=new T.Mesh(waterGeo,wet);pond.userData.noDye=true;pond.position.set(3,cy,-11);pond.rotation.x=-pi/2;root.add(pond)
 for(let i=0;i<103;i++){
  let a=i*2*pi/103,r=1+.038*Math.sin(7*a)+.027*Math.cos(11*a)
  let x=3+2.62*Math.cos(a)*r,d=-11-1.77*Math.sin(a)*r,y=level(x,d),w=F(.16,.43)
  pebbles(x,cy-.027,d,w,w*F(.68,1.41),w*.93,I([0x5c7068,0x9b9574,0x777964,0x5c685d]),F(-.44,.16),a,.22)
  if(i%7<5&&Math.hypot(x-3,d+9)>.68){
   fan(straw,x,y,d,.42,F(.34,.74),0xb29d50,2)
   if(i%3===0)fan(plume,x,y,d,.29,.72,0xffe4b0,2)
  }
 }
 // One independently animated carp and wake, linked to the fishing node.
 let carp=new T.Group(),tail=new T.Group()
 root.add(carp);carp.add(tail);tail.position.z=-.116
 const fishPart=(obj,col,x,y,d,w,h,l,a=0)=>{
  let m=new T.Mesh(ball,new T.mat({color:col}))
  m.position.set(x,y,d);m.scale.set(w,h,l);m.rotation.y=a;m.userData.noDye=true;obj.add(m)
 }
 fishPart(carp,0xde7335,0,-.012,0,.105,.082,.31)
 fishPart(carp,0xf6d6a3,0,.012,.036,.074,.038,.102)
 fishPart(carp,0xb44816,0,.029,-.051,.021,.032,.09)
 for(let i of [-1,1]){
  fishPart(carp,0x302618,i*.028,.011,.089,.017,.021,.019)
  fishPart(carp,0xe8a75b,i*.061,.007,-.016,.033,.012,.095,-i*.59)
  fishPart(tail,0xc15a2a,i*.031,.009,-.049,.043,.019,.145,-i*.47)
 }
 function swim(s){
  const t=u.zxNow.value,r=.34*t,a=Math.sin(r),b=Math.cos(r)
  carp.visible=W.left(s,'fish')>0&&W.dist(s.pos,W.xy('fish'))<11
  carp.position.set(3+1.22*a,cy+.009+.007*Math.sin(t*3),-11+.67*b)
  carp.rotation.y=Math.atan2(1.22*b,-.67*a)
  tail.rotation.y=Math.sin(t*6.5)*.46
 }
 let pads=pool(new TH.circle(.5,16),solid),lotus=pool(ball,solid)
 for(let i=0;i<36;i++){
  let a=R()*pi*2,r=F(.68,.89),x=3+Math.cos(a)*2.54*r,d=-11+Math.sin(a)*1.72*r,w=F(.12,.295)
  pads(x,cy+.01,d,w,w,1,0x4c8357,-pi/2,0,a)
  if(i%6===0)for(let j=0;j<7;j++)lotus(x+.042*Math.sin(j),cy+.053,d+.042*Math.cos(j),.069,.097,.069,0xf9babb,.26,j)
 }
 for(let i=0;i<7;i++)beams(3,cy+.04,-9.02-i*.135,.78+F(-.04,.04),.052,.122,0x94643c,0,F(-.038,.04))
 for(let side of [-1,1])for(let a of [-9.84,-9.16])logs(3+side*.354,cy+.04,a,.08,.42,.076,0x623e29)
 // Home details use the same foundation elevation as the shell.
 let homeY=level(0,-2.05)
 const wood=0x613a21,bronze=0xc4904b
 foot(0,-1.45,7.4,3.25);foot(-2,.68,1.38,1.01);foot(-.76,-.54,1.47,.71);foot(1.39,-.59,1.47,.71)
 for(let side of [-1,1]){
  lamps(side*1.46,homeY+.554,-1.056,.66,.477,.01,0xe2a65d)
 }
 const windows=lamps.end()
 const petals=pool(ball,solid), blossom=0xffb6ac
 for(let k of [[-3.74,-1.47,1.21],[3.78,-1.15,1.12],[-.45,-12.41,1.78],[7.8,-11.7,1.51]]){
  let [x,d,s]=k
  for(let j=0;j<194;j++){
   let a=F(0,6.28),r=F(.57,1.15)*s
   let y=level(x,d)+s*(2.67-.4*r/s+F(-.31,.32))
   petals(x+r*Math.cos(a),y,d+r*Math.sin(a),.059*s,.043*s,.062*s,j%2?blossom:0xffffe1,F(-1,1),a,F(-.7,.7))
  }
 }
 const blossoms=petals.end()
 let hearth=new TH.point(0xff9d44,0,.214,1.7),glow=new TH.point(0xffb45d,0,.24,1.7)
 root.add(hearth,glow);hearth.position.set(1.34,homeY+.42,-.17);glow.position.set(-.71,homeY+.88,-.54)
 // Sun-drying frame and woven sieves
 const A=level(-2.37,-.57)
 for(let x of [-2.74,-1.69])logs(x,A+.54,-.41,.063,1.09,.06,wood)
 rod(logs,[-2.85,A+1.07,-.42],[-1.61,A+1.07,-.42],.057,0x9b713e)
 for(let j=0;j<9;j++){
  let x=-2.68+j*.114,len=F(.24,.52)
  logs(x,A+1.035-len/2,-.41,.009,len,.009,0xb78548)
  for(let k=0;k<7;k++)fruit(x+F(-.021,.021),A+1.02-len*k/7,-.39+F(-.022,.022),.056,.094,.056,j%3?I([0xc13016,0xf66015,0xa22512]):0xe8a638)
 }
 for(let j=0;j<3;j++){
  let x=1.32+j*.35,d=.57+j*.28,y=level(x,d)
  foot(x,d,.66,.55)
  logs(x,y+.115,d,.32,.194,.32,0xb38347)
  for(let k=0;k<7;k++)logs(x,y+.026*k+.042,d,.326-.009*k,.014,.329-.009*k,0x704331)
  for(let k=0;k<20;k++)fruit(x+F(-.084,.084),y+F(.2,.248),d+F(-.081,.081),.078,.082,.079,j===0?0xf1a335:j===1?0x7d9b40:0xa84117)
 }
 const fence=0x75432b
 for(let side of [-1,1]){
  let x=side*.76,d=2.22,y=level(0,0)
  logs(x,y+.44,d,.135,.058,.135,0x97713c)
  logs(x,y+.51,d,.135,.033,.135,0x806342)
  for(let j=0;j<6;j++){
   let a=side*(.87+.39*j)
   for(let k=0;k<2;k++)logs(a,y+.407+k*.028,d,.081,.022,.079,0xb29157)
  }
  for(let i=0;i<45;i++){
   let a=side*F(1.03,2.8),b=F(2.06,2.61),h=F(.08,.24)
   tuft(a,level(a,b)+h*.56,b,h*1.36,h,h*1.66,I([0x52673c,0x69853e,0x788746]),.2,i)
   if(i%6===0)fruit(a,level(a,b)+h,b,.079,.08,.087,0xf8dd87)
  }
 }
 const lilies=pads.end(),flowers=lotus.end()
 for(let obj of [trunks,canopy,beams,logs,pebbles,fruit,gold,tuft,crown,grasses,straw,plume,shadow])obj.end()
 const limit=Math.max(...layers.map(([,cut])=>cut))
 // Local falloff avoids changing the rest of Changsha.
 const seen=new WeakSet()
 let scene=group;while(scene.parent)scene=scene.parent
 function dye(node){
  if(!node.isMesh||root===node.parent||node.userData.noDye)return
  for(let mat of [].concat(node.material||[])){
   if(seen.has(mat)||mat.isMeshBasicMaterial||mat.isShaderMaterial||mat.transparent)continue
   seen.add(mat)
   if(mat.name==='Loam')paint(mat,'earth',`
    float gx=zxPlot.x,gy=zxPlot.y;
    float soilG=texture2D(zxGrain,zxPlot*.028).r;
    float soilF=texture2D(zxGrain,zxPlot*.27).g;
    float courtyard=max(abs(gx)-2.76,abs(gy+.44)-2.75);
    float path=min(abs(gy-.404*gx-.8)+max(gx+2.,0.),abs(gy-.33*gx-1.04)+max(-gx,0.));
    path=min(path,abs(gx-3.25+.46*(gy+8.))+max(0.,max(-8.-gy,gy+1.95)));
    float dirt=1.-smoothstep(.29,.77,min(courtyard+.33,path)+.32*(soilF-.5)+.28*(soilG-.5));
    float grad=smoothstep(.12,.92,soilG);
    vec3 sod=mix(vec3(.115,.43,.143),vec3(.61,.86,.165),grad);
    if(zxYr>1.5)sod=mix(vec3(.20,.37,.236),vec3(.79,.55,.15),grad);
    if(zxYr>2.5)sod=mix(vec3(.169,.324,.268),vec3(.664,.57,.288),grad);
    vec3 pathColor=mix(vec3(.38,.21,.098),vec3(.78,.56,.289),.29+.51*soilF+.2*grad);
    vec3 earth=mix(sod,pathColor,dirt);
    earth=mix(earth,vec3(.82,.91,.96),zxSnow*smoothstep(.23,.68,soilG*.52+soilF*.48-dirt*.25));
    outgoingLight=mix(outgoingLight,earth*(.09+.7*dot(outgoingLight,vec3(.49,1.74,.27)))*(1.-zxNight*.35),zxBlend*(1.-smoothstep(15.,23.,length(zxPlot)))*.85);
   `)
   else if(mat===z.yardMat)paint(mat,'walls',grainCode)
   else if(node.isSkinnedMesh||mat===z.familyMat)paint(mat,'cloth',`
    float key=clamp(dot(normal,normalize(vec3(.39,.65,.53))),0.,1.);
    float edge=pow(1.-abs(dot(normal,normalize(vViewPosition))),3.);
    outgoingLight=mix(outgoingLight,outgoingLight*(.80+.22*smoothstep(.32,.48,key)+.09*step(.80,key))+edge*vec3(.22,.16,.077)*(1.-zxNight*.6),zxBlend);`)
   else if(mat.name==='Canopy')paint(mat,'grove')
  }
 }
 scene.traverse(dye)
 const warmSky=new T.color(0xffd392)
 let elapsed=0
 function tick(s,dt,mode){
  const dist=W.dist(s.pos,[923,587]),amount=1-val(20,30,dist)
  root.visible=!hidden()&&dist<limit
  u.zxBlend.value=root.visible?amount:0
  if(scene.fog)z.uniforms.haze.value.copy(scene.fog.color)
  if(!root.visible)return
  focus.value[0]=s.pos[0]-923;focus.value[1]=s.pos[1]-587
  for(const [obj,cut] of layers)obj.visible=dist<cut
  pond.visible=dist<83
  glow.visible=hearth.visible=amount>0
  const sky=mode.weather,yr=mode.season,night=z.uniforms.night.value
  u.zxNow.value+=dt;u.zxYr.value=yr;u.zxRain.value=sky===2?1:sky===1?.48:0;u.zxSnow.value=sky===3?1:0
  u.zxNight.value=night;u.zxWarm.value=Math.max(0,1-Math.min(Math.abs(s.t-423),Math.abs(s.t-1030))/118)
  let warm=u.zxWarm.value
  z.light.intensity+=amount*(1-night)*.31;z.light.color.lerp(C.setHex(night>.32?0x9bbcee:warm>.46?0xffbc75:0xffedcd),.56*amount)
  z.hemi.color.lerp(C.setHex(night>.32?0x7fabdc:0xc6eefb),.68*amount)
  z.hemi.intensity+=amount*(.38+.15*night)
  if(amount>0)z.uniforms.haze.value.lerp(C.setHex(sky===2?0x9db9b5:sky===3?0xd0dedb:0xb5e2df).lerp(warmSky,warm*.65),amount)
  swim(s)
  lilies.visible&&=yr<2;flowers.visible&&=yr<2;blossoms.visible&&=yr===0
  windows.visible&&=night>.12||sky===2
  glow.intensity=amount*(.014*night+.004*warm);hearth.intensity=amount*(.013+.004*Math.sin(9*u.zxNow.value))*(s.ready>s.t?1:night)
  const ridge=1-val(14,22,dist)
  for(const m of hills){m.visible=ridge>0;m.material.opacity=ridge*ridge*(3-2*ridge)}
  if(amount>0&&(elapsed+=dt)>6){elapsed=0;scene.traverse(dye)}
 }
 return {tick,level,root}
}
