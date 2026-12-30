// Shared wave slopes. Two drifting scales in world coordinates, no reflection pass.
function surface177(T,z,scene,pond){
 const cv=document.createElement('canvas')
 cv.width=cv.height=128
 const ctx=cv.getContext('2d'),img=ctx.createImageData(128,128)
 const a=new Float32Array(128*128),b=new Float32Array(a.length)
 for(let j=1;j<=23;j++){
  const dx=Math.round((3+j*.69)*Math.sin(j*5.47)),dy=Math.round(4+j*.87)
  const k=6.283185/128,w=49/(1+j*.11)
  const lut=Float32Array.from({length:128},(_,i)=>w*Math.cos(i*k+j*2.1))
  for(let y=0;y<128;y++)for(let x=0;x<128;x++){
   const v=lut[(x*dx+y*dy)&127],i=y*128+x
   a[i]+=v*dx/dy;b[i]+=v*.66
  }
 }
 for(let i=0;i<a.length;i++)img.data.set([128+a[i],128+b[i],128,255],4*i)
 ctx.putImageData(img,0,0)
 const waves=new z.three.texture(cv)
 waves.wrapS=waves.wrapT=1000
 const u={wSlope:{value:waves},wClock:{value:0},wRain:{value:0},wDark:z.uniforms.night,
  wWarm:{value:0},wMist:{value:0},wFerry:{value:0},wFish:{value:0},wNoise:z.uniforms.grain}
 const defs=`
 varying vec3 wWorld;
 varying float wEdge;
 uniform sampler2D wSlope,wNoise;
 uniform float wClock,wRain,wDark,wWarm,wMist,wFish,wFerry;
 // Reflect a vertical tree silhouette at its map location. The reflected
 // ray changes with the viewing angle and breaks up on moving wavelets.
 float bankTree(vec2 base,float size,vec2 p,vec3 ray){
  vec2 d=base-p;
  float t=dot(d,ray.xz)/max(.01,dot(ray.xz,ray.xz));
  vec2 v=vec2(length(d-ray.xz*t),t*ray.y)/size;
  float leaf=length((v-vec2(0.,2.1))*vec2(1.03,.94));
  float trunk=(1.-smoothstep(.075,.12,v.x))*(1.-smoothstep(1.35,1.65,v.y));
  return step(0.,t)*max(trunk,1.-smoothstep(.88,1.09,leaf));
 }
 `
 function apply(mat,kind){
  const old=mat.onBeforeCompile,tag=mat.customProgramCacheKey()
  mat.customProgramCacheKey=()=>tag+'-water177-'+kind
  mat.onBeforeCompile=function(sh,renderer){
   old.call(this,sh,renderer)
   Object.assign(sh.uniforms,u)
   sh.vertexShader='varying vec3 wWorld; varying float wEdge;\n'+sh.vertexShader.replace('#include <project_vertex>',`
    wWorld=(modelMatrix*vec4(transformed,1.)).xyz;
    wEdge=${kind===1?'min(uv.x,1.-uv.x)*5.':kind===2?'uv.x':'1.'};
    #include <project_vertex>`)
   sh.fragmentShader=defs+sh.fragmentShader.replace('#include <opaque_fragment>',`
    vec2 pos177=(wWorld.xz-vec2(28.637,2.99232))/vec2(.08182,.08312);
    vec3 eye177=normalize(cameraPosition-wWorld);
    float tm=wClock;
    vec2 q=pos177*${kind===1?'vec2(.132,.12)':'vec2(.153,.245)'};
    ${kind===1?'q=mat2(.7648,.6442,-.6442,.7648)*q;':''}
    vec2 current=${kind===1?'vec2(-.021,.019)':'vec2(.002,.003)'}*tm;
    vec2 l=texture2D(wSlope,q+current+vec2(.006,-.014)*tm).rg-.5;
    vec2 detail=texture2D(wSlope,mat2(.94,.342,-.342,.94)*q*vec2(2.17,2.71)+current*2.1+vec2(-.018,.035)*tm+l*.018).rg-.5;
    vec2 fleck177=texture2D(wSlope,q*vec2(3.22,5.74)+l*.074+detail*.022+current*2.55-tm*.025).rg-.5;
    float grain177=texture2D(wNoise,q*.84+l*.018+tm*.007).g;
    float wetEdge=clamp(wEdge,0.,1.);
    float rings=0.;
    ${kind===0?`
     vec2 oval=pos177/vec2(2.62,1.77);
     float angle=atan(-oval.y,oval.x+.00001);
     float rad=length(oval)/(1.+.038*sin(7.*angle)+.027*cos(11.*angle));
     wetEdge=clamp((1.-rad)*2.75,0.,1.);
     vec2 track177=pos177-vec2(1.22*sin(wFish*.34),.67*cos(wFish*.34));
     float tailDist=length(track177);
     rings+=step(0.,wFish)*sin(tailDist*69.-tm*7.)*(1.-smoothstep(.08,.43,tailDist))*.082;
    `:''}
    if(wRain>.1){
     vec2 cell=pos177*1.43;
     vec2 id177=floor(cell);
     float seed177=fract(sin(dot(id177,vec2(32.37,17.13)))*4137.17);
     float age=tm*(1.14+.46*seed177)+seed177*7.;
     float phase=fract(age);
     vec2 spot=fract(vec2(5.49,23.72)*seed177+floor(age)*vec2(.421,.691));
     float drop=length(fract(cell)-.5-(spot-.5)*.47)-phase*.34;
     rings+=sin(drop*126.)*(1.-smoothstep(.0,.047,abs(drop)))*(1.-smoothstep(.14,.73,phase))*.19;
    }
    vec2 slope=(l+.58*detail+.33*fleck177)*(.14+.08*wRain);
    vec3 n177=normalize(vec3(slope.x,1.,slope.y+rings*.16));
    vec3 reflected=reflect(-eye177,n177);
    float incidence=clamp(dot(n177,eye177),0.,1.);
    float fresnel=.075+.71*pow(1.-incidence,3.3);
    float depth=smoothstep(.02,.97,wetEdge+.12*(grain177-.5)+.08*l.y);
    vec3 bed=mix(vec3(.205,.243,.145),vec3(.037,.158,.142),smoothstep(.0,.56,wetEdge));
    vec3 pool=mix(bed,vec3(.014,.091,.087),depth);
    pool*=.81+.33*grain177;
    vec3 horizon=mix(vec3(.71,.827,.81),vec3(.135,.415,.646),smoothstep(.04,.72,reflected.y));
    horizon=mix(horizon,vec3(.92,.488,.215),wWarm*.82);
    horizon=mix(horizon,vec3(.365,.465,.493),wMist*.78);
    float grove177=0.;
    ${kind===0?`
     grove177=max(bankTree(vec2(-3.45,-.78),1.78,pos177,reflected),bankTree(vec2(4.8,-.7),1.51,pos177,reflected));
     grove177=max(grove177,bankTree(vec2(-4.23,2.68),1.1,pos177,reflected));
     vec2 board=abs(pos177-vec2(0.,1.64)+slope*.7);
     pool*=.54+.46*smoothstep(.32,.66,max(board.x,board.y));
    `:''}
    ${kind===1?`
     vec2 boat=pos177-vec2(wFerry-926.,-20.88);
     if(dot(boat,boat)<24.){
      vec2 v=reflected.xz;
      float reach=max(0.,-dot(boat,v)/max(.02,dot(v,v)));
      vec2 ab=abs(boat+reach*v);
      float tall=reflected.y*reach;
      float mask=(1.-smoothstep(.76,.96,tall))*(1.-smoothstep(.32,.43,ab.y))*(1.-smoothstep(.89,1.14,ab.x));
      vec2 hull=vec2(boat.x*.45,boat.y);
      float arc177=length(hull);
      float wake177=sin(arc177*44.-tm*4.+l.y*2.)*(1.-smoothstep(.41,.96,arc177));
      pool*=.48+.52*smoothstep(.24,.64,arc177);
      pool+=vec3(.12,.17,.16)*max(.0,wake177)*.52;
      grove177=mask;
     }
    `:''}
    float margin=1.-smoothstep(.045,.195,reflected.y+.14*wetEdge+.11*(grain177-.5));
    horizon=mix(horizon,vec3(.031,.081,.066),max(grove177*.93,margin*.74));
    vec3 ink=mix(pool,horizon,fresnel);
    float stripe=dot(reflected,normalize(vec3(-.34,.42,-.84)));
    float sun177=pow(max(0.,stripe),65.);
    float glint=smoothstep(.27,.47,detail.y*.63+fleck177.y*.85+l.y*.39);
    float sheen=(.031+.133*depth)*glint+.057*l.y+.042*detail.y+.028*fleck177.y;
    ink+=vec3(.63,.855,.78)*(sheen+rings*.5);
    ink+=vec3(1.,.86,.59)*(.079*sun177+glint*sun177*1.65)*(1.-wMist);
    ink+=vec3(.48,.57,.45)*(1.-smoothstep(.006,.04,abs(wetEdge-.065-.055*l.y)))*smoothstep(.44,.78,grain177)*.62;
    ink=mix(ink,ink*vec3(.09,.159,.26)+vec3(.002,.007,.015),wDark);
    outgoingLight=max(vec3(.001),ink);
    #include <opaque_fragment>`)
  }
  mat.needsUpdate=true
 }
 apply(pond,0)
 const seen=new Set()
 scene.traverse(o=>{
  if(!o.isMesh||seen.has(o.material))return
  if(o.name==='Brook'||o.name==='汊塘 · 灌渠'){
   apply(o.material,o.name==='Brook'?1:2)
   seen.add(o.material)
  }
 })
 return (s,dt,mode,fish,pondTime)=>{
  u.wClock.value+=dt
  u.wFerry.value=window.__ice.ferry177?.(z.sim.s.t,z.sim.s.stop)??0
  u.wFish.value=fish?pondTime:-1
  u.wRain.value=mode.weather===2?1:0
  u.wMist.value=[0,.54,1,.8][mode.weather]||0
  u.wWarm.value=Math.max(0,1-Math.min(Math.abs(s.t-420),Math.abs(s.t-1020))/100)
 }
}
