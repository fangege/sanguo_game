// The draw layer works in local survey units. It never writes to the nav mesh.
function liuyang2(T,z){
 const f=z.f,root=new a5,unit=.082,base=(x,d)=>f.base(x,d)/unit
 let scene=z.group
 while(scene.parent)scene=scene.parent
 root.name='东屯渡 · 春水两岸'
 root.position.copy(T.vec([820,555,0]));root.scale.set(k2,unit,L2);scene.add(root)
 const U={lvTime:{value:0},lvSky:{value:new F1()},lvLight:{value:new F1()},lvYear:{value:0},lvMist:{value:0},lvRain:{value:0},lvSnow:{value:0},lvWarm:{value:0},lvDark:z.uniforms.night,lvMix:{value:1},lvRange:{value:1},lvFocus:{value:new u1()},lvEye:{value:new u1()},lvWalk:{value:0}}
 const clamp=x=>Math.max(0,Math.min(x,1)),pi=Math.PI,cos=Math.cos,sin=Math.sin
 let seed=6842
 const R=()=>((seed=seed*16807%2147483647)/2147483647),F=(a,b)=>a+(b-a)*R(),pick=a=>a[Math.floor(R()*a.length)]
 function brush(){
  const c=document.createElement('canvas');c.width=c.height=512
  const p=c.getContext('2d')
  function leaf(x,y,w,h,ang,k){
   p.save();p.translate(x,y);p.rotate(ang);p.beginPath();p.moveTo(-w,0);p.bezierCurveTo(-w*.4,-h,w*.42,-h,w,0);p.bezierCurveTo(w*.14,h,-w*.58,h,-w,0)
   p.fillStyle='rgb('+k+','+k+','+k+')';p.fill();p.restore()
  }
  for(let j=0;j<68;j++){
   let a=j*2.399,r=174*Math.sqrt(j/68),x=252+cos(a)*r,y=266+sin(a)*r*.91
   for(let i=0;i<42;i++){
    let t=F(0,6.28),d=F(1,51),w=F(11,26),k=Math.min(255,Math.floor(88+.202*(430-y)+F(-55,47)+.86*d))
    leaf(x+cos(t)*d,y+sin(t)*d,w,w*F(.45,.83),-.65+.66*cos(t)+F(-.5,.7),k)
   }
  }
  let tex=new g2(c);tex.needsUpdate=true;return tex
 }
 U.lvLeaf={value:brush()}
 const vs=`
 attribute vec3 pigment;attribute vec3 bend;varying vec3 tint;varying vec3 site;varying vec2 uv0;varying float fogD;
 uniform float lvTime,lvRain;
 void main(){
  vec3 p=position;
  float t=lvTime;
  float w=sin(p.x*.8+p.z*.47+t*1.83)+.39*sin(p.z*1.6+t*3.5)+.22*sin(p.x*3.23+t*4.);
  p.x+=bend.x*w*(1.+lvRain*.56);
  p.z+=bend.x*.48*sin(p.x+p.z+t*2.);
  vec4 v=modelViewMatrix*vec4(p,1.);
  #ifdef LEAF
   vec3 side=vec3(viewMatrix[0][0],0.,viewMatrix[2][0]);
   vec3 shift=normalize(side)*bend.y+vec3(0,bend.z,0);
   v=modelViewMatrix*vec4(p+shift,1.);
   v.y+=.018*abs(viewMatrix[1][2])*bend.z;
  #endif
  fogD=length(v.xyz);site=p;tint=pigment;uv0=uv;
  gl_Position=projectionMatrix*v;
 }`
 const fs=`
 uniform sampler2D lvLeaf;
 uniform vec3 lvSky,lvLight,lvEye,lvFocus;uniform float lvRange,lvWalk;
 uniform float lvTime,lvYear,lvMist,lvSnow,lvRain,lvWarm,lvDark,lvMix;
 varying vec3 tint,site;varying vec2 uv0;varying float fogD;
 void main(){
  vec3 c=tint;float alpha=1.;
  #ifdef LEAF
   #ifndef RANGE
    if(lvWalk>.5){
     vec3 to=lvFocus-lvEye;
     float f=clamp(dot(site-lvEye,to)/max(.001,dot(to,to)),0.,1.);
     if(f<1.&&distance(lvEye+to*f,site)<.61)discard;
    }
   #endif
   vec4 q=texture2D(lvLeaf,uv0);
   if(q.a<.42)discard;
   vec2 a=uv0-.5;
   float scatter=clamp(.19+a.y*.96-.69*a.x+q.r*.35,.05,.97);
   c*=vec3(.18,.27,.39)+vec3(1.43,1.08,.66)*scatter;
   c*=.43+.94*q.r;
  #endif
  #ifdef SHADE
   alpha=.39*max(0.,1.-length(uv0*2.-1.));alpha*=alpha*5.4;
  #endif
  #ifdef GREEN
   float v=dot(c,vec3(.31,.56,.13));
   if(lvYear==1.)c*=vec3(.78,.93,1.04);
   if(lvYear==2.)c=mix(c,v*vec3(1.63,.93,.29),.43+.4*sin(site.x*2.3+site.z*.73));
   if(lvYear==3.)c=mix(c,v*vec3(1.08,1.03,.82),.59);
   c=mix(c,vec3(.79,.90,.96),lvSnow*smoothstep(.15,.55,v)*.88);
  #endif
  c*=lvLight;
  #ifdef RANGE
  c*=.87+.09*sin(site.x*1.72+site.z*.73)+.08*cos(site.y+site.z*2.7);
  #endif
  float mist=(.72*smoothstep(.53,7.85,fogD)+.28*smoothstep(1.4,4.6,fogD));
  mist=mix(mist,1.,lvMist*smoothstep(.45,4.7,fogD)*.73);
  #ifdef RANGE
   mist=.16+.72*smoothstep(2.9,10.4,fogD)+lvMist*.15;
   c=mix(lvSky,mix(c,lvSky,clamp(mist+.015,.12,.97)),lvRange);
  #else
   c=mix(c,lvSky,min(.99,mist*.93));
  #endif
  gl_FragColor=vec4(c,alpha);
  #include <colorspace_fragment>
 }`
 const units=[],paints=new Map()
 function batch(label,flags='',reach=88){
  const pos=[],rgb=[],uv=[],bend=[],idx=[]
  function point(x,y,d,C,amp=0,u=0,v=0,w=0,h=0){
   pos.push(x-820,y,d-555);rgb.push(C.r,C.g,C.b);uv.push(u,v);bend.push(amp,w,h)
  }
  function finish(){
   if(!idx.length)return
   const g=new l5
   for(const [k,v,n] of [['position',pos,3],['pigment',rgb,3],['bend',bend,3],['uv',uv,2]])g.setAttribute(k,new W1(v,n))
   g.setIndex(idx);g.computeBoundingSphere();g.boundingSphere.radius+=1.9
   const shade=flags.includes('SHADE')
   if(!paints.has(flags))paints.set(flags,new J2({uniforms:U,defines:Object.fromEntries(flags.split(' ').filter(Boolean).map(k=>[k,1])),vertexShader:vs,fragmentShader:fs,transparent:shade,depthWrite:!shade,side:g5}))
   const m=new e5(g,paints.get(flags));m.name=label;
   if(label==='树冠 · 暗叶'||label==='树身与树枝'||label==='水岸碎石'){m.castShadow=true}
   m.userData.noDye=true;root.add(m);units.push([m,reach])
   pos.length=rgb.length=uv.length=bend.length=idx.length=0
  }
  function quad(){const i=pos.length/3;idx.push(i,i+1,i+2,i,i+2,i+3)}
  function tri(){const i=pos.length/3;idx.push(i,i+1,i+2)}
  return {point,finish,quad,tri}
 }
 const tint=(c,m=1)=>new F1(c).multiplyScalar(m)
 const wood=batch('树身与树枝'),leaf=batch('枝头 · 光叶','LEAF GREEN'),grass=batch('岸草 · 田埂','GREEN'),bud=batch('花簇与芦穗'),hill=batch('远岫与林带','RANGE GREEN',190),shadow=batch('根部阴影','SHADE'),bank=batch('水岸碎石'),trees=batch('树冠 · 暗叶','GREEN'),bloom=batch('花树','LEAF')
 const band=batch('山脚杂木','RANGE LEAF GREEN'),feet=batch('人物落影','SHADE')
 function patch(x,y,d,r,c=0x203735,s=.65,g=shadow){
  const C=tint(c);g.quad()
  for(let [a,b] of [[-1,-1],[-1,1],[1,1],[1,-1]])g.point(x+r*a,y,d+b*s*r,C,0,(a+1)*.5,(b+1)*.5)
 }
 function tuftCard(g,x,y,d,w,h,c,amp=0){
  g.quad()
  for(const [u,v] of [[0,0],[1,0],[1,1],[0,1]])g.point(x,y,d,c,amp*(v+.16),u,v,(u-.5)*w,(v-.5)*h)
 }
 function limb(a,b,r,s,c,g=wood){
  const n=6
  let v=new u1(...b).sub(new u1(...a)).normalize(),t=new u1(0,0,1).cross(v).normalize(),k=v.clone().cross(t)
  const rim=(p,j,h,lit)=>{
   let A=j*pi*2/n,X=t.x*cos(A)+k.x*sin(A),Y=t.y*cos(A)+k.y*sin(A),Z=t.z*cos(A)+k.z*sin(A)
   g.point(p[0]+X*h,p[1]+Y*h,p[2]+Z*h,tint(c,lit*(.7+.33*Y-.23*X+.12*Z)))
  }
  for(let j=0;j<n;j++){g.quad();rim(a,j,r,.78);rim(b,j,s,1.18);rim(b,j+1,s,1.18);rim(a,j+1,r,.78)}
 }
 function blob(g,x,y,d,w,h,l,c,n=8){
  const rings=[],phase=R()*3
  for(let j=0;j<5;j++){
   let row=[],u=j*pi/4
   for(let i=0;i<n;i++){
    const a=phase+i*pi*2/n,v=sin(u)*F(.87,1.14),p=v*cos(a),q=v*sin(a),k=-cos(u)
    row.push([x+p*w,y+h*k,d+q*l,tint(c,(.82-.24*p+.43*k+.19*q)*F(.93,1.08))])
   }
   rings.push(row)
  }
  for(let j=0;j<4;j++)for(let i=0;i<n;i++){
   let a=rings[j],b=rings[j+1],k=(i+1)%n
   g.quad();for(let p of [a[i],b[i],b[k],a[k]])g.point(...p)
  }
 }
 const lime=[0x88b23d,0xa0bc45,0x679b45,0x80af42,0x569544],pine=[0x50854a,0x377a52,0x559550],pink=[0xe58589,0xf7a297,0xffc2a7]
 function crown(x,y,d,r,fl=false,shade=.92){
  const palette=fl?pink:lime
  blob(fl?bud:trees,x,y,d,r*.68,r*.51,r*.64,fl?0xc37871:pick(pine),8)
  for(let i=0;i<41;i++){
   let a=i*2.4,up=(i/40-.41)*1.56,rad=Math.sqrt(1-up*up*.72),X=rad*cos(a),Z=rad*sin(a),W=F(.71,1.21)*r
   tuftCard(fl?bloom:leaf,x+X*r*.81,y+up*r*.76,d+Z*r*.82,W,W*F(.87,1.19),tint(pick(palette),shade*(.86+.44*up-.24*X+.12*Z)),.046*r)
  }
 }
 function bush(x,d,r,fl=false,H=base(x,d)){
  if(H<.035)return
  r*=.87
  patch(x,H+.034,d,1.63*r)
  for(let j=0;j<3;j++){
   let a=j*2.14,A=x+cos(a)*r*.32,B=d+sin(a)*r*.32
   let c=pick(pine)
   for(let k=0;k<8;k++){
    let u=F(0,2*pi),w=r*F(.46,1),t=F(.2,.76)
    tuftCard(leaf,A+.45*r*cos(u),H+r*t,B+.44*r*sin(u),w,w*1.06,tint(t>.53?pick(lime):c,.68+t*.54),.024)
   }
  }
  if(fl)for(let i=0;i<11;i++)tuftCard(bloom,x+F(-r,r)*.7,H+r*F(.65,.94),d+F(-r,r)*.6,r*.34,r*.28,tint(pick(pink)),.021)
 }
 function tree(x,d,h,type=0){
  let y=base(x,d)-.025
  const w=h*.046,C=0x725440,A=[x,y,d],B=[x+h*F(-.066,.066),y+h*.39,d+h*F(-.041,.041)]
  limb(A,B,w*1.2,w*.78,C)
  patch(x,y+.086,d,h*.46);patch(x+h*.26,y+.078,d-h*.17,h*.55,0x2a553e,.78)
  for(let i=0;i<5;i++){
   let a=i*2.4,R=h*(i===0?.054:F(.14,.28)),p=[B[0]+R*cos(a)*.59,y+h*(i?.54:.7),B[2]+R*sin(a)*.42],q=[B[0]+R*cos(a),y+h*(i===0?.94:F(.6,.81)),B[2]+R*sin(a)]
   limb(B,p,w*.65,w*.43,C);limb(p,q,w*.46,.018,C)
   let r=h*F(.19,.328);crown(...q,r,type===2,i?.97:1.24)
   if(type===1)for(let b=0;b<17;b++){
    let a=F(0,pi*2),X=q[0]+r*cos(a)*.89,Z=q[2]+r*sin(a)*.94,H=r*F(.6,1.8)
    for(let j=0;j<6;j++){
     let J=j/6
     tuftCard(leaf,X+cos(a)*J*.18,q[1]-J*H,Z+sin(a)*J*.21,r*(.28-.16*J),H*.41,tint(j<3?0x83a635:0x9ebb3d,.9+.2*J),.095*J)
    }
   }
  }
  bush(x-.42,d+.17,h*.158)
 }
 function spray(x,d,y,size,n,rush=false,flowers=false){
  let H=size*F(.7,1.25)
  if(!rush&&Math.hypot(x-821.53,d-561.05)<1.9)H*=.78
  const c=rush?pick([0x8eae44,0x788c37,0x629350]):pick([0x8db642,0xa6c953,0x91b846,0x6da63e,0x7ea545])
  for(let k=0;k<n;k++){
   let a=F(0,6.28),r=H*F(.09,.62),X=x+r*cos(a),Z=d+r*sin(a),h=H*F(.58,1.23),u=cos(a),v=sin(a),w=Math.min(.039,H*(rush?.047:.132)),s=h*F(.14,.56)
   grass.tri()
   grass.point(X-w*v,y,Z+w*u,tint(c,.32));grass.point(X+w*v,y,Z-w*u,tint(c,.48));grass.point(X+s*u,y+h,Z+s*v,tint(c,F(1.12,1.61)),h*.095)
   if((rush&&k===1&&R()<.52)||(flowers&&k%3===0)){
    const Y=y+h*1.16,X1=X+s*u,Z1=Z+s*v,C=tint(rush?0xc8a95e:pick([0xffdb40,0xffe551,0xfff9df,0xfffbdb,0xf9957c,0xafa2ff]),1.26)
    const p=rush?.021:F(.019,.04)
    bud.tri();bud.point(X-.006,y,Z,tint(0x668540));bud.point(X+.006,y,Z,tint(0x86a642));bud.point(X1,Y,Z1,tint(0x87a347),h*.095)
    for(let j=0;j<5;j++){
     let u=cos(j*1.257),v=sin(j*1.257),B=rush?.118:p*(.33+.27*u)
     bud.quad()
     for(let [q,w] of [[.06,0],[.67,.42],[1.14,0],[.67,-.42]])bud.point(X1+p*(q*u-w*v),Y+B*q,Z1+p*(q*v+w*u),C,h*.095)
    }
   }
  }
 }
 function meadow(x,d,r,n,flowers=false,offset=.025){
  for(let i=0;i<n;i++){
   let a=R()*6.28,b=r*Math.sqrt(R()),X=x+cos(a)*b,Z=d+b*sin(a)*.69,y=base(X,Z)
   if(y>.06)spray(X,Z,y+offset,F(.085,.245),6,false,flowers&&R()<.33)
  }
 }
 // Trace the two actual bank contours and stop short of the ferry slips.
 function edge(d,sign){
  let a=825+(d-555)*.37,b=a+sign*16
  for(let j=0;j<13;j++){const c=(a+b)*.5;if(base(c,d)>.003)b=c;else a=c}
  return (a+b)*.5
 }
 function stripe(X,Z,A,B,w,h,g,C){
  let n=Math.ceil(Math.hypot(X-A,Z-B)*3.1),ang=Math.atan2(B-Z,A-X)
  let prev
  for(let j=0;j<=n;j++){
   let t=j/n,x=X+(A-X)*t,d=Z+(B-Z)*t,row=[]
   for(let k=-1;k<=1;k++){
    const u=w*(k*F(.63,1.3)+sin(t*12)*.11),a=x-sin(ang)*u,b=d+cos(ang)*u
    row.push([a,base(a,b)+h*(k===0?F(.8,1.23):.15),b,tint(C,(k===0?1.02:.68)*F(.89,1.12))])
   }
   if(prev)for(let k=0;k<2;k++){
    g.quad();for(let p of [prev[k],prev[k+1],row[k+1],row[k]])g.point(...p)
   }
   prev=row
  }
 }
 function river(){
  for(const sign of [-1,1]){
   let prev
   for(let j=0;j<=218;j++){
    const d=523+j*.28,x=edge(d,sign),gap=Math.abs(d-555.12)<1.36
    const row=[]
    for(let i=0;i<=6;i++){
     let t=i/6,r=.17*sin(d*1.39)+.081*sin(d*3),a=x+sign*(-.14+t*(2.14+.39*cos(.91*d))+r)
     let y=base(a,d)+(i===0||i===6?-.061:.028+.066*sin(t*pi)+F(.0,.043))
     row.push([a,y,d,tint([0x8db89d,0xc0b787,0xcfc082,0x9ca955,0x93b344,0x88af39,0x72974a][i],F(.91,1.12))])
    }
    if(!gap&&prev)for(let k=0;k<6;k++){
     bank.quad();for(let p of [prev[k],row[k],row[k+1],prev[k+1]])bank.point(...p)
    }
    prev=gap?null:row
    if(gap)continue
    for(let i=0;i<4;i++){
     let a=x+sign*F(.24,1.68),Y=Math.max(-.04,base(a,d))+.06
     spray(a,d,Y,F(.17,.48),6,true)
    }
    if(R()<.39){
     let a=x+sign*F(-.2,.89),r=F(.08,.39)
     blob(bank,a,base(a,d)+r*.14,d,r,r*.75,r*.87,pick([0x918c75,0x828175,0xb7af8e,0x767d70]),6)
    }
    if(R()<.13)bush(x+sign*F(.95,1.76),d,F(.31,.77))
   }
   for(let Z of sign<0?[527.8,531.7,536,541.9,545.2,552.23,564,571,578,582]:[525,531,538.3,542,547.6,551.35,559.47,565,574,579]){
    const x=edge(Z,sign)+sign*F(1.02,1.7)
    tree(x,Z,F(2.23,3.54),R()<.63?1:R()<.43?2:0)
    meadow(x,Z,1.24,32,true)
   }
  }
 }
 river()
 // Lines of small plants break up long unshaded stretches, leaving the central path open.
 for(const row of [[797.77,553.67,2.7,2],[802,551.44,2.62,0],[805.58,552.39,3.8,2],[811.04,551.5,3.38,0],[813.93,553.35,2.41,2],[799.33,558.91,2.85,1],[809.17,558.9,2.93,2],[815.16,563.42,3.82,0],[812,560.94,2.89,0],[818.33,560.27,3.4,2],[819.56,564.55,3.74,0],[796.22,545.1,3.5,0],[834.66,550.16,3.7,2],[837.36,558.13,3,1],[844.6,544.77,3.86,0],[842.08,533.59,3.95,2],[831.55,539.08,3.2,2],[854,551.15,3.26,2]])tree(...row)
 for(let [x,d,r] of [[803.85,559.15,1.1],[804.03,558.26,.78],[807.5,558.42,.71],[802,554.1,.6],[797.2,553.98,.65],[805.97,553.04,.5],[808.08,553.47,.36],[809.87,553.52,.46],[812.23,554.01,.71],[799.1,555.98,.64],[809.58,556.7,.42],[811.32,558.9,.7],[819.24,562.8,1.26],[818.47,559.3,.88],[822.68,561.88,.83],[823.8,563.13,.53],[835.46,553.08,.72],[834.94,557.08,.61]]){
  bush(x,d,r,R()<.37);meadow(x,d,r*1.8,40,true)
 }
 for(let [x,d,r] of [[799.5,554,1],[801.69,553.45,1.12],[806.1,553.4,.56],[807.7,554.07,.6],[810.74,554.14,.89],[813.46,556,1],[800,556.61,1.2],[804.36,557.85,1.35],[807.91,558.84,1.53],[818.26,555.91,1],[821.03,561.74,2.38],[822.06,559.77,1.67],[836.42,552.86,1.2],[835.67,557.86,1.14]])meadow(x,d,r,123,true)
 for(let j=0;j<240;j++){
  const x=F(794,818.7),d=555+sin(x*.26)*.19+(j%2?1:-1)*F(.61,.86)
  spray(x,d,base(x,d)+.022,F(.053,.169),7,false,j%6===0)
  if(j%5===0)blob(bank,x,base(x,d)+.03,d,.108,.056,.076,0xc6b990,5)
 }
 for(let [X,Z,A,B] of [[798.1,554.25,804.81,554.32],[806.27,554.26,811.83,554.46],[806.08,555.81,813,555.92],[819.43,558.12,823.43,565.11],[815,561.17,819.1,561.81],[833.74,554.45,836.05,554.49],[834.17,556.29,837.6,556.5]])
  stripe(X,Z,A,B,.148,.06,grass,0x879b4a)
 // Narrow ridges follow the survey polygons, preserving all gameplay field IDs.
 for(let [kind,poly] of delta166[0]){
  let [x,d]=poly[0]
  if(x<781||x>864||d<524||d>582)continue
  for(let i=0;i<poly.length;i++){
   let [X,Z]=poly[i],[A,B]=poly[(i+1)%poly.length],len=Math.hypot(A-X,B-Z)
   if(len<.32)continue
   let angle=Math.atan2(B-Z,A-X)
   if(i%2===0)stripe(X,Z,A,B,.23,.129,grass,kind===2?0xa9a052:0x9ab44f)
   for(let j=0;j<Math.ceil(len*1.5);j++){
    let t=R(),a=X+(A-X)*t,b=Z+(B-Z)*t
    spray(a,b,base(a,b)+.106,F(.09,.185),5,false,j%14===0)
   }
   for(let j=0;j<len*1.25;j++){
    let t=R(),u=F(.27,.53),a=X+(A-X)*t-u*sin(angle),b=Z+(B-Z)*t+u*cos(angle)
    spray(a,b,base(a,b)+.041,F(.138,.277),6)
   }
  }
 }
 // A layered silhouette behind the mapped river floodplain. These distant folds fade
 // out before reaching a walkable area; they never replace the height query.
 function ridge(side,layer){
  let prev
  for(let i=0;i<=160;i++){
   let t=i*1.72-137,mid=side*pi*.5,r=layer?95:58
   r+=4*cos(t*.13+side)+3*sin(t*.067)
   let h=(layer?13:6)+(layer?4:1.75)*sin(t*.119+side+layer*7)+1.2*cos(t*.18+layer*11)+1.31*sin(.075*t+side)
   if(layer)h+=3.8*Math.pow(.5+.5*cos(t*.24),3)
   if(side===0)h*=.79+.2*sin(t*.126)
   let row=[]
   for(let j=0;j<=7;j++){
    let l=j/7,a=r-(layer?24:19)*(1-l)+1.5*sin(t*.28+j*.4)
    const X=820+t*cos(mid)+a*sin(mid),Z=555+t*sin(mid)-a*cos(mid),Y=-1.42+(h+1.42)*sin(l*pi*.5)+F(-.36,.36)
    const c=layer?0x407392:j<4?0x7d9e4b:j<6?0x639f58:0x39785b
    row.push([X,Y,Z,tint(c,F(.85,1.12)+.13*sin(t*.29))])
   }
   if(!layer)for(let j of [3,6]){
    let [a,y,b]=row[j]
    let r=F(.72,1.48)
    for(let n=0;n<3;n++)tuftCard(band,a+F(-1.28,1.28),y+r*.37,b+F(-.68,.67),r*1.95,r*F(1.26,2.4),tint(pick(pine)),.017)
   }
   row.push([row[7][0]+11*sin(mid),-1.6,row[7][2]-11*cos(mid),tint(0x34615b)])
   if(prev)for(let j=0;j<8;j++){
    hill.quad();for(let p of [prev[j],prev[j+1],row[j+1],row[j]])hill.point(...p)
   }
   prev=row
  }
 }
 for(let k=0;k<4;k++){ridge(k,0);ridge(k,1)}
 // Keep the trees already used for navigation and harvesting. Match their instance scale.
 for(let [x,d,size,old,edge] of window.__ice.localTrees2||[]){
  const h=(old?Math.max(.34,Math.min(.56,.226+.062*size)):Math.max(.239,Math.min(.39,.157+.085*size)))/unit
  const w=(old?h*(.9+.2*cos(x*8)):Math.min(h*.89,(.116*size+.031)/unit))*(edge?.76:1)
  const y=base(x,d)
  const palette=R()<.28?pine:lime
  for(let j=0;j<52;j++){
   const k=j/52,a=j*2.399,r=.324*w*Math.sqrt(1-(2*k-1)**2)
   let u=F(.21,.39)*w
   tuftCard(leaf,x+r*cos(a),y+h*(.456+k*.563),d+r*sin(a),u,u*.94,tint(pick(palette),.48+.65*k-.136*cos(a)),.044)
  }
  patch(x,y+.059,d,w*.42)
 }
 for(let g of [wood,leaf,grass,bud,hill,shadow,bank,trees,bloom,band])g.finish()
 patch(820,0,555,.32,0x1e3028,.77,feet);feet.finish()
 const footprint=units[units.length-1][0]
 // Airlight, surface colour and rim lighting. Shared uniforms allow identical views in A/B.
 const seen=new Set()
 function colorize(m){
  if(!m.isMesh||!m.material?.isMaterial||m.material.isShaderMaterial||m.material.transparent||seen.has(m.material))return
  const mat=m.material,kind=m.name||mat.name||''
  const soil=mat.name==='Loam',field=kind.includes('阡陌'),rice=kind==='稻行',road=kind==='塘岸、堤路与晒场',human=kind==='human'||m.isSkinnedMesh
  const water=kind==='Brook'||kind.includes('汊塘'),tree=kind.startsWith('林木')
  if(!(soil||field||road||rice||water||tree||human))return
  seen.add(mat)
  const fn=mat.onBeforeCompile,key=mat.customProgramCacheKey()
  mat.customProgramCacheKey=()=>key+'-river2-'+kind
  mat.onBeforeCompile=function(sh,r){
   fn.call(this,sh,r);Object.assign(sh.uniforms,U)
   sh.vertexShader='varying vec3 lvPos;uniform float lvTime,lvMix;\n'+sh.vertexShader.replace('#include <project_vertex>',`
    lvPos=position;
    ${rice?'transformed.x+=sin(position.x*23.+position.z*7.+lvTime*2.7)*uv.y*.019*lvMix;':''}
    #include <project_vertex>`)
   sh.fragmentShader='varying vec3 lvPos;uniform float lvTime,lvMix,lvDark,lvWarm,lvYear,lvRain,lvSnow;\n'+sh.fragmentShader.replace('#include <opaque_fragment>',`
    if(lvMix>.001){
     vec3 cl=outgoingLight;
     vec2 grid=(lvPos.xz-vec2(19.96408,1.2468))/vec2(.08182,.08312);
     float n0=.5+.24*sin(grid.x*2.51+sin(grid.y*3.1))+.16*cos(grid.y*3.74+grid.x*.74)+.10*sin(grid.x*16.36+grid.y*8.01);
     float day2=(1.-lvDark);
     float lum2=dot(cl,vec3(.21,.72,.07));
     ${soil?`
      float greens=smoothstep(-.01,.07,cl.g-cl.r*.84);
      vec3 fresh=cl*vec3(.94,1.28,.94)+vec3(.019,.046,.006)*day2;
      cl=mix(cl,fresh,greens*.88);cl*=.9+.20*n0;
      cl=mix(cl,vec3(.14,.28,.066)*(.67+n0*.52)*day2, .54*smoothstep(.03,.126,lvPos.y)*greens*(1.-lvSnow));
      cl+=vec3(.019,.015,.006)*day2;
     `:field?`
      vec3 plants=lvYear<.5?vec3(.34,.59,.096):lvYear<1.5?vec3(.23,.48,.082):lvYear<2.5?vec3(.68,.426,.086):vec3(.29,.215,.12);
      float wetPlot=1.-smoothstep(.012,.065,abs(cl.b-cl.g));
      plants=mix(plants,vec3(.19,.46,.39),wetPlot*.63);
      cl=mix(cl,plants*(lum2+.23*day2)*(.91+.3*n0),.66*(1.-lvSnow));cl*=1.-.18*lvRain;
     `:road?`
      cl*=vec3(1.09,1.08,.97)*(.83+.29*n0);
      float rainSheen=smoothstep(.42,.82,n0)*lvRain;
      cl=mix(cl*.99,cl*.76+vec3(.092,.15,.185)*day2,rainSheen*.65);
     `:tree||rice?`
      float green2=smoothstep(-.025,.053,cl.g-cl.r*.86);
      cl=mix(cl,cl*vec3(.88,1.25,.78)+vec3(.018,.046,.006)*day2,green2*.81);
      cl+=vec3(.009,.019,.014)*day2;
     `:water?`
      float row2=sin(grid.y*23.+lvTime*1.52+sin(grid.x*11.+lvTime*.23)*2.1);
      float shimmer=smoothstep(.97,.999,row2)*smoothstep(.55,.9,n0);
      vec3 jade=mix(vec3(.029,.31,.32),vec3(.105,.472,.668),smoothstep(.01,.46,wEdge));
      cl=mix(cl,jade*(.53+lum2*1.33),.47*day2);
      cl+=vec3(.56,.78,.85)*shimmer*.66*day2*(1.-lvRain*.87);
      ${kind==='Brook'?`
       vec2 mapPt=pos177+vec2(106.,32.);
       float shadeTree=max(bankTree(vec2(-1.7,-2.77),1.46,mapPt,reflected),bankTree(vec2(11.62,-3.65),1.67,mapPt,reflected));
       shadeTree=max(shadeTree,bankTree(vec2(13.45,4.47),1.3,mapPt,reflected));
       cl=mix(cl,cl*vec3(.37,.54,.39),shadeTree*.68);
       float hullAO=1.-smoothstep(.72,1.56,length((boat+vec2(-.07,.07))*vec2(.81,1.96)));
       cl*=1.-.55*hullAO;
       cl=mix(cl,vec3(.055,.175,.174),.58*grove177*day2);
      `:''}
     `:human?`
      float rim=pow(1.-abs(dot(normal,normalize(vViewPosition))),2.2);
      cl=cl*1.09+vec3(.032,.061,.084)*rim*day2+vec3(.011,.013,.024);
     `:''}
     outgoingLight=mix(outgoingLight,cl,lvMix);
    }
    #include <opaque_fragment>`)
  }
  mat.needsUpdate=true
 }
 scene.traverse(colorize)
 const sky=new e5(new f2(232,32,20),new J2({
  side:H2,depthWrite:false,uniforms:U,
  vertexShader:`varying vec3 ray2;void main(){ray2=position;gl_Position=projectionMatrix*viewMatrix*vec4(position+cameraPosition,1.);}`,
  fragmentShader:`
   varying vec3 ray2;uniform vec3 lvSky;uniform float lvTime,lvDark,lvWarm,lvMist;
   float randomP(vec2 a){vec3 p=fract(vec3(a.xyx)*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
   float noiseP(vec2 p){
    vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
    return mix(mix(randomP(i),randomP(i+vec2(1.,0.)),u.x),mix(randomP(i+vec2(0.,1.)),randomP(i+1.),u.x),u.y);
   }
   float fluff(vec2 p){return noiseP(p)*.59+noiseP(p*2.18)*.26+noiseP(p*4.43)*.10+noiseP(p*10.08)*.05;}
   void main(){
    vec3 r=normalize(ray2);float h=max(.0,r.y);
    vec3 top=mix(vec3(.052,.336,.76),vec3(.43,.64,.809),lvWarm);
    top=mix(top,vec3(.21,.326,.403),lvMist);
    vec3 sky=mix(lvSky,top,smoothstep(.005,.36,h));
    vec2 p=r.xz/(h+.093)*1.09+vec2(.009*lvTime+4.4,19.);
    float n=fluff(p),cloud=smoothstep(.486,.61,n+.114*lvMist)*smoothstep(.036,.16,h);
    vec3 billow=mix(vec3(.62,.75,.91),vec3(1.,.992,.91),smoothstep(.53,.69,n+.14*(n-fluff(p+vec2(.04,.12)))));
    billow=mix(billow,vec3(.93,.57,.34),lvWarm*.61);
    sky=mix(sky,billow*(1.-lvMist*.49),cloud*.96);
    float gleam=pow(max(dot(r,normalize(vec3(-.39,.32,-1.))),0.),14.);
    sky+=vec3(.18,.126,.055)*gleam*(1.-lvMist);
    float star=smoothstep(.997,1.,randomP(floor(r.xz/(h+.16)*236.)))*smoothstep(.106,.29,h);
    sky=mix(sky,vec3(.014,.034,.099)+.45*star,lvDark*.97);
    gl_FragColor=vec4(sky,1.);
    #include <colorspace_fragment>
   }`}))
 sky.frustumCulled=false;sky.renderOrder=-5;scene.add(sky)
 let prev=false,probe=0
 const tick=(state,oldScene,enabled,weather,show)=>{
  const [x,d]=state.pos,dist=Math.max(Math.abs(x-820)*.73,Math.abs(d-555))
  const v=enabled?clamp((39-dist)/9):0
  root.visible=sky.visible=v>0;U.lvMix.value=v
  if(v>0||prev)oldScene.visible=!v
  if(!!v!==prev)z.render.shadowMap.needsUpdate=true
  prev=!!v
  if(!v)return
  U.lvRange.value=clamp((31-dist)/10)
  U.lvWalk.value=show?0:1
  const cp=z.camera.position
  U.lvEye.value.set((cp.x-root.position.x)/k2,cp.y/unit,(cp.z-root.position.z)/L2)
  U.lvFocus.value.set(x-820,base(x,d)+.47,d-555)
  footprint.visible=!show&&z.hero.visible&&!f.afloat(x,d)
  footprint.position.set(x-820,(f.floor(x,d)??f.base(x,d))/unit+.023,d-555)
  for(const [m] of units)if(m.material.defines.RANGE)m.visible=U.lvRange.value>.001
  if(probe++%45===0)scene.traverse(colorize)
  const night=z.uniforms.night.value,t=state.t,wrm=clamp(1-Math.min(Math.abs(t-420),Math.abs(t-1050))/131),wet=[0,.58,.91,.72][weather]||0
  U.lvTime.value=z.uniforms.time.value;U.lvYear.value=state.tint??window.__ice.season178
  U.lvWarm.value=wrm;U.lvRain.value=weather===2?1:0;U.lvMist.value=wet;U.lvSnow.value=weather===3?1:0
  const C=tint(0xa6def5).lerp(tint(0xffc19b),wrm*.87).lerp(tint(0xacc7ce),wet).lerp(tint(0x213958),night)
  U.lvSky.value.copy(C);scene.fog.color.copy(C);scene.fog.near=.52;scene.fog.far=7.2-wet*2.4
  z.uniforms.haze.value.copy(C)
  U.lvLight.value.setHex(0xfffef3).lerp(tint(0xffba87),wrm*.81).lerp(tint(0xb9cfd2),wet*.88).lerp(tint(0x334973),night)
  z.light.color.setHex(0xffecc4).lerp(tint(0xffad6b),wrm*.89).lerp(tint(0xd0e6fe),wet).lerp(tint(0x9eb7f7),night)
  z.hemi.color.setHex(0xc4e7ff).lerp(tint(0x7186ca),night)
  z.hemi.groundColor.setHex(0xb0a788)
  z.light.intensity=(3.07-wet*2.0)*(1.-night*.88)
  z.hemi.intensity=(1.63+.33*wet)*(1.-night*.75)
 }
 return {tick}
}
