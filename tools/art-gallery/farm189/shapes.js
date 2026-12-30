  // The field, seed packet, rotating guide and inventory use the same crop morphology.
  function plant189(c,stage){
   const {i,green:g,color:h,form}=c,tone=i*.37,light=0xb5d94c,dark=0x396438
   const stem=(x,y,z,X,Y,Z,r=.021,color=g)=>tube([x,y,z],[X,Y,Z],r,color,r*.68,5)
   function blooms(x,y,z,color){
    for(let n=0;n<5;n++)leaf(x,y,z,n*1.257,.082,.038,.04,color)
    bulb(x,y+.04,z,.037,0xffa82a,.03,.037,5)
   }
   function cluster(x,y,z,r,qty,col=g){
    for(let n=0;n<qty;n++){
     const a=n*2.4+tone
     leaf(x,y,z,a,r*(.75+.28*C(n*4)),r*(.46+.32*S(n*5)),r*(i===2?.28:.36),n%4?col:light)
    }
   }
   function fruit(x,y,z,r){
    if(i===4){
     lathe(x,y-r,z,[[0,0],[.48*r,.25*r],[r,1.39*r],[.73*r,1.9*r],[0,r*2]],h,9)
     crown(x,y+r,z,r*.86,6)
     for(let j=0;j<9;j++)bulb(x+.94*r*C(2.4*j),y+r*(.12+.24*S(j)),z+.94*r*S(2.4*j),.094*r,cream,.128*r,.091*r,4)
    }else if(i===8||i===12){
     const pumpkin=i===12
     for(let j=0;j<10;j++){
      const a=j*.62832
      bulb(x+.565*r*C(a),y,z+.565*r*S(a),r*.504,pumpkin?(j%2?h:0xea5b0e):j%2?h:0x287445,(pumpkin?.78:.95)*r,r*.505,6)
     }
     bulb(x,y,z,.78*r,h,(pumpkin?.7:.895)*r,.78*r,7)
     stem(x,y+.65*r,z,x+.28*r,y+1.23*r,z,.14*r,dark)
    }else if(i===3||i===6||i===9){
     const w=i===9?.48:i===3?.42:.67
     tube([x,y+r,z],[x+r*.17,y-r*.65,z],r*w,h,r*(i===9?.24:w),7)
     tube([x+r*.17,y-r*.65,z],[x-r*.24,y-r*1.27,z],w*r*.91,h,i===9?.003:r*.27)
     if(i===3)for(let j=-1;j<=1;j++)bulb(x+.06*r,y+r*.54*j,z+.32*r,.258*r,light)
     crown(x,y+r,z,r*.65,4)
    }else if(i===7){
     bulb(x,y-r*.2,z,r*.78,h,r*1.13,r*.74)
     tube([x,y,z],[x-.12*r,y+r,z],r*.65,h,r*.38)
     bulb(x,y+r*.72,z,r*.54,0x478230,r*.27)
    }else if(i===1||i===11||i===16){
     if(i===11)bulb(x,y,z,r*.75,h,r*1.33,r*.79,8)
     else lathe(x,y-r*1.32,z,[[0,0],[r*.08,r*.38],[.69*r,.87*r],[.92*r,1.56*r],[r*.67,2.06*r],[0,2.14*r]],h,9)
     if(i!==11)cluster(x,y+.76*r,z,r*1.3,5)
    }else if(i===17){
     for(let j=0;j<7;j++)bulb(x+r*.51*C(j*.898),y,z+r*.51*S(j*.898),r*.417,h,r*.66,r*.42,6)
     tube([x,y,z],[x,y+r*1.32,z],r*.5,h,r*.104)
    }else if(i===13){
     for(let j of [-1,1])bulb(x,y+j*r*.49,z,r*.64,h,r*.77,r*.61,6)
     for(let j=-2;j<=2;j++)stem(x-r*.396,y+j*r*.39,z+.53*r,x+r*.396,y+(j+.27)*r*.39,z+.53*r,.037*r,0xb37228)
    }else bulb(x,y,z,r,h,.83*r,r*.89,7)
   }
   function rice(x,z,len,count,bearing){
    const a=tone+bearing,tx=x+len*.14*C(a),tz=z+len*.14*S(a)
    stem(x,0,z,tx,len,tz,.013,count?h:g)
    for(let j=0;j<4;j++)leaf(x,len*.142*j,z,a+j*2.4,.21*len,.45*len,.024,j%2?g:light)
    if(count){
     let prev=[tx,len,tz]
     for(let n=1;n<=5;n++){
      const p=[tx+.05*n*C(a),len+.083*n-.019*n*n,tz+.05*n*S(a)]
      stem(...prev,...p,.012,h)
      for(let j=0;j<count;j++)bulb(p[0]+.019*j,p[1]-.035*j,p[2],.031,h,.06,.026,4)
      prev=p
     }
    }
   }
   if(stage===-2){
    // Different cloth, seams and a raised picture of the produce on the front.
    lathe(0,0,0,[[0,0],[.32,.024],[.378,.29],[.27,.58],[.132,.65],[.25,.78],[0,.74]],0xe9ba70,9,.71)
    tube([0,.58,0],[0,.637,0],.19,g,.169)
    bulb(0,.335,.228,.263,cream,.238,.057)
    const start=faces.length
    plant189(c,-1)
    const seen=new Set()
    for(const f of faces.slice(start))for(const p of f.slice(0,3))if(!seen.has(p)){
     seen.add(p);p[0]*=.556;p[1]=.15+p[1]*.476;p[2]=.32+p[2]*.32
    }
    return
   }
   if(stage===-1){
    if(form==='rice'){
     for(let j=-2;j<=2;j++)rice(j*.086,.06*S(j),.69+.072*S(j+i),2,.44*j)
     tube([0,.17,0],[0,.23,0],.196,brown)
    }else if(form==='leaf'){
     if(i===19)for(let n=0;n<4;n++){stem(0,0,0,.2*C(n*2),.61,.2*S(n*2));blooms(.2*C(n*2),.61,.2*S(n*2),h)}
     if(i!==2&&i!==19)bulb(0,.28,0,.256,h,i===15?.39:.26)
     cluster(0,.03,0,.475,10)
     for(let n=0;n<8;n++)leaf(0,.09,0,tone+n*.785,i===2?.24:.31,.32+(i===15?.28:i===2?.25*S(n):.01),i===2?.108:.162,n%3?g:light)
    }else if(i===18){
     for(let j=-3;j<=3;j++){
      stem(.039*j,0,0,j*.056,.232,.03,.041,cream)
      stem(.056*j,.232,.03,j*.117,.81+.12*S(j),.146*C(j),.036)
     }
     tube([0,.218,0],[0,.277,0],.184,0xc76921)
    }else{
     const n=i===14?7:i===13||i===4||i===9?3:i===11||i===3||i===6?2:1
     for(let j=0;j<n;j++){
      const r=n===1?.305:n===2?.217:n===3?.171:.121
      fruit(n===1?0:.204*C(j*2.4),r*1.3+j*.024,n===1?0:.19*S(j*2.4),r)
     }
    }
    return
   }
   if(stage===0){
    const n=2+i%4
    bulb(0,.021,0,.327,0x784327,.098,.264,8)
    for(let j=0;j<n;j++)bulb(.148*C(tone+j*6.28/n),.117,.139*S(tone+j*6.28/n),.056,form==='bean'?h:0xf6d292,.04,.038+i*.001,5)
    return
   }
   if(stage===5){
    for(let j=0;j<6;j++)leaf(0,.123,0,tone+2.4*j,.23,-.062,.042,j%2?0x906131:0xaa8244)
    stem(0,0,0,.08,.235,0,.016,0x856130);return
   }
   if(stage===1){
    const n=form==='rice'||form==='allium'?6:2+i%2
    stem(0,0,0,0,.131,0,.023,light)
    for(let j=0;j<n;j++)leaf(0,.108,0,tone+j*6.28/n,n===6?.076:.188,n===6?.24:.088,n===6?.019:.072,j%2?light:g)
    return
   }
   if(form==='rice'){
    for(let j=0;j<stage+1;j++)rice(.146*C(j*2.4),.146*S(j*2.4),(.29*stage-.073)*(1+.127*S(j+tone)),stage-2,j*2.4)
    return
   }
   const height=(form==='vine'?.355:form==='fruit'&&i!==4?.229:.129)*stage
   const n=stage*2+1
   if(form==='allium'){
    for(let j=0;j<n;j++){
     const a=tone+2.4*j
     stem(.082*C(a),0,.082*S(a),.216*C(a),height*1.71+.15*S(a),.196*S(a),i===18?.036:.027,j%2?g:light)
    }
    if(stage===4&&i===17)fruit(0,.107,0,.194)
    if(stage===4&&i===18)for(let j=0;j<3;j++)bulb(.12*C(2.09*j),.956,.12*S(2.09*j),.058,cream)
    return
   }
   if(form==='leaf'||form==='root'||form==='gourd'){
    if(stage>2&&form==='root')fruit(0,.054,0,stage===4?.194:.102)
    if(stage>2&&form==='leaf'&&i!==2&&i!==19)bulb(0,height*.5,0,height*.43,h,height*(i===15?.75:.53))
    const vines=form==='gourd'
    for(let j=0;j<n;j++){
     const a=tone+j*2.4
     leaf(0,.03,0,a,(vines?.46:.275)*(.48+stage*.135),vines?.11:height*(.63+.36*S(a)),i===2?.084:.121,j%3?g:light)
    }
    if(i===19&&stage>2)for(let j=0;j<stage+1;j++){
     let x=.22*C(2.4*j),z=.22*S(2.4*j),y=height*1.87+.119*C(j)
     stem(0,0,0,x,y,z);blooms(x,y,z,h)
    }
    if(vines&&stage===4)fruit(0,.29,0,.29)
    if(vines&&stage===3)blooms(.16,.21,0,0xffbd28)
    return
   }
   if(form==='vine')for(const side of [-1,1])stem(.221*side,0,0,0,1.45,0,.024,0xbe8740)
   stem(0,0,0,0,height,0,.038)
   for(let j=0;j<n;j++){
    const a=tone+j*2.4,x=.213*C(a),z=.213*S(a),y=height*(.458+.5*j/n)
    stem(0,.63*y,0,x,y,z)
    leaf(x,y,z,a,.21,.112,.098,j%2?g:light)
    if(j%2===0&&stage===3)blooms(x,y,z,i===7?0xbe90ec:i===6?0xffce29:cream)
    if(j%2===0&&stage===4)fruit(x,y-.094,z,i===14?.077:i===7?.162:.118)
   }
  }
  function extra189(){
   if(k==='weeds189'){
    for(let i=0;i<18;i++)leaf(0,0,0,i*2.4,.23+.21*S(i),.25+.22*S(4*i),.04,i%3?0x7b8428:0xb8984a)
   }else if(k==='sapling189'){
    tube([0,0,0],[.06,1.36,0],.108,brown,.045)
    for(let j=0;j<5;j++){
     let x=.289*C(2.4*j),z=.279*S(j*2.4),y=.758+.153*j
     tube([0,.64,0],[x,y,z],.04,brown,.016)
     bulb(x,y,z,.278,j%2?0x6b8c38:0x7c9738,.322,.242,5)
    }
   }else if(crops189[k])plant189(crops189[k],-1)
   else if(seed189[k])plant189(seed189[k],-2)
   else if(k.startsWith('plot_')){
    const [,id,n]=k.split('_')
    plant189(crops189[id],Number(n))
   }else if(fert189[k]||k==='strawAsh'){
    const col=k==='humus'?0x6b3923:k==='ash'?0xabb6bb:k==='strawAsh'?0x55474a:0xa36e35
    basket(.406)
    for(let j=0;j<14;j++)bulb(.076*Math.sqrt(j)*C(2.4*j),.485-.005*j,.076*Math.sqrt(j)*S(2.4*j),.129,col,k==='ash'?.056:.084,.11,5)
    if(k==='humus')crown(0,.534,0,.23)
    if(k==='manure')for(let n=0;n<5;n++)tube([-.14,.48,.05],[.2,.59,.05*n-.1],.012,ochre)
   }else if(products189[k]){
    const [col,form]=products189[k]
    if(form==='jar'||form==='oil'){
     lathe(0,0,0,[[0,0],[.221,0],[.336,.21],[.313,.463],[.17,.542],[.18,form==='oil'?.837:.62],[0,form==='oil'?.84:.628]],col,10)
     tube([0,form==='oil'?.762:.596,0],[0,form==='oil'?.87:.68,0],.208,cream)
     if(k==='pepper189')for(let i=-1;i<=1;i++)tube([i*.078,.44,.329],[i*.078+.042,.218,.361],.052,0xf8742c,.009)
     else if(k==='jam189'){
      bulb(0,.296,.366,.107,0xf62e36,.13,.076,7)
      crown(0,.401,.366,.126,5,green)
     }else crown(0,.31,.366,.168,4,green)
    }else{
     lathe(0,0,0,[[0,0],[.202,0],[.42,.26],[.417,.327],[0,.327]],0x48958c,12)
     if(form==='drink'||form==='soup')tube([0,.32,0],[0,.35,0],.388,col)
     for(let j=0;j<6&&form!=='drink';j++){
      const x=.214*C(j*1.047),z=.214*S(j*1.047)
      if(form==='cake'||form==='block')tube([x,.33,z],[x,.514,z],.121,col,undefined,form==='block'?4:8)
      else bulb(x,.396,z,.104,col,form==='chips'?.032:.103,form==='roast'?.189:.117,6)
     }
    }
   }else return false
   return true
  }
