// Dedicated traveler. +Z forward. All pieces share one indexed skin.
import * as T from 'three'
import {animateScholar} from './scholar-motion.js'
const swatches={
 cloth:['青衫','19716c'],trim:['云纹滚边','9ad7bd'],lining:['靛青里衣','21354b'],
 paper:['中衣与书卷','ffeac0'],belt:['腰封与刀穗','a23a27'],leather:['书箱与背带','834829'],
 brass:['铜饰','edb553'],jade:['青玉','51c3a6'],iron:['刀身','b4cee0'],boot:['皂靴','302531'],
 hair:['发色','201b28'],skin:['肤色','efb481'],lip:['唇色','b65b4c'],ink:['眉眼','261b26'],white:['眼白','fff4e3']
}
const tau=2*Math.PI,{sin,cos,sqrt,abs}=Math,ease=T.MathUtils.smoothstep,sides=[-1,1]
export function scholar(lod=0){
 const root=new T.Group(),bones={},rig=[],origin={},ids={}
 root.name='长沙旅人'
 function bone(name,x,y,z,parent){
  const b=bones[name]=new T.Bone()
  ids[name]=rig.length;rig.push(b);b.name=name
  b.position.copy(origin[name]=new T.Vector3(x,y,z))
  if(parent){bones[parent].add(b);b.position.sub(origin[parent])}
 }
 bone('Root',0,0,0)
 bone('Hip',0,.846,0,'Root')
 bone('Spine',0,.949,0,'Hip')
 bone('Chest',0,1.115,0,'Spine')
 bone('Neck',0,1.316,0,'Chest')
 bone('Head',0,1.41,.016,'Neck')
 bone('Pack',0,1.236,-.126,'Chest')
 bone('Sash',-.092,.901,.129,'Hip')
 bone('Knot',0,1.714,-.142,'Head')
 for(const s of sides){
  bone('Clavicle'+s,.053*s,1.272,0,'Chest')
  bone('Arm'+s,.201*s,1.261,0,'Clavicle'+s)
  bone('Forearm'+s,.268*s,.99,.008,'Arm'+s)
  bone('Palm'+s,.28*s,.76,.045,'Forearm'+s)
  bone('Fingers'+s,.27*s,.707,.064,'Palm'+s)
  bone('Thigh'+s,.098*s,.846,0,'Hip')
  bone('Calf'+s,.114*s,.465,.023,'Thigh'+s)
  bone('Foot'+s,.116*s,.106,0,'Calf'+s)
  bone('Toe'+s,.116*s,.045,.112,'Foot'+s)
  bone('Hem'+s,.098*s,.85,0,'Hip')
  bone('Tie'+s,s*.038,1.682,-.158,'Knot')
 }
 bone('Blade',-.28,.698,.05,'Palm-1')
 bone('Tassel',-.28,.695,-.126,'Blade')
 const xyz=[],index=[],skin=[],weights=[],shade=[],channels=[],dyes=Object.keys(swatches)
 const fine=lod===0,mid=lod===1,scale=fine?1:mid?.58:.35
 function point(x,y,z,joint,color,k=1){
  const [a,b=a,t=0]=typeof joint==='string'?[joint]:joint
  xyz.push(x,y,z);skin.push(ids[a],ids[b],0,0);weights.push(1-t,t,0,0)
  shade.push(k);channels.push(dyes.indexOf(color))
 }
 function grid(n,m,fn,wrap=true){
  const start=xyz.length/3,cols=wrap?n:n+1
  for(let i=0;i<=m;i++)for(let j=0;j<cols;j++){
   fn(j/n,i/m,i)
   if(i===m||(!wrap&&j===n))continue
   const a=start+i*cols+j,b=start+i*cols+(j+1)%cols
   index.push(a,b,a+cols,b,b+cols,a+cols)
  }
 }
 function loft(joint,color,rows,n=20,pleat=0){
  grid(Math.max(6,Math.round(n*scale)),rows.length-1,(u,v,i)=>{
   const [y,w,d,x=0,z=0,k=1]=rows[i],a=tau*u,f=1+pleat*(.56*cos(7*a+v)+.44*sin(11*a-2*v))
   point(x+w*sin(a)*f,y,z+d*cos(a)*f,typeof joint==='function'?joint(y,a):joint,color,k*(1+3*(f-1)))
  })
 }
 function oval(j,c,x,y,z,w,h,d,k=1,n=12){
  const rows=[],m=Math.max(4,Math.round(n*scale*.58))
  for(let i=0;i<=m;i++){
   const a=Math.PI*(i/m-.5)
   rows.push([y+h*sin(a),w*cos(a),d*cos(a),x,z,k*(.95+.13*sin(a))])
  }
  loft(j,c,rows,n)
 }
 function tube(j,c,p,r,k=1,n=8){
  const line=p.map(q=>new T.Vector3(...q)),along=new T.Vector3(),a=new T.Vector3(),b=new T.Vector3()
  const ref=abs(line[0].x-line.at(-1).x)>abs(line[0].z-line.at(-1).z)?new T.Vector3(0,0,1):new T.Vector3(1,0,0)
  grid(Math.max(4,Math.round(n*scale)),p.length-1,(u,v,i)=>{
   if(!u){
    along.subVectors(line[Math.min(i+1,p.length-1)],line[Math.max(0,i-1)]).normalize()
    a.crossVectors(along,ref).normalize();b.crossVectors(a,along)
   }
   const radius=typeof r==='number'?r:r[i],x=cos(tau*u)*radius,y=sin(tau*u)*radius,q=line[i]
   point(q.x+a.x*x+b.x*y,q.y+a.y*x+b.y*y,q.z+a.z*x+b.z*y,typeof j==='function'?j(i,v):j,c,k)
  })
 }
 function box(j,c,x,y,z,w,h,d,k=1){
  const g=new T.BoxGeometry(w,h,d),p=g.attributes.position,start=xyz.length/3
  for(let i=0;i<p.count;i++)point(x+p.getX(i),y+p.getY(i),z+p.getZ(i),j,c,k)
  for(const a of g.index.array)index.push(start+a)
  g.dispose()
 }
 const head='Head'
 // Brow plane, cheeks, chin and nose, with ink contours following the face.
 const profile=[[1.389,.006,.102,.018],[1.405,.058,.119,.052],[1.442,.101,.091,.092],[1.483,.131,.054,.13],[1.536,.151,.035,.15],[1.582,.155,.029,.153],[1.656,.153,.022,.153],[1.718,.13,.01,.139],[1.767,.076,.01,.091],[1.79,0,0,0]]
 function section(y){
  let i=1
  while(i<profile.length-1&&profile[i][0]<y)i++
  const [u,w,z,d]=profile[i-1],[v,W,Z,D]=profile[i],f=(y-u)/(v-u)
  return [w+(W-w)*f,z+(Z-z)*f,d+(D-d)*f]
 }
 const bump=(x,y,w,d)=>Math.exp(-((x/w)**2+(y/d)**2))
 function face(x,y){
  const [w,z,d]=section(y)
  return z+d*sqrt(Math.max(0,1-(x/Math.max(.00001,w))**2))+.029*bump(x,y-1.511,.022,.031)+.012*bump(x,y-1.55,.018,.046)
   -.006*bump(abs(x)-.06,y-1.566,.044,.022)+.006*bump(x,y-1.467,.047,.021)
 }
 grid(fine?80:mid?40:24,fine?50:mid?27:16,(u,v)=>{
  const y=1.389+v*.401,[w,z,d]=section(y),a=tau*u,x=w*sin(a)
  const front=cos(a)>0
  point(x,y,front?face(x,y):z+d*cos(a),head,'skin',.79+.24*ease(y,1.389,1.51)-.22*ease(y,1.622,1.702)
   -(front?.21*bump(abs(x)-.059,y-1.588,.056,.02)+.26*bump(x,y-1.492,.025,.009):0))
 })
 function stroke(c,ps,r,k=1,raise=.003){
  tube(head,c,ps.map(([x,y])=>[x,y,face(x,y)+raise]),r,k,7)
 }
 for(const s of sides){
  oval(head,'skin',s*.148,1.518,.012,.03,.048,.024,.88)
  oval(head,'lip',s*.157,1.519,.03,.014,.026,.008,.94)
  const xs=[.021,.035,.056,.08,.096,.112]
  const eye=(u,top)=>1.559+.009*u+(top?.014:-.009)*sin(Math.PI*u)**.76
  grid(fine?32:15,fine?10:4,(u,v)=>{
   const x=.023+.082*u,y=eye(u,false)*(1-v)+v*eye(u,true),r=Math.hypot(x-.059,y-1.565)
   const glow=(x-.059+s*.004)**2+(y-1.569)**2<.000008
   point(s*x,y,face(x,y)+.003+.002*sin(v*Math.PI),head,glow?'white':r<.013?'ink':'white',glow?1.65:r<.008?.28:r<.013?2.45:.95-.32*v)
  },false)
  stroke('ink',Array.from({length:10},(_,i)=>[s*(.023+.082*i/9),eye(i/9,true)]),[.001,.002,.003,.0034,.0038,.0038,.004,.004,.003,.0004],.77,.005)
  stroke('ink',xs.map((x,i)=>[s*x,[1.594,1.596,1.603,1.612,1.613,1.604][i]]),[.002,.007,.008,.007,.0045,.0003],.93,.004)
  if(lod<2){
   stroke('lip',[[.024*s,1.556],[.045*s,1.554],[.074*s,1.555],[.098*s,1.563]],[.0005,.0013,.001,.0002],.82)
   stroke('lip',[[.009*s,1.499],[.016*s,1.5],[.022*s,1.504]],[.0003,.0021,.0003],.41)
  }
 }
 stroke('lip',[[-.04,1.467],[-.018,1.467],[0,1.465],[.018,1.467],[.04,1.468]],[0,.004,.005,.004,0],.92)
 stroke('lip',[[-.034,1.464],[0,1.463],[.034,1.465]],[0,.0018,0],.31,.008)
 stroke('lip',[[-.025,1.462],[0,1.458],[.025,1.463]],[0,.0036,0],1.29)
 grid(fine?48:24,10,(u,v)=>{
  const a=u*tau,y=1.387+.264*ease(cos(a),.25,.78),f=cos(v*1.53)
  point(.171*f*sin(a)*(.75+.25*ease(y+v*.45,1.39,1.545)),y+(1.811-y)*sin(v*1.57),-.012+.186*f*cos(a)*(.74+.26*ease(y+v*.45,1.39,1.545)),head,'hair',.85+.43*v+.15*sin(19*a))
 })
 if(lod<2)for(let i=-6;i<=6;i++){
  const a=i*.183
  tube(head,'hair',[[.114*sin(a),1.455,-.152*cos(a)-.008],[.167*sin(a),1.56,-.174*cos(a)-.016],[.171*sin(a),1.637,-.17*cos(a)-.013],[.111*sin(a),1.724,-.095*cos(a)]],[.003,.014,.017,.007],1.22+.24*cos(i*4))
 }
 oval(head,'hair',0,1.795,-.056,.098,.092,.096,1.2,22)
 loft(head,'lining',[[1.642,.161,.167,0,.006,.6],[1.657,.175,.183],[1.695,.176,.186],[1.731,.161,.171],[1.761,.139,.149],[1.789,.087,.114,0,-.013]],32,.015)
 loft(head,'cloth',[[1.651,.177,.186],[1.66,.179,.19],[1.681,.179,.19],[1.688,.178,.187]],34)
 loft(head,'brass',[[1.656,.179,.19],[1.661,.179,.191]],34)
 tube(head,'brass',[[-.143,1.793,-.052],[.144,1.82,-.052]],.008)
 oval(head,'jade',.139,1.82,-.052,.016,.018,.016)
 for(const s of sides){
  tube(head,'hair',[[s*.127,1.674,.107],[s*.145,1.609,.081],[s*.144,1.55,.065],[s*.14,1.487,.074]],[.018,.021,.014,0])
  tube(head,'brass',[[s*.036,1.674,.19],[0,1.644,.198],[-s*.036,1.674,.19]],[.002,.004,.002])
  const j='Tie'+s
  loft(j,'cloth',[[1.472+s*.028,.019,.008,.11*s,-.22],[1.6,.03,.012,s*.053,-.197],[1.699,.023,.009,s*.029,-.168]],10)
 }
 oval(head,'brass',0,1.674,.191,.021,.026,.008)
 oval(head,'jade',0,1.674,.198,.014,.018,.006)
 oval('Knot','cloth',0,1.687,-.175,.057,.032,.031)
 loft('Neck','skin',[[1.261,.084,.085],[1.444,.074,.076,0,.028]],16)
 const trunk=y=>y<1.09?['Hip','Spine',ease(y,.87,1.02)]:['Spine','Chest',ease(y,1.09,1.21)]
 loft(trunk,'cloth',[[.836,.171,.112],[.935,.166,.119,0,0,.68],[.96,.19,.139],[1.003,.178,.13],[1.028,.18,.132,0,0,.8],[1.132,.203,.142],[1.221,.218,.14],[1.275,.221,.112],[1.32,.132,.093],[1.344,.095,.082]],42,.032)
 loft('Chest','paper',[[1.212,.102,.069,0,.077],[1.307,.104,.11,0,.02],[1.367,.091,.09,0,.02]],22)
 for(const s of sides){
  const lap=[[s*.09,1.35,.043],[s*.084,1.311,.116],[s*.05,1.267,.146],[0,1.209,.151],[-s*.075,1.125,.141],[-s*.14,1.042,.103],[-s*.148,.963,.073]]
  for(const [delta,c,r] of [[0,'lining',.032],[.019,'trim',.009],[-.021,'brass',.0036]]){
   tube(i=>trunk(lap[i][1]),c,lap.slice(0,s<0?4:7).map(([x,y,z])=>[x+s*delta,y+delta*.36,z+(s>0?.009:0)+(delta?.023:0)]),r)
  }
  const leg=y=>['Calf'+s,'Thigh'+s,ease(y,.398,.552)]
  loft(leg,'lining',[[.171,.051,.056,.117*s],[.339,.065,.065,.119*s],[.379,.086,.093,.119*s],[.426,.079,.094,.115*s,.008,.78],[.472,.086,.102,.114*s,.017],[.536,.094,.096,.112*s],[.68,.089,.092,.1*s],[.791,.072,.077,.091*s],[.833,.04,.05,.091*s]],18,.042)
  for(let i=0;i<5;i++){
   const y=.161+i*.04,w=.055+i*.0037
   loft('Calf'+s,i===4?'leather':'boot',[[y,w,w+.002,s*.117,0,.62],[y+.033,w+.005,w+.006,s*.117,0,1.65],[y+.042,w+.003,w+.005,s*.117]],14)
  }
  const foot='Foot'+s
  for(const [y,h,c] of [[.006,.028,'boot'],[.033,.01,'paper'],[.042,.063,'boot']]){
   const rows=[[y,.073,.135,s*.116,.065,.73],[y+h*.66,.075,.137,s*.116,.065],[y+h,.07,.131,s*.116,.065]]
   if(y>.04)rows.push([.134,.063,.099,s*.116,.028],[.183,.061,.067,s*.116])
   loft((y,a)=>[foot,'Toe'+s,ease(cos(a),.31,.86)*(1-ease(y,.06,.134))],c,rows,18)
  }
  // Split skirt panels track the thighs while the waist remains attached.
  const hem=y=>['Hip','Hem'+s,1-ease(y,.76,.873)]
  loft(hem,'cloth',[[.472,.139,.166,s*.106,0,.84],[.551,.136,.161,s*.104,0,1],[.747,.119,.143,s*.093],[.86,.118,.123,s*.082],[.91,.094,.121,s*.076]],32,.043)
  for(const [y,h,c] of [[.456,.03,'lining'],[.486,.011,'trim'],[.508,.004,'brass']])loft(hem,c,[[y,.141,.17,s*.106],[y+h,.141,.169,s*.106]],32,.041)
  if(fine)for(const d of sides)for(let i=0;i<3;i++){
   const x=s*(.069+.038*i)
   tube('Hem'+s,'trim',[[x-.016,.538,d*.17],[x,.562,d*.176],[x+.016,.538,d*.17],[x,.521,d*.174],[x-.016,.538,d*.17]],.0023,.82,5)
  }
  const arm='Arm'+s,fore='Forearm'+s,palm='Palm'+s
  const elbow=y=>[fore,arm,ease(y,.928,1.052)]
  loft(elbow,'cloth',[[.891,.081,.087,.27*s,.021,.78],[.938,.099,.098,.266*s,.012],[.951,.092,.087,.266*s,.01,.81],[.982,.105,.092,.268*s,.01],[1.027,.1,.098,.262*s],[1.045,.093,.096,.26*s,0,.72],[1.092,.106,.105,.25*s],[1.201,.113,.113,.221*s],[1.257,.105,.111,s*.199],[1.293,.082,.093,s*.191],[1.313,.042,.054,s*.175],[1.316,0,0,.17*s]],24,.046)
  for(const [y,h,w,c] of [[.746,.164,.066,'lining'],[.885,.028,.088,'trim'],[.866,.02,.081,'lining'],[.866,.007,.084,'brass'],[.748,.026,.067,'paper'],[.778,.075,.071,'leather']])loft(fore,c,[[y,w,w,.278*s,.033,.82],[y+h,w+.002,w+.002,.278*s,.025]],16)
  for(const n of sides)tube(fore,'brass',[[.343*s,.79,.01+n*.035],[.352*s,.815,.034],[.343*s,.84,.034-n*.035]],.0033)
  oval(palm,'skin',s*.28,.719,.049,.048,.067,.056,.97)
  for(let i=0;i<4;i++){
   const z=.012+.024*i
   tube('Fingers'+s,'skin',[[s*.302,.718,z],[s*.308,.676,z],[s*.291,.657,z],[s*.259,.659,z],[s*.249,.683,z]],[.015,.014,.013,.012,.008],.9,8)
  }
  tube(palm,'skin',[[s*.263,.731,.073],[s*.238,.704,.084],[s*.236,.68,.069],[s*.246,.677,.053]],[.019,.02,.014,.005],1)
  tube('Chest','leather',[[.164*s,1.131,.096],[.163*s,1.236,.099],[.16*s,1.315,.067],[.16*s,1.321,-.058],[.14*s,1.292,-.161]],.021)
  box('Chest','brass',.164*s,1.213,.117,.037,.039,.013)
 }
 loft('Hip','belt',[[.849,.178,.129],[.864,.191,.132],[.909,.187,.134],[.924,.18,.128],[.956,.185,.134],[.962,.18,.134]],30,.014)
 for(const y of [.863,.933])loft('Hip','leather',[[y,.192,.137],[y+.019,.192,.136]],30)
 box('Hip','brass',0,.907,.136,.094,.064,.013)
 box('Hip','lining',0,.907,.145,.074,.047,.009)
 oval('Hip','jade',0,.907,.151,.025,.02,.009)
 for(const s of sides){
  const x=-.09+.019*s
  tube('Sash','belt',[[x,.883,.13],[x,.814,.146],[x+.018*s,.69+.019*s,.172]],[.021,.019,.014])
 }
 oval('Sash','brass',-.091,.868,.149,.032,.029,.016)
 oval('Sash','jade',-.074,.728,.191,.035,.038,.009)
 const bag='Pack'
 box(bag,'leather',0,1.093,-.206,.353,.4,.166,.81)
 box(bag,'lining',0,1.104,-.291,.314,.332,.012)
 for(const s of sides){
  box(bag,'leather',s*.161,1.103,-.301,.029,.39,.027,1.24)
  box(bag,'leather',0,1.096+s*.174,-.304,.358,.04,.031,1.12)
  box(bag,'brass',s*.156,1.096+s*.174,-.323,.045,.04,.01)
  tube(bag,'leather',[[.144*s,1.229,-.316],[0,1.115,-.319],[-.144*s,.978,-.316]],.011)
  for(let i=0;i<3;i++)oval(bag,'brass',s*.16,.98+i*.117,-.318,.005,.006,.003)
 }
 oval(bag,'brass',0,1.115,-.323,.036,.036,.008)
 oval(bag,'jade',0,1.115,-.331,.026,.026,.005)
 for(let i=0;i<3;i++){
  const y=1.289+i*.036
  box(bag,'paper',0,y,-.211,.288,.032,.127,.88)
  box(bag,i===1?'cloth':'lining',0,y+.016,-.211,.309,.008,.141)
 }
 tube(bag,'leather',[[-.237,1.425,-.217],[.237,1.425,-.217]],.016)
 tube(bag,'paper',[[-.207,1.425,-.217],[.207,1.425,-.217]],.048,1,18)
 for(const s of sides){
  const x=s*.112
  tube(bag,'belt',[[x-.017,1.425,-.217],[x+.017,1.425,-.217]],.051,1,16)
  tube(bag,'leather',[[x,1.257,-.294],[x,1.39,-.27],[x,1.433,-.257]],.012)
  oval(bag,'brass',s*.225,1.425,-.217,.012,.021,.021)
 }
 // Single-edged curved dao. The grip and tassel live in the right hand's space.
 const blade='Blade'
 tube(blade,'boot',[[-.28,.698,-.124],[-.28,.698,.163]],.019)
 for(let i=0;i<9;i++){
  const z=-.106+i*.03
  tube(blade,i%2?'belt':'brass',[[-.28,.698,z],[-.28,.698,z+.009]],.02)
 }
 oval(blade,'brass',-.28,.698,-.119,.031,.029,.026)
 oval(blade,'brass',-.28,.698,.162,.062,.079,.016,16/15,18)
 oval(blade,'lining',-.28,.698,.17,.054,.072,.014)
 for(const s of sides){
  const bladeRows=[[.174,.691,.024],[.214,.694,.033],[.566,.7,.035],[.771,.728,.043],[.887,.76,.038],[.969,.819,0]]
  grid(3,bladeRows.length-1,(u,v,i)=>{
   const [z,y,w]=bladeRows[i]
   point(-.28+s*[.003,.009,.006,0][u*3]*(i===5?0:1),y+w*[1,.48,-.64,-1][u*3],z,blade,'iron',[.28,.45,1.05,1.95][u*3])
  },false)
 }
 tube('Tassel','belt',[[-.28,.695,-.124],[-.28,.634,-.136],[-.28,.602,-.142],[-.28,.48,-.163]],[.006,.012,.008,.024])
 oval('Tassel','brass',-.28,.614,-.14,.014,.017,.014)
 const g=new T.BufferGeometry()
 for(const [key,data,size] of [['position',xyz,3],['skinIndex',skin,4],['skinWeight',weights,4],['color',new Float32Array(xyz.length),3]]){
  g.setAttribute(key,key==='skinIndex'?new T.Uint16BufferAttribute(data,size):new T.Float32BufferAttribute(data,size))
 }
 g.setIndex(index);g.computeVertexNormals()
 const mesh=new T.SkinnedMesh(g,new T.MeshLambertMaterial({vertexColors:true,side:T.DoubleSide}))
 mesh.name='青衫行旅';mesh.castShadow=mesh.receiveShadow=true
 root.add(mesh);mesh.add(bones.Root);mesh.bind(new T.Skeleton(rig))
 mesh.boundingSphere=new T.Sphere(new T.Vector3(0,1,0),2.35)
 const rows=dyes.map(id=>({id:'cast-'+id,label:swatches[id][0],original:'#'+swatches[id][1]}))
 function apply(input={}){
  const saved={}
  const colors=rows.map(({id,original})=>{
   if(/^#[a-f0-9]{6}$/i.test(input[id]))saved[id]=input[id]
   return new T.Color(saved[id]||original)
  })
  const a=g.attributes.color
  channels.forEach((v,i)=>{const c=colors[v],k=shade[i];a.setXYZ(i,c.r*k,c.g*k,c.b*k)})
  a.needsUpdate=true
  return saved
 }
 apply()
 function pose(phase,walk=!!phase,t=phase,action={}){
  animateScholar(bones,phase,walk,t,action)
 }
 pose(0)
 return {root,mesh,pose,bones,rows,apply,dispose(){mesh.skeleton.dispose();mesh.material.dispose();g.dispose()}}
}
