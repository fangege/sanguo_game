import {forks} from './byways.js'
import {roads} from './county.js'
import {links} from './links.js'
import * as T from 'three'
import {onTrail} from './paving.js'
import {stepX,stepZ} from './walk.js'
const tau=2*Math.PI, {sin,cos}=Math
function rng(seed){return ()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)}
// Build the silhouette once. The two optional layers add detail to the
// very same crown centres without consuming the layout's random stream.
function treeForm(pine,layer){
 const shape=rng(pine?803:731),rand=rng(731+layer),pos=[],tint=[],index=[],part=[],uv=[],pivot=[]
 const vertex=(x,y,z,c,k,u=0,v=0,cx=0,cy=y,cz=0)=>{
  pos.push(x,y,z);tint.push(c.r,c.g,c.b);uv.push(u,v);pivot.push(cx,cy,cz)
  return part.push(k)-1
 }
 function tube(rings,n){
  const first=part.length
  for(const [x,y,z,r] of rings){
   for(let j=0;j<n;j++){
    const a=tau*j/n,w=r*(1+.085*sin(7*a+.8)+.072*cos(3*a))
    const col=new T.Color(y<.08?0x695837:0x715338).multiplyScalar(.85+.26*sin(17*a)+.14*rand())
    const b=vertex(x+w*cos(a),y,z+w*sin(a),col,0,j/n,y)
    if(b>=first+n){const c=j===n-1?b-n+1:b+1;index.push(b-n,b,c,c,c-n,b-n)}
   }
  }
 }
 if(!layer)tube([[0,-.093,0,.087],[0,.008,0,.069],[.008,.102,.008,.047],[-.008,.31,.019,.035],[.018,.477,0,.031],[.007,.61,-.028,.018],[0,.79,0,.006]],7)
 if(layer===2)for(let i=0;i<6;i++){
  const a=i*2.4,r=.093+.066*rand()
  tube([[cos(a)*r,-.037,sin(a)*r,.025],[cos(a)*.068,.022,sin(a)*.068,.039],[.006,.09+rand()*.11,.007,.023]],5)
 }
 const hull=new T.IcosahedronGeometry(1,0)
 function crown(x,y,z,w,h,c){
  if(!layer){
   // Share the twelve vertices of each lobe, including its smooth normals.
   const seen=new Map(),p=hull.attributes.position
   for(let i=0;i<p.count;i++){
    const u=p.getX(i),v=p.getY(i),f=p.getZ(i),key=[u,v,f].join()
    if(!seen.has(key)){
     const q=1.09+.066*sin(u*8+v*11)+.04*cos(f*13-u*7)
     const col=c.clone().multiplyScalar((.85+v*.32)*q)
     seen.set(key,vertex(x+u*q*w,y+v*q*h,z+f*q*w*.91,col,1))
    }
    index.push(seen.get(key))
   }
   return
  }
  // Leaf sprays recede into their parent lobe before a layer is unloaded.
  const count=layer===1?7:15
  for(let j=0;j<count;j++){
   const a=j*2.399+layer*1.49,b=rand()*1.7-.81,t=Math.sqrt(1-b*b),size=w*(.21+rand()*.135)
   const cx=x+w*t*cos(a),cz=z+w*.91*t*sin(a),cy=y+h*b
   const q=a+rand()*.86-.43,m=.35*cos(a*8),start=part.length
   for(const [u,v] of [[-1,-1],[1,-1],[1,1],[-1,1]]){
    const col=c.clone().multiplyScalar((1+b*.25+v*.21)*(.91+.25*rand()))
    vertex(cx+size*(u*sin(q)+m*v*cos(q)),cy+size*v*.82,cz+size*(-u*cos(q)+m*v*sin(q)),col,2,u,v,x,y,z)
   }
   index.push(start,start+1,start+2,start,start+2,start+3)
  }
 }
 const count=pine?5:7
 for(let j=0;j<count;j++){
  const a=j*2.399,q=j/count,r=pine?0:.19*(1-q*.48)
  const x=r*cos(a),z=r*sin(a),y=(pine?.535:.58)+q*.32+.024*shape()
  if(layer===1&&!pine)tube([[.002,.345+q*.219,.011,.024],[x*.63,y-.077,z*.68,.017],[x,y,z,.009]],5)
  crown(x,y,z,pine?.295-q*.241:.198+shape()*.054,pine?.106:.125+shape()*.04,
   new T.Color(pine?0x245637:0x397734).lerp(new T.Color(pine?0x50854b:0x88b83e),.7*q+.2*shape()))
 }
 hull.dispose()
 if(!pine)crown(.02,.895,-.012,.235,.145,new T.Color(0x86b93f))
 const g=new T.BufferGeometry()
 for(const [key,data,n] of [['position',pos,3],['color',tint,3],['woodPart',part,1],['uv',uv,2]])g.setAttribute(key,new T.Float32BufferAttribute(data,n))
 if(layer)g.setAttribute('pivot',new T.Float32BufferAttribute(pivot,3))
 g.setIndex(index);g.computeVertexNormals()
 // Smooth lobe normals across the triangulated volume.
 const normal=g.attributes.normal
 for(let i=0;i<part.length;i++)if(part[i]===1){
  const v=new T.Vector3(pos[i*3],(pos[i*3+1]-.71)*1.6,pos[i*3+2]).normalize()
  v.lerp(new T.Vector3().fromBufferAttribute(normal,i),.39).normalize()
  normal.setXYZ(i,v.x,v.y,v.z)
 }
 return g
}
// End the visual transition before the spatial cache releases a layer.
// Distances here refer to the focus, as does the collision / shadow system.
const bands=[[173,200,204],[28,48,52],[10,18,22]]
function foliage(uniforms,target,layer){
 const m=new T.MeshLambertMaterial({vertexColors:true,side:layer?T.DoubleSide:T.FrontSide})
 const [start,end]=bands[layer]
 m.customProgramCacheKey=()=> 'woodland-'+layer
 m.onBeforeCompile=s=>{
  Object.assign(s.uniforms,{time:uniforms.time,storm:uniforms.storm,grain:uniforms.grain,subject:{value:target}})
  const vars='varying float veil; varying vec3 site; varying float piece; varying vec2 leaf;\n'
  s.vertexShader=vars+(layer?'attribute vec3 pivot;':'')+'uniform vec3 subject;attribute float woodPart;uniform float time,storm;\n'+s.vertexShader.replace('#include <begin_vertex>',`#include <begin_vertex>
   piece=woodPart;leaf=uv;
   // Autumn tint belongs to the leaves only.
   #ifdef USE_INSTANCING_COLOR
    if(woodPart<.5)vColor.xyz=color.xyz;
   #endif
   vec3 base=instanceMatrix[3].xyz;
   float range=length((base.xz-subject.xz)/vec2(.08182,.08312));
   float fade=smoothstep(${start}.,${end}.,range);
   ${layer?'transformed=mix(transformed,pivot,fade);veil=0.;':'veil=fade;'}
   if(woodPart>.5){
    float breeze=sin(9.*base.z+time*1.58+transformed.y*1.7)+.42*cos(time*2.62+base.x*12.);
    transformed.x+=.014*breeze*(1.+storm)*transformed.y;
    transformed.z+=.009*cos(3.*transformed.x+time*1.73+base.x)*transformed.y;
   }
   site=(modelMatrix*instanceMatrix*vec4(transformed,1.)).xyz;`)
  s.fragmentShader=vars+'uniform sampler2D grain;uniform vec3 subject;\n'+s.fragmentShader.replace('#include <color_fragment>',`#include <color_fragment>
   if(veil>0.&&fract(52.982*fract(dot(floor(gl_FragCoord.xy),vec2(.06711056,.00583715))))<veil)discard;
   // Cut only foreground fragments along the camera-to-subject segment.
   // Trees behind the subject and their shadows stay intact.
   vec3 ray=subject-cameraPosition;
   vec3 rel=site-cameraPosition;
   float t=dot(rel,ray)/max(dot(ray,ray),.000001);
   if(t<1.035&&t>0.){
    float gap=length(rel-t*ray);
    float radius=.046+.036*(1.-t);
    if(gap<radius)discard;
   }
   if(piece<.5){
    float bark=texture2D(grain,site.xz*15.+site.y*.91).r;
    diffuseColor.rgb*=.57+.92*bark;
    float moss=1.-smoothstep(.025,.16,leaf.y+.18*(.52-bark));
    diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.118,.18,.042)*(.4+bark),moss*.73);
   }else{
    vec2 p=site.xz+site.y*vec2(.65,-.82);
    vec3 n=texture2D(grain,p*3.1).rgb;
    if(piece>1.5){
     vec2 st=leaf+vec2(.08*sin(leaf.y*9.),.08*cos(leaf.x*12.));
     if(dot(st,st)>.61+1.4*(n.x-.5)+.22*sin(leaf.x*15.+leaf.y*9.))discard;
    }
    diffuseColor.rgb*=.61+.62*n.x+.34*n.g;
   }`).replace('#include <emissivemap_fragment>',`#include <emissivemap_fragment>
    if(piece>.5)totalEmissiveRadiance+=diffuseColor.rgb*.14;`)
 }
 return m
}
// One shared tuft. Distribute patches in stable world space, outside paths,
// retaining the original ground material and the river's surveyed outline.
function understory(district,uniforms){
 const random=rng(484),g=new T.BufferGeometry(),p=[],c=[],n=[]
 for(let j=0;j<24;j++){
  const a=j*2.4,r=Math.sqrt(random())*.027,x=r*cos(a),z=r*sin(a)
  const w=.0011+.0008*random(),h=.0055+.0055*random()
  const b=random()*tau,dx=w*cos(b),dz=w*sin(b)
  p.push(x-dx,-.002,z-dz,x+dx,-.002,z+dz,x+.004+.004*cos(a),h,z+.003*sin(a))
  const col=new T.Color(0x639e38).lerp(new T.Color(0xa6c93e),random()*.82)
  c.push(.038,.133,.035,.038,.133,.035,col.r,col.g,col.b)
  for(let k=0;k<3;k++)n.push(.1*cos(a),.995,.1*sin(a))
 }
 for(const [key,arr] of [['position',p],['normal',n],['color',c]])g.setAttribute(key,new T.Float32BufferAttribute(arr,3))
 const m=new T.MeshLambertMaterial({vertexColors:true,side:T.DoubleSide})
 m.onBeforeCompile=s=>{
  s.uniforms.time=uniforms.time;s.uniforms.storm=uniforms.storm
  s.vertexShader='uniform float time,storm;\n'+s.vertexShader.replace('#include <begin_vertex>',`#include <begin_vertex>
   vec3 stem=instanceMatrix[3].xyz;
   transformed.x+=max(0.,position.y)*(.18+.21*storm)*sin(time*2.4+stem.z*13.+stem.x*5.);`)
  s.fragmentShader=s.fragmentShader.replace('#include <normal_fragment_begin>',`#include <normal_fragment_begin>
   normal*=faceDirection;`)
 }
 const mesh=new T.InstancedMesh(g,m,1100),mat=new T.Matrix4(),v=new T.Vector3(),color=new T.Color()
 mesh.name='林下草';mesh.count=0;mesh.receiveShadow=true;mesh.frustumCulled=false
 function update(trees,focus){
  mesh.count=0
  for(const tree of trees){
   const {x,z,i}=tree
  if(window.__ice?.grove && (Math.hypot(x-926,z-576)<4.15||Math.abs(x-930.5)<4.2&&Math.abs(z-590.6)<2.8))return
   if(i==null&&!tree.alpine||Math.hypot(x-focus[0],z-focus[1])>11)continue
   const rand=rng((i??Math.floor(x*273+z*102))*8191+353)
   for(let j=0;j<66&&mesh.count<mesh.instanceMatrix.count;j++){
    const a=rand()*tau,r=.4+Math.sqrt(rand())*3.89
    const u=x+r*cos(a),w=z+r*sin(a),h=.41+.59*rand()
    if(u<1||u>1151||w<1||w>1079||onTrail(u,w)||district.paving.clearance(u,w)<.17)continue
    if(sin(u*1.16+w*1.83)+cos(w*2.61-u*.88)<-.58)continue
    const y=district.base(u,w)
    if(y<.012||Math.abs(y-tree.y)>.032*r)continue
    mat.makeRotationY(sin(u+w)*.72).scale(v.set(h,h,h)).setPosition((u-576)*stepX,y,(w-540)*stepZ)
    mesh.setMatrixAt(mesh.count,mat)
    mesh.setColorAt(mesh.count++,color.setRGB(.74+h*.28,.74+h*.27,.73+h*.31))
   }
  }
  mesh.instanceMatrix.needsUpdate=true
  if(mesh.instanceColor)mesh.instanceColor.needsUpdate=true
 }
 return {mesh,update,dispose(){mesh.dispose();m.dispose();g.dispose()}}
}
export function woodland(district,canopy,uniforms){
 const p=canopy.attributes.position,bins=new Map(),target=new T.Vector3(),tile=48
 const grass=understory(district,uniforms)
 const root=new T.Group(),materials=bands.map((_,k)=>foliage(uniforms,target,k))
 const shapes=materials.map((_,k)=>[treeForm(false,k),treeForm(true,k)])
 root.add(grass.mesh);root.name='长沙府 · 林下';district.group.add(root)
 function register(tree){
  const {x,z,i}=tree
  if(window.__ice?.grove && (Math.hypot(x-926,z-576)<4.15||Math.abs(x-930.5)<4.2&&Math.abs(z-590.6)<2.8))return
  if(forks.some(f=>Math.hypot(f.p[0]-x,f.p[1]-z)<4.6))return
  if(i!=null&&district.relief.nearest(x,z)&&onTrail(x,z))return
  if(Math.abs(x-450.65)<2.57&&z>618.5&&z<624)return
  if(x>453&&x<457.5&&z>617.4&&z<619.2)return
  const u=Math.floor(x/tile),v=Math.floor(z/tile),k=u*256+v
  if(!bins.has(k))bins.set(k,{x:(u+.5)*tile,z:(v+.5)*tile,trees:[[],[]],meshes:[]})
  bins.get(k).trees[tree.pine?1:0].push({...tree})
 }
 for(const i of new Set(Array.from(canopy.index.array,j=>Math.floor(j/12)))){
  const j=i*12,x=p.getX(j)/stepX+576,z=p.getZ(j)/stepZ+540
  const size=Math.hypot(p.getX(j+1)-p.getX(j),p.getZ(j+1)-p.getZ(j))/.082
  register({x,z,size,i})
 }
 for(const t of district.trees)if(!district.relief.nearest(t.x,t.z)||!onTrail(t.x,t.z))register(t)
 // Small groups of wind-shaped pines and broadleaf trees along the
 // ridges. Leave the steeper face and the view from each summit open.
 const rand=rng(8704)
 for(const line of district.relief.lines)for(let k=4;k<line.length-6;k+=3){
  const [a,b]=line[k]
  for(let j=0;j<4;j++){
   const x=a+14*rand()-7,z=b+14*rand()-7
   if(onTrail(x,z)||Math.hypot(x-425,z-605)<4||Math.abs(x-443)<16&&Math.abs(z-624)<7)continue
   const y=district.base(x,z)
   if(y<.8||Math.abs(district.base(x+.5,z)-district.base(x-.5,z))>.043||
      Math.abs(district.base(x,z+.5)-district.base(x,z-.5))>.043)continue
   register({x,z,y,pine:rand()<.54,size:1.04+rand()*1.47,alpine:true})
  }
 }
 // Intermittent windbreaks at the outer lip of the trail. Keep the
 // straight stretches over the river open and place trunks off the tread.
 const seed=rng(297)
 for(const [id,line] of district.relief.lines.entries()){
  let next=6
  for(const [x,z,h,s] of line){
   if(s<next||s>line.at(-1)[3]-3||h<.53)continue
   next=s+(id?3.5:2)+seed()*2.9
   if(id===0&&(s<9||s>40&&s<53))continue
   for(let j=0;j<9;j++){
    const a=seed()*tau,r=.86+seed()*.46,u=x+cos(a)*r,v=z+sin(a)*r
    const t=district.relief.nearest(u,v)
    if(!t||t.d<.815||Math.abs(t.s-s)>2)continue
    const y=district.base(u,v)
    if(y>h+.12||y<h-.21)continue
    register({x:u,z:v,y,pine:seed()<.69,size:.94+seed()*1.23,alpine:true,verge:true})
    break
   }
  }
 }
 // Irregular groves on long rural corridors. Leave the opposite bank
 // open and the bridges, cultivated plots and village entrances clear.
 const grove=rng(529)
 for(const road of [roads[2],roads[5],roads[7],roads[11],roads[12],links[3],...forks.map(f=>f.path)]){
  for(let j=1;j<road.length;j++){
   const [x,z]=road[j-1],[u,v]=road[j],l=Math.hypot(u-x,v-z)
   for(let s=2;s<l;s+=6+grove()*10){
    const side=grove()<.5?-1:1
    for(let i=0;i<6;i++){
     const r=side*(2.5+grove()*6),f=(s+grove()*5-2)/l
     const a=x+(u-x)*f+r*(v-z)/l,b=z+(v-z)*f-r*(u-x)/l
     if(onTrail(a,b)||forks.some(t=>Math.hypot(a-t.p[0],b-t.p[1])<8))continue
     if(a>582&&a<614&&(b>397||b<293)||a>760&&a<790&&b>651&&b<673||a>900&&b<710)continue
     const y=district.base(a,b)
     if(y>.031&&!district.relief.nearest(a,b))register({x:a,z:b,y,alpine:true,size:1.58+grove()*2.2,pine:grove()<.1})
    }
   }
  }
 }
 for(const {kind,p:[x,z],dx,dz} of forks)if(kind==='camp'||kind==='look'||kind==='tea'){
  for(const s of [-1,1])for(let n=0;n<6;n++){
   const u=s*(3.25+grove()*3),v=4.8+grove()*2.8,a=x+dz*u+dx*v,b=z-dx*u+dz*v
   if(!onTrail(a,b))register({x:a,z:b,alpine:true,size:2.22+grove()*1.13,pine:kind==='camp',fall:kind==='look'?1+n%3:0})
  }
 }
 // A grove of high maples, clear of the stream, doorstep and view east.
 const maple=rng(652)
 function plant(x,z,size,fall){
  const y=district.base(x,z)
  if(Math.abs(district.base(x+.22,z)-district.base(x-.22,z))>.087||
    Math.abs(district.base(x,z+.22)-district.base(x,z-.22))>.087)return
  register({x,z,size,y,pine:false,alpine:true,fall})
 }
 for(const [x,z,r] of [[447.96,616.42,3.8],[448.82,615.1,2.35],[452.9,615.64,3.47],[453.54,620,2.32],[458.2,616.64,3.1],[456.84,620.4,2.12],[446.6,616.4,2.7],[451.4,614.56,2.9],[459.62,622.4,2.7]])plant(x,z,r,1+Math.floor(maple()*3))
 // Break up the exposed spur above the west landing. Leave a view to
 // the hut from the ferry and a clear corridor along the road.
 for(const [x,z,r] of [[495,633.9,2.1],[497.7,634.6,2.34],[493.8,633,2.65],
  [491.1,632.6,1.58],[489,631.7,2.58],[487.6,632.8,2.74],[485.2,631,2.04],
  [490.4,627.6,2.22],[488.5,625.9,1.68],[486.9,625.6,2.42],[482,625,2.4],
  [491.4,638,2.35],[487,639,3.8],[484.4,639.6,2.94],[481,643.6,3.22],
  [481.4,649,2.6],[482,654,3.4],[474.2,647,2.7],[476,644,2.06],
  [475,651.5,2.25],[473,656,2.1],[466,650,2.8],[466,648,2.12],
  [478,665,2.82],[481,665,3.14],[484,664,2.53],[487,661,1.91],
  [489,666,2.22],[483,669,1.7],[476,668,2.82],[472,666,2.14]]){
  if(!onTrail(x,z)&&district.base(x,z)>.05)plant(x,z,r)
 }
 const line=district.relief.lower
 for(let i=7;i<line.length-10;i+=9){
  const [x,z,y,s]=line[i]
  if(s>6&&s<18||s>34&&s<40)continue
  for(let j=0;j<7;j++){
   const a=tau*maple(),r=1.47+maple()*1.84,u=x+r*cos(a),v=z+r*sin(a)
   if(onTrail(u,v)||Math.abs(district.base(u,v)-y)>.23||Math.abs(u-453)<6.33&&Math.abs(v-625)<4.4||u<438&&v<627)continue
   plant(u,v,1.54+maple()*2,1+Math.floor(4*maple()));break
  }
 }
 // All layers copy one transform and tint per tree. Aerial palette edits
 // are sampled from the upper ring, not applied to the trunk.
 const palette=canopy.attributes.color,shade=new T.Color()
 function prepare(tree){
  const {x,z,size,i,fall}=tree
  if(!tree.matrix){
   tree.y??=district.base(x,z)
   const h=i!=null?T.MathUtils.clamp(.226+size*.062,.34,.56):T.MathUtils.clamp(.157+size*.085,.239,.39)
   const scale=(i!=null?h*(.9+.20*cos(x*8)):Math.min(h*.89,.116*size+.031))*(tree.verge?.76:1)
   tree.matrix=new T.Matrix4().makeRotationY(x*17+z*2)
    .scale(new T.Vector3(scale,h,scale*(.95+.13*sin(z*11)))).setPosition((x-576)*stepX,tree.y,(z-540)*stepZ)
   tree.tint=new T.Color()
  }
  if(i!=null){
   tree.tint.setRGB(0,0,0)
   for(let j=6;j<12;j++)tree.tint.add(shade.fromBufferAttribute(palette,12*i+j))
   tree.tint.multiplyScalar(1/6).multiply(new T.Color().setRGB(6.6,2.95,14))
  }else if(fall&&fall<4)tree.tint.setRGB(...[[5.2,.24,.25],[4.27,.42,.29],[3.6,.89,.28]][fall-1])
  else if(tree.alpine&&!tree.pine&&sin(x+z*.44)>.54)tree.tint.setRGB(3.35,.61,.31)
  else tree.tint.setRGB(.91+.15*cos(x*7),.97+.1*sin(z*9),.94+.14*sin(x+z))
 }
 function batch(mesh,trees,k,species,capacity=trees.length){
  if(!trees.length){if(mesh)mesh.count=0;return mesh}
  if(!mesh||trees.length>mesh.instanceMatrix.count){
   if(mesh){mesh.removeFromParent();mesh.dispose()}
   mesh=new T.InstancedMesh(shapes[k][species],materials[k],k?2**Math.ceil(Math.log2(trees.length)):capacity)
   mesh.name=['林木','枝叶','根须与细叶'][k]+(species?' · 松':' · 阔叶')
   mesh.userData.layer=k;mesh.userData.species=species
   mesh.frustumCulled=!k;mesh.castShadow=!k;mesh.receiveShadow=true
   root.add(mesh)
  }
  mesh.count=trees.length
  trees.forEach(({matrix,tint},j)=>{mesh.setMatrixAt(j,matrix);mesh.setColorAt(j,tint)})
  if(!k){mesh.computeBoundingSphere();mesh.boundingSphere.radius+=.05}
  mesh.instanceMatrix.needsUpdate=true
  if(mesh.instanceColor)mesh.instanceColor.needsUpdate=true
  return mesh
 }
 // Spatially cull fixed trunks and crowns as a unit. Only the local
 // branch, root and horizon lists need repacking while the traveller moves.
 const details=[null,[null,null],[null,null]]
 function update(focus,dirty){
  root.visible=!!focus
  if(!focus)return
  const local=[],lists=[null,[[],[]],[[],[]]]
  for(const cell of bins.values()){
   const d=Math.hypot(Math.max(0,Math.abs(cell.x-focus[0])-tile/2),Math.max(0,Math.abs(cell.z-focus[1])-tile/2))
   if(dirty)cell.ready=false
   const visible=d<bands[0][2]
   // Only the tiles straddling the outer radius need individual clipping.
   // Keep four cells of slack past the fade to cover the update interval.
   const edge=d+tile*Math.SQRT2>=bands[0][2]
   if(visible&&(!cell.ready||cell.edge||edge)){
    cell.trees.forEach((trees,i)=>{
     if(!trees.length)return
     if(!cell.ready)trees.forEach(prepare)
     const active=edge?trees.filter(t=>Math.hypot(t.x-focus[0],t.z-focus[1])<bands[0][2]):trees
     const mesh=batch(cell.meshes[i],active,0,i,trees.length)
     if(mesh)cell.meshes[i]=mesh
    })
    cell.ready=true;cell.edge=edge
   }
   cell.meshes.forEach(mesh=>{mesh.visible=visible&&mesh.count>0})
   if(d>=bands[1][2])continue
   cell.trees.forEach((trees,i)=>{
    for(const tree of trees){
     const dist=Math.hypot(tree.x-focus[0],tree.z-focus[1])
     if(dist<bands[1][2])lists[1][i].push(tree)
     if(dist<bands[2][2])lists[2][i].push(tree)
     if(dist<12&&(tree.i!=null||tree.alpine))local.push(tree)
    }
   })
  }
  grass.update(local,focus)
  for(const k of [1,2])for(const i of [0,1])details[k][i]=batch(details[k][i],lists[k][i],k,i)
 }
 return {update,sight:p=>target.copy(p),dispose(){
  root.removeFromParent();grass.dispose()
  for(const mesh of root.children)if(mesh!==grass.mesh)mesh.dispose()
  for(const g of shapes.flat())g.dispose()
  for(const m of materials)m.dispose()
 }}
}
